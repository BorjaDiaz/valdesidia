extends Node
## Capturas preparadas de la vista y el HUD. Necesita pantalla y --fixed-fps 60.
## Uso: godot --path . --fixed-fps 60 res://pruebas/capturas.tscn   (guarda en user://capturas)

var _n: Node3D
var _j: Jugador


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute("user://capturas")
	_n = load("res://juego/calle_mayor.tscn").instantiate()
	add_child(_n)
	_j = _n._jugador
	await _pasar(50)
	await _foto("1_pelota")
	_j._disparar()
	await _pasar(5)
	await _foto("2_lanzar")
	await _poner(Vector3(1.5, 0.1, -20))
	_n._ui._mira.disparo()
	_n._ui._mira.acierto()
	_n._ui.sumar(1350)
	_j.recibir_dano(38, Vector3.ZERO)
	await _pasar(3)
	await _foto("3_golpe")
	_j.coger_trabuco(10)
	await _pasar(6)
	await _foto("4_cambio")
	_n._ui.decir(["Fermín: La ambulancia tarda 40 minutos, sí, pero estas luces nos las copian en la capital."])
	await _pasar(45)
	await _foto("5_trabuco")
	_j._disparar()
	await _pasar(3)
	await _foto("6_retroceso")
	# Pegado a la pared: el arma no debe atravesarla
	await _poner(Vector3(4.6, 0.1, -36))
	_j.rotation.y = -PI / 2.0
	_j.paciencia = 14
	_j.cambio.emit()
	await _pasar(30)
	await _foto("7_pared")
	_n._ui.alternar_pausa()
	await _pasar(3)
	await _foto("8_pausa")
	get_tree().quit()


func _poner(donde: Vector3) -> void:
	_j.global_position = donde
	await _pasar(2)


func _pasar(n: int) -> void:
	RenderingServer.render_loop_enabled = false      # más rápido; quitar si no se usa --fixed-fps
	for i in n:
		await get_tree().process_frame


func _foto(nombre: String) -> void:
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://capturas/%s.png" % nombre)
