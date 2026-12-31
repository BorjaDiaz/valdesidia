@tool
class_name Vaca
extends RefCounted
## Vaca lechera de caras planas, como las de las consolas de 64 bits: cuerpo de campana, grupa
## blanca, pezuñas negras hacia fuera, cola corta y cabeza negra de ojos pegados.
## Mira a -Z, con las pezuñas en y = 0.
## Los nodos Cabeza, Cola y Pata0 a Pata3 se mueven desde fuera (ver patalear y misil).

const BLANCO := Color("f1f1f4")
const NEGRO := Color("1d1b22")
const ROSA := Color("f08fb4")
const UBRE := Color("d765b4")
const CUERNO := Color("f7f3e6")
const OJETE := Color("7a2f4c")

## Corte del cuerpo, de arriba abajo por la derecha: estrecho por el lomo y ancho por abajo
const CAMPANA: Array[Vector2] = [Vector2(0, 1), Vector2(0.48, 0.84), Vector2(0.76, 0.3), Vector2(0.88, -0.3), Vector2(1.0, -0.78), Vector2(0.5, -1.0), Vector2(0, -0.95)]
const OCHAVO: Array[Vector2] = [Vector2(0, 1), Vector2(0.7, 0.75), Vector2(1, 0), Vector2(0.7, -0.75), Vector2(0, -1)]
## Medio ancho, medio alto, altura del centro y Z de cada corte, del pecho a la grupa
const CORTES: Array[Vector4] = [Vector4(0.13, 0.14, 0.7, -0.44), Vector4(0.21, 0.21, 0.64, -0.32), Vector4(0.24, 0.24, 0.61, -0.14),
	Vector4(0.255, 0.25, 0.6, 0.04), Vector4(0.28, 0.27, 0.59, 0.22), Vector4(0.29, 0.27, 0.59, 0.36)]
## Manchas del lomo y los costados: corte, cara y qué mitad (0 entera, 1 o 2 un triángulo)
const MANCHAS: Array[Vector3i] = [Vector3i(0, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 1, 0), Vector3i(1, 0, 1), Vector3i(1, 2, 1), Vector3i(2, 1, 2),
	Vector3i(3, 3, 0), Vector3i(3, 2, 2), Vector3i(4, 3, 1), Vector3i(2, 3, 2),
	Vector3i(2, 10, 0), Vector3i(3, 10, 0), Vector3i(3, 9, 0), Vector3i(4, 9, 1), Vector3i(1, 10, 2), Vector3i(0, 8, 0), Vector3i(1, 8, 0), Vector3i(0, 9, 0)]


static func dibujar() -> Node3D:
	var todo := Node3D.new()
	var anillos: Array[PackedVector3Array] = []
	for c in CORTES:
		anillos.append(_corte(CAMPANA, c))
	_facetas(todo, BLANCO, anillos, Vector3(0, 0.7, -0.46), Vector3(0, 0.58, 0.37), MANCHAS)
	_grupa(todo)
	for i in 4:
		var lado := 1.0 if i % 2 else -1.0
		_pata(todo, "Pata%d" % i, Vector3((0.115 if i < 2 else 0.145) * lado, 0.45, -0.24 if i < 2 else 0.24), 1.0)
	var c := cabeza()
	c.position = Vector3(0, 0.84, -0.44)
	todo.add_child(c)
	return todo


