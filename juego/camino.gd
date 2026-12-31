extends Mapa
## Mapa 1, primera parte: de la parada de la guaga a la entrada del pueblo.
## El camino va hacia -Z haciendo curvas: las X de estas listas se cuentan desde el centro del camino.

const MURO := 6.8                  ## Del centro del camino a los muros de piedra
const FIN := -150.0
const LARGO := 200.0

## [tipo, x, z]
const ENEMIGOS := [
	["jabali", 0.5, -28.0],
	["jabali", -1.6, -58.0], ["jabali", 2.8, -60.5],
	["pavo", -2.0, -79.0], ["pavo", 1.2, -82.0], ["pavo", 3.2, -78.0], ["jabali", -0.5, -90.0],
	["jabali", 3.6, -121.5], ["pavo", 0.6, -123.0],
	["jabali", -3.2, -137.0], ["jabali", 3.2, -138.0], ["pavo", 0.0, -134.0], ["pavo", -1.4, -142.0], ["pavo", 1.6, -142.0],
]
const ULTIMOS := 5                 ## Los del final: hasta que no caen, la barrera no se levanta
const OBJETOS := [
	["croqueta", -4.6, -32.0], ["croqueta", 4.6, -57.0], ["gallina", 2.4, -73.0], ["croqueta", -4.8, -86.0],
	["muneco", 1.8, -96.0], ["croqueta", 4.8, -101.0], ["balones", 3.6, -118.0], ["croqueta", -4.6, -126.0],
]
## Dónde espera cada amigo: [x, z]. Salen por orden los tres con los que no juegas.
const ESPERAN := [[4.2, -39.0], [-4.4, -67.0], [3.9, -104.5]]
## Alpacas de paja: [x, z, giro, pisos]
const ALPACAS := [
	[-2.8, -24.0, 0.3, 1], [3.0, -34.0, -0.4, 2], [0.4, -46.0, 0.1, 1], [-3.6, -56.5, 1.2, 2], [-3.0, -65.0, 0.5, 2],
	[2.6, -75.0, 0.0, 1], [-3.8, -84.0, 0.8, 2], [3.4, -93.0, -0.3, 1], [-3.4, -121.0, 0.2, 2], [2.8, -129.0, 1.4, 1], [-2.4, -132.0, 0.0, 1],
]
## Letreros de los jabalíes: [x, z, texto]
const LETREROS := [
	[-5.0, -19.0, "TERRITORIO LIBRE\nDEL JABALÍ"],
	[5.0, -47.0, "COTO PRIVADO\nDE PERSONAS"],
	[-5.0, -73.0, "SE BUSCA\nal de la caldereta"],
	[5.0, -112.0, "HOY NO SE CAZA\nMañana, a vosotros"],
]

## Quien da la lata a cada protagonista desde casa
const EN_CASA: Array[String] = ["Madre", "Angustias", "Fermín", "Manolo"]
## Lo que se dice al encontrarse con cada uno, y lo que trae. {yo} es el protagonista.
const ENCUENTROS := [
	["balon", ["Dani: Yo solo quería llegar a cla... ¡hip! A clase.", "{yo}: No hay clase. Han secuestrado a los profesores.", "Dani: Pues a ver quién se lo dice a mi madre.", "Dani: Toma el balón. Total, me lo va a quitar."]],
	["desatascador", ["Lucía: Cuarenta minutos de retraso. Lo tengo apuntado.", "{yo}: Los jabalíes se han llevado al de la guaga.", "Lucía: Eso no lo exime.", "Lucía: Ten. Se lo he requisado al bar."]],
	["dardos", ["Álvaro: No me escondía. Estaba negociando.", "{yo}: ¿El qué?", "Álvaro: Os he vendido por tres bellotas. Luego las repartimos.", "Álvaro: Esto te lo alquilo. A bellota la hora."]],
	["tupper", ["{yo}: ¿Qué haces en la guaga?", "Manu: Tiene calefacción.", "{yo}: Está destrozada.", "Manu: También tiene ventanas.", "Manu: Coge croquetas. Son las del mes que viene."]],
]

var _amigos: Array[Amigo] = []
var _pasos: PackedVector3Array = []
var _guardias := 0
var _barrera: Node3D
var _cierre: StaticBody3D


