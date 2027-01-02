class_name Recuento
extends CenterContainer
## El final de la fase: las cuentas salen de una en una y al acabar cae la nota, como en el boletín.

signal seguir

const NOTAS := [
	[85, "SOBRESALIENTE", "Nadie te va a hablar en el recreo."],
	[68, "NOTABLE", "Tu madre va a pedir una revisión."],
	[48, "BIEN", "Progresas adecuadamente. Hacia ningún sitio."],
	[28, "APROBADO", "Raspado. Como todo el pueblo."],
	[-1, "SUSPENSO", "Repites fase. Y curso."],
]

var _filas: Array = []             ## [nombre, hasta cuánto cuenta, formato]
var _valores: Array[Label] = []
var _nota: Label
var _pie: Label
var _boton: Button
var _reloj := 0.0
var _hecha := 0
var _puntos := 0
var _frase := ""


## `filas`: [nombre, número, formato con %d]. `puntos`, de 0 a 100, decide la nota.
func montar(ui: Interfaz, titulo: String, filas: Array, puntos: int) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_filas = filas
	_puntos = puntos
	var hoja := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.05, 0.06, 0.08, 0.9)
	estilo.border_color = Interfaz.AMARILLO
	estilo.set_border_width_all(5)
	estilo.set_corner_radius_all(14)
	for lado: int in [SIDE_LEFT, SIDE_RIGHT]:
		estilo.set_content_margin(lado, 44.0)
	for lado: int in [SIDE_TOP, SIDE_BOTTOM]:
		estilo.set_content_margin(lado, 22.0)
	hoja.add_theme_stylebox_override("panel", estilo)
	add_child(hoja)
	var pila := VBoxContainer.new()
	pila.add_theme_constant_override("separation", 6)
	hoja.add_child(pila)
	var t := ui._texto_hud(40, titulo)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pila.add_child(t)
	var tabla := GridContainer.new()
	tabla.columns = 2
	tabla.add_theme_constant_override("h_separation", 70)
	tabla.add_theme_constant_override("v_separation", 2)
	pila.add_child(tabla)
	for f: Array in filas:
		var n := ui._texto_hud(25, f[0])
		n.add_theme_color_override("font_color", Color.WHITE)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabla.add_child(n)
		var v := ui._texto_hud(25)
		v.custom_minimum_size.x = 130
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tabla.add_child(v)
		_valores.append(v)
	_nota = ui._texto_hud(60, " ")
	_nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nota.add_theme_color_override("font_color", Color("ff4a3a"))
	pila.add_child(_nota)
	_pie = ui._texto_hud(22, " ")
	_pie.add_theme_color_override("font_color", Color.WHITE)
	_pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pila.add_child(_pie)
	_boton = ui._boton("Jugar otra vez", func() -> void: seguir.emit())
	_boton.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_boton.modulate.a = 0.0
	_boton.disabled = true
	pila.add_child(_boton)


static func nota(puntos: int) -> Array:
	for n: Array in NOTAS:
		if puntos >= n[0]:
			return n
	return NOTAS[-1]


func _process(delta: float) -> void:
	_reloj += delta
	if Input.is_action_just_pressed("disparar"):
		_reloj += 4.0                  # con prisa
	while _hecha < _filas.size():
		var k := (_reloj - 0.5 - _hecha * 0.55) / 0.4
		if k < 0.0:
			return
		var f: Array = _filas[_hecha]
		_valores[_hecha].text = (f[2] as Callable).call(roundi(f[1] * minf(k, 1.0)))
		if k < 1.0:
			return
		Sonidos.tocar("tecla")
		_hecha += 1
	if _nota.text == " " and _reloj > 0.9 + _filas.size() * 0.55:
		var n := nota(_puntos)
		_nota.text = n[1]
		_nota.pivot_offset = _nota.size / 2.0
		_nota.create_tween().tween_property(_nota, "scale", Vector2.ONE, 0.22).from(Vector2.ONE * 2.6).set_ease(Tween.EASE_IN)
		Sonidos.tocar("sello")
		_pie.text = n[2]
		_boton.modulate.a = 1.0
		_boton.disabled = false
		_boton.grab_focus()
