class_name Obra
extends RefCounted
## Junta muchas piezas sencillas (cajas, conos, copas de árbol) en una sola malla por tela, pintada
## como los personajes. Así un camino entero de muros y árboles se dibuja de una vez.
##
## Uso: `var o := Obra.new()`, se añaden piezas y al final `o.poner(nodo)`.

var azar := RandomNumberGenerator.new()
var _telas := {}                   ## tela -> SurfaceTool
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


## Convierte lo apuntado en mallas y colisiones, hijas de `padre`.
func poner(padre: Node3D) -> void:
	for tela: String in _telas:
		var malla := MeshInstance3D.new()
		malla.mesh = (_telas[tela] as SurfaceTool).commit()
		malla.material_override = Pintura.mat(Color.WHITE, tela)
		padre.add_child(malla)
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
