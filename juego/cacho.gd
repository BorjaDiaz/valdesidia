class_name Cacho
extends Node3D
## Los trozos de barro de un botijo roto: saltan, botan una vez y desaparecen.

const DURA := 1.5

var _trozos: Array[MeshInstance3D] = []
var _v: Array[Vector3] = []
var _suelo := -100.0
var _reloj := 0.0


static func reventar(padre: Node, punto: Vector3) -> void:
	var c := Cacho.new()
	padre.add_child(c)
	c.global_position = punto
	var r := c.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(punto, punto + Vector3.DOWN * 5.0, 1))
	if not r.is_empty():
		c._suelo = c.to_local(r.position).y + 0.03
	for i in 16:
		var a := randf() * TAU
		var forma := PrismMesh.new()
		forma.size = Vector3(randf_range(0.12, 0.26), randf_range(0.1, 0.22), 0.035)
		forma.left_to_right = randf()
		var m := Radiocasete._poner(c, forma, Desatascador._color(Experimento.BARRO.darkened(randf_range(0.0, 0.3))), Vector3(cos(a), randf_range(-1, 1), sin(a)) * 0.2)
		m.rotation = Vector3(randf(), randf(), randf()) * TAU
		c._trozos.append(m)
		c._v.append(Vector3(cos(a), 0, sin(a)) * randf_range(1.2, 4.0) + Vector3.UP * randf_range(1.5, 5.0))


func _process(delta: float) -> void:
	_reloj += delta
	for i in _trozos.size():
		var m := _trozos[i]
		_v[i].y -= 14.0 * delta
		m.position += _v[i] * delta
		if m.position.y < _suelo:
			m.position.y = _suelo
			_v[i] = Vector3(_v[i].x * 0.4, absf(_v[i].y) * 0.3, _v[i].z * 0.4)
		else:
			m.rotate_x(_v[i].z * 2.5 * delta)
			m.rotate_z(-_v[i].x * 2.5 * delta)
		m.scale = Vector3.ONE * clampf((DURA - _reloj) * 3.0, 0.01, 1.0)
	if _reloj > DURA:
		queue_free()
