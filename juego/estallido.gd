class_name Estallido
extends Node3D
## La croqueta ardiendo revienta: fogonazo, humo y bechamel por las paredes.
## La vaca misil también, con más radio y leche en vez de bechamel.
## Quita más cuanto más cerca, no atraviesa paredes y al que sobrevive le escuece.

const RADIO := 3.0
const DE_LLENO := 1.2              ## Hasta aquí quita 3
const CERCA := 2.1                 ## Hasta aquí quita 2; de ahí a RADIO, 1
const ESCOZOR := 1.6
const VIDA := 0.75
const VIDA_BECHAMEL := 4.0

var vaca := false                  ## Se pone antes de estallar()
var _mas := 1.0
var _reloj := 0.0
var _bolas: Array[MeshInstance3D] = []
var _hacia: Array[Vector3] = []
var _talla: Array[float] = []
var _tipo: Array[int] = []         ## 0 humo, 1 fuego, 2 bechamel
var _manchas: Array[Node3D] = []
var _foco: OmniLight3D


func estallar(punto: Vector3, dueno: Jugador) -> void:
	global_position = punto
	_mas = 1.35 if vaca else 1.0
	Sonidos.tocar("estallido_vaca" if vaca else "estallido", punto, 18.0)
	_dibujar()
	_pringar()
	_danar()
	if dueno and dueno.vivo:
		dueno.temblar(clampf(1.0 - dueno.global_position.distance_to(punto) / 14.0, 0.0, 0.85))


func _danar() -> void:
	var espacio := get_world_3d().direct_space_state
	var bola := SphereShape3D.new()
	bola.radius = RADIO * _mas
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = bola
	q.transform.origin = global_position
	q.collision_mask = 1 | 4
	for r in espacio.intersect_shape(q, 32):
		var quien := r.collider as Node3D
		if quien == null or not quien.has_method("recibir_dano"):
			continue
		var vivo := quien.is_in_group("pavos")
		var pecho := quien.global_position + (Vector3.UP * 0.8 if vivo else Vector3.ZERO)
		var rayo := PhysicsRayQueryParameters3D.create(global_position, pecho, 1)
		rayo.exclude = [r.rid]
		rayo.hit_from_inside = false
		if not espacio.intersect_ray(rayo).is_empty():
			continue
		var pies := quien.global_position
		var lejos := maxf(Geometry3D.get_closest_point_to_segment(global_position, pies + Vector3.UP * 0.4, pies + Vector3.UP * 1.1).distance_to(global_position) - 0.42, 0.0)
		var quita := 3 if lejos < DE_LLENO * _mas else (2 if lejos < CERCA * _mas else 1)
		var rumbo := pecho - global_position
		rumbo.y = 0.0
		quien.call("recibir_dano", quita, rumbo.normalized() * 1.6)
		if vivo and quien.has_method("escocer"):
			quien.call("escocer", ESCOZOR)


func _dibujar() -> void:
	var colores := [Color("5a5450"), Color("f26a1a"), Color("fffdf6") if vaca else Color("f7ecd0")]
	for i in 34:
		var tipo := 0 if i < 8 else (1 if i < 18 else 2)
		var m := MeshInstance3D.new()
		m.mesh = _bolita()
		m.material_override = Croqueta.luz(colores[tipo] if tipo != 1 or i % 2 == 0 else Color("ffd83a"))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		var d := Vector3(randf_range(-1, 1), randf_range(-0.3, 1), randf_range(-1, 1)).normalized()
		_bolas.append(m)
		_tipo.append(tipo)
		_hacia.append(d * _mas * [randf_range(1.8, 3.4), randf_range(3.0, 6.0), randf_range(3.5, 7.0)][tipo])
		_talla.append(_mas * [randf_range(0.4, 0.65), randf_range(0.6, 1.05), randf_range(0.07, 0.15)][tipo])
	_foco = OmniLight3D.new()
	_foco.light_color = Color("ffa040")
	_foco.omni_range = 7.0
	add_child(_foco)
	_mover(0.0)


static var _forma: SphereMesh
static func _bolita() -> SphereMesh:
	if _forma == null:
		_forma = SphereMesh.new()
		_forma.radius = 1.0
		_forma.height = 2.0
		_forma.radial_segments = 8
		_forma.rings = 4
	return _forma


## Manchas de bechamel en lo que haya alrededor y no se mueva.
func _pringar() -> void:
	var espacio := get_world_3d().direct_space_state
	for i in 14:
		var d := Vector3(randf_range(-1, 1), randf_range(-1, 0.8), randf_range(-1, 1)).normalized()
		var r := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + d * 2.4, 1))
		if r.is_empty() or r.normal == Vector3.ZERO or (r.collider as Node).has_method("recibir_dano"):
			continue
		var n: Vector3 = r.normal
		var lado := n.cross(Vector3.RIGHT if absf(n.y) > 0.9 else Vector3.UP).normalized()
		var mancha := Node3D.new()
		add_child(mancha)
		mancha.global_transform = Transform3D(Basis(lado, n, lado.cross(n)), r.position)
		for k in 3:
			var p := MeshInstance3D.new()
			p.mesh = _bolita()
			p.material_override = Croqueta.luz(Color("fffdf6") if vaca else Color("f7ecd0"))
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var t := randf_range(0.09, 0.17) * (1.5 if k == 0 else 0.8)
			p.scale = Vector3(t, 0.02, t * randf_range(0.8, 1.2))
			if k > 0:
				var a := Vector2.from_angle(randf() * TAU) * randf_range(0.1, 0.2)
				p.position = Vector3(a.x, 0, a.y)
			mancha.add_child(p)
		_manchas.append(mancha)


func _process(delta: float) -> void:
	_reloj += delta
	_mover(delta)
	if _reloj > VIDA_BECHAMEL:
		queue_free()


func _mover(delta: float) -> void:
	var k := _reloj / VIDA
	for i in _bolas.size():
		var b := _bolas[i]
		if _tipo[i] == 2:
			_hacia[i].y -= 13.0 * delta
		else:
			_hacia[i] *= exp(-4.0 * delta)
		b.position += _hacia[i] * delta
		var fin: float = [1.0, 0.55, 1.0][_tipo[i]]
		var u := clampf(k / fin, 0.0, 1.0)
		b.visible = u < 1.0 and (_tipo[i] != 0 or k > 0.2)
		# Se hincha de golpe y se consume
		b.scale = Vector3.ONE * maxf(_talla[i] * (minf(0.45 + u * 4.0, 1.0) * (1.0 - u * u) if _tipo[i] != 2 else 1.0 - u * u), 0.005)
	_foco.light_energy = 5.0 * maxf(1.0 - k * 2.5, 0.0)
	var f := clampf((_reloj - VIDA_BECHAMEL * 0.7) / (VIDA_BECHAMEL * 0.3), 0.0, 0.99)
	for m in _manchas:
		m.scale = Vector3.ONE * (1.0 - f)
