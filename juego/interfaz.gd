class_name Interfaz
extends CanvasLayer
## HUD de cuatro esquinas al estilo de las consolas de 64 bits, pausa y pantalla final.

signal repetir

const AMARILLO := Color("ffd21c")
const MARGEN := 22.0

var jugador: Jugador
var _cara: Cara
var caras: FilaCaras                ## Los amigos que llevas; vacía en los mapas sin amigos
var _vida: Label
var _icono: IconoArma
var _municion: Label
var _modo: Label
var _modo_resta := 0.0
var _puntos: Label
var _aviso: HBoxContainer
var _inicial: Label
var _aviso_texto: Label
var _avisos: Array[String] = []
var _dialogo: Label
var _mira: Mira
var _total := 0
var _rojo: ColorRect
var _panel: PanelContainer
var _titulo: Label
var _texto: Label
var _continuar: Button
var _cola: Array[String] = []
var _dialogo_resta := 0.0
var _aviso_resta := 0.0
var terminado := false
var rotulos: Rotulos               ## Título de la fase, oleadas y el sello de la aduana


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rojo = ColorRect.new()
	_rojo.color = Color(0.7, 0.05, 0.05, 0.0)
	_rojo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rojo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rojo)
	_mira = Mira.new()
	add_child(_mira)

	# Abajo a la izquierda: radar, cara y Paciencia
	var izquierda := _esquina(Control.PRESET_BOTTOM_LEFT)
	var radar := Radar.new()
	radar.jugador = jugador
	izquierda.add_child(radar)
	_cara = Cara.new()
	_cara.size_flags_vertical = Control.SIZE_SHRINK_END
	izquierda.add_child(_cara)
	var pila := VBoxContainer.new()
	pila.alignment = BoxContainer.ALIGNMENT_END
	pila.add_theme_constant_override("separation", -14)
	pila.add_child(_texto_hud(15, "PACIENCIA"))
	_vida = _texto_hud(50, "100")
	pila.add_child(_vida)
	izquierda.add_child(pila)

	# Abajo a la derecha: arma y munición
	var derecha := _esquina(Control.PRESET_BOTTOM_RIGHT)
	_icono = IconoArma.new()
	_icono.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	derecha.add_child(_icono)
	_municion = _texto_hud(50)
	derecha.add_child(_municion)

	# Encima del arma: nombre del disparo, solo un momento al cambiarlo
	_modo = _texto_hud(22)
	add_child(_modo)
	_modo.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_modo.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_modo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_modo.offset_left = -MARGEN
	_modo.offset_right = -MARGEN
	_modo.offset_top = -MARGEN - 76.0
	_modo.offset_bottom = -MARGEN - 76.0

	# Arriba a la derecha: puntos
	_puntos = _texto_hud(56, "0")
	_esquina(Control.PRESET_TOP_RIGHT).add_child(_puntos)

	# Arriba a la izquierda: las caras de la pandilla y, debajo, el grupo de WhatsApp: un mensaje cada vez, de dos líneas
	caras = FilaCaras.new()
	_esquina(Control.PRESET_TOP_LEFT).add_child(caras)
	_aviso = _esquina(Control.PRESET_TOP_LEFT)
	var retrato := PanelContainer.new()
	retrato.custom_minimum_size = Vector2(46, 46)
	retrato.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var disco := StyleBoxFlat.new()
	disco.bg_color = Color("2f9e4f")
	disco.border_color = Color.BLACK
	disco.set_border_width_all(3)
	disco.set_corner_radius_all(23)
	retrato.add_theme_stylebox_override("panel", disco)
	_inicial = _texto_hud(26)
	_inicial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inicial.add_theme_color_override("font_color", Color.WHITE)
	retrato.add_child(_inicial)
	_aviso.add_child(retrato)
	_aviso_texto = _texto_hud(20)
	_aviso_texto.add_theme_color_override("font_color", Color.WHITE)
	_aviso_texto.custom_minimum_size.x = 380
	_aviso_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso_texto.max_lines_visible = 2
	_aviso_texto.add_theme_constant_override("line_spacing", -4)
	_aviso.add_child(_aviso_texto)
	_aviso.visible = false
	_aviso.offset_top += FilaCaras.LADO + 10.0
	_aviso.offset_bottom = _aviso.offset_top

	rotulos = Rotulos.new()
	add_child(rotulos)
	rotulos.montar(self)

	# Subtítulos: entre los dos bloques de abajo, sin llegar a la cruceta
	_dialogo = _texto_hud(24)
	_dialogo.add_theme_color_override("font_color", Color.WHITE)
	_dialogo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dialogo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogo.max_lines_visible = 2
	add_child(_dialogo)
	_dialogo.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dialogo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dialogo.offset_left = -290
	_dialogo.offset_right = 290
	_dialogo.offset_bottom = -MARGEN
	_dialogo.offset_top = -MARGEN
	_crear_panel()


## Fila pegada a una esquina de la pantalla.
func _esquina(cual: Control.LayoutPreset) -> HBoxContainer:
	var caja := HBoxContainer.new()
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_theme_constant_override("separation", 10)
	add_child(caja)
	caja.set_anchors_preset(cual)
	var der := cual in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT]
	var bajo := cual in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT]
	caja.grow_horizontal = Control.GROW_DIRECTION_BEGIN if der else Control.GROW_DIRECTION_END
	caja.grow_vertical = Control.GROW_DIRECTION_BEGIN if bajo else Control.GROW_DIRECTION_END
	caja.offset_left = -MARGEN if der else MARGEN
	caja.offset_right = caja.offset_left
	caja.offset_top = -MARGEN if bajo else MARGEN * 0.7
	caja.offset_bottom = caja.offset_top
	return caja


