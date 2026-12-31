extends Mapa
## Mapa 1, fase 1: de la parada de la guaga a la aduana de los jabalíes.
##
## Todo se coloca en el plano: [u, d] en metros, u hacia la derecha y d hacia abajo, con la parada en [0, 0].
## Calles muy anchas, casas sueltas de colores vivos y niebla cerca: los edificios van apareciendo.

const CALZADA := 12.0
const ACERA := 11.0                ## Del centro de la calle al borde de fuera de la acera
const FACHADA := 11.3
const CIERRE := 11.6               ## Setos y tapias que cierran los huecos entre las casas

## Las esquinas de la calle, de la parada al recinto ferial
const CALLE := [[0, -8], [0, 45], [90, 45], [90, 0], [150, 0], [150, 85], [75, 85], [75, 130], [150, 130], [150, 178]]
## Calles que siguen más allá de un cruce, pero están cortadas: [desde, hasta]
const CORTADAS := [[[0, 45], [0, 78]], [[90, 45], [122, 45]], [[90, 0], [90, -30]], [[150, 0], [182, 0]], [[150, 85], [182, 85]], [[75, 85], [44, 85]], [[150, 130], [182, 130]]]
## El camino después del pueblo, hasta la aduana
const SENDA := [[150, 178], [150, 218], [136, 246], [104, 262], [70, 266], [76, 290], [82, 300], [88, 325], [112, 345], [150, 352], [185, 366], [212, 376]]
const BARRANCO := 6                ## Desde qué punto de SENDA hay paredes de roca
const ANCHO_BARRANCO := [12.0, 11.0, 9.5, 8.0, 7.0, 6.5]

## [u, d, hacia dónde mira, ancho, alto, color, puerta, rótulo, color del rótulo, plantas, tejado]
const CASAS := [
	[-FACHADA, 18, "E", 9.0, 3.3, "c9a15a", "3a4fa0", "ESTANCO", "ffd94a", 1, false],
	[FACHADA, 27, "O", 8.0, 5.6, "6f7fb8", "8a5a34", "", "", 2, true],
	[42, 45 - FACHADA, "S", 11.0, 4.0, "e2498f", "3a4fa0", "BAR MANOLO", "ffe14a", 1, false],
	[62, 45 - FACHADA, "S", 8.0, 5.8, "f0cf5a", "8a5a34", "", "", 2, true],
	[42.4, 45 + FACHADA, "N", 8.4, 4.2, "4f9a5a", "f3efe2", "FARMACIA", "ffffff", 1, false],
	[50.8, 45 + FACHADA, "N", 8.4, 5.4, "d9785a", "7a4fa0", "GESTORÍA", "ffffff", 1, false],
	[59.2, 45 + FACHADA, "N", 8.4, 3.8, "f2c21c", "2f6b45", "COMPRO ORO", "c8382e", 1, false],
	[67.6, 45 + FACHADA, "N", 8.4, 5.8, "b9b23c", "2f5f8a", "CORREOS", "f3efe2", 2, false],
	[89, 45 + FACHADA, "N", 8.0, 5.6, "8fb8a8", "8a5a34", "", "", 2, true],
	[90 - FACHADA, 14, "E", 8.5, 5.4, "b8483c", "f3efe2", "", "", 2, true],
	[90 + FACHADA, 28, "O", 9.0, 3.6, "7ab0c9", "c8382e", "FERRETERÍA", "f3efe2", 1, false],
	[114, FACHADA, "N", 9.0, 5.8, "3f9a4e", "7a3b2e", "", "", 2, true, "garaje"],
	[133, FACHADA, "N", 9.0, 5.8, "4f8f5a", "7a3b2e", "", "", 2, true, "garaje"],
	[108, -FACHADA, "S", 9.0, 5.6, "d98aa8", "3f7d5a", "", "", 2, true],
	[131, -FACHADA, "S", 9.0, 5.6, "e6d9a8", "3a4fa0", "", "", 2, true],
	[150 + FACHADA, 22, "O", 9.0, 3.5, "b06fc0", "f3efe2", "PELUQUERÍA LOLI", "ffe14a", 1, false],
	[150 - FACHADA, 40, "E", 6.4, 2.9, "b9ab93", "6f7f86", "", "", 1, true],
	[150 + FACHADA, 48, "O", 11.0, 3.8, "7d6a4a", "3f5147", "PEÑA EL CARTUCHO", "f3efe2", 1, false],
	[150 + FACHADA, 68, "O", 8.0, 5.8, "9fc06a", "7a3b2e", "", "", 2, true],
	[124, 85 - FACHADA, "S", 9.0, 3.8, "3f86c0", "f3efe2", "AUTOESCUELA", "ffe14a", 1, false],
	[100, 85 - FACHADA, "S", 8.0, 5.6, "e8b7a0", "3f7d5a", "", "", 2, true],
	[75 - FACHADA, 106, "E", 9.0, 3.6, "d9553f", "f3efe2", "ULTRAMARINOS", "ffffff", 1, false],
	[131, 130 - FACHADA, "S", 9.0, 3.8, "7a4fa0", "f2c21c", "VIDEOCLUB", "ffe14a", 1, false],
	[150 + FACHADA, 148, "O", 8.0, 5.6, "6fb0a0", "8a5a34", "", "", 2, true],
]
## La casa de cada uno, en el orden de Pandilla: [u, d de la puerta, hacia dónde mira]. Los amigos esperan delante.
const HOGARES := [[FACHADA, 27, "O"], [62, 45 - FACHADA, "S"], [114, FACHADA, "N"], [150 - FACHADA, 40, "E"]]

const EN_CASA: Array[String] = ["Madre", "Angustias", "Fermín", "Manolo"]
const SALUDOS := [
	["Dani: Yo solo quería llegar a cla... ¡hip! A clase.", "{yo}: No hay clase. Han secuestrado a los profesores.", "Dani: Pues a ver quién se lo dice a mi madre."],
	["Lucía: Cuarenta minutos de retraso. Lo tengo apuntado.", "{yo}: Los jabalíes se han llevado al de la guaga.", "Lucía: Eso no lo exime."],
	["Álvaro: No me escondía. Estaba negociando.", "{yo}: ¿El qué?", "Álvaro: Os he vendido por tres bellotas. Luego las repartimos."],
	["Manu: Voy andando. En casa la guaga es para los domingos.", "{yo}: Hoy es jueves.", "Manu: Por eso."],
]

var _avisos_sitio: Array = []      ## Lo que se dice al llegar a cada sitio: [u, d, radio, "decir" o "whatsapp", textos]


