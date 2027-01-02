class_name EnemigoPavo
extends CharacterBody3D
## Mueve el modelo PavoFurioso64: espera, persigue, picotea y se desploma.

signal muerto
signal golpeado

const VISTA := 17.0
const ALCANCE := 1.7
const DANO := 12
const GRAVEDAD := 22.0
const LENTO_ASCO := 0.35           ## Velocidad que le queda con el asco
const SALTITO := 3.4               ## Impulso de cada salto cuando le escuece
const COLOR_ASCO := Color(1.0, 0.86, 0.25)
const BRILLO_ASCO := Color(0.34, 0.27, 0.0)
const COLOR_PICOR := Color(1.0, 0.45, 0.38)
const BRILLO_PICOR := Color(0.34, 0.03, 0.02)
const VUELTA := 1.0                ## Segundos que tarda en dar una vuelta cuando corre a ciegas
const ARCADAS := 1.4               ## Segundos entre arcada y arcada

var objetivo: Jugador
var vida_entera := 3
var vida := 3
var velocidad := 4.6
var talla := 0.82                  ## Tamaño: 1 es el del modelo tal cual (1,5 m)
var quieto := false                 ## Para el campo de pruebas: mira al jugador, pero ni anda ni pica
var encogido := false               ## Diminuto por el arma experimental: huye y no pica
var vista := VISTA                  ## A qué distancia te ve si no lo sabe ya
var ocio := ""                      ## Lo que hace hasta que te ve: "fila", "cavar", "dormir", "brincar" o "pelota"
var ocio_ruta: Array[Vector3] = []  ## Por dónde va mientras tanto; en "pelota", nada
var juguete: Node3D                 ## El balón con el que juega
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
var _asco := 0.0
var _arcada := 0.0
var _picor := 0.0
var _ciego := 0.0
var _queja := 0.0
var _peste: CPUParticles3D
var _zeta: Label3D                  ## La Z que le sale al dormir
var _paso_ocio := 0
var _mira_cada := 0.0
var _vuelo := -1.0                  ## Entrando de un salto: segundos que lleva en el aire
var _vuelo_dura := 0.0
var _vuelo_de := Vector3.ZERO
var _vuelo_a := Vector3.ZERO
var _vuelo_alto := 0.0
var _voces := {}                    ## Quien hereda de aquí cambia estos sonidos por los suyos


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	add_to_group("pavos")
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.45 * talla
	capsula.height = 1.45 * talla
	forma.shape = capsula
	forma.position.y = 0.73 * talla
	add_child(forma)
	_modelo = _crear_modelo()
	_modelo.desfase = randf() * 2.0
	_modelo.estado = "idle"
	_modelo.scale = Vector3.ONE * talla
	add_child(_modelo)
	_lado = 1.0 if randf() < 0.5 else -1.0
	velocidad *= randf_range(0.9, 1.12)
	_origen = transform
	vida = vida_entera


func _crear_modelo() -> PavoFurioso64:
	return PavoFurioso64.new()


func _voz(sonido: String) -> String:
	return _voces.get(sonido, sonido)


## Vuelve a su sitio cuando el jugador cae.
func reiniciar() -> void:
	transform = _origen
	velocity = Vector3.ZERO
	_empuje = Vector3.ZERO
	_despierto = false
	_vuelo = -1.0
	_picor = 0.0
	_ciego = 0.0
	Baile.quitar(_modelo)
	Desatascador.limpiar(self)
	_asco = maxf(_asco, 0.001)
	_quitar_asco()
	Experimento.quitar(self)
	vida = vida_entera
	_cambiar("idle")


func despertar() -> void:
	if _despierto:
		return
	_despierto = true
	_charla = randf_range(2.5, 6.0)
	if _zeta:
		_zeta.visible = false
	if _estado != "idle" and vida > 0:
		_cambiar("walk")
	Sonidos.tocar(_voz("pavo"), global_position + Vector3.UP * 0.9, 12.0)
	for otro: Node3D in get_tree().get_nodes_in_group("pavos"):
		if otro is EnemigoPavo and otro.global_position.distance_to(global_position) < 5.0:
			(otro as EnemigoPavo).despertar.call_deferred()


