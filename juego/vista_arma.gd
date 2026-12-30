@tool
class_name VistaArma
extends CanvasLayer
## Mano y arma en primera persona. Se dibujan en un SubViewport con su propio mundo,
## encima de la escena: nunca atraviesan una pared.
##
## Para ajustarla a ojo: abre juego/vista_arma.tscn, elige el nodo VistaArma y cambia
## los valores en el Inspector. La mano se mueve en el propio editor (vista 2D).

@export_group("Bola sobre la palma")
## Altura del saltito en reposo, en metros.
@export_range(0.0, 0.2, 0.005) var toss_height := 0.055
## Saltitos por segundo. 0 = la bola se queda quieta en la palma.
@export_range(0.0, 3.0, 0.05) var toss_speed := 0.85
## Punto de la palma donde se apoya la bola (X derecha, Y arriba, Z hacia ti).
@export var palm_offset := Vector3(-0.014, 0.0, -0.01)
@export_group("Lanzamiento")
## Cuánto se adelanta la mano al lanzar, en metros. No cambia la fuerza de la pelota.
@export_range(0.0, 0.4, 0.01) var throw_impulse := 0.16
@export_group("Encuadre de la mano")
@export var hand_position := Vector3(0.175, -0.197, -0.64)
## Inclinación en grados. X levanta los dedos y enseña más la palma.
@export var hand_rotation := Vector3(24.0, 14.0, -4.0)

const VISION := 50.0
const SITIO_TRABUCO := Vector3(0.05, -0.085, 0.1)
const GROSOR_MANO := 1.22
const RADIO_BOLA := 0.092

# Reparto de un saltito, en fracciones del ciclo
const COGE_IMPULSO := 0.42
const SALE := 0.52
const CAE := 0.86
# Tiempos del lanzamiento, en segundos. SUELTA coincide con la salida de la pelota en jugador.gd.
const SUELTA := 0.09
const RETROCEDE := 0.18
const FORMA := 0.23
const LISTA := 0.36
const TERMINA := 0.42

const BAJAR := 0.1                 ## Segundos en esconder el arma vieja
const SUBIR := 0.14                ## Segundos en sacar la nueva

var _personaje: PersonajeInvierno64
var _vm: Node3D
var _mano: Node3D
var _palma: ManoPalma
var _bola: MeshInstance3D
var _ciclo := 0.0
var _giro := 0.0
var _altura := 0.0
var _lanzando := -1.0
var _trabuco: Node3D
var _visible := 0                  ## Arma que se está viendo (0 pelota, 1 trabuco)
var _pedida := 0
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
	_personaje = PersonajeInvierno64.new()
	_vm = _personaje.build_viewmodel()
	camara.add_child(_vm)
	_mano = _vm.get_node("Mano")
	for pieza: String in ["Manga", "Punno", "Manopla"]:
		(_mano.get_node(pieza) as Node3D).scale = Vector3.ONE * GROSOR_MANO
	_trabuco = _crear_trabuco()
	_mano.add_child(_trabuco)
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
	_bola.material_override = _material("Bola")
	_vm.add_child(_bola)


func _material(pieza: String) -> Material:
	return ((_mano.get_node(pieza) as MeshInstance3D).mesh as ArrayMesh).surface_get_material(0)


func _notification(que: int) -> void:
	if que == NOTIFICATION_PREDELETE and is_instance_valid(_personaje):
		_personaje.free()


## En el editor se anima sola para poder ajustarla.
func _process(delta: float) -> void:
	if Engine.is_editor_hint() and _vm:
		animar(delta, 0.0, false)


