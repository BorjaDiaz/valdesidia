@tool
class_name Vaca
extends RefCounted
## Vaca lechera de caras planas, como las de las consolas de 64 bits: cuerpo de campana, grupa
## blanca, pezuñas negras hacia fuera, cola corta y cabeza negra de ojos pegados.
## Mira a -Z, con las pezuñas en y = 0.
## Los nodos Cabeza, Cola y Pata0 a Pata3 se mueven desde fuera (ver patalear y misil).

const BLANCO := Color("f1f1f4")
const NEGRO := Color("2b2830")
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

static var _hechas := {}


static func dibujar() -> Node3D:
	var todo := Node3D.new()
	var anillos: Array[PackedVector3Array] = []
	for c in CORTES:
		anillos.append(_corte(CAMPANA, c))
	Radiocasete._poner(todo, malla_facetas(Color.WHITE, anillos, Vector3(0, 0.7, -0.46), Vector3(0, 0.58, 0.37)), Pintura.vaca(Vector2(0.1, 0.0), Vector2(2.0, 0.9)), Vector3.ZERO)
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
	for i in 7:
		var a := (i - 1.6) * 0.37
		var anillo := PackedVector3Array()
		for j in 14:
			var b := TAU * (j + 0.5) / 14.0
			anillo.append(Vector3(0.15 * lado + 0.182 * cos(a) * cos(b), 0.575 + 0.235 * cos(a) * sin(b), 0.33 + 0.24 * sin(a)))
		anillos.append(anillo)
	Radiocasete._poner(padre, malla_facetas(Color.WHITE, anillos, Vector3(0.15 * lado, 0.575, 0.1), Vector3(0.15 * lado, 0.575, 0.575)),
			Pintura.vaca(Vector2(0.8, 0.55) if lado > 0.0 else Vector2(0.45, 0.45), Vector2(1.0, 0.6)), Vector3.ZERO)


static func _pata(padre: Node3D, nombre: String, donde: Vector3, largo: float) -> Node3D:
	var pata := Node3D.new()
	pata.name = nombre
	pata.position = donde
	padre.add_child(pata)
	_prisma(pata, BLANCO, Vector3(0, 0.07, 0), Vector3(0, -0.3 * largo, 0), 0.08, 0.06, 8, "pelo")
	_prisma(pata, NEGRO, Vector3(0, -0.29 * largo, 0), Vector3(0, -0.45 * largo, 0), 0.06, 0.088, 8)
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
	# Un poco de lomo por dentro del tubo
	_prisma(g, BLANCO, Vector3(0, 0.55, 0.12), Vector3(0, 0.56, 0.36), 0.2, 0.17, 10, "pelo")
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


static func _loncha(padre: Node3D, color: Color, cortes: Array[Vector4], tela := "pelo") -> void:
	var anillos: Array[PackedVector3Array] = []
	for c in cortes:
		anillos.append(_corte(OCHAVO, c))
	var a := cortes[0]
	var b := cortes[-1]
	_facetas(padre, color, anillos, Vector3(0, a.z, a.w), Vector3(0, b.z, b.w), [], tela)


static func _prisma(padre: Node3D, color: Color, a: Vector3, b: Vector3, ra: float, rb: float, lados: int, tela := "grano") -> void:
	Radiocasete._poner(padre, malla_prisma(color, a, b, ra, rb, lados), Pintura.mat(Color.WHITE, tela), Vector3.ZERO)


## Con los cantos matados y algo más oscuros, como las costuras pintadas de los personajes.
static func malla_prisma(color: Color, a: Vector3, b: Vector3, ra: float, rb: float, lados: int) -> ArrayMesh:
	var largo := a.distance_to(b)
	var giro := Quaternion(Vector3.UP, (b - a).normalized())
	var canto := minf(minf(maxf(ra, rb) * 0.2, largo * 0.25), 0.012)
	var pasos: Array = [[0.0, 0.0], [1.0, 0.0]]
	var sombra := []
	if canto > 0.0012:
		var k := canto / largo
		pasos = [[0.0, canto], [k, 0.0], [1.0 - k, 0.0], [1.0, canto]]
		sombra = [0.2, 0.0, 0.0, 0.2]
	var anillos: Array[PackedVector3Array] = []
	for p: Array in pasos:
		var r := maxf(lerpf(ra, rb, p[0]) - p[1], minf(ra, rb) * 0.3)
		var aro := PackedVector3Array()
		for i in lados:
			aro.append(a.lerp(b, p[0]) + giro * Vector3.BACK.rotated(Vector3.UP, TAU * i / lados) * r)
		anillos.append(aro)
	return malla_facetas(color, anillos, a, b, [], sombra)


