class_name Jugador
extends CharacterBody3D
## Paquito en primera persona. Los valores de "sensación" se ajustan aquí arriba.

signal cambio
signal herido
signal caido
signal disparo
signal modo_cambiado(nombre: String)

const ANDAR := 6.0
const CORRER := 9.0
const ACELERA_SUELO := 60.0
const ACELERA_AIRE := 18.0
const SALTO := 7.6
const GRAVEDAD := 22.0
const MARGEN_SALTO := 0.12          ## Permite saltar justo después de un borde o antes de caer
const OJOS := 1.12
const SENSIBILIDAD := 0.0022
const GIRO_MANDO := 3.2
const VISION := 80.0
const VISION_APUNTANDO := 62.0

const VELOCIDAD_PELOTA := 27.0
const CADENCIA_PELOTA := 0.42
const CADENCIA_BALON := 0.75
const CADENCIA_MOJADO := 1.15

## Disparos de cada arma: el normal y, si tiene, el secundario.
## Para dar otro a un arma, añade aquí su nombre y mira `modos[arma]` en _disparar().
const MODOS := [["Bola de nieve", "Bola meada"], ["Balón de patio", "Balón mojado"]]

var paciencia := 100
var municion := 0:                  ## Balones que quedan
	set(v):
		municion = v
		if _vista:
			_vista.quedan_balones(v > 0)
var municion_infinita := false      ## Para el campo de pruebas
var tiene_balon := false
var arma := 0                       ## 0 = bola de nieve, 1 = balón
var modos := [0, 0]                 ## Disparo elegido en cada arma
var vivo := true

var camara: Camera3D
var _vista: VistaArma
var _espera := 0.0
var _pelota_en := -1.0
var _lanza_meada := false
var _coyote := 0.0
var _quiere_saltar := 0.0
var _temblor := 0.0
var _paso := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.35
	capsula.height = 1.35
	forma.shape = capsula
	forma.position.y = 0.675
	add_child(forma)
	camara = Camera3D.new()
	camara.position.y = OJOS
	camara.near = 0.03
	camara.fov = VISION
	add_child(camara)
	camara.make_current()
	_vista = preload("res://juego/vista_arma.tscn").instantiate()
	add_child(_vista)
	_vista.meando.connect(Sonidos.mear)


func _unhandled_input(evento: InputEvent) -> void:
	if not vivo:
		return
	if evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mov := (evento as InputEventMouseMotion).relative * SENSIBILIDAD * (camara.fov / VISION)
		girar(-mov.x, -mov.y)
	elif evento.is_action_pressed("arma_1"):
		elegir_arma(0)
	elif evento.is_action_pressed("arma_2"):
		elegir_arma(1)
	elif evento.is_action_pressed("arma_anterior") or evento.is_action_pressed("arma_siguiente"):
		elegir_arma(1 - arma)
	elif evento.is_action_pressed("alternar_disparo"):
		alternar_disparo()


func girar(horizontal: float, vertical: float) -> void:
	rotation.y += horizontal
	camara.rotation.x = clampf(camara.rotation.x + vertical, -1.5, 1.5)


func elegir_arma(cual: int) -> void:
	if cual == arma or (cual == 1 and not tiene_balon):
		return
	arma = cual
	_pelota_en = -1.0
	_espera = maxf(_espera, 0.2)
	_vista.cambiar(arma)
	cambio.emit()


## Cambia entre el disparo normal y el secundario del arma que se lleva.
func alternar_disparo() -> void:
	if _pelota_en >= 0.0:
		return                      # con la bola en el aire no se cambia de idea
	if MODOS[arma].size() < 2:
		Sonidos.tocar("sin_balas")
		return
	modos[arma] = (modos[arma] + 1) % MODOS[arma].size()
	if arma == 0:
		_espera = maxf(_espera, _vista.mojar(modos[0] == 1))
	else:
		_espera = maxf(_espera, _vista.mojar_balon(modos[1] == 1))
		if modos[1] == 1:
			Sonidos.tocar("remojo")
	modo_cambiado.emit(MODOS[arma][modos[arma]])
	cambio.emit()


func coger_balones(cuantos: int) -> void:
	tiene_balon = true
	municion += cuantos
	elegir_arma(1)
	cambio.emit()


## Ha vuelto a pisar un balón que ya había chutado.
func recuperar_balon() -> void:
	if not municion_infinita:
		municion += 1
	Sonidos.tocar("recoger")
	cambio.emit()


func curar(cantidad: int) -> void:
	paciencia = mini(100, paciencia + cantidad)
	cambio.emit()


func recibir_dano(cantidad: int, direccion: Vector3) -> void:
	if not vivo:
		return
	paciencia = maxi(0, paciencia - cantidad)
	velocity += direccion * 4.0
	_temblor = 0.6
	_vista.sacudir()
	Sonidos.tocar("dano")
	herido.emit()
	cambio.emit()
	if paciencia == 0:
		vivo = false
		caido.emit()


