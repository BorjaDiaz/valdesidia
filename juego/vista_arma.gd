@tool
class_name VistaArma
extends CanvasLayer
## Mano y arma en primera persona. Se dibujan en un SubViewport con su propio mundo,
## encima de la escena: nunca atraviesan una pared.
##
## Para ajustarla a ojo: abre juego/vista_arma.tscn, elige el nodo VistaArma y cambia
## los valores en el Inspector. La mano se mueve en el propio editor (vista 2D).

## La mano está abajo preparando otra bola meada
signal meando
## Ha asomado otro desatascador
signal cargado
signal paso_ruleta
signal ruleta_parada
## Ha encendido otra croqueta
signal prendida

@export_group("Bola sobre la palma")
## Altura del saltito en reposo, en metros.
@export_range(0.0, 0.2, 0.005) var toss_height := 0.055
## Saltitos por segundo. 0 = la bola se queda quieta en la palma.
@export_range(0.0, 3.0, 0.05) var toss_speed := 0.85
## Punto de la palma donde se apoya la bola (X derecha, Y arriba, Z hacia ti).
@export var palm_offset := Vector3(-0.012, 0.012, -0.05)
@export_group("Lanzamiento")
## Cuánto se adelanta la mano en el latigazo, en metros. No cambia la fuerza de la pelota.
@export_range(0.0, 0.4, 0.01) var throw_impulse := 0.16
## Cuánto se va hacia atrás la mano para coger fuerza, en metros.
@export_range(0.0, 0.8, 0.01) var throw_windup := 0.45
## Segundos que dura el lanzamiento entero. La pelota sale casi a la mitad.
@export_range(0.2, 1.0, 0.01) var throw_time := 0.42
## En el editor, lanza cada dos segundos para poder verlo.
@export var preview_throw := false
@export_group("Encuadre de la mano")
@export var hand_position := Vector3(0.235, -0.185, -0.7)
## Inclinación en grados. X levanta los dedos y enseña más la palma.
@export var hand_rotation := Vector3(46.0, 6.0, 2.0)

const VISION := 50.0
const GROSOR_MANO := 1.22
const RADIO_BOLA := 0.092

# Reparto de un saltito, en fracciones del ciclo
const COGE_IMPULSO := 0.42
const SALE := 0.52
const CAE := 0.86
# Lanzamiento por encima del hombro, en fracciones de throw_time
const ARMA := 0.2                 ## La mano sube con la bola
const HOMBRO := 0.42               ## Ya está atrás, fuera de la vista
const SUELTA := 0.52               ## Latigazo: sale la pelota
const CRUZA := 0.66                ## La mano vacía sigue hacia abajo
const ABAJO := 0.77                ## Fuera por debajo; aquí coge otra bola

const BAJAR := 0.1                 ## Segundos en esconder el arma vieja
const SUBIR := 0.14                ## Segundos en sacar la nueva
const MEAR := 0.7                  ## Segundos con la mano fuera de la vista, preparando la bola

var _personaje: PersonajeInvierno64
var _vm: Node3D
var _mano: Node3D
var _palma: ManoPalma
var _bola: MeshInstance3D
var _ciclo := 0.0
var _giro := 0.0
var _altura := 0.0
var _lanzando := -1.0              ## Segundos desde que empezó el lanzamiento, o -1
var _desde := Transform3D.IDENTITY ## Postura de la mano al empezar a lanzar
var _ensayo := 0.0
var _patio: PiernaBalon
var _tubos: LanzaDesatascadores
var _tupper: ManoTupper
var _radio: ManoRadio
var _gallina: ManoGallina
var _bazuca: BazucaVacas
var _muneco: ManoMuneco
var _churrera: Churrera
var _dardos: Lanzadardos
var _prototipo: ArmaExperimental
var _visible := 0                  ## Arma que se está viendo (0 bola, 1 balón, 2 desatascador, 3 tupper, 4 radiocasete, 5 gallina, 6 bazuca de vacas, 7 muñeco del abuelo, 8 churrera, 9 Pupamatic, 10 experimental)
var _pedida := 0
var _meada := false                ## Bola que se está viendo
var _meada_pedida := false
var _abajo := 0.0
var _preparada := true             ## Falsa mientras falte mear la siguiente bola
var _mat_nieve: Material
var _mat_meada: StandardMaterial3D
var _gota: MeshInstance3D
var _bajada := 0.0                 ## 0 = en su sitio, 1 = escondida
var _estado := "idle"
var _reloj := 0.0
var _paso := 0.0
var _balanceo := 0.0
var _retroceso := 0.0
var _sacudida := 0.0