func recibir_dano(cantidad: int, direccion: Vector3, grito := "golpe_pavo") -> void:
	if vida <= 0:
		return
	vida -= cantidad
	_empuje = Vector3(direccion.x, 0, direccion.z) * (3.0 + cantidad)
	despertar()
	golpeado.emit()
	if vida <= 0:
		_morir()
		return
	Sonidos.tocar_luego(_voz(grito), 0.07 if grito == "dolor_pavo" else 0.0, global_position + Vector3.UP * 0.7, 16.0)
	if baila():
		Baile.de(_modelo).encajar()
	elif not _aguanta():
		_cambiar("hit")


## Si es true, el golpe le quita vida, pero no le corta lo que está haciendo.
func _aguanta() -> bool:
	return false


func _morir() -> void:
	Baile.quitar(_modelo)
	remove_from_group("pavos")
	if _peste:
		_peste.emitting = false
	collision_layer = 0
	collision_mask = 1
	Sonidos.tocar(_voz("muerte_pavo"), global_position + Vector3.UP * 0.7, 16.0)
	MuerteEnemigo.desplomar(_modelo).terminada.connect(queue_free)
	muerto.emit()


## Le da de lleno una bola meada: se queda amarillo, casi no anda, no pica y le dan arcadas.
func asquear(segundos: float) -> void:
	if vida <= 0:
		return
	despertar()
	if _asco <= 0.0:
		_tenir(COLOR_ASCO, BRILLO_ASCO)
		if _peste == null:
			_peste = _crear_peste()
		_peste.emitting = true
	_asco = segundos
	_arcada = 0.45
	if _estado == "peck":
		_cambiar("walk")


func _quitar_asco() -> void:
	if _asco > 0.0:
		_tenir(Color.WHITE)
		if _peste:
			_peste.emitting = false
	_asco = 0.0


## Le han dado con el balón: se pone rojo y pega saltos sin atacar hasta que se le pasa.
func escocer(segundos: float) -> void:
	if vida <= 0:
		return
	_picor = segundos
	_tenir(COLOR_PICOR, BRILLO_PICOR)


## Tiene un desatascador en la cara: corre en círculos sin atacar hasta que se le cae.
func cegar(segundos: float) -> void:
	if vida <= 0:
		return
	despertar()
	_ciego = segundos
	_queja = 0.35


## Suena un pasodoble: baila en el sitio y no ataca hasta que se acabe. Se le puede pegar mientras.
func bailar(segundos: float) -> void:
	if vida <= 0:
		return
	despertar()
	Baile.poner(_modelo, segundos)
	_descanso = 0.6


func baila() -> bool:
	return vida > 0 and Baile.de(_modelo) != null


func _tenir(color: Color, brillo := Color.BLACK) -> void:
	tenir(_modelo, color, brillo)


## Tiñe solo a este modelo, con copias de sus materiales. Con blanco recupera los suyos.
static func tenir(modelo: Node3D, color: Color, brillo := Color.BLACK) -> void:
	var copias := {}
	for malla: MeshInstance3D in modelo.get_node("Raiz").find_children("*", "MeshInstance3D", true, false):
		if malla.is_in_group("clavados"):
			continue
		malla.material_override = null
		if color == Color.WHITE:
			continue
		var original := malla.get_active_material(0) as BaseMaterial3D
		if not copias.has(original):
			copias[original] = original.duplicate()
			# Aclara además de teñir: el plumaje es tan oscuro que el amarillo no se vería
			copias[original].albedo_color = color
			copias[original].emission_enabled = true
			copias[original].emission = brillo
		malla.material_override = copias[original]


func _crear_peste() -> CPUParticles3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("c9c91f")
	var bola := SphereMesh.new()
	bola.radius = 0.05
	bola.height = 0.1
	bola.radial_segments = 6
	bola.rings = 3
	bola.material = m
	var encoge := Curve.new()
	encoge.add_point(Vector2(0, 0.4))
	encoge.add_point(Vector2(0.4, 1))
	encoge.add_point(Vector2(1, 0))
	var p := CPUParticles3D.new()
	p.mesh = bola
	p.amount = 9
	p.lifetime = 1.1
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.4
	p.direction = Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 0.9
	p.scale_amount_curve = encoge
	p.position.y = 1.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


func _cambiar(estado: String) -> void:
	_estado = estado
	_reloj = 0.0
	_ha_picado = false
	_modelo.play(estado)


func _ve_al_jugador() -> bool:
	if global_position.distance_to(objetivo.global_position) > (4.0 if ocio == "dormir" else vista):
		return false
	var rayo := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, objetivo.global_position + Vector3.UP * 0.8, 1)
	return get_world_3d().direct_space_state.intersect_ray(rayo).is_empty()


