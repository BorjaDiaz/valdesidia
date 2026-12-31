extends Node3D
## Campo de pruebas: los modelos en fila al fondo, las armas en fila a la izquierda y munición infinita.
## Abre campo_pruebas.tscn y pulsa F6.
##
## Modelo nuevo: añádelo a MODELOS y, si ya tiene comportamiento propio, a _crear().
## Arma nueva: sale sola de Jugador.MODOS; su dibujo se pone en _muestra().

const PAVO := preload("res://modelos/pavo_furioso_64.gd")
const JABALI := preload("res://modelos/jabali_64.gd")
const CAZADOR := preload("res://modelos/personaje_adulto_64.gd")

## [nombre, modelo, alto, x, z]
const MODELOS := [
	["Pavo", PAVO, 1.45, -6.0, -9.5],
	["Jabalí raso", JABALI, 1.45, -4.0, -9.5],
	["Cazador", CAZADOR, 1.75, -2.0, -9.5],
	# La pandilla
	["Dani", Pandilla.MODELOS[0], 1.4, 0.3, -9.5], ["Lucía", Pandilla.MODELOS[1], 1.3, 1.7, -9.5],
	["Álvaro", Pandilla.MODELOS[2], 1.3, 3.1, -9.5], ["Manu", Pandilla.MODELOS[3], 1.3, 4.5, -9.5],
	# Tres juntos, para lo que afecta a varios a la vez
	["", PAVO, 1.45, 6.0, -9.5], ["", PAVO, 1.45, 7.3, -9.5], ["", PAVO, 1.45, 6.65, -10.6],
]
const REAPARECE := 4.5             ## Segundos desde que caen; el cuerpo tarda 2,5 en borrarse y la vaca, 4,2 en irse
const SALIDA := Vector3(0, 0.05, 2)
const FILA_ARMAS := Vector3(-7.0, 0, 3.4)
const EN_FILA := 6                 ## Las siguientes van en otra fila, a la derecha

const TECLAS := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "' (junto al 0)"]

var _jugador: Jugador
var _ui: Interfaz
var _atacan := false
var _vidas := {}                   ## objetivo -> su cartel


func _ready() -> void:
	Controles.registrar()
	_luz()
	_recinto()
	_jugador = Jugador.new()
	_jugador.position = SALIDA
	_jugador.municion_infinita = true
	add_child(_jugador)
	_jugador.municion = 1
	_jugador.tiene_balon = true
	_jugador.desatascadores = 3
	_jugador.tiene_desatascador = true
	_jugador.croquetas = 8
	_jugador.tiene_tupper = true
	_jugador.pilas = 1
	_jugador.tiene_radio = true
	_jugador.huevos = 12
	_jugador.tiene_gallina = true
	_jugador.vacas = 6
	_jugador.tiene_bazuca = true
	_jugador.munecos = 8
	_jugador.tiene_muneco = true
	_jugador.masa = 150
	_jugador.tiene_churrera = true
	_jugador.dardos = 150
	_jugador.tiene_dardos = true
	_jugador.cargas = 30
	_jugador.tiene_prototipo = true
	_ui = Interfaz.new()
	_ui.jugador = _jugador
	add_child(_ui)
	_jugador.cambio.connect(func() -> void: _ui.actualizar(_jugador))
	_jugador.herido.connect(_ui.herida)
	_jugador.disparo.connect(_ui.disparo)
	_jugador.cargando.connect(_ui.cargando)
	_jugador.modo_cambiado.connect(func(nombre: String) -> void: _ui.modo(nombre))
	_jugador.caido.connect(_al_caer)
	_ui.repetir.connect(func() -> void:
		get_tree().paused = false
		get_tree().reload_current_scene())
	_ui.actualizar(_jugador)
	_ui.modo("Juegas con %s · P: cambiar de protagonista\nT: que los enemigos ataquen o se queden quietos" % Pandilla.nombre(), 8.0)
	for i in Jugador.MODOS.size():
		_puesto(i)
	for m: Array in MODELOS:
		_poner(m)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_key_input(evento: InputEvent) -> void:
	var tecla := evento as InputEventKey
	if tecla.pressed and not tecla.echo and tecla.physical_keycode == KEY_T:
		_que_ataquen(not _atacan)
	elif Pandilla.toca(evento):
		Pandilla.siguiente()
		get_tree().reload_current_scene()


func _que_ataquen(si: bool) -> void:
	_atacan = si
	for p in get_tree().get_nodes_in_group("pavos"):
		if p is EnemigoPavo:
			p.quieto = not si
			if not si:
				p.reiniciar()      # cada uno a su sitio
	_ui.modo("Los enemigos atacan" if si else "Los enemigos se quedan quietos")


func _process(_delta: float) -> void:
	for quien: Node3D in _vidas:
		var cartel: Label3D = _vidas[quien]
		cartel.text = cartel.get_meta("nombre") + "♥".repeat(maxi(quien.get("vida"), 0))


func _al_caer() -> void:
	await get_tree().create_timer(1.2, false).timeout
	_que_ataquen(false)
	_jugador.reaparecer(SALIDA)


