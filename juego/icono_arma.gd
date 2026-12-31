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
	if arma == 5:
		_huevo_frito(Vector2(58, 32))
		if modo == 1:
			for b: Array in [[Color.BLACK, 7.0], [Color("a8ff3e"), 3.0]]:
				draw_arc(Vector2(58, 32), 27.0, 0, TAU, 32, b[0], b[1])
				for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
					draw_line(Vector2(58, 32) + d * 20, Vector2(58, 32) + d * 33, b[0], b[1])
		return
	if arma == 6:
		if modo == 1:
			_culo(Vector2(58, 34))
		else:
			_vaca(Vector2(58, 34))
		return
	if arma == 7:
		_abuelo(Vector2(58, 38), modo == 1)
		return
	if arma == 8:
		if modo == 1:
			_taza(Vector2(58, 34))
		else:
			for i in 3:
				var c := Vector2(40 + 18 * i, 28)
				for b: Array in [[Color.BLACK, 13.0], [Color("d9963f"), 8.0], [Color("f0c070"), 2.5]]:
					draw_line(c + Vector2(-7, 19), c + Vector2(7, -19), b[0], b[1])
		return
	if arma == 9:
		if modo == 1:
			_supositorio(Vector2(58, 28))
		else:
			for i in 3:
				var c := Vector2(38 + 19 * i, 28)
				var d := Vector2(5, -17)
				for b: Array in [[Color.BLACK, 3.0], [Color(Dardo.ESPUMA[i]), 0.0]]:
					var g: float = b[1]
					draw_line(c - d - d.normalized() * g, c + d, b[0], 8.0 + g * 2.0)
					draw_circle(c + d * 1.15, 7.0 + g, b[0] if g > 0.0 else Color("e8452c"))
		return
	if arma == 10:
		_probeta(Vector2(58, 30), modo == 1)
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
	for borde: Array in [[Color.BLACK, 3.0], [Color("4a4e55"), 0.0]]:
		draw_rect(Rect2(c + Vector2(-20 - borde[1], -13 - borde[1]), Vector2(40 + borde[1] * 2, 29 + borde[1] * 2)), borde[0])
		for lado: float in [-1.0, 1.0]:
			draw_circle(c + Vector2(17 * lado, 1.5), 14.5 + borde[1], borde[0])
	for lado: float in [-1.0, 1.0]:
		draw_circle(c + Vector2(19 * lado, 2), 9.5, Color("9aa0a8"))
		draw_circle(c + Vector2(19 * lado, 2), 3.5, Color.WHITE)
	for i in 4:
		draw_rect(Rect2(c + Vector2(-13 + 7 * i, -16), Vector2(5, 5)), Color("d5d9de"))
	draw_rect(Rect2(c + Vector2(-6, -7), Vector2(12, 7)), Color("c9d8b4"))
	draw_rect(Rect2(c + Vector2(-7, 5), Vector2(14, 6)), Color("17181b"))


func _abuelo(c: Vector2, dormido: bool) -> void:
	for b: Array in [[Color.BLACK, 3.0], [Color("eab08a"), 0.0]]:
		var g: float = b[1]
		for lado: float in [-1.0, 1.0]:
			draw_circle(c + Vector2(19 * lado, 2), 5.0 + g, b[0])
		draw_circle(c, 18.0 + g, b[0])
	for b: Array in [[Color.BLACK, 3.0], [Color("2d2c36"), 0.0]]:
		var g: float = b[1]
		draw_line(c + Vector2(-17, -13), c + Vector2(17, -17), b[0], 11.0 + g * 2.0)
		draw_circle(c + Vector2(-17, -13), 5.5 + g, b[0])
		draw_circle(c + Vector2(17, -17), 5.5 + g, b[0])
	for lado: float in [-1.0, 1.0]:
		if dormido:
			draw_line(c + Vector2(4 * lado, -2), c + Vector2(12 * lado, -2), Color("4a2a20"), 2.5)
		else:
			draw_circle(c + Vector2(7 * lado, -4), 5.5, Color.WHITE)
			draw_circle(c + Vector2(6 * lado, -4), 1.8, Color("15110f"))
		draw_line(c + Vector2(0, 8), c + Vector2(13 * lado, 12), Color("f4f2ec"), 6.0)
	draw_circle(c + Vector2(0, 3), 5.5, Color("d98f6c"))


func _supositorio(c: Vector2) -> void:
	var d := Vector2(0.88, -0.47)
	var n := d.orthogonal()
	for b: Array in [[Color.BLACK, 3.5], [Color("ff7a1f"), 0.0]]:
		draw_line(c - d * 22 - n * 15, c - d * 22 + n * 15, b[0], 9.0 + (b[1] as float) * 2.0)
	for b: Array in [[Color.BLACK, 3.5], [Color("fbf5e6"), 0.0]]:
		var g: float = b[1]
		var punta := PackedVector2Array()
		for p: Vector2 in [Vector2(-24 - g, -9 - g), Vector2(12, -12 - g), Vector2(25, -7 - g * 0.8), Vector2(32 + g, 0), Vector2(25, 7 + g * 0.8), Vector2(12, 12 + g), Vector2(-24 - g, 9 + g)]:
			punta.append(c + d * p.x + n * p.y)
		draw_colored_polygon(punta, b[0])
	draw_line(c - d * 8 - n * 11, c - d * 8 + n * 11, Color("ff7a1f"), 6.0)