func _ready() -> void:
	_control = Vector3(0, 0.1, 2.5)
	_luz()
	_terreno()
	_parada()
	_adornos()
	_guaga(Vector3(_centro(-108.0) - 2.3, 0, -108.0), 1.32)
	_entrada()
	_empezar()
	for i in ENEMIGOS.size():
		var e: Array = ENEMIGOS[i]
		var quien: EnemigoPavo = EnemigoJabali.new() if e[0] == "jabali" else EnemigoPavo.new()
		_poner_enemigo(quien, _en(e[1], e[2], 0.05))
		if i >= ENEMIGOS.size() - ULTIMOS:
			_guardias += 1
			quien.muerto.connect(_al_caer_guardia)
	for o: Array in OBJETOS:
		_poner_objeto(o[0], _en(o[1], o[2], 0.7))
	var sitio := 0
	for i in Pandilla.NOMBRES.size():
		if i == Pandilla.quien:
			continue
		var a := Amigo.new()
		a.quien = i
		a.jugador = _jugador
		a.mapa = self
		a.position = _en(ESPERAN[sitio][0], ESPERAN[sitio][1])
		a.encontrado.connect(_al_encontrar.bind(a))
		add_child(a)
		sitio += 1
	_pasos.append(_jugador.position)


func _process(delta: float) -> void:
	super(delta)
	if _jugador.vivo and _jugador.global_position.distance_to(_pasos[-1]) > 0.3:
		_pasos.append(_jugador.global_position)
		if _pasos.size() > 60:
			_pasos.remove_at(0)


## Por dónde pasó el jugador hace tantos metros.
func rastro(metros: float) -> Vector3:
	var antes := _jugador.global_position
	for i in range(_pasos.size() - 1, -1, -1):
		var tramo := antes.distance_to(_pasos[i])
		if tramo >= metros:
			return antes.lerp(_pasos[i], metros / tramo)
		metros -= tramo
		antes = _pasos[i]
	return antes


## El centro del camino a esa altura del mapa.
static func _centro(z: float) -> float:
	var d := maxf(-z - 12.0, 0.0)
	return 5.0 * sin(d / 26.0) * minf(d / 20.0, 1.0) if z > FIN else _centro(FIN + 0.01)


func _en(x: float, z: float, y := 0.0) -> Vector3:
	return Vector3(_centro(z) + x, y, z)


## Hacia dónde tuerce el camino, como giro en Y.
func _giro(z: float) -> float:
	return atan2(_centro(z + 1.0) - _centro(z - 1.0), 2.0)


# ---------------------------------------------------------------------------
# Lo que pasa
# ---------------------------------------------------------------------------
func _momentos() -> Array:
	var yo := Pandilla.nombre()
	var casa := EN_CASA[Pandilla.quien]
	return [
		[3.0, "whatsapp", [casa + ": ¿Ha pasado ya la guaga?", yo + ": No viene.", casa + ": Como faltes a clase, te enteras."]],
		[-5.0, "whatsapp", ["Vecina: Los jabalíes se han llevado al alcalde.", "Vecino: ¿Y qué piden?", "Vecina: Que los dejen en paz.", "Vecino: Eso pedimos todos."]],
		[-8.0, "decir", [yo + ": Y al de la guaga. Y a los profesores.", yo + ": Sin profesores no hay clase.", yo + ": Y si no hay clase, la culpa va a ser mía."]],
		[-20.0, "aviso", "Cuando embista, quítate de en medio: no sabe frenar"],
		[-53.0, "decir", ["Cazador: A mí no me mires. Soy vegetariano.", yo + ": ¿Desde cuándo?", "Cazador: Desde las ocho."]],
		[-88.0, "whatsapp", ["Ayuntamiento: El alcalde está bien.", "Ayuntamiento: Es el primer día que se le ve trabajar."]],
		[-126.0, "decir", ["Jabalí: Aduana. Diez bellotas por cabeza.", "Álvaro: Es más barato que la autopista."]],
	]


