extends Node3D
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
## Al pasar de cada Z: [z, "decir" o "whatsapp", textos]
const MOMENTOS := [
	[3.0, "whatsapp", ["Remedios: ¿Alguien ha visto a Paquito? Lleva una bombilla."]],
	[-1.0, "decir", ["Remedios: Si te matan, que sea en enero.", "Remedios: Este año todavía cobro la ayuda por ti."]],
	[-15.0, "whatsapp", ["Puri: ¿Qué son esos gritos?", "Loli: Mi marido.", "Puri: Ah, vale."]],
	[-33.0, "decir", ["Vecina: ¡Niño! No salgas en la tele con esa pinta."]],
	[-53.0, "whatsapp", ["Fermín: Que no se muera ningún pavo en plano.", "Fermín: Están facturados como actividad cultural."]],
	[-57.0, "decir", ["Vecino: Aquí está prohibido jugar a la pelota.", "Paquito: Están atacando los pavos.", "Vecino: Los pavos no pone nada."]],
	[-78.0, "whatsapp", ["Ayuntamiento: Gran ambiente en la muestra de ave viva."]],
]

var _jugador: Jugador
var _ui: Interfaz
var _momento := 0
var _control := Vector3(0, 0.1, 3.0)
var _tiempo := 0.0
var _caidas := 0
var _pavos_muertos := 0
var _presentada := false
var _quemada := false
var _verbena := false
var _por_la_cola := false
var _de_culo := false
var _chocolatada := false
var _supositorio := false
var _sentado := false
var _carteles := 0
var _acabado := false


func _enter_tree() -> void:
	Controles.registrar()


func _ready() -> void:
	Engine.time_scale = 1.0
	_luz()
	_calle()
	_bar()
	_jugador = Jugador.new()
	_jugador.position = _control
	add_child(_jugador)
	_ui = Interfaz.new()
	_ui.jugador = _jugador
	add_child(_ui)
	_jugador.cambio.connect(func() -> void: _ui.actualizar(_jugador))
	_jugador.herido.connect(_ui.herida)
	_jugador.disparo.connect(_ui.disparo)
	_jugador.cargando.connect(_ui.cargando)
	_jugador.caido.connect(_al_caer)
	_jugador.modo_cambiado.connect(_al_cambiar_modo)
	_ui.repetir.connect(_repetir)
	_ui.actualizar(_jugador)
	_ui.modo("Q: cambiar disparo", 8.0)
	for p: Array in PAVOS:
		var e := EnemigoPavo.new()
		e.objetivo = _jugador
		e.position = Vector3(p[0], 0.05, p[1])
		e.rotation.y = PI + randf_range(-0.6, 0.6)
		e.golpeado.connect(_ui.acierto)
		e.muerto.connect(_al_morir_pavo)
		add_child(e)
	for o: Array in OBJETOS:
		var r := Recogible.new()
		r.tipo = o[0]
		r.position = Vector3(o[1], 0.7, o[2])
		r.recogido.connect(_al_recoger)
		add_child(r)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if _acabado:
		return
	_tiempo += delta
	while _momento < MOMENTOS.size() and _jugador.global_position.z < MOMENTOS[_momento][0]:
		var m: Array = MOMENTOS[_momento]
		if m[1] == "decir":
			_ui.decir(m[2])
		else:
			_ui.whatsapp("\n".join(PackedStringArray(m[2])))
		_momento += 1
	if _jugador.vivo and _jugador.global_position.z < FIN - 2.0:
		_terminar()


func _al_morir_pavo() -> void:
	_pavos_muertos += 1
	_ui.sumar(100)
	# Parón brevísimo para que el golpe se note.
	Engine.time_scale = 0.08
	get_tree().create_timer(0.05, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)


func _al_cambiar_modo(nombre: String) -> void:
	_ui.modo(nombre)
	if nombre == "Bola meada" and not _presentada:
		_presentada = true
		_ui.decir(["Paquito: Es limonada."])
	elif nombre == "Croqueta ardiendo" and not _quemada:
		_quemada = true
		_ui.decir(["Paquito: Por fuera quema.", "Paquito: Por dentro sigue congelada."])
	elif nombre == "Verbena" and not _verbena:
		_verbena = true
		_ui.decir(["Vecina: ¡Baja eso, que mañana se trabaja!", "Paquito: ¿Quién?"])
	elif nombre == "Francotirador" and not _por_la_cola:
		_por_la_cola = true
		_ui.decir(["Paquito: Por aquí se ve hasta Cuenca."])
	elif nombre == "De culo" and not _de_culo:
		_de_culo = true
		_ui.decir(["Paquito: Así va la gente al Ayuntamiento."])
	elif nombre == "Abuelo de la siesta" and not _sentado:
		_sentado = true
		_ui.decir(["Paquito: Clavado al de verdad.", "Paquito: Solo se levanta para eso."])
	elif nombre == "Chocolate hirviendo" and not _chocolatada:
		_chocolatada = true
		_ui.decir(["Paquito: A la temperatura del bar Manolo.", "Paquito: Se podrá beber en marzo."])
	elif nombre == "Supositorio" and not _supositorio:
		_supositorio = true
		_ui.decir(["Paquito: Lo pone en la caja: vía rectal.", "Paquito: Por delante también funciona."])


