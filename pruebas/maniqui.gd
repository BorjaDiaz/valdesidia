class_name Maniqui
extends CharacterBody3D
## Un modelo que todavía no tiene comportamiento de enemigo: está quieto, encaja los golpes,
## reacciona al asco y al picor y se desploma. Solo para el campo de pruebas.

signal muerto
signal golpeado

var modelo: Node3D                 ## Se asigna antes de añadirlo a la escena
var alto := 1.4
var vida := 3
var _reloj := 0.0
var _golpe := false
var _asco := 0.0
var _picor := 0.0
var _arcada := 0.0
var _ciego := 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	add_to_group("pavos")          # para el radar y para los rebotes del balón
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.4
	capsula.height = alto
	forma.shape = capsula
	forma.position.y = alto / 2.0
	add_child(forma)
	add_child(modelo)
	modelo.call("play", "idle")


func recibir_dano(cantidad: int, _direccion: Vector3, grito := "golpe_pavo") -> void:
	if vida <= 0:
		return
	vida -= cantidad
	golpeado.emit()
	if vida > 0:
		Sonidos.tocar_luego(grito, 0.07 if grito == "dolor_pavo" else 0.0, global_position + Vector3.UP * 0.7, 16.0)
		_encajar()
		return
	Baile.quitar(modelo)
	remove_from_group("pavos")
	collision_layer = 0
	Sonidos.tocar("romper", global_position + Vector3.UP * 0.7)
	MuerteEnemigo.desplomar(modelo).terminada.connect(queue_free)
	muerto.emit()


func asquear(segundos: float) -> void:
	if vida > 0:
		_asco = segundos
		_arcada = EnemigoPavo.ARCADAS
		_color()


func escocer(segundos: float) -> void:
	if vida > 0:
		_picor = segundos
		_color()


func cegar(segundos: float) -> void:
	if vida > 0:
		_ciego = segundos


func bailar(segundos: float) -> void:
	if vida > 0:
		Baile.poner(modelo, segundos)


func baila() -> bool:
	return vida > 0 and Baile.de(modelo) != null


func _encajar() -> void:
	if baila():
		Baile.de(modelo).encajar()
		return
	_golpe = true
	_reloj = 0.0
	modelo.set("_reloj", 0.0)
	modelo.call("play", "hit")


func _color() -> void:
	if _picor > 0.0:
		EnemigoPavo.tenir(modelo, EnemigoPavo.COLOR_PICOR, EnemigoPavo.BRILLO_PICOR)
	elif _asco > 0.0:
		EnemigoPavo.tenir(modelo, EnemigoPavo.COLOR_ASCO, EnemigoPavo.BRILLO_ASCO)
	else:
		EnemigoPavo.tenir(modelo, Color.WHITE)


func _physics_process(delta: float) -> void:
	velocity.y -= EnemigoPavo.GRAVEDAD * delta
	if vida > 0:
		_reloj += delta
		if _golpe and modelo.call("ha_terminado", _reloj, "hit"):
			_golpe = false
			modelo.call("play", "idle")
		if _picor > 0.0:
			_picor -= delta
			if _picor <= 0.0:
				_color()
			elif is_on_floor():
				velocity.y = EnemigoPavo.SALTITO
				_encajar()
		if _asco > 0.0:
			_asco -= delta
			_arcada -= delta
			if _asco <= 0.0:
				_color()
			elif _arcada <= 0.0:
				_arcada = EnemigoPavo.ARCADAS
				Sonidos.tocar("arcada", global_position + Vector3.UP * alto, 10.0)
				_encajar()
		var plano := Vector3.ZERO
		if baila():
			Baile.buscar_pareja(self, delta)
		elif _ciego > 0.0:
			_ciego -= delta
			if not _golpe:
				modelo.call("play", "walk" if _ciego > 0.0 else "idle")
			rotation.y += TAU / EnemigoPavo.VUELTA * delta
			plano = -global_basis.z * 2.6
		velocity.x = plano.x
		velocity.z = plano.z
	move_and_slide()
