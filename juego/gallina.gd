@tool
class_name Gallina
extends RefCounted
## Gallina ponedora de corral, hecha con formas sencillas. La cabeza mira a +Z y el culo a -Z,
## que es por donde dispara. Los nodos Cabeza, Cola, AlaI, AlaD y Culo se mueven desde fuera.

const PARDO := Color("b4602b")
const CUELLO := Color("d88b3f")
const COLA := Color("3b2a26")
const PUNTA := Color("c9742f")
const PLUMON := Color("f0dcb8")
const PATA := Color("f0a92a")
const ROJO := Color("d8261f")


static func dibujar(con_patas := true) -> Node3D:
	var todo := Node3D.new()
	var pardo := Desatascador._color(PARDO, "pluma")
	var plumon := Desatascador._color(PLUMON, "pelo")
	# Cuerpo de pera: pecho estrecho hacia la cabeza y mucho culo
	_bulto(todo, pardo, Vector3(0.118, 0.112, 0.15), Vector3(0, 0, 0.02))
	_bulto(todo, pardo, Vector3(0.086, 0.09, 0.1), Vector3(0, 0.015, 0.12))
	var culo := Node3D.new()
	culo.name = "Culo"
	culo.position = Vector3(0, 0.005, -0.1)
	todo.add_child(culo)
	_bulto(culo, plumon, Vector3(0.107, 0.1, 0.07), Vector3.ZERO)
	for i in 9:
		var a := TAU * i / 9.0
		_bulto(culo, plumon, Vector3(0.036, 0.036, 0.034), Vector3(cos(a) * 0.078, sin(a) * 0.072, -0.03))
	_bulto(culo, Desatascador._color(Color("e58f86")), Vector3(0.034, 0.034, 0.016), Vector3(0, -0.005, -0.066))
	_bulto(culo, Desatascador._color(Color("6b2626")), Vector3(0.017, 0.017, 0.01), Vector3(0, -0.005, -0.079))
	# Cola en abanico, con hueco en medio para apuntar
	var cola := Node3D.new()
	cola.name = "Cola"
	cola.position = Vector3(0, 0.075, -0.085)
	todo.add_child(cola)
	for i in 8:
		var lado := i - 3.5
		var p := pluma([0.105, 0.135, 0.15, 0.14][int(absf(lado))], 0.028, COLA if i % 2 == 0 else COLA.lightened(0.1), PUNTA)
		p.rotation = Vector3(-0.35, 0, -lado * 0.235)
		p.position = Vector3(lado * 0.009, 0, 0.004 * (i % 2))
		cola.add_child(p)
	for lado: float in [-1.0, 1.0]:
		var ala := Node3D.new()
		ala.name = "AlaI" if lado < 0.0 else "AlaD"
		ala.position = Vector3(0.1 * lado, 0.05, 0.06)
		todo.add_child(ala)
		_bulto(ala, Desatascador._color(PARDO.darkened(0.18), "pluma"), Vector3(0.024, 0.056, 0.085), Vector3(0.012 * lado, -0.035, -0.04))
		for i in 3:
			var p := pluma(0.12, 0.026, PARDO.darkened(0.3), PUNTA)
			p.position = Vector3(0.03 * lado, -0.015 - 0.03 * i, -0.05)
			p.rotation = Vector3(-PI / 2.0 - 0.12 * i, 0, 0)
			p.rotate_y(0.15 * -lado)
			ala.add_child(p)
	todo.add_child(cabeza())
	if con_patas:
		for lado: float in [-1.0, 1.0]:
			_pata(todo, Vector3(0.05 * lado, -0.09, 0.0), Vector3(0.055 * lado, -0.21, 0.02), Vector3(0, 0, 1))
	return todo