## Un matraz con algo dentro. Sin homologar, rojo y saliéndose.
func _probeta(c: Vector2, a_tope: bool) -> void:
	for b: Array in [[Color.BLACK, 4.0], [Color("dfeaf2"), 0.0]]:
		var g: float = b[1]
		draw_rect(Rect2(c + Vector2(-7 - g, -26 - g), Vector2(14 + g * 2, 22 + g)), b[0])
		draw_colored_polygon(PackedVector2Array([c + Vector2(-7 - g * 0.8, -8), c + Vector2(7 + g * 0.8, -8), c + Vector2(24 + g * 1.6, 21 + g), c + Vector2(-24 - g * 1.6, 21 + g)]), b[0])
	var agua := Color("ff4a3a") if a_tope else Color("8fe04a")
	draw_colored_polygon(PackedVector2Array([c + Vector2(-12, 4), c + Vector2(12, 4), c + Vector2(20, 18), c + Vector2(-20, 18)]), agua)
	for p: Vector2 in [Vector2(-5, 11), Vector2(6, 13), Vector2(1, 7)]:
		draw_circle(c + p, 2.6, agua.lightened(0.6))
	if a_tope:
		for p: Vector3 in [Vector3(-3, -31, 6), Vector3(8, -35, 5), Vector3(-13, -36, 4)]:
			draw_circle(c + Vector2(p.x, p.y + 8), p.z + 2.5, Color.BLACK)
			draw_circle(c + Vector2(p.x, p.y + 8), p.z, agua)


func _taza(c: Vector2) -> void:
	for b: Array in [[Color.BLACK, 3.0], [Color("f4f1e8"), 0.0]]:
		var g: float = b[1]
		draw_arc(c + Vector2(19, 2), 8.0, -PI * 0.5, PI * 0.5, 12, b[0], 5.0 + g * 2.0)
		draw_rect(Rect2(c + Vector2(-18 - g, -12 - g), Vector2(37 + g * 2, 30 + g * 2)), b[0])
	draw_rect(Rect2(c + Vector2(-15, -10), Vector2(31, 8)), Color("4a2413"))
	for x: float in [-9.0, 1.0, 11.0]:
		draw_line(c + Vector2(x, -19), c + Vector2(x + 4, -29), Color.BLACK, 6.0)
		draw_line(c + Vector2(x, -19), c + Vector2(x + 4, -29), Color.WHITE, 2.5)


func _vaca(c: Vector2) -> void:
	var negro := Color("2b2832")
	for borde: Array in [[Color.BLACK, 3.0], [Color.WHITE, 0.0]]:
		var g: float = borde[1]
		for lado: float in [-1.0, 1.0]:
			draw_line(c + Vector2(8 * lado, -14), c + Vector2(12 * lado, -28 - g * 0.5), borde[0] if g > 0.0 else Color("f7f3e6"), 4.0 + g * 2.0)
			draw_line(c + Vector2(12 * lado, -9), c + Vector2((26 + g) * lado, -9), borde[0] if g > 0.0 else negro, 8.0 + g * 2.0)
		draw_circle(c + Vector2(0, -5), 15.0 + g, borde[0] if g > 0.0 else negro)
		draw_circle(c + Vector2(0, 11), 11.0 + g, borde[0] if g > 0.0 else Color("f08fb4"))
	for lado: float in [-1.0, 1.0]:
		draw_circle(c + Vector2(4.5 * lado, 11), 2.0, Color("7a2f4c"))
		draw_circle(c + Vector2(6.2 * lado, -7), 6.3, Color.WHITE)
		draw_circle(c + Vector2(5.5 * lado, -6 - lado), 2.1, Color.BLACK)


func _culo(c: Vector2) -> void:
	for b: Array in [[Color.BLACK, 3.0], [Color("f3efe6"), 0.0]]:
		for lado: float in [-1.0, 1.0]:
			draw_circle(c + Vector2(10 * lado, 0), 16.0 + b[1], b[0])
	draw_circle(c + Vector2(17, -7), 7.0, Color("2d2a31"))
	draw_circle(c + Vector2(-19, 6), 5.5, Color("2d2a31"))
	draw_circle(c, 8.5, Color("f08fb4"))
	draw_circle(c, 3.6, Color("7a2f4c"))
	var cola := PackedVector2Array([c + Vector2(0, -12), c + Vector2(6, -23), c + Vector2(18, -25)])
	draw_polyline(cola, Color.BLACK, 9.0)
	draw_polyline(cola, Color("f3efe6"), 4.5)
	draw_circle(c + Vector2(21, -23), 5.5, Color("2d2a31"))


func _huevo_frito(c: Vector2) -> void:
	for borde: Array in [[Color.BLACK, 3.5], [Color("e0b56a"), 1.0], [Color("fbf7ea"), -1.0]]:
		var clara := PackedVector2Array()
		for i in 48:
			var a := TAU * i / 48.0
			clara.append(c + Vector2(cos(a) * 1.15, sin(a)) * (21.0 + 3.0 * sin(a * 5.0) + 2.0 * sin(a * 3.0 + 1.0) + (borde[1] as float)))
		draw_colored_polygon(clara, borde[0])
	draw_circle(c, 10.0, Color("ffb81c"))
	draw_circle(c + Vector2(-3, -3.5), 2.6, Color.WHITE)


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
