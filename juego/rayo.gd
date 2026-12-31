class_name Rayo
extends Desatascador
## El rayo del arma experimental: una flecha enorme de color que encoge al que toca o lo convierte
## en botijo. Tiñe el aire de su color al salir. En sus ejes propios apunta a -Z.

const RAPIDO := 34.0
const COLOR := {encoger = Color("ffe51f"), botijo = Color("ff5ad8")}

var tipo := "encoger"              ## Se decide antes de añadirlo a la escena
var _flecha: Node3D
var _estela := 0.0


func _ready() -> void:
	_bola.radius = 0.12
	_dibujo = Node3D.new()
	add_child(_dibujo)
	_flecha = flecha(COLOR[tipo])
	_dibujo.add_child(_flecha)
	var luz := OmniLight3D.new()
	luz.light_color = COLOR[tipo]
	luz.light_energy = 2.5
	luz.omni_range = 5.0
	_dibujo.add_child(luz)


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
	_flecha.rotation.z += 9.0 * delta
	_flecha.scale = Vector3.ONE * (minf(0.35 + _reloj * 5.0, 1.0) + 0.1 * sin(_reloj * 50.0))
	velocidad.y += CAIDA * delta      # va recto
	_estela -= delta
	if _estela <= 0.0 and _reloj > 0.05:
		_estela = 0.02
		Polvareda.soltar(get_parent(), global_position, [COLOR[tipo], "ffffff"], 2, 0.05, Vector3.ZERO, 0.3)
	if _reloj > VIDA:
		queue_free()
	else:
		_volar(delta)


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
	queue_free()


func _pegar_a_pared(contra: Node3D, punto: Vector3, normal: Vector3) -> void:
	Sonidos.tocar("puf", punto)
	Polvareda.soltar(get_parent(), punto + normal * 0.1, [COLOR[tipo], "ffffff"], 9, 0.13)
	if contra and contra.has_method("recibir_dano"):
		contra.call("recibir_dano", 1, velocidad.normalized())
	queue_free()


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