func _ready() -> void:
	layer = 0
	var marco := SubViewportContainer.new()
	marco.stretch = true
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(marco)
	var lienzo := SubViewport.new()
	lienzo.own_world_3d = true
	lienzo.transparent_bg = true
	lienzo.handle_input_locally = false
	lienzo.gui_disable_input = true
	marco.add_child(lienzo)
	var camara := Camera3D.new()
	camara.fov = VISION
	camara.near = 0.02
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_CLEAR_COLOR
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color("c3ccd6")
	ambiente.ambient_light_energy = 0.5
	camara.environment = ambiente
	lienzo.add_child(camara)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-50, -35, 0)
	luz.light_energy = 0.8
	lienzo.add_child(luz)
	_personaje = Pandilla.modelo()
	_vm = _personaje.build_viewmodel()
	var ropa := _ropa(_personaje, _vm)
	for pieza: String in ropa:
		(ropa[pieza] as Material).set_meta("pieza", pieza)      # las copias que hace cada arma heredan la marca
	camara.add_child(_vm)
	_mano = _vm.get_node("Mano")
	for pieza: String in ["Manga", "Punno", "Manopla"]:
		(_mano.get_node(pieza) as Node3D).scale = Vector3.ONE * GROSOR_MANO
	_mano.visible = false
	_patio = PiernaBalon.new()
	_vm.add_child(_patio)
	_patio.construir(ropa.Pierna)
	_tubos = LanzaDesatascadores.new()
	_vm.add_child(_tubos)
	_tubos.construir(_material("Manopla"), _material("Punno"), _material("Manga"))
	_tubos.visible = false
	_tubos.cargado.connect(cargado.emit)
	_tupper = ManoTupper.new()
	_vm.add_child(_tupper)
	_tupper.construir(_material("Manopla"), _material("Punno"), _material("Manga"))
	_tupper.visible = false
	_tupper.prendida.connect(prendida.emit)
	_radio = ManoRadio.new()
	_vm.add_child(_radio)
	_radio.construir(_material("Manopla"), _material("Punno"), _material("Manga"))
	_radio.visible = false
	_gallina = ManoGallina.new()
	_vm.add_child(_gallina)
	_gallina.construir(_material("Manopla"), _material("Punno"), _material("Manga"))
	_gallina.visible = false
	_bazuca = BazucaVacas.new()
	_vm.add_child(_bazuca)
	_bazuca.construir(_material("Manopla"), _material("Punno"), _material("Manga"))
	_bazuca.visible = false
	_muneco = ManoMuneco.new()
	_vm.add_child(_muneco)
	_muneco.construir(_material("Manopla"), _material("Punno"), _material("Manga"))
	_muneco.visible = false
	_churrera = Churrera.new()
	_vm.add_child(_churrera)
	_churrera.construir(_material("Manopla"), _material("Punno"), _material("Manga"))
	_churrera.visible = false
	_dardos = Lanzadardos.new()
	_vm.add_child(_dardos)
	_dardos.construir(_material("Manopla"), _material("Punno"), _material("Manga"))
	_dardos.visible = false
	_prototipo = ArmaExperimental.new()
	_vm.add_child(_prototipo)
	_prototipo.construir(_material("Manopla"), _material("Punno"), _material("Manga"))
	_prototipo.visible = false
	_prototipo.paso.connect(paso_ruleta.emit)
	_prototipo.elegido.connect(ruleta_parada.emit)
	# La mano de la pelota va aparte: palma arriba y bola suelta encima.
	_palma = ManoPalma.new()
	_vm.add_child(_palma)
	_palma.construir(_material("Manopla"), _material("Punno"), _material("Manga"))
	_bola = MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = RADIO_BOLA
	esfera.height = RADIO_BOLA * 2.0
	esfera.radial_segments = 12
	esfera.rings = 7
	_bola.mesh = esfera
	_mat_nieve = _material("Bola")
	_mat_meada = _mat_nieve.duplicate()
	_mat_meada.albedo_color = Color(1.0, 0.88, 0.2)
	_mat_meada.emission_enabled = true
	_mat_meada.emission = Color(0.2, 0.15, 0.0)
	_bola.material_override = _mat_nieve
	_vm.add_child(_bola)
	_gota = MeshInstance3D.new()
	var lagrima := SphereMesh.new()
	lagrima.radius = 0.011
	lagrima.height = 0.032
	lagrima.radial_segments = 6
	lagrima.rings = 3
	_gota.mesh = lagrima
	_gota.material_override = _mat_meada
	_gota.visible = false
	_vm.add_child(_gota)