## Cuello y cabeza, con el giro en el arranque del cuello. Lleva dentro Ojos y Pico.
static func cabeza() -> Node3D:
	var c := Node3D.new()
	c.name = "Cabeza"
	c.position = Vector3(0, 0.05, 0.15)
	var cuello := Desatascador._color(CUELLO, "pluma")
	var rojo := Desatascador._color(ROJO)
	var pico := Desatascador._color(PATA)
	_bulto(c, cuello, Vector3(0.056, 0.062, 0.056), Vector3(0, 0.01, 0.0))
	_bulto(c, cuello, Vector3(0.046, 0.066, 0.046), Vector3(0, 0.06, 0.018))
	_bulto(c, cuello, Vector3(0.047, 0.047, 0.047), Vector3(0, 0.115, 0.03))
	for i in 3:
		_bulto(c, rojo, Vector3(0.011, 0.024 - 0.003 * absf(i - 1.0), 0.019), Vector3(0, 0.168 - 0.004 * absf(i - 1.0), 0.052 - 0.026 * i))
	var ojos := Node3D.new()
	ojos.name = "Ojos"
	ojos.position = Vector3(0, 0.128, 0.058)
	c.add_child(ojos)
	for lado: float in [-1.0, 1.0]:
		_bulto(ojos, Croqueta.luz(Color.WHITE), Vector3(0.0205, 0.024, 0.016), Vector3(0.0205 * lado, 0, 0))
		_bulto(ojos, Croqueta.luz(Color("17120f")), Vector3(0.0065, 0.0075, 0.005), Vector3(0.0165 * lado, -0.002, 0.0145))
	for abajo in 2:
		var p := Node3D.new()
		p.name = "PicoAbajo" if abajo else "PicoArriba"
		p.position = Vector3(0, 0.1, 0.066)
		c.add_child(p)
		var cono := CylinderMesh.new()
		cono.bottom_radius = 0.017
		cono.top_radius = 0.001
		cono.height = 0.045
		cono.radial_segments = 6
		cono.rings = 1
		var m := Radiocasete._poner(p, cono, pico, Vector3(0, -0.004 if abajo else 0.002, 0.02))
		m.rotation.x = PI / 2.0
		m.scale = Vector3(1, 1, 0.5)
	for lado: float in [-1.0, 1.0]:
		_bulto(c, rojo, Vector3(0.01, 0.021, 0.009), Vector3(0.0115 * lado, 0.073, 0.072))
	return c


## Pata de `desde` a `hasta`, con los dedos abiertos en abanico hacia `dedos`, girando sobre `eje`.
static func _pata(padre: Node3D, desde: Vector3, hasta: Vector3, dedos: Vector3, eje := Vector3.UP) -> void:
	var m := Desatascador._color(PATA)
	Radiocasete._palo(padre, m, desde, hasta, 0.02)
	for i in 3:
		var d := dedos.rotated(eje, 0.55 * (i - 1))
		Radiocasete._palo(padre, m, hasta, hasta + d * 0.06, 0.015)


static func _bulto(padre: Node3D, m: Material, semi: Vector3, donde: Vector3) -> MeshInstance3D:
	var e := SphereMesh.new()
	e.radius = 1.0
	e.height = 2.0
	e.radial_segments = 12
	e.rings = 6
	var malla := Radiocasete._poner(padre, e, Pintura.estirada(m, semi), donde)
	malla.scale = semi
	return malla


## Pluma que crece hacia +Y desde su origen: hoja doblada por el raspón y punta de otro color.
static func pluma(largo: float, ancho: float, color: Color, punta: Color) -> Node3D:
	var todo := Node3D.new()
	var perfil: Array[Vector2] = [Vector2(0, 0.25), Vector2(0.2, 0.75), Vector2(0.5, 1.0), Vector2(0.72, 0.98), Vector2(0.88, 0.72), Vector2(0.97, 0.35), Vector2(1, 0)]
	for parte in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		for i in (range(0, 3) if parte == 0 else range(3, 6)):
			for lado: float in [-1.0, 1.0]:
				var a := Vector3(0, perfil[i].x * largo, 0)
				var b := Vector3(0, perfil[i + 1].x * largo, 0)
				var c := a + Vector3(perfil[i].y * ancho * lado, 0, 0.3 * ancho * perfil[i].y)
				var d := b + Vector3(perfil[i + 1].y * ancho * lado, 0, 0.3 * ancho * perfil[i + 1].y)
				for v: Vector3 in ([a, b, c, c, b, d] if lado > 0.0 else [a, c, b, c, d, b]):
					st.add_vertex(v)
		st.generate_normals()
		var m := Desatascador._color(color if parte == 0 else punta)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		Radiocasete._poner(todo, st.commit(), m, Vector3.ZERO)
	Radiocasete._caja(todo, Desatascador._color(color.lightened(0.45)), Vector3(0.1, 0.9 * largo / ancho, 0.1) * ancho, Vector3(0, 0.44 * largo, 0.0))
	return todo


## Para el suelo y el campo de pruebas: de pie y tan tranquila.
static func suelta() -> Node3D:
	var g := dibujar()
	g.scale = Vector3.ONE * 1.5
	return g


## Huevo moreno, con lo gordo hacia -Z.
static func huevo() -> MeshInstance3D:
	var e := SphereMesh.new()
	e.radius = 0.042
	e.height = 0.084
	e.radial_segments = 12
	e.rings = 7
	var datos := e.get_mesh_arrays()
	var puntos: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
	for i in puntos.size():
		var p := puntos[i]
		puntos[i] = Vector3(p.x, p.y * (1.0 - 3.0 * p.z), p.z * (1.45 if p.z > 0.0 else 1.1))
		puntos[i].x *= 1.0 - 3.0 * p.z
	datos[Mesh.ARRAY_VERTEX] = puntos
	var malla := MeshInstance3D.new()
	var forma := ArrayMesh.new()
	forma.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	malla.mesh = forma
	malla.material_override = Desatascador._color(Color("eec397"))
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return malla
