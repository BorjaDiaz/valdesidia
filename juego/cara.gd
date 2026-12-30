class_name Cara
extends Control
## Cara amarilla que empeora con la Paciencia.

const R := 25.0
var paciencia := 100:
	set(v):
		if v != paciencia:
			paciencia = v
			queue_redraw()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ONE * (R + 3.0) * 2.0


func _draw() -> void:
	var c := custom_minimum_size / 2.0
	var tono := Color("ffd21c").lerp(Color("ff6a2a"), clampf((50.0 - paciencia) / 50.0, 0.0, 1.0))
	draw_circle(c, R + 3.0, Color.BLACK)
	draw_circle(c, R, tono)
	draw_circle(c + Vector2(-7, -8), R * 0.42, tono.lightened(0.3))
	for lado: float in [-1.0, 1.0]:
		var ojo := c + Vector2(lado * 9.0, -4.0)
		if paciencia <= 0:
			draw_line(ojo + Vector2(-4, -4), ojo + Vector2(4, 4), Color.BLACK, 3.0)
			draw_line(ojo + Vector2(4, -4), ojo + Vector2(-4, 4), Color.BLACK, 3.0)
			continue
		draw_circle(ojo, 4.0, Color.BLACK)
		if paciencia <= 75:
			# Cejas: cuanto menos Paciencia, más inclinadas hacia dentro
			var caida := 1.0 if paciencia > 50 else (4.0 if paciencia > 25 else 7.0)
			draw_line(ojo + Vector2(lado * 6.0, -7.0 - caida * 0.5), ojo + Vector2(-lado * 5.0, -7.0 + caida * 0.7), Color.BLACK, 3.0)
	var boca := c + Vector2(0, 11)
	if paciencia > 75:
		draw_arc(boca - Vector2(0, 6), 10.0, 0.35, PI - 0.35, 12, Color.BLACK, 3.0)
	elif paciencia > 50:
		draw_line(boca - Vector2(8, 0), boca + Vector2(8, 0), Color.BLACK, 3.0)
	elif paciencia > 25:
		draw_arc(boca + Vector2(0, 7), 9.0, PI + 0.4, TAU - 0.4, 12, Color.BLACK, 3.0)
	else:
		draw_rect(Rect2(boca - Vector2(11, 5), Vector2(22, 10)), Color.BLACK)
		for i in 4:
			draw_rect(Rect2(boca + Vector2(-9.0 + i * 4.75, -3), Vector2(3.75, 6)), Color.WHITE)
