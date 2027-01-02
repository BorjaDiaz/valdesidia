class_name Jugador
extends CharacterBody3D
## El protagonista en primera persona. Los valores de "sensación" se ajustan aquí arriba.

signal cambio
signal herido
signal sellado                     ## Le ha dado un sello de la aduana
signal caido
signal disparo
signal cargando(fuerza: float)      ## La presión del Morreo, de 0 a 1
signal modo_cambiado(nombre: String)

const ANDAR := 6.0
const CORRER := 9.0
const ACELERA_SUELO := 60.0
const ACELERA_AIRE := 18.0
const SALTO := 7.6
const GRAVEDAD := 22.0
const MARGEN_SALTO := 0.12          ## Permite saltar justo después de un borde o antes de caer
const OJOS := 0.78                 ## El protagonista es un niño: aquí tiene los ojos su modelo
const SENSIBILIDAD := 0.0022
const GIRO_MANDO := 3.2
const VISION := 80.0
const VISION_APUNTANDO := 62.0
const VISION_COLA := 24.0           ## Mirando por la cola de la gallina
const VISION_COLA_CERCA := 10.0     ## Y con clic derecho, más cerca todavía

const VELOCIDAD_PELOTA := 27.0
const CADENCIA_PELOTA := 0.42
const CADENCIA_BALON := 0.6
const CADENCIA_LOCO := 1.2
const CADENCIA_DESATASCADOR := 0.5
const CADENCIA_MORREO := 1.7
const CADENCIA_CROQUETAS := 0.9
const CADENCIA_ARDIENDO := 1.55
const CADENCIA_PASODOBLE := 1.9
const CADENCIA_VERBENA := 1.5
const CADENCIA_HUEVO := 0.42
const CADENCIA_PUNTERIA := 1.2
const CADENCIA_MISIL := 1.4
const CADENCIA_DE_CULO := 1.2
const CADENCIA_MUNECO := 0.95
const CADENCIA_ABUELO := 0.95
const CADENCIA_CHURROS := 0.085       ## Automática: mientras se mantenga el clic
const CADENCIA_CHOCOLATE := 0.045
const CADENCIA_DARDOS := 0.07        ## Automática también
const CADENCIA_SUPOSITORIO := 0.95
const GASTA_SUPOSITORIO := 5         ## Lo que cuesta, en dardos
const CADENCIA_EXPERIMENTO := 0.95
const CADENCIA_RATAS := 0.11        ## Las ratas salen a ráfagas, mientras se mantenga el clic
const GASTA_RAYO := 5               ## Una carga por rata; los rayos gastan más
const ABRE_DARDOS := 4.4           ## Grados; apuntando, la mitad
const ABRE_CHURROS := 2.6          ## Grados que se abre la ráfaga; apuntando, la mitad
const ABANICO := 4.0               ## Grados que se abren los dos desatascadores de los lados
const MORREO_VUELA := [15.0, 62.0]  ## Metros por segundo del Morreo sin cargar y a tope
const MORREO_CAE := [15.0, 2.0]    ## Cuánto le tira el suelo: sin cargar cae a pocos metros

## Disparos de cada arma: el normal y, si tiene, el secundario.
## Para dar otro a un arma, añade aquí su nombre y mira `modos[arma]` en _disparar().
const MODOS := [["Bola de nieve", "Bola meada"], ["Balón de patio", "Pepinazo"], ["Desatascador", "Morreo"],
		["Puñado de croquetas", "Croqueta ardiendo"],
		["Pasodoble", "Verbena"], ["Gallina ponedora", "Francotirador"],
		["Vacazuca", "De culo"], ["Muñeco del abuelo", "Abuelo de la siesta"],
		["Churrera", "Chocolate hirviendo"], ["Pupamatic", "Supositorio"],
		["Ratas", "Encoger", "Botijo"]]      # el experimental: lo elige la ruleta

var paciencia := 100
var municion := 0:                  ## Balones que quedan
	set(v):
		municion = v
		if _vista:
			_vista.quedan_balones(v > 0)
var desatascadores := 0:
	set(v):
		desatascadores = v
		if _vista:
			_vista.quedan_desatascadores(v)
