class_name AbueloSiesta
extends Desatascador
## El abuelo de la siesta. Se queda dormido con su silla en la pared, el suelo o el techo, y suelta
## el pedo en cuanto pasa un enemigo. Tirado a alguien, se le agarra donde le dé: corre a ciegas
## mientras el abuelo aprieta, y luego les cae el pedo a todos los que estén cerca. Después sale
## propulsado. Vuela y acierta como el desatascador.

const RAPIDO := 21.0
const PESA := 9.0                  ## Se suma a la caída del desatascador
const TALLA := 0.95
const ARMAR := 0.45                ## Segundos hasta que está listo en la pared
const CERCA := 1.55                ## A esta distancia se despierta
const APRETAR := 0.6               ## Lo que tarda en soltarlo cuando se despierta
const MECHA := 2.0                 ## Lo que tarda agarrado a alguien
const MAXIMO := 6                  ## Puestos a la vez; al pasarse, se va el más viejo
const RONQUIDO := 2.8              ## Segundos de cada ronquido
const PROPULSADO := 1.5            ## Lo que se le ve volar después del pedo

var dueno: Jugador
var _abuelo: Node3D
var _lleva: Node3D                 ## Quien lo tiene agarrado
var _normal := Vector3.UP
var _aire := 0.0
var _humo := 0.0


func _ready() -> void:
	_bola.radius = RADIO
	_dibujo = Node3D.new()
	_dibujo.scale = Vector3.ONE * TALLA
	add_child(_dibujo)
	_abuelo = Abuelo.dibujar()
	_dibujo.add_child(_abuelo)
	for malla in _dibujo.find_children("*", "MeshInstance3D", true, false):
		malla.add_to_group("clavados")      # ni se tiñe con el enemigo ni para los disparos


func _physics_process(delta: float) -> void:
	_reloj += delta
	match _estado:
		"vuela":
			_abuelo.rotation.x -= 11.0 * delta
			Abuelo.volar(_abuelo, _reloj)
			velocidad.y -= PESA * delta
			if _reloj > VIDA:
				queue_free()
			else:
				_volar(delta)
		"puesto":
			_roncar(delta)
			if _reloj > ARMAR and _pasa_alguien():
				_estado = "salta"
				_reloj = 0.0
				Sonidos.tocar("queja", global_position, 14.0)
		"salta":
			Abuelo.apretar(_abuelo, minf(_reloj / APRETAR, 1.0), _reloj)
			if _reloj >= APRETAR:
				_soltarlo()
		"encima":
			var k := _reloj / MECHA
			Abuelo.agarrarse(_abuelo, minf(k * k, 1.0), _reloj)
			if k >= 1.0:
				_soltarlo()
		"propulsado":
			velocidad.y -= 9.0 * delta
			global_position += velocidad * delta
			_abuelo.rotate_x(-13.0 * delta)
			Abuelo.volar(_abuelo, _reloj)
			_humo -= delta
			if _humo <= 0.0:
				_humo = 0.045
				Polvareda.soltar(get_parent(), global_position, NubePedo.GAS, 2, 0.1, -velocidad * 0.1, 0.5)
			_dibujo.scale = Vector3.ONE * TALLA * clampf((PROPULSADO - _reloj) * 4.0, 0.01, 1.0)
			if _reloj >= PROPULSADO:
				queue_free()


func _roncar(delta: float) -> void:
	if _aire <= 0.0:
		Sonidos.tocar("ronquido", global_position, 3.0)
	_aire += delta / RONQUIDO
	if _aire >= 1.0:
		_aire = 0.0
	Abuelo.dormir(_abuelo, _aire)
	# Se balancea un poco al caer
	_dibujo.rotation.z = 0.35 * exp(-5.0 * _reloj) * sin(_reloj * 22.0)


func _pasa_alguien() -> bool:
	for p: Node3D in get_tree().get_nodes_in_group("pavos"):
		var pies := p.global_position
		var cuerpo := Geometry3D.get_closest_point_to_segment(global_position, pies + Vector3.UP * 0.3, pies + Vector3.UP * 1.2)
		if cuerpo.distance_to(global_position) - 0.4 > CERCA:
			continue
		var rayo := PhysicsRayQueryParameters3D.create(global_position + _normal * 0.15, cuerpo, 1)
		if get_world_3d().direct_space_state.intersect_ray(rayo).is_empty():
			return true
	return false