func _al_encontrar(quien: int, a: Amigo) -> void:
	a.puesto = _amigos.size()
	a.charlar(7.0)
	_amigos.append(a)
	_control = _en(0, a.position.z + 1.0, 0.1)
	var trae: String = ENCUENTROS[quien][0]
	_ui.decir((ENCUENTROS[quien][1] as Array).map(func(f: String) -> String: return f.replace("{yo}", Pandilla.nombre())))
	_ui.modo("%s se apunta" % Pandilla.NOMBRES[quien], 3.0)
	match trae:
		"balon": _jugador.coger_balones(8)
		"desatascador": _jugador.coger_desatascadores(12)
		"dardos": _jugador.coger_dardos(150)
		"tupper": _jugador.coger_croquetas(8)
	Sonidos.tocar("recoger")


func _al_caer() -> void:
	await super()
	_pasos = [_control + Vector3(0, 0, 0.5), _control]
	for a in _amigos:
		a.global_position = _control + Vector3(0, 0, 1.7 + Amigo.SEPARACION * a.puesto)


func _al_caer_guardia() -> void:
	_guardias -= 1
	if _guardias > 0:
		return
	_cierre.queue_free()
	Sonidos.tocar("tecla", _barrera.global_position, 14.0)
	create_tween().tween_property(_barrera, "rotation:z", 1.35, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_ui.decir(["Lucía: Esta barrera no tenía licencia."])


func _llegado() -> bool:
	return _jugador.global_position.z < FIN - 5.0


func _terminar() -> void:
	super()
	_ui.final("Valdesidia", "El pueblo está tomado por los jabalíes.\nDe momento, nadie ha notado la diferencia.\n\nTiempo: %d:%02d\nEnemigos: %d de %d · Caídas: %d\n\nSiguiente parada: el colegio." % [
		int(_tiempo) / 60, int(_tiempo) % 60, _pavos_muertos, ENEMIGOS.size(), _caidas])


# ---------------------------------------------------------------------------
# Escenario
# ---------------------------------------------------------------------------
func _luz() -> void:
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-42, 40, 0)
	sol.light_color = Color("fff0d2")
	sol.light_energy = 0.75
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 45.0
	add_child(sol)
	var cielo := Color("b4d0e2")
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = cielo
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("cdd8e6")
	e.ambient_light_energy = 0.5
	e.fog_enabled = true
	e.fog_light_color = cielo
	e.fog_density = 0.009
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)


func _terreno() -> void:
	const CORTES := [-46.0, -30.0, -18.0, -10.0, -7.2, -3.4, -2.9, 0.0, 2.9, 3.4, 7.2, 10.0, 18.0, 30.0, 46.0]
	const ALTURAS := [11.0, 8.0, 3.4, 0.7, 0.05, 0.02, 0.0, 0.03, 0.0, 0.02, 0.05, 0.7, 3.4, 8.0, 11.0]
	var o := Obra.new(7)
	var filas: Array[Array] = []
	var tintes: Array[Array] = []
	var z := 14.0
	while z > 14.0 - LARGO:
		var fila := []
		var tinte := []
		# Junto a la casa y a la entrada del pueblo las lomas se aplanan
		var llano := clampf(minf(-z - 14.0, z - FIN + 8.0) / 22.0, 0.1, 1.0)
		for i in CORTES.size():
			var x: float = CORTES[i]
			var y: float = ALTURAS[i]
			if absf(x) > 9.0:
				y = y * llano * o.azar.randf_range(0.75, 1.25)
				x += o.azar.randf_range(-1.5, 1.5)
			elif absf(x) < 3.0:
				x += o.azar.randf_range(-0.25, 0.25)
			fila.append(_en(x, z, y))
			var c := Color("b79566") if absf(x) < 2.4 else Color("a3895a") if absf(x) < 3.2 else Color("8f9450") if absf(x) < 9.0 else Color("a89a52")
			tinte.append(c.darkened(o.azar.randf_range(0.0, 0.16)))
		filas.append(fila)
		tintes.append(tinte)
		z -= 3.0
	for i in filas.size() - 1:
		for k in CORTES.size() - 1:
			o.cara([filas[i][k], filas[i][k + 1], filas[i + 1][k + 1], filas[i + 1][k]],
				[tintes[i][k], tintes[i][k + 1], tintes[i + 1][k + 1], tintes[i + 1][k]], Vector3.UP, "barro")
	o.choque(Vector3(0, -0.5, 14.0 - LARGO / 2.0), Vector3(110, 1, LARGO + 10))
	# Muros de piedra seca, y encima una pared invisible para que no se salte
	for lado: float in [-1.0, 1.0]:
		z = 9.0
		while z > FIN - 14.0:
			var a := _en(lado * MURO, z)
			var b := _en(lado * MURO, z - 2.0)
			var giro := atan2(a.x - b.x, a.z - b.z)
			var medio := (a + b) / 2.0
			o.choque(medio + Vector3.UP * 2.0, Vector3(0.5, 4.0, a.distance_to(b) + 0.15), giro)
			for piso in 2:
				var corre := 0.0
				while corre < 2.0:
					var largo := o.azar.randf_range(0.45, 0.8)
					var p := a.lerp(b, minf(corre + largo / 2.0, 2.0) / 2.0) + Vector3(o.azar.randf_range(-0.05, 0.05), 0.2 + piso * 0.36, 0)
					var g := o.azar.randf_range(0.86, 1.06)
					o.caja(p, Vector3(0.52 - piso * 0.08, o.azar.randf_range(0.36, 0.46), largo + 0.04), Color(0.66 * g, 0.62 * g, 0.54 * g), Vector3(0, giro, o.azar.randf_range(-0.07, 0.07)))
					corre += largo
			z -= 2.0
	o.poner(self)