var croquetas := 0:                 ## Puñados que quedan en el tupper
	set(v):
		croquetas = v
		if _vista:
			_vista.quedan_croquetas(v)
var pilas := 0:                     ## Las que quedan para el radiocasete
	set(v):
		pilas = v
		if _vista:
			_vista.quedan_pilas(v)
var huevos := 0:                    ## Los que le quedan por poner a la gallina
	set(v):
		huevos = v
		if _vista:
			_vista.quedan_huevos(v)
var vacas := 0:                     ## Vacas que quedan para el bazuca
	set(v):
		vacas = v
		if _vista:
			_vista.quedan_vacas(v)
var munecos := 0:                   ## Muñecos que quedan
	set(v):
		munecos = v
		if _vista:
			_vista.quedan_munecos(v)
var masa := 0:                      ## Lo que le queda a la churrera, de masa y de chocolate
	set(v):
		masa = v
		if _vista:
			_vista.queda_masa(v)
var dardos := 0:                    ## Los de la Pupamatic
	set(v):
		dardos = v
		if _vista:
			_vista.quedan_dardos(v)
var cargas := 0:                    ## Las del arma experimental
	set(v):
		cargas = v
		if _vista:
			_vista.quedan_cargas(v)
var municion_infinita := false      ## Para el campo de pruebas
var tiene_balon := false
var tiene_desatascador := false
var _silbido: AudioStreamPlayer3D   ## Suena mientras el Morreo coge presión
var _cargando_morreo := false
var tiene_tupper := false
var tiene_radio := false
var tiene_gallina := false
var tiene_bazuca := false
var tiene_muneco := false
var tiene_churrera := false
var tiene_dardos := false
var tiene_prototipo := false
var _ruleta_girada := false        ## La primera vez que lleva el arma experimental, gira sola
var _girando := false
var arma := 0                       ## 0 = bola de nieve, 1 = balón, 2 = desatascador, 3 = tupper, 4 = radiocasete, 5 = gallina, 6 = bazuca de vacas, 7 = muñeco del abuelo, 8 = churrera, 9 = Pupamatic, 10 = arma experimental
var modos := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]                 ## Disparo elegido en cada arma
var vivo := true

var camara: Camera3D
var _vista: VistaArma
var _espera := 0.0
var _pelota_en := -1.0
var _tragos := 0
var _suena_chorro := 0.0
var _lanza_meada := false
var _coyote := 0.0
var _quiere_saltar := 0.0
var _temblor := 0.0
var _paso := 0.0


func _ready() -> void:
	collision_layer = 2
	add_to_group("jugador")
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
	_vista.paso_ruleta.connect(func() -> void: Sonidos.tocar("ruleta"))
	_vista.ruleta_parada.connect(_al_parar_ruleta)
	_vista.cargado.connect(func() -> void: Sonidos.tocar("encajar"))
	_vista.prendida.connect(func() -> void: Sonidos.tocar("prender"))


## Cambia de niño: las mismas armas, con las manos del otro.
func cambiar_de_ropa() -> void:
	_vista.vestir()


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
	elif evento.is_action_pressed("arma_3"):
		elegir_arma(2)
	elif evento.is_action_pressed("arma_4"):
		elegir_arma(3)
	elif evento.is_action_pressed("arma_5"):
		elegir_arma(4)
	elif evento.is_action_pressed("arma_6"):
		elegir_arma(5)
	elif evento.is_action_pressed("arma_7"):
		elegir_arma(6)
	elif evento.is_action_pressed("arma_8"):
		elegir_arma(7)
	elif evento.is_action_pressed("arma_9"):
		elegir_arma(8)
	elif evento.is_action_pressed("arma_10"):
		elegir_arma(9)
	elif evento.is_action_pressed("arma_11"):
		elegir_arma(10)
	elif evento.is_action_pressed("arma_anterior"):
		_siguiente_arma(-1)
	elif evento.is_action_pressed("arma_siguiente"):
		_siguiente_arma(1)
	elif evento.is_action_pressed("alternar_disparo"):
		alternar_disparo()


