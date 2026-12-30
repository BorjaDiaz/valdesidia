class_name Pelota
extends RigidBody3D
## Bola de nieve: vuela con algo de caída y se deshace con lo primero que toca.
## La meada, además, salpica y da asco a los enemigos que estén cerca.

const DANO := 1
const DANO_MEADA := 2             ## Pega más, pero tarda casi el triple en estar lista
const RADIO := 0.12
const COLOR := Color("eceae0")
const COLOR_MEADA := Color("f2d21f")
const SALPICA := 2.3               ## Metros a los que llega el asco
const ASCO := 5.0                  ## Segundos que dura

var meada := false                 ## Se decide antes de añadirla a la escena
var _malla: MeshInstance3D
var _rumbo := Vector3.FORWARD
var _rota := false


func _init() -> void:
	collision_layer = 0
	collision_mask = 1 | 4
	mass = 0.3
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 2
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = 0.0
	var forma := CollisionShape3D.new()
	forma.shape = SphereShape3D.new()
	(forma.shape as SphereShape3D).radius = RADIO
	add_child(forma)
	_malla = MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = RADIO
	esfera.height = RADIO * 2.0
	esfera.radial_segments = 10
	esfera.rings = 5
	_malla.mesh = esfera
	var m := StandardMaterial3D.new()
	m.albedo_color = COLOR
	_malla.material_override = m
	add_child(_malla)


func _ready() -> void:
	if meada:
		(_malla.material_override as StandardMaterial3D).albedo_color = COLOR_MEADA
	get_tree().create_timer(3.0, false).timeout.connect(queue_free)


func _integrate_forces(fisica: PhysicsDirectBodyState3D) -> void:
	if _rota:
		return
	if fisica.get_contact_count() == 0:
		_rumbo = fisica.linear_velocity.normalized()
		return
	_rota = true
	_romper.call_deferred(fisica.get_contact_collider_object(0), fisica.get_contact_collider_position(0), fisica.get_contact_local_normal(0))


func _romper(contra: Object, punto: Vector3, normal: Vector3) -> void:
	var es_diana := is_instance_valid(contra) and contra.has_method("recibir_dano")
	var s := Salpicadura.new()
	get_parent().add_child(s)
	# En lo que se mueve o se cae no queda mancha: se quedaría flotando.
	s.reventar(punto, normal, not es_diana, meada)
	Sonidos.tocar("romper", punto)
	if es_diana:
		contra.call("recibir_dano", DANO_MEADA if meada else DANO, _rumbo)
	if meada:
		Sonidos.tocar("chof", punto)
		for e: Node3D in get_tree().get_nodes_in_group("enemigos"):
			if e.has_method("asquear") and (e.global_position + Vector3.UP * 0.7).distance_to(punto) < SALPICA:
				e.call("asquear", ASCO)
	queue_free()


## Solo afecta al dibujo: la pelota sale de la mano y se junta enseguida con su
## trayectoria real, que sigue partiendo de la cruceta.
func dibujar_desde(punto: Vector3) -> void:
	_malla.position = punto - global_position
	create_tween().tween_property(_malla, "position", Vector3.ZERO, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
