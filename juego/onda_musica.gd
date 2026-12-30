class_name OndaMusica
extends Node3D
## Notas y anillos de colores que salen del radiocasete. Solo es dibujo.

const VIDA := 0.95

static var _aro: TorusMesh
static var _bola: SphereMesh

var _reloj := 0.0
var _piezas: Array[Node3D] = []
var _hacia: Array[Vector3] = []
var _crece: Array[Vector2] = []    ## Escala al empezar y al acabar
var _sale: Array[float] = []
var _vida := VIDA


## Chorro hacia delante, para el Pasodoble.
static func chorro(padre: Node3D, desde: Vector3, frente: Vector3) -> void:
	var o := _nueva(padre, desde)
	var lado := frente.cross(Vector3.UP).normalized()
	var alto := lado.cross(frente)
	var plano := Basis(lado, frente, lado.cross(frente))
	for i in 4:
		var aro := o._anillo(Radiocasete.COLORES[i])
		aro.basis = plano
		o._meter(aro, frente * 9.0, Vector2(0.12, 2.3), i * 0.11)
	for i in 11:
		var a := TAU * i / 11.0
		var abre := (lado * cos(a) + alto * sin(a) * 0.6) * randf_range(0.8, 3.4)
		o._meter(o._nota(Radiocasete.COLORES[i % 4], i % 3 == 0), frente * randf_range(5.0, 9.5) + abre, Vector2(0.6, 1.5), randf_range(0.0, 0.4))
	o._vida = VIDA + 0.4


## Anillo por el suelo y un par de notas que suben, en cada golpe de la Verbena.
static func circulo(padre: Node3D, donde: Vector3, radio: float, golpe: int) -> void:
	var o := _nueva(padre, donde)
	var aro := o._anillo(Radiocasete.COLORES[posmod(golpe, 4)])
	aro.position.y = 0.06
	o._meter(aro, Vector3.ZERO, Vector2(0.4, radio), 0.0)
	for i in 3:
		var a := randf() * TAU
		var n := o._nota(Radiocasete.COLORES[posmod(golpe + i, 4)], i == 1)
		n.position = Vector3(cos(a) * 0.3, 0.6, sin(a) * 0.3)
		o._meter(n, Vector3(cos(a) * 1.5, 2.0, sin(a) * 1.5), Vector2(0.7, 1.5), i * 0.08)


static func humo(padre: Node3D, donde: Vector3) -> void:
	var o := _nueva(padre, donde)
	for i in 6:
		var a := TAU * i / 6.0
		var b := o._malla(_esfera(), "6b6660")
		o._meter(b, Vector3(cos(a) * 0.8, 0.9, sin(a) * 0.8), Vector2(0.28, 0.05), 0.0)


static func _nueva(padre: Node3D, donde: Vector3) -> OndaMusica:
	var o := OndaMusica.new()
	padre.add_child(o)
	o.global_position = donde
	return o


func _meter(pieza: Node3D, hacia: Vector3, crece: Vector2, sale: float) -> void:
	_piezas.append(pieza)
	_hacia.append(hacia)
	_crece.append(crece)
	_sale.append(sale)
	pieza.visible = false


func _malla(forma: Mesh, color: String, padre: Node3D = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = forma
	m.material_override = Croqueta.luz(Color(color))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(m)
	return m


func _anillo(color: String) -> MeshInstance3D:
	if _aro == null:
		_aro = TorusMesh.new()
		_aro.inner_radius = 0.95
		_aro.outer_radius = 1.0
		_aro.rings = 28
		_aro.ring_segments = 5
	return _malla(_aro, color)


static func _esfera() -> SphereMesh:
	if _bola == null:
		_bola = SphereMesh.new()
		_bola.radius = 1.0
		_bola.height = 2.0
		_bola.radial_segments = 8
		_bola.rings = 4
	return _bola


## Negra o, con `doble`, dos corcheas unidas. Siempre mira a la cámara.
func _nota(color: String, doble: bool) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	for i in (2 if doble else 1):
		var x := 0.14 * i
		var cabeza := _malla(_esfera(), color, n)
		cabeza.scale = Vector3(0.065, 0.048, 0.04)
		cabeza.position = Vector3(x, 0, 0)
		cabeza.rotation.z = 0.4
		_palo(n, color, Vector3(0.018, 0.2, 0.018), Vector3(x + 0.053, 0.1, 0))
	if doble:
		_palo(n, color, Vector3(0.158, 0.04, 0.018), Vector3(0.123, 0.195, 0))
	else:
		_palo(n, color, Vector3(0.07, 0.035, 0.018), Vector3(0.085, 0.18, 0))
	return n


func _palo(n: Node3D, color: String, tam: Vector3, donde: Vector3) -> void:
	var b := BoxMesh.new()
	b.size = tam
	_malla(b, color, n).position = donde


func _process(delta: float) -> void:
	_reloj += delta
	var camara := get_viewport().get_camera_3d()
	for i in _piezas.size():
		var p := _piezas[i]
		var k := (_reloj - _sale[i]) / VIDA
		p.visible = k > 0.0 and k < 1.0
		if not p.visible:
			continue
		p.position += _hacia[i] * delta
		var talla := lerpf(_crece[i].x, _crece[i].y, 1.0 - (1.0 - k) * (1.0 - k)) * minf((1.0 - k) * 5.0, 1.0)
		if p is MeshInstance3D and (p as MeshInstance3D).mesh == _aro:
			# El anillo no encoge al final: se afina hasta borrarse
			var fino := maxf(1.0 - k, 0.02)
			var radio := lerpf(_crece[i].x, _crece[i].y, 1.0 - (1.0 - k) * (1.0 - k))
			p.basis = p.basis.orthonormalized() * Basis.from_scale(Vector3(radio, 0.6 * fino, radio))
		elif camara:
			p.global_basis = camara.global_basis.orthonormalized() * Basis(Vector3.BACK, 0.35 * sin(_reloj * 9.0 + i)) * Basis.from_scale(Vector3.ONE * maxf(talla, 0.01))
	if _reloj > _vida:
		queue_free()