func girar(horizontal: float, vertical: float) -> void:
	rotation.y += horizontal
	camara.rotation.x = clampf(camara.rotation.x + vertical, -1.5, 1.5)


func tiene_arma(cual: int) -> bool:
	return cual == 0 or (cual == 1 and tiene_balon) or (cual == 2 and tiene_desatascador) or (cual == 3 and tiene_tupper) or (cual == 4 and tiene_radio) or (cual == 5 and tiene_gallina) or (cual == 6 and tiene_bazuca) or (cual == 7 and tiene_muneco) or (cual == 8 and tiene_churrera) or (cual == 9 and tiene_dardos) or (cual == 10 and tiene_prototipo)


## Lo que le queda al arma que lleva. La bola de nieve no se acaba.
func balas() -> int:
	return [0, municion, desatascadores, croquetas, pilas, huevos, vacas, munecos, masa, dardos, cargas][arma]


## La rueda salta las que todavía no tiene.
func _siguiente_arma(paso: int) -> void:
	var cual := posmod(arma + paso, MODOS.size())
	while not tiene_arma(cual):
		cual = posmod(cual + paso, MODOS.size())
	elegir_arma(cual)


func elegir_arma(cual: int) -> void:
	if cual == arma or not tiene_arma(cual):
		return
	_dejar_morreo()
	arma = cual
	_pelota_en = -1.0
	_espera = maxf(_espera, 0.2)
	_vista.cambiar(arma)
	_girando = false
	if arma == 10 and not _ruleta_girada:
		_girar_ruleta()
	cambio.emit()


## Cambia entre el disparo normal y el secundario del arma que se lleva.
func alternar_disparo() -> void:
	if _pelota_en >= 0.0:
		return                      # con la bola en el aire no se cambia de idea
	_dejar_morreo()
	if MODOS[arma].size() < 2:
		Sonidos.tocar("sin_balas")
		return
	if arma == 10:
		if not _girando:
			_girar_ruleta()
			cambio.emit()
		return
	modos[arma] = (modos[arma] + 1) % MODOS[arma].size()
	if arma == 0:
		_espera = maxf(_espera, _vista.mojar(modos[0] == 1))
	elif arma == 1:
		_espera = maxf(_espera, _vista.girar_balon(modos[1] == 1))
	elif arma == 2:
		_espera = maxf(_espera, _vista.tumbar_tubos(modos[2] == 1))
	elif arma == 4:
		_espera = maxf(_espera, _vista.cambiar_radio(modos[4] == 1))
		Sonidos.tocar("tecla")
	elif arma == 5:
		_espera = maxf(_espera, ManoGallina.ACERCAR)
		Sonidos.tocar("cloqueo")
	elif arma == 6:
		_espera = maxf(_espera, _vista.cambiar_vaca(modos[6] == 1))
		Sonidos.tocar_luego("mugido", 0.2, Vector3.INF)
	elif arma == 7:
		_espera = maxf(_espera, _vista.cambiar_muneco(modos[7] == 1))
		Sonidos.tocar_luego("pedito", 0.35, Vector3.INF)
	elif arma == 8:
		_espera = maxf(_espera, _vista.cambiar_masa(modos[8] == 1))
		Sonidos.tocar_luego("llenar", 0.15, Vector3.INF)
	elif arma == 9:
		_espera = maxf(_espera, _vista.cambiar_dardos(modos[9] == 1))
		Sonidos.tocar_luego("cargar_dardos", 0.2, Vector3.INF)
	else:
		_espera = maxf(_espera, _vista.cambiar_croqueta(modos[3] == 1))
		Sonidos.tocar_luego("hurgar", 0.13, Vector3.INF)
	modo_cambiado.emit(MODOS[arma][modos[arma]])
	cambio.emit()


func coger_balones(cuantos: int) -> void:
	var estrena := not tiene_balon
	tiene_balon = true
	municion += cuantos
	if estrena or arma == 0:
		elegir_arma(1)              # si va con otra en la mano, no se la quita
	cambio.emit()


func coger_desatascadores(cuantos: int) -> void:
	tiene_desatascador = true
	desatascadores += cuantos
	elegir_arma(2)
	cambio.emit()