## Las dos nalgas con su raja, el ojete, las ubres y la Cola, en su sitio de la vaca entera.
static func _grupa(padre: Node3D) -> void:
	for lado: float in [-1.0, 1.0]:
		_nalga(padre, lado)
	_prisma(padre, ROSA, Vector3(0, 0.6, 0.37), Vector3(0, 0.6, 0.487), 0.085, 0.06, 8)
	_prisma(padre, OJETE, Vector3(0, 0.6, 0.48), Vector3(0, 0.6, 0.494), 0.04, 0.034, 8)
	# Ubres: cuelgan por debajo y se ven desde atrás
	_prisma(padre, UBRE, Vector3(0, 0.36, 0.23), Vector3(0, 0.235, 0.25), 0.15, 0.085, 7)
	for i in 4:
		var p := Vector3(0.045 * (1 if i % 2 else -1), 0.24, 0.21 if i < 2 else 0.29)
		_prisma(padre, UBRE, p, p + Vector3(0.012 * signf(p.x), -0.075, 0), 0.022, 0.013, 5)
	var cola := Node3D.new()
	cola.name = "Cola"
	cola.position = Vector3(0, 0.835, 0.375)
	padre.add_child(cola)
	_prisma(cola, NEGRO, Vector3(0, 0.02, -0.02), Vector3(0, -0.09, 0.055), 0.03, 0.026, 5)
	_prisma(cola, NEGRO, Vector3(0, -0.075, 0.05), Vector3(0, -0.2, 0.075), 0.026, 0.05, 5)


## Media bola de caras planas, bien salida hacia atrás. La raja es donde se juntan las dos.
static func _nalga(padre: Node3D, lado: float) -> void:
	var anillos: Array[PackedVector3Array] = []
	for i in 6:
		var a := (i - 1.6) * 0.44
		var anillo := PackedVector3Array()
		for j in 10:
			var b := TAU * (j + 0.5) / 10.0
			anillo.append(Vector3(0.15 * lado + 0.182 * cos(a) * cos(b), 0.575 + 0.235 * cos(a) * sin(b), 0.33 + 0.24 * sin(a)))
		anillos.append(anillo)
	var negras: Array[Vector3i] = []
	if lado > 0.0:
		negras = [Vector3i(1, 1, 0), Vector3i(2, 1, 0), Vector3i(2, 0, 0), Vector3i(1, 0, 0), Vector3i(3, 1, 1), Vector3i(1, 2, 2)]
	_facetas(padre, BLANCO, anillos, Vector3(0.15 * lado, 0.575, 0.1), Vector3(0.15 * lado, 0.575, 0.575), negras)


static func _pata(padre: Node3D, nombre: String, donde: Vector3, largo: float) -> Node3D:
	var pata := Node3D.new()
	pata.name = nombre
	pata.position = donde
	padre.add_child(pata)
	_prisma(pata, BLANCO, Vector3(0, 0.07, 0), Vector3(0, -0.3 * largo, 0), 0.08, 0.06, 6)
	_prisma(pata, NEGRO, Vector3(0, -0.29 * largo, 0), Vector3(0, -0.45 * largo, 0), 0.06, 0.088, 6)
	return pata


## El culo entero para asomar por el bazuca, mirando a +Z: el mismo de la vaca, con las patas
## abiertas por fuera de la boca. La cola queda en Grupa/Cola.
static func culo() -> Node3D:
	var t := Node3D.new()
	var g := Node3D.new()
	g.name = "Grupa"
	g.scale = Vector3.ONE * 0.8
	g.position = Vector3(0, -0.6, -0.36) * 0.8
	t.add_child(g)
	# Solo un poco de lomo por dentro del tubo, más bajo que las nalgas para que se vea la raja
	_prisma(g, BLANCO, Vector3(0, 0.55, 0.12), Vector3(0, 0.56, 0.36), 0.2, 0.17, 10)
	_grupa(g)
	(g.get_node("Cola") as Node3D).position = Vector3(0, 0.71, 0.36)      # sale de la raja
	for lado: float in [-1.0, 1.0]:
		_pata(g, "Pata%d" % (2 if lado < 0 else 3), Vector3(0.17 * lado, 0.47, 0.28), 0.75).rotation.z = 1.1 * lado
	return t


