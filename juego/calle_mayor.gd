extends Mapa
## Prototipo en cajas grises: de la parada del autobús al bar Manolo.
## La calle va hacia -Z. Para cambiar el recorrido, edita las listas de aquí abajo.

const ANCHO := 10.0
const FIN := -96.0

## [x, z] de cada pavo, en el orden en que te los encuentras.
const PAVOS := [
	[0.5, -24.0],
	[-2.5, -37.0], [2.5, -39.0],
	[-2.0, -60.0], [2.0, -61.0], [0.0, -64.0],
	[-3.0, -80.0], [3.0, -80.0], [-1.2, -84.0], [1.2, -84.0], [0.0, -88.0],
]
## [tipo, x, z]
const OBJETOS := [
	["croqueta", 3.8, -30.0], ["balon", -8.5, -47.0], ["croqueta", -7.5, -45.2],
	["balones", 3.8, -56.0], ["croqueta", -3.8, -70.0], ["balones", 0.0, -72.0],
	["desatascador", -2.2, -67.0], ["tupper", 0.0, -75.5],
	["radiocasete", 0.4, -52.5],
	["gallina", 0.6, -78.5],
	["bazuca", 1.2, -58.0],
	["muneco", 1.6, -65.5],
	["churrera", -1.4, -54.3],
	["dardos", 2.2, -69.5],
]
## Obstáculos: [centro, tamaño, color]
const OBSTACULOS := [
	[Vector3(-3.2, 0.6, -18.0), Vector3(2.0, 1.2, 4.2), "7d8790"],     # coche
	[Vector3(3.6, 0.65, -27.0), Vector3(1.4, 1.3, 2.4), "6d7a6f"],     # contenedor
	[Vector3(-1.8, 0.3, -31.5), Vector3(4.0, 0.6, 0.3), "b9a46a"],     # valla
	[Vector3(2.8, 0.6, -51.5), Vector3(2.0, 1.2, 4.2), "8b8179"],      # coche
	[Vector3(-3.0, 0.45, -57.0), Vector3(2.6, 0.9, 1.6), "a39a88"],    # palé de ladrillos
	[Vector3(1.6, 0.3, -68.0), Vector3(4.4, 0.6, 0.3), "b9a46a"],      # valla
	[Vector3(-2.6, 0.45, -75.0), Vector3(1.6, 0.9, 1.6), "a39a88"],    # palé
	[Vector3(2.8, 0.65, -76.5), Vector3(1.4, 1.3, 2.4), "6d7a6f"],     # contenedor
]
## Al pasar de cada Z: [z, "decir" o "whatsapp", textos]. Un texto suelto es una clave de Pandilla.FRASES o de GRUPO
const MOMENTOS := [
	[3.0, "whatsapp", "mensaje"],
	[-1.0, "decir", "salida"],
	[-6.0, "whatsapp", "plan"],
	[-15.0, "whatsapp", ["Puri: ¿Qué son esos gritos?", "Loli: Mi marido.", "Puri: Ah, vale."]],
	[-24.0, "whatsapp", "reclamacion"],
	[-33.0, "decir", "tele"],
	[-42.0, "whatsapp", "farola"],
	[-53.0, "whatsapp", ["Fermín: Que no se muera ningún pavo en plano.", "Fermín: Están facturados como actividad cultural."]],
	[-57.0, "decir", "pelota"],
	[-65.0, "whatsapp", "ayuda"],
	[-78.0, "whatsapp", ["Ayuntamiento: Gran ambiente en la muestra de ave viva."]],
	[-87.0, "whatsapp", "parte"],
]

func _ready() -> void:
	_control = Vector3(0, 0.1, 3.0)
	_luz()
	_calle()
	_bar()
	_empezar()
	for p: Array in PAVOS:
		_poner_enemigo(EnemigoPavo.new(), Vector3(p[0], 0.05, p[1]))
	for o: Array in OBJETOS:
		_poner_objeto(o[0], Vector3(o[1], 0.7, o[2]))


func _momentos() -> Array:
	return MOMENTOS


func _llegado() -> bool:
	return _jugador.global_position.z < FIN - 2.0


func _al_recoger(tipo: String) -> void:
	if tipo == "balon":
		_control = Vector3(-3.0, 0.1, -47.0)
	super(tipo)


func _terminar() -> void:
	_acabado = true
	_ui.final("Bar Manolo", "\n".join(PackedStringArray(Pandilla.frases("final"))) + "\n\nTiempo: %d:%02d\nPavos: %d de %d · Carteles: %d de 3 · Caídas: %d\n\nFin del prototipo." % [
		int(_tiempo) / 60, int(_tiempo) % 60, _pavos_muertos, PAVOS.size(), _carteles, _caidas])


# ---------------------------------------------------------------------------
# Escenario
# ---------------------------------------------------------------------------
func _luz() -> void:
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48, 35, 0)
	sol.light_energy = 0.6
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 60.0
	add_child(sol)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("a9b4bf")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c3ccd6")
	e.ambient_light_energy = 0.45
	e.fog_enabled = true
	e.fog_light_color = Color("a9b4bf")
	e.fog_density = 0.012
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)


