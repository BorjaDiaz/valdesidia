class_name Amigo
extends Node3D
## Uno de la pandilla. Espera en su sitio hasta que te acercas; desde entonces va detrás de ti
## pisando por donde tú has pasado, y tira alguna bola de nieve. A él no le atacan.

signal encontrado(quien: int)

const CERCA := 5.0
const SEPARACION := 1.35           ## Metros de fila entre uno y otro
const VELOCIDAD := 9.0
const TIRA_A := 13.0
const CADA := 4.2                  ## Segundos entre bola y bola

var quien := 1                     ## Índice en Pandilla
var jugador: Jugador
var mapa: Mapa
var cerca := CERCA                 ## A qué distancia te ve llegar
var puesto := -1                   ## Su sitio en la fila; -1 mientras espera
var _modelo: PersonajeInvierno64
var _reloj := 0.0
var _tirando := 0.0
var _charla := 0.0
var _blanco: EnemigoPavo


func _ready() -> void:
	_modelo = Pandilla.MODELOS[quien].new()
	_modelo.bola_en_mano = false
	add_child(_modelo)
	_reloj = randf_range(1.5, CADA)


func _process(delta: float) -> void:
	var falta := jugador.global_position - global_position
	falta.y = 0.0
	if puesto < 0:
		_girar(falta, delta * 3.0)
		if falta.length() < cerca and jugador.vivo:
			encontrado.emit(quien)
		return
	_charla -= delta
	if _charla > 0.0 and falta.length() < cerca + 2.0:
		# Se acerca a hablar y se te planta delante
		_girar(falta, delta * 6.0)
		if falta.length() > 2.8:
			global_position += falta.normalized() * 5.0 * delta
			_estado("run")
		else:
			_estado("idle")
		return
	if _tirando > 0.0:
		_tirar(delta)
		return
	_seguir(delta)
	_reloj -= delta
	if _reloj <= 0.0:
		_reloj = 0.5
		_blanco = _elegir()
		if _blanco:
			_reloj = randf_range(CADA * 0.8, CADA * 1.3)
			_tirando = PersonajeInvierno64.DURACION.throw
			_modelo.bola_en_mano = true
			_modelo.play("throw")


## Se queda hablando estos segundos, salvo que el jugador se vaya.
func charlar(segundos: float) -> void:
	_charla = segundos


func _seguir(delta: float) -> void:
	var meta: Vector3 = mapa.rastro(1.7 + SEPARACION * puesto)
	var hueco := meta - global_position
	hueco.y = 0.0
	var aparte := global_position - jugador.global_position
	aparte.y = 0.0
	if aparte.length() < 1.1:
		# El jugador recula: se aparta para no metérsele en la cámara
		var lado := jugador.global_basis.z + jugador.global_basis.x * (0.8 if puesto % 2 else -0.8)
		global_position += Vector3(lado.x, 0, lado.z).normalized() * 4.0 * delta
	elif hueco.length() > 0.25:
		var paso := minf(hueco.length(), clampf(hueco.length() * 4.0, 1.5, VELOCIDAD) * delta)
		global_position += hueco.normalized() * paso
		global_position.y = lerpf(global_position.y, meta.y, minf(delta * 8.0, 1.0))
		_girar(hueco, delta * 9.0)
		_estado("run" if hueco.length() > 1.6 else "walk")
		return
	else:
		_girar(-jugador.global_basis.z, delta * 5.0)
	_estado("idle")


func _estado(cual: String) -> void:
	if _modelo.estado != cual:
		_modelo.estado = cual


func _girar(hacia: Vector3, k: float) -> void:
	if hacia.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-hacia.x, -hacia.z), minf(k, 1.0))


func _elegir() -> EnemigoPavo:
	var mejor: EnemigoPavo = null
	var lejos := TIRA_A
	for p: Node3D in get_tree().get_nodes_in_group("pavos"):
		var e := p as EnemigoPavo
		if e == null or not e._despierto or e.vida <= 0:
			continue
		var d := e.global_position.distance_to(global_position)
		if d < lejos and _hay_linea(e):
			lejos = d
			mejor = e
	return mejor


func _hay_linea(e: EnemigoPavo) -> bool:
	var rayo := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.1, e.global_position + Vector3.UP * 0.7, 1)
	return get_world_3d().direct_space_state.intersect_ray(rayo).is_empty()


func _tirar(delta: float) -> void:
	var antes := _tirando
	_tirando -= delta
	if is_instance_valid(_blanco):
		_girar(_blanco.global_position - global_position, delta * 14.0)
	var suelta: float = PersonajeInvierno64.DURACION.throw - 0.17
	if antes > suelta and _tirando <= suelta and is_instance_valid(_blanco):
		var b := Pelota.new()
		var boca := global_position - global_basis.z * 0.5 + Vector3.UP * 1.0
		mapa.add_child(b)
		b.global_position = boca
		var rumbo := _blanco.global_position + Vector3.UP * 0.6 - boca
		var tarda := rumbo.length() / 20.0
		b.linear_velocity = rumbo / tarda + Vector3.UP * 4.9 * tarda
		Sonidos.tocar("lanzar", boca, 5.0)
	if _tirando <= 0.0:
		_modelo.bola_en_mano = false
		_estado("idle")
