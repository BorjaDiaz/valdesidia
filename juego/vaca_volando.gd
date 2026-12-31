class_name VacaVolando
extends Node3D
## La vaca disparada de culo. Al primero que pilla se le mete la cabeza en el culo de la vaca y
## corre a ciegas con ella puesta hasta que no puede más. Si falla, bota y se marcha en polvo.
## Si muere con ella puesta cuando ya le quedaba poca vida, la vaca se lo traga por el culo y sale
## disparada de un pedo. Si no, cae como con cualquier otra arma.
## También hace de vaca chamuscada, la que cae después de que explote la vaca misil.

const VELOCIDAD := 21.0
const CAIDA := 9.0
const RADIO := 0.24
const DANO := 1                    ## Al encasquetarse
const DANO_PESO := 2               ## Cuando el enemigo ya no puede con ella
const PUESTA := 2.3                ## Segundos de sombrero
const TALLA := 1.25
const TALLA_PUESTA := 1.75
const CABE := 0.5                  ## Ancho de cabeza que cabe en el culo; las más grandes se encogen
const POCA_VIDA := 1               ## Corazones que le quedan, como mucho, para que se lo trague
const BOCADOS: Array[float] = [0.12, 0.5, 0.88]   ## Cuándo da cada trago
const TRAGO := 0.17                ## Lo que dura cada uno
const TRAGADO := 1.05
const SENTADA := 1.45              ## Hasta aquí, sentada con el bulto dentro
const DE_PIE := 1.72
const PEDO := 2.75                 ## Cuando sale volando
const FIN := 4.2
const HUMO := ["f4efe4", "d8cfc0"]
const GAS := ["c9d36a", "a9b84a", "e4e6a8"]

var velocidad := Vector3.ZERO
var quemada := false               ## Se decide antes de añadirla a la escena
var _dibujo: Node3D
var _vaca: Node3D
var _estado := "vuela"             ## vuela, puesta, traga o suelo
var _reloj := 0.0
var _botes := 0
var _quien: Node3D
var _cabeza: Node3D
var _vida := 0                     ## La que tenía antes del último golpe
var _encoge := 1.0                 ## Cuánto se le queda la cabeza al que la lleva
var _mundo := 1.0                  ## Tamaño del modelo que la lleva puesta
var _alto := 0.0                   ## Centro de su cráneo
var _hondo := 0.0
var _salida: Tween
var _modelo: Node3D                ## El que se está tragando
var _muerte: MuerteEnemigo
var _alto_inicial := 0.0
var _paso := 0                     ## Sonidos y golpes que ya han sonado
var _sube := 0.0
var _bola := SphereShape3D.new()


func _ready() -> void:
	_bola.radius = RADIO
	_dibujo = Node3D.new()
	add_child(_dibujo)
	_vaca = Vaca.dibujar()
	Vaca.marcar(_vaca)
	if quemada:
		Vaca.chamuscar(_vaca)
	_vaca.scale = Vector3.ONE * TALLA
	_vaca.position.y = -0.55 * TALLA
	_dibujo.add_child(_vaca)


## Sale pequeña de la boca del cañón y crece enseguida.
func dibujar_desde(punto: Vector3) -> void:
	_dibujo.position = to_local(punto)
	_dibujo.scale = Vector3.ONE * 0.3
	_salida = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_salida.tween_property(_dibujo, "position", Vector3.ZERO, 0.18)
	_salida.tween_property(_dibujo, "scale", Vector3.ONE, 0.22)


func _physics_process(delta: float) -> void:
	_reloj += delta
	if _estado == "traga":
		_tragar(delta)
		return
	Vaca.patalear(_vaca, _reloj)
	match _estado:
		"vuela":
			if quemada:
				_dibujo.rotation.x += 9.0 * delta
			else:
				# El culo por delante
				_dibujo.rotation = Vector3(0.1 * sin(_reloj * 11.0), PI + 0.12 * sin(_reloj * 17.0), 0)
			_volar(delta)
			if _reloj > 5.0:
				queue_free()
		"suelo":
			# Se queda patas arriba, muge y desaparece
			_dibujo.rotation.x = lerp_angle(_dibujo.rotation.x, PI, 1.0 - exp(-14.0 * delta))
			_dibujo.rotation.z = 0.12 * sin(_reloj * 7.0)
			if _reloj > 1.7:
				_irse()
		"puesta":
			if not is_instance_valid(_quien) or _quien.get("vida") <= 0:
				_irse()
			else:
				_vida = _quien.get("vida")
				_de_sombrero()


