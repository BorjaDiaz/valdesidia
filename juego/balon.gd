class_name Balon
extends RigidBody3D
## Balón duro de patio. Bota por la calle, pica al que le da y se puede volver a recoger.
## Mojado pesa el doble: no bota, va más lento y tumba a un pavo de golpe.

const RADIO := 0.17
const VELOCIDAD := 30.0
const VELOCIDAD_MOJADO := 21.0
const DANO := 2
const DANO_MOJADO := 3
const PICOR := 1.3                 ## Segundos que se pasa el enemigo dando saltos
const BOTES := 5                   ## Botes que todavía hacen daño
const PELIGRO := 7.0               ## Por debajo de esta velocidad ya no duele
const ONDA := 1.9                  ## Mojado: metros a los que empuja a los de al lado
const VIDA := 14.0

static var _dibujo: ImageTexture

var mojado := false                ## Se decide antes de añadirlo a la escena
var dueno: Jugador
var _malla: MeshInstance3D
var _reloj := 0.0
var _antes := Vector3.ZERO
var _botes := 0
var _ultimo_bote := -1.0
var _tocados := {}


func _init() -> void:
	collision_layer = 0
	collision_mask = 1 | 4
	mass = 0.45
	gravity_scale = 1.3
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	physics_material_override = PhysicsMaterial.new()
	var forma := CollisionShape3D.new()
	forma.shape = SphereShape3D.new()
	(forma.shape as SphereShape3D).radius = RADIO
	add_child(forma)
	_malla = MeshInstance3D.new()
	_malla.mesh = esfera(RADIO)
	add_child(_malla)


func _ready() -> void:
	physics_material_override.bounce = 0.05 if mojado else 0.78
	physics_material_override.friction = 0.9 if mojado else 0.4
	angular_damp = 3.0 if mojado else 0.6
	linear_damp = 0.4 if mojado else 0.15
	_malla.material_override = material(mojado)


static func esfera(radio: float) -> SphereMesh:
	var e := SphereMesh.new()
	e.radius = radio
	e.height = radio * 2.0
	e.radial_segments = 14
	e.rings = 8
	return e


static func material(empapado: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _pintar()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.albedo_color = Color("9aa7b8") if empapado else Color("f4f1e8")
	m.roughness = 0.15 if empapado else 0.9
	return m


## Pentágonos negros en las 12 puntas de un icosaedro y costuras entre los hexágonos.
static func _pintar() -> ImageTexture:
	if _dibujo:
		return _dibujo
	var aurea := (1.0 + sqrt(5.0)) / 2.0
	var puntas: Array[Vector3] = []
	for a: float in [-1.0, 1.0]:
		for b: float in [-aurea, aurea]:
			puntas.append_array([Vector3(0, a, b).normalized(), Vector3(a, b, 0).normalized(), Vector3(b, 0, a).normalized()])
	var img := Image.create(128, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 128:
			var fi := PI * (y + 0.5) / 64.0
			var te := TAU * (x + 0.5) / 128.0
			var d := Vector3(sin(te) * sin(fi), cos(fi), cos(te) * sin(fi))
			var cerca: Array[float] = []
			for p in puntas:
				cerca.append(d.dot(p))
			cerca.sort()
			var c := Color.WHITE
			if cerca[11] > 0.93:
				c = Color("1b1b20")
			elif cerca[11] - cerca[10] < 0.028:
				c = Color("9b9a94")
			img.set_pixel(x, y, c)
	_dibujo = ImageTexture.create_from_image(img)
	return _dibujo


func _integrate_forces(fisica: PhysicsDirectBodyState3D) -> void:
	var golpe := _antes
	_antes = fisica.linear_velocity
	if fisica.get_contact_count() == 0 or golpe.length() < 2.0:
		return
	for i in fisica.get_contact_count():
		_chocar.call_deferred(fisica.get_contact_collider_object(i), fisica.get_contact_collider_position(i), fisica.get_contact_local_normal(i), golpe)


func _chocar(contra: Object, punto: Vector3, normal: Vector3, golpe: Vector3) -> void:
	if not is_instance_valid(contra):
		return
	if contra.has_method("recibir_dano"):
		if golpe.length() < PELIGRO or _botes > BOTES or _reloj - _tocados.get(contra, -1.0) < 0.4:
			return
		_tocados[contra] = _reloj
		_pegar(contra, punto, normal, golpe.normalized())
	elif absf(golpe.dot(normal)) > 2.0 and _reloj - _ultimo_bote > 0.08:
		_ultimo_bote = _reloj
		_botes += 1
		if mojado:
			if _botes == 1:
				Sonidos.tocar("plaf", punto)
				_salpicar(punto, normal)
		else:
			Sonidos.tocar("bote", punto, clampf(golpe.length() * 0.4, 2.0, 10.0))


func _pegar(contra: Object, punto: Vector3, normal: Vector3, rumbo: Vector3) -> void:
	Sonidos.tocar("plaf" if mojado else "plas", punto, 14.0)
	contra.call("recibir_dano", DANO_MOJADO if mojado else DANO, rumbo)
	if contra.has_method("escocer"):
		contra.call("escocer", PICOR)
	if not mojado:
		return
	_salpicar(punto, normal)
	for otro: Node3D in get_tree().get_nodes_in_group("pavos"):
		if otro != contra and otro.global_position.distance_to((contra as Node3D).global_position) < ONDA:
			otro.call("recibir_dano", 1, (otro.global_position - global_position + rumbo).normalized())


func _salpicar(punto: Vector3, normal: Vector3) -> void:
	var s := Salpicadura.new()
	get_parent().add_child(s)
	s.reventar(punto, normal, false)


func _physics_process(delta: float) -> void:
	_reloj += delta
	if _reloj > 0.7 and is_instance_valid(dueno) and dueno.vivo and _botes + _tocados.size() > 0 \
			and dueno.global_position.distance_to(global_position) < 1.2:
		dueno.recuperar_balon()
		queue_free()
	elif _reloj > VIDA:
		_malla.scale = Vector3.ONE * maxf(1.0 - (_reloj - VIDA) * 3.0, 0.01)
		if _reloj > VIDA + 0.33:
			queue_free()


## Solo afecta al dibujo: sale del pie y se junta con su trayectoria, que parte de la cruceta.
func dibujar_desde(punto: Vector3) -> void:
	_malla.position = punto - global_position
	create_tween().tween_property(_malla, "position", Vector3.ZERO, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