## Une los anillos (todos con los mismos puntos) y los cierra en `ini` y `fin`.
static func _facetas(padre: Node3D, color: Color, anillos: Array[PackedVector3Array], ini: Vector3, fin: Vector3, negras: Array[Vector3i] = [], tela := "grano") -> void:
	Radiocasete._poner(padre, malla_facetas(color, anillos, ini, fin, negras), Pintura.mat(Color.WHITE, tela), Vector3.ZERO)


## Las aristas suaves se redondean con la luz y las de más de 65 grados se quedan vivas, igual que en
## los personajes. `negras`: triángulos de otro color. `sombra`: cuánto se oscurece cada anillo.
## Las que se repiten se guardan: hay armas que se dibujan enteras en cada disparo.
static func malla_facetas(color: Color, anillos: Array[PackedVector3Array], ini: Vector3, fin: Vector3, negras: Array[Vector3i] = [], sombra := []) -> ArrayMesh:
	var clave := hash([color, anillos, ini, fin, negras, sombra])
	if clave in _hechas:
		return _hechas[clave]
	var n := anillos[0].size()
	var tri := PackedVector3Array()
	var tono := PackedColorArray()
	var uv := PackedVector2Array()
	var tonos: Array[Color] = []
	var alturas: Array[float] = [0.0]
	for i in anillos.size():
		tonos.append(color.darkened(sombra[i]) if sombra else color)
		if i > 0:
			alturas.append(alturas[-1] + anillos[i][0].distance_to(anillos[i - 1][0]))
	for j in n:
		var k := (j + 1) % n
		var u := float(j) / n
		var w := float(j + 1) / n
		tri.append_array([ini, anillos[0][k], anillos[0][j], fin, anillos[-1][j], anillos[-1][k]])
		tono.append_array([color, tonos[0], tonos[0], color, tonos[-1], tonos[-1]])
		uv.append_array([Vector2(u, 0), Vector2(w, 0), Vector2(u, 0), Vector2(u, 1), Vector2(u, 1), Vector2(w, 1)])
		for i in anillos.size() - 1:
			var h := alturas[i] / alturas[-1]
			var g := alturas[i + 1] / alturas[-1]
			tri.append_array([anillos[i][j], anillos[i][k], anillos[i + 1][k], anillos[i][j], anillos[i + 1][k], anillos[i + 1][j]])
			uv.append_array([Vector2(u, h), Vector2(w, h), Vector2(w, g), Vector2(u, h), Vector2(w, g), Vector2(u, g)])
			var entera := Vector3i(i, j, 0) in negras
			var pinta := [tonos[i], tonos[i], tonos[i + 1], tonos[i], tonos[i + 1], tonos[i + 1]]
			for v in 6:
				tono.append(NEGRO if entera or Vector3i(i, j, 1 if v < 3 else 2) in negras else pinta[v])
	# El signo del volumen dice si han salido del revés
	var volumen := 0.0
	for i in range(0, tri.size(), 3):
		volumen += (tri[i] - ini).dot((tri[i + 1] - ini).cross(tri[i + 2] - ini))
	var caras := PackedVector3Array()
	var vecinas := {}
	for i in range(0, tri.size(), 3):
		if volumen > 0.0:
			var p := tri[i + 1]
			tri[i + 1] = tri[i + 2]
			tri[i + 2] = p
			var q := uv[i + 1]
			uv[i + 1] = uv[i + 2]
			uv[i + 2] = q
			var c := tono[i + 1]
			tono[i + 1] = tono[i + 2]
			tono[i + 2] = c
		var cara := (tri[i + 2] - tri[i]).cross(tri[i + 1] - tri[i])
		caras.append(cara)
		for v in 3:
			var donde := tri[i + v].snappedf(0.00005)
			if not donde in vecinas:
				vecinas[donde] = PackedVector3Array()
			vecinas[donde].append(cara)
	var normales := PackedVector3Array()
	for i in tri.size():
		var mia := caras[i / 3].normalized()
		var suma := Vector3.ZERO
		for otra: Vector3 in vecinas[tri[i].snappedf(0.00005)]:
			if otra.normalized().dot(mia) > 0.42:
				suma += otra
		normales.append(suma.normalized() if suma.length_squared() > 0.0 else mia)
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = tri
	datos[Mesh.ARRAY_NORMAL] = normales
	datos[Mesh.ARRAY_COLOR] = tono
	datos[Mesh.ARRAY_TEX_UV] = uv
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
	if _hechas.size() > 1500:
		_hechas.clear()
	_hechas[clave] = malla
	return malla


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