# ---------------------------------------------------------------------------
# Modelos
# ---------------------------------------------------------------------------
func _crear(m: Array) -> CharacterBody3D:
	if m[1] == PAVO or m[1] == JABALI:
		var p: EnemigoPavo = EnemigoJabali.new() if m[1] == JABALI else EnemigoPavo.new()
		p.objetivo = _jugador
		p.quieto = not _atacan
		return p
	var q := Maniqui.new()
	q.modelo = m[1].new()
	q.alto = m[2]
	return q


func _poner(m: Array) -> void:
	var quien := _crear(m)
	quien.position = Vector3(m[3], 0.05, m[4])
	quien.rotation.y = PI
	add_child(quien)
	quien.connect("golpeado", _ui.acierto)
	var cartel := _letrero("", Vector3(0, m[2] + 0.45, 0), Color("ff5a4d"), 0.005, quien)
	cartel.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cartel.set_meta("nombre", m[0] + "\n" if m[0] else "")
	_vidas[quien] = cartel
	quien.connect("muerto", func() -> void:
		cartel.visible = false
		_vidas.erase(quien)
		get_tree().create_timer(REAPARECE, false).timeout.connect(_poner.bind(m)))


# ---------------------------------------------------------------------------
# Armas
# ---------------------------------------------------------------------------
func _puesto(arma: int) -> void:
	var sitio := FILA_ARMAS + Vector3(0, 0, -2.0 * arma)
	if arma >= EN_FILA:
		sitio = Vector3(-FILA_ARMAS.x, 0, -2.0 * (arma - EN_FILA))
	_caja(sitio + Vector3(0, 0.3, 0), Vector3(0.7, 0.6, 0.7), "8b8179")
	var muestra := _muestra(arma)
	muestra.position = sitio + Vector3(0, 0.88, 0)
	add_child(muestra)
	create_tween().set_loops().tween_property(muestra, "rotation:y", TAU, 4.0).from(0.0)
	var nombres: Array = Jugador.MODOS[arma]
	if arma == 10:
		nombres = ["Arma experimental", "Girar la ruleta"]
	var nombre := _letrero("%s · %s" % [TECLAS[arma], nombres[0]] + ("\nQ · " + nombres[1] if nombres.size() > 1 else ""), sitio + Vector3(0, 1.55, 0), Color.WHITE, 0.0032)
	nombre.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# Basta con acercarse para llevarla en la mano
	var zona := Area3D.new()
	zona.collision_layer = 0
	zona.collision_mask = 2
	var forma := CollisionShape3D.new()
	forma.shape = SphereShape3D.new()
	(forma.shape as SphereShape3D).radius = 0.95
	zona.add_child(forma)
	zona.position = sitio + Vector3(0, 0.6, 0)
	zona.body_entered.connect(func(_quien: Node3D) -> void:
		if _jugador.arma != arma:
			_jugador.elegir_arma(arma)
			Sonidos.tocar("recoger"))
	add_child(zona)


func _muestra(arma: int) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	match arma:
		0:
			malla.mesh = Balon.esfera(0.16)
			var nieve := StandardMaterial3D.new()
			nieve.albedo_color = Pelota.COLOR
			malla.material_override = nieve
		1:
			malla.mesh = Balon.esfera(0.24)
			malla.material_override = Balon.material()
		2:
			var d := Desatascador.dibujar()
			d.scale = Vector3.ONE * 1.3
			d.rotation.x = -PI / 2.0
			d.position.y = -0.27
			malla.add_child(d)
		3:
			malla.add_child(ManoTupper.suelto())
		4:
			var r := Radiocasete.dibujar()
			r.scale = Vector3.ONE * 1.5
			malla.add_child(r)
		5:
			malla.add_child(Gallina.suelta())
		6:
			malla.add_child(BazucaVacas.suelto())
		7:
			malla.add_child(Abuelo.suelto())
		8:
			malla.add_child(Churrera.suelta())
		9:
			malla.add_child(Lanzadardos.suelta())
		10:
			malla.add_child(ArmaExperimental.suelta())
		_:
			malla.mesh = BoxMesh.new()     # arma sin dibujo todavía
			malla.scale = Vector3.ONE * 0.3
	return malla


# ---------------------------------------------------------------------------
# Escenario
# ---------------------------------------------------------------------------
func _recinto() -> void:
	_caja(Vector3(0, -0.5, -9), Vector3(26, 1, 30), "85857f")
	_caja(Vector3(0, 3, -17), Vector3(26, 6, 0.5), "9a9a94")
	_caja(Vector3(0, 3, 5), Vector3(26, 6, 0.5), "9a9a94")
	for lado: float in [-1.0, 1.0]:
		_caja(Vector3(lado * 12, 3, -8.5), Vector3(0.5, 6, 27), "8f8f8a")


func _caja(centro: Vector3, tam: Vector3, color: String) -> void:
	var malla := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	malla.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color)
	malla.material_override = m
	malla.position = centro
	add_child(malla)
	var cuerpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = tam
	forma.shape = s
	cuerpo.add_child(forma)
	malla.add_child(cuerpo)


func _letrero(texto: String, donde: Vector3, color: Color, pixel: float, padre: Node = self) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font_size = 64
	l.outline_size = 14
	l.modulate = color
	l.pixel_size = pixel
	l.position = donde
	padre.add_child(l)
	return l


func _luz() -> void:
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48, 35, 0)
	sol.light_energy = 0.6
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 40.0
	add_child(sol)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("a9b4bf")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c3ccd6")
	e.ambient_light_energy = 0.45
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
