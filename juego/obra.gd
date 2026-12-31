class_name Obra
extends RefCounted
## Junta muchas piezas sencillas (cajas, conos, copas de árbol) en una sola malla por tela, pintada
## como los personajes. Así un camino entero de muros y árboles se dibuja de una vez.
##
## Uso: `var o := Obra.new()`, se añaden piezas y al final `o.poner(nodo)`.

var azar := RandomNumberGenerator.new()
var _telas := {}                   ## tela -> SurfaceTool
var _letreros: Array[Label3D] = []
var _choques: Array[Array] = []    ## [centro, tamaño, giro]


func _init(semilla := 2009) -> void:
	azar.seed = semilla


## Cara plana de tres o cuatro puntos. `fuera` dice hacia qué lado se ve.
func cara(puntos: Array, colores: Array, fuera: Vector3, tela := "grano") -> void:
	if not _telas.has(tela):
		_telas[tela] = SurfaceTool.new()
		(_telas[tela] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
	var st: SurfaceTool = _telas[tela]
	for t: Array in ([[0, 1, 2], [0, 2, 3]] if puntos.size() == 4 else [[0, 1, 2]]):
		var a: Vector3 = puntos[t[0]]
		var n := (puntos[t[1]] as Vector3 - a).cross(puntos[t[2]] as Vector3 - a).normalized()
		if n == Vector3.ZERO:
			continue
		var orden := [t[0], t[2], t[1]]
		if n.dot(fuera) < 0.0:
			n = -n
			orden = t
		for i: int in orden:
			st.set_normal(n)
			st.set_color(colores[i % colores.size()])
			st.add_vertex(puntos[i])


## Caja centrada en `centro`. Por abajo, algo más oscura. `solida` le pone colisión (solo con giro en Y).
func caja(centro: Vector3, tam: Vector3, color: Color, giro := Vector3.ZERO, tela := "grano", solida := false) -> void:
	var base := Basis.from_euler(giro)
	var s := tam / 2.0
	var p := []
	for i in 8:
		p.append(centro + base * Vector3(s.x if i & 1 else -s.x, s.y if i & 2 else -s.y, s.z if i & 4 else -s.z))
	var oscuro := color.darkened(0.22)
	for c: Array in [[0, 1, 3, 2, Vector3.FORWARD], [4, 5, 7, 6, Vector3.BACK], [0, 4, 6, 2, Vector3.LEFT], [1, 5, 7, 3, Vector3.RIGHT]]:
		cara([p[c[0]], p[c[1]], p[c[2]], p[c[3]]], [oscuro, oscuro, color, color], base * (c[4] as Vector3), tela)
	cara([p[2], p[3], p[7], p[6]], [color], base * Vector3.UP, tela)
	cara([p[0], p[1], p[5], p[4]], [oscuro], base * Vector3.DOWN, tela)
	if solida:
		choque(centro, tam, giro.y)


## Tronco de cono de `a` a `b`.
func cono(a: Vector3, b: Vector3, ra: float, rb: float, color: Color, lados := 7, tela := "grano") -> void:
	var eje := (b - a).normalized()
	var u := eje.cross(Vector3.RIGHT if absf(eje.x) < 0.9 else Vector3.UP).normalized()
	var v := eje.cross(u)
	var oscuro := color.darkened(0.2)
	for k in lados:
		var d0 := u * cos(TAU * k / lados) + v * sin(TAU * k / lados)
		var d1 := u * cos(TAU * (k + 1) / lados) + v * sin(TAU * (k + 1) / lados)
		cara([a + d0 * ra, a + d1 * ra, b + d1 * rb, b + d0 * rb], [oscuro, oscuro, color, color], d0 + d1, tela)
		cara([a, a + d0 * ra, a + d1 * ra], [oscuro], -eje, tela)
		cara([b, b + d0 * rb, b + d1 * rb], [color], eje, tela)


## Bola irregular: copas, matas y piedras. Clara por arriba y oscura por abajo.
func bola(centro: Vector3, radio: Vector3, color: Color, tela := "migas", desorden := 0.16) -> void:
	const ANILLOS := 4
	const LADOS := 7
	var filas: Array[Array] = []
	for i in ANILLOS + 1:
		var fila := []
		var a := PI * i / ANILLOS
		for k in LADOS:
			var g := TAU * (k + (i % 2) * 0.5) / LADOS
			var r := 1.0 + azar.randf_range(-desorden, desorden) if i > 0 and i < ANILLOS else 1.0
			fila.append(centro + Vector3(sin(a) * cos(g), cos(a), sin(a) * sin(g)) * radio * r)
		filas.append(fila)
	for i in ANILLOS:
		var arriba := color.lightened(0.1).lerp(color.darkened(0.35), float(i) / ANILLOS)
		var abajo := color.lightened(0.1).lerp(color.darkened(0.35), float(i + 1) / ANILLOS)
		for k in LADOS:
			var q := [filas[i][k], filas[i][(k + 1) % LADOS], filas[i + 1][(k + 1) % LADOS], filas[i + 1][k]]
			cara(q, [arriba, arriba, abajo, abajo], (q[0] + q[1] + q[2] + q[3]) / 4.0 - centro, tela)


func choque(centro: Vector3, tam: Vector3, giro := 0.0) -> void:
	_choques.append([centro, tam, giro])


## Texto pintado, sin borde. Mira hacia +Z si `giro` es 0.
func letrero(texto: String, donde: Vector3, giro: float, color: Color, pixel: float) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font_size = 64
	l.outline_size = 0
	l.modulate = color
	l.pixel_size = pixel
	l.position = donde
	l.rotation.y = giro
	_letreros.append(l)


func olivo(p: Vector3, k: float) -> void:
	var tronco := Color("8a7458")
	cono(p, p + Vector3(0.12, 0.8, 0.05) * k, 0.26 * k, 0.17 * k, tronco, 6, "madera")
	for s: float in [-1.0, 1.0]:
		cono(p + Vector3(0.12, 0.75, 0.05) * k, p + Vector3(0.12 + s * 0.55, 1.5, 0.1 * s) * k, 0.13 * k, 0.07 * k, tronco, 5, "madera")
		bola(p + Vector3(0.12 + s * 0.6, 1.85, 0.12 * s) * k, Vector3(0.95, 0.7, 0.9) * k, Color("7f8f5e").darkened(azar.randf() * 0.12))
	bola(p + Vector3(0.1, 2.25, 0) * k, Vector3(0.9, 0.6, 0.85) * k, Color("8b9a69"))


func alpaca(p: Vector3, giro: float) -> void:
	caja(p, Vector3(1.7, 0.7, 0.9), Color("d9b45a").darkened(azar.randf() * 0.1), Vector3(0, giro, 0), "pelo")
	var b := Basis(Vector3.UP, giro)
	for s: float in [-0.45, 0.45]:
		caja(p + b * Vector3(s, 0, 0), Vector3(0.05, 0.73, 0.93), Color("9c5a3a"), Vector3(0, giro, 0))


## Letrero de tablas torcidas, pintado a pezuña.
func tablon(p: Vector3, giro: float, texto: String) -> void:
	var b := Basis(Vector3.UP, giro)
	for s: float in [-0.75, 0.75]:
		cono(p + b * Vector3(s, 0, -0.08), p + b * Vector3(s * 0.96, 1.75, -0.08), 0.06, 0.05, Color("7a5a3a"), 5, "madera")
	for i in 3:
		caja(p + b * Vector3(0.03 * (i - 1), 0.82 + i * 0.34, 0), Vector3(2.25 - 0.08 * i, 0.32, 0.07), Color("b98d57").darkened(azar.randf() * 0.14), Vector3(0, giro, 0.02 * (i - 1)), "madera")
	letrero(texto, p + b * Vector3(0, 1.17, 0.06), giro, Color("5a1f14"), 0.0042)


## Guaga del colegio entera, a lo largo de Z y con el morro en -Z si `giro` es 0.
func guaga(p: Vector3, giro: float) -> void:
	var chapa := Color("e9a52b")
	var cristal := Color("41525c")
	var b := Basis(Vector3.UP, giro)
	var g := Vector3(0, giro, 0)
	# A lo largo de Z, con el morro en -Z
	caja(p + b * Vector3(0, 1.05, 0), Vector3(2.4, 1.1, 8.4), chapa, g)
	caja(p + b * Vector3(0, 1.98, 0.05), Vector3(2.28, 0.8, 8.15), cristal, g)
	caja(p + b * Vector3(0, 2.52, 0), Vector3(2.4, 0.32, 8.4), Color("f1ead9"), g)
	caja(p + b * Vector3(0, 1.62, 0), Vector3(2.44, 0.1, 8.44), Color("f1ead9"), g)
	for s: float in [-1.0, 1.0]:
		for i in 7:
			caja(p + b * Vector3(s * 1.15, 1.98, -4.05 + i * 1.35), Vector3(0.12, 0.8, 0.16), chapa, g)
		for zz: float in [-2.7, 2.6]:
			cono(p + b * Vector3(s * 0.95, 0.48, zz), p + b * Vector3(s * 1.26, 0.48, zz), 0.5, 0.5, Color("2b2a2c"), 10)
			cono(p + b * Vector3(s * 1.25, 0.48, zz), p + b * Vector3(s * 1.29, 0.48, zz), 0.24, 0.2, Color("b8bcc0"), 8)
		cono(p + b * Vector3(s * 0.85, 0.85, -4.18), p + b * Vector3(s * 0.85, 0.85, -4.27), 0.17, 0.15, Color("fff3c4"), 8)
	caja(p + b * Vector3(0, 0.55, -4.25), Vector3(2.3, 0.2, 0.15), Color("6a6e72"), g)
	for s: float in [-1.0, 1.0]:
		letrero("TRANSPORTE ESCOLAR", p + b * Vector3(s * 1.225, 1.28, 0.6), giro + s * PI / 2.0, Color("2b2a2c"), 0.0052)
	choque(p + Vector3.UP * 1.4, Vector3(2.4, 2.8, 8.4), giro)


## Convierte lo apuntado en mallas y colisiones, hijas de `padre`.
func poner(padre: Node3D) -> void:
	for tela: String in _telas:
		var malla := MeshInstance3D.new()
		malla.mesh = (_telas[tela] as SurfaceTool).commit()
		malla.material_override = Pintura.mat(Color.WHITE, tela)
		padre.add_child(malla)
	for l in _letreros:
		padre.add_child(l)
	if _choques.is_empty():
		return
	var cuerpo := StaticBody3D.new()
	for c: Array in _choques:
		var forma := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = c[1]
		forma.shape = b
		forma.position = c[0]
		forma.rotation.y = c[2]
		cuerpo.add_child(forma)
	padre.add_child(cuerpo)
