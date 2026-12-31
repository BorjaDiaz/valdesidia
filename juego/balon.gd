class_name Balon
extends RigidBody3D
## Balón duro de patio. Pica al que le da y se puede volver a recoger.
## El normal va directo y golpea a uno solo. El "loco" (pepinazo) sale más fuerte, va recto
## y rebota como en el billar, con el mismo ángulo con el que llega, hasta gastar sus rebotes.

const RADIO := 0.17
const VELOCIDAD := 38.0
const VELOCIDAD_LOCO := 46.0
const DANO := 2
const DANO_LOCO := 1               ## Por golpe: puede dar varias veces
const BOTES_LOCO := 10             ## Rebotes antes de pararse, contando enemigos y paredes
const PAUSA := 0.04                ## Se queda un instante en cada enemigo, para que se vea el golpe
const PICOR := 1.3                 ## Segundos que se pasa el enemigo dando saltos
const PELIGRO := 7.0               ## Por debajo de esta velocidad ya no duele
const VIDA := 14.0

static var _dibujo: ImageTexture

var loco := false                  ## Se decide antes de añadirlo a la escena
var dueno: Jugador
var _malla: MeshInstance3D
var _reloj := 0.0
var _antes: Array[Vector3] = []
var _botes := 0
var _ultimo_bote := -1.0
var _rumbo := Vector3.ZERO         ## El loco va recto: la física no le quita velocidad
var _pausa := 0.0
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
	return Pintura.lisa(_pintar())


## Pentágonos negros en las 12 puntas de un icosaedro y costuras entre los hexágonos.
static func _pintar() -> ImageTexture:
	if _dibujo:
		return _dibujo
	var aurea := (1.0 + sqrt(5.0)) / 2.0
	var puntas: Array[Vector3] = []
	for a: float in [-1.0, 1.0]:
		for b: float in [-aurea, aurea]:
			puntas.append_array([Vector3(0, a, b).normalized(), Vector3(a, b, 0).normalized(), Vector3(b, 0, a).normalized()])
	var azar := RandomNumberGenerator.new()
	azar.seed = 82
	var img := Image.create_empty(256, 128, false, Image.FORMAT_RGB8)
	Pintura.grano(img, azar, 4, 0.03, Color("f7f3e6"))
	for y in 128:
		for x in 256:
			var fi := PI * (y + 0.5) / 128.0
			var te := TAU * (x + 0.5) / 256.0
			var d := Vector3(sin(te) * sin(fi), cos(fi), cos(te) * sin(fi))
			# Las dos puntas más cercanas
			var una := -1.0
			var dos := -1.0
			for p in puntas:
				var k := d.dot(p)
				if k > una:
					dos = una
					una = k
				elif k > dos:
					dos = k
			var c := img.get_pixel(x, y)
			if una > 0.932:
				c = Color("26262d") * (c.r / 0.97)
			elif una > 0.924:
				c = Color("6f6d68")
			elif una - dos < 0.022:
				c = c.darkened(0.42)
			elif una - dos < 0.05:
				c = c.darkened(0.1)
			# Rozado de tierra
			c = c.lerp(Color("9a7a52"), 0.4 * smoothstep(0.55, 0.95, sin(d.x * 5.0 + 1.0) * sin(d.y * 4.0 + 2.0) * sin(d.z * 6.0) + 0.1 * azar.randf()))
			img.set_pixel(x, y, Color(c.r, c.g, c.b))
	img.generate_mipmaps()
	_dibujo = ImageTexture.create_from_image(img)
	return _dibujo


func _integrate_forces(fisica: PhysicsDirectBodyState3D) -> void:
	var suelto := loco and _botes < BOTES_LOCO and not _gastado
	if suelto and _rumbo == Vector3.ZERO:
		_rumbo = fisica.linear_velocity
	# La física frena el balón un paso antes de avisar del choque: cuenta lo más rápido
	# que iba en los tres últimos pasos, o el golpe parecería flojo y no haría daño
	var golpe := _rumbo
	if not suelto:
		golpe = Vector3.ZERO
		for v in _antes:
			if v.length() > golpe.length():
				golpe = v
	_antes.append(fisica.linear_velocity)
	if _antes.size() > 3:
		_antes.pop_front()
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
		_antes.clear()
		var contra := fisica.get_contact_collider_object(i)
		if suelto:
			_rumbo = _rebotar(contra, normal, golpe) * VELOCIDAD_LOCO
			fisica.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 40.0
			if is_instance_valid(contra) and contra.has_method("recibir_dano"):
				_pausa = PAUSA
				fisica.linear_velocity = Vector3.ZERO
			else:
				fisica.linear_velocity = _rumbo
		_chocar.call_deferred(contra, fisica.get_contact_collider_position(i), golpe)


## Mismo ángulo de salida que de entrada, para poder apuntar a banda. Los enemigos cuentan
## como un poste redondo: según de qué lado les dé, sale hacia ese lado, sin irse hacia arriba.
func _rebotar(contra: Object, normal: Vector3, golpe: Vector3) -> Vector3:
	if is_instance_valid(contra) and contra.has_method("recibir_dano"):
		var plana := Vector3(normal.x, 0, normal.z)
		if plana.length() > 0.1:
			normal = plana.normalized()
	return golpe.bounce(normal).normalized()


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
			_sonar_bote(punto, golpe)      # ya no duele, pero se oye que le toca
			return
		_gastado = not loco or _botes >= BOTES_LOCO      # el normal solo da a uno
		Sonidos.tocar("plas_fuerte" if loco else "plas", punto, 26.0)
		if not contra.has_method("escocer"):
			contra.call("recibir_dano", DANO_LOCO if loco else DANO, golpe.normalized())
		else:
			contra.call("recibir_dano", DANO_LOCO if loco else DANO, golpe.normalized(), "dolor_pavo")
			contra.call("escocer", PICOR)
	else:
		_sonar_bote(punto, golpe)


## Cuanto más rápido va, desde más lejos se oye.
func _sonar_bote(punto: Vector3, golpe: Vector3) -> void:
	if golpe.length() > 2.0:
		Sonidos.tocar("bote", punto, clampf(golpe.length() * 0.8, 4.0, 18.0))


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
		if _reloj > 3.0:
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