func coger_croquetas(cuantas: int) -> void:
	tiene_tupper = true
	croquetas += cuantas
	elegir_arma(3)
	cambio.emit()


func coger_radio(cuantas: int) -> void:
	tiene_radio = true
	pilas += cuantas
	elegir_arma(4)
	cambio.emit()


func coger_gallina(cuantos: int) -> void:
	tiene_gallina = true
	huevos += cuantos
	elegir_arma(5)
	cambio.emit()


func coger_bazuca(cuantas: int) -> void:
	tiene_bazuca = true
	vacas += cuantas
	elegir_arma(6)
	cambio.emit()


func coger_munecos(cuantas: int) -> void:
	tiene_muneco = true
	munecos += cuantas
	elegir_arma(7)
	cambio.emit()


func coger_churrera(cuanta: int) -> void:
	tiene_churrera = true
	masa += cuanta
	elegir_arma(8)
	cambio.emit()


func coger_dardos(cuantos: int) -> void:
	tiene_dardos = true
	dardos += cuantos
	elegir_arma(9)
	cambio.emit()


func coger_prototipo(cuantas: int) -> void:
	tiene_prototipo = true
	cargas += cuantas
	elegir_arma(10)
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
			var fino := camara.fov / VISION if _por_la_cola() else 1.0
			girar(-mirar.x * GIRO_MANDO * fino * delta, mirar.y * GIRO_MANDO * 0.7 * fino * delta)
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
	if _cargando_morreo:
		_cargar_morreo()
	elif vivo and Input.is_action_pressed("disparar") and _espera <= 0.0:
		_disparar()
	if _pelota_en >= 0.0:
		_pelota_en -= delta
		if _pelota_en < 0.0:
			_soltar_pelota()
	_suena_chorro -= delta
	Sonidos.chorro_chocolate(_suena_chorro > 0.0)
	_animar(delta, entrada, corre, apunta)


func _disparar() -> void:
	if arma == 0:
		_lanza_meada = modos[0] == 1
		_espera = maxf(CADENCIA_PELOTA, _vista.tiempo_lanzamiento())
		_vista.lanzar()
		_pelota_en = _vista.tiempo_suelta()     # sale en el latigazo del brazo
		disparo.emit()
	elif arma == 2 and desatascadores > 0:
		if modos[2] == 1:
			_cargando_morreo = true     # sale al soltar el botón
			_vista.cargar_tubos()
			_silbido = Sonidos.seguir("gas", camara)
			return
		_espera = CADENCIA_DESATASCADOR
		_pelota_en = 0.0
		disparo.emit()
	elif arma == 3 and croquetas > 0:
		_espera = CADENCIA_ARDIENDO if modos[3] == 1 else CADENCIA_CROQUETAS
		_pelota_en = _vista.lanzar_croquetas()
		disparo.emit()
	elif arma == 4 and pilas > 0:
		_espera = CADENCIA_VERBENA if modos[4] == 1 else CADENCIA_PASODOBLE
		_pelota_en = _vista.poner_musica()
		Sonidos.tocar("tecla")
		disparo.emit()
	elif arma == 5 and huevos > 0:
		_espera = CADENCIA_PUNTERIA if modos[5] == 1 else CADENCIA_HUEVO
		_pelota_en = _vista.poner_huevo()
		disparo.emit()
	elif arma == 6 and vacas > 0:
		_espera = CADENCIA_DE_CULO if modos[6] == 1 else CADENCIA_MISIL
		_pelota_en = _vista.disparar_vaca()
		disparo.emit()
	elif arma == 7 and munecos > 0:
		_espera = CADENCIA_ABUELO if modos[7] == 1 else CADENCIA_MUNECO
		_pelota_en = _vista.lanzar_muneco()
		disparo.emit()
	elif arma == 8 and masa > 0:
		_espera = CADENCIA_CHOCOLATE if modos[8] == 1 else CADENCIA_CHURROS
		_pelota_en = _vista.churrear()
		disparo.emit()
	elif arma == 9 and dardos >= (GASTA_SUPOSITORIO if modos[9] == 1 else 1):
		_espera = CADENCIA_SUPOSITORIO if modos[9] == 1 else CADENCIA_DARDOS
		_pelota_en = _vista.soltar_dardo()
		disparo.emit()
	elif arma == 10 and cargas >= (1 if modos[10] == 0 else GASTA_RAYO):
		if _girando:
			return                      # hasta que no se pare la ruleta, no dispara
		_espera = CADENCIA_RATAS if modos[10] == 0 else CADENCIA_EXPERIMENTO
		_experimentar()
		disparo.emit()
	elif arma == 1 and municion > 0:
		_espera = CADENCIA_LOCO if modos[1] == 1 else CADENCIA_BALON
		_pelota_en = _vista.patear()
		disparo.emit()
	else:
		_espera = 0.3
		Sonidos.tocar("sin_balas")
		elegir_arma(0)