func _ready() -> void:
	_control = _p(0, 1, 0.1)
	_luz()
	_suelo()
	_pueblo()
	_colegio()
	_feria()
	_campo()
	_barranco()
	_empezar()
	for i in Pandilla.NOMBRES.size():
		if i != Pandilla.quien:
			_poner_amigo(i, _ante_casa(i, 2.6)).cerca = 9.5          # sale a tu encuentro aunque vayas por el centro de la calle
	var yo := Pandilla.nombre()
	var casa := EN_CASA[Pandilla.quien]
	_avisos_sitio = [
		[0, 6, 7.0, "whatsapp", [casa + ": ¿Ha pasado ya la guaga?", yo + ": No viene.", casa + ": Como faltes a clase, te enteras."]],
		[40, 45, 9.0, "whatsapp", ["Vecina: Los jabalíes se han llevado al alcalde.", "Vecino: ¿Y qué piden?", "Vecina: Que los dejen en paz.", "Vecino: Eso pedimos todos."]],
		[112, 85, 12.0, "decir", [yo + ": Cerrado. Se han llevado a los profesores.", yo + ": Y si no hay clase, la culpa va a ser mía."]],
		[150, 176, 9.0, "whatsapp", ["Ayuntamiento: El alcalde está bien.", "Ayuntamiento: Es el primer día que se le ve trabajar."]],
		[112, 260, 11.0, "decir", ["Cazador: A mí no me mires. Soy vegetariano.", yo + ": ¿Desde cuándo?", "Cazador: Desde las ocho."]],
	]


func _process(delta: float) -> void:
	super(delta)
	for a: Array in _avisos_sitio:
		if _jugador.global_position.distance_to(_p(a[0], a[1])) < a[2]:
			_avisos_sitio.erase(a)
			if a[3] == "decir":
				_ui.decir(a[4])
			else:
				_ui.whatsapp("\n".join(PackedStringArray(a[4])))
			break


func _al_encontrar(quien: int, a: Amigo) -> void:
	super(quien, a)
	_control = a.position + Vector3.UP * 0.1
	_ui.decir((SALUDOS[quien] as Array).map(func(f: String) -> String: return f.replace("{yo}", Pandilla.nombre())))
	_ui.modo("%s se apunta" % Pandilla.NOMBRES[quien], 3.0)
	Sonidos.tocar("recoger")


func _llegado() -> bool:
	return _jugador.global_position.distance_to(_p(SENDA[-1][0], SENDA[-1][1])) < 9.0


func _terminar() -> void:
	super()
	_ui.final("La aduana", "Los jabalíes piden pasaporte.\nTú no tienes ni la autorización del colegio.\n\nTiempo: %d:%02d" % [int(_tiempo) / 60, int(_tiempo) % 60])


## Del plano al mundo. La primera calle va hacia -Z.
static func _p(u: float, d: float, y := 0.0) -> Vector3:
	return Vector3(-u, y, -d)


## El recorrido entero, para los robots de pruebas.
static func ruta() -> Array[Vector3]:
	var r: Array[Vector3] = []
	for c: Array in CALLE.slice(1) + SENDA.slice(1):
		r.append(_p(c[0], c[1]))
	return r


# ---------------------------------------------------------------------------
# Luz y suelo
# ---------------------------------------------------------------------------
func _luz() -> void:
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-52, 35, 0)
	sol.light_color = Color("fff4e0")
	sol.light_energy = 0.7
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 40.0
	add_child(sol)
	var cielo := Color("e3f3f3")
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = cielo
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("e2e8ee")
	e.ambient_light_energy = 0.6
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = cielo
	e.fog_density = 1.0
	e.fog_depth_begin = 14.0
	e.fog_depth_end = 74.0
	e.fog_depth_curve = 1.0
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)


func _suelo() -> void:
	var o := Obra.new(1)
	o.choque(_p(90, 180, -0.5), Vector3(420, 1, 560))
	# A cuadros, para que la luz por vértice y la niebla se repartan bien
	for i in 30:
		for k in 42:
			var c := _p(-105 + i * 14, -70 + k * 14)
			var tinte := Color("a9b36a").darkened(o.azar.randf_range(0.0, 0.08))
			o.cara([c, c + Vector3(-14, 0, 0), c + Vector3(-14, 0, -14), c + Vector3(0, 0, -14)], [tinte], Vector3.UP, "barro")
	var tramos: Array = []
	for i in CALLE.size() - 1:
		tramos.append([CALLE[i], CALLE[i + 1], 6.0])
	for c: Array in CORTADAS:
		tramos.append([c[0], c[1], 0.0])
	for t: Array in tramos:
		_cinta(o, t[0], t[1], ACERA * 2.0, t[2] * ACERA / 6.0, 0.015, Color("a5746a"), "placas")
		_cinta(o, t[0], t[1], CALZADA + 0.6, t[2] * 1.05, 0.03, Color("cfc8bd"))
		_cinta(o, t[0], t[1], CALZADA, t[2], 0.045, Color("4a4b4d"))
		var a := _p(t[0][0], t[0][1])
		var b := _p(t[1][0], t[1][1])
		var va := (b - a).normalized()
		for k in int((a.distance_to(b) - 12.0) / 5.0):
			o.caja(a + va * (8.5 + k * 5.0) + Vector3.UP * 0.045, Vector3(0.28, 0.02, 2.4), Color("ece8da"), Vector3(0, atan2(va.x, va.z), 0))
	# La senda de tierra
	for i in SENDA.size() - 1:
		_cinta(o, SENDA[i], SENDA[i + 1], 7.0 if i < BARRANCO else 22.0, 2.5, 0.01 + 0.004 * i, Color("b79566") if i < BARRANCO else Color("a9825a"), "barro")
	# Raíles del paso a nivel
	for u: float in [23.3, 24.7]:
		for d in 7:
			o.caja(_p(u, 10 + d * 12, 0.07), Vector3(0.14, 0.1, 12.0), Color("7d7f82"))
	for d in 34:
		if absf(5 + d * 2.4 - 45) > 6.5:
			o.caja(_p(24, 5 + d * 2.4, 0.03), Vector3(2.4, 0.08, 0.4), Color("6d5a48"), Vector3.ZERO, "madera")
	o.poner(self)


## Banda de suelo de `a` a `b`, troceada. `sobra` la alarga por las puntas para que los cruces casen.
func _cinta(o: Obra, a: Array, b: Array, ancho: float, sobra: float, y: float, color: Color, tela := "grano") -> void:
	var p := _p(a[0], a[1], y)
	var q := _p(b[0], b[1], y)
	var va := (q - p).normalized()
	p -= va * sobra
	q += va * sobra
	var lado := va.cross(Vector3.UP) * ancho / 2.0
	var n := maxi(int(p.distance_to(q) / 8.0), 1)
	for i in n:
		var r := p.lerp(q, float(i) / n)
		var s := p.lerp(q, float(i + 1) / n)
		o.cara([r - lado, r + lado, s + lado, s - lado], [color], Vector3.UP, tela)


