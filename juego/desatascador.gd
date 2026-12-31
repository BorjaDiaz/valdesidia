class_name Desatascador
extends Node3D
## Desatascador en vuelo. Va recto y muy rápido, y se queda pegado justo donde da.
## Si da en la cara, se la tapa al enemigo, que corre a ciegas un par de segundos.
## En el gorro, la nuca, las patas o donde sea, solo se queda pegado. El del Morreo pega según lo cargado que vaya.
##
## En sus ejes propios la ventosa mira a -Z y el palo sale hacia +Z.

const VELOCIDAD := 42.0
const CAIDA := 3.0                 ## Gravedad suave: casi va en línea recta
const DANO := 1
const DANO_MORREO := [1, 2, 3]     ## Sin cargar, a medias y a tope
const CIEGO := 2.0                 ## Segundos con la cara tapada
const DE_FRENTE := 0.45            ## Cuánto hay que dar por delante en la cabeza para que sea la cara
const NO_ES_CARA := [&"Gorro", &"Vuelta"]
const PEGADO := 4.0                ## Segundos que aguanta en una pared o en un cuerpo
const RADIO := 0.09
const CUELLO := 0.125              ## Dónde dobla el palo
const MENEO := 0.75                ## Cuánto se va el palo a cada lado al clavarse, en radianes
const MENEO_RITMO := 6.5           ## Vaivenes por segundo
const MENEO_FRENO := 3.2           ## Más alto, se para antes
const VIDA := 3.0

var morreo := false                ## Se decide antes de añadirlo a la escena
var fuerza := 1.0                  ## Lo cargado que iba el Morreo, de 0 a 1
var cae := CAIDA
var velocidad := Vector3.ZERO
var _dibujo: Node3D
var _estado := "vuela"             ## vuela, pegado o cae
var _reloj := 0.0
var _aguanta := PEGADO
var _tapa_cara := false
var _clavado := 0.0                ## Segundos desde que se clavó
var _bola := SphereShape3D.new()


func _ready() -> void:
	_bola.radius = RADIO
	_dibujo = dibujar()
	add_child(_dibujo)


## Dibujo suelto, también para el arma y el campo de pruebas. Mide 0,5 m de largo.
static func dibujar() -> Node3D:
	var todo := Node3D.new()
	var goma := _color(Color("c4201c"))
	# Campana de goma: media esfera, faldón y cuello
	_cono(todo, goma, 0.135, 0.125, 0.035, 0.017)
	_cono(todo, goma, 0.125, 0.085, 0.06, 0.065)
	_cono(todo, goma, 0.085, 0.036, 0.035, 0.112)
	_cono(todo, _color(Color("4d0b0b")), 0.112, 0.112, 0.006, -0.001)
	# El palo va aparte, con el giro en el cuello de la goma, para que pueda menearse
	var palo := Node3D.new()
	palo.name = "Palo"
	palo.position.z = CUELLO
	todo.add_child(palo)
	_cono(palo, goma, 0.037, 0.034, 0.06, 0.149 - CUELLO)
	_cono(palo, _color(Color("c99a58")), 0.02, 0.02, 0.33, 0.34 - CUELLO)
	return todo


static func _cono(padre: Node3D, m: Material, delante: float, detras: float, largo: float, z: float) -> void:
	var c := CylinderMesh.new()
	c.top_radius = detras
	c.bottom_radius = delante
	c.height = largo
	c.radial_segments = 10
	c.rings = 1
	c.material = m
	var malla := MeshInstance3D.new()
	malla.mesh = c
	malla.rotation.x = PI / 2.0
	malla.position.z = z
	malla.add_to_group("clavados")      # para no teñirlo con el enemigo que lo lleve puesto
	padre.add_child(malla)


