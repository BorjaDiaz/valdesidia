class_name IconoArma
extends Control
## Dibujo del arma actual: 0 = bola de nieve, 1 = balón, 2 = desatascador, 3 = tupper, 4 = radiocasete.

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
	if arma == 3:
		if modo == 1:
			for f: Array in [["1b1b20", 1.18], ["f2611a", 1.0], ["ffd83a", 0.58]]:
				var fuego := PackedVector2Array()
				for p: Vector2 in [Vector2(-22, 2), Vector2(-17, -16), Vector2(-9, -7), Vector2(0, -27), Vector2(9, -8), Vector2(18, -17), Vector2(22, 2), Vector2(0, 12)]:
					fuego.append(Vector2(60, 32) + p * (f[1] as float))
				draw_colored_polygon(fuego, Color(f[0] as String))
			_croqueta(Vector2(60, 38), 1.15)
		else:
			_croqueta(Vector2(42, 38), 0.95)
			_croqueta(Vector2(74, 38), 0.95)
			_croqueta(Vector2(58, 18), 0.95)
		return
	if arma == 4:
		_radio(Vector2(58, 34))
		if modo == 1:
			for r: float in [31.0, 39.0]:
				draw_arc(Vector2(58, 34), r, PI * 1.12, PI * 1.88, 16, Color.BLACK, 7.0)
				draw_arc(Vector2(58, 34), r, PI * 1.12, PI * 1.88, 16, Color("ffd21c"), 3.5)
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


func _croqueta(c: Vector2, t: float) -> void:
	var a := c + Vector2(-9, 3) * t
	var b := c + Vector2(9, -3) * t
	for f: Array in [["000000", 12.0], ["c4802f", 9.0]]:
		draw_line(a, b, Color(f[0] as String), (f[1] as float) * 2.0 * t)
		draw_circle(a, (f[1] as float) * t, Color(f[0] as String))
		draw_circle(b, (f[1] as float) * t, Color(f[0] as String))
	draw_line(a + Vector2(1, -4) * t, b + Vector2(-3, -4) * t, Color("e8ae5c"), 3.5 * t)


func _radio(c: Vector2) -> void:
	draw_rect(Rect2(c + Vector2(-20, -21), Vector2(40, 12)), Color.BLACK, false, 5.0)
	draw_rect(Rect2(c + Vector2(-30, -15), Vector2(60, 34)), Color.BLACK)
	draw_rect(Rect2(c + Vector2(-27, -12), Vector2(54, 28)), Color("eab420"))
	for lado: float in [-1.0, 1.0]:
		draw_circle(c + Vector2(16 * lado, 3), 10.5, Color("24262c"))
		draw_circle(c + Vector2(16 * lado, 3), 4.0, Color("cfd3d8"))
	draw_rect(Rect2(c + Vector2(-5, -8), Vector2(10, 8)), Color("f3efe2"))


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