## Lo que se ve de cada niño en primera persona.
func _ropa(quien: PersonajeInvierno64, vm: Node3D) -> Dictionary:
	var r := {}
	for pieza: String in ["Manopla", "Punno", "Manga"]:
		r[pieza] = ((vm.get_node("Mano/" + pieza) as MeshInstance3D).mesh as ArrayMesh).surface_get_material(0)
	r["Pierna"] = (r.Manga if Pandilla.quien == 0 else quien._mat.pantalon).duplicate()
	return r


## Le pone a todas las armas la ropa de quien juega ahora, sin tocar cómo estaban.
func vestir() -> void:
	var nuevo := Pandilla.modelo()
	var vm := nuevo.build_viewmodel()
	var ropa := _ropa(nuevo, vm)
	for nodo: MeshInstance3D in _vm.find_children("*", "MeshInstance3D", true, false):
		var usados: Array[Material] = [nodo.material_override]
		for i in nodo.mesh.get_surface_count() if nodo.mesh else 0:
			usados.append(nodo.mesh.surface_get_material(i))
			usados.append(nodo.get_surface_override_material(i))
		for m in usados:
			if m and m.has_meta("pieza"):
				var de: StandardMaterial3D = ropa[m.get_meta("pieza")]
				(m as StandardMaterial3D).albedo_texture = de.albedo_texture
				(m as StandardMaterial3D).albedo_color = de.albedo_color
	vm.free()
	_personaje.free()
	_personaje = nuevo
	_bajada = 1.0                      # desaparecen las manos de uno y suben las del otro


func _material(pieza: String) -> Material:
	return ((_mano.get_node(pieza) as MeshInstance3D).mesh as ArrayMesh).surface_get_material(0)


func _notification(que: int) -> void:
	if que == NOTIFICATION_PREDELETE and is_instance_valid(_personaje):
		_personaje.free()


## En el editor se anima sola para poder ajustarla.
func _process(delta: float) -> void:
	if Engine.is_editor_hint() and _vm:
		_ensayo += delta
		if preview_throw and _ensayo > 2.0:
			_ensayo = 0.0
			lanzar()
		animar(delta, 0.0, false)


func cambiar(arma: int) -> void:
	_pedida = arma


## Baja la mano y la saca con la otra bola. Devuelve lo que tarda.
func mojar(si: bool) -> float:
	_meada_pedida = si
	_abajo = 0.0
	return BAJAR + SUBIR + (MEAR if si else 0.05)


func lanzar() -> void:
	_desde = _palma.transform
	_lanzando = 0.0
	_preparada = not _meada
	_abajo = 0.0