func _texto_hud(tam: int, texto := "") -> Label:
	var l := Label.new()
	l.text = texto
	var letra := FontVariation.new()
	letra.base_font = ThemeDB.fallback_font
	letra.variation_embolden = 0.9
	l.add_theme_font_override("font", letra)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", AMARILLO)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8 if tam < 30 else 14)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _crear_panel() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var hueco := MarginContainer.new()
	for lado: String in ["left", "right", "top", "bottom"]:
		hueco.add_theme_constant_override("margin_" + lado, 28)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 14)
	caja.custom_minimum_size.x = 440
	_titulo = Label.new()
	_titulo.add_theme_font_size_override("font_size", 32)
	_texto = Label.new()
	_texto.add_theme_font_size_override("font_size", 20)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caja.add_child(_titulo)
	caja.add_child(_texto)
	_continuar = _boton("Seguir", alternar_pausa)
	caja.add_child(_continuar)
	caja.add_child(_boton("Empezar de nuevo", func() -> void: repetir.emit()))
	caja.add_child(_boton("Salir", func() -> void: get_tree().quit()))
	hueco.add_child(caja)
	_panel.add_child(hueco)
	_panel.visible = false
	add_child(_panel)


func _boton(texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(accion)
	return b


func _input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa") and not terminado:
		alternar_pausa()
		get_viewport().set_input_as_handled()


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT and _panel and not _panel.visible and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		alternar_pausa()


func alternar_pausa() -> void:
	var abrir := not _panel.visible
	_titulo.text = "Pausa"
	_texto.text = "WASD moverse · Espacio saltar · Mayús correr\nClic izquierdo disparar · Clic derecho apuntar\n1 a 0, la de su derecha o la rueda para cambiar de arma\nQ para alternar el disparo"
	_mostrar_panel(abrir)


func _mostrar_panel(abrir: bool) -> void:
	_panel.visible = abrir
	_mira.visible = not abrir
	_dialogo.visible = not abrir
	_continuar.visible = not terminado
	get_tree().paused = abrir
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if abrir else Input.MOUSE_MODE_CAPTURED
	if abrir:
		(_continuar if _continuar.visible else _continuar.get_parent().get_child(3) as Button).grab_focus()


func final(titulo: String, texto: String) -> void:
	terminado = true
	_titulo.text = titulo
	_texto.text = texto
	_mostrar_panel(true)


## Las cuentas de la fase, con su nota.
func recuento(titulo: String, filas: Array, puntos: int) -> void:
	terminado = true
	_mostrar_panel(true)
	_panel.visible = false
	var r := Recuento.new()
	add_child(r)
	r.montar(self, titulo, filas, puntos)
	r.seguir.connect(func() -> void: repetir.emit())


func actualizar(j: Jugador) -> void:
	_cara.paciencia = j.paciencia
	_vida.text = str(j.paciencia)
	_icono.arma = j.arma
	_icono.modo = -1 if j._girando and j.arma == 10 else j.modos[j.arma]
	_municion.visible = j.arma > 0         # la pelota es infinita
	_municion.text = "∞" if j.municion_infinita else str(j.balas())


## Nombre del disparo recién elegido, o un aviso corto sobre el arma.
func modo(texto: String, segundos := 1.6) -> void:
	_modo.text = texto
	_modo_resta = segundos


func sumar(puntos: int) -> void:
	_total += puntos
	_puntos.text = str(_total)


## Un mensaje por línea, con el formato "Nombre: texto".
## Los mensajes hacen cola para que se lean enteros; si vas muy deprisa, se pierden los atrasados.
func whatsapp(texto: String) -> void:
	if _avisos.size() > 2:
		_avisos.clear()
	_avisos.append_array(Array(texto.split("\n")))


## Lo nuevo sustituye a lo que quedara por decir, para que no llegue tarde.
func decir(frases: Array) -> void:
	_cola.clear()
	_dialogo_resta = minf(_dialogo_resta, 0.6)
	for f: String in frases:
		_cola.append(f)


func acierto() -> void:
	_mira.acierto()


func disparo() -> void:
	_mira.disparo()


func cargando(k: float) -> void:
	_mira.cargar(k)


func herida() -> void:
	_rojo.color.a = 0.4


func _process(delta: float) -> void:
	_rojo.color.a = move_toward(_rojo.color.a, 0.0, delta * 1.2)
	if get_tree().paused:
		return
	_modo_resta -= delta
	_modo.modulate.a = clampf(_modo_resta * 3.0, 0.0, 1.0)
	_aviso_resta -= delta
	if _aviso_resta <= 0.0:
		_aviso.visible = not _avisos.is_empty()
		if _aviso.visible:
			var m: String = _avisos.pop_front()
			_inicial.text = m.left(1)
			_aviso_texto.text = m
			_aviso_resta = 1.6 + m.length() * 0.05
	_dialogo_resta -= delta
	if _dialogo_resta <= 0.0:
		_dialogo.text = ""
		if not _cola.is_empty():
			_dialogo.text = _cola.pop_front()
			_dialogo_resta = 1.4 + _dialogo.text.length() * 0.045