## Cabeza con el giro en la nuca. Sin cuello ni cencerro es la que asoma por la boca del bazuca.
static func cabeza(con_cuello := true) -> Node3D:
	var c := Node3D.new()
	c.name = "Cabeza"
	if con_cuello:
		_prisma(c, NEGRO, Vector3(0, -0.14, 0.12), Vector3(0, 0.0, -0.04), 0.15, 0.1, 8)
	_loncha(c, NEGRO, [Vector4(0.075, 0.075, 0.03, 0.075), Vector4(0.14, 0.13, 0.04, -0.01), Vector4(0.135, 0.125, 0.035, -0.11), Vector4(0.09, 0.09, -0.01, -0.19)])
	_loncha(c, ROSA, [Vector4(0.085, 0.06, -0.05, -0.15), Vector4(0.115, 0.082, -0.062, -0.21), Vector4(0.1, 0.07, -0.066, -0.285)])
	for lado: float in [-1.0, 1.0]:
		_prisma(c, OJETE, Vector3(0.045 * lado, -0.045, -0.28), Vector3(0.045 * lado, -0.045, -0.291), 0.021, 0.019, 6)
		# Orejas: dos pirámides planas unidas por la base
		var raiz := Vector3(0.1 * lado, 0.075, 0.0)
		var punta := Vector3(0.33 * lado, 0.045, 0.03)
		var medio := Vector3(0.21 * lado, 0.075, 0.01)
		var rombo := PackedVector3Array([medio + Vector3(0, 0.07, 0), medio + Vector3(0, 0, -0.03), medio + Vector3(0, -0.065, 0), medio + Vector3(0, 0, 0.03)])
		_facetas(c, NEGRO, [rombo], raiz, punta)
		_prisma(c, CUERNO, Vector3(0.068 * lado, 0.12, -0.02), Vector3(0.105 * lado, 0.255, -0.035), 0.036, 0.003, 5)
		# Ojos saltones y pegados, cada uno mirando para un lado
		Gallina._bulto(c, Croqueta.luz(Color.WHITE), Vector3(0.063, 0.075, 0.04), Vector3(0.058 * lado, 0.078, -0.158))
		Gallina._bulto(c, Croqueta.luz(Color("15110f")), Vector3(0.016, 0.02, 0.01), Vector3((0.042 if lado > 0 else 0.066) * lado, 0.07 + 0.012 * lado, -0.195))
	if con_cuello:
		Radiocasete._cilindro(c, Desatascador._color(Color("8a3a22")), 0.142, 0.03, Vector3(0, -0.09, 0.06))
		_prisma(c, Color("d9a63a"), Vector3(0, -0.19, -0.06), Vector3(0, -0.29, -0.06), 0.032, 0.058, 6)
	return c


# ---------------------------------------------------------------------------
# Caras planas
# ---------------------------------------------------------------------------
## Vuelta entera a partir de media silueta. En `c`: medio ancho, medio alto, altura y Z.
static func _corte(media: Array[Vector2], c: Vector4) -> PackedVector3Array:
	var puntos := PackedVector3Array()
	for p in media:
		puntos.append(Vector3(p.x * c.x, c.z + p.y * c.y, c.w))
	for i in range(media.size() - 2, 0, -1):
		puntos.append(puntos[i] * Vector3(-1, 1, 1))
	return puntos


static func _loncha(padre: Node3D, color: Color, cortes: Array[Vector4]) -> void:
	var anillos: Array[PackedVector3Array] = []
	for c in cortes:
		anillos.append(_corte(OCHAVO, c))
	var a := cortes[0]
	var b := cortes[-1]
	_facetas(padre, color, anillos, Vector3(0, a.z, a.w), Vector3(0, b.z, b.w))


static func _prisma(padre: Node3D, color: Color, a: Vector3, b: Vector3, ra: float, rb: float, lados: int) -> void:
	var giro := Quaternion(Vector3.UP, (b - a).normalized())
	var anillos: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	for i in lados:
		var d := giro * Vector3.BACK.rotated(Vector3.UP, TAU * i / lados)
		anillos[0].append(a + d * ra)
		anillos[1].append(b + d * rb)
	_facetas(padre, color, anillos, a, b)