## Segundos hasta poder lanzar otra vez.
func tiempo_lanzamiento() -> float:
	return throw_time + (MEAR if _meada else 0.0)


## Segundos entre pulsar y que la pelota salga de la mano.
func tiempo_suelta() -> float:
	return throw_time * SUELTA


## Patada al balón. Devuelve los segundos hasta que sale.
func patear() -> float:
	return _patio.patear()


func girar_balon(si: bool) -> float:
	return _patio.girar(si)


## El Morreo coge presión mientras se mantiene el botón.
func cargar_tubos() -> void:
	_tubos.cargar()


func presion_tubos() -> float:
	return _tubos.presion()


func descargar_tubos() -> void:
	_tubos.descargar()


func salen_desatascadores(cuantos: int) -> void:
	_tubos.salir(cuantos)


func tumbar_tubos(si: bool) -> float:
	return _tubos.tumbar(si)


func quedan_desatascadores(cuantos: int) -> void:
	_tubos.quedan = cuantos


## Tira las croquetas. Devuelve los segundos hasta que salen de la mano.
func lanzar_croquetas() -> float:
	return _tupper.lanzar()


func cambiar_croqueta(si: bool) -> float:
	return _tupper.cambiar(si)


func quedan_croquetas(cuantas: int) -> void:
	_tupper.quedan = cuantas


## Le da al play. Devuelve los segundos hasta que suena.
func poner_musica() -> float:
	return _radio.disparar()


func cambiar_radio(si: bool) -> float:
	return _radio.cambiar(si)


func quedan_pilas(cuantas: int) -> void:
	_radio.quedan = cuantas


## Aprieta la gallina. Devuelve los segundos hasta que sale el huevo.
func poner_huevo() -> float:
	return _gallina.disparar()


## Se lleva la cola al ojo, o la baja.
func mirar_por_la_cola(si: bool) -> void:
	_gallina.punteria(si)


## De 0 a 1, cuánto está mirando por ella.
func por_la_cola() -> float:
	return _gallina.ojo if _visible == 5 else 0.0


func quedan_huevos(cuantos: int) -> void:
	_gallina.quedan = cuantos


## Se esconde la vaca y suena el bazucazo. Devuelve los segundos hasta que sale.
func disparar_vaca() -> float:
	return _bazuca.disparar()


func cambiar_vaca(si: bool) -> float:
	return _bazuca.cambiar(si)


func quedan_vacas(cuantas: int) -> void:
	_bazuca.quedan = cuantas


## Lanza el muñeco o al abuelo. Devuelve los segundos hasta que sale de la mano.
func lanzar_muneco() -> float:
	return _muneco.lanzar()


func cambiar_muneco(si: bool) -> float:
	return _muneco.cambiar(si)


func quedan_munecos(cuantas: int) -> void:
	_muneco.quedan = cuantas


## Un churro o un trago más: sigue girando la manivela. Sale en el acto.
func churrear() -> float:
	return _churrera.dar()


func cambiar_masa(si: bool) -> float:
	return _churrera.cambiar(si)


func queda_masa(cuanta: int) -> void:
	_churrera.quedan = cuanta


## Un dardo más o el supositorio. Sale en el acto.
func soltar_dardo() -> float:
	return _dardos.dar()


func cambiar_dardos(si: bool) -> float:
	return _dardos.cambiar(si)


func quedan_dardos(cuantos: int) -> void:
	_dardos.quedan = cuantos


func experimentar() -> float:
	return _prototipo.disparar()


## Gira la ruleta hasta que salga `cual`. Devuelve lo que tarda.
func girar_ruleta(cual: int) -> float:
	return _prototipo.girar(cual)


func quedan_cargas(cuantas: int) -> void:
	_prototipo.quedan = cuantas


func quedan_balones(si: bool) -> void:
	_patio.quedan = si


func retroceder() -> void:
	_retroceso = 1.0


func sacudir() -> void:
	_sacudida = 1.0