# ---------------------------------------------------------------------------
# El pueblo
# ---------------------------------------------------------------------------
func _pueblo() -> void:
	var o := Obra.new(12)
	for c: Array in CASAS:
		_casa(o, c)
	for i in HOGARES.size():
		_buzon(o, i)
	for lado: float in [-1.0, 1.0]:
		_cerrar(o, lado)
	# El principio, tapiado
	o.caja(_p(0, -9, 1.0), Vector3(CIERRE * 2.0, 2.0, 0.4), Color("ece6d8"))
	o.caja(_p(0, -9, 2.05), Vector3(CIERRE * 2.0 + 0.2, 0.14, 0.6), Color("b5623c"))
	o.choque(_p(0, -9, 2.5), Vector3(CIERRE * 2.0, 5.0, 0.4))
	for c: Array in CORTADAS:
		var va := (_p(c[1][0], c[1][1]) - _p(c[0][0], c[0][1])).normalized()
		o.tablon(_p(c[0][0], c[0][1]) + va * (CIERRE - 0.7), atan2(-va.x, -va.z), "OBRAS\ndesde 2009")
	_parada(o)
	# La de Manu, con remiendos y una ventana de cartón
	for t: Array in [[-1.2, 2.3, 0.9, 0.5, "9a8b72", 0.1], [2.75, 0.8, 0.7, 0.9, "8f7f68", -0.08], [2.05, 1.6, 1.5, 1.25, "b98d57", 0.05]]:
		o.caja(_ante_casa(3, 0.13, t[0]) + Vector3.UP * t[1], Vector3(t[2], t[3], 0.06), Color(t[4]), Vector3(0, _giro_hacia("E"), t[5]), "madera")
	o.cono(_ante_casa(3, -2.2, -1.9) + Vector3.UP * 3.2, _ante_casa(3, -2.2, -1.75) + Vector3.UP * 5.1, 0.13, 0.11, Color("8b9196"), 7, "metal")
	# Señales del paso a nivel
	for s: float in [-1.0, 1.0]:
		var p := _p(19.0, 45 + s * 7.6)
		o.cono(p, p + Vector3.UP * 3.1, 0.08, 0.08, Color("8b9196"), 6)
		for a: float in [-0.6, 0.6]:
			o.caja(p + Vector3(0.06, 2.8, 0), Vector3(0.05, 0.22, 1.5), Color("f3efe2"), Vector3(a, 0, 0))
		o.caja(p + Vector3(0.06, 2.1, 0), Vector3(0.1, 0.4, 1.0), Color("232325"))
		for z: float in [-0.28, 0.28]:
			o.cono(p + Vector3(0.1, 2.1, z), p + Vector3(0.2, 2.1, z), 0.15, 0.15, Color("c8382e"), 9)
	for t: Array in [[30, 36], [74, 33], [74, 56], [33, 57], [120, -12], [142, -13], [100, -13], [124, 14], [162, 34], [138, 54], [162, 80], [112, 72], [62, 118], [88, 144], [140, 118], [162, 160], [138, 158]]:
		_abeto(o, _p(t[0], t[1]))
	_coche(o, _p(77, 40.6), PI / 2.0, "c8382e")
	_coche(o, _p(124.5, 8.0), 0.0, "4f7d3f")
	_coche(o, _p(154.5, 60), 0.0, "e6e2da")
	_coche(o, _p(92, 89.5), PI / 2.0, "3a6fa8")
	# Farolas, buzones y papeleras: pocos trastos y separados
	for f: Array in [[-7.4, 34], [36, 37.6], [70, 52.4], [97.4, 20], [128, 7.4], [142.6, 66], [120, 92.4], [82.4, 112], [110, 122.6], [157.4, 160]]:
		var p := _p(f[0], f[1])
		o.cono(p, p + Vector3.UP * 4.6, 0.09, 0.06, Color("3f4a44"), 6)
		o.bola(p + Vector3.UP * 4.75, Vector3(0.26, 0.3, 0.26), Color("f7efcf"), "grano", 0.0)
	for f: Array in [[64.5, 52.6, "e0b020"], [98, 38, "4f7d4c"], [142.8, 48, "4f7d4c"]]:
		o.cono(_p(f[0], f[1]), _p(f[0], f[1], 1.1), 0.32, 0.32, Color(f[2]), 9)
		o.bola(_p(f[0], f[1], 1.1), Vector3(0.32, 0.18, 0.32), Color(f[2]).lightened(0.1), "grano", 0.0)
	o.poner(self)


func _giro_hacia(hacia: String) -> float:
	return {"S": PI, "N": 0.0, "E": -PI / 2.0, "O": PI / 2.0}[hacia]