func _volar(delta: float) -> void:
	velocidad.y -= (18.0 if quemada else CAIDA) * delta
	var paso := velocidad * delta
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _bola
	q.collision_mask = 1 if quemada else 1 | 4
	q.transform.origin = global_position
	q.motion = paso
	var espacio := get_world_3d().direct_space_state
	var tramo := espacio.cast_motion(q)
	global_position += paso * tramo[0]
	if tramo[1] >= 1.0:
		return
	q.transform.origin = global_position + paso * (tramo[1] - tramo[0])
	q.motion = Vector3.ZERO
	q.margin = 0.04
	var toque := espacio.get_rest_info(q)
	if toque.is_empty():
		return
	var contra := instance_from_id(toque.collider_id) as Node3D
	var normal: Vector3 = toque.normal
	if contra and not quemada and contra.has_method("recibir_dano"):
		var cabeza := Desatascador._buscar(contra, "Cabeza")
		if cabeza and not cabeza.has_node("Sombrero"):
			_encasquetarse(contra, cabeza)
			return
		contra.call("recibir_dano", DANO + DANO_PESO, velocidad.normalized())
	Sonidos.tocar("golpe_vaca", global_position, 14.0)
	Polvareda.soltar(get_parent(), toque.point, HUMO, 7, 0.16)
	velocidad = velocidad.bounce(normal) * 0.42
	_botes += 1
	if normal.y > 0.6 and _botes >= (1 if quemada else 2):
		_estado = "suelo"
		_reloj = 0.0
		global_position.y = (toque.point as Vector3).y + 0.32
		Sonidos.tocar("mugido", global_position, 10.0)


func _encasquetarse(quien: Node3D, cabeza: Node3D) -> void:
	_estado = "puesta"
	_quien = quien
	_reloj = 0.0
	var rumbo := velocidad.normalized()
	Sonidos.tocar("encasquetar", global_position, 16.0)
	Sonidos.tocar_luego("mugido", 0.18, global_position, 14.0)
	Polvareda.soltar(get_parent(), global_position, HUMO, 8, 0.15)
	reparent(cabeza, false)
	name = "Sombrero"
	if _salida:
		_salida.kill()
	_dibujo.scale = Vector3.ONE
	_dibujo.position = Vector3.ZERO
	# El culo abajo y la cabeza al cielo, con las ubres hacia delante
	_dibujo.rotation = Vector3(PI / 2.0, 0, 0)
	_vaca.position = Vector3(0, -0.62, 0) * TALLA_PUESTA
	_vaca.scale = Vector3.ONE * TALLA_PUESTA
	var craneo := cabeza.get_node("Craneo") as MeshInstance3D
	var caja := craneo.transform * craneo.get_aabb()
	_cabeza = cabeza
	_alto = caja.get_center().y
	_hondo = caja.get_center().z
	_mundo = (cabeza.get_node("../../..") as Node3D).scale.y
	_encoge = clampf(CABE / (_ancho(cabeza) * _mundo), 0.3, 1.0)
	if quien.has_method("cegar"):
		quien.call("cegar", PUESTA + 0.4)
	_vida = quien.get("vida")
	quien.call("recibir_dano", DANO, rumbo)
	if is_inside_tree() and is_instance_valid(quien) and quien.get("vida") > 0:
		_de_sombrero()


## Lo que mide de ancho la cabeza, con gorro y todo.
func _ancho(cabeza: Node3D) -> float:
	var total := 0.1
	for malla: MeshInstance3D in cabeza.find_children("*", "MeshInstance3D", false, false):
		if not malla.is_in_group("clavados"):
			total = maxf(total, (malla.transform * malla.get_aabb()).size.x)
	return total