func _parada() -> void:
	var o := Obra.new(3)
	# Tapia blanca detrás, para que se vea que el camino empieza aquí
	o.caja(Vector3(0, 1.0, 7.6), Vector3(14.4, 2.0, 0.35), Color("ece6d8"), Vector3.ZERO, "grano", true)
	o.caja(Vector3(0, 2.05, 7.6), Vector3(14.6, 0.14, 0.55), Color("b5623c"))
	o.choque(Vector3(0, 3.0, 7.6), Vector3(14.4, 6.0, 0.35))
	# Marquesina
	var azul := Color("4d7f9c")
	for zz: float in [-3.1, -0.4]:
		o.cono(Vector3(-5.6, 0, zz), Vector3(-5.6, 2.2, zz), 0.05, 0.05, azul, 6)
		o.cono(Vector3(-4.2, 0, zz), Vector3(-4.2, 2.2, zz), 0.05, 0.05, azul, 6)
	o.caja(Vector3(-4.85, 2.25, -1.75), Vector3(1.9, 0.12, 3.2), azul, Vector3(0, 0, -0.06))
	o.caja(Vector3(-5.62, 1.2, -1.75), Vector3(0.06, 1.5, 2.6), Color("a9c3cc"), Vector3.ZERO, "grano", true)
	o.caja(Vector3(-5.2, 0.45, -1.75), Vector3(0.45, 0.08, 2.3), Color("a5713f"), Vector3.ZERO, "madera", true)
	for zz: float in [-2.6, -0.9]:
		o.caja(Vector3(-5.2, 0.2, zz), Vector3(0.35, 0.42, 0.1), azul.darkened(0.2))
	# Poste con el horario
	o.cono(Vector3(-3.4, 0, -4.2), Vector3(-3.4, 2.1, -4.2), 0.045, 0.045, Color("8b9196"), 6)
	o.caja(Vector3(-3.4, 1.75, -4.18), Vector3(1.75, 0.95, 0.07), Color("2f6fa8"))
	# Mochila olvidada y papelera
	o.cono(Vector3(-3.9, 0, 0.6), Vector3(-3.9, 0.62, 0.6), 0.2, 0.25, Color("5f7d4c"), 8)
	o.bola(Vector3(-3.9, 0.62, 0.6), Vector3(0.2, 0.12, 0.2), Color("e8e2d2"), "grano")
	_casa(o, Vector3(13.5, 0.1, -9.0), Vector3(7.0, 3.4, 6.0), -PI / 2.0, Color("f0eadc"), Color("3f7d5a"))
	# La colada, en el huerto de casa
	for zz: float in [-3.0, 3.6]:
		o.cono(Vector3(9.0, 0, zz), Vector3(9.0, 2.2, zz), 0.05, 0.05, Color("7a5a3a"), 5)
	o.caja(Vector3(9.0, 2.12, 0.3), Vector3(0.02, 0.02, 6.6), Color("d9d4c8"))
	var ropa := [["d62822", 0.8, 0.9], ["f3efe2", 1.3, 1.1], ["2468c8", 0.7, 0.8], ["f5b81b", 0.5, 0.45], ["f3efe2", 0.55, 0.5]]
	var zr := -2.2
	for r: Array in ropa:
		o.caja(Vector3(9.0, 2.1 - r[2] / 2.0, zr), Vector3(0.05, r[2], r[1]), Color(r[0]), Vector3(0, 0, 0.08))
		zr += r[1] / 2.0 + 0.75
	o.poner(self)
	_letrero("PARADA DE GUAGUAS\nLínea 1: cuando pase\nLínea 2: no", Vector3(-3.4, 1.75, -4.13), 0.0, Color.WHITE, 0.0024, 4)