## Edificio de juguete: una caja de un color, puerta, ventanas grandes y, si tiene, rótulo.
func _casa(o: Obra, c: Array) -> void:
	const FONDO := 7.0
	var ancho: float = c[3]
	var alto: float = c[4]
	var color := Color(c[5])
	var giro := _giro_hacia(c[2])
	var b: Basis = Basis(Vector3.UP, giro)
	var g := Vector3(0, giro, 0)
	var p := _p(c[0], c[1])
	var q := func(v: Vector3) -> Vector3: return p + b * v
	var blanco := Color("f3efe2")
	o.caja(q.call(Vector3(0, alto / 2.0, -FONDO / 2.0)), Vector3(ancho, alto, FONDO), color, g)
	o.choque(q.call(Vector3(0, 2.5, -FONDO / 2.0)), Vector3(ancho, 5.0, FONDO), giro)
	o.caja(q.call(Vector3(0, 0.22, -FONDO / 2.0)), Vector3(ancho + 0.1, 0.44, FONDO + 0.1), color.darkened(0.35), g)
	if c[10]:
		var claro := Color("c4683f")
		for s: float in [-1.0, 1.0]:
			var x := ancho / 2.0 + 0.4
			var zb := -FONDO / 2.0 + s * (FONDO / 2.0 + 0.5)
			var agua := [q.call(Vector3(-x, alto - 0.05, zb)), q.call(Vector3(x, alto - 0.05, zb)), q.call(Vector3(x, alto + 1.75, -FONDO / 2.0)), q.call(Vector3(-x, alto + 1.75, -FONDO / 2.0))]
			o.cara(agua, [claro.darkened(0.2), claro.darkened(0.2), claro, claro], b * Vector3(0, 1, s))
			o.cara(agua, [claro.darkened(0.5)], b * Vector3(0, -1, -s))
			o.caja(q.call(Vector3(0, alto - 0.08, zb)), Vector3(x * 2.0, 0.16, 0.1), claro.darkened(0.35), g)
			o.cara([q.call(Vector3(s * ancho / 2.0, alto, 0)), q.call(Vector3(s * ancho / 2.0, alto, -FONDO)), q.call(Vector3(s * ancho / 2.0, alto + 1.55, -FONDO / 2.0))], [color], b * Vector3(s, 0, 0))
	else:
		o.caja(q.call(Vector3(0, alto + 0.1, -FONDO / 2.0)), Vector3(ancho + 0.5, 0.3, FONDO + 0.5), color.darkened(0.45), g)
	o.caja(q.call(Vector3(0, 1.17, 0.03)), Vector3(1.5, 2.34, 0.1), blanco, g)
	o.caja(q.call(Vector3(0, 1.1, 0.07)), Vector3(1.2, 2.2, 0.1), Color(c[6]), g, "madera")
	o.caja(q.call(Vector3(0, 0.08, 0.35)), Vector3(1.8, 0.16, 0.7), Color("cfc8bd"), g)
	for planta: int in c[9]:
		for s: float in [-1.0, 1.0]:
			var v := Vector3(s * ancho * 0.32, 1.6 + planta * 2.55, 0.03)
			o.caja(q.call(v), Vector3(1.75, 1.5, 0.1), blanco, g)
			o.caja(q.call(v + Vector3(0, 0, 0.04)), Vector3(1.45, 1.2, 0.1), Color("3d6f8e"), g)
			o.caja(q.call(v + Vector3(0, 0, 0.07)), Vector3(0.09, 1.2, 0.1), blanco, g)
			o.caja(q.call(v + Vector3(0, 0, 0.07)), Vector3(1.45, 0.09, 0.1), blanco, g)
	if c[7]:
		o.caja(q.call(Vector3(0, alto - 0.55, 0.1)), Vector3(ancho * 0.9, 0.85, 0.16), color.darkened(0.5), g)
		o.letrero(c[7], q.call(Vector3(0, alto - 0.55, 0.2)), giro, Color(c[8]), minf(0.0105, ancho * 0.021 / (c[7] as String).length()))
	if c[7] == "BAR MANOLO":
		for i in 8:
			o.caja(q.call(Vector3(-ancho / 2.0 + ancho * (i + 0.5) / 8.0, 2.75, 0.6)), Vector3(ancho / 8.0, 0.1, 1.4), Color("3a4fa0") if i % 2 else blanco, g + Vector3(0.35, 0, 0))
		for s: float in [-1.0, 1.0]:
			o.cono(q.call(Vector3(s * 3.4, 0, 2.2)), q.call(Vector3(s * 3.4, 0.75, 2.2)), 0.05, 0.05, Color("8b9196"), 5)
			o.cono(q.call(Vector3(s * 3.4, 0.75, 2.2)), q.call(Vector3(s * 3.4, 0.8, 2.2)), 0.5, 0.5, Color("c8382e"), 10)
	if c.size() > 11:                  # garaje pegado, con su rampa
		var gx := ancho / 2.0 + 3.0
		o.caja(q.call(Vector3(gx, 1.6, -3.4)), Vector3(6.0, 3.2, 6.6), color, g)
		o.caja(q.call(Vector3(gx, 3.3, -3.4)), Vector3(6.4, 0.25, 7.0), Color("a84f30"), g)
		o.caja(q.call(Vector3(gx, 1.25, -0.06)), Vector3(4.4, 2.5, 0.12), Color("8c2f2a"), g)
		for i in 3:
			o.caja(q.call(Vector3(gx, 0.65 + i * 0.62, 0.01)), Vector3(4.4, 0.05, 0.1), Color("6b2420"), g)
		o.choque(q.call(Vector3(gx, 1.7, -3.4)), Vector3(6.0, 3.4, 6.6), giro)


## Setos, tapias y vallas a un lado de la calle. Donde sigue una calle cortada, vallas de obra.
func _cerrar(o: Obra, lado: float) -> void:
	var puntos: Array[Vector3] = []
	for i in CALLE.size():
		var aqui: Vector3 = _p(CALLE[i][0], CALLE[i][1])
		var suma := Vector3.ZERO
		if i > 0:
			suma += (aqui - _p(CALLE[i - 1][0], CALLE[i - 1][1])).normalized().cross(Vector3.UP)
		if i < CALLE.size() - 1:
			suma += (_p(CALLE[i + 1][0], CALLE[i + 1][1]) - aqui).normalized().cross(Vector3.UP)
		puntos.append(aqui + suma * lado * CIERRE)
	for i in puntos.size() - 1:
		var a := puntos[i]
		var b := puntos[i + 1]
		var va := (b - a).normalized()
		var giro := atan2(va.x, va.z)
		o.choque((a + b) / 2.0 + Vector3.UP * 2.5, Vector3(0.4, 5.0, a.distance_to(b) + 0.4), giro)
		var n := int(a.distance_to(b) / 2.0)
		var paso := a.distance_to(b) / n
		for k in n:
			var p := a + va * paso * (k + 0.5)
			if _ante_fachada(p):
				continue
			if _cortada(p):
				o.caja(p + Vector3.UP * 0.85, Vector3(0.1, 0.35, paso - 0.1), Color("c8382e") if k % 2 else Color("f3efe2"), Vector3(0, giro, 0))
				o.caja(p + Vector3.UP * 0.4, Vector3(0.1, 0.35, paso - 0.1), Color("f3efe2") if k % 2 else Color("c8382e"), Vector3(0, giro, 0))
				o.caja(p + Vector3.UP * 0.45, Vector3(0.5, 0.9, 0.08), Color("8b9196"), Vector3(0, giro, 0))
			elif (i + int(lado > 0.0)) % 2:
				o.caja(p + Vector3.UP * 0.5, Vector3(0.8, 1.0, paso + 0.04), Color("4f7d42").darkened(o.azar.randf() * 0.12), Vector3(0, giro, 0), "migas")
			else:
				o.caja(p + Vector3.UP * 0.42, Vector3(0.3, 0.84, paso + 0.02), Color("e6dcc6"), Vector3(0, giro, 0))
				o.caja(p + Vector3.UP * 0.88, Vector3(0.44, 0.1, paso + 0.02), Color("b5623c"), Vector3(0, giro, 0))


## Delante de una casa no va seto: taparía la puerta.
func _ante_fachada(p: Vector3) -> bool:
	for c: Array in CASAS:
		var v := Basis(Vector3.UP, _giro_hacia(c[2])).inverse() * (p - _p(c[0], c[1]))
		var fin: float = c[3] / 2.0 - 0.5
		if absf(v.z) < 0.8 and v.x > -fin and v.x < fin + (6.0 if c.size() > 11 else 0.0):
			return true
	return false


func _cortada(p: Vector3) -> bool:
	for c: Array in CORTADAS:
		if Geometry3D.get_closest_point_to_segment(p, _p(c[0][0], c[0][1]), _p(c[1][0], c[1][1])).distance_to(p) < CALZADA / 2.0 + 0.4:
			return true
	return false


## A tantos metros de la puerta de uno de la pandilla, hacia la calle, y `aparte` hacia un lado.
func _ante_casa(quien: int, metros: float, aparte := 0.0) -> Vector3:
	var h: Array = HOGARES[quien]
	return _p(h[0], h[1]) + Basis(Vector3.UP, _giro_hacia(h[2])) * Vector3(aparte, 0, metros)


## Buzón con el nombre, para que se sepa de quién es cada casa.
func _buzon(o: Obra, quien: int) -> void:
	var giro := _giro_hacia(HOGARES[quien][2])
	var b := Basis(Vector3.UP, giro)
	var p := _ante_casa(quien, 1.7, 2.0)
	o.cono(p, p + Vector3.UP * 1.0, 0.06, 0.06, Color("6d4c33"), 6, "madera")
	o.caja(p + Vector3.UP * 1.2, Vector3(1.15, 0.46, 0.5), Color("c8382e"), Vector3(0, giro, 0))
	o.caja(p + Vector3.UP * 1.45, Vector3(1.22, 0.08, 0.58), Color("8c2f2a"), Vector3(0, giro, 0))
	o.letrero(Pandilla.NOMBRES[quien].to_upper(), p + b * Vector3(0, 1.2, 0.27), giro, Color("f3efe2"), 0.0038)


