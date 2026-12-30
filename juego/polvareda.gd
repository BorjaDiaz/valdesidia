class_name Polvareda
extends Node3D
## Nube de dibujos: bolas que se abren y encogen.

var _reloj := 0.0
var _dura := 0.5
var _bolas: Array[MeshInstance3D] = []
var _hacia: Array[Vector3] = []
var _talla: Array[float] = []


static func soltar(padre: Node, punto: Vector3, colores: Array, cuantas := 8, talla := 0.2, empuje := Vector3.ZERO, dura := 0.5) -> void:
	var p := Polvareda.new()
	p._dura = dura
	padre.add_child(p)
	p.global_position = punto
	var forma := SphereMesh.new()
	forma.radius = 1.0
	forma.height = 2.0
	forma.radial_segments = 8
	forma.rings = 4
	for i in cuantas:
		var m := Radiocasete._poner(p, forma, Croqueta.luz(Color(colores[i % colores.size()])), Vector3.ZERO)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p._bolas.append(m)
		p._hacia.append(Vector3(randf_range(-1, 1), randf_range(-0.1, 1), randf_range(-1, 1)).normalized() * randf_range(3.0, 7.0) * talla + empuje * randf_range(0.4, 1.2))
		p._talla.append(talla * randf_range(0.6, 1.2))
	p._process(0.0)


func _process(delta: float) -> void:
	_reloj += delta
	var k := _reloj / _dura
	if k >= 1.0:
		queue_free()
		return
	for i in _bolas.size():
		_bolas[i].position = _hacia[i] * (1.0 - pow(1.0 - k, 2.0)) * _dura
		_bolas[i].scale = Vector3.ONE * maxf(_talla[i] * (0.5 + 1.6 * k) * (1.0 - k * k), 0.001)