## Une los anillos (todos con los mismos puntos) y los cierra en `ini` y `fin`. Cada triángulo
## lleva su propia normal, que es lo que da las caras planas. `negras`: ver MANCHAS.
static func _facetas(padre: Node3D, color: Color, anillos: Array[PackedVector3Array], ini: Vector3, fin: Vector3, negras: Array[Vector3i] = []) -> void:
	var n := anillos[0].size()
	var tri := PackedVector3Array()
	var tono := PackedColorArray()
	for j in n:
		var k := (j + 1) % n
		tri.append_array([ini, anillos[0][k], anillos[0][j], fin, anillos[-1][j], anillos[-1][k]])
		for v in 6:
			tono.append(color)
		for i in anillos.size() - 1:
			tri.append_array([anillos[i][j], anillos[i][k], anillos[i + 1][k], anillos[i][j], anillos[i + 1][k], anillos[i + 1][j]])
			for v in 6:
				var mitad := 1 if v < 3 else 2
				tono.append(NEGRO if Vector3i(i, j, 0) in negras or Vector3i(i, j, mitad) in negras else color)
	# El signo del volumen dice si han salido del revés
	var volumen := 0.0
	for i in range(0, tri.size(), 3):
		volumen += (tri[i] - ini).dot((tri[i + 1] - ini).cross(tri[i + 2] - ini))
	var normales := PackedVector3Array()
	for i in range(0, tri.size(), 3):
		if volumen > 0.0:
			var p := tri[i + 1]
			tri[i + 1] = tri[i + 2]
			tri[i + 2] = p
		var normal := (tri[i + 2] - tri[i]).cross(tri[i + 1] - tri[i]).normalized()
		for v in 3:
			normales.append(normal)
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = tri
	datos[Mesh.ARRAY_NORMAL] = normales
	datos[Mesh.ARRAY_COLOR] = tono
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	var m := Desatascador._color(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	Radiocasete._poner(padre, malla, m, Vector3.ZERO)


## Como un superhéroe: patas de delante al frente, las de atrás abiertas y el cuello recto.
static func misil(quien: Node3D, reloj: float) -> void:
	for i in 4:
		var p := quien.get_node("Pata%d" % i) as Node3D
		if i < 2:
			p.rotation = Vector3(1.4 + 0.08 * sin(reloj * 40.0 + i), 0, 0)
		else:
			p.rotation = Vector3(-0.35, 0, (1.05 + 0.1 * sin(reloj * 40.0 + i)) * (1 if i % 2 else -1))
	(quien.get_node("Cola") as Node3D).rotation = Vector3(-0.9, 0, 0.35 * sin(reloj * 45.0))
	(quien.get_node("Cabeza") as Node3D).rotation = Vector3(0.12, 0, 0.08 * sin(reloj * 31.0))


## En el aire o puesta de sombrero: cada pata por su lado.
static func patalear(quien: Node3D, reloj: float) -> void:
	for i in 4:
		var p := quien.get_node("Pata%d" % i) as Node3D
		p.rotation = Vector3(0.8 * sin(reloj * 17.0 + i * 1.9), 0, 0.3 * (1 if i % 2 else -1))
	(quien.get_node("Cola") as Node3D).rotation = Vector3(-0.8, 0, 0.9 * sin(reloj * 14.0))
	(quien.get_node("Cabeza") as Node3D).rotation = Vector3(0.25 * sin(reloj * 9.0), 0.35 * sin(reloj * 6.0), 0)


## Para cuando va encima de un enemigo.
static func marcar(quien: Node3D) -> void:
	for malla in quien.find_children("*", "MeshInstance3D", true, false):
		malla.add_to_group("clavados")     # ni se tiñe con el enemigo ni para los disparos


## Negra de hollín, menos los ojos.
static func chamuscar(quien: Node3D) -> void:
	var hollin := Desatascador._color(Color("1d1a1c"))
	for malla: MeshInstance3D in quien.find_children("*", "MeshInstance3D", true, false):
		if (malla.material_override as StandardMaterial3D).shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
			malla.material_override = hollin