## Casa de pueblo: encalada, con zócalo, tejado a dos aguas, puerta y ventanas con postigos en la cara +Z.
func _casa(o: Obra, donde: Vector3, tam: Vector3, giro: float, cal: Color, postigo: Color, solida := false) -> void:
	var b := Basis(Vector3.UP, giro)
	var g := Vector3(0, giro, 0)
	o.caja(donde + Vector3.UP * tam.y / 2.0, tam, cal, g, "grano", solida)
	o.caja(donde + Vector3.UP * 0.3, Vector3(tam.x + 0.08, 0.6, tam.z + 0.08), cal.darkened(0.32), g)
	var alto := tam.z * 0.26
	var x := tam.x / 2.0 + 0.25
	var zz := tam.z / 2.0 + 0.35
	var teja := Color("b5623c")
	var p := func(px: float, py: float, pz: float) -> Vector3: return donde + b * Vector3(px, tam.y + py, pz)
	for s: float in [-1.0, 1.0]:
		var n := 7
		for i in n:                     # a tiras, para que se lean las tejas
			var x0 := lerpf(-x, x, float(i) / n)
			var x1 := lerpf(-x, x, float(i + 1) / n)
			var c := teja.darkened(o.azar.randf_range(0.0, 0.2))
			o.cara([p.call(x0, -0.05, s * zz), p.call(x1, -0.05, s * zz), p.call(x1, alto, 0), p.call(x0, alto, 0)], [c.darkened(0.12), c.darkened(0.12), c, c], b * Vector3(0, 1, s))
		o.cara([p.call(s * tam.x / 2.0, 0, -tam.z / 2.0), p.call(s * tam.x / 2.0, 0, tam.z / 2.0), p.call(s * tam.x / 2.0, alto * 0.92, 0)], [cal], b * Vector3(s, 0, 0))
	var cara_z := tam.z / 2.0 + 0.03
	o.caja(donde + b * Vector3(0, 1.0, cara_z), Vector3(1.0, 2.0, 0.08), Color("6b4a30"), g, "madera")
	for s: float in [-1.0, 1.0]:
		var v := Vector3(s * tam.x * 0.31, tam.y * 0.55, cara_z)
		o.caja(donde + b * v, Vector3(0.8, 1.0, 0.06), Color("38444c"), g)
		for h: float in [-1.0, 1.0]:
			o.caja(donde + b * (v + Vector3(h * 0.58, 0, 0.02)), Vector3(0.34, 1.05, 0.07), postigo, g, "madera")
		o.caja(donde + b * (v + Vector3(0, -0.6, 0.1)), Vector3(0.95, 0.16, 0.25), Color("a8573a"), g)
		o.bola(donde + b * (v + Vector3(0, -0.45, 0.12)), Vector3(0.42, 0.14, 0.13), Color("c8453a"))