func _chutar() -> void:
	var b := Balon.new()
	b.loco = modos[1] == 1
	b.dueno = self
	get_parent().add_child(b)
	var frente := -camara.global_basis.z
	b.global_position = camara.global_position + frente * 0.5
	b.dibujar_desde(camara.global_transform * _vista.origen_pelota(camara.fov))
	b.linear_velocity = frente * (Balon.VELOCIDAD_LOCO if b.loco else Balon.VELOCIDAD) + Vector3.UP * (0.0 if b.loco else 0.6)
	b.angular_velocity = camara.global_basis.x * -18.0
	_temblor = maxf(_temblor, 0.6 if b.loco else 0.25)
	Sonidos.tocar("chut_fuerte" if b.loco else "chut")
	if not municion_infinita:
		municion -= 1
	cambio.emit()


## Mientras se mantiene el botón, coge presión; al soltarlo, salen con la que haya.
func _cargar_morreo() -> void:
	var fuerza: float = _vista.presion_tubos()
	cargando.emit(fuerza)
	if not vivo:
		_dejar_morreo()
	elif not Input.is_action_pressed("disparar"):
		_desatascar(fuerza)
		_dejar_morreo()
		_espera = CADENCIA_MORREO
		disparo.emit()


func _dejar_morreo() -> void:
	if not _cargando_morreo:
		return
	_cargando_morreo = false
	_vista.descargar_tubos()
	cargando.emit(0.0)
	if is_instance_valid(_silbido):
		_silbido.queue_free()


## El normal suelta uno. El Morreo, hasta tres en abanico, y el del centro va a la cruceta.
## `fuerza`, de 0 a 1, es lo cargado que va el Morreo: más rápido, más lejos y más daño.
func _desatascar(fuerza := 1.0) -> void:
	var morreo: bool = modos[2] == 1
	var salen := mini(3, desatascadores) if morreo else 1
	for i in salen:
		var d := Desatascador.new()
		d.morreo = morreo
		d.fuerza = fuerza
		get_parent().add_child(d)
		# El arma tumbada los lleva de izquierda a derecha; con uno o dos, siempre va el del centro
		var lado: float = 0.0
		if morreo:
			lado = [0.0, -1.0, 1.0][i]
		var frente := -camara.global_basis.z.rotated(camara.global_basis.y, deg_to_rad(-ABANICO * lado))
		d.global_position = camara.global_position      # desde los ojos: así no se cuela por lo que está pegado
		d.velocidad = frente * Desatascador.VELOCIDAD + Vector3.UP * 0.4
		if morreo:
			d.velocidad = frente * lerpf(MORREO_VUELA[0], MORREO_VUELA[1], fuerza) + Vector3.UP * 0.4
			d.cae = lerpf(MORREO_CAE[0], MORREO_CAE[1], fuerza)
		d.apuntar()
		d.dibujar_desde(camara.global_transform * _vista.origen_pelota(camara.fov, 1 + int(lado) if morreo else 0))
	_vista.salen_desatascadores(salen)
	_temblor = maxf(_temblor, 0.3 + 0.5 * fuerza if morreo else 0.2)
	Sonidos.tocar("tapon_fuerte" if morreo and fuerza > 0.35 else "tapon")
	if not municion_infinita:
		desatascadores -= salen
	cambio.emit()


