class_name VistaArma
extends CanvasLayer
## Mano y arma en primera persona. Se dibujan en un SubViewport con su propio mundo,
## encima de la escena: nunca atraviesan una pared.
## La manga, la mano y la bola son las del modelo de Paquito, sin modificarlo.

const VISION := 50.0
## Colocación y tamaño de cada arma. Con esto se ajusta el encuadre.
const SITIO_PELOTA := Vector3(-0.02, 0.0, 0.05)
const SITIO_TRABUCO := Vector3(0.05, -0.085, 0.1)
const GROSOR_MANO := 1.22
const GROSOR_BOLA := 1.15
const BAJAR := 0.1                 ## Segundos en esconder el arma vieja
const SUBIR := 0.14                ## Segundos en sacar la nueva

var _personaje: PersonajeInvierno64
var _vm: Node3D
var _mano: Node3D
var _bola: Node3D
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
	_bola = _mano.get_node("Bola")
	for pieza: String in ["Manga", "Punno", "Manopla"]:
		(_mano.get_node(pieza) as Node3D).scale = Vector3.ONE * GROSOR_MANO
	_trabuco = _crear_trabuco()
	_mano.add_child(_trabuco)


func _exit_tree() -> void:
	if is_instance_valid(_personaje):
		_personaje.free()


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
	_estado = "throw"
	_reloj = 0.0


func retroceder() -> void:
	_retroceso = 1.0


func sacudir() -> void:
	_sacudida = 1.0


## `movimiento` es 0 quieto, 1 andando y 1,5 corriendo.
func animar(delta: float, movimiento: float, apunta: bool) -> void:
	_reloj += delta
	if _estado != "throw" or _reloj > PersonajeInvierno64.DURACION.throw:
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
	_trabuco.visible = _visible == 1
	# La mano se vacía justo cuando sale la pelota de verdad.
	var vacia := _estado == "throw" and _reloj > 0.08 and _reloj < 0.28
	_bola.visible = _bola.visible and _visible == 0 and not vacia
	_bola.scale *= GROSOR_BOLA

	_balanceo = lerpf(_balanceo, movimiento, 1.0 - exp(-10.0 * delta))
	_paso += delta * (7.0 + 3.0 * movimiento)
	var sitio := SITIO_TRABUCO if _visible == 1 else SITIO_PELOTA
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