func _parada(o: Obra) -> void:
	var azul := Color("4d7f9c")
	var p := _p(8.6, 9)
	for z: float in [-1.4, 1.4]:
		for x: float in [-0.8, 0.8]:
			o.cono(p + Vector3(x, 0, z), p + Vector3(x, 2.3, z), 0.05, 0.05, azul, 6)
	o.caja(p + Vector3(0, 2.35, 0), Vector3(2.1, 0.12, 3.3), azul)
	o.caja(p + Vector3(-0.82, 1.25, 0), Vector3(0.06, 1.5, 2.7), Color("a9c3cc"))
	o.caja(p + Vector3(-0.4, 0.48, 0), Vector3(0.45, 0.08, 2.4), Color("a5713f"), Vector3.ZERO, "madera")
	o.choque(p + Vector3(-0.6, 1.2, 0), Vector3(0.7, 2.4, 2.9))
	var s := _p(7.0, 13)
	o.cono(s, s + Vector3.UP * 2.1, 0.045, 0.045, Color("8b9196"), 6)
	o.caja(s + Vector3(0, 1.75, 0), Vector3(1.75, 0.95, 0.07), Color("2f6fa8"))
	o.letrero("PARADA DE GUAGUAS\nLínea 1: cuando pase\nLínea 2: no", s + Vector3(0, 1.75, 0.05), 0.0, Color.WHITE, 0.0024)


func _abeto(o: Obra, p: Vector3) -> void:
	var k := o.azar.randf_range(0.85, 1.25)
	o.cono(p, p + Vector3.UP * k, 0.22, 0.18, Color("6d4c33"), 6, "madera")
	for i in 3:
		o.cono(p + Vector3.UP * (0.8 + i * 1.1) * k, p + Vector3.UP * (2.6 + i * 1.1) * k, (1.5 - i * 0.38) * k, 0.05, Color("35633f").lightened(i * 0.05), 8, "migas")


func _coche(o: Obra, p: Vector3, giro: float, color: String) -> void:
	var b: Basis = Basis(Vector3.UP, giro)
	var g := Vector3(0, giro, 0)
	o.caja(p + Vector3.UP * 0.7, Vector3(1.8, 0.6, 4.0), Color(color), g)
	o.caja(p + b * Vector3(0, 1.24, 0.2), Vector3(1.6, 0.55, 2.1), Color("2f3d45"), g)
	o.caja(p + b * Vector3(0, 1.54, 0.2), Vector3(1.62, 0.1, 2.05), Color(color), g)
	for x: float in [-0.85, 0.85]:
		for z: float in [-1.25, 1.25]:
			o.cono(p + b * Vector3(x, 0.38, z), p + b * Vector3(x * 1.12, 0.38, z), 0.38, 0.38, Color("232325"), 9)
		o.cono(p + b * Vector3(x * 0.7, 0.75, 2.0), p + b * Vector3(x * 0.7, 0.75, 2.05), 0.14, 0.14, Color("fff3c4"), 7)
	o.choque(p + Vector3.UP * 0.8, Vector3(1.8, 1.6, 4.0), giro)


func _colegio() -> void:
	var o := Obra.new(31)
	# Mira hacia la calle (d menor, +Z)
	var c := _p(112, 97 + 7.5)
	o.caja(c + Vector3.UP * 3.6, Vector3(30, 7.2, 15), Color("f0b429"))
	o.caja(c + Vector3.UP * 7.45, Vector3(31, 0.6, 16), Color("7a4fa0"))
	o.caja(c + Vector3(0, 8.3, 7.0), Vector3(9, 1.8, 0.8), Color("7a4fa0"))
	o.choque(c + Vector3.UP * 3.0, Vector3(30, 6, 15))
	for i in 8:
		for y: float in [1.9, 5.0]:
			if absf(i - 3.5) < 1.0 and y < 3.0:
				continue
			var x := -12.6 + i * 3.6
			o.caja(c + Vector3(x, y, 7.52), Vector3(2.4, 1.7, 0.1), Color("f3efe2"))
			o.caja(c + Vector3(x, y, 7.56), Vector3(2.1, 1.4, 0.1), Color("3d6f8e"))
	o.caja(c + Vector3(0, 1.4, 7.54), Vector3(3.6, 2.8, 0.12), Color("7a3b2e"), Vector3.ZERO, "madera")
	o.caja(c + Vector3(0, 1.4, 7.62), Vector3(0.08, 2.8, 0.06), Color("4a2018"))
	o.letrero("COLEGIO PÚBLICO", c + Vector3(0, 3.48, 7.62), 0.0, Color("2f3a7a"), 0.0155)
	o.letrero("VALDESIDIA", c + Vector3(0, 8.3, 7.45), 0.0, Color("ffd94a"), 0.014)
	o.caja(c + Vector3(0.1, 1.75, 7.68), Vector3(1.2, 0.85, 0.03), Color("f4f2ea"), Vector3(0, 0, 0.05))
	o.letrero("CERRADO\nTenemos a los\nprofesores", c + Vector3(0.1, 1.75, 7.71), 0.0, Color("4d7a2c"), 0.0028)
	o.guaga(_p(131, 91.8), PI / 2.0)
	# Campo de fútbol, al otro lado de la calle siguiente
	var f := _p(108, 156)
	o.cara([f + Vector3(-27, 0.03, -13), f + Vector3(27, 0.03, -13), f + Vector3(27, 0.03, 13), f + Vector3(-27, 0.03, 13)], [Color("5f9a45")], Vector3.UP, "migas")
	for x: float in [-26.0, 0.0, 26.0]:
		o.caja(f + Vector3(x, 0.05, 0), Vector3(0.18, 0.02, 26), Color("f3efe2"))
	for z: float in [-12.8, 12.8]:
		o.caja(f + Vector3(0, 0.05, z), Vector3(52, 0.02, 0.18), Color("f3efe2"))
	for x: float in [-25.0, 25.0]:
		for z: float in [-2.4, 2.4]:
			o.cono(f + Vector3(x, 0, z), f + Vector3(x, 2.3, z), 0.07, 0.07, Color("f3efe2"), 6)
		o.caja(f + Vector3(x, 2.3, 0), Vector3(0.14, 0.14, 4.9), Color("f3efe2"))
	var m := _p(112, 142.6)
	for x: float in [-1.8, 1.8]:
		o.cono(m + Vector3(x, 0, 0), m + Vector3(x, 1.6, 0), 0.12, 0.12, Color("6d4c33"), 6, "madera")
	o.caja(m + Vector3(0, 2.9, 0), Vector3(5.4, 2.7, 0.2), Color("26302b"))
	o.caja(m + Vector3(0, 4.3, 0), Vector3(5.8, 0.2, 0.4), Color("8c2f2a"))
	o.letrero("VALDESIDIA  0\nVISITANTE  14", m + Vector3(0, 3.1, 0.12), 0.0, Color("ffe14a"), 0.0085)
	o.letrero("descanso", m + Vector3(0, 1.95, 0.12), 0.0, Color("f3efe2"), 0.006)
	o.poner(self)


