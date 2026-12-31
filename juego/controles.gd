class_name Controles
## Registra las acciones de teclado, ratón y mando.

const TECLAS := {
	"adelante": [KEY_W, KEY_UP], "atras": [KEY_S, KEY_DOWN],
	"izquierda": [KEY_A, KEY_LEFT], "derecha": [KEY_D, KEY_RIGHT],
	"saltar": [KEY_SPACE], "correr": [KEY_SHIFT], "pausa": [KEY_ESCAPE],
	"arma_1": [KEY_1], "arma_2": [KEY_2], "arma_3": [KEY_3], "arma_4": [KEY_4], "arma_5": [KEY_5], "arma_6": [KEY_6], "arma_7": [KEY_7], "arma_8": [KEY_8], "arma_9": [KEY_9], "arma_10": [KEY_0],
	"arma_11": [KEY_MINUS],            # la que está a la derecha del 0; en el teclado español, la del '?
	"alternar_disparo": [KEY_Q],
}
const RATON := {
	"disparar": MOUSE_BUTTON_LEFT, "apuntar": MOUSE_BUTTON_RIGHT,
	"arma_anterior": MOUSE_BUTTON_WHEEL_UP, "arma_siguiente": MOUSE_BUTTON_WHEEL_DOWN,
}
const MANDO := {
	"saltar": JOY_BUTTON_A, "correr": JOY_BUTTON_LEFT_STICK, "pausa": JOY_BUTTON_START,
	"alternar_disparo": JOY_BUTTON_Y,
	"arma_anterior": JOY_BUTTON_LEFT_SHOULDER, "arma_siguiente": JOY_BUTTON_RIGHT_SHOULDER,
}
const EJES := {
	"adelante": [JOY_AXIS_LEFT_Y, -1.0], "atras": [JOY_AXIS_LEFT_Y, 1.0],
	"izquierda": [JOY_AXIS_LEFT_X, -1.0], "derecha": [JOY_AXIS_LEFT_X, 1.0],
	"mirar_arriba": [JOY_AXIS_RIGHT_Y, -1.0], "mirar_abajo": [JOY_AXIS_RIGHT_Y, 1.0],
	"mirar_izquierda": [JOY_AXIS_RIGHT_X, -1.0], "mirar_derecha": [JOY_AXIS_RIGHT_X, 1.0],
	"disparar": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "apuntar": [JOY_AXIS_TRIGGER_LEFT, 1.0],
}


static func registrar() -> void:
	for accion: String in TECLAS:
		for tecla: int in TECLAS[accion]:
			var e := InputEventKey.new()
			e.physical_keycode = tecla as Key
			_anadir(accion, e)
	for accion: String in RATON:
		var e := InputEventMouseButton.new()
		e.button_index = RATON[accion]
		_anadir(accion, e)
	for accion: String in MANDO:
		var e := InputEventJoypadButton.new()
		e.button_index = MANDO[accion]
		_anadir(accion, e)
	for accion: String in EJES:
		var e := InputEventJoypadMotion.new()
		e.axis = EJES[accion][0]
		e.axis_value = EJES[accion][1]
		_anadir(accion, e)


static func _anadir(accion: String, evento: InputEvent) -> void:
	if not InputMap.has_action(accion):
		InputMap.add_action(accion, 0.2)
	if not InputMap.action_has_event(accion, evento):
		InputMap.action_add_event(accion, evento)
