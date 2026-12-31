class_name Rayo
extends Desatascador
## El rayo del arma experimental: una bola de luz que tira de un rayo con estela y encoge al que
## toca o lo convierte en botijo. Tiñe el aire de su color al salir. En sus ejes propios apunta a -Z.

const RAPIDO := 62.0
const COLOR := {encoger = Color("ffe51f"), botijo = Color("ff5ad8")}

var tipo := "encoger"              ## Se decide antes de añadirlo a la escena
var _bolas: Node3D
var _estela: EstelaRayo
var _chispas := 0.0


func _ready() -> void:
	_bola.radius = 0.12
	_dibujo = Node3D.new()
	add_child(_dibujo)
	_bolas = Node3D.new()
	_dibujo.add_child(_bolas)
	Gallina._bulto(_bolas, Croqueta.luz(Color.WHITE), Vector3.ONE * 0.11, Vector3.ZERO)
	var halo := Croqueta.luz(Color(COLOR[tipo], 0.45))
	halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	Gallina._bulto(_bolas, halo, Vector3.ONE * 0.2, Vector3.ZERO)
	for i in 5:
		var d := Vector3.UP.rotated(Vector3.BACK, TAU * i / 5.0)
		Radiocasete._palo(_bolas, Croqueta.luz(COLOR[tipo]), d * 0.1, d * 0.33, 0.03)
	for m: MeshInstance3D in _bolas.get_children():
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.add_to_group("clavados")
	var luz := OmniLight3D.new()
	luz.light_color = COLOR[tipo]
	luz.light_energy = 2.5
	luz.omni_range = 5.0
	_dibujo.add_child(luz)


## La muestra que flota en la cápsula del arma cuando toca encoger.
static func flecha(color: Color) -> Node3D:
	var t := Node3D.new()
	Radiocasete._caja(t, Croqueta.luz(color), Vector3(0.13, 0.05, 0.75), Vector3(0, 0, 0.35))
	var punta := PrismMesh.new()
	punta.size = Vector3(0.5, 0.42, 0.05)
	Radiocasete._poner(t, punta, Croqueta.luz(color), Vector3(0, 0, -0.2)).rotation.x = -PI / 2.0
	Radiocasete._caja(t, Croqueta.luz(color.lightened(0.6)), Vector3(0.05, 0.056, 0.7), Vector3(0, 0, 0.33))
	for m: MeshInstance3D in t.get_children():
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.add_to_group("clavados")
	return t


func _physics_process(delta: float) -> void:
	_reloj += delta
	_bolas.rotation.z += 22.0 * delta
	_bolas.scale = Vector3.ONE * (minf(0.12 + _reloj * 6.0, 1.0) + 0.1 * sin(_reloj * 50.0))
	velocidad.y += CAIDA * delta      # va recto
	_chispas -= delta
	if _chispas <= 0.0 and _reloj > 0.05:
		_chispas = 0.02
		Polvareda.soltar(get_parent(), global_position, [COLOR[tipo], "ffffff"], 2, 0.05, Vector3.ZERO, 0.3)
	if _estela:
		_estela.punta = _dibujo.global_position
	if _reloj > VIDA:
		_apagar(global_position)
	else:
		_volar(delta)


## El rayo sale de la boca del arma y la bola va tirando de él.
func dibujar_desde(punto: Vector3) -> void:
	super(punto)
	_estela = EstelaRayo.echar(get_parent(), punto, COLOR[tipo])


func _apagar(donde: Vector3) -> void:
	if _estela:
		_estela.soltar(donde)
	queue_free()


func _pegar_a_enemigo(golpe: Dictionary) -> void:
	var quien: Node3D = golpe.quien
	if quien.has_method("despertar"):
		quien.call("despertar")
	if quien.has_signal("golpeado"):
		quien.emit_signal("golpeado")
	if Experimento.de(quien):
		quien.call("recibir_dano", 1, velocidad.normalized())      # a quien ya lleva uno, lo remata
	else:
		Experimento.poner(quien, tipo)
	_apagar(golpe.punto)


func _pegar_a_pared(contra: Node3D, punto: Vector3, normal: Vector3) -> void:
	Sonidos.tocar("puf", punto)
	Polvareda.soltar(get_parent(), punto + normal * 0.1, [COLOR[tipo], "ffffff"], 9, 0.13)
	if contra and contra.has_method("recibir_dano"):
		contra.call("recibir_dano", 1, velocidad.normalized())
	_apagar(punto)


## Todo se tiñe un momento del color del rayo, menos el arma y el marcador.
static func tenir_aire(padre: Node, color: Color, dura := 0.55) -> void:
	var capa := CanvasLayer.new()
	capa.layer = -1
	padre.add_child(capa)
	var tinte := ColorRect.new()
	tinte.set_anchors_preset(Control.PRESET_FULL_RECT)
	tinte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tinte.color = Color(color, 0.32)
	capa.add_child(tinte)
	var t := tinte.create_tween()
	t.tween_property(tinte, "color:a", 0.0, dura).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(capa.queue_free)
