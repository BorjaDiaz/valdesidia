class_name Mapa
extends Node3D
## Lo que comparten todos los mapas: el jugador, el HUD, los enemigos, los avisos por el camino y las caídas.
##
## Cada mapa hace su escenario en _ready(), llama a _empezar() y luego pone sus enemigos y objetos.
## Se avanza siempre hacia -Z.

var _jugador: Jugador
var _ui: Interfaz
var _guion: Array = []             ## Los _momentos() de este mapa
var _momento := 0
var _control := Vector3(0, 0.1, 3.0)          ## Dónde se reaparece
var _giro_control := 0.0
var _tiempo := 0.0
var _caidas := 0
var _pavos_muertos := 0
var _tiros := 0
var _aciertos := 0
var _comentado := {}
var _carteles := 0
var _acabado := false
var _juntos: Array[int] = []       ## Con quién se puede jugar: el que empieza y los amigos recogidos
var _inicio := Vector3.ZERO


func _enter_tree() -> void:
	Controles.registrar()


## Lo que se va diciendo por el camino: [z, "decir", "whatsapp" o "aviso", textos].
func _momentos() -> Array:
	return []


func _llegado() -> bool:
	return false


func _terminar() -> void:
	_acabado = true


func _empezar() -> void:
	Engine.time_scale = 1.0
	_guion = _momentos()
	_jugador = Jugador.new()
	_jugador.position = _control
	add_child(_jugador)
	_inicio = _control
	_juntos = [Pandilla.quien]
	_ui = Interfaz.new()
	_ui.jugador = _jugador
	add_child(_ui)
	_jugador.cambio.connect(func() -> void: _ui.actualizar(_jugador))
	_jugador.herido.connect(_ui.herida)
	_jugador.disparo.connect(_ui.disparo)
	_jugador.sellado.connect(_ui.rotulos.sellar)
	_jugador.disparo.connect(func() -> void: _tiros += 1)
	_jugador.cargando.connect(_ui.cargando)
	_jugador.caido.connect(_al_caer)
	_jugador.modo_cambiado.connect(_al_cambiar_modo)
	_ui.repetir.connect(_repetir)
	_ui.actualizar(_jugador)
	_ui.modo("Juegas con %s\nP: cambiar de protagonista · Q: cambiar disparo" % Pandilla.nombre(), 8.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _poner_enemigo(e: EnemigoPavo, donde: Vector3) -> void:
	e.objetivo = _jugador
	e.position = donde
	e.rotation.y = PI + randf_range(-0.6, 0.6)
	e.golpeado.connect(_ui.acierto)
	e.golpeado.connect(func() -> void: _aciertos += 1)
	e.muerto.connect(_al_morir_pavo)
	add_child(e)


func _poner_objeto(tipo: String, donde: Vector3) -> void:
	var r := Recogible.new()
	r.tipo = tipo
	r.position = donde
	r.recogido.connect(_al_recoger)
	add_child(r)


func _process(delta: float) -> void:
	if _acabado:
		return
	_tiempo += delta
	while _momento < _guion.size() and _jugador.global_position.z < _guion[_momento][0]:
		var m: Array = _guion[_momento]
		var textos: Array = Pandilla.frases(m[2]) if m[2] is String else con_nombre(m[2])
		if m[1] == "aviso":
			_ui.modo(m[2], 6.0)
			_momento += 1
			continue
		if m[1] == "decir":
			_ui.decir(textos)
		else:
			_ui.whatsapp("\n".join(PackedStringArray(textos)))
		_momento += 1
	if _jugador.vivo and _llegado():
		_terminar()


## Los textos con el nombre de quien juega ahora donde ponga {yo}.
static func con_nombre(textos: Array) -> Array:
	return textos.map(func(f: String) -> String: return f.replace("{yo}", Pandilla.nombre()))


func _poner_amigo(quien: int, donde: Vector3) -> Amigo:
	var a := Amigo.new()
	a.quien = quien
	a.jugador = _jugador
	a.position = donde
	a.encontrado.connect(_al_encontrar.bind(a))
	add_child(a)
	_ui.caras.juntar(Pandilla.quien, true)
	return a


func _al_encontrar(quien: int, _a: Amigo) -> void:
	_juntos.append(quien)
	_ui.caras.juntar(quien)
	_ui.modo("%s se apunta\nP: cambiar de niño" % Pandilla.NOMBRES[quien], 4.0)
	Sonidos.tocar("recoger")


func _cambiar_a(quien: int) -> void:
	Pandilla.quien = quien
	_jugador.cambiar_de_ropa()
	_ui.caras.resaltar(quien)
	_ui.modo("Juegas con %s" % Pandilla.nombre())
	Sonidos.tocar("encajar")


func _al_morir_pavo() -> void:
	_pavos_muertos += 1
	_ui.sumar(100)
	# Parón brevísimo para que el golpe se note.
	Engine.time_scale = 0.08
	get_tree().create_timer(0.05, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)


func _al_cambiar_modo(nombre: String) -> void:
	_ui.modo(nombre)
	_comentar(nombre)


func _al_recoger(tipo: String) -> void:
	_comentar(tipo)


## Cada arma y cada disparo se comentan una sola vez.
func _comentar(que: String) -> void:
	var frases := Pandilla.frases(que)
	if frases and not _comentado.has(que):
		_comentado[que] = true
		_ui.decir(frases)


## Con amigos, pasa al siguiente sin parar la partida. Sin ellos, solo al principio: se empieza con otro.
func _unhandled_key_input(evento: InputEvent) -> void:
	if not Pandilla.toca(evento) or _acabado:
		return
	if _juntos.size() > 1:
		if _jugador.vivo:
			_cambiar_a(_juntos[(_juntos.find(Pandilla.quien) + 1) % _juntos.size()])
	elif _momento < 2 and _jugador.global_position.distance_to(_inicio) < 15.0:
		Pandilla.siguiente()
		get_tree().reload_current_scene()


func _al_caer() -> void:
	_caidas += 1
	_ui.decir(["Se te ha acabado la Paciencia."])
	await get_tree().create_timer(1.8, false).timeout
	_recolocar()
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
	_jugador.reaparecer(_control, _giro_control)


## Cada enemigo, a su sitio. Los mapas con encuentros repiten solo el último.
func _recolocar() -> void:
	for p: EnemigoPavo in get_tree().get_nodes_in_group("pavos"):
		p.reiniciar()


## Lo llaman los encuentros con el que acaba de morir.
func _al_caer_enemigo(_e: EnemigoPavo) -> void:
	pass


func _repetir() -> void:
	get_tree().paused = false
	Pandilla.quien = _juntos[0]        # se empieza otra vez con el mismo
	get_tree().reload_current_scene()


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


func _letrero(texto: String, donde: Vector3, giro: float, color: Color, pixel: float, borde := 14) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font_size = 64
	l.outline_size = borde
	l.modulate = color
	l.pixel_size = pixel
	l.position = donde
	l.rotation.y = giro
	add_child(l)
