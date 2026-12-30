class_name CojinPedos
extends Desatascador
## El cojín tirapedos, con un chicle por debajo. Se queda en la pared, el suelo o el techo y salta
## en cuanto pasa un enemigo. Tirado a alguien, se le pega donde le dé: corre a ciegas mientras se
## hincha y luego revienta, también para los que tenga cerca. Vuela y acierta como el desatascador.

const RAPIDO := 21.0
const PESA := 9.0                  ## Se suma a la caída del desatascador
const ARMAR := 0.45                ## Segundos hasta que está listo en la pared
const CERCA := 1.55                ## A esta distancia salta
const APRETAR := 0.32              ## Lo que tarda en reventar cuando salta
const MECHA := 2.0                 ## Lo que tarda pegado a alguien
const MAXIMO := 6                  ## Puestos a la vez; al pasarse, se despega el más viejo

var dueno: Jugador
var _lleva: Node3D                 ## Quien lo tiene pegado
var _normal := Vector3.UP


func _ready() -> void:
	_bola.radius = RADIO
	_dibujo = Fabada.cojin()
	_dibujo.scale = Vector3.ONE * 1.25
	add_child(_dibujo)
	for malla in _dibujo.find_children("*", "MeshInstance3D", true, false):
		malla.add_to_group("clavados")      # ni se tiñe con el enemigo ni para los disparos


func _physics_process(delta: float) -> void:
	_reloj += delta
	match _estado:
		"vuela":
			_dibujo.rotation.z += 15.0 * delta
			velocidad.y -= PESA * delta
			if _reloj > VIDA:
				queue_free()
			else:
				_volar(delta)
		"puesto":
			var respira := 0.12 + 0.06 * sin(_reloj * 3.5)
			Fabada.hinchar(_dibujo, respira + 0.5 * maxf(0.0, 1.0 - _reloj * 5.0), _reloj)
			if _reloj > ARMAR and _pasa_alguien():
				_estado = "salta"
				_reloj = 0.0
				Sonidos.tocar("pedito", global_position, 12.0)
		"salta":
			# Como si se le sentaran encima
			var k := _reloj / APRETAR
			Fabada.hinchar(_dibujo, 1.1 * k * k, _reloj)
			if k < 0.35:
				(_dibujo.get_node("Globo") as Node3D).scale.z = 0.35
			if k >= 1.0:
				_reventar()
		"encima":
			var k := _reloj / MECHA
			Fabada.hinchar(_dibujo, 0.1 + 1.1 * k * k + 0.12 * absf(sin(_reloj * _reloj * 9.0)), _reloj)
			if k >= 1.0:
				_reventar()


func _pasa_alguien() -> bool:
	for p: Node3D in get_tree().get_nodes_in_group("pavos"):
		var pies := p.global_position
		var cuerpo := Geometry3D.get_closest_point_to_segment(global_position, pies + Vector3.UP * 0.3, pies + Vector3.UP * 1.2)
		if cuerpo.distance_to(global_position) - 0.4 > CERCA:
			continue
		var rayo := PhysicsRayQueryParameters3D.create(global_position + _normal * 0.15, cuerpo, 1)
		if get_world_3d().direct_space_state.intersect_ray(rayo).is_empty():
			return true
	return false


func _pegar_a_enemigo(golpe: Dictionary) -> void:
	var rumbo := velocidad.normalized()
	var normal: Vector3 = golpe.normal
	if normal.dot(rumbo) > 0.0:
		normal = -normal
	_poner(golpe.punto, (normal - rumbo * 0.6).normalized())
	reparent((golpe.malla as Node3D).get_parent())
	_encima(golpe.quien)
	_lleva.call("recibir_dano", 0, rumbo * 0.5)
	if _lleva.has_method("cegar"):
		_lleva.call("cegar", MECHA)


func _pegar_a_pared(contra: Node3D, punto: Vector3, normal: Vector3) -> void:
	_poner(punto, normal)
	if contra and contra.has_method("recibir_dano"):
		reparent(contra)
		_encima(contra)
		return
	_estado = "puesto"
	var puestos := get_tree().get_nodes_in_group("cojines")
	if puestos.size() >= MAXIMO:
		(puestos[0] as CojinPedos)._despegar()
	add_to_group("cojines")


func _poner(punto: Vector3, normal: Vector3) -> void:
	_clavarse(punto)
	_normal = normal
	global_position = punto + normal * 0.02
	look_at(global_position - normal, Vector3.UP if absf(normal.y) < 0.99 else Vector3.RIGHT)
	_dibujo.rotation = Vector3(0, 0, randf_range(-0.5, 0.5))


func _encima(quien: Node3D) -> void:
	_estado = "encima"
	_lleva = quien
	Sonidos.seguir("hinchar", self, 16.0)


func _reventar() -> void:
	set_physics_process(false)
	remove_from_group("cojines")
	var mundo: Node = get_tree().current_scene if get_tree().current_scene else get_tree().root
	NubePedo.soltar(mundo, global_position + global_basis.z.normalized() * 0.3, dueno, _lleva if is_instance_valid(_lleva) else null)
	Polvareda.soltar(mundo, global_position, ["d9486a", "a92f50"], 10, 0.06, global_basis.z.normalized() * 4.0, 0.7)
	queue_free()


func _despegar() -> void:
	remove_from_group("cojines")
	Polvareda.soltar(get_parent(), global_position, ["f7a3c8", "d9486a"], 5, 0.08)
	Sonidos.tocar("despegar", global_position, 8.0)
	queue_free()