func _adornos() -> void:
	var o := Obra.new(21)
	# Olivos, pinos y matas por las lomas
	for i in 120:
		var lado := -1.0 if i % 2 else 1.0
		var z := o.azar.randf_range(FIN + 6.0, -16.0)
		var x := lado * o.azar.randf_range(9.5, 24.0)
		var y := maxf((absf(x) - 9.0) * 0.36, 0.0) - 0.15
		var p := _en(x, z, y)
		match i % 5:
			0, 1:
				_olivo(o, p, o.azar.randf_range(0.8, 1.25))
			2:
				var h := o.azar.randf_range(3.6, 5.5)
				o.cono(p, p + Vector3.UP * h, 0.17, 0.1, Color("7b5538"), 6, "madera")
				o.bola(p + Vector3.UP * h, Vector3(1.7, 0.75, 1.7), Color("4f7340"))
				o.bola(p + Vector3(0.5, h - 0.5, 0.3), Vector3(1.0, 0.5, 1.0), Color("48693b"))
			_:
				o.bola(p + Vector3.UP * 0.25, Vector3(0.7, 0.55, 0.7) * o.azar.randf_range(0.7, 1.3), Color("83914a").darkened(o.azar.randf() * 0.2))
	# Hierbajos y piedras en la cuneta
	for i in 90:
		var x := (-1.0 if i % 2 else 1.0) * o.azar.randf_range(3.9, 6.2)
		var p := _en(x, o.azar.randf_range(FIN, -6.0))
		if i % 3:
			for k in 4:
				var a := o.azar.randf() * TAU
				o.cono(p, p + Vector3(cos(a) * 0.16, o.azar.randf_range(0.25, 0.5), sin(a) * 0.16), 0.045, 0.0, Color("b5a552").darkened(o.azar.randf() * 0.25), 3)
		else:
			o.bola(p + Vector3.UP * 0.05, Vector3(0.22, 0.15, 0.2) * o.azar.randf_range(0.7, 1.5), Color("a39c8c"), "grano")
	for al: Array in ALPACAS:
		var base := _en(al[0], al[1])
		for piso in al[3]:
			var corre := Vector3(0.1 * piso, 0, -0.08 * piso)
			_alpaca(o, base + corre + Vector3.UP * (0.36 + piso * 0.72), al[2] + piso * 0.15)
		o.choque(base + Vector3.UP * 0.36 * al[3], Vector3(1.75, 0.72 * al[3], 0.95), al[2])
	# Postes de la luz, con el cable colgando
	var antes := Vector3.INF
	for i in 8:
		var z := -14.0 - i * 20.0
		var p := _en(-8.3, z)
		o.cono(p, p + Vector3.UP * 5.4, 0.12, 0.08, Color("77593c"), 6, "madera")
		o.caja(p + Vector3.UP * 5.0, Vector3(1.3, 0.1, 0.1), Color("77593c"))
		var arriba := p + Vector3.UP * 5.05
		if antes != Vector3.INF:
			for k in 6:
				var a := antes.lerp(arriba, k / 6.0) - Vector3.UP * sin(PI * k / 6.0) * 0.8
				var b := antes.lerp(arriba, (k + 1) / 6.0) - Vector3.UP * sin(PI * (k + 1) / 6.0) * 0.8
				o.cono(a, b, 0.018, 0.018, Color("3c3a38"), 3)
		antes = arriba
	for l: Array in LETREROS:
		_tablon(o, _en(l[0], l[1]), -signf(l[0]) * 0.45, l[2])
	# El cazador, subido a su puesto y sin ganas de cazar
	var puesto := _en(-5.2, -62.0)
	_alpaca(o, puesto + Vector3(0, 0.36, 0), 0.1)
	_alpaca(o, puesto + Vector3(0, 1.08, 0.05), -0.05)
	o.choque(puesto + Vector3.UP * 0.72, Vector3(1.75, 1.44, 0.95), 0.1)
	o.poner(self)
	var cazador := PersonajeAdulto64.new()
	cazador.bola_en_mano = false
	cazador.position = puesto + Vector3(0, 1.44, 0)
	cazador.rotation.y = PI + 0.75
	add_child(cazador)


func _olivo(o: Obra, p: Vector3, k: float) -> void:
	var tronco := Color("8a7458")
	o.cono(p, p + Vector3(0.12, 0.8, 0.05) * k, 0.26 * k, 0.17 * k, tronco, 6, "madera")
	for s: float in [-1.0, 1.0]:
		o.cono(p + Vector3(0.12, 0.75, 0.05) * k, p + Vector3(0.12 + s * 0.55, 1.5, 0.1 * s) * k, 0.13 * k, 0.07 * k, tronco, 5, "madera")
		o.bola(p + Vector3(0.12 + s * 0.6, 1.85, 0.12 * s) * k, Vector3(0.95, 0.7, 0.9) * k, Color("7f8f5e").darkened(o.azar.randf() * 0.12))
	o.bola(p + Vector3(0.1, 2.25, 0) * k, Vector3(0.9, 0.6, 0.85) * k, Color("8b9a69"))