# ---------------------------------------------------------------------------
# El recinto ferial
# ---------------------------------------------------------------------------
func _feria() -> void:
	var o := Obra.new(41)
	var rojo := Color("c8382e")
	var blanco := Color("f3efe2")
	# Albero
	for i in 6:
		for k in 5:
			var c := _p(126 + i * 8, 178 + k * 7.6, 0.062)
			o.cara([c, c + Vector3(-8, 0, 0), c + Vector3(-8, 0, -7.6), c + Vector3(0, 0, -7.6)], [Color("d9ab5a").darkened(o.azar.randf() * 0.06)], Vector3.UP, "barro")
	# Portada: dos torres y un arco con bombillas
	var p := _p(150, 178)
	for s: float in [-1.0, 1.0]:
		o.caja(p + Vector3(s * 8.4, 3.6, 0), Vector3(3.0, 7.2, 1.4), rojo)
		o.caja(p + Vector3(s * 8.4, 7.4, 0), Vector3(3.6, 0.5, 2.0), Color("f2c21c"))
		o.cono(p + Vector3(s * 8.4, 7.6, 0), p + Vector3(s * 8.4, 9.8, 0), 1.5, 0.05, Color("3a4fa0"), 8)
		o.choque(p + Vector3(s * 15.2, 3.0, 0), Vector3(16.6, 6.0, 1.4))
		for k in 6:
			o.caja(p + Vector3(s * (11.0 + k * 2.0), 0.75, 0), Vector3(1.8, 1.5, 0.12), Color("3a4fa0") if k % 2 else blanco)
		for y in 6:
			o.bola(p + Vector3(s * 7.3, 0.9 + y * 1.1, 0.72), Vector3(0.14, 0.14, 0.1), Color("fff3b0"), "grano", 0.0)
	o.caja(p + Vector3(0, 5.6, 0), Vector3(14.0, 1.9, 1.0), blanco)
	o.caja(p + Vector3(0, 6.65, 0), Vector3(14.0, 0.25, 1.2), Color("3a4fa0"))
	o.letrero("FERIAS Y FIESTAS", p + Vector3(0, 5.85, 0.52), 0.0, rojo, 0.0165)
	o.letrero("de 2009", p + Vector3(0, 5.0, 0.52), 0.0, Color("3a4fa0"), 0.0095)
	# Casetas alrededor, que hacen de pared
	var casetas := [["TÓMBOLA", "c8382e"], ["CHURROS", "f0a04a"], ["TIRO AL PAVO", "3a4fa0"], ["PATATAS", "4f9a5a"], ["CASETA MUNICIPAL", "b06fc0"], ["GOFRES", "e2498f"]]
	for i in 6:
		var izq := i % 2 == 0
		_caseta(o, _p(129.5 if izq else 170.5, 187 + (i / 2) * 11.0), -PI / 2.0 if izq else PI / 2.0, casetas[i][0], Color(casetas[i][1]))
	for s: float in [-1.0, 1.0]:
		o.choque(_p(150 + s * 23.0, 197, 2.5), Vector3(1.0, 5.0, 42))
		o.choque(_p(150 + s * 15.5, 217, 2.5), Vector3(17.0, 5.0, 0.6))
		for k in 8:
			o.caja(_p(150 + s * (8.0 + k * 2.0), 217, 0.75), Vector3(1.8, 1.5, 0.12), rojo if k % 2 else blanco)
		for k in 19:
			o.caja(_p(150 + s * 23.0, 179 + k * 2.0, 0.75), Vector3(0.12, 1.5, 1.8), Color("3a4fa0") if k % 2 else blanco)
	# Coches de choque
	var pista := _p(142, 203)
	o.caja(pista + Vector3.UP * 0.09, Vector3(9, 0.16, 8), Color("3d4a52"))
	for x: float in [-4.4, 4.4]:
		for z: float in [-3.9, 3.9]:
			o.cono(pista + Vector3(x, 0, z), pista + Vector3(x, 3.6, z), 0.12, 0.12, Color("f2c21c"), 6)
			o.choque(pista + Vector3(x, 1.8, z), Vector3(0.3, 3.6, 0.3))
	o.caja(pista + Vector3.UP * 3.7, Vector3(9.8, 0.6, 8.8), rojo)
	o.letrero("COCHES DE CHOQUE", pista + Vector3(0, 3.72, 4.42), 0.0, Color("ffe14a"), 0.0072)
	for q: Array in [[-2.4, -1.6, 0.5, "f2c21c"], [1.8, 0.6, -0.9, "3a6fa8"], [-0.6, 2.2, 2.4, "e2498f"]]:
		var b := Basis(Vector3.UP, q[2])
		var cc: Vector3 = pista + Vector3(q[0], 0.45, q[1])
		o.caja(cc, Vector3(1.1, 0.45, 1.7), Color(q[3]), Vector3(0, q[2], 0))
		o.caja(cc + Vector3(0, -0.12, 0), Vector3(1.3, 0.2, 1.9), Color("232325"), Vector3(0, q[2], 0))
		o.caja(cc + b * Vector3(0, 0.4, 0.55), Vector3(0.9, 0.5, 0.25), Color(q[3]).darkened(0.2), Vector3(0, q[2], 0))
		o.choque(cc, Vector3(1.2, 0.9, 1.8), q[2])
	# Banderines
	var tonos := [rojo, Color("f2c21c"), Color("3a4fa0"), Color("4f9a5a"), blanco]
	for d: float in [184.0, 194.0, 204.0, 213.0]:
		for k in 44:
			var x := k + 0.5
			var cae := sin(PI * fposmod(x, 14.7) / 14.7) * 0.9
			var b := _p(128 + x, d, 5.0 - cae)
			o.cara([b + Vector3(0.36, 0, 0), b + Vector3(-0.36, 0, 0), b + Vector3(0, -0.7, 0)], [tonos[k % 5]], Vector3.BACK)
			o.cara([b + Vector3(0.36, 0, 0), b + Vector3(-0.36, 0, 0), b + Vector3(0, -0.7, 0)], [tonos[k % 5]], Vector3.FORWARD)
	o.poner(self)


