class_name Mira
extends Control
## Cruceta de cuatro trazos cortos. Se separa un poco al disparar y destella al acertar.
## Mientras se carga un tiro, un arco alrededor se va llenando.

const LARGO := 6.0
const HUECO := 4.0
const SEPARA := 4.0
const LIMA := Color("a8ff3e")
## Pasa a blanco cuando lo que hay detrás del centro es muy claro.
const SOMBREADOR := "shader_type canvas_item;
uniform sampler2D pantalla : hint_screen_texture, filter_linear;
void fragment() {
	float luz = dot(texture(pantalla, vec2(0.5)).rgb, vec3(0.3, 0.59, 0.11));
	float claro = smoothstep(0.82, 0.9, luz) * step(0.3, COLOR.g);
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), claro);
}"

var _separacion := 0.0
var _destello := 0.0
var _carga := 0.0                  ## El arco de presión del Morreo, de 0 a 1


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var s := Shader.new()
	s.code = SOMBREADOR
	var m := ShaderMaterial.new()
	m.shader = s
	material = m


func disparo() -> void:
	_separacion = 1.0


func acierto() -> void:
	_destello = 1.0


func cargar(k: float) -> void:
	_carga = k
	queue_redraw()


func _process(delta: float) -> void:
	if _separacion > 0.0 or _destello > 0.0:
		_separacion = move_toward(_separacion, 0.0, delta * 6.0)
		_destello = move_toward(_destello, 0.0, delta * 9.0)
		queue_redraw()


func _draw() -> void:
	var c := (size / 2.0).round()
	var h := HUECO + roundf(_separacion * SEPARA)
	var color := LIMA.lerp(Color.WHITE, _destello)
	var trazos: Array[Rect2] = [
		Rect2(c.x - h - LARGO, c.y - 1, LARGO, 2), Rect2(c.x + h, c.y - 1, LARGO, 2),
		Rect2(c.x - 1, c.y - h - LARGO, 2, LARGO), Rect2(c.x - 1, c.y + h, 2, LARGO),
	]
	for t in trazos:
		draw_rect(t.grow(1.0), Color(0, 0.08, 0, 0.9))
	for t in trazos:
		draw_rect(t.grow(0.5 * _destello), color)
	if _carga > 0.0:
		draw_arc(c, 20.0, -PI / 2.0, 1.5 * PI, 40, Color(0, 0.08, 0, 0.55), 6.0)
		draw_arc(c, 20.0, -PI / 2.0, -PI / 2.0 + TAU * _carga, 40, LIMA.lerp(Color("ff5a2e"), _carga) if _carga < 1.0 else Color("ff3322"), 4.0)