func _physics_process(delta: float) -> void:
	_reloj += delta
	_descanso -= delta
	if _vuelo >= 0.0 and vida > 0:
		_volar(delta)
		return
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
		_mira_cada -= delta
		if _mira_cada <= 0.0:
			_mira_cada = randf_range(0.12, 0.2)
			if _ve_al_jugador():
				despertar()
		if not _despierto:
			plano = _pasar_el_rato(delta)
	elif objetivo.vivo:
		if _asco > 0.0:
			_asco -= delta
			_arcada -= delta
			if _asco <= 0.0:
				_asco = 0.001
				_quitar_asco()
			elif _arcada <= 0.0:
				_arcada = ARCADAS
				Sonidos.tocar("arcada", global_position + Vector3.UP * 0.9, 10.0)
				_cambiar("hit")
		else:
			_charla -= delta
		if _picor > 0.0:
			_saltar_de_dolor(delta)
		if _ciego > 0.0:
			_ciego -= delta
			_queja -= delta
			_charla = maxf(_charla, 1.0)
			if _queja <= 0.0:
				_queja = randf_range(0.9, 1.3)
				Sonidos.tocar(_voz("ahogado"), global_position + Vector3.UP, 10.0)
		if _charla <= 0.0 and not quieto:
			Sonidos.tocar(_voz("pavo"), global_position + Vector3.UP * 0.9, 6.0)
			_charla = randf_range(3.0, 7.0)
		var frente := hacia.normalized()
		if baila():
			Baile.buscar_pareja(self, delta)
		elif _ciego > 0.0:
			if is_on_wall():
				_lado = -_lado
			rotation.y += _lado * TAU / VUELTA * delta
		elif distancia > 0.1 and _puede_girar():
			rotation.y = lerp_angle(rotation.y, atan2(-frente.x, -frente.z), 9.0 * delta)
		match _estado:
			_ when baila():
				if _estado != "walk":
					_cambiar("walk")
			"hit":
				if _modelo.ha_terminado(_reloj, "hit"):
					_cambiar("walk")
			_ when encogido:
				if _estado != "walk":
					_cambiar("walk")
				rotation.y = lerp_angle(rotation.y, atan2(frente.x, frente.z) + 0.6 * sin(_reloj * 5.0), 0.6)
				plano = -global_basis.z * (2.6 if distancia < 9.0 and _ciego <= 0.0 else 0.0)
			"peck":
				if not _ha_picado and _reloj > 0.18:
					_ha_picado = true
					if _ciego <= 0.0 and distancia < ALCANCE + 0.3 and absf(altura) < 1.4:
						objetivo.recibir_dano(DANO, frente)
				if _modelo.ha_terminado(_reloj, "peck"):
					_descanso = randf_range(0.5, 0.9)
					_cambiar("walk")
			_ when _ciego > 0.0:
				if _estado != "walk":
					_cambiar("walk")
				plano = -global_basis.z * velocidad * (LENTO_ASCO if _asco > 0.0 else 0.8)
			_ when quieto:
				if _estado != "idle":
					_cambiar("idle")
			_:
				plano = _atacar(frente, distancia, altura, delta)
	elif _estado != "idle":
		_cambiar("idle")
	if _picor > 0.0:
		plano = Vector3.ZERO
	_empuje = _empuje.move_toward(Vector3.ZERO, 16.0 * delta)
	velocity.x = plano.x + _empuje.x
	velocity.z = plano.z + _empuje.z
	move_and_slide()


