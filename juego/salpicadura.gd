class_name Salpicadura
extends Node3D
## Bola de nieve rota: un golpe blanco, trozos que saltan y una mancha en la pared.

const TROZOS := 8
const TROZOS_MEADA := 22           ## Más y más pequeños: salpica
const VIDA_TROZO := 0.6
const VIDA_MANCHA := 1.6
const VIDA_MEADA := 5.0
const GRAVEDAD := 12.0

static var _forma: SphereMesh
static var _nieve: StandardMaterial3D
static var _amarilla: StandardMaterial3D
static var _bechamel: StandardMaterial3D
static var _migas: StandardMaterial3D
static var _cascara: StandardMaterial3D
static var _yema: StandardMaterial3D

var croqueta := false              ## Migas y bechamel en vez de nieve. Se pone antes de reventar()
var huevo := false                 ## Cáscara y yema
var _material: StandardMaterial3D
var _vida_mancha := VIDA_MANCHA

var _reloj := 0.0
var _golpe: MeshInstance3D
var _mancha: Node3D
var _trozos: Array[MeshInstance3D] = []
var _velocidades: Array[Vector3] = []
var _tamanos: Array[Vector3] = []


func reventar(punto: Vector3, normal: Vector3, con_mancha: bool, meada := false) -> void:
	if _forma == null:
		_forma = SphereMesh.new()
		_forma.radius = 1.0
		_forma.height = 2.0
		_forma.radial_segments = 6
		_forma.rings = 3
		_nieve = StandardMaterial3D.new()
		_nieve.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED      # blanca también a la sombra
		_nieve.albedo_color = Color("eef3f8")
		_amarilla = _nieve.duplicate()
		_amarilla.albedo_color = Color("f4d72c")
		_bechamel = _nieve.duplicate()
		_bechamel.albedo_color = Color("f7ecd0")
		_migas = _nieve.duplicate()
		_migas.albedo_color = Croqueta.COLOR
		_cascara = _nieve.duplicate()
		_cascara.albedo_color = Color("eec397")
		_yema = _nieve.duplicate()
		_yema.albedo_color = Color("ffb81c")
	_material = _bechamel if croqueta else (_amarilla if meada else _nieve)
	if meada:
		_vida_mancha = VIDA_MEADA
	global_position = punto + normal * 0.03
	var lado := normal.cross(Vector3.RIGHT if absf(normal.y) > 0.9 else Vector3.UP).normalized()
	var alto := lado.cross(normal)
	_golpe = _pieza(self, Vector3.ONE * 0.1)
	var cuantos := TROZOS_MEADA if meada else (14 if huevo else TROZOS)
	for i in cuantos:
		if croqueta:
			_material = _bechamel if i % 3 == 0 else _migas
		elif huevo:
			_material = [_cascara, _nieve, _cascara, _yema][i % 4]
		var a := TAU * (i + randf()) / cuantos
		var fuera := (lado * cos(a) + alto * sin(a)) * randf_range(0.8, 2.4)
		_velocidades.append(fuera + normal * randf_range(0.8, 2.6) + Vector3.UP * randf_range(0.8, 2.2))
		_tamanos.append(Vector3(randf_range(0.6, 1.2), randf_range(0.6, 1.2), randf_range(0.6, 1.2)) * randf_range(0.045, 0.095) * (0.62 if meada or croqueta or huevo else 1.0))
		_trozos.append(_pieza(self, _tamanos[i]))
	if croqueta:
		_material = _bechamel
	if con_mancha:
		# Varios pegotes aplastados contra la superficie
		_mancha = Node3D.new()
		add_child(_mancha)
		_mancha.basis = Basis(lado, normal, lado.cross(normal))
		for i in (2 if croqueta else 5):
			var p := _pieza(_mancha, Vector3(randf_range(0.07, 0.13), 0.02, randf_range(0.07, 0.13)) * (1.5 if i == 0 else 1.0))
			if i > 0:
				var d := Vector2.from_angle(randf() * TAU) * randf_range(0.1, 0.22)
				p.position = Vector3(d.x, 0.0, d.y)


func _pieza(padre: Node3D, tam: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = _forma
	m.material_override = _material
	m.scale = tam
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(m)
	return m


func _process(delta: float) -> void:
	_reloj += delta
	# El golpe se hincha y desaparece en una décima
	var g := _reloj / 0.1
	_golpe.visible = g < 1.0
	_golpe.scale = Vector3.ONE * lerpf(0.16, 0.34, minf(g, 1.0))
	var k := _reloj / VIDA_TROZO
	for i in _trozos.size():
		_velocidades[i].y -= GRAVEDAD * delta
		_trozos[i].position += _velocidades[i] * delta
		_trozos[i].scale = _tamanos[i] * maxf(1.0 - k * k, 0.01)
		_trozos[i].visible = k < 1.0
	if _mancha:
		var f := clampf((_reloj - _vida_mancha * 0.6) / (_vida_mancha * 0.4), 0.0, 0.99)
		_mancha.scale = Vector3.ONE * (1.0 - f)
	if _reloj > (_vida_mancha if _mancha else VIDA_TROZO):
		queue_free()