## Un puñado abierto, con una siempre a la cruceta, o una sola ardiendo por el aire.
func _soltar_croquetas() -> void:
	var ardiendo: bool = modos[3] == 1
	var tanda := {}
	var mano := camara.global_transform * _vista.origen_pelota(camara.fov)
	for i in (1 if ardiendo else Croqueta.PUNADO):
		var c := Croqueta.new()
		c.ardiendo = ardiendo
		c.dueno = self
		c.tanda = tanda
		get_parent().add_child(c)
		var frente := -camara.global_basis.z
		if i > 0:
			var a := TAU * (i + randf_range(-0.3, 0.3)) / (Croqueta.PUNADO - 1)
			var abre := deg_to_rad(Croqueta.ABIERTO) * randf_range(0.45, 1.0)
			frente = (frente + (camara.global_basis.x * cos(a) + camara.global_basis.y * sin(a) * 0.7) * tan(abre)).normalized()
		c.global_position = camara.global_position
		c.velocidad = frente * Croqueta.VELOCIDAD_ARDIENDO + Vector3.UP * 2.2 if ardiendo else frente * Croqueta.VELOCIDAD * randf_range(0.88, 1.08) + Vector3.UP * 0.6
		c.dibujar_desde(mano)
	_temblor = maxf(_temblor, 0.2)
	Sonidos.tocar("lanzar_ardiendo" if ardiendo else "punado")
	if not municion_infinita:
		croquetas -= 1
	if croquetas > 0:
		Sonidos.tocar_luego("hurgar", 0.22, Vector3.INF)
	cambio.emit()


## El Pasodoble hace bailar a los de delante. La Verbena deja el radiocasete en el suelo.
func _poner_musica() -> void:
	var frente := -camara.global_basis.z
	if modos[4] == 1:
		Radiocasete.plantar(get_parent(), camara.global_position, frente)
	else:
		Radiocasete.apagar_verbenas(self)
		Sonidos.pasodoble(Radiocasete.BAILE)
		OndaMusica.chorro(get_parent(), camara.global_transform * _vista.origen_pelota(camara.fov), frente)
		Radiocasete.pasodoble(get_parent(), camara.global_position, frente)
	_temblor = maxf(_temblor, 0.2)
	if not municion_infinita:
		pilas -= 1
	cambio.emit()


## Un huevo por el culo de la gallina. Mirando por la cola sale mucho más rápido y pega más.
func _poner_huevo() -> void:
	var h := Huevo.new()
	h.punteria = modos[5] == 1
	get_parent().add_child(h)
	h.global_position = camara.global_position
	h.velocidad = -camara.global_basis.z * (Huevo.RAPIDO_PUNTERIA if h.punteria else Huevo.RAPIDO)
	h.apuntar()
	h.dibujar_desde(camara.global_transform * _vista.origen_pelota(camara.fov))
	_temblor = maxf(_temblor, 0.45 if h.punteria else 0.2)
	Sonidos.tocar("poner_fuerte" if h.punteria else "poner")
	Sonidos.tocar_luego("grito_gallina" if h.punteria else "cloqueo", 0.12, Vector3.INF)
	if not municion_infinita:
		huevos -= 1
	cambio.emit()


## Bazucazo: la vaca misil sale de cabeza y explota; la otra sale de culo.
func _soltar_vaca() -> void:
	var frente := -camara.global_basis.z
	var boca := camara.global_transform * _vista.origen_pelota(camara.fov)
	if modos[6] == 1:
		var v := VacaVolando.new()
		get_parent().add_child(v)
		v.global_position = camara.global_position
		v.rotation.y = rotation.y
		v.velocidad = frente * VacaVolando.VELOCIDAD + Vector3.UP * 1.2
		v.dibujar_desde(boca)
		Sonidos.tocar_luego("mugido", 0.1, Vector3.INF)
	else:
		var m := VacaMisil.new()
		m.dueno = self
		get_parent().add_child(m)
		m.global_position = camara.global_position
		m.soltar(frente)
		m.dibujar_desde(boca)
	Polvareda.soltar(get_parent(), boca + frente * 0.35, ["f4efe4", "cfc6b8", "ffd27a"], 9, 0.11, frente * 1.4, 0.4)
	Sonidos.tocar("bazucazo")
	_temblor = maxf(_temblor, 0.6)
	velocity -= Vector3(frente.x, 0, frente.z) * 3.5
	if not municion_infinita:
		vacas -= 1
	cambio.emit()


