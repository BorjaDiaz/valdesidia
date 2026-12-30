class_name IconoArma
extends Control
## Dibujo del arma actual: 0 = bola de nieve, 1 = balón, 2 = desatascador.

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
	if arma == 2:
		if modo == 1:
			_ventosa(Vector2(20, 34), 0.72)
			_ventosa(Vector2(74, 34), 0.72)
			_ventosa(Vector2(47, 28), 0.95)
		else:
			_ventosa(Vector2(62, 28), 1.0)
		return
	var o := Vector2(62, 28)
	var negro := Color("1b1b20")
	draw_circle(o, 25.0, Color.BLACK)
	draw_circle(o, 22.0, Color("f4f1e8"))
	draw_colored_polygon(_pentagono(o, 8.5, 0.0), negro)
	for i in 5:
		var d := Vector2.UP.rotated(TAU * i / 5.0)
		draw_line(o + d * 8.0, o + d * 16.0, negro, 2.0)
		var filo := d.orthogonal() * 6.5
		draw_colored_polygon(PackedVector2Array([o + d * 15.0, o + d * 20.5 + filo, o + d * 22.5, o + d * 20.5 - filo]), negro)
	if modo == 1:
		# El camino a saltos que trae el balón
		var camino := PackedVector2Array([Vector2(2, 14), Vector2(11, 48), Vector2(20, 14), Vector2(33, 40)])
		draw_polyline(camino, Color.BLACK, 8.0)
		draw_polyline(camino, Color("ffd21c"), 4.0)


## Desatascador de pie, con la goma abajo.
func _ventosa(c: Vector2, t: float) -> void:
	var goma := PackedVector2Array()
	for p: Vector2 in [Vector2(-5, -2), Vector2(5, -2), Vector2(16, 9), Vector2(19, 23), Vector2(-19, 23), Vector2(-16, 9)]:
		goma.append(c + p * t)
	draw_line(c + Vector2(0, -26) * t, c + Vector2(0, 2) * t, Color.BLACK, 12.0 * t)
	draw_line(c + Vector2(0, -23) * t, c + Vector2(0, 2) * t, Color("c99a58"), 6.0 * t)
	var borde := goma.duplicate()
	borde.append(goma[0])
	draw_polyline(borde, Color.BLACK, 7.0 * t)
	draw_colored_polygon(goma, Color("d32a24"))
	draw_line(c + Vector2(-9, 8) * t, c + Vector2(-12, 18) * t, Color("ff8a80"), 3.5 * t)


func _pentagono(centro: Vector2, radio: float, giro: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 5:
		p.append(centro + Vector2.UP.rotated(giro + TAU * i / 5.0) * radio)
	return p
