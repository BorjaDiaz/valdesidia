class_name Amigo
extends Node3D
## Uno de la pandilla. Espera en su sitio; cuando te ve llegar sale corriendo hacia ti y, al tocarte, se recoge:
## desaparece del mapa y su cara se suma a la fila del marcador. Desde entonces se puede jugar con él.

signal encontrado(quien: int)

const CERCA := 5.0
const CORRE := 10.0                ## Algo más que el jugador, para que no lo dejes atrás
const TOCA := 1.5

var quien := 1                     ## Índice en Pandilla
var jugador: Jugador
var cerca := CERCA                 ## A qué distancia te ve llegar
var _modelo: PersonajeInvierno64
var _recogido := false


func _ready() -> void:
	_modelo = Pandilla.MODELOS[quien].new()
	_modelo.bola_en_mano = false
	add_child(_modelo)


func _process(delta: float) -> void:
	if _recogido:
		return
	var falta := jugador.global_position - global_position
	var alto := falta.y
	falta.y = 0.0
	rotation.y = lerp_angle(rotation.y, atan2(-falta.x, -falta.z), minf(delta * 7.0, 1.0))
	if falta.length() > cerca or not jugador.vivo:
		_estado("idle")
		return
	if falta.length() > TOCA:
		_estado("run")
		global_position += falta.normalized() * minf(CORRE * delta, falta.length())
		global_position.y += alto * minf(delta * 8.0, 1.0)
		return
	_recogido = true
	encontrado.emit(quien)
	Polvareda.soltar(get_parent(), global_position + Vector3.UP * 0.5, ["ffffff", "ffd21c"], 10, 0.06)
	var t := create_tween()
	t.tween_property(_modelo, "scale", Vector3.ONE * 0.05, 0.16).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)


func _estado(cual: String) -> void:
	if _modelo.estado != cual:
		_modelo.play(cual)
