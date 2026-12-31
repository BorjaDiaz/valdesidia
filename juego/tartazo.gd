class_name Tartazo
extends Node3D
## Lo que pasa cuando una rata se estampa: se parte en dos y los trozos rebotan de la pared dando vueltas
## y deja una manchita rosa a grumos que se va enseguida, como las pirañas de la 64.
## Mira hacia +Y y tiene -Z hacia arriba de la pared.

const RADIO := 0.15
const GRUMOS := 13
const DURA := 1.3                  ## Segundos en la pared antes de irse
const SE_VA := 0.35
const CABEN := 16
const ROSA := Color("c4506f")
const OSCURO := Color("96304c")
const CACHOS_DURAN := 1.1
const PESA := 13.0

var _reloj := 0.0
var _material: StandardMaterial3D
var _mancha: MeshInstance3D
var _cachos: Array[Node3D] = []
var _v: Array[Vector3] = []
var _gira: Array[Vector3] = []
var _suelo := -100.0


static func dar(contra: Node3D, punto: Vector3, n: Vector3, arbol: SceneTree) -> void:
	var viejos := arbol.get_nodes_in_group("tartazos")
	if viejos.size() >= CABEN:
		viejos[0].queue_free()
	var t := Tartazo.new()
	arbol.current_scene.add_child(t)
	t.add_to_group("tartazos")
	var arriba := Vector3.UP - n * n.y
	if arriba.length() < 0.2:
		arriba = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	arriba = (arriba - n * arriba.dot(n)).normalized()
	# Cada una un pelo más afuera que la anterior, para que no parpadeen al cruzarse
	var capa := 0.004 + 0.0012 * (Engine.get_physics_frames() % 9)
	t.global_transform = Transform3D(Basis.looking_at(arriba, n), punto + n * capa)
	t._pintar(n)
	t._partir(punto, n)
	if contra is Cartel:
		t._mancha.reparent(contra)     # si el cartel se cae, se va con él


## Un grumo gordo en medio y otros alrededor, con huecos entre ellos.
func _pintar(n: Vector3) -> void:
	_material = Desatascador._color(Color.WHITE)
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in GRUMOS:
		var a := i * 2.4 + randf_range(-0.4, 0.4)
		var lejos := RADIO * sqrt(float(i) / GRUMOS) * randf_range(0.85, 1.3)
		var centro := Vector3(cos(a), 0, sin(a)) * lejos
		if _hay_pared(centro, n):
			_grumo(st, centro, RADIO * randf_range(0.3, 0.5) * (1.0 - 0.4 * lejos / RADIO), ROSA, 0.0)
	for i in 4:
		var a := randf() * TAU
		var centro := Vector3(cos(a), 0, sin(a)) * RADIO * randf_range(0.1, 0.6)
		if _hay_pared(centro, n):
			_grumo(st, centro, RADIO * randf_range(0.1, 0.17), OSCURO, 0.0007)
	_mancha = Radiocasete._poner(self, st.commit(), _material, Vector3.ZERO)
	_mancha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _grumo(st: SurfaceTool, centro: Vector3, radio: float, color: Color, alto: float) -> void:
	st.set_color(color)
	centro.y = alto
	var gira := randf() * TAU
	for k in 7:
		for p: float in [-1.0, k, k + 1.0]:
			var a := gira + TAU * p / 7.0
			st.add_vertex(centro if p < 0.0 else centro + Vector3(cos(a), 0, sin(a) * 0.85) * radio)


func _hay_pared(p: Vector3, n: Vector3) -> bool:
	var q := global_transform * p
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + n * 0.05, q - n * 0.06, 1)).is_empty()


## Solo dos trozos: la cabeza por un lado y el cuerpo con la cola por otro.
func _partir(punto: Vector3, n: Vector3) -> void:
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(punto + n * 0.2, punto + n * 0.2 + Vector3.DOWN * 12.0, 1))
	if r:
		_suelo = r.position.y + 0.05
	var rata := Rata.dibujar()
	var trozos: Array[Node3D] = [rata.get_node("Cabeza"), _cuerpo(rata.get_node("Cola"))]
	for trozo in trozos:
		if trozo.get_parent():
			trozo.owner = null
			trozo.get_parent().remove_child(trozo)
		add_child(trozo)
		trozo.top_level = true
		trozo.global_transform = Transform3D(Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU).scaled(Vector3.ONE * 1.25), punto + n * 0.12)
		var lado := n.cross(Vector3.UP)
		if lado.length() < 0.3:
			lado = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
		_cachos.append(trozo)
		_v.append(n * randf_range(0.8, 2.6) + lado.normalized() * randf_range(-2.6, 2.6) + Vector3.UP * randf_range(1.6, 4.2))
		_gira.append(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(9.0, 18.0))
	rata.free()


## El cuerpo sin cabeza, con el corte rosa. Se queda con la cola.
static func _cuerpo(cola: Node3D) -> Node3D:
	var t := Node3D.new()
	var media := SphereMesh.new()
	media.radius = 1.0
	media.height = 1.0
	media.is_hemisphere = true
	media.radial_segments = 10
	media.rings = 4
	Radiocasete._poner(t, media, Desatascador._color(Rata.GRIS), Vector3.ZERO).scale = Vector3(0.085, 0.2, 0.08)
	var corte := CylinderMesh.new()
	corte.top_radius = 1.0
	corte.bottom_radius = 1.0
	corte.height = 1.0
	corte.radial_segments = 10
	corte.rings = 1
	Radiocasete._poner(t, corte, Desatascador._color(ROSA.lightened(0.15)), Vector3.ZERO).scale = Vector3(0.078, 0.012, 0.073)
	for i: float in [-1.0, 1.0]:
		Radiocasete._palo(t, Desatascador._color(Rata.ROSA), Vector3(0.05 * i, 0.06, 0.06), Vector3(0.06 * i, 0.07, 0.125), 0.016)
	cola.owner = null
	cola.get_parent().remove_child(cola)
	cola.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.185, 0))
	t.add_child(cola)
	return t


func _process(delta: float) -> void:
	_reloj += delta
	var t := _reloj
	if t > DURA + SE_VA:
		if is_instance_valid(_mancha):
			_mancha.queue_free()
		queue_free()
		return
	if is_instance_valid(_mancha):
		_mancha.scale = Vector3.ONE * (minf(t / 0.05, 1.0) + 0.2 * sin(clampf((t - 0.03) / 0.15, 0.0, 1.0) * PI))
		if t > DURA:
			_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_material.albedo_color.a = 1.0 - (t - DURA) / SE_VA
	for i in _cachos.size():
		var c := _cachos[i]
		_v[i].y -= PESA * delta
		c.global_position += _v[i] * delta
		if c.global_position.y < _suelo and _v[i].y < 0.0:
			c.global_position.y = _suelo
			_v[i] = Vector3(_v[i].x * 0.5, -_v[i].y * 0.35, _v[i].z * 0.5)
			_gira[i] *= 0.4
		if _gira[i].length() > 0.1:
			c.global_rotate(_gira[i].normalized(), _gira[i].length() * delta)
		c.scale = Vector3.ONE * 1.25 * clampf((CACHOS_DURAN - t) * 5.0, 0.01, 1.0)
		c.visible = t < CACHOS_DURAN
