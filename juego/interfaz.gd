class_name Interfaz
extends CanvasLayer
## Paciencia, munición, mensajes, pausa y pantalla final.

signal repetir

var _paciencia: ProgressBar
var _arma: Label
var _whatsapp: Label
var _dialogo: Label
var _mira: Label
var _rojo: ColorRect
var _panel: PanelContainer
var _titulo: Label
var _texto: Label
var _continuar: Button
var _cola: Array[String] = []
var _dialogo_resta := 0.0
var _whatsapp_resta := 0.0
var terminado := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rojo = ColorRect.new()
	_rojo.color = Color(0.7, 0.05, 0.05, 0.0)
	_rojo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rojo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rojo)
	_mira = _etiqueta(30, Control.PRESET_CENTER)
	_mira.text = "+"
	_whatsapp = _etiqueta(20, Control.PRESET_TOP_LEFT, Vector2(24, 20))
	_whatsapp.add_theme_color_override("font_color", Color("b9f0b0"))
	_dialogo = _etiqueta(26, Control.PRESET_CENTER_BOTTOM, Vector2(0, -120))
	_arma = _etiqueta(26, Control.PRESET_BOTTOM_RIGHT, Vector2(-28, -24))
	var rotulo := _etiqueta(18, Control.PRESET_BOTTOM_LEFT, Vector2(28, -56))
	rotulo.text = "PACIENCIA"
	_paciencia = ProgressBar.new()
	_paciencia.show_percentage = false
	_paciencia.custom_minimum_size = Vector2(260, 22)
	_paciencia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0, 0, 0, 0.55)
	var relleno := StyleBoxFlat.new()
	relleno.bg_color = Color("f5b81b")
	_paciencia.add_theme_stylebox_override("background", fondo)
	_paciencia.add_theme_stylebox_override("fill", relleno)
	add_child(_paciencia)
	_paciencia.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_paciencia.position += Vector2(28, -28)
	_crear_panel()


func _etiqueta(tam: int, sitio: Control.LayoutPreset, margen := Vector2.ZERO) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.set_anchors_preset(sitio)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	if sitio in [Control.PRESET_TOP_LEFT, Control.PRESET_BOTTOM_LEFT]:
		l.grow_horizontal = Control.GROW_DIRECTION_END
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	elif sitio == Control.PRESET_BOTTOM_RIGHT:
		l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN if sitio in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_BOTTOM] else Control.GROW_DIRECTION_END
	if sitio == Control.PRESET_CENTER:
		l.grow_vertical = Control.GROW_DIRECTION_BOTH
	l.offset_left = margen.x
	l.offset_right = margen.x
	l.offset_top = margen.y
	l.offset_bottom = margen.y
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
	_texto.text = "WASD moverse · Espacio saltar · Mayús correr\nClic izquierdo disparar · Clic derecho apuntar\n1 y 2 o la rueda para cambiar de arma"
	_mostrar_panel(abrir)


func _mostrar_panel(abrir: bool) -> void:
	_panel.visible = abrir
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


func actualizar(j: Jugador) -> void:
	_paciencia.value = j.paciencia
	_arma.text = "Pelota de frontón" if j.arma == 0 else "Trabuco   %d" % j.municion


func whatsapp(texto: String) -> void:
	_whatsapp.text = "Vecinos Valdesidia (87)\n" + texto
	_whatsapp_resta = 9.0


## Lo nuevo sustituye a lo que quedara por decir, para que no llegue tarde.
func decir(frases: Array) -> void:
	_cola.clear()
	_dialogo_resta = minf(_dialogo_resta, 0.6)
	for f: String in frases:
		_cola.append(f)


func acierto(mortal: bool) -> void:
	_mira.modulate = Color("ff5a3a") if mortal else Color("ffd21c")
	_mira.scale = Vector2.ONE * (1.7 if mortal else 1.35)


func herida() -> void:
	_rojo.color.a = 0.4


func _process(delta: float) -> void:
	_rojo.color.a = move_toward(_rojo.color.a, 0.0, delta * 1.2)
	_mira.pivot_offset = _mira.size / 2.0
	_mira.scale = _mira.scale.move_toward(Vector2.ONE, delta * 5.0)
	_mira.modulate = _mira.modulate.lerp(Color.WHITE, minf(1.0, delta * 8.0))
	if get_tree().paused:
		return
	_whatsapp_resta -= delta
	_whatsapp.visible = _whatsapp_resta > 0.0
	_dialogo_resta -= delta
	if _dialogo_resta <= 0.0:
		_dialogo.text = ""
		if not _cola.is_empty():
			_dialogo.text = _cola.pop_front()
			_dialogo_resta = 1.4 + _dialogo.text.length() * 0.045