## El muñeco bota y revienta al rato; el abuelo se queda sentado donde caiga.
func _soltar_muneco() -> void:
	var frente := -camara.global_basis.z
	var mano := camara.global_transform * _vista.origen_pelota(camara.fov)
	if modos[7] == 1:
		var c := AbueloSiesta.new()
		c.dueno = self
		get_parent().add_child(c)
		c.global_position = camara.global_position
		c.velocidad = frente * AbueloSiesta.RAPIDO + Vector3.UP * 1.2
		c.apuntar()
		c.dibujar_desde(mano)
	else:
		var l := MunecoAbuelo.new()
		l.dueno = self
		get_parent().add_child(l)
		l.global_position = camara.global_position
		l.velocidad = frente * MunecoAbuelo.VELOCIDAD + Vector3.UP * MunecoAbuelo.SUBE
		l.dibujar_desde(mano)
	Sonidos.tocar("lanzar")
	if not municion_infinita:
		munecos -= 1
	cambio.emit()


## Un churro de la ráfaga o un trago del chorro. El chorro gasta la mitad por trago.
func _churrear() -> void:
	var frente := -camara.global_basis.z
	var boca := camara.global_transform * _vista.origen_pelota(camara.fov)
	var gasta := 1
	if modos[8] == 1:
		var t := Chocolate.new()
		get_parent().add_child(t)
		t.global_position = camara.global_position + frente * 0.3
		t.velocidad = (frente + camara.global_basis * Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.02) * Chocolate.RAPIDO + Vector3.UP * 1.4
		t.apuntar()
		t.dibujar_desde(boca)
		_suena_chorro = 0.12
		_tragos += 1
		gasta = _tragos % 2
	else:
		var c := Churro.new()
		get_parent().add_child(c)
		var abre := tan(deg_to_rad(ABRE_CHURROS * (0.5 if Input.is_action_pressed("apuntar") else 1.0))) * sqrt(randf())
		var a := randf() * TAU
		c.global_position = camara.global_position
		c.velocidad = (frente + camara.global_basis * Vector3(cos(a), sin(a), 0) * abre).normalized() * Churro.RAPIDO + Vector3.UP * 0.5
		c.apuntar()
		c.dibujar_desde(boca)
		Sonidos.tocar("churro")
		_temblor = maxf(_temblor, 0.22)
	if not municion_infinita:
		masa -= gasta
	cambio.emit()


## Un dardo de la ráfaga, o el supositorio.
func _soltar_dardo() -> void:
	var frente := -camara.global_basis.z
	var boca := camara.global_transform * _vista.origen_pelota(camara.fov)
	var gasta := 1
	if modos[9] == 1:
		var s := Supositorio.new()
		get_parent().add_child(s)
		s.global_position = camara.global_position + frente * 0.2
		s.velocidad = frente * Supositorio.RAPIDO + Vector3.UP * 0.5
		s.apuntar()
		s.dibujar_desde(boca)
		Sonidos.tocar("misil")
		_temblor = maxf(_temblor, 0.5)
		gasta = GASTA_SUPOSITORIO
	else:
		var d := Dardo.new()
		get_parent().add_child(d)
		var abre := tan(deg_to_rad(ABRE_DARDOS * (0.5 if Input.is_action_pressed("apuntar") else 1.0))) * sqrt(randf())
		var a := randf() * TAU
		d.global_position = camara.global_position
		d.velocidad = (frente + camara.global_basis * Vector3(cos(a), sin(a), 0) * abre).normalized() * Dardo.RAPIDO + Vector3.UP * 0.9
		d.apuntar()
		d.dibujar_desde(boca)
		Sonidos.tocar("dardo")
		_temblor = maxf(_temblor, 0.14)
	if not municion_infinita:
		dardos -= gasta
	cambio.emit()


