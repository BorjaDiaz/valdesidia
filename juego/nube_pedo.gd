class_name NubePedo
extends Node3D
## El pedo del muñeco y del abuelo: un reventón que quita vida al momento y una nube verde que se
## queda. Al que sigue dentro le dan arcadas y le va quitando corazones. Al protagonista no le hace nada.

const GAS := ["9fc23a", "7fa52e", "c3d85a"]
const RADIO := 2.3
const CERCA := 1.0                 ## Hasta aquí el reventón quita 2; de ahí a RADIO, 1
const DE_LLENO := 3                ## Al que lo lleva pegado
const DURA := 2.9
const CADA := 1.1                  ## Segundos entre cada corazón que quita la nube
const ASCO := 2.2

var _reloj := 0.0
var _pedito := 0.55
var _bolas: Array[MeshInstance3D] = []
var _sitio: Array[Vector3] = []
var _talla: Array[float] = []
var _materiales: Array[StandardMaterial3D] = []
var _toca := {}                    ## enemigo -> cuándo le vuelve a doler


## `lleva` es quien lo tenía pegado, si alguien lo tenía.
static func soltar(padre: Node, punto: Vector3, dueno: Jugador, lleva: Node3D = null) -> void:
	var n := NubePedo.new()
	padre.add_child(n)
	n.global_position = punto
	n._dibujar()
	n._reventar(lleva)
	Sonidos.tocar("pedorron", punto, 20.0)
	if dueno and dueno.vivo:
		dueno.temblar(clampf(1.0 - dueno.global_position.distance_to(punto) / 13.0, 0.0, 0.8))


func _dibujar() -> void:
	Polvareda.soltar(get_parent(), global_position, ["d6e86a", "a8c93f", "eef2a4"], 16, 0.42, Vector3.UP * 0.6, 0.45)
	for i in 3:
		var m := Croqueta.luz(Color(NubePedo.GAS[i]))
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = 0.0
		_materiales.append(m)
	for i in 20:
		var b := MeshInstance3D.new()
		b.mesh = Estallido._bolita()
		b.material_override = _materiales[i % 3]
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b)
		_bolas.append(b)
		var a := TAU * i * 0.382
		var lejos := RADIO * 0.72 * sqrt((i + 0.5) / 20.0)
		_sitio.append(Vector3(cos(a) * lejos, randf_range(-0.25, 0.9), sin(a) * lejos))
		_talla.append(randf_range(0.5, 0.85))
	_mover()


func _reventar(lleva: Node3D) -> void:
	for quien in _alcanzados():
		var lejos := _distancia(quien)
		var rumbo := quien.global_position - global_position
		rumbo.y = 0.0
		var quita := DE_LLENO if quien == lleva else (2 if lejos < CERCA else 1)
		_toca[quien] = CADA
		quien.call("recibir_dano", quita, rumbo.normalized() * 1.8)
		if quien.has_method("asquear"):
			quien.call("asquear", ASCO)


## Lo que se puede romper o matar a menos de RADIO y sin una pared por medio.
func _alcanzados(solo_vivos := false) -> Array[Node3D]:
	var salen: Array[Node3D] = []
	var espacio := get_world_3d().direct_space_state
	var bola := SphereShape3D.new()
	bola.radius = RADIO
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = bola
	q.transform.origin = global_position
	q.collision_mask = 4 if solo_vivos else 1 | 4
	for r in espacio.intersect_shape(q, 32):
		var quien := r.collider as Node3D
		if quien == null or not quien.has_method("recibir_dano"):
			continue
		var pecho := quien.global_position + (Vector3.UP * 0.8 if quien.is_in_group("pavos") else Vector3.ZERO)
		var rayo := PhysicsRayQueryParameters3D.create(global_position, pecho, 1)
		rayo.exclude = [r.rid]
		rayo.hit_from_inside = false
		if espacio.intersect_ray(rayo).is_empty():
			salen.append(quien)
	return salen


func _distancia(quien: Node3D) -> float:
	var pies := quien.global_position
	return maxf(Geometry3D.get_closest_point_to_segment(global_position, pies + Vector3.UP * 0.4, pies + Vector3.UP * 1.1).distance_to(global_position) - 0.42, 0.0)


func _physics_process(delta: float) -> void:
	_reloj += delta
	if _reloj >= DURA:
		queue_free()
		return
	_mover()
	_pedito -= delta
	if _pedito <= 0.0 and _reloj < DURA - 0.5:
		_pedito = randf_range(0.35, 0.7)
		Sonidos.tocar("pedito", global_position, 6.0)
	if _reloj > DURA - 0.4:
		return
	for quien in _alcanzados(true):
		if _reloj >= _toca.get(quien, 0.35):
			_toca[quien] = _reloj + CADA
			quien.call("recibir_dano", 1, Vector3.ZERO, "arcada")
			if quien.has_method("asquear"):
				quien.call("asquear", ASCO)


func _mover() -> void:
	var sale := 1.0 - pow(1.0 - clampf(_reloj / 0.4, 0.0, 1.0), 3.0)
	var queda := 1.0 - smoothstep(DURA - 1.1, DURA, _reloj)
	for m in _materiales:
		m.albedo_color.a = 0.42 * minf(_reloj * 8.0, 1.0) * queda
	for i in _bolas.size():
		var mece := Vector3(sin(_reloj * 1.3 + i), 0.5 * sin(_reloj * 1.7 + i * 2.0), cos(_reloj * 1.1 + i * 1.4)) * 0.14
		_bolas[i].position = _sitio[i] * sale + mece * sale + Vector3.UP * _reloj * 0.12
		_bolas[i].scale = Vector3.ONE * _talla[i] * (0.25 + 0.75 * sale) * (1.0 + 0.08 * sin(_reloj * 3.0 + i)) * (0.75 + 0.25 * queda)