func _alpaca(o: Obra, p: Vector3, giro: float) -> void:
	o.caja(p, Vector3(1.7, 0.7, 0.9), Color("d9b45a").darkened(o.azar.randf() * 0.1), Vector3(0, giro, 0), "pelo")
	var b := Basis(Vector3.UP, giro)
	for s: float in [-0.45, 0.45]:
		o.caja(p + b * Vector3(s, 0, 0), Vector3(0.05, 0.73, 0.93), Color("9c5a3a"), Vector3(0, giro, 0))


## Letrero de tablas torcidas, pintado a pezuña.
func _tablon(o: Obra, p: Vector3, giro: float, texto: String) -> void:
	var b := Basis(Vector3.UP, giro)
	for s: float in [-0.75, 0.75]:
		o.cono(p + b * Vector3(s, 0, -0.08), p + b * Vector3(s * 0.96, 1.75, -0.08), 0.06, 0.05, Color("7a5a3a"), 5, "madera")
	for i in 3:
		o.caja(p + b * Vector3(0.03 * (i - 1), 0.82 + i * 0.34, 0), Vector3(2.25 - 0.08 * i, 0.32, 0.07), Color("b98d57").darkened(o.azar.randf() * 0.14), Vector3(0, giro, 0.02 * (i - 1)), "madera")
	_letrero(texto, p + b * Vector3(0, 1.17, 0.06), giro, Color("5a1f14"), 0.0042, 0)


## La guaga del colegio, cruzada en el camino y con el morro en la cuneta.
func _guaga(donde: Vector3, giro: float) -> void:
	var raiz := Node3D.new()
	raiz.position = donde
	raiz.rotation = Vector3(0, giro, 0)
	add_child(raiz)
	var caida := Node3D.new()
	caida.rotation = Vector3(-0.045, 0, 0.03)
	caida.position.y = -0.1
	raiz.add_child(caida)
	var o := Obra.new(5)
	var chapa := Color("e9a52b")
	var cristal := Color("41525c")
	# A lo largo de Z, con el morro en -Z
	o.caja(Vector3(0, 1.05, 0), Vector3(2.4, 1.1, 8.4), chapa)
	o.caja(Vector3(0, 1.98, 0.05), Vector3(2.28, 0.8, 8.15), cristal)
	o.caja(Vector3(0, 2.52, 0), Vector3(2.4, 0.32, 8.4), Color("f1ead9"))
	o.caja(Vector3(0, 1.62, 0), Vector3(2.44, 0.1, 8.44), Color("f1ead9"))
	for s: float in [-1.0, 1.0]:
		for i in 7:
			o.caja(Vector3(s * 1.15, 1.98, -4.05 + i * 1.35), Vector3(0.12, 0.8, 0.16), chapa)
		for zz: float in [-2.7, 2.6]:
			o.cono(Vector3(s * 0.95, 0.48, zz), Vector3(s * 1.26, 0.48, zz), 0.5, 0.5, Color("2b2a2c"), 10)
			o.cono(Vector3(s * 1.25, 0.48, zz), Vector3(s * 1.29, 0.48, zz), 0.24, 0.2, Color("b8bcc0"), 8)
		o.cono(Vector3(s * 0.85, 0.85, -4.18), Vector3(s * 0.85, 0.85, -4.27), 0.17, 0.15, Color("fff3c4"), 8)
	o.caja(Vector3(0, 0.55, -4.25), Vector3(2.3, 0.2, 0.15), Color("6a6e72"))
	# Agujeros de colmillo y una puerta arrancada
	for i in 6:
		o.bola(Vector3(-1.2, 0.7 + (i % 3) * 0.2, -1.6 + i * 0.75), Vector3(0.05, 0.07, 0.07), Color("2e2620"), "grano")
	o.caja(Vector3(-1.23, 1.35, -3.45), Vector3(0.05, 1.7, 0.85), Color("26292c"))
	o.poner(caida)
	for t: Array in [["TRANSPORTE ESCOLAR", 1.28, 0.6, "2b2a2c", 0.0052], ["JABALÍ LIBRE", 0.86, 0.4, "4d7a2c", 0.0072]]:
		var l := Label3D.new()
		l.text = t[0]
		l.font_size = 64
		l.outline_size = 0
		l.modulate = Color(t[3])
		l.pixel_size = t[4]
		l.position = Vector3(-1.225, t[1], t[2])
		l.rotation = Vector3(0, -PI / 2.0, 0.0 if t[1] > 1.0 else 0.06)
		caida.add_child(l)
	var choque := Obra.new()
	choque.choque(Vector3(0, 1.4, 0), Vector3(2.4, 2.8, 8.4))
	choque.poner(raiz)