func _al_recoger(tipo: String) -> void:
	if tipo == "balon":
		_control = Vector3(-3.0, 0.1, -47.0)
		_ui.decir(["Paquito: Un balón de los duros.", "Paquito: Este dejó sin hijos al profesor de gimnasia."])
	elif tipo == "desatascador":
		_ui.decir(["Paquito: El desatascador del bar Manolo.", "Paquito: Está sin estrenar. Eso explica el baño."])
	elif tipo == "radiocasete":
		_ui.decir(["Paquito: El radiocasete de la peña.", "Paquito: La cinta lleva dentro desde el 92. No sale."])
	elif tipo == "bazuca":
		_ui.decir(["Paquito: Un bazuca con vacas.", "Paquito: Es de una subvención para la ganadería."])
	elif tipo == "muneco":
		_ui.decir(["Paquito: Un muñeco de mi abuelo.", "Paquito: Le aprietas la barriga y hace lo mismo que él."])
	elif tipo == "churrera":
		_ui.decir(["Paquito: La churrera de las fiestas.", "Paquito: El aceite es el mismo desde el 2003."])
	elif tipo == "dardos":
		_ui.decir(["Paquito: Una Pupamatic, del bazar.", "Paquito: La retiraron en doce países. Aquí la rebajaron."])
	elif tipo == "gallina":
		_ui.decir(["Paquito: La gallina de mi abuela.", "Paquito: Pone sola. Solo hay que apretar."])
	elif tipo == "tupper":
		_ui.decir(["Paquito: Croquetas de la boda de mi prima.", "Paquito: Ya se ha divorciado dos veces."])


func _al_caer() -> void:
	_caidas += 1
	_ui.decir(["Se te ha acabado la Paciencia."])
	await get_tree().create_timer(1.8, false).timeout
	for p: EnemigoPavo in get_tree().get_nodes_in_group("pavos"):
		p.reiniciar()
	if _jugador.tiene_balon:
		_jugador.municion = maxi(_jugador.municion, 5)
	if _jugador.tiene_desatascador:
		_jugador.desatascadores = maxi(_jugador.desatascadores, 6)
	if _jugador.tiene_tupper:
		_jugador.croquetas = maxi(_jugador.croquetas, 4)
	if _jugador.tiene_radio:
		_jugador.pilas = maxi(_jugador.pilas, 3)
	if _jugador.tiene_gallina:
		_jugador.huevos = maxi(_jugador.huevos, 8)
	if _jugador.tiene_bazuca:
		_jugador.vacas = maxi(_jugador.vacas, 3)
	if _jugador.tiene_muneco:
		_jugador.munecos = maxi(_jugador.munecos, 4)
	if _jugador.tiene_churrera:
		_jugador.masa = maxi(_jugador.masa, 60)
	if _jugador.tiene_dardos:
		_jugador.dardos = maxi(_jugador.dardos, 60)
	_jugador.reaparecer(_control)


func _terminar() -> void:
	_acabado = true
	_ui.final("Bar Manolo", "Paquito: Hay un muerto en la barra.\nManolo: Lleva ahí desde el vermú. Mientras consuma.\n\nTiempo: %d:%02d\nPavos: %d de %d · Carteles: %d de 3 · Caídas: %d\n\nFin del prototipo." % [
		int(_tiempo) / 60, int(_tiempo) % 60, _pavos_muertos, PAVOS.size(), _carteles, _caidas])


func _repetir() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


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
				_ui.decir(["Paquito: Ya está más limpio que con él."]))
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
	# Panza arriba y a lo largo de la barra
	difunto.position = Vector3(-0.8, 1.42, FIN - 6)
	difunto.rotation = Vector3(PI / 2.0, PI / 2.0, 0)
	add_child(difunto)
	difunto._sombra.visible = false        # la sombra de suelo no pinta nada sobre la barra
	var lampara := OmniLight3D.new()
	lampara.position = Vector3(0, 3.2, FIN - 4)
	lampara.light_color = Color("ffd9a0")
	lampara.omni_range = 9.0
	add_child(lampara)


func _caja(centro: Vector3, tam: Vector3, color: String, solida := true) -> void:
	var malla := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	malla.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color)
	malla.material_override = m
	malla.position = centro
	add_child(malla)
	if solida:
		var cuerpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = tam
		forma.shape = s
		cuerpo.add_child(forma)
		malla.add_child(cuerpo)


func _letrero(texto: String, donde: Vector3, giro: float, color: Color, pixel: float) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font_size = 64
	l.outline_size = 14
	l.modulate = color
	l.pixel_size = pixel
	l.position = donde
	l.rotation.y = giro
	add_child(l)
