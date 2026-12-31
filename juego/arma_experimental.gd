@tool
class_name ArmaExperimental
extends Node3D
## El arma experimental del ejército, en primera persona: una caja de munición con dos antenas de
## tele, una manguera de butano, un embudo y una rata que mueve la rueda. En la carpeta del
## expediente sale dibujado a boli lo que va a disparar, que se sortea después de cada tiro.

const SITIO := Vector3(0.2, -0.2, -0.6)
const TALLA := 0.72
const GIRO := Vector3(7.0, 9.0, 0.0)
const BOCA := Vector3(-0.02, 0.0, -0.31)
const CAMBIO := 0.5
const SORTEO := 0.42               ## Segundos pasando dibujos antes de quedarse con uno
const TIPOS := ["ratas", "encoger", "botijo"]
const TINTA := Color("23409a")

var quedan := 0
var toca := 0                      ## Lo próximo que sale, de TIPOS
var a_tope := false                ## Sin homologar: salen los tres
var _todo: Node3D
var _arma: Node3D
var _rueda: Node3D
var _rata: Node3D
var _arcos: Array[MeshInstance3D] = []
var _dibujos: Array[Node3D] = []
var _sorteo := -1.0
var _culatazo := 0.0
var _coz := 1.0
var _marcha := 1.0
var _t := -1.0
var _reloj := 0.0


func construir(guante: Material, ribete: Material, manga: Material) -> void:
	var m: Array[Material] = []
	for uno: Material in [guante, ribete, manga]:
		var copia := uno.duplicate() as Material
		copia.set("use_z_clip_scale", false)
		m.append(copia)
	_todo = Node3D.new()
	_todo.scale = Vector3.ONE * TALLA
	add_child(_todo)
	_arma = arma()
	_todo.add_child(_arma)
	_rueda = _arma.get_node("Rueda")
	_rata = _arma.get_node("Rata")
	for i in 3:
		_arcos.append(_arma.get_node("Arco%d" % i) as MeshInstance3D)
	for i in 4:
		_dibujos.append(_arma.get_node("Carpeta/Dibujo%d" % i) as Node3D)
	_mano(_todo, m, Vector3(0.035, -0.12, 0.13), Vector3(0.4, -0.62, 0.68))
	_mano(_todo, m, Vector3(-0.085, -0.095, -0.1), Vector3(-0.45, -0.6, 0.66))
	toca = randi() % TIPOS.size()
	animar(0.0)