func _caseta(o: Obra, p: Vector3, giro: float, nombre: String, color: Color) -> void:
	var b: Basis = Basis(Vector3.UP, giro)
	var g := Vector3(0, giro, 0)
	o.caja(p + b * Vector3(0, 1.5, -1.6), Vector3(7.5, 3.0, 0.2), color, g)
	for s: float in [-1.0, 1.0]:
		o.caja(p + b * Vector3(s * 3.7, 1.5, 0), Vector3(0.2, 3.0, 3.2), color, g)
	o.caja(p + b * Vector3(0, 0.55, 1.5), Vector3(7.5, 1.1, 0.5), color.darkened(0.25), g)
	o.caja(p + b * Vector3(0, 1.13, 1.55), Vector3(7.7, 0.1, 0.8), Color("e6dcc6"), g)
	for i in 8:
		o.caja(p + b * Vector3(-3.5 + i, 3.25, 0.3), Vector3(1.0, 0.12, 4.4), color if i % 2 else Color("f3efe2"), g + Vector3(0.16, 0, 0))
	o.caja(p + b * Vector3(0, 3.75, 1.9), Vector3(6.4, 0.95, 0.15), color.darkened(0.4), g)
	o.letrero(nombre, p + b * Vector3(0, 3.75, 2.0), giro, Color("ffe14a"), minf(0.0115, 0.13 / nombre.length()))
	o.choque(p + b * Vector3(0, 1.6, 0), Vector3(7.5, 3.2, 3.6), giro)


# ---------------------------------------------------------------------------
# El campo y el barranco
# ---------------------------------------------------------------------------
func _campo() -> void:
	var o := Obra.new(51)
	var centro := _p(118, 256)
	var cierre: Array[Vector3] = []
	for c: Array in [[127, 219], [98, 219], [60, 220], [38, 236], [34, 262], [44, 286], [58, 303]]:
		cierre.append(_p(c[0], c[1]))
	_ladera(o, cierre, [centro], 4.5, 9.0, Color("98a558"), "barro")
	cierre = []
	for c: Array in [[173, 219], [186, 222], [198, 238], [196, 268], [170, 288], [130, 294], [106, 303]]:
		cierre.append(_p(c[0], c[1]))
	_ladera(o, cierre, [centro], 4.5, 9.0, Color("98a558"), "barro")
	# Bancales, paja y olivos
	for m: Array in [[60, 236, 0.3, 9], [168, 262, -0.5, 10], [120, 276, 0.15, 11], [96, 232, -0.2, 8], [178, 238, 1.2, 7]]:
		for k in m[3]:
			var p: Vector3 = _p(m[0], m[1]) + Vector3(cos(m[2]), 0, -sin(m[2])) * (k - m[3] / 2.0) * 1.1
			var gris := o.azar.randf_range(0.88, 1.06)
			o.caja(p + Vector3.UP * 0.4, Vector3(1.15, o.azar.randf_range(0.7, 0.95), 0.6), Color(0.68 * gris, 0.63 * gris, 0.54 * gris), Vector3(0, m[2], 0))
		o.choque(_p(m[0], m[1], 0.4) - Vector3(cos(m[2]), 0, -sin(m[2])) * 0.55, Vector3(m[3] * 1.1, 0.85, 0.6), m[2])
	for a: Array in [[130, 238, 0.3, 1], [146, 262, -0.4, 2], [116, 248, 0.1, 1], [84, 256, 1.2, 2], [92, 280, 0.5, 1], [156, 240, 0.8, 1], [72, 246, -0.2, 1], [106, 272, 0.6, 2]]:
		for piso in a[3]:
			o.alpaca(_p(a[0], a[1], 0.36 + piso * 0.72), a[2] + piso * 0.15)
		o.choque(_p(a[0], a[1], 0.36 * a[3]), Vector3(1.75, 0.72 * a[3], 0.95), a[2])
	for a: Array in [[166, 230], [184, 252], [176, 274], [152, 278], [138, 284], [110, 288], [120, 226], [84, 224], [66, 228], [50, 246], [46, 276], [80, 236], [104, 244], [160, 250], [128, 266], [66, 284]]:
		o.olivo(_p(a[0], a[1]), o.azar.randf_range(0.95, 1.4))
		o.choque(_p(a[0], a[1], 1.0), Vector3(0.6, 2.0, 0.6))
	for i in 70:
		var p := _p(o.azar.randf_range(48, 186), o.azar.randf_range(222, 290))
		if _en_la_senda(p):
			continue
		for k in 4:
			var a := o.azar.randf() * TAU
			o.cono(p, p + Vector3(cos(a) * 0.2, o.azar.randf_range(0.3, 0.6), sin(a) * 0.2), 0.05, 0.0, Color("b5a552").darkened(o.azar.randf() * 0.25), 3)
	# Espantapájaros con la banda del alcalde
	var e := _p(140, 252)
	o.cono(e, e + Vector3.UP * 2.0, 0.07, 0.06, Color("7a5a3a"), 6, "madera")
	o.cono(e + Vector3(-0.95, 1.35, 0), e + Vector3(0.95, 1.35, 0), 0.05, 0.05, Color("7a5a3a"), 5, "madera")
	o.cono(e + Vector3.UP * 0.65, e + Vector3.UP * 1.5, 0.36, 0.26, Color("39404c"), 8)
	o.caja(e + Vector3(0, 1.08, 0.02), Vector3(0.13, 0.95, 0.72), Color("c8382e"), Vector3(0, 0, 0.55))
	o.bola(e + Vector3.UP * 1.75, Vector3(0.24, 0.27, 0.24), Color("d9b45a"), "pelo", 0.05)
	o.cono(e + Vector3.UP * 1.9, e + Vector3.UP * 2.2, 0.3, 0.18, Color("2b2a2c"), 9)
	o.tablon(_p(144, 226), 0.35, "TERRITORIO LIBRE\nDEL JABALÍ")
	o.tablon(_p(80, 272), -0.6, "COTO PRIVADO\nDE PERSONAS")
	# El cazador vegetariano
	var puesto := _p(112, 266)
	o.alpaca(puesto + Vector3(0, 0.36, 0), 0.1)
	o.alpaca(puesto + Vector3(0, 1.08, 0.05), -0.05)
	o.choque(puesto + Vector3.UP * 0.72, Vector3(1.75, 1.44, 0.95), 0.1)
	_casa_aperos(o, _p(52, 262))
	o.poner(self)
	var cazador := PersonajeAdulto64.new()
	cazador.bola_en_mano = false
	cazador.position = puesto + Vector3(0, 1.44, 0)
	cazador.rotation.y = PI - 0.9
	add_child(cazador)


func _en_la_senda(p: Vector3) -> bool:
	for i in SENDA.size() - 1:
		if Geometry3D.get_closest_point_to_segment(p, _p(SENDA[i][0], SENDA[i][1]), _p(SENDA[i + 1][0], SENDA[i + 1][1])).distance_to(p) < 4.2:
			return true
	return false