func _de_sombrero() -> void:
	# Entra a presión, con rebote, y luego se bambolea
	var k := clampf(_reloj / 0.18, 0.0, 1.0)
	var aplasta := 0.4 * sin(k * PI)
	# La cabeza se le encoge al entrar; la vaca cuelga de ella, así que se compensa
	var queda := lerpf(1.0, _encoge, k)
	_cabeza.scale = Vector3.ONE * queda
	transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE / (queda * _mundo)), Vector3(0, _alto + 0.3 * TALLA_PUESTA / (queda * _mundo), _hondo))
	_dibujo.scale = Vector3(1.0 + aplasta * 0.6, 1.0 - aplasta, 1.0 + aplasta * 0.6)
	_dibujo.rotation.z = 0.13 * sin(_reloj * 8.0)
	if _reloj > PUESTA:
		var quien := _quien
		Sonidos.tocar("golpe_vaca", quien.global_position, 14.0)
		quien.call("recibir_dano", DANO_PESO, Vector3.ZERO)
		if _estado == "puesta":
			_quien = null
			_irse()


func _irse() -> void:
	set_physics_process(false)
	if is_instance_valid(_cabeza):
		# Sale con un estirón y vuelve a su tamaño
		_cabeza.create_tween().tween_property(_cabeza, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	name = "SeVa"
	var mundo: Node = get_tree().current_scene
	Polvareda.soltar(mundo, _dibujo.global_position, HUMO, 12, 0.24)
	Sonidos.tocar("puf", global_position, 8.0)
	queue_free()


# ---------------------------------------------------------------------------
# Tragarse al que se muere con ella puesta
# ---------------------------------------------------------------------------
## La vaca que se va a tragar a ese modelo, o null si no lleva ninguna o le quedaba vida de sobra.
static func puesta_en(modelo: Node3D) -> VacaVolando:
	for v in modelo.find_children("Sombrero", "", true, false):
		if v is VacaVolando and v._estado == "puesta" and v._vida <= POCA_VIDA:
			return v
	return null


## La llama MuerteEnemigo. Baja a tragos por el cuerpo hasta sentarse en el suelo; avisa por
## `muerte.terminada` en cuanto no queda nada fuera.
func tragar(modelo: Node3D, muerte: MuerteEnemigo) -> void:
	_estado = "traga"
	_reloj = 0.0
	_paso = 0
	_quien = null
	_modelo = modelo
	_muerte = muerte
	_alto_inicial = _cabeza.global_position.y - modelo.global_position.y + _alto * _cabeza.scale.y * _mundo + 0.3 * TALLA_PUESTA
	name = "Tragona"
	reparent(get_tree().current_scene)
	global_transform = Transform3D(Basis(Vector3.UP, modelo.global_rotation.y), modelo.global_position)
	_tragar(0.0)


func _tragar(delta: float) -> void:
	var t := _reloj
	var sentada := 0.475 * TALLA_PUESTA
	var de_pie := 0.62 * TALLA_PUESTA
	var gordura := 0.0
	if t < TRAGADO:
		if not is_instance_valid(_modelo):
			_irse()
			return
		global_position = _modelo.global_position
		var dentro := 0.0
		for i in BOCADOS.size():
			var k := clampf((t - BOCADOS[i]) / TRAGO, 0.0, 1.0)
			dentro += k * k * (3.0 - 2.0 * k) / BOCADOS.size()
			gordura += 0.28 * sin(clampf((t - BOCADOS[i]) / (TRAGO * 1.9), 0.0, 1.0) * PI)
			if k > 0.0 and _paso == i:
				_paso += 1
				Sonidos.tocar("encasquetar", global_position + Vector3.UP, 14.0)
				Sonidos.tocar_luego("ahogado", 0.12, global_position + Vector3.UP, 12.0)
		_dibujo.position = Vector3(0, lerpf(_alto_inicial, sentada, dentro), 0)
		_dibujo.rotation = Vector3(PI / 2.0 + 0.05 * sin(t * 21.0), 0, 0.14 * sin(t * 13.0) * (1.0 - dentro))
		Vaca.patalear(_vaca, t)
		# El de abajo patalea y se va estrechando para caber
		_modelo.call("animate", t * 3.0, "walk")
		var raiz := _modelo.get_node("Raiz") as Node3D
		var ancho := lerpf(1.0, 0.45, dentro)
		raiz.scale *= Vector3(ancho, 1.0, ancho)
		raiz.rotation.y += 0.35 * sin(t * 24.0)
		_cabeza.scale = Vector3.ONE * minf(_encoge, 0.8)
		var sombra := _modelo.get_node_or_null("Sombra") as Node3D
		if sombra:
			sombra.scale = Vector3.ONE * lerpf(1.0, 0.8, dentro)
	else:
		if _paso == 3:
			_paso = 4
			_muerte.terminada.emit()
			_modelo = null
			_cabeza = null
			Sonidos.tocar("golpe_vaca", global_position, 14.0)
			Polvareda.soltar(get_parent(), global_position + Vector3.UP * 0.15, HUMO, 9, 0.16)
		# Dentro todavía queda alguien dando patadas
		var golpes := maxf(0.0, sin((t - TRAGADO) * 15.0)) if t < PEDO - 0.35 else 0.0
		gordura = 0.16 + 0.13 * golpes
		if t < PEDO:
			var k := clampf((t - SENTADA) / (DE_PIE - SENTADA), 0.0, 1.0)
			k *= k
			var bote := 0.14 * absf(sin((t - DE_PIE) * 11.0)) * maxf(0.0, 1.0 - (t - DE_PIE) * 3.5) if t > DE_PIE else 0.0
			var aprieta := smoothstep(PEDO - 0.4, PEDO, t)
			_dibujo.position = Vector3(0, lerpf(sentada, de_pie, k) + bote - 0.12 * aprieta, 0)
			_dibujo.rotation = Vector3(PI / 2.0 * (1.0 - k) + 0.3 * aprieta, 0, 0.05 * sin(t * 60.0) * aprieta)
			_en_pie(t, k, aprieta)
			if k >= 1.0 and _paso == 4:
				_paso = 5
				Sonidos.tocar("golpe_vaca", global_position, 12.0)
				Sonidos.tocar_luego("mugido", 0.15, global_position + Vector3.UP, 16.0)
		else:
			if _paso < 6:
				_paso = 6
				gordura = 0.0
				Sonidos.tocar("pedorron", global_position + Vector3.UP, 18.0)
				Polvareda.soltar(get_parent(), global_position + global_basis.z * 0.9 + Vector3.UP * 0.5, GAS, 16, 0.24, global_basis.z * 1.5)
			_sube += (6.0 + 26.0 * (t - PEDO)) * delta
			gordura = 0.0
			_dibujo.position = Vector3(0, de_pie + _sube, -_sube * 0.45)
			_dibujo.rotation = Vector3(lerpf(0.3, 1.1, minf((t - PEDO) * 5.0, 1.0)), 0, 0.2 * sin(t * 18.0))
			Vaca.misil(_vaca, t)
			if fmod(t, 0.06) < delta:
				Polvareda.soltar(get_parent(), _dibujo.global_position + _dibujo.global_basis.z * 0.9, GAS, 2, 0.12, Vector3.ZERO, 0.5)
			if t > FIN:
				queue_free()
	_dibujo.scale = Vector3(1.0 + gordura, 1.0 + gordura, 1.0 - gordura * 0.25)


## Pasa de sentada, con las patas al aire, a plantada en el suelo. Al apretar levanta la cola.
func _en_pie(t: float, k: float, aprieta: float) -> void:
	for i in 4:
		var p := _vaca.get_node("Pata%d" % i) as Node3D
		p.rotation = Vector3(0.5 * sin(t * 15.0 + i * 1.9) * (1.0 - k) - 0.3 * aprieta, 0, 0.3 * (1 if i % 2 else -1) * (1.0 - k))
	(_vaca.get_node("Cola") as Node3D).rotation = Vector3(-2.3 * aprieta, 0, 0.5 * sin(t * 14.0) * (1.0 - aprieta))
	(_vaca.get_node("Cabeza") as Node3D).rotation = Vector3(-0.15 * aprieta, 0.45 * sin(t * 5.0) * k * (1.0 - aprieta), 0)
