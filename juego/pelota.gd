class_name Pelota
extends RigidBody3D
## Pelota de frontón: rebota en las paredes y hace daño mientras vaya rápida.

const DANO := 1
const VELOCIDAD_MINIMA := 5.0
var _malla: MeshInstance3D
var _ya_golpeados: Array[Node] = []


func _init() -> void:
	collision_layer = 0
	collision_mask = 1 | 4
	mass = 0.3
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = 0.75
	var forma := CollisionShape3D.new()
	forma.shape = SphereShape3D.new()
	(forma.shape as SphereShape3D).radius = 0.12
	add_child(forma)
	var malla := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.12
	esfera.height = 0.24
	esfera.radial_segments = 10
	esfera.rings = 5
	malla.mesh = esfera
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("eceae0")
	malla.material_override = m
	add_child(malla)
	_malla = malla
	body_entered.connect(_al_chocar)


func _ready() -> void:
	get_tree().create_timer(3.0, false).timeout.connect(queue_free)


func _al_chocar(cuerpo: Node) -> void:
	if cuerpo.has_method("recibir_dano") and cuerpo not in _ya_golpeados and linear_velocity.length() > VELOCIDAD_MINIMA:
		_ya_golpeados.append(cuerpo)
		cuerpo.call("recibir_dano", DANO, linear_velocity.normalized())
	elif linear_velocity.length() > 3.0:
		Sonidos.tocar("bote", global_position)


## Solo afecta al dibujo: la pelota sale de la mano y se junta enseguida con su
## trayectoria real, que sigue partiendo de la cruceta.
func dibujar_desde(punto: Vector3) -> void:
	_malla.position = punto - global_position
	create_tween().tween_property(_malla, "position", Vector3.ZERO, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
