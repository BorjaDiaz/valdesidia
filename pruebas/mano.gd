extends Node
## Secuencia de la mano: reposo, lanzamiento y cambio de arma. Necesita pantalla y --fixed-fps 60.
## Uso: godot --path . --fixed-fps 60 res://pruebas/mano.tscn   (guarda en user://mano)

var _j: Jugador


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute("user://mano")
	var n: Node = load("res://juego/calle_mayor.tscn").instantiate()
	add_child(n)
	_j = n._jugador
	_j.global_position = Vector3(0, 0.1, 0)
	var v := _j._vista
	await _hasta(func() -> bool: return v._ciclo > 0.2 and v._ciclo < 0.3)
	await _foto("1_apoyo")
	await _hasta(func() -> bool: return v._ciclo > 0.68)
	await _foto("2_aire")
	await _hasta(func() -> bool: return v._ciclo > 0.95)
	await _foto("3_cae")
	await _hasta(func() -> bool: return v._ciclo > 0.2 and v._ciclo < 0.3)
	_j._disparar()
	for paso: Array in [["4a_sube", 0.06], ["4b_atras", 0.11], ["4c_hombro", 0.14], ["4d_latigazo", 0.185], ["5_suelta", 0.215], ["6_cruza", 0.25], ["6b_abajo", 0.28], ["7_vuelve", 0.335], ["7b_casa", 0.38]]:
		await _hasta(func() -> bool: return v._lanzando >= paso[1])
		await _foto(paso[0])
	_j._disparar()
	_j.coger_trabuco(5)
	await _hasta(func() -> bool: return v._visible == 1 and v._bajada == 0.0)
	await _foto("8_trabuco")
	get_tree().quit()


func _hasta(listo: Callable) -> void:
	RenderingServer.render_loop_enabled = false      # más rápido; quitar si no se usa --fixed-fps
	while not listo.call():
		await get_tree().physics_frame


func _foto(nombre: String) -> void:
	RenderingServer.render_loop_enabled = true
	get_tree().paused = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://mano/%s.png" % nombre)
	get_tree().paused = false
