class_name Jugador
extends CharacterBody3D
## Paquito en primera persona. Los valores de "sensación" se ajustan aquí arriba.

signal cambio
signal herido
signal caido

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
const CADENCIA_TRABUCO := 0.85
const GARBANZOS := 9
const DISPERSION := 0.085
const ALCANCE_TRABUCO := 22.0

var paciencia := 100
var municion := 0
var tiene_trabuco := false
var arma := 0                       ## 0 = pelota, 1 = trabuco
var vivo := true

var camara: Camera3D
var _personaje: PersonajeInvierno64
var _vm: Node3D
var _trabuco: Node3D
var _espera := 0.0
var _reloj_vm := 0.0
var _estado_vm := "idle"
var _pelota_en := -1.0
var _coyote := 0.0
var _quiere_saltar := 0.0
var _temblor := 0.0
var _retroceso := 0.0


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
	# El personaje completo no se ve; solo aporta la manga, la mano y la bola.
	_personaje = PersonajeInvierno64.new()
	_vm = _personaje.build_viewmodel()
	camara.add_child(_vm)
	_trabuco = _crear_trabuco()
	_vm.get_node("Mano").add_child(_trabuco)
	for malla: Node in _vm.find_children("*", "MeshInstance3D", true, false):
		(malla as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _exit_tree() -> void:
	if is_instance_valid(_personaje):
		_personaje.free()


func _crear_trabuco() -> Node3D:
	var raiz := Node3D.new()
	raiz.position = Vector3(0, 0.1, -0.12)
	for d: Array in [
		[0.022, 0.022, 0.42, -0.2, Color("3a3d42")],
		[0.075, 0.024, 0.14, -0.47, Color("a98a3c")],
		[0.03, 0.042, 0.26, 0.12, Color("6b4526")],
	]:
		var c := CylinderMesh.new()
		c.top_radius = d[0]
		c.bottom_radius = d[1]
		c.height = d[2]
		c.radial_segments = 8
		var malla := MeshInstance3D.new()
		malla.mesh = c
		malla.rotation.x = -PI / 2.0
		malla.position.z = d[3]
		var m := StandardMaterial3D.new()
		m.albedo_color = d[4]
		malla.material_override = m
		raiz.add_child(malla)
	raiz.visible = false
	return raiz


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


func girar(horizontal: float, vertical: float) -> void:
	rotation.y += horizontal
	camara.rotation.x = clampf(camara.rotation.x + vertical, -1.5, 1.5)


func elegir_arma(cual: int) -> void:
	if cual == arma or (cual == 1 and not tiene_trabuco):
		return
	arma = cual
	_pelota_en = -1.0
	_espera = maxf(_espera, 0.2)
	cambio.emit()


func coger_trabuco(balas: int) -> void:
	tiene_trabuco = true
	municion += balas
	elegir_arma(1)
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
		_espera = CADENCIA_PELOTA
		_pelota_en = 0.09           # coincide con el golpe de brazo del modelo
		_estado_vm = "throw"
		_reloj_vm = 0.0
	elif municion > 0:
		_espera = CADENCIA_TRABUCO
		municion -= 1
		_disparar_trabuco()
		cambio.emit()
	else:
		_espera = 0.3
		Sonidos.tocar("sin_balas")
		elegir_arma(0)


func _soltar_pelota() -> void:
	var p := Pelota.new()
	get_parent().add_child(p)
	var frente := -camara.global_basis.z
	p.global_position = camara.global_position + frente * 0.45
	p.linear_velocity = frente * VELOCIDAD_PELOTA + Vector3.UP * 1.2
	Sonidos.tocar("lanzar")


func _disparar_trabuco() -> void:
	Sonidos.tocar("trabuco")
	_temblor = maxf(_temblor, 0.45)
	_retroceso = 1.0
	var origen := camara.global_position
	var golpes := {}
	for i in GARBANZOS:
		var desvio := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * DISPERSION
		var dir := (camara.global_basis * Vector3(desvio.x, desvio.y, -1.0)).normalized()
		var rayo := PhysicsRayQueryParameters3D.create(origen, origen + dir * ALCANCE_TRABUCO, 1 | 4)
		var r := get_world_3d().direct_space_state.intersect_ray(rayo)
		if not r.is_empty() and (r.collider as Node).has_method("recibir_dano"):
			golpes[r.collider] = golpes.get(r.collider, 0) + 1
	for quien: Node in golpes:
		# Con 5 garbanzos de 9 cae un pavo entero; de lejos solo se lleva un susto.
		quien.call("recibir_dano", ceili(golpes[quien] * 0.6), -camara.global_basis.z)


func _animar(delta: float, entrada: Vector2, corre: bool, apunta: bool) -> void:
	_reloj_vm += delta
	if _estado_vm != "throw" or _reloj_vm > PersonajeInvierno64.DURACION.throw:
		var nuevo := "idle"
		if apunta:
			nuevo = "aim"
		elif entrada.length() > 0.2 and is_on_floor():
			nuevo = "run" if corre else "walk"
		if nuevo != _estado_vm:
			_estado_vm = nuevo
			_reloj_vm = 0.0
	_personaje.animate_viewmodel(_vm, _reloj_vm, _estado_vm)
	_trabuco.visible = arma == 1
	if arma == 1:
		(_vm.get_node("Mano/Bola") as Node3D).visible = false
	_retroceso = move_toward(_retroceso, 0.0, delta * 4.0)
	_vm.position.z = _retroceso * 0.14
	_vm.rotation.x = _retroceso * 0.12
	_temblor = move_toward(_temblor, 0.0, delta * 2.2)
	var f := _temblor * _temblor * 0.09
	camara.h_offset = randf_range(-f, f)
	camara.v_offset = randf_range(-f, f)
	camara.fov = lerpf(camara.fov, VISION_APUNTANDO if apunta else (VISION + 6.0 if corre else VISION), 1.0 - exp(-12.0 * delta))
