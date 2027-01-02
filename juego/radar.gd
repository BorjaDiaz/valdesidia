class_name Radar
extends Control
## Minimapa circular: el protagonista en el centro, arriba es hacia donde mira.

const RADIO := 58.0
const ALCANCE := 24.0              ## Metros que caben en el radar

var jugador: Jugador


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ONE * (RADIO + 6.0) * 2.0


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var c := custom_minimum_size / 2.0
	draw_circle(c, RADIO, Color(0.03, 0.2, 0.08, 0.72))
	draw_arc(c, RADIO * 0.5, 0, TAU, 32, Color(0.3, 0.6, 0.35, 0.35), 1.0)
	draw_line(c - Vector2(RADIO, 0), c + Vector2(RADIO, 0), Color(0.3, 0.6, 0.35, 0.35), 1.0)
	draw_line(c - Vector2(0, RADIO), c + Vector2(0, RADIO), Color(0.3, 0.6, 0.35, 0.35), 1.0)
	if is_instance_valid(jugador):
		for pavo: Node3D in get_tree().get_nodes_in_group("pavos"):
			var d := pavo.global_position - jugador.global_position
			var p := Vector2(d.x, d.z).rotated(jugador.rotation.y) / ALCANCE
			if p.length() < 0.95:
				# Los jabatos, un punto pequeño; los que pegan fuerte, gordo y rojo
				var gordo := pavo is EnemigoJabali and not pavo is EnemigoJabato
				var r := 5.0 if gordo else 3.2
				draw_circle(c + p * RADIO, r + 1.0, Color.BLACK)
				draw_circle(c + p * RADIO, r, Color("ff5a3c") if gordo else Color("ffd21c"))
	draw_circle(c, 5.0, Color.BLACK)
	draw_circle(c, 4.0, Color("4dff5a"))
	draw_arc(c, RADIO + 1.0, 0, TAU, 48, Color("26292c"), 10.0, true)
	draw_arc(c, RADIO + 1.0, 0, TAU, 48, Color("9aa0a4"), 6.0, true)
