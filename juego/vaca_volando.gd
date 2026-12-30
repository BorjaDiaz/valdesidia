class_name VacaVolando
extends Node3D
## La vaca disparada de culo. Al primero que pilla se le mete la cabeza en el culo de la vaca y
## corre a ciegas con ella puesta hasta que no puede más. Si falla, bota y se marcha en polvo.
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
const HUMO := ["f4efe4", "d8cfc0"]

var velocidad := Vector3.ZERO
var quemada := false               ## Se decide antes de añadirla a la escena
var _dibujo: Node3D
var _vaca: Node3D
var _estado := "vuela"             ## vuela, puesta o suelo
var _reloj := 0.0
var _botes := 0
var _quien: Node3D
var _cabeza: Node3D
var _encoge := 1.0                 ## Cuánto se le queda la cabeza al que la lleva
var _alto := 0.0                   ## Centro de su cráneo
var _hondo := 0.0
var _salida: Tween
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
	_encoge = clampf(CABE / _ancho(cabeza), 0.3, 1.0)
	if quien.has_method("cegar"):
		quien.call("cegar", PUESTA + 0.4)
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
	transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE / queda), Vector3(0, _alto + 0.3 * TALLA_PUESTA / queda, _hondo))
	_dibujo.scale = Vector3(1.0 + aplasta * 0.6, 1.0 - aplasta, 1.0 + aplasta * 0.6)
	_dibujo.rotation.z = 0.13 * sin(_reloj * 8.0)
	if _reloj > PUESTA:
		var quien := _quien
		_quien = null
		_irse()
		Sonidos.tocar("golpe_vaca", quien.global_position, 14.0)
		quien.call("recibir_dano", DANO_PESO, Vector3.ZERO)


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