## Trabuco de fiestas: madera gruesa, boca de latón y cintas de colores. Apunta a -Z.
func _crear_trabuco() -> Node3D:
	var raiz := Node3D.new()
	raiz.position = Vector3(-0.01, 0.13, 0.0)
	raiz.rotation = Vector3(0.1, 0.2, 0.0)
	var madera := Color("8a4a22")
	var laton := Color("e0a92e")
	# [radio delantero, radio trasero, largo, z del centro, color]
	for d: Array in [
		[0.062, 0.075, 0.24, 0.1, madera],
		[0.056, 0.062, 0.26, -0.13, madera.lightened(0.12)],
		[0.066, 0.066, 0.035, -0.03, Color("d62822")],
		[0.064, 0.064, 0.035, -0.085, Color("f5b81b")],
		[0.048, 0.052, 0.14, -0.32, Color("4b5563")],
		[0.058, 0.058, 0.03, -0.27, laton],
		[0.125, 0.052, 0.17, -0.46, laton],
		[0.132, 0.132, 0.025, -0.55, laton.lightened(0.25)],
	]:
		var c := CylinderMesh.new()
		c.top_radius = d[0]
		c.bottom_radius = d[1]
		c.height = d[2]
		c.radial_segments = 10
		_pieza(raiz, c, d[4], Vector3(0, 0, d[3]), Vector3(-PI / 2.0, 0, 0))
	var culata := BoxMesh.new()
	culata.size = Vector3(0.085, 0.15, 0.2)
	_pieza(raiz, culata, madera.darkened(0.15), Vector3(0, -0.055, 0.25), Vector3(0.35, 0, 0))
	# Alza trasera y punto de mira
	for lado: float in [-1.0, 1.0]:
		var alza := BoxMesh.new()
		alza.size = Vector3(0.014, 0.035, 0.018)
		_pieza(raiz, alza, Color("2b2f36"), Vector3(lado * 0.02, 0.07, 0.05), Vector3.ZERO)
	var punto := BoxMesh.new()
	punto.size = Vector3(0.016, 0.04, 0.02)
	_pieza(raiz, punto, Color("d62822"), Vector3(0, 0.136, -0.545), Vector3.ZERO)
	raiz.visible = false
	return raiz


func _pieza(padre: Node3D, forma: Mesh, color: Color, donde: Vector3, giro: Vector3) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.albedo_color = color
	var malla := MeshInstance3D.new()
	malla.mesh = forma
	malla.material_override = m
	malla.position = donde
	malla.rotation = giro
	padre.add_child(malla)


func cambiar(arma: int) -> void:
	_pedida = arma


func lanzar() -> void:
	_lanzando = 0.0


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
	else:
		_bajada = maxf(_bajada - delta / SUBIR, 0.0)
	_mano.visible = _visible == 1
	_trabuco.visible = _visible == 1
	(_mano.get_node("Bola") as Node3D).visible = false
	_palma.visible = _visible == 0
	if _visible == 0:
		_animar_palma(delta, apunta)
	else:
		_bola.visible = false
		_lanzando = -1.0
		_ciclo = 0.0

	_balanceo = lerpf(_balanceo, movimiento, 1.0 - exp(-10.0 * delta))
	_paso += delta * (7.0 + 3.0 * movimiento)
	var sitio := SITIO_TRABUCO if _visible == 1 else Vector3.ZERO
	sitio += Vector3(sin(_paso) * 0.012, -absf(cos(_paso)) * 0.014, 0) * _balanceo
	sitio.y -= 0.42 * _bajada * _bajada
	# Golpe seco: sale de golpe y vuelve frenando.
	_retroceso = move_toward(_retroceso, 0.0, delta * 4.5)
	var r := _retroceso * _retroceso
	sitio += Vector3(0.0, 0.035, 0.13) * r
	_sacudida = move_toward(_sacudida, 0.0, delta * 3.5)
	sitio += Vector3(sin(_reloj * 70.0), cos(_reloj * 57.0), 0) * 0.014 * _sacudida
	_vm.position = sitio
	_vm.rotation = Vector3(0.16 * r - 0.5 * _bajada, 0, sin(_reloj * 63.0) * 0.03 * _sacudida)


