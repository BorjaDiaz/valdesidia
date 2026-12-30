class_name HuevoFrito
extends Node3D
## El huevo ya estrellado: clara con puntilla y yema brillante. Se queda pegado y va resbalando.
## Mira a +Z.

const DURA := 5.0
const RESBALA := 0.035             ## Metros por segundo pared abajo

static var _clara: ArrayMesh
static var _materiales: Array[StandardMaterial3D] = []

var _reloj := 0.0
var _tam := 1.0
var _resbala := Vector3.ZERO


func _ready() -> void:
	if _clara == null:
		_materiales = [Croqueta.luz(Color("fbf7ea")), Croqueta.luz(Color("e0b56a")), Croqueta.luz(Color("ffb81c")), Croqueta.luz(Color.WHITE)]
		_clara = _hacer_clara()
	for i in 2:
		var c := _pieza(_clara, _materiales[1 - i], Vector3(0, 0, 0.004 + 0.006 * i))
		c.scale = Vector3(1.0, 1.0, 1.0) * (1.1 - 0.1 * i)
	var bola := SphereMesh.new()
	bola.radius = 1.0
	bola.height = 2.0
	bola.radial_segments = 12
	bola.rings = 6
	_pieza(bola, _materiales[2], Vector3(0.01, 0.005, 0.012)).scale = Vector3(0.062, 0.062, 0.035)
	_pieza(bola, _materiales[3], Vector3(-0.012, 0.03, 0.037)).scale = Vector3(0.015, 0.01, 0.007)
	rotation.z = randf() * TAU


func _pieza(forma: Mesh, m: Material, donde: Vector3) -> MeshInstance3D:
	var p := Radiocasete._poner(self, forma, m, donde)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_to_group("clavados")
	return p


## Contorno con goterones, como una estrella blanda.
static func _hacer_clara() -> ArrayMesh:
	const PUNTOS := 40
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in PUNTOS:
		for v: Vector3 in [Vector3.ZERO, _borde(i + 1, PUNTOS), _borde(i, PUNTOS)]:
			st.add_vertex(v)
	return st.commit()


static func _borde(i: int, puntos: int) -> Vector3:
	var a := TAU * (i % puntos) / puntos
	var r := 0.155 + 0.013 * sin(a * 7.0) + 0.02 * sin(a * 3.0 + 1.0) + 0.016 * sin(a * 5.0 + 2.0)
	return Vector3(cos(a), sin(a), 0) * r


func pegar(punto: Vector3, normal: Vector3, tam: float) -> void:
	_tam = tam
	var giro := rotation.z
	look_at_from_position(punto + normal * 0.012, punto - normal, Vector3.UP if absf(normal.y) < 0.99 else Vector3.RIGHT)
	if get_parent() is Node3D and absf(normal.y) < 0.6 and tam >= 1.0:
		_resbala = Vector3.DOWN * RESBALA
	rotate_object_local(Vector3.BACK, giro)
	_escalar(0.3)


## En plena cara, de frente y grande.
func a_la_cara(cabeza: Node3D) -> void:
	var craneo := cabeza.get_node("Craneo") as MeshInstance3D
	var caja := craneo.transform * craneo.get_aabb()
	transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, caja.get_center().y, caja.position.z - 0.05))
	_tam = 1.3
	_escalar(0.3)


func _escalar(k: float) -> void:
	basis = basis.orthonormalized().scaled(Vector3.ONE * maxf(_tam * k, 0.01))


func _process(delta: float) -> void:
	_reloj += delta
	if _reloj > DURA:
		queue_free()
		return
	global_position += _resbala * delta
	# Se abre de golpe, se pasa y vuelve; al final encoge
	var k := 1.0 + 0.45 * sin(minf(_reloj / 0.16, 1.0) * PI) if _reloj > 0.05 else _reloj / 0.05
	_escalar(minf(k, (DURA - _reloj) * 3.0))