## `movimiento` es 0 quieto, 1 andando y 1,5 corriendo.
func animar(delta: float, movimiento: float, apunta: bool) -> void:
	_reloj += delta
	var nuevo := "aim" if apunta else "idle"
	if nuevo != _estado:
		_estado = nuevo
		_reloj = 0.0
	_personaje.animate_viewmodel(_vm, _reloj, _estado)

	if _visible != _pedida:
		_bajada = minf(_bajada + delta / BAJAR, 1.0)
		if _bajada >= 1.0:
			_visible = _pedida
			_tubos.cancelar()
			_tupper.cancelar()
			_radio.cancelar()
			_gallina.cancelar()
			_bazuca.cancelar()
			_muneco.cancelar()
			_churrera.cancelar()
			_dardos.cancelar()
			if _visible != 10:
				_prototipo.cancelar()      # si la acaba de sacar, la ruleta tiene que seguir
	elif _visible == 0 and _meada != _meada_pedida:
		_bajada = minf(_bajada + delta / BAJAR, 1.0)
		if _bajada >= 1.0:
			if _abajo == 0.0 and _meada_pedida:
				meando.emit()
			_abajo += delta
			if _abajo >= (MEAR if _meada_pedida else 0.05):
				_meada = _meada_pedida
				_bola.material_override = _mat_meada if _meada else _mat_nieve
	else:
		_bajada = maxf(_bajada - delta / SUBIR, 0.0)
	_patio.visible = _visible == 1
	_palma.visible = _visible == 0
	_tubos.visible = _visible == 2
	_tupper.visible = _visible == 3
	_radio.visible = _visible == 4
	_gallina.visible = _visible == 5
	_bazuca.visible = _visible == 6
	_muneco.visible = _visible == 7
	_churrera.visible = _visible == 8
	_dardos.visible = _visible == 9
	_prototipo.visible = _visible == 10
	if _visible == 0:
		_animar_palma(delta, apunta)
		_gotear()
	else:
		_bola.visible = false
		_gota.visible = false
		_lanzando = -1.0
		_ciclo = 0.0
		if _visible == 1:
			_patio.animar(delta)
		elif _visible == 2:
			_tubos.animar(delta)
		elif _visible == 3:
			_tupper.animar(delta)
		elif _visible == 4:
			_radio.animar(delta)
		elif _visible == 5:
			_gallina.animar(delta)
		elif _visible == 6:
			_bazuca.animar(delta)
		elif _visible == 7:
			_muneco.animar(delta)
		elif _visible == 8:
			_churrera.animar(delta)
		elif _visible == 9:
			_dardos.animar(delta)
		else:
			_prototipo.animar(delta)

	_balanceo = lerpf(_balanceo, movimiento, 1.0 - exp(-10.0 * delta))
	_paso += delta * (7.0 + 3.0 * movimiento)
	var sitio := Vector3(sin(_paso) * 0.012, -absf(cos(_paso)) * 0.014, 0) * _balanceo
	sitio *= 1.0 - 0.6 * por_la_cola()
	sitio.y -= 0.42 * _bajada * _bajada
	# Golpe seco: sale de golpe y vuelve frenando.
	_retroceso = move_toward(_retroceso, 0.0, delta * 4.5)
	var r := _retroceso * _retroceso
	sitio += Vector3(0.0, 0.035, 0.13) * r
	_sacudida = move_toward(_sacudida, 0.0, delta * 3.5)
	sitio += Vector3(sin(_reloj * 70.0), cos(_reloj * 57.0), 0) * 0.014 * _sacudida
	_vm.position = sitio
	_vm.rotation = Vector3(0.16 * r - 0.5 * _bajada, 0, sin(_reloj * 63.0) * 0.03 * _sacudida)


