class_name Desatascador
extends Node3D
## Desatascador en vuelo. Va recto y muy rápido, y se queda pegado a lo primero que toca.
## El del Morreo (`morreo`) busca la cara: se la tapa al enemigo, que corre a ciegas un rato.
##
## En sus ejes propios la ventosa mira a -Z y el palo sale hacia +Z.

const VELOCIDAD := 42.0
const CAIDA := 3.0                 ## Gravedad suave: casi va en línea recta
const DANO := 1
const DANO_MORREO := 2
const CIEGO := 5.0                 ## Segundos con la cara tapada
const PEGADO := 4.0                ## Segundos que aguanta en una pared o en un cuerpo
const RADIO := 0.09
const VIDA := 3.0

var morreo := false                ## Se decide antes de añadirlo a la escena
var velocidad := Vector3.ZERO
var _dibujo: Node3D
var _estado := "vuela"             ## vuela, pegado o cae
var _reloj := 0.0
var _aguanta := PEGADO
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
	_cono(todo, goma, 0.036, 0.034, 0.05, 0.154)
	_cono(todo, _color(Color("4d0b0b")), 0.112, 0.112, 0.006, -0.001)
	_cono(todo, _color(Color("c99a58")), 0.02, 0.02, 0.33, 0.34)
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
	velocidad.y -= CAIDA * delta
	var paso := velocidad * delta
	var espacio := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _bola
	q.collision_mask = 1 | 4
	q.transform.origin = global_position
	q.motion = paso
	var tramo := espacio.cast_motion(q)
	if tramo[1] >= 1.0:
		global_position += paso
		apuntar()
		return
	q.transform.origin = global_position + paso * tramo[1]
	q.motion = Vector3.ZERO
	q.margin = 0.03
	var toque := espacio.get_rest_info(q)
	if toque.is_empty():
		global_position += paso
		return
	_pegarse(instance_from_id(toque.collider_id) as Node3D, toque.point, toque.normal)


func _pegarse(contra: Node3D, punto: Vector3, normal: Vector3) -> void:
	_estado = "pegado"
	_reloj = 0.0
	var rumbo := velocidad.normalized()
	_dibujo.position = Vector3.ZERO
	Sonidos.tocar("ventosa", punto, 12.0)
	var enemigo := contra != null and contra.is_in_group("pavos")
	if enemigo:
		var cara := _cara(contra) if morreo else null
		if cara:
			_a_la_cara(cara)
		else:
			# Clavado en el cuerpo, siguiendo sus movimientos
			global_position = punto + rumbo * 0.16
			reparent(_buscar(contra, "Cuerpo", contra))
		if morreo:
			contra.call("cegar", CIEGO)
	else:
		global_position = punto + normal * 0.005
		if absf(normal.y) < 0.99:
			look_at(global_position - normal)
		else:
			look_at(global_position - normal, Vector3.RIGHT)
		if contra:
			reparent(contra)
	_temblar()
	if contra and contra.has_method("recibir_dano"):
		contra.call("recibir_dano", DANO_MORREO if morreo else DANO, rumbo)


static func _buscar(quien: Node3D, nombre: String, si_no: Node3D = null) -> Node3D:
	var n := quien.find_child(nombre, true, false) as Node3D
	return n if n else si_no


## La cabeza del enemigo, si todavía tiene la cara libre.
func _cara(quien: Node3D) -> Node3D:
	var cabeza := _buscar(quien, "Cabeza")
	if cabeza == null:
		return null
	for d in cabeza.get_children():
		if d is Desatascador:
			(d as Desatascador)._reloj = 0.0       # ya lleva uno: le dura más
			return null
	return cabeza


func _a_la_cara(cabeza: Node3D) -> void:
	_aguanta = CIEGO
	reparent(cabeza)
	var craneo := cabeza.get_node("Craneo") as MeshInstance3D
	var caja := craneo.transform * craneo.get_aabb()
	# La ventosa muerde hacia dentro para que no se vea la nariz ni el pico
	transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 1.7), Vector3(0, caja.get_center().y, caja.position.z + 0.09))


## El palo vibra al clavarse.
func _temblar() -> void:
	_dibujo.rotation = Vector3.ZERO
	var t := create_tween()
	for i in 6:
		var a := 0.2 * (1.0 - i / 6.0) * (1.0 if i % 2 == 0 else -1.0)
		t.tween_property(_dibujo, "rotation", Vector3(a, a * 0.4, 0), 0.045)
	t.tween_property(_dibujo, "rotation", Vector3.ZERO, 0.05)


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