func _entrada() -> void:
	var o := Obra.new(11)
	var z := FIN + 2.0
	# Garita, alpacas apiladas y la barrera
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var x := s * (3.3 + i * 1.45)
			for piso in (3 if i else 2):
				_alpaca(o, _en(x, z, 0.36 + piso * 0.72), 0.06 * (piso - 1) * s)
		o.choque(_en(s * 4.9, z, 2.0), Vector3(4.8, 4.0, 1.0))
	o.cono(_en(2.3, z), _en(2.3, z, 1.25), 0.14, 0.12, Color("8a8f94"), 7)
	# Letrero oficial, corregido
	for s: float in [-1.0, 1.0]:
		o.cono(_en(-4.7 + s * 1.1, z + 5.0), _en(-4.7 + s * 1.1, z + 5.0, 2.2), 0.05, 0.05, Color("8b9196"), 6)
	o.caja(_en(-4.7, z + 5.05, 1.75), Vector3(3.0, 1.05, 0.08), Color("f4f2ea"))
	_letrero("VALDESIDIA", _en(-4.7, z + 5.11, 1.95), 0.0, Color("26282b"), 0.0062, 0)
	_letrero("ya no caza nadie", _en(-4.7, z + 5.11, 1.5), 0.0, Color("4d7a2c"), 0.0048, 0)
	# El pueblo, a lo lejos
	var cales := [Color("f0eadc"), Color("ead9b8"), Color("e6e2da"), Color("e2c9a6")]
	var maderas := [Color("3f7d5a"), Color("2f5f8a"), Color("7a3b2e")]
	for i in 7:
		for s: float in [-1.0, 1.0]:
			_casa(o, _en(s * (8.6 + o.azar.randf_range(0.0, 0.8)), FIN - 6.0 - i * 6.4), Vector3(6.0, o.azar.randf_range(3.2, 5.0), 5.0), -s * PI / 2.0,
				cales[(i * 2 + int(s > 0)) % 4], maderas[(i + int(s > 0)) % 3])
	var torre := _en(0, FIN - 34.0)
	o.caja(torre + Vector3.UP * 5.0, Vector3(4.0, 10.0, 4.0), Color("d8c49c"))
	o.caja(torre + Vector3.UP * 10.1, Vector3(4.5, 0.4, 4.5), Color("b79f74"))
	o.caja(torre + Vector3(0, 8.4, 2.02), Vector3(1.1, 1.8, 0.08), Color("3a342c"))
	o.cono(torre + Vector3.UP * 10.3, torre + Vector3.UP * 13.2, 2.9, 0.05, Color("b5623c"), 4)
	o.caja(torre + Vector3(0, 1.6, 2.02), Vector3(1.8, 3.2, 0.1), Color("5b3f29"), Vector3.ZERO, "madera")
	o.poner(self)
	_barrera = Node3D.new()
	_barrera.position = _en(2.3, z, 1.15)
	add_child(_barrera)
	var palo := Obra.new()
	for i in 8:
		palo.caja(Vector3(-0.3 - i * 0.6, 0, 0), Vector3(0.6, 0.15, 0.1), Color("f0eadc") if i % 2 else Color("c8382e"))
	palo.poner(_barrera)
	_cierre = StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	(forma.shape as BoxShape3D).size = Vector3(5.4, 4.0, 0.4)
	_cierre.add_child(forma)
	_cierre.position = _en(0, z, 2.0)
	add_child(_cierre)
