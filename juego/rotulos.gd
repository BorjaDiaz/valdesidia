class_name Rotulos
extends Control
## Los carteles grandes del marcador: el título de la fase, las oleadas, los que quedan y el sello de la aduana.

var _titulo: Label
var _bajo: Label
var _ola: Label
var _quedan: Label
var _sello: Control
var _baile: Tween


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func montar(ui: Interfaz) -> void:
	_titulo = _centrado(ui._texto_hud(68), -130.0)
	_bajo = _centrado(ui._texto_hud(28), -48.0)
	_bajo.add_theme_color_override("font_color", Color.WHITE)
	_ola = _centrado(ui._texto_hud(54), -170.0)
	_quedan = ui._texto_hud(26)
	add_child(_quedan)
	_quedan.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_quedan.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_quedan.offset_left = 0.0
	_quedan.offset_right = 0.0
	_quedan.offset_top = 20.0
	_quedan.visible = false
	# El sello: marco rojo torcido con la palabra dentro
	_sello = Control.new()
	_sello.mouse_filter = MOUSE_FILTER_IGNORE
	_sello.set_anchors_preset(Control.PRESET_CENTER)
	_sello.offset_left = 0.0
	_sello.offset_right = 0.0
	_sello.offset_top = 0.0
	_sello.offset_bottom = 0.0
	_sello.visible = false
	var marco := PanelContainer.new()
	var borde := StyleBoxFlat.new()
	borde.bg_color = Color(0.78, 0.12, 0.09, 0.16)
	borde.border_color = Color("c8281e")
	borde.set_border_width_all(12)
	borde.set_corner_radius_all(10)
	borde.content_margin_left = 34.0
	borde.content_margin_right = 34.0
	marco.add_theme_stylebox_override("panel", borde)
	marco.mouse_filter = MOUSE_FILTER_IGNORE
	var letra := ui._texto_hud(112, "DENEGADO")
	letra.add_theme_color_override("font_color", Color("c8281e"))
	letra.add_theme_constant_override("outline_size", 0)
	marco.add_child(letra)
	_sello.add_child(marco)
	marco.resized.connect(func() -> void: marco.position = -marco.size / 2.0)
	add_child(_sello)


func _centrado(l: Label, alto: float) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.offset_left = -600.0
	l.offset_right = 600.0
	l.offset_top = alto
	l.offset_bottom = alto + 80.0
	l.pivot_offset = Vector2(600, 40)
	l.modulate.a = 0.0
	return l


func titulo(grande: String, chico: String) -> void:
	_titulo.text = grande
	_bajo.text = chico
	var t := create_tween()
	t.tween_interval(0.5)
	t.tween_property(_titulo, "modulate:a", 1.0, 0.15)
	t.parallel().tween_property(_titulo, "scale", Vector2.ONE, 0.3).from(Vector2.ONE * 2.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.tween_property(_bajo, "modulate:a", 1.0, 0.3)
	t.tween_interval(2.6)
	t.tween_property(_titulo, "modulate:a", 0.0, 0.5)
	t.parallel().tween_property(_bajo, "modulate:a", 0.0, 0.5)


## Entra de golpe, se queda un momento y se va.
func golpe(texto: String) -> void:
	_ola.text = texto
	if _baile:
		_baile.kill()
	_ola.modulate.a = 1.0
	_baile = create_tween()
	_baile.tween_property(_ola, "scale", Vector2.ONE, 0.28).from(Vector2.ONE * 2.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_baile.tween_interval(1.3)
	_baile.tween_property(_ola, "modulate:a", 0.0, 0.3)


## Con -1 se esconde.
func quedan(n: int) -> void:
	_quedan.visible = n >= 0
	_quedan.text = "Queda 1" if n == 1 else "Quedan %d" % n


func sellar() -> void:
	_sello.visible = true
	_sello.rotation = randf_range(-0.3, 0.3)
	_sello.modulate.a = 1.0
	var t := _sello.create_tween()
	t.tween_property(_sello, "scale", Vector2.ONE, 0.09).from(Vector2.ONE * 2.6).set_ease(Tween.EASE_IN)
	t.tween_interval(0.85)
	t.tween_property(_sello, "modulate:a", 0.0, 0.45)