## Lo que hace mientras no sabe que estás. Devuelve la velocidad a la que anda.
func _pasar_el_rato(delta: float) -> Vector3:
	match ocio:
		"fila":
			var falta := ocio_ruta[_paso_ocio] - global_position
			falta.y = 0.0
			if falta.length() < 0.6:
				_paso_ocio = (_paso_ocio + 1) % ocio_ruta.size()
			return _ir(falta.normalized(), 2.1, delta)
		"cavar":
			if _estado != "escarbar":
				_cambiar("escarbar")
			if randf() < delta * 3.0:
				Polvareda.soltar(get_parent(), global_position - global_basis.z * 0.5 * talla, ["8a6a48", "6f5236"], 2, 0.1, global_basis.z * 2.0 + Vector3.UP * 1.5)
		"dormir":
			if _estado != "dormir":
				_cambiar("dormir")
				if _zeta == null:
					_zeta = Label3D.new()
					_zeta.text = "Z"
					_zeta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
					_zeta.font_size = 64
					_zeta.outline_size = 20
					_zeta.outline_modulate = Color.BLACK
					add_child(_zeta)
			var k := fposmod(_reloj * 0.45 + _origen.origin.x, 1.0)
			_zeta.position = Vector3(0.25 + 0.15 * sin(k * 6.0), (0.9 + 0.9 * k) * sqrt(talla), 0)
			_zeta.pixel_size = 0.009 * k
		"brincar":
			if is_on_floor():
				velocity.y = randf_range(3.2, 4.4)
				rotation.y += randf_range(-0.9, 0.9)
				_cambiar("saltar")
		"pelota":
			if is_instance_valid(juguete):
				var falta := juguete.global_position - global_position
				falta.y = 0.0
				return _ir(falta.normalized(), 4.4, delta) if falta.length() > 0.5 else Vector3.ZERO
	return Vector3.ZERO


func _ir(rumbo: Vector3, rapidez: float, delta: float) -> Vector3:
	if _estado != "walk":
		_cambiar("walk")
	rotation.y = lerp_angle(rotation.y, atan2(-rumbo.x, -rumbo.z), 8.0 * delta)
	return rumbo * rapidez


## Entra en escena de un salto, por encima de lo que haya en medio, y cae ya enfadado.
func entrar(de: Vector3, a: Vector3, alto := 2.5, dura := 0.9) -> void:
	_vuelo = 0.0
	_vuelo_dura = dura
	_vuelo_de = de
	_vuelo_a = a
	_vuelo_alto = alto
	position = de
	if is_inside_tree():
		_cambiar("saltar" if self is EnemigoJabali else "jump")


func _volar(delta: float) -> void:
	if _vuelo == 0.0:
		_cambiar("saltar" if self is EnemigoJabali else "walk")
	_vuelo += delta
	var k := minf(_vuelo / _vuelo_dura, 1.0)
	position = _vuelo_de.lerp(_vuelo_a, k) + Vector3.UP * _vuelo_alto * 4.0 * k * (1.0 - k)
	var va := _vuelo_a - _vuelo_de
	rotation.y = atan2(-va.x, -va.z)
	if k >= 1.0:
		_vuelo = -1.0
		velocity = Vector3.ZERO
		_aterrizar()


func _aterrizar() -> void:
	Polvareda.soltar(get_parent(), global_position + Vector3.UP * 0.1, ["d8c9a8", "b8a788"], 7, 0.16 * talla)
	Sonidos.tocar_agudo("pisoton", global_position, 1.5 / talla, 7.0)
	_cambiar("walk")
	_descanso = randf_range(0.3, 0.8)
	despertar()


func _puede_girar() -> bool:
	return true


## Lo que hace cuando nada se lo impide. Devuelve hacia dónde y a qué velocidad va.
func _atacar(frente: Vector3, distancia: float, altura: float, delta: float) -> Vector3:
	if _estado != "walk":
		_cambiar("walk")
	if distancia < ALCANCE and absf(altura) < 1.4:
		if _descanso <= 0.0 and _asco <= 0.0 and _picor <= 0.0:
			_cambiar("peck")
		return Vector3.ZERO
	return _rodear(frente, delta) * velocidad * (LENTO_ASCO if _asco > 0.0 else 1.0)


func _saltar_de_dolor(delta: float) -> void:
	_picor -= delta
	if _picor <= 0.0:
		_tenir(COLOR_ASCO if _asco > 0.0 else Color.WHITE, BRILLO_ASCO if _asco > 0.0 else Color.BLACK)
	elif is_on_floor():
		velocity.y = SALTITO
		_cambiar("hit")


## Si choca y no avanza, se va hacia un lado; si sigue atascado, prueba el otro.
func _rodear(frente: Vector3, delta: float) -> Vector3:
	# Encajado entre dos cosas a la vez no cuenta como pared, pero tampoco avanza
	if (is_on_wall() or get_slide_collision_count() > 2) and get_real_velocity().length() < velocidad * 0.5:
		_atasco = minf(_atasco + delta * 4.0, 1.5)
		if _atasco >= 1.5:
			_lado = -_lado
			_atasco = 0.8
	else:
		_atasco = maxf(_atasco - delta, 0.0)
	if _atasco > 0.0:
		return (frente * 0.25 + frente.cross(Vector3.UP) * _lado).normalized()
	return frente