## Reposo ("palm_toss"): apoyo, impulso, salto y caída con un ligero aplastamiento.
## Lanzamiento ("throw"): empujón, suelta, retroceso corto y vuelta mientras se forma otra bola.
func _animar_palma(delta: float, apunta: bool) -> void:
	var mano := Vector3.ZERO           # desplazamiento de la mano
	var cabeceo := 0.0                 # giro extra de la muñeca
	var aplasta := 0.0                 # 0 = redonda, 1 = aplastada
	var tam := 1.0
	if _lanzando >= 0.0:
		_lanzando += delta
		var t := _lanzando
		_ciclo = 0.0
		_altura = move_toward(_altura, 0.0, delta * 2.0)     # si estaba en el aire, la recoge
		var lejos := Vector3(-0.35, 0.55, -1.0) * throw_impulse
		var atras := Vector3(0.1, -0.35, 0.45) * throw_impulse
		if t < SUELTA:
			var k := t / SUELTA
			mano = lejos * k * k
			cabeceo = -0.5 * k
			aplasta = 0.7 * k
		elif t < RETROCEDE:
			var k := smoothstep(SUELTA, RETROCEDE, t)
			mano = lejos.lerp(atras, k)
			cabeceo = lerpf(-0.5, 0.18, k)
		else:
			var k := smoothstep(RETROCEDE, TERMINA, t)
			mano = atras.lerp(Vector3.ZERO, k)
			cabeceo = lerpf(0.18, 0.0, k)
		if t >= SUELTA:
			var f := clampf((t - FORMA) / (LISTA - FORMA), 0.0, 1.0)
			tam = f * (1.0 + 0.35 * sin(f * PI))             # se pasa un poco y se asienta
		if t >= TERMINA:
			_lanzando = -1.0
	else:
		_ciclo = fmod(_ciclo + delta * toss_speed, 1.0)
		var c := _ciclo
		_altura = 0.0
		if apunta or toss_speed <= 0.0:
			_ciclo = 0.0                                      # al apuntar, la sujeta
		elif c < COGE_IMPULSO:
			var k := c / COGE_IMPULSO                         # rebote amortiguado al caer
			aplasta = exp(-7.0 * k) * cos(k * 14.0)
			mano.y = -0.16 * toss_height * exp(-5.0 * k)
		elif c < SALE:
			var k := (c - COGE_IMPULSO) / (SALE - COGE_IMPULSO)
			mano.y = -0.3 * toss_height * sin(k * PI) + 0.22 * toss_height * k * k
			aplasta = 0.5 * sin(k * PI)
		elif c < CAE:
			var k := (c - SALE) / (CAE - SALE)
			_altura = 4.0 * toss_height * k * (1.0 - k)       # parábola
			_giro += delta * 5.0
			mano.y = 0.22 * toss_height * (1.0 - k * 1.6)
			aplasta = -0.35 * sin(k * PI)                     # se estira un pelín en el aire
		else:
			var k := (c - CAE) / (1.0 - CAE)
			mano.y = lerpf(-0.13, -0.16, k) * toss_height - 0.25 * toss_height * sin(k * PI)
			aplasta = sin(k * PI * 0.5)
	if apunta:
		mano += Vector3(-0.02, 0.025, 0.03)
	_palma.position = hand_position + mano
	_palma.rotation = hand_rotation * (PI / 180.0) + Vector3(cabeceo, 0, 0)
	# La bola sigue a la palma, pero salta en vertical y apoya siempre por debajo.
	var alto := 1.0 - 0.09 * aplasta
	var ancho := 1.0 + 0.045 * aplasta
	var apoyo := _palma.transform * (palm_offset + Vector3.UP * (ManoPalma.ALTURA_PALMA + RADIO_BOLA * alto * tam))
	_bola.visible = tam > 0.02
	_bola.position = apoyo + Vector3.UP * _altura
	_bola.basis = Basis.from_scale(Vector3(ancho, alto, ancho) * maxf(tam, 0.02)) * Basis(Vector3(1, 0, 0.3).normalized(), _giro)


## Dónde está la bola respecto a la cámara del jugador, para que la pelota salga de la mano.
## Compensa que la mano se dibuja con otro ángulo de visión.
func origen_pelota(vision_jugador: float) -> Vector3:
	var p := _bola.position + _vm.position
	var ajuste := tan(deg_to_rad(vision_jugador) / 2.0) / tan(deg_to_rad(VISION) / 2.0)
	return Vector3(p.x * ajuste, p.y * ajuste, p.z)