## La bola meada gotea: cada poco se descuelga una gota entre los dedos.
func _gotear() -> void:
	var t := fmod(Time.get_ticks_msec() / 1000.0, 0.9) - 0.35
	_gota.visible = _meada and (_lanzando < 0.0) and t > -0.25
	var cae := maxf(t, 0.0)
	_gota.position = _palma.punto(Vector3(-0.1, 0.0, -0.05)) + Vector3.DOWN * (0.02 + 2.2 * cae * cae)
	_gota.scale = Vector3.ONE * clampf((t + 0.25) * 4.0, 0.01, 1.0)


## Reposo ("palm_toss"): apoyo, impulso, salto y caída con un ligero aplastamiento.
func _animar_palma(delta: float, apunta: bool) -> void:
	if _lanzando >= 0.0:
		_lanzando += delta
		# Con la meada, la mano se queda abajo lo que tarda en preparar la siguiente
		if not _preparada and _lanzando >= throw_time * ABAJO:
			if _abajo == 0.0:
				meando.emit()
			_abajo += delta
			_lanzando = throw_time * ABAJO
			_preparada = _abajo >= MEAR
		if _lanzando < throw_time:
			_animar_lanzamiento(_lanzando / throw_time, delta)
			return
		_lanzando = -1.0
		_ciclo = 0.0
	var sube := 0.0                    # desplazamiento vertical de la mano
	var aplasta := 0.0                 # 0 = redonda, 1 = aplastada
	_ciclo = fmod(_ciclo + delta * toss_speed, 1.0)
	var c := _ciclo
	_altura = 0.0
	if apunta or toss_speed <= 0.0:
		_ciclo = 0.0                                      # al apuntar, la sujeta
	elif c < COGE_IMPULSO:
		var k := c / COGE_IMPULSO                         # rebote amortiguado al caer
		aplasta = exp(-7.0 * k) * cos(k * 14.0)
		sube = -0.16 * toss_height * exp(-5.0 * k)
	elif c < SALE:
		var k := (c - COGE_IMPULSO) / (SALE - COGE_IMPULSO)
		sube = -0.3 * toss_height * sin(k * PI) + 0.22 * toss_height * k * k
		aplasta = 0.5 * sin(k * PI)
	elif c < CAE:
		var k := (c - SALE) / (CAE - SALE)
		_altura = 4.0 * toss_height * k * (1.0 - k)       # parábola
		_giro += delta * 5.0
		sube = 0.22 * toss_height * (1.0 - k * 1.6)
		aplasta = -0.35 * sin(k * PI)                     # se estira un pelín en el aire
	else:
		var k := (c - CAE) / (1.0 - CAE)
		sube = lerpf(-0.13, -0.16, k) * toss_height - 0.25 * toss_height * sin(k * PI)
		aplasta = sin(k * PI * 0.5)
	_palma.transform = _reposo()
	_palma.position.y += sube
	if apunta:
		_palma.position += Vector3(-0.02, 0.025, 0.03)
	_palma.doblar(0.0)
	_poner_bola(aplasta)


func _reposo() -> Transform3D:
	return Transform3D(Basis.from_euler(hand_rotation * (PI / 180.0)), hand_position)


