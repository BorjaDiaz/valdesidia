class_name LataFabada
extends Node3D
## La lata de fabada en vuelo: bota y rueda como una granada, se va hinchando y revienta en un pedo.
## Si da a alguien o a un cartel, revienta en el acto.

const VELOCIDAD := 16.0
const SUBE := 3.2
const CAIDA := 20.0
const BOTE := 0.46                 ## Velocidad que conserva en cada bote
const MECHA := 1.45
const RADIO := 0.13
const TALLA := 1.7

var velocidad := Vector3.ZERO
var dueno: Jugador
var _dibujo: Node3D
var _lata: Node3D
var _reloj := 0.0
var _humo := 0.0
var _giro := Vector3.RIGHT
var _bola := SphereShape3D.new()


func _ready() -> void:
	_bola.radius = RADIO
	_dibujo = Node3D.new()
	add_child(_dibujo)
	_lata = Fabada.lata()
	_lata.scale = Vector3.ONE * TALLA
	_dibujo.add_child(_lata)


## Solo afecta al dibujo: sale de la mano y se junta enseguida con su trayectoria real.
func dibujar_desde(punto: Vector3) -> void:
	_dibujo.position = punto - global_position
	create_tween().tween_property(_dibujo, "position", Vector3.ZERO, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func _physics_process(delta: float) -> void:
	_reloj += delta
	if _reloj >= MECHA:
		_reventar()
		return
	velocidad.y -= CAIDA * delta
	var plano := Vector3(velocidad.x, 0, velocidad.z)
	if plano.length() > 0.2:
		_giro = Vector3.UP.cross(plano).normalized()
	_lata.global_rotate(_giro, (velocidad.length() * 0.9 + 1.0) * delta)
	# Cada vez más hinchada y con más prisa
	var k := _reloj / MECHA
	_lata.scale = Vector3.ONE * TALLA * (1.0 + 0.3 * k * k + 0.12 * k * sin(_reloj * _reloj * 28.0))
	(_lata.get_node("Tapa") as Node3D).rotation.x = -0.6 - 0.5 * absf(sin(_reloj * 26.0))
	_humo -= delta
	if _humo <= 0.0 and _reloj > 0.12:
		_humo = 0.07
		Polvareda.soltar(get_parent(), global_position, Fabada.GAS, 1, 0.09 + 0.06 * k, Vector3.UP * 0.4, 0.45)
	var paso := velocidad * delta
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _bola
	q.collision_mask = 1 | 4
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
	if contra and contra.has_method("recibir_dano"):
		_reventar()
		return
	var normal: Vector3 = toque.normal
	# Siempre un poco separada: si empieza metida en el suelo, lo atraviesa
	global_position = toque.point + normal * (RADIO + 0.015)
	var choque := -velocidad.dot(normal)
	if choque <= 0.0:
		return
	velocidad = velocidad.bounce(normal) * BOTE
	if choque > 1.6:
		Sonidos.tocar("lata", global_position, 9.0)
	elif normal.y > 0.6:
		velocidad.y = 0.0


func _reventar() -> void:
	set_physics_process(false)
	NubePedo.soltar(get_parent(), global_position + Vector3.UP * 0.25, dueno)
	# Salen volando las alubias
	Polvareda.soltar(get_parent(), global_position + Vector3.UP * 0.2, ["f4ead2", "c9702c", "f4ead2", "a5281c"], 18, 0.07, Vector3.UP * 5.0, 0.8)
	queue_free()
