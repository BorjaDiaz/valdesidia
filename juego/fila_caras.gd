class_name FilaCaras
extends HBoxContainer
## Las caras de los que ya van contigo, arriba a la izquierda. La de quien juega va sobre azul y las demás, apagadas.
## Cada cara es una foto de la cabeza de su modelo, hecha al recogerlo.

const LADO := 60.0
const AZUL := Color("2450d8")

var _marcos := {}                  ## Índice en Pandilla -> Panel


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 4)


func juntar(quien: int, de_golpe := false) -> void:
	if _marcos.has(quien):
		return
	var marco := Panel.new()
	marco.mouse_filter = MOUSE_FILTER_IGNORE
	marco.custom_minimum_size = Vector2.ONE * LADO
	marco.pivot_offset = Vector2.ONE * LADO / 2.0
	var foto := TextureRect.new()
	foto.mouse_filter = MOUSE_FILTER_IGNORE
	foto.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 3)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.texture = _retrato(marco, quien)
	marco.add_child(foto)
	add_child(marco)
	_marcos[quien] = marco
	resaltar(Pandilla.quien)
	if not de_golpe:
		marco.scale = Vector2.ONE * 2.2
		create_tween().tween_property(marco, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func resaltar(quien: int) -> void:
	for cual: int in _marcos:
		var es: bool = cual == quien
		var fondo := StyleBoxFlat.new()
		fondo.bg_color = AZUL if es else Color(0.05, 0.05, 0.08, 0.6)
		fondo.border_color = Color.BLACK
		fondo.set_border_width_all(3)
		var marco: Panel = _marcos[cual]
		marco.add_theme_stylebox_override("panel", fondo)
		(marco.get_child(-1) as TextureRect).modulate = Color.WHITE if es else Color(0.66, 0.66, 0.7, 0.95)


func _retrato(padre: Node, quien: int) -> Texture2D:
	var sala := SubViewport.new()
	sala.size = Vector2i(128, 128)
	sala.own_world_3d = true
	sala.transparent_bg = true
	sala.render_target_update_mode = SubViewport.UPDATE_ONCE
	var modelo: PersonajeInvierno64 = Pandilla.MODELOS[quien].new()
	modelo.auto_animar = false
	modelo.bola_en_mano = false
	sala.add_child(modelo)
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_CLEAR_COLOR
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("dfe5ee")
	ambiente.ambient_light_energy = 0.75
	var camara := Camera3D.new()
	camara.environment = ambiente
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.size = 1.1
	camara.position = Vector3(0, 0.95, -4)
	camara.rotation.y = PI
	sala.add_child(camara)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-35, 205, 0)
	luz.light_energy = 0.7
	sala.add_child(luz)
	padre.add_child(sala)
	return sala.get_texture()