func reaparecer(donde: Vector3, giro := 0.0) -> void:
	global_position = donde
	rotation.y = giro
	camara.rotation.x = 0.0
	velocity = Vector3.ZERO
	paciencia = 100
	vivo = true
	cambio.emit()


func _physics_process(delta: float) -> void:
	var entrada := Vector2.ZERO
	if vivo:
		entrada = Input.get_vector("izquierda", "derecha", "adelante", "atras")
		var mirar := Input.get_vector("mirar_izquierda", "mirar_derecha", "mirar_abajo", "mirar_arriba")
		if mirar != Vector2.ZERO:
			girar(-mirar.x * GIRO_MANDO * delta, mirar.y * GIRO_MANDO * 0.7 * delta)
	var apunta := vivo and Input.is_action_pressed("apuntar")
	var corre := Input.is_action_pressed("correr") and entrada.y < -0.3 and not apunta
	var meta := basis * Vector3(entrada.x, 0, entrada.y) * (CORRER if corre else (ANDAR * 0.6 if apunta else ANDAR))
	var acel := ACELERA_SUELO if is_on_floor() else ACELERA_AIRE
	velocity.x = move_toward(velocity.x, meta.x, acel * delta)
	velocity.z = move_toward(velocity.z, meta.z, acel * delta)

	_coyote = MARGEN_SALTO if is_on_floor() else _coyote - delta
	_quiere_saltar = MARGEN_SALTO if vivo and Input.is_action_just_pressed("saltar") else _quiere_saltar - delta
	if _coyote > 0.0 and _quiere_saltar > 0.0:
		velocity.y = SALTO
		_coyote = 0.0
		_quiere_saltar = 0.0
	else:
		velocity.y -= GRAVEDAD * delta
	move_and_slide()

	_espera -= delta
	if vivo and Input.is_action_pressed("disparar") and _espera <= 0.0:
		_disparar()
	if _pelota_en >= 0.0:
		_pelota_en -= delta
		if _pelota_en < 0.0:
			_soltar_pelota()
	_animar(delta, entrada, corre, apunta)


func _disparar() -> void:
	if arma == 0:
		_lanza_meada = modos[0] == 1
		_espera = maxf(CADENCIA_PELOTA, _vista.tiempo_lanzamiento())
		_vista.lanzar()
		_pelota_en = _vista.tiempo_suelta()     # sale en el latigazo del brazo
		disparo.emit()
	elif municion > 0:
		_espera = CADENCIA_MOJADO if modos[1] == 1 else CADENCIA_BALON
		_pelota_en = _vista.patear()
		disparo.emit()
	else:
		_espera = 0.3
		Sonidos.tocar("sin_balas")
		elegir_arma(0)


func _chutar() -> void:
	var b := Balon.new()
	b.mojado = modos[1] == 1
	b.dueno = self
	get_parent().add_child(b)
	var frente := -camara.global_basis.z
	b.global_position = camara.global_position + frente * 0.5
	b.dibujar_desde(camara.global_transform * _vista.origen_pelota(camara.fov))
	b.linear_velocity = frente * (Balon.VELOCIDAD_MOJADO if b.mojado else Balon.VELOCIDAD) + Vector3.UP * (2.0 if b.mojado else 1.0)
	b.angular_velocity = camara.global_basis.x * -18.0
	_temblor = maxf(_temblor, 0.45 if b.mojado else 0.25)
	Sonidos.tocar("chut_mojado" if b.mojado else "chut")
	if not municion_infinita:
		municion -= 1
	cambio.emit()


func _soltar_pelota() -> void:
	if arma == 1:
		_chutar()
		return
	var p := Pelota.new()
	p.meada = _lanza_meada
	get_parent().add_child(p)
	var frente := -camara.global_basis.z
	p.global_position = camara.global_position + frente * 0.45
	p.dibujar_desde(camara.global_transform * _vista.origen_pelota(camara.fov))
	p.linear_velocity = frente * VELOCIDAD_PELOTA + Vector3.UP * 1.2
	Sonidos.tocar("lanzar")


func _animar(delta: float, entrada: Vector2, corre: bool, apunta: bool) -> void:
	var movimiento := 0.0
	if entrada.length() > 0.2 and is_on_floor():
		movimiento = 1.5 if corre else (0.5 if apunta else 1.0)
	_vista.animar(delta, movimiento, apunta)
	_paso += delta * (7.0 + 3.0 * movimiento)
	_temblor = move_toward(_temblor, 0.0, delta * 2.2)
	var f := _temblor * _temblor * 0.09
	camara.h_offset = randf_range(-f, f)
	camara.v_offset = randf_range(-f, f) - absf(cos(_paso)) * 0.02 * movimiento
	camara.fov = lerpf(camara.fov, VISION_APUNTANDO if apunta else (VISION + 6.0 if corre else VISION), 1.0 - exp(-12.0 * delta))