func _pegar_a_enemigo(golpe: Dictionary) -> void:
	var rumbo := velocidad.normalized()
	var normal: Vector3 = golpe.normal
	if normal.dot(rumbo) > 0.0:
		normal = -normal
	_abrazar(golpe.punto, (normal - rumbo * 0.6).normalized(), golpe.quien)
	reparent((golpe.malla as Node3D).get_parent())
	_encima(golpe.quien)
	_lleva.call("recibir_dano", 0, rumbo * 0.5)
	if _lleva.has_method("cegar"):
		_lleva.call("cegar", MECHA)


func _pegar_a_pared(contra: Node3D, punto: Vector3, normal: Vector3) -> void:
	if contra and contra.has_method("recibir_dano"):
		_abrazar(punto, normal, contra)
		reparent(contra)
		_encima(contra)
		return
	_sentar(punto, normal)
	_estado = "puesto"
	var puestos := get_tree().get_nodes_in_group("abuelos")
	if puestos.size() >= MAXIMO:
		(puestos[0] as AbueloSiesta)._marcharse()
	add_to_group("abuelos")


## La silla, con las patas en el suelo o en el techo, o con el respaldo en la pared.
func _sentar(punto: Vector3, normal: Vector3) -> void:
	var rumbo := velocidad.normalized()
	_clavarse(punto)
	_normal = normal
	_abuelo.rotation = Vector3.ZERO
	global_position = punto
	if absf(normal.y) > 0.6:
		# De cara a quien lo tira
		var frente := -(rumbo - normal * rumbo.dot(normal))
		if frente.length() < 0.05:
			frente = normal.cross(Vector3.RIGHT)
		_mirar(frente, normal)
		_abuelo.position = Vector3(0, Abuelo.ALTO, 0)
	else:
		_mirar(normal, Vector3.UP)
		_abuelo.position = Vector3(0, 0, Abuelo.FONDO + 0.01)
	global_position += normal * 0.02


## De cara al cuerpo del que lo lleva. Si cae encima de la cabeza, se le sienta arriba.
func _abrazar(punto: Vector3, normal: Vector3, quien: Node3D) -> void:
	_clavarse(punto)
	_normal = normal
	_abuelo.rotation = Vector3.ZERO
	global_position = punto
	var plano := Vector3(normal.x, 0, normal.z)
	if normal.y > 0.8 or plano.length() < 0.1:
		_mirar(-quien.global_basis.z, Vector3.UP)
		_abuelo.position = Vector3.ZERO
	else:
		_mirar(-plano, Vector3.UP)
		_abuelo.position = Vector3(0, -0.12, -0.11)


## El abuelo mira hacia +Z.
func _mirar(frente: Vector3, arriba: Vector3) -> void:
	var z := frente.normalized()
	var x := arriba.cross(z).normalized()
	global_basis = Basis(x, z.cross(x).normalized(), z)


func _encima(quien: Node3D) -> void:
	_estado = "encima"
	_lleva = quien
	Sonidos.seguir("apreton", self, 16.0)


func _soltarlo() -> void:
	remove_from_group("abuelos")
	var mundo: Node = get_tree().current_scene if get_tree().current_scene else get_tree().root
	NubePedo.soltar(mundo, global_position + _normal * 0.3, dueno, _lleva if is_instance_valid(_lleva) else null)
	if get_parent() != mundo:
		reparent(mundo)
	_estado = "propulsado"
	_reloj = 0.0
	velocidad = _normal * 3.5 + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
	velocidad.y = 9.5 if _normal.y > -0.6 else -2.0
	Sonidos.seguir("queja", self, 14.0)


## El que sobra cuando hay demasiados puestos.
func _marcharse() -> void:
	remove_from_group("abuelos")
	Polvareda.soltar(get_parent(), global_position, ["eceae4", "c3c9d0"], 6, 0.1)
	queue_free()
