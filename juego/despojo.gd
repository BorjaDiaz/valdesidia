class_name Despojo
extends Node3D
## Una pieza que se le cae a alguien (un casco, una gorra): salta dando vueltas, bota y encoge.

const DURA := 1.8

var _v := Vector3.ZERO
var _giro := Vector3.ZERO
var _suelo := 0.0
var _reloj := 0.0


## Copia las mallas que se le pasan y las manda por los aires. Las de verdad las esconde quien llama.
static func soltar(padre: Node, mallas: Array, empuje: Vector3) -> void:
	var d := Despojo.new()
	padre.add_child(d)
	var centro: Vector3 = (mallas[0] as MeshInstance3D).global_transform * (mallas[0] as MeshInstance3D).get_aabb().get_center()
	d.global_position = centro
	for m: MeshInstance3D in mallas:
		var copia := MeshInstance3D.new()
		copia.mesh = m.mesh
		copia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.add_child(copia)
		copia.global_transform = m.global_transform
	var r := d.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(centro, centro + Vector3.DOWN * 6.0, 1))
	d._suelo = (r.position.y if not r.is_empty() else centro.y - 1.0) + 0.06
	d._v = empuje + Vector3(randf_range(-1, 1), randf_range(4.0, 5.5), randf_range(-1, 1))
	d._giro = Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)).normalized() * 14.0


func _process(delta: float) -> void:
	_reloj += delta
	_v.y -= 15.0 * delta
	global_position += _v * delta
	if global_position.y < _suelo:
		global_position.y = _suelo
		_v = Vector3(_v.x * 0.5, absf(_v.y) * 0.45, _v.z * 0.5)
		_giro *= 0.55
	if _giro.length() > 0.2:
		rotate(_giro.normalized(), _giro.length() * delta)
	scale = Vector3.ONE * clampf((DURA - _reloj) * 3.5, 0.01, 1.0)
	if _reloj >= DURA:
		queue_free()
