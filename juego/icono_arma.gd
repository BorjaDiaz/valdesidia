class_name IconoArma
extends Control
## Dibujo del arma actual: 0 = bola de nieve, 1 = balón.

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
	var o := Vector2(62, 28)
	var negro := Color("1b1b20")
	draw_circle(o, 25.0, Color.BLACK)
	draw_circle(o, 22.0, Color("7f93ab") if modo == 1 else Color("f4f1e8"))
	draw_colored_polygon(_pentagono(o, 8.5, 0.0), negro)
	for i in 5:
		var d := Vector2.UP.rotated(TAU * i / 5.0)
		draw_line(o + d * 8.0, o + d * 16.0, negro, 2.0)
		var filo := d.orthogonal() * 6.5
		draw_colored_polygon(PackedVector2Array([o + d * 15.0, o + d * 20.5 + filo, o + d * 22.5, o + d * 20.5 - filo]), negro)
	if modo == 1:
		for x: float in [30.0, 92.0]:
			draw_circle(Vector2(x - 4.0, 47.0), 5.0, Color("8fc4ea"))
			draw_colored_polygon(PackedVector2Array([Vector2(x - 8.5, 45.0), Vector2(x - 4.0, 34.0), Vector2(x + 0.5, 45.0)]), Color("8fc4ea"))


func _pentagono(centro: Vector2, radio: float, giro: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 5:
		p.append(centro + Vector2.UP.rotated(giro + TAU * i / 5.0) * radio)
	return p
