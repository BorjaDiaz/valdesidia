class_name Croqueta
extends Node3D
## Croqueta en vuelo. A puñados salen abiertas, así que pegan mucho de cerca y poco de lejos.
## La ardiendo va sola, por el aire, y estalla con lo primero que toca.

const PUNADO := 7                  ## Croquetas de cada puñado
const ABIERTO := 6.5               ## Grados que se abre el puñado
const VELOCIDAD := 25.0
const CAIDA := 9.0
const VELOCIDAD_ARDIENDO := 17.0
const CAIDA_ARDIENDO := 14.0
## Cuántas del mismo puñado tienen que dar a un enemigo para cada corazón que le quitan
const QUITAN := [1, 3, 5]
const RADIO := 0.06
const VIDA := 3.0
const COLOR := Color("c4802f")

static var _malla_croqueta: ArrayMesh
static var _forma_llama: SphereMesh

var ardiendo := false              ## Se decide antes de añadirla a la escena
var velocidad := Vector3.ZERO
var tanda := {}                    ## Lo comparten las del mismo puñado: enemigo -> cuántas le han dado
var dueno: Jugador
var _dibujo: Node3D
var _llama: Node3D
var _giro := Vector3.RIGHT
var _reloj := 0.0
var _bola := SphereShape3D.new()


func _ready() -> void:
	_bola.radius = RADIO
	_giro = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
	_dibujo = Node3D.new()
	add_child(_dibujo)
	var c := dibujar()
	c.scale = Vector3.ONE * (1.5 if ardiendo else 1.0)
	c.rotation = Vector3(randf(), randf(), randf()) * TAU
	c.name = "Masa"
	_dibujo.add_child(c)
	if ardiendo:
		_llama = llama()
		_llama.scale = Vector3.ONE * 1.6
		_dibujo.add_child(_llama)


## Croqueta suelta, de unos 17 cm, tumbada en X. Los bultos son el pan rallado.
static func dibujar() -> MeshInstance3D:
	if _malla_croqueta == null:
		var base := CapsuleMesh.new()
		base.radius = 0.047
		base.height = 0.17
		base.radial_segments = 9
		base.rings = 3
		var datos := base.get_mesh_arrays()
		var puntos: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
		for i in puntos.size():
			# Mismo bulto para los puntos que coinciden, o se abriría la costura
			var p := puntos[i].snappedf(0.001)
			puntos[i] *= 1.0 + 0.09 * sin(p.x * 310.0 + p.y * 190.0 + p.z * 420.0)
		datos[Mesh.ARRAY_VERTEX] = puntos
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		m.albedo_color = COLOR
		_malla_croqueta = ArrayMesh.new()
		_malla_croqueta.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
		_malla_croqueta.surface_set_material(0, m)
	var malla := MeshInstance3D.new()
	malla.mesh = _malla_croqueta
	malla.rotation.z = PI / 2.0
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return malla


## Fuego de dibujos: lenguas naranjas con otras amarillas dentro. Se mueve con avivar().
static func llama() -> Node3D:
	if _forma_llama == null:
		_forma_llama = SphereMesh.new()
		_forma_llama.radius = 1.0
		_forma_llama.height = 2.0
		_forma_llama.radial_segments = 7
		_forma_llama.rings = 4
	var todo := Node3D.new()
	for i in 6:
		var dentro := i >= 3
		var lengua := MeshInstance3D.new()
		lengua.mesh = _forma_llama
		lengua.material_override = luz(Color("ffd83a") if dentro else Color("f2611a"))
		lengua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lengua.position = Vector3([-0.05, 0.005, 0.055][i % 3], 0.0, 0.02 if dentro else 0.0)
		todo.add_child(lengua)
	avivar(todo, 0.0)
	return todo


static func avivar(fuego: Node3D, reloj: float) -> void:
	for i in fuego.get_child_count():
		var lengua := fuego.get_child(i) as MeshInstance3D
		var dentro := i >= 3
		var alto := (0.055 if dentro else 0.095) * (1.0 + 0.35 * sin(reloj * (19.0 + 5.0 * (i % 3)) + i * 2.1)) * (1.25 if i % 3 == 1 else 0.9)
		lengua.scale = Vector3(0.022 if dentro else 0.037, alto, 0.022 if dentro else 0.034)
		lengua.position.y = 0.025 + alto * 0.75
		lengua.rotation.z = 0.22 * sin(reloj * 13.0 + i * 1.7)


static func luz(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


## Solo afecta al dibujo: sale de la mano y se junta enseguida con su trayectoria real.
func dibujar_desde(punto: Vector3) -> void:
	_dibujo.position = punto - global_position
	create_tween().tween_property(_dibujo, "position", Vector3.ZERO, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func _physics_process(delta: float) -> void:
	_reloj += delta
	if _reloj > VIDA:
		queue_free()
		return
	(_dibujo.get_node("Masa") as Node3D).rotate(_giro, 14.0 * delta)
	if _llama:
		avivar(_llama, _reloj)
	velocidad.y -= (CAIDA_ARDIENDO if ardiendo else CAIDA) * delta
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
	if toque.is_empty():
		return
	_dar(instance_from_id(toque.collider_id) as Node3D, toque.point, toque.normal)


func _dar(contra: Node3D, punto: Vector3, normal: Vector3) -> void:
	set_physics_process(false)
	if ardiendo:
		var e := Estallido.new()
		get_parent().add_child(e)
		e.estallar(punto + normal * 0.12, dueno)
		queue_free()
		return
	var es_diana := contra != null and contra.has_method("recibir_dano")
	var s := Salpicadura.new()
	s.croqueta = true
	get_parent().add_child(s)
	s.reventar(punto, normal, not es_diana)
	# Un crujido por puñado y sitio, no siete a la vez
	var quien := contra.get_instance_id() if contra else 0
	var van: int = tanda.get(quien, 0) + 1
	tanda[quien] = van
	if van == 1 or van == 4:
		Sonidos.tocar("crujido", punto, 10.0)
	if es_diana and van in QUITAN:
		var rumbo := velocidad.normalized()
		if contra.is_in_group("pavos"):
			contra.call("recibir_dano", 1, rumbo, "golpe_pavo" if van == 1 else "")
		else:
			contra.call("recibir_dano", 1, rumbo)
	queue_free()
