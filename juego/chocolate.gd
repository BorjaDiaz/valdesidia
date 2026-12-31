class_name Chocolate
extends Node3D
## Un trago del chorro de chocolate hirviendo. Salen tan seguidos que parecen un chorro. Llega cerca,
## quema al que pilla, que pega saltos sin atacar, y lo deja mojado: los churros le quitan el doble.

const RAPIDO := 13.0
const CAIDA := 13.0
const RADIO := 0.09
const VIDA := 1.4
const QUEMA_CADA := 6              ## Tragos que hacen falta para un corazón
const ESCUECE := 1.3
const MOJADO := 4.0                ## Segundos que sigue mojado
const MANCHA := 2.6
const MAXIMO := 60                 ## Manchas a la vez
const COLORES := ["4a2413", "5c2f19", "3b1b0e"]

static var _forma: SphereMesh
static var _materiales: Array[StandardMaterial3D] = []

var velocidad := Vector3.ZERO
var _malla: MeshInstance3D
var _dibujo: Node3D
var _reloj := 0.0
var _manchando := false
var _talla := Vector3.ONE
var _bola := SphereShape3D.new()


static func mojado(quien: Node) -> bool:
	return Time.get_ticks_msec() < (quien.get_meta("chocolate", 0) as int)


static func _gota(cual: int) -> MeshInstance3D:
	if _forma == null:
		_forma = SphereMesh.new()
		_forma.radius = 1.0
		_forma.height = 2.0
		_forma.radial_segments = 8
		_forma.rings = 4
		for c: String in COLORES:
			_materiales.append(Desatascador._color(Color(c)))
	var m := MeshInstance3D.new()
	m.mesh = _forma
	m.material_override = _materiales[cual % 3]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_to_group("clavados")
	return m


func _ready() -> void:
	_bola.radius = RADIO
	_dibujo = Node3D.new()
	add_child(_dibujo)
	_malla = _gota(randi())
	_malla.scale = Vector3(0.05, 0.05, 0.36)
	_dibujo.add_child(_malla)


func apuntar() -> void:
	look_at(global_position + velocidad, Vector3.UP if absf(velocidad.normalized().y) < 0.99 else Vector3.RIGHT)


## Solo afecta al dibujo: sale de la boquilla y se junta enseguida con su trayectoria real.
func dibujar_desde(punto: Vector3) -> void:
	_dibujo.position = to_local(punto)
	create_tween().tween_property(_dibujo, "position", Vector3.ZERO, 0.16)


func _physics_process(delta: float) -> void:
	_reloj += delta
	if _manchando:
		_malla.scale = _talla * clampf((MANCHA - _reloj) * 2.5, 0.01, 1.0)
		if _reloj >= MANCHA:
			queue_free()
		return
	if _reloj > VIDA:
		queue_free()
		return
	velocidad.y -= CAIDA * delta
	apuntar()
	# Se abre al alejarse
	var gordo := 0.06 + 0.045 * minf(_reloj * 2.2, 1.0)
	_malla.scale = Vector3(gordo, gordo, maxf(0.5 - 0.35 * _reloj, 0.2))
	var paso := velocidad * delta
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _bola
	q.collision_mask = 1 | 4
	q.transform.origin = global_position
	q.motion = paso
	var espacio := get_world_3d().direct_space_state
	var tramo := espacio.cast_motion(q)
	global_position += paso * tramo[1]
	if tramo[1] >= 1.0:
		return
	q.transform.origin = global_position
	q.motion = Vector3.ZERO
	q.margin = 0.03
	var toque := espacio.get_rest_info(q)
	if not toque.is_empty():
		_mojar(instance_from_id(toque.collider_id) as Node3D, toque.point, toque.normal)


func _mojar(contra: Node3D, punto: Vector3, normal: Vector3) -> void:
	_manchando = true
	_reloj = 0.0
	var puestas := get_tree().get_nodes_in_group("chocolates")
	if puestas.size() >= MAXIMO:
		puestas[0].remove_from_group("chocolates")
		puestas[0].queue_free()
	add_to_group("chocolates")
	_dibujo.position = Vector3.ZERO
	var vivo := contra != null and contra.is_in_group("pavos")
	# En el cuerpo, un pegote metido hacia dentro, que la cápsula es más gorda que el dibujo
	global_position = punto - normal * (0.12 if vivo else 0.0)
	look_at(global_position + normal, Vector3.UP if absf(normal.y) < 0.99 else Vector3.RIGHT)
	var ancho := randf_range(0.09, 0.15)
	_talla = Vector3(ancho, ancho * randf_range(0.9, 1.5), 0.07) if vivo else Vector3(ancho * 1.6, ancho * 1.4, 0.018)
	_malla.scale = _talla
	if randf() < 0.4:
		Polvareda.soltar(get_parent(), punto, ["e9e2da", "4a2413"], 3, 0.05, Vector3.UP * 0.7, 0.55)
	if contra == null or not contra.has_method("recibir_dano"):
		return
	var modelo := contra.find_child("Raiz", true, false) as Node3D
	reparent(modelo if modelo else contra)
	contra.set_meta("chocolate", Time.get_ticks_msec() + int(MOJADO * 1000.0))
	var van: int = contra.get_meta("tragos", 0) + 1
	contra.set_meta("tragos", van % QUEMA_CADA)
	if van % QUEMA_CADA == 1 and contra.has_method("escocer"):
		contra.call("escocer", ESCUECE)
		Sonidos.tocar("quemar", punto, 9.0)
	if van >= QUEMA_CADA:
		contra.call("recibir_dano", 1, Vector3(velocidad.x, 0, velocidad.z).normalized() * 0.3)