func _calle() -> void:
	_caja(Vector3(0, -0.5, -48), Vector3(40, 1, 130), "85857f")
	_caja(Vector3(0, 2.5, 7.5), Vector3(ANCHO + 2, 5, 1), "8f8f8f")
	var semilla := RandomNumberGenerator.new()
	semilla.seed = 2009
	for lado: float in [-1.0, 1.0]:
		var z := 7.0
		while z > FIN:
			var largo := semilla.randf_range(5.5, 8.5)
			# El local de la peña es un hueco en la fachada izquierda, entre -44 y -50.
			if lado < 0.0 and z > -44.0 and z - largo < -42.0:
				largo = z + 44.0
			elif lado < 0.0 and is_equal_approx(z, -44.0):
				z = -50.0
				continue
			largo = minf(largo, z - FIN)
			if largo < 0.05:
				break
			var alto := semilla.randf_range(4.5, 8.0)
			var gris := semilla.randf_range(0.5, 0.68)
			_caja(Vector3(lado * (ANCHO / 2 + 3), alto / 2, z - largo / 2), Vector3(6, alto, largo), Color(gris, gris, gris * 0.97).to_html(false))
			for v in int(largo / 2.6):
				_caja(Vector3(lado * ANCHO / 2, 3.2, z - 1.4 - v * 2.6), Vector3(0.12, 1.2, 0.9), "4c5258", false)
			z -= largo
	# Peña de caza
	_caja(Vector3(-11, 2, -47), Vector3(0.5, 4, 6), "77716a")
	_caja(Vector3(-8, 4.1, -47), Vector3(6, 0.3, 6), "77716a")
	_letrero("PEÑA EL CARTUCHO\nSOLO SOCIOS", Vector3(-4.9, 3.4, -47), PI / 2.0, Color("f3efe2"), 0.007)
	# Parada
	_caja(Vector3(3.4, 1.3, 2.0), Vector3(0.15, 2.6, 3.0), "6f7f8a")
	_caja(Vector3(2.7, 2.65, 2.0), Vector3(1.6, 0.12, 3.0), "6f7f8a")
	_letrero("PARADA\nPróximo autobús: 2014", Vector3(3.3, 1.7, 2.0), -PI / 2.0, Color("ffffff"), 0.005)
	_letrero("CALLE MAYOR\n(antes de otro señor)", Vector3(-4.85, 2.4, -5.0), PI / 2.0, Color("ffffff"), 0.005)
	var lemas := ["VOTA FERMÍN\nLo de siempre,\npero facturado", "FERMÍN\nEscucha.\nNo contesta.", "CON FERMÍN\nlas luces\nse ven"]
	for i in 3:
		var c := Cartel.new()
		c.texto = lemas[i]
		c.position = Vector3([-2.6, 0.4, 3.0][i], 1.5, [-9.0, -11.0, -13.0][i])
		c.roto.connect(func() -> void:
			_carteles += 1
			_ui.acierto()
			_ui.sumar(50)
			if _carteles == 3:
				_ui.decir(Pandilla.frases("carteles")))
		add_child(c)
	for o: Array in OBSTACULOS:
		_caja(o[0], o[1], o[2])


func _bar() -> void:
	# Fachada con puerta de 2,4 m y sala de 10 x 9
	_caja(Vector3(-3.1, 2, FIN), Vector3(3.8, 4, 0.4), "9a8f80")
	_caja(Vector3(3.1, 2, FIN), Vector3(3.8, 4, 0.4), "9a8f80")
	_caja(Vector3(0, 3.3, FIN), Vector3(2.4, 1.4, 0.4), "9a8f80")
	_caja(Vector3(-5.2, 2, FIN - 4.5), Vector3(0.4, 4, 9), "857b6e")
	_caja(Vector3(5.2, 2, FIN - 4.5), Vector3(0.4, 4, 9), "857b6e")
	_caja(Vector3(0, 2, FIN - 9), Vector3(10.8, 4, 0.4), "857b6e")
	_caja(Vector3(0, 0.55, FIN - 6), Vector3(7, 1.1, 0.9), "6b4a30")
	_letrero("BAR MANOLO", Vector3(0, 3.35, FIN + 0.25), 0.0, Color("ffd21c"), 0.012)
	var difunto := PavoFurioso64.new()
	difunto.auto_animar = false
	difunto.scale = Vector3.ONE * 0.82     # como los de la calle (ver EnemigoPavo.talla)
	# Panza arriba y a lo largo de la barra
	difunto.position = Vector3(-0.8, 1.4, FIN - 6)
	difunto.rotation = Vector3(PI / 2.0, PI / 2.0, 0)
	add_child(difunto)
	difunto._sombra.visible = false        # la sombra de suelo no pinta nada sobre la barra
	var lampara := OmniLight3D.new()
	lampara.position = Vector3(0, 3.2, FIN - 4)
	lampara.light_color = Color("ffd9a0")
	lampara.omni_range = 9.0
	add_child(lampara)
