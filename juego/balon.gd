class_name Balon
extends RigidBody3D
## Balón duro de patio. Pica al que le da y se puede volver a recoger.
## El normal va directo y golpea a uno solo. El "loco" va rebotando de enemigo en enemigo
## y por las paredes, sin perder velocidad, hasta gastar sus rebotes.

const RADIO := 0.17
const VELOCIDAD := 38.0
const VELOCIDAD_LOCO := 25.0
const DANO := 2
const DANO_LOCO := 1               ## Por golpe: puede dar varias veces
const BOTES_LOCO := 6              ## Rebotes antes de pararse, contando enemigos y paredes
const PAUSA := 0.07                ## Se queda un instante en cada enemigo, para que se vea el golpe
const BUSCA := 11.0                ## Metros a los que busca otro enemigo al rebotar
const PICOR := 1.3                 ## Segundos que se pasa el enemigo dando saltos
const PELIGRO := 7.0               ## Por debajo de esta velocidad ya no duele
const VIDA := 14.0

static var _dibujo: ImageTexture

var loco := false                  ## Se decide antes de añadirlo a la escena
var dueno: Jugador
var _malla: MeshInstance3D
var _reloj := 0.0
var _antes := Vector3.ZERO
var _botes := 0
var _ultimo_bote := -1.0
var _rumbo := Vector3.ZERO         ## El loco va recto: la física no le quita velocidad
var _pausa := 0.0
var _dados := {}                   ## Enemigo -> golpes que le ha dado
var _ultimo: PhysicsBody3D         ## Al último que ha dado
var _gastado := false              ## Ya no hace daño
var _ultimo_rastro := 0.0


func _init() -> void:
	collision_layer = 0
	collision_mask = 1 | 4
	mass = 0.45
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
	physics_material_override.bounce = 1.0 if loco else 0.7
	physics_material_override.friction = 0.0 if loco else 0.4
	gravity_scale = 0.0 if loco else 1.0
	angular_damp = 0.0 if loco else 0.6
	linear_damp = 0.0 if loco else 0.15
	_malla.material_override = material()


static func esfera(radio: float) -> SphereMesh:
	var e := SphereMesh.new()
	e.radius = radio
	e.height = radio * 2.0
	e.radial_segments = 14
	e.rings = 8
	return e


static func material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _pintar()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.albedo_color = Color("f4f1e8")
	m.roughness = 0.9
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
	var suelto := loco and _botes < BOTES_LOCO and not _gastado
	if suelto and _rumbo == Vector3.ZERO:
		_rumbo = fisica.linear_velocity
	var golpe := _rumbo if suelto else _antes
	_antes = fisica.linear_velocity
	if suelto:
		_pausa -= fisica.step
		fisica.linear_velocity = _rumbo if _pausa <= 0.0 else Vector3.ZERO
	if golpe.length() < 2.0:
		return
	for i in fisica.get_contact_count():
		var normal := fisica.get_contact_local_normal(i)
		if golpe.dot(normal) > -1.0 or _reloj - _ultimo_bote < 0.03:
			continue                # sigue rozando lo mismo
		_ultimo_bote = _reloj
		var contra := fisica.get_contact_collider_object(i)
		if suelto:
			_rumbo = _rebotar(contra, normal, golpe) * VELOCIDAD_LOCO
			if is_instance_valid(contra) and contra.has_method("recibir_dano"):
				_pausa = PAUSA
				fisica.linear_velocity = Vector3.ZERO
			else:
				fisica.linear_velocity = _rumbo
		_chocar.call_deferred(contra, fisica.get_contact_collider_position(i), golpe)


## Hacia dónde sale: rebota como en una pared, pero si hay otro enemigo a tiro se va a por él.
func _rebotar(contra: Object, normal: Vector3, golpe: Vector3) -> Vector3:
	var sale := golpe.bounce(normal).normalized()
	var dio_a_alguien := is_instance_valid(contra) and contra.has_method("recibir_dano")
	var mejor := sale
	var cerca := INF
	for otro: Node3D in get_tree().get_nodes_in_group("pavos"):
		var hacia := otro.global_position + Vector3.UP * 0.8 - global_position
		if otro == contra or hacia.length() > BUSCA:
			continue
		# Contra una pared solo se corrige un poco; de un enemigo a otro, lo que haga falta
		if not dio_a_alguien and (hacia.dot(normal) < 0.0 or hacia.normalized().dot(sale) < 0.5):
			continue
		# Primero los que menos golpes llevan; entre ellos, el más cercano
		var orden: float = hacia.length() + BUSCA * _dados.get(otro, 0)
		if orden >= cerca:
			continue
		var rayo := PhysicsRayQueryParameters3D.create(global_position, otro.global_position + Vector3.UP * 0.8, 1)
		if get_world_3d().direct_space_state.intersect_ray(rayo).is_empty():
			cerca = orden
			mejor = hacia.normalized()
	return mejor


func _chocar(contra: Object, punto: Vector3, golpe: Vector3) -> void:
	_botes += 1
	if is_instance_valid(_ultimo):
		remove_collision_exception_with(_ultimo)
	_ultimo = contra as PhysicsBody3D if is_instance_valid(contra) and contra.has_method("recibir_dano") else null
	if loco and _ultimo:
		add_collision_exception_with(_ultimo)      # no se queda pegado al que acaba de dar
	if loco and _botes == BOTES_LOCO:
		_cansar()
	if is_instance_valid(contra) and contra.has_method("recibir_dano"):
		if _gastado or golpe.length() < PELIGRO:
			return
		_dados[contra] = _dados.get(contra, 0) + 1
		_gastado = not loco or _botes >= BOTES_LOCO      # el normal solo da a uno
		Sonidos.tocar("plas", punto, 14.0)
		contra.call("recibir_dano", DANO_LOCO if loco else DANO, golpe.normalized())
		if contra.has_method("escocer"):
			contra.call("escocer", PICOR)
	elif golpe.length() > 2.5:
		Sonidos.tocar("bote", punto, clampf(golpe.length() * 0.4, 2.0, 10.0))


## Se le acaban los rebotes: pasa a ser un balón cualquiera que cae y rueda.
func _cansar() -> void:
	_gastado = true
	gravity_scale = 1.3
	linear_damp = 0.5
	physics_material_override.bounce = 0.55
	physics_material_override.friction = 0.6
	linear_velocity = _rumbo * 0.3 + Vector3.UP * 2.0


## Rastro de copias que se encogen: así se sigue con la vista por dónde rebota.
func _dejar_rastro() -> void:
	var sombra := MeshInstance3D.new()
	sombra.mesh = _malla.mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.95, 0.8, 0.4)
	sombra.material_override = m
	sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(sombra)
	sombra.global_position = _malla.global_position
	sombra.scale = Vector3.ONE * 0.8
	var t := sombra.create_tween()
	t.tween_property(sombra, "scale", Vector3.ONE * 0.05, 0.22)
	t.tween_callback(sombra.queue_free)


func _physics_process(delta: float) -> void:
	_reloj += delta
	if loco and not _gastado:
		if _reloj > 6.0:
			_cansar()               # se ha ido al cielo o no encuentra con qué chocar
		elif _reloj - _ultimo_rastro > 0.03:
			_ultimo_rastro = _reloj
			_dejar_rastro()
	var suelto := _gastado if loco else _botes > 0
	if _reloj > 0.7 and suelto and is_instance_valid(dueno) and dueno.vivo \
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
