class_name Sello
extends Node3D
## El tampón de la aduana, en vuelo. Donde da, deja escrito DENEGADO.

const VELOCIDAD := 15.0
const CAIDA := 3.0
const DANO := 10
const MARCA := 12.0                ## Segundos que aguanta la marca en la pared

static var marcas: Array[Node3D] = []

var velocidad := Vector3.ZERO
var objetivo: Jugador
var _reloj := 0.0


func _ready() -> void:
	add_child(dibujar())


static func dibujar() -> Node3D:
	var n := Node3D.new()
	Pintura.tubo(n, Pintura.mat(Color("5b3a22"), "madera"), Vector3.ZERO, Vector3(0, 0.1, 0), 0.19, 0.17, 10)
	Pintura.tubo(n, Pintura.mat(Color("c8382e")), Vector3(0, -0.035, 0), Vector3.ZERO, 0.18, 0.18, 10)
	Pintura.tubo(n, Pintura.mat(Color("8c5a34"), "madera"), Vector3(0, 0.1, 0), Vector3(0, 0.3, 0), 0.05, 0.065, 8)
	Pintura.tubo(n, Pintura.mat(Color("8c5a34"), "madera"), Vector3(0, 0.3, 0), Vector3(0, 0.42, 0), 0.1, 0.06, 8)
	return n


func _physics_process(delta: float) -> void:
	_reloj += delta
	velocidad.y -= CAIDA * delta
	var antes := global_position
	var ahora := antes + velocidad * delta
	rotate_object_local(Vector3.RIGHT, -13.0 * delta)
	if objetivo and objetivo.vivo:
		var pecho := objetivo.global_position + Vector3.UP * 0.75
		if Geometry3D.get_closest_point_to_segment(pecho, antes, ahora).distance_to(pecho) < 0.62:
			objetivo.recibir_dano(DANO, velocidad.normalized() * 0.6)
			objetivo.sellado.emit()
			Sonidos.tocar("sello")
			queue_free()
			return
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(antes, ahora, 1))
	if not r.is_empty():
		_marcar(r.position, r.normal)
		Sonidos.tocar("sello", r.position, 10.0)
		queue_free()
		return
	global_position = ahora
	if _reloj > 4.0:
		queue_free()


func _marcar(punto: Vector3, normal: Vector3) -> void:
	var l := Label3D.new()
	l.text = "DENEGADO"
	l.font_size = 64
	l.outline_size = 0
	l.modulate = Color("c8281e")
	l.pixel_size = 0.0036
	l.double_sided = false
	var caja := Node3D.new()
	get_parent().add_child(caja)
	var arriba := Vector3.UP if absf(normal.y) < 0.9 else Vector3(velocidad.x, 0, velocidad.z).normalized()
	caja.look_at_from_position(punto + normal * 0.035, punto - normal, arriba)
	l.rotation.z = randf_range(-0.35, 0.35)
	caja.add_child(l)
	marcas = marcas.filter(func(m: Variant) -> bool: return is_instance_valid(m))
	marcas.append(caja)
	if marcas.size() > 14:
		(marcas.pop_front() as Node3D).queue_free()
	var t := caja.create_tween()
	t.tween_property(caja, "scale", Vector3.ONE, 0.1).from(Vector3.ONE * 1.6)
	t.tween_interval(MARCA)
	t.tween_callback(caja.queue_free)