## La ruleta elige el disparo del arma experimental, siempre distinto del que llevaba.
func _girar_ruleta() -> void:
	var otros := range(MODOS[10].size())
	if _ruleta_girada:
		otros.erase(modos[10])
	_ruleta_girada = true
	modos[10] = otros.pick_random()
	_vista.girar_ruleta(modos[10])
	_girando = true
	modo_cambiado.emit("")          # quita el nombre del disparo anterior


func _al_parar_ruleta() -> void:
	_girando = false
	Sonidos.tocar("premio")
	modo_cambiado.emit(MODOS[10][modos[10]])
	cambio.emit()


## Sale lo que ha tocado en la ruleta: ratas, el rayo que encoge o el de los botijos.
func _experimentar() -> void:
	var cual: String = ArmaExperimental.TIPOS[modos[10]]
	var boca := camara.global_transform * _vista.origen_pelota(camara.fov)
	_vista.experimentar()
	if cual == "ratas":
		_soltar_rata(boca)
		Sonidos.tocar("rafaga_ratas")
		_temblor = maxf(_temblor, 0.12)
	else:
		_soltar_rayo(cual, boca)
		Rayo.tenir_aire(get_parent(), Rayo.COLOR[cual])
		Sonidos.tocar("rayo_" + cual)
		_temblor = maxf(_temblor, 0.4)
	if not municion_infinita:
		cargas -= 1 if cual == "ratas" else GASTA_RAYO
	cambio.emit()


## Una por disparo: la ráfaga la hace la cadencia.
func _soltar_rata(boca: Vector3) -> void:
	var r := Rata.new()
	get_parent().add_child(r)
	var frente := -camara.global_basis.z
	frente = (frente + camara.global_basis.x * randf_range(-0.045, 0.045) + camara.global_basis.y * randf_range(-0.02, 0.04)).normalized()
	r.global_position = camara.global_position + frente * 0.35
	r.rotation.y = rotation.y
	r.velocidad = frente * randf_range(21.0, 25.0)
	r.dibujar_desde(boca)


func _soltar_rayo(cual: String, boca: Vector3) -> void:
	var r := Rayo.new()
	r.tipo = cual
	get_parent().add_child(r)
	r.global_position = camara.global_position
	r.velocidad = -camara.global_basis.z * Rayo.RAPIDO
	r.apuntar()
	r.dibujar_desde(boca)


## Con el francotirador siempre mira por la cola, menos cuando corre.
func _por_la_cola() -> bool:
	return arma == 5 and modos[5] == 1 and vivo


func temblar(cuanto: float) -> void:
	_temblor = maxf(_temblor, cuanto)


func _soltar_pelota() -> void:
	if arma == 3:
		_soltar_croquetas()
		return
	if arma == 4:
		_poner_musica()
		return
	if arma == 6:
		_soltar_vaca()
		return
	if arma == 7:
		_soltar_muneco()
		return
	if arma == 8:
		_churrear()
		return
	if arma == 9:
		_soltar_dardo()
		return
	if arma == 5:
		_poner_huevo()
		return
	if arma == 1:
		_chutar()
		return
	if arma == 2:
		_desatascar()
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
	_vista.mirar_por_la_cola(_por_la_cola() and not corre)
	_vista.animar(delta, movimiento, apunta)
	_paso += delta * (7.0 + 3.0 * movimiento)
	_temblor = move_toward(_temblor, 0.0, delta * 2.2)
	var f := _temblor * _temblor * 0.09
	camara.h_offset = randf_range(-f, f)
	camara.v_offset = randf_range(-f, f) - absf(cos(_paso)) * 0.02 * movimiento
	if _vista.por_la_cola() > 0.6:
		camara.h_offset *= camara.fov / VISION
		camara.v_offset *= camara.fov / VISION
		camara.fov = lerpf(camara.fov, VISION_COLA_CERCA if apunta else VISION_COLA, 1.0 - exp(-14.0 * delta))
		return
	camara.fov = lerpf(camara.fov, VISION_APUNTANDO if apunta else (VISION + 6.0 if corre else VISION), 1.0 - exp(-12.0 * delta))