## Lanzamiento ("throw") por encima del hombro. La mano sube con la bola y se va atrás por la
## derecha, vuelve en un latigazo ya vacía, cae por debajo y reaparece con otra bola.
func _animar_lanzamiento(t: float, delta: float) -> void:
	var casa := _reposo()
	var arriba := Transform3D(casa.basis.rotated(Vector3.RIGHT, 0.35), casa.origin + Vector3(0.02, 0.17, 0.35 * throw_windup))
	var hombro := Transform3D(casa.basis.rotated(Vector3.RIGHT, 1.1), casa.origin + Vector3(0.2, 0.24, throw_windup))
	# Latigazo: el brazo apunta arriba y a la izquierda, con la palma mirando al frente
	var frente := Vector3(0.0, 0.0, -throw_impulse)
	var golpe := Transform3D(_orientar(Vector3(-0.3, 0.9, -0.3), Vector3(-0.75, -0.1, -0.65)), Vector3(0.21, 0.02, -0.5) + frente)
	var cruza := Transform3D(_orientar(Vector3(-0.5, 0.6, -0.65), Vector3(-0.6, -0.6, -0.4)), Vector3(0.15, -0.09, -0.48) + frente)
	var fuera := Transform3D(_orientar(Vector3(-0.7, 0.2, -0.7), Vector3(-0.4, -0.8, -0.2)), Vector3(0.08, -0.56, -0.5))
	# Reaparece por debajo, ladeada hacia dentro y con la bola nueva
	var recoge := Transform3D(casa.basis.rotated(Vector3.BACK, 0.75), Vector3(casa.origin.x - 0.1, -0.56, casa.origin.z))
	var doblez := 0.0
	var con_bola := true
	if t < ARMA:
		_palma.transform = _desde.interpolate_with(arriba, ease(t / ARMA, 0.6))
	elif t < HOMBRO:
		_palma.transform = arriba.interpolate_with(hombro, ease((t - ARMA) / (HOMBRO - ARMA), 1.6))
	elif t < SUELTA:
		var k := (t - HOMBRO) / (SUELTA - HOMBRO)
		_palma.transform = hombro.interpolate_with(golpe, k)
		doblez = 0.9 * k * k
	elif t < CRUZA:
		var k := (t - SUELTA) / (CRUZA - SUELTA)
		_palma.transform = golpe.interpolate_with(cruza, k * k)
		doblez = lerpf(0.9, 1.15, k)
		con_bola = false
	elif t < ABAJO:
		_palma.transform = cruza.interpolate_with(fuera, (t - CRUZA) / (ABAJO - CRUZA))
		doblez = 1.15
		con_bola = false
	else:
		_palma.transform = recoge.interpolate_with(casa, ease((t - ABAJO) / (1.0 - ABAJO), 0.45))
	_palma.doblar(doblez)
	_altura = move_toward(_altura, 0.0, delta * 1.5)      # si estaba en el aire, la recoge
	_poner_bola(0.0)
	_bola.visible = con_bola


## Base con el brazo hacia `dedos` y la palma mirando hacia `palma`.
func _orientar(dedos: Vector3, palma: Vector3) -> Basis:
	var z := -dedos.normalized()
	var x := palma.cross(z).normalized()
	return Basis(x, z.cross(x), z)


## La bola sigue a la palma, pero salta en vertical y se aplasta siempre por debajo.
func _poner_bola(aplasta: float) -> void:
	var alto := 1.0 - 0.09 * aplasta
	var ancho := 1.0 + 0.045 * aplasta
	_bola.visible = true
	_bola.position = _palma.punto(palm_offset + Vector3.UP * (ManoPalma.ALTURA_PALMA + RADIO_BOLA * alto)) + Vector3.UP * _altura
	_bola.basis = Basis.from_scale(Vector3(ancho, alto, ancho)) * Basis(Vector3(1, 0, 0.3).normalized(), _giro)


## Dónde está la bola respecto a la cámara del jugador, para que la pelota salga de la mano.
## Compensa que la mano se dibuja con otro ángulo de visión.
func origen_pelota(vision_jugador: float, tubo := 0) -> Vector3:
	var p := _bola.position
	if _visible == 1:
		p = PiernaBalon.SITIO
	elif _visible == 2:
		p = _tubos.boca(tubo)
	elif _visible == 3:
		p = _tupper.boca()
	elif _visible == 4:
		p = _radio.boca()
	elif _visible == 5:
		p = _gallina.boca()
	elif _visible == 6:
		p = _bazuca.boca()
	elif _visible == 7:
		p = _muneco.boca()
	elif _visible == 8:
		p = _churrera.boca()
	elif _visible == 9:
		p = _dardos.boca()
	elif _visible == 10:
		p = _prototipo.boca()
	p += _vm.position
	var ajuste := tan(deg_to_rad(vision_jugador) / 2.0) / tan(deg_to_rad(VISION) / 2.0)
	return Vector3(p.x * ajuste, p.y * ajuste, p.z)
