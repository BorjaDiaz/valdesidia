class_name Partido
extends Node3D
## El balón con el que juegan los jabatos. Rueda por la calle a cabezazos hasta que llegas; entonces se para
## y se puede coger.

var mapa: Mapa
var campo := Rect2()               ## En coordenadas del plano: u, d
var _v := Vector3.ZERO
var _malla: MeshInstance3D
var _cada := 0.0
var _parado := false


func _ready() -> void:
	_malla = MeshInstance3D.new()
	_malla.mesh = Balon.esfera(0.26)
	_malla.material_override = Balon.material()
	add_child(_malla)


func parar() -> void:
	if _parado:
		return
	_parado = true
	_malla.visible = false
	mapa._poner_objeto("balon", position + Vector3.UP * 0.25)


func _physics_process(delta: float) -> void:
	if _parado:
		return
	_cada -= delta
	if _cada <= 0.0:
		for p: EnemigoPavo in get_tree().get_nodes_in_group("pavos"):
			if p.ocio == "pelota" and p.global_position.distance_to(global_position) < 0.95:
				_cada = 0.45
				# Cabezazo hacia el centro, mal dirigido
				var centro := Vector3(-campo.get_center().x, 0, -campo.get_center().y)
				var va := (centro - position) * Vector3(1, 0, 1)
				_v = (va.normalized() + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-0.7, 0.7))).normalized() * randf_range(6.0, 10.0)
				Sonidos.tocar("bote", global_position, 5.0)
				break
	position += _v * delta
	_v = _v.move_toward(Vector3.ZERO, 3.2 * delta)
	if -position.x < campo.position.x or -position.x > campo.end.x:
		_v.x = -_v.x
		position.x = -clampf(-position.x, campo.position.x, campo.end.x)
	if -position.z < campo.position.y or -position.z > campo.end.y:
		_v.z = -_v.z
		position.z = -clampf(-position.z, campo.position.y, campo.end.y)
	if _v.length() > 0.1:
		_malla.rotate(_v.normalized().cross(Vector3.DOWN).normalized(), _v.length() * delta / 0.26)