static func _color(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.albedo_color = c
	return m


## Solo afecta al dibujo: sale de la boca del tubo y se junta enseguida con su trayectoria real.
func dibujar_desde(punto: Vector3) -> void:
	_dibujo.position = to_local(punto)
	create_tween().tween_property(_dibujo, "position", Vector3.ZERO, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


## Se llama con `velocidad` ya puesta.
func apuntar() -> void:
	look_at(global_position + velocidad, Vector3.UP if absf(velocidad.normalized().y) < 0.99 else Vector3.RIGHT)


func _physics_process(delta: float) -> void:
	_reloj += delta
	match _estado:
		"vuela":
			if _reloj > VIDA:
				queue_free()
			else:
				_volar(delta)
		"pegado":
			_clavado += delta
			_menear()
			if _reloj > _aguanta:
				_soltarse()
		"cae":
			velocidad.y -= 14.0 * delta
			global_position += velocidad * delta
			rotate_object_local(Vector3.RIGHT, 7.0 * delta)
			scale = Vector3.ONE * clampf((0.8 - _reloj) * 4.0, 0.01, 1.0)
			if _reloj > 0.8:
				queue_free()


func _volar(delta: float) -> void:
	velocidad.y -= cae * delta
	var paso := velocidad * delta
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _bola
	q.collision_mask = 1
	q.transform.origin = global_position
	q.motion = paso
	var espacio := get_world_3d().direct_space_state
	var tramo := espacio.cast_motion(q)
	var hasta: Vector3 = global_position + paso * tramo[1]
	# Los enemigos se miran sobre el propio modelo, para saber en qué parte da
	var golpe := _enemigo_en(global_position, hasta)
	if not golpe.is_empty():
		_pegar_a_enemigo(golpe)
		return
	if tramo[1] >= 1.0:
		global_position = hasta
		apuntar()
		return
	q.transform.origin = hasta
	q.motion = Vector3.ZERO
	q.margin = 0.03
	var toque := espacio.get_rest_info(q)
	if toque.is_empty():
		global_position = hasta
		return
	_pegar_a_pared(instance_from_id(toque.collider_id) as Node3D, toque.point, toque.normal)


## Primer trozo de enemigo que hay entre dos puntos: {quien, malla, punto, normal}, o vacío.
## Prueba por el centro y, si no da, por el borde de la goma.
func _enemigo_en(desde: Vector3, hasta: Vector3) -> Dictionary:
	var cerca: Array[Node3D] = []
	for p: Node3D in get_tree().get_nodes_in_group("pavos"):
		var centro := p.global_position + Vector3.UP * 0.9
		if Geometry3D.get_closest_point_to_segment(centro, desde, hasta).distance_to(centro) < 1.6:
			cerca.append(p)
	if cerca.is_empty():
		return {}
	for borde: Vector3 in [Vector3.ZERO, Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT]:
		var lado := global_basis.orthonormalized() * borde * RADIO
		var mejor := {}
		var menos := INF
		for p in cerca:
			for malla: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
				if malla.name == &"Sombra" or malla.is_in_group("clavados") or not malla.is_visible_in_tree():
					continue
				var al_mundo := malla.global_transform
				var a_malla := al_mundo.affine_inverse()
				var a := a_malla * (desde + lado)
				var b := a_malla * (hasta + lado)
				if not malla.get_aabb().grow(0.01).intersects_segment(a, b):
					continue
				var t := malla.mesh.generate_triangle_mesh().intersect_segment(a, b)
				if t.is_empty():
					continue
				var punto: Vector3 = al_mundo * t.position
				var lejos := punto.distance_to(desde)
				if lejos < menos:
					menos = lejos
					mejor = {quien = p, malla = malla, punto = punto, normal = (al_mundo.basis * t.normal).normalized()}
		if not mejor.is_empty():
			return mejor
	return {}


func _pegar_a_enemigo(golpe: Dictionary) -> void:
	var rumbo := _clavarse(golpe.punto)
	var quien: Node3D = golpe.quien
	var malla: MeshInstance3D = golpe.malla
	var pieza := malla.get_parent() as Node3D
	var cabeza := _buscar(quien, "Cabeza")
	var en_cara := cabeza != null and cabeza.is_ancestor_of(malla) and _es_cara(cabeza, malla, golpe.punto)
	if en_cara and not _lleva_en_la_cara(cabeza):
		_a_la_cara(cabeza)
	else:
		# La goma se apoya en la superficie, inclinada hacia el lado del que viene
		var normal: Vector3 = golpe.normal
		if normal.dot(rumbo) > 0.0:
			normal = -normal
		var palo := (normal - rumbo * 0.7).normalized()
		global_position = golpe.punto - palo * 0.02
		look_at(global_position - palo, Vector3.UP if absf(palo.y) < 0.99 else Vector3.RIGHT)
		reparent(pieza)
	if en_cara:
		quien.call("cegar", CIEGO)
	quien.call("recibir_dano", _dano(), rumbo)


## La cara es la parte de delante de la cabeza, sin contar el gorro.
static func _es_cara(cabeza: Node3D, malla: MeshInstance3D, punto: Vector3) -> bool:
	if malla.name in NO_ES_CARA:
		return false
	var craneo := cabeza.get_node("Craneo") as MeshInstance3D
	var centro := (craneo.transform * craneo.get_aabb()).get_center()
	var donde := cabeza.to_local(punto) - centro
	if malla.name == &"Rojo" and donde.y > 0.0:
		return false                # la cresta del pavo; el moco sí cuenta
	return -donde.normalized().z > DE_FRENTE


func _pegar_a_pared(contra: Node3D, punto: Vector3, normal: Vector3) -> void:
	var rumbo := _clavarse(punto)
	global_position = punto + normal * 0.005
	look_at(global_position - normal, Vector3.UP if absf(normal.y) < 0.99 else Vector3.RIGHT)
	if contra:
		reparent(contra)
	if contra and contra.has_method("recibir_dano"):
		contra.call("recibir_dano", _dano(), rumbo)


func _dano() -> int:
	return DANO_MORREO[int(fuerza * 2.0)] if morreo else DANO


## Deja de volar y devuelve hacia dónde iba.
func _clavarse(punto: Vector3) -> Vector3:
	_estado = "pegado"
	_reloj = 0.0
	_dibujo.position = Vector3.ZERO
	Sonidos.tocar("ventosa", punto, 12.0)
	return velocidad.normalized()


static func _buscar(quien: Node3D, nombre: String) -> Node3D:
	return quien.find_child(nombre, true, false) as Node3D


## Si ya tiene uno en la cara, le dura más.
func _lleva_en_la_cara(cabeza: Node3D) -> bool:
	for d in cabeza.get_children():
		if d is Desatascador and d._tapa_cara and d._estado == "pegado":
			d._reloj = 0.0
			return true
	return false


func _a_la_cara(cabeza: Node3D) -> void:
	_tapa_cara = true
	_aguanta = CIEGO
	reparent(cabeza)
	var craneo := cabeza.get_node("Craneo") as MeshInstance3D
	var caja := craneo.transform * craneo.get_aabb()
	# La ventosa muerde hacia dentro para que no se vea la nariz ni el pico
	transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 1.7), Vector3(0, caja.get_center().y, caja.position.z + 0.09))


## El palo se va de lado a lado, cada vez menos. La goma casi no se mueve.
func _menear() -> void:
	var fuerza := MENEO * exp(-MENEO_FRENO * _clavado)
	var giro := sin(_clavado * MENEO_RITMO * TAU) * fuerza
	var palo := _dibujo.get_node("Palo") as Node3D
	palo.rotation = Vector3(0.18 * fuerza * sin(_clavado * MENEO_RITMO * 1.3 * TAU), giro, 0)
	_dibujo.rotation.y = giro * 0.12


func _soltarse() -> void:
	_estado = "cae"
	_reloj = 0.0
	Sonidos.tocar("despegar", global_position, 8.0)
	var atras := global_basis.z.normalized()
	reparent(get_tree().current_scene if get_tree().current_scene else get_tree().root)
	velocidad = atras * 1.6 + Vector3.UP * 1.8


## Quita todos los que lleve puestos un enemigo.
static func limpiar(quien: Node) -> void:
	for d in quien.find_children("*", "Node3D", true, false):
		if d is Desatascador:
			d.queue_free()