## Se puede entrar: la puerta mira al camino (hacia -X).
func _casa_aperos(o: Obra, p: Vector3) -> void:
	var cal := Color("b07d4e")
	for c: Array in [[Vector3(3.4, 1.5, 0), Vector3(0.25, 3.0, 7.0)], [Vector3(0, 1.5, 3.4), Vector3(7.0, 3.0, 0.25)], [Vector3(0, 1.5, -3.4), Vector3(7.0, 3.0, 0.25)],
			[Vector3(-3.4, 1.5, 2.25), Vector3(0.25, 3.0, 2.5)], [Vector3(-3.4, 1.5, -2.25), Vector3(0.25, 3.0, 2.5)], [Vector3(-3.4, 2.75, 0), Vector3(0.25, 0.5, 2.0)]]:
		o.caja(p + c[0], c[1], cal, Vector3.ZERO, "madera", true)
	for s: float in [-1.0, 1.0]:
		var claro := Color("a84f30")
		var pts := [p + Vector3(-3.9, 2.95, s * 4.0), p + Vector3(3.9, 2.95, s * 4.0), p + Vector3(3.9, 4.8, 0), p + Vector3(-3.9, 4.8, 0)]
		o.cara(pts, [claro.darkened(0.2), claro.darkened(0.2), claro, claro], Vector3(0, 1, s))
		o.cara(pts, [claro.darkened(0.5)], Vector3(0, -1, -s))
		o.cara([p + Vector3(s * 3.4, 3.0, -3.9), p + Vector3(s * 3.4, 3.0, 3.9), p + Vector3(s * 3.4, 4.79, 0)], [cal], Vector3(s, 0, 0), "madera")
		o.cara([p + Vector3(s * 3.4, 3.0, -3.9), p + Vector3(s * 3.4, 3.0, 3.9), p + Vector3(s * 3.4, 4.79, 0)], [cal.darkened(0.3)], Vector3(-s, 0, 0), "madera")
	o.caja(p + Vector3(-3.56, 3.35, 0), Vector3(0.08, 0.5, 2.3), Color("b98d57"), Vector3.ZERO, "madera")
	o.letrero("APEROS", p + Vector3(-3.62, 3.35, 0), -PI / 2.0, Color("5a1f14"), 0.0075)
	o.alpaca(p + Vector3(2.2, 0.36, -2.2), 0.1)
	o.caja(p + Vector3(2.5, 0.45, 1.6), Vector3(1.1, 0.9, 2.6), Color("9c7a4c"), Vector3.ZERO, "madera")


func _barranco() -> void:
	var o := Obra.new(61)
	var izq: Array[Vector3] = []
	var der: Array[Vector3] = []
	var n := SENDA.size() - BARRANCO
	for i in n:
		var aqui: Vector3 = _p(SENDA[BARRANCO + i][0], SENDA[BARRANCO + i][1])
		var va := Vector3.ZERO
		if i < n - 1:
			va += (_p(SENDA[BARRANCO + i + 1][0], SENDA[BARRANCO + i + 1][1]) - aqui).normalized()
		if i > 0:
			va += (aqui - _p(SENDA[BARRANCO + i - 1][0], SENDA[BARRANCO + i - 1][1])).normalized()
		var lado := va.normalized().cross(Vector3.UP) * (ANCHO_BARRANCO[i] as float)
		izq.append(_p(58, 304) if i == 0 else aqui + lado)
		der.append(_p(106, 304) if i == 0 else aqui - lado)
	if izq[1].distance_to(_p(58, 304)) > der[1].distance_to(_p(58, 304)):
		var t := izq
		izq = der
		der = t
		izq[0] = _p(58, 304)
		der[0] = _p(106, 304)
	_ladera(o, izq, der, 9.0, 3.0, Color("8a5a3f"), "barro")
	_ladera(o, der, izq, 9.0, 3.0, Color("8a5a3f"), "barro")
	for r: Array in [[86, 318, 0.9], [100, 338, 1.1], [128, 351, 0.8], [140, 347, 1.0], [166, 361, 0.8]]:
		o.bola(_p(r[0], r[1], 0.3), Vector3(1.3, 1.1, 1.2) * r[2], Color("93684a"), "barro")
		o.choque(_p(r[0], r[1], 0.6), Vector3(1.9, 1.4, 1.9) * r[2])
	# La aduana
	var fin := _p(SENDA[-1][0], SENDA[-1][1])
	var va := (fin - _p(SENDA[-2][0], SENDA[-2][1])).normalized()
	var giro := atan2(-va.x, -va.z)
	var b: Basis = Basis(Vector3.UP, giro)
	for s: float in [-1.0, 1.0]:
		for i in 2:
			for piso in 3:
				o.alpaca(fin + b * Vector3(s * (3.5 + i * 1.6), 0.36 + piso * 0.72, 0), giro + 0.05 * piso * s)
	o.choque(fin + Vector3.UP * 2.0, Vector3(16, 4, 0.8), giro)
	for i in 9:
		o.caja(fin + b * Vector3(-2.4 + i * 0.6, 1.15, 0), Vector3(0.6, 0.16, 0.1), Color("f0eadc") if i % 2 else Color("c8382e"), Vector3(0, giro, 0))
	o.tablon(fin + b * Vector3(-3.0, 0, 2.6), giro + 0.3, "ADUANA\nDiez bellotas\npor cabeza")
	o.poner(self)


## Pared de tierra o de roca: sube `alto` y se va hacia fuera `vuelo`. `dentro` dice hacia dónde se ve.
func _ladera(o: Obra, puntos: Array[Vector3], dentro: Array, alto: float, vuelo: float, color: Color, tela: String) -> void:
	var filas: Array[Array] = []
	for i in puntos.size() - 1:
		var a := puntos[i]
		var b := puntos[i + 1]
		var n := maxi(int(a.distance_to(b) / 4.0), 1)
		for k in n + (1 if i == puntos.size() - 2 else 0):
			var t := float(k) / n
			var p: Vector3 = a.lerp(b, t)
			var c: Vector3 = dentro[0] if dentro.size() == 1 else (dentro[i] as Vector3).lerp(dentro[i + 1], t)
			var fuera: Vector3 = (p - c).normalized()
			var v := vuelo if p.z < -234.0 else vuelo * 0.35      # junto a la feria no cabe
			var h := alto * o.azar.randf_range(0.75, 1.2)
			filas.append([p + Vector3.DOWN * 0.2, p + fuera * v * 0.3 * o.azar.randf_range(0.6, 1.6) + Vector3.UP * h * 0.45, p + fuera * v * o.azar.randf_range(0.8, 1.2) + Vector3.UP * h, p + fuera * (v + (3.0 if v == vuelo else 0.5)) + Vector3.UP * h * 1.25, -fuera])
		var va := (b - a).normalized()
		o.choque((a + b) / 2.0 + Vector3.UP * 3.0, Vector3(0.5, 6.0, a.distance_to(b) + 0.4), atan2(va.x, va.z))
	for i in filas.size() - 1:
		for k in 3:
			var c0 := color.darkened(0.2 - k * 0.08 + o.azar.randf() * 0.1)
			var c1 := color.darkened(0.12 - k * 0.06 + o.azar.randf() * 0.1)
			o.cara([filas[i][k], filas[i + 1][k], filas[i + 1][k + 1], filas[i][k + 1]], [c0, c0, c1, c1], (filas[i][4] as Vector3) + Vector3.UP * (0.6 + k * 2.0), tela)
