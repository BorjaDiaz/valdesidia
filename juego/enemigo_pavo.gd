class_name EnemigoPavo
extends CharacterBody3D
## Mueve el modelo PavoFurioso64: espera, persigue, picotea y se desploma.

signal muerto
signal golpeado

const VISTA := 17.0
const ALCANCE := 1.7
const DANO := 12
const GRAVEDAD := 22.0

var objetivo: Jugador
var vida := 3
var velocidad := 4.6
var _modelo: PavoFurioso64
var _despierto := false
var _estado := "idle"
var _reloj := 0.0
var _descanso := 0.0
var _ha_picado := false
var _lado := 1.0
var _atasco := 0.0
var _empuje := Vector3.ZERO
var _origen := Transform3D()
var _charla := 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	add_to_group("pavos")
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.45
	capsula.height = 1.45
	forma.shape = capsula
	forma.position.y = 0.73
	add_child(forma)
	_modelo = PavoFurioso64.new()
	_modelo.desfase = randf() * 2.0
	_modelo.estado = "idle"
	add_child(_modelo)
	_lado = 1.0 if randf() < 0.5 else -1.0
	velocidad *= randf_range(0.9, 1.12)
	_origen = transform


## Vuelve a su sitio cuando el jugador cae.
func reiniciar() -> void:
	transform = _origen
	velocity = Vector3.ZERO
	_empuje = Vector3.ZERO
	_despierto = false
	vida = 3
	_cambiar("idle")


func despertar() -> void:
	if _despierto:
		return
	_despierto = true
	_charla = randf_range(2.5, 6.0)
	Sonidos.tocar("pavo", global_position + Vector3.UP * 0.9, 12.0)
	for otro: Node3D in get_tree().get_nodes_in_group("pavos"):
		if otro.global_position.distance_to(global_position) < 5.0:
			(otro as EnemigoPavo).despertar.call_deferred()


func recibir_dano(cantidad: int, direccion: Vector3) -> void:
	if vida <= 0:
		return
	vida -= cantidad
	_empuje = Vector3(direccion.x, 0, direccion.z) * (3.0 + cantidad)
	despertar()
	golpeado.emit()
	if vida <= 0:
		_morir()
		return
	Sonidos.tocar("golpe_pavo", global_position + Vector3.UP * 0.7, 16.0)
	_cambiar("hit")


func _morir() -> void:
	remove_from_group("pavos")
	collision_layer = 0
	collision_mask = 1
	Sonidos.tocar("muerte_pavo", global_position + Vector3.UP * 0.7, 16.0)
	# Solo plumas: el cuerpo se queda, cae y se borra poco a poco
	_modelo._estallido(Vector2(0.09, 0.24), 16, [_modelo.color_cuerpo, _modelo.color_pecho, _modelo.color_cola, _modelo.color_crema], 1.4, 3.0, Vector3(0, -3.0, 0), 1.6)
	MuerteEnemigo.desplomar(_modelo).terminada.connect(queue_free)
	muerto.emit()


func _cambiar(estado: String) -> void:
	_estado = estado
	_reloj = 0.0
	_ha_picado = false
	_modelo.play(estado)


func _ve_al_jugador() -> bool:
	if global_position.distance_to(objetivo.global_position) > VISTA:
		return false
	var rayo := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, objetivo.global_position + Vector3.UP * 0.8, 1)
	return get_world_3d().direct_space_state.intersect_ray(rayo).is_empty()


func _physics_process(delta: float) -> void:
	_reloj += delta
	_descanso -= delta
	velocity.y -= GRAVEDAD * delta
	if vida <= 0:
		# Muerto: solo resbala un poco por el golpe
		_empuje = _empuje.move_toward(Vector3.ZERO, 12.0 * delta)
		velocity.x = _empuje.x
		velocity.z = _empuje.z
		move_and_slide()
		return
	var plano := Vector3.ZERO
	var hacia := objetivo.global_position - global_position
	var altura := hacia.y
	hacia.y = 0.0
	var distancia := hacia.length()
	if not _despierto:
		if _ve_al_jugador():
			despertar()
	elif objetivo.vivo:
		_charla -= delta
		if _charla <= 0.0:
			Sonidos.tocar("pavo", global_position + Vector3.UP * 0.9, 6.0)
			_charla = randf_range(3.0, 7.0)
		var frente := hacia.normalized()
		if distancia > 0.1:
			rotation.y = lerp_angle(rotation.y, atan2(-frente.x, -frente.z), 9.0 * delta)
		match _estado:
			"hit":
				if _modelo.ha_terminado(_reloj, "hit"):
					_cambiar("walk")
			"peck":
				if not _ha_picado and _reloj > 0.18:
					_ha_picado = true
					if distancia < ALCANCE + 0.3 and absf(altura) < 1.4:
						objetivo.recibir_dano(DANO, frente)
				if _modelo.ha_terminado(_reloj, "peck"):
					_descanso = randf_range(0.5, 0.9)
					_cambiar("walk")
			_:
				if _estado != "walk":
					_cambiar("walk")
				if distancia < ALCANCE and absf(altura) < 1.4:
					if _descanso <= 0.0:
						_cambiar("peck")
				else:
					plano = _rodear(frente, delta) * velocidad
	elif _estado != "idle":
		_cambiar("idle")
	_empuje = _empuje.move_toward(Vector3.ZERO, 16.0 * delta)
	velocity.x = plano.x + _empuje.x
	velocity.z = plano.z + _empuje.z
	move_and_slide()


## Si choca y no avanza, se va hacia un lado; si sigue atascado, prueba el otro.
func _rodear(frente: Vector3, delta: float) -> Vector3:
	if is_on_wall() and get_real_velocity().length() < velocidad * 0.5:
		_atasco = minf(_atasco + delta * 4.0, 1.5)
		if _atasco >= 1.5:
			_lado = -_lado
			_atasco = 0.8
	else:
		_atasco = maxf(_atasco - delta, 0.0)
	if _atasco > 0.0:
		return (frente * 0.25 + frente.cross(Vector3.UP) * _lado).normalized()
	return frente