## El arma sola, apuntando a -Z. También se usa en el campo de pruebas.
static func arma() -> Node3D:
	var t := Node3D.new()
	var verde := Color("66713f")
	var oscuro := Desatascador._color(Color("464f2b"))
	var caja := Desatascador._color(verde)
	var acero := Desatascador._color(Color("b9bec4"))
	var negro := Desatascador._color(Color("232326"))
	var cinta := Desatascador._color(Color("c9a36a"))
	var naranja := Color("ff8a1f")
	# Caja de munición, con cantos, bisagras y cinta de embalar
	Radiocasete._caja(t, caja, Vector3(0.15, 0.13, 0.33), Vector3.ZERO)
	Radiocasete._caja(t, oscuro, Vector3(0.162, 0.026, 0.342), Vector3(0, 0.066, 0))
	Radiocasete._caja(t, oscuro, Vector3(0.158, 0.014, 0.338), Vector3(0, -0.06, 0))
	Radiocasete._caja(t, cinta, Vector3(0.166, 0.158, 0.03), Vector3(0, 0.003, -0.07)).rotation.y = 0.07
	Radiocasete._caja(t, cinta, Vector3(0.167, 0.159, 0.022), Vector3(0, 0.003, 0.045)).rotation.y = -0.1
	# Embudo de cocina por boca, sujeto con más cinta
	Vaca._prisma(t, Color("b9bec4"), Vector3(BOCA.x, 0, -0.165), Vector3(BOCA.x, 0, -0.225), 0.03, 0.03, 10)
	Vaca._prisma(t, Color("c9a36a"), Vector3(BOCA.x, 0, -0.185), Vector3(BOCA.x, 0, -0.205), 0.036, 0.036, 10)
	Vaca._prisma(t, Color("d5dade"), Vector3(BOCA.x, 0, -0.225), BOCA, 0.032, 0.085, 12)
	Vaca._prisma(t, Color("3a3d42"), BOCA, BOCA + Vector3(0, 0, -0.002), 0.076, 0.076, 12)
	# Manguera de butano, por la izquierda, de la caja a la boca
	var antes := Vector3(-0.07, 0.03, 0.12)
	for i in range(1, 11):
		var a := PI * i / 10.0
		var p := Vector3(-0.07 - 0.075 * sin(a), 0.03 - 0.05 * sin(a * 0.5), lerpf(0.12, -0.19, i / 10.0))
		Vaca._prisma(t, naranja if i % 2 else naranja.darkened(0.14), antes, p, 0.016, 0.016, 7)
		antes = p
	# Rueda de hámster con la rata dentro, encima de la caja
	var rueda := Node3D.new()
	rueda.name = "Rueda"
	rueda.position = Vector3(0.0, 0.165, -0.035)
	t.add_child(rueda)
	for lado: float in [-1.0, 1.0]:
		var aro := TorusMesh.new()
		aro.inner_radius = 0.078
		aro.outer_radius = 0.086
		aro.rings = 18
		aro.ring_segments = 5
		Radiocasete._poner(rueda, aro, acero, Vector3(0.042 * lado, 0, 0)).rotation.z = PI / 2.0
		Radiocasete._palo(t, oscuro, rueda.position + Vector3(0.052 * lado, 0, 0), Vector3(0.052 * lado, 0.07, -0.035), 0.012)
		for i in 3:
			var d := Vector3(0, 0.08, 0).rotated(Vector3.RIGHT, PI * i / 3.0)
			Radiocasete._palo(rueda, acero, Vector3(0.042 * lado, 0, 0) - d, Vector3(0.042 * lado, 0, 0) + d, 0.004)
	for i in 14:
		var d := Vector3(0, 0.082, 0).rotated(Vector3.RIGHT, TAU * i / 14.0)
		Radiocasete._palo(rueda, acero, d - Vector3(0.042, 0, 0), d + Vector3(0.042, 0, 0), 0.006)
	var rata := Rata.dibujar()
	rata.name = "Rata"
	rata.scale = Vector3.ONE * 0.38
	rata.position = rueda.position + Vector3(0, -0.047, -0.004)
	t.add_child(rata)
	# Antenas de tele, con el chispazo entre las dos
	Vaca._prisma(t, Color("232326"), Vector3(0, 0.075, -0.13), Vector3(0, 0.1, -0.13), 0.03, 0.022, 8)
	for lado: float in [-1.0, 1.0]:
		Radiocasete._palo(t, acero, Vector3(0.012 * lado, 0.095, -0.13), Vector3(0.1 * lado, 0.33, -0.15), 0.006)
		Gallina._bulto(t, Desatascador._color(Color("d3202b")), Vector3.ONE * 0.011, Vector3(0.1 * lado, 0.333, -0.15))
	for i in 3:
		var arco := Radiocasete._poner(t, ImmediateMesh.new(), Croqueta.luz(Color("5a7dff") if i else Color("e8f0ff")), Vector3(0, 0, -0.147))
		arco.name = "Arco%d" % i
		(arco.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	# Placas de atrás, mirando a quien la lleva
	_placa(t, "PROTOTIPO", Color("f2c230"), Color("232326"), Vector2(0.135, 0.032), 0.00034, Vector3(0, 0.022, 0.169), 0.0)
	_placa(t, "EXP. 0001/87", Color("e9e4d4"), Color("333333"), Vector2(0.09, 0.02), 0.00019, Vector3(-0.018, -0.012, 0.169), 0.06)
	_placa(t, "REVISIÓN: 1991", Color("d3202b"), Color.WHITE, Vector2(0.092, 0.02), 0.00018, Vector3(0.012, -0.04, 0.169), -0.05)
	# Dos pilotos y un cable suelto
	for i in 2:
		Gallina._bulto(t, Croqueta.luz([Color("ff4a3a"), Color("6dff5a")][i]), Vector3.ONE * 0.009, Vector3(0.045 + 0.022 * i, 0.086, 0.15))
	Radiocasete._palo(t, Desatascador._color(Color("d3202b")), Vector3(0.03, 0.078, 0.1), Vector3(0.05, 0.13, 0.04), 0.006)
	Radiocasete._palo(t, Desatascador._color(Color("2f5bd0")), Vector3(-0.03, 0.078, 0.1), Vector3(-0.05, 0.12, 0.05), 0.006)
	Radiocasete._palo(t, negro, Vector3(0.02, -0.06, 0.1), Vector3(0.035, -0.18, 0.135), 0.036)
	_carpeta(t)
	return t


static func _placa(t: Node3D, texto: String, fondo: Color, tinta: Color, tam: Vector2, pixel: float, donde: Vector3, giro: float) -> void:
	var p := Node3D.new()
	p.position = donde
	p.rotation.z = giro
	t.add_child(p)
	Radiocasete._caja(p, Desatascador._color(fondo), Vector3(tam.x, tam.y, 0.003), Vector3.ZERO)
	Radiocasete._letras(p, texto, 64, pixel, tinta, Vector3(0, 0, 0.0025))


## La carpeta del expediente. Los dibujos van en Dibujo0-3: ratas, encoger, botijo y los tres.
static func _carpeta(t: Node3D) -> void:
	var c := Node3D.new()
	c.name = "Carpeta"
	c.position = Vector3(-0.185, 0.085, 0.1)
	c.rotation = Vector3(-0.35, 0.18, 0.05)
	t.add_child(c)
	Radiocasete._palo(t, Desatascador._color(Color("b9bec4")), Vector3(-0.07, 0.02, 0.08), Vector3(-0.16, 0.04, 0.09), 0.012)
	Radiocasete._caja(c, Desatascador._color(Color("8a5a34")), Vector3(0.17, 0.19, 0.008), Vector3.ZERO)
	Radiocasete._caja(c, Croqueta.luz(Color("f6f1e2")), Vector3(0.15, 0.165, 0.003), Vector3(0, -0.006, 0.006))
	Radiocasete._caja(c, Desatascador._color(Color("b9bec4")), Vector3(0.06, 0.022, 0.012), Vector3(0, 0.084, 0.007))
	for i in 5:
		Radiocasete._caja(c, Croqueta.luz(Color("c9d6ea")), Vector3(0.142, 0.0015, 0.001), Vector3(0, 0.045 - 0.026 * i, 0.0076))
	Radiocasete._letras(c, "MINISTERIO DE APAÑOS", 64, 0.00013, Color("5a5a5a"), Vector3(0, 0.061, 0.0085))
	for i in 4:
		var d := Node3D.new()
		d.name = "Dibujo%d" % i
		d.position = Vector3(0, -0.012, 0.009)
		d.visible = i == 0
		c.add_child(d)
		match i:
			0: _boli_rata(d, Vector2.ZERO, 1.0)
			1:
				_boli_monigote(d, Vector2(-0.042, 0.002), 1.0)
				_trazo(d, [Vector2(-0.012, 0), Vector2(0.02, 0)])
				_trazo(d, [Vector2(0.01, 0.01), Vector2(0.022, 0), Vector2(0.01, -0.01)])
				_boli_monigote(d, Vector2(0.046, -0.026), 0.36)
			2: _boli_botijo(d, Vector2.ZERO, 1.0)
			3:
				_boli_rata(d, Vector2(-0.03, 0.03), 0.5)
				_boli_monigote(d, Vector2(0.042, 0.022), 0.5)
				_boli_botijo(d, Vector2(-0.025, -0.032), 0.55)
				var sello := Radiocasete._letras(d, "NO\nHOMOLOGADO", 64, 0.00016, Color("d3202b"), Vector3(0.035, -0.035, 0.002))
				sello.rotation.z = 0.25


static func _trazo(padre: Node3D, puntos: Array, cerrado := false) -> void:
	var n := puntos.size()
	for i in (n if cerrado else n - 1):
		var a: Vector2 = puntos[i]
		var b: Vector2 = puntos[(i + 1) % n]
		var p := Radiocasete._caja(padre, Croqueta.luz(TINTA), Vector3(0.0036, a.distance_to(b) + 0.003, 0.001), Vector3((a.x + b.x) / 2.0, (a.y + b.y) / 2.0, 0))
		p.rotation.z = (b - a).angle() - PI / 2.0


static func _aro(padre: Node3D, c: Vector2, rx: float, ry: float) -> void:
	var p := []
	for i in 12:
		p.append(c + Vector2(cos(TAU * i / 12.0) * rx, sin(TAU * i / 12.0) * ry))
	_trazo(padre, p, true)


static func _boli_rata(d: Node3D, c: Vector2, k: float) -> void:
	_aro(d, c + Vector2(0.008, -0.002) * k, 0.036 * k, 0.022 * k)
	_trazo(d, [c + Vector2(-0.024, 0.012) * k, c + Vector2(-0.058, -0.006) * k, c + Vector2(-0.024, -0.016) * k])
	_aro(d, c + Vector2(-0.022, 0.022) * k, 0.011 * k, 0.012 * k)
	_aro(d, c + Vector2(-0.036, 0.004) * k, 0.003 * k, 0.003 * k)
	_trazo(d, [c + Vector2(-0.05, -0.01) * k, c + Vector2(-0.05, -0.024) * k, c + Vector2(-0.042, -0.012) * k])
	_trazo(d, [c + Vector2(0.044, -0.004) * k, c + Vector2(0.058, 0.012) * k, c + Vector2(0.054, 0.028) * k, c + Vector2(0.066, 0.036) * k])
	for x: float in [-0.012, 0.004, 0.018, 0.03]:
		_trazo(d, [c + Vector2(x, -0.021) * k, c + Vector2(x - 0.004, -0.038) * k])


static func _boli_monigote(d: Node3D, c: Vector2, k: float) -> void:
	_aro(d, c + Vector2(0, 0.034) * k, 0.015 * k, 0.015 * k)
	_trazo(d, [c + Vector2(0, 0.018) * k, c + Vector2(0, -0.018) * k])
	_trazo(d, [c + Vector2(-0.018, -0.002) * k, c + Vector2(0, 0.01) * k, c + Vector2(0.018, -0.002) * k])
	_trazo(d, [c + Vector2(-0.014, -0.046) * k, c + Vector2(0, -0.018) * k, c + Vector2(0.014, -0.046) * k])


static func _boli_botijo(d: Node3D, c: Vector2, k: float) -> void:
	_aro(d, c + Vector2(0, -0.006) * k, 0.036 * k, 0.03 * k)
	_trazo(d, [c + Vector2(0.018, 0.018) * k, c + Vector2(0.042, 0.042) * k, c + Vector2(0.03, 0.008) * k])
	_trazo(d, [c + Vector2(-0.022, 0.016) * k, c + Vector2(-0.034, 0.034) * k, c + Vector2(-0.022, 0.038) * k, c + Vector2(-0.01, 0.022) * k])
	_trazo(d, [c + Vector2(-0.012, 0.024) * k, c + Vector2(-0.006, 0.048) * k, c + Vector2(0.008, 0.046) * k, c + Vector2(0.012, 0.024) * k])
	for x: float in [-0.012, 0.012]:
		_aro(d, c + Vector2(x, 0.002) * k, 0.005 * k, 0.006 * k)
		_trazo(d, [c + Vector2(x, -0.034) * k, c + Vector2(x, -0.05) * k, c + Vector2(x - 0.01, -0.052) * k])


static func suelta() -> Node3D:
	var t := Node3D.new()
	var a := arma()
	a.scale = Vector3.ONE * 1.35
	a.position.y = -0.06
	t.add_child(a)
	return t


func _mano(padre: Node3D, m: Array[Material], donde: Vector3, hacia: Vector3) -> void:
	hacia = hacia.normalized()
	Gallina._bulto(padre, m[0], Vector3(0.048, 0.05, 0.056), donde)
	Gallina._bulto(padre, m[0], Vector3(0.022, 0.036, 0.024), donde + Vector3(-0.02 * signf(hacia.x), 0.04, 0.022))
	for a: Array in [[m[1], 0.048, 0.052, 0.045, 0.064], [m[2], 0.057, 0.085, 0.5, 0.325]]:
		var c := CylinderMesh.new()
		c.bottom_radius = a[1]
		c.top_radius = a[2]
		c.height = a[3]
		c.radial_segments = 10
		Radiocasete._poner(padre, c, a[0], donde + hacia * a[4]).quaternion = Quaternion(Vector3.UP, hacia)


## Da la coz y sortea lo siguiente. Lo que sale ahora es `toca`, y hay que mirarlo antes.
func disparar() -> float:
	_culatazo = 1.0
	_coz = 1.0 if a_tope else (0.45 if toca == 0 else 0.6)
	_marcha = 6.0
	if not a_tope:
		# Al azar de verdad, pero repetir le cuesta el doble
		var sale := randi() % TIPOS.size()
		toca = randi() % TIPOS.size() if sale == toca else sale
		_sorteo = 0.0
	return 0.0


func cambiar(si: bool) -> float:
	a_tope = si
	_t = 0.0
	return CAMBIO


func cancelar() -> void:
	_t = -1.0
	_sorteo = -1.0
	_culatazo = 0.0


func boca() -> Vector3:
	return transform * (_todo.transform * BOCA)


func animar(delta: float) -> void:
	_reloj += delta
	_culatazo = move_toward(_culatazo, 0.0, delta * 2.1)
	_marcha = move_toward(_marcha, 2.4 if a_tope else 1.0, delta * 6.0)
	var baja := 0.0
	if _t >= 0.0:
		_t += delta
		baja = sin(clampf(_t / CAMBIO, 0.0, 1.0) * PI)
		if _t >= CAMBIO:
			_t = -1.0
	var ve := 3 if a_tope else toca
	if _sorteo >= 0.0:
		_sorteo += delta
		if not a_tope:
			ve = int(_sorteo / 0.06) % 3
		if _sorteo > SORTEO:
			_sorteo = -1.0
			ve = 3 if a_tope else toca
	for i in _dibujos.size():
		_dibujos[i].visible = i == ve and quedan > 0
	_rueda.rotation.x += 5.0 * _marcha * delta
	Rata.correr(_rata, _reloj, 1.6 + 1.5 * _marcha)
	_chispear()
	var c := _culatazo * _culatazo * _coz
	var tiembla := 0.0025 * (_marcha - 1.0)
	_todo.position = SITIO + Vector3(tiembla * sin(_reloj * 53.0), 0.003 * sin(_reloj * 2.0) + tiembla * sin(_reloj * 67.0) - 0.2 * baja + 0.06 * c, 0.17 * c)
	_todo.rotation = GIRO * (PI / 180.0) + Vector3(0.6 * c - 0.25 * baja, 0, 0.05 * sin(_reloj * 40.0) * c)


## El arco entre las antenas sube, se rompe y vuelve a empezar abajo.
func _chispear() -> void:
	var sube := fmod(_reloj * (0.9 + 0.5 * _marcha), 1.0)
	for i in _arcos.size():
		var malla := _arcos[i].mesh as ImmediateMesh
		malla.clear_surfaces()
		if i > 0 and _marcha < 1.5 and i == 2:
			continue
		var k := lerpf(0.25, 0.98, fposmod(sube + 0.33 * i, 1.0) if _marcha > 1.5 else sube)
		var x := lerpf(0.012, 0.1, k)
		var y := lerpf(0.095, 0.33, k)
		var grueso := 0.004 if i == 0 else 0.009
		malla.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for p in 9:
			var u := p / 8.0
			var salto := randf_range(-0.014, 0.014) if p > 0 and p < 8 else 0.0
			var punto := Vector3(lerpf(-x, x, u), y + salto + 0.02 * sin(u * PI), 0.001 * (2 - i))
			malla.surface_add_vertex(punto + Vector3(0, grueso, 0))
			malla.surface_add_vertex(punto - Vector3(0, grueso, 0))
		malla.surface_end()
