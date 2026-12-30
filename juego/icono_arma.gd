class_name IconoArma
extends Control
## Dibujo del arma actual: 0 = bola de nieve, 1 = trabuco.

var arma := 0:
	set(v):
		arma = v
		queue_redraw()


## Disparo elegido: 0 = normal, 1 = secundario.
var modo := 0:
	set(v):
		modo = v
		queue_redraw()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(92, 56)


func _draw() -> void:
	if arma == 0:
		var c := Vector2(62, 28)
		draw_circle(c, 25.0, Color.BLACK)
		draw_circle(c, 22.0, Color("c79a12") if modo == 1 else Color("c9ced6"))
		draw_circle(c + Vector2(-2, -2), 19.0, Color("f4d72c") if modo == 1 else Color("eef0f2"))
		draw_circle(c + Vector2(-7, -8), 7.0, Color("fff3a0") if modo == 1 else Color.WHITE)
		return
	var piezas := [
		[PackedVector2Array([Vector2(62, 22), Vector2(88, 34), Vector2(84, 48), Vector2(58, 34)]), Color("8a4a22")],
		[PackedVector2Array([Vector2(24, 20), Vector2(64, 20), Vector2(64, 33), Vector2(24, 31)]), Color("5b6470")],
		[PackedVector2Array([Vector2(6, 10), Vector2(27, 20), Vector2(27, 31), Vector2(6, 41)]), Color("e0a92e")],
		[PackedVector2Array([Vector2(44, 19), Vector2(50, 19), Vector2(50, 33), Vector2(44, 33)]), Color("d62822")],
	]
	for p: Array in piezas:
		var borde: PackedVector2Array = p[0].duplicate()
		borde.append(borde[0])
		draw_polyline(borde, Color.BLACK, 7.0)
	for p: Array in piezas:
		draw_colored_polygon(p[0], p[1])
