class_name Rata
extends Node3D
## Una rata del arma experimental. Sale como una bala, corre a por el enemigo más cercano, le salta
## encima y se engancha: muerde MORDISCOS veces y cada BOCADO_DUELE le quita un corazón. En cada
## enemigo caben CABEN; las demás buscan a otro.
## Cuando se harta, se suelta y se va. Mira a -Z.

const GRIS := Color("7d7480")
const ROSA := Color("f0a0ac")
const CORRE := 7.5
const SALTA := 1.5                 ## Desde esta distancia pega el salto
const VE := 12.0
const VIDA := 4.5                  ## Segundos buscando antes de aburrirse
const MORDISCOS := 3
const BOCADO_DUELE := 3
const CADA := 0.42                 ## Segundos entre mordisco y mordisco
const RADIO := 0.13
const CABEN := 6
const SUELTAS := 26               ## Más que estas a la vez, y la más vieja se aburre

var velocidad := Vector3.ZERO
var _dibujo: Node3D
var _estado := "vuela"             ## vuela, corre, salta, muerde, huye
var _reloj := 0.0
var _vida := 0.0
var _presa: Node3D
var _mordiscos := 0
var _desfase := randf() * 10.0
var _bola := SphereShape3D.new()
static var _molde: PackedScene          ## La rata ya hecha, para copiarla


func _ready() -> void:
	_bola.radius = RADIO
	add_to_group("ratas")
	var libres := get_tree().get_nodes_in_group("ratas").filter(func(r: Rata) -> bool: return r._estado in ["vuela", "corre", "salta"])
	if libres.size() > SUELTAS:
		(libres[0] as Rata)._huir()
	_dibujo = dibujar()
	_dibujo.scale = Vector3.ONE * 1.25
	add_child(_dibujo)


## Salen muchas seguidas: se hace una vez, con cada trozo fundido en una sola malla, y se copia.
static func dibujar() -> Node3D:
	if _molde == null:
		var rata := _hacer()
		rata.name = "Rata"
		for trozo: Node in [rata] + rata.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return not n is MeshInstance3D):
			_fundir(trozo)
		for trozo in rata.find_children("*", "", true, false):
			trozo.owner = rata
		_molde = PackedScene.new()
		_molde.pack(rata)
		rata.free()
	return _molde.instantiate()


static func _fundir(trozo: Node3D) -> void:
	var punta := SurfaceTool.new()
	punta.begin(Mesh.PRIMITIVE_TRIANGLES)
	for m: MeshInstance3D in trozo.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D):
		var datos := m.mesh.surface_get_arrays(0)
		var tonos: Variant = datos[Mesh.ARRAY_COLOR]
		var liso := Color.WHITE
		if m.material_override is StandardMaterial3D:
			liso = (m.material_override as StandardMaterial3D).albedo_color
		var normales := m.basis.inverse().transposed()
		var orden: Variant = datos[Mesh.ARRAY_INDEX]
		if orden == null or orden.is_empty():
			orden = range((datos[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		for i: int in orden:
			punta.set_color(tonos[i] if tonos else liso)
			punta.set_normal((normales * (datos[Mesh.ARRAY_NORMAL][i] as Vector3)).normalized())
			punta.add_vertex(m.transform * (datos[Mesh.ARRAY_VERTEX][i] as Vector3))
		trozo.remove_child(m)
		m.free()
	var pintura := Desatascador._color(Color.WHITE)
	pintura.vertex_color_use_as_albedo = true
	pintura.vertex_color_is_srgb = true
	Radiocasete._poner(trozo, punta.commit(), pintura, Vector3.ZERO).add_to_group("clavados", true)


## Mide unos 45 cm sin la cola. Las patas van en Pata0-3 y la cola en Cola/Cola2/Cola3.
static func _hacer() -> Node3D:
	var t := Node3D.new()
	var pelo := Desatascador._color(GRIS)
	var claro := Desatascador._color(GRIS.lightened(0.18))
	var rosa := Desatascador._color(ROSA)
	var negro := Desatascador._color(Color("1a1418"))
	Gallina._bulto(t, pelo, Vector3(0.088, 0.08, 0.13), Vector3(0, 0, 0.05))
	Gallina._bulto(t, claro, Vector3(0.066, 0.05, 0.11), Vector3(0, -0.035, 0.03))
	var c := Node3D.new()
	c.name = "Cabeza"
	c.position = Vector3(0, 0.025, -0.075)
	t.add_child(c)
	Gallina._bulto(c, pelo, Vector3(0.06, 0.058, 0.07), Vector3(0, 0, -0.02))
	Vaca._prisma(c, GRIS, Vector3(0, -0.006, -0.06), Vector3(0, -0.016, -0.135), 0.043, 0.018, 7)
	Gallina._bulto(c, rosa, Vector3(0.018, 0.016, 0.015), Vector3(0, -0.012, -0.14))
	for lado: float in [-1.0, 1.0]:
		Gallina._bulto(c, pelo, Vector3(0.036, 0.038, 0.012), Vector3(0.05 * lado, 0.055, 0.01))
		Gallina._bulto(c, rosa, Vector3(0.026, 0.028, 0.008), Vector3(0.05 * lado, 0.055, 0.0))
		Gallina._bulto(c, Croqueta.luz(Color.WHITE), Vector3(0.019, 0.021, 0.012), Vector3(0.031 * lado, 0.02, -0.075))
		Gallina._bulto(c, negro, Vector3(0.008, 0.01, 0.007), Vector3(0.03 * lado, 0.018, -0.087))
		Radiocasete._caja(c, Desatascador._color(Color("fff3c8")), Vector3(0.012, 0.03, 0.006), Vector3(0.0075 * lado, -0.043, -0.125))
		for k in 2:
			Radiocasete._palo(c, negro, Vector3(0.014 * lado, -0.014, -0.125), Vector3(0.07 * lado, -0.03 + 0.03 * k, -0.115), 0.003)
	for i in 4:
		var pata := Node3D.new()
		pata.name = "Pata%d" % i
		pata.position = Vector3(0.055 * (1 if i % 2 else -1), -0.045, -0.03 if i < 2 else 0.11)
		t.add_child(pata)
		Radiocasete._palo(pata, rosa, Vector3.ZERO, Vector3(0, -0.048, -0.01), 0.016)
		Gallina._bulto(pata, rosa, Vector3(0.014, 0.008, 0.024), Vector3(0, -0.05, -0.02))
	var nudo: Node3D = t
	for i in 3:
		var tramo := Node3D.new()
		tramo.name = "Cola" if i == 0 else "Cola%d" % (i + 1)
		tramo.position = Vector3(0, 0.0, 0.17) if i == 0 else Vector3(0, 0, 0.085)
		nudo.add_child(tramo)
		Vaca._prisma(tramo, ROSA, Vector3.ZERO, Vector3(0, 0, 0.09), 0.015 - 0.004 * i, 0.011 - 0.004 * i, 6)
		nudo = tramo
	return t


## `ritmo` son las zancadas por segundo.
static func correr(rata: Node3D, t: float, ritmo := 6.0) -> void:
	for i in 4:
		(rata.get_node("Pata%d" % i) as Node3D).rotation.x = 0.95 * sin(t * ritmo * TAU + (0.0 if i in [0, 3] else PI))
	(rata.get_node("Cabeza") as Node3D).rotation = Vector3(0.1 * sin(t * ritmo * TAU), 0, 0)
	_cola(rata, t, 0.35)


static func morder(rata: Node3D, t: float) -> void:
	var tira := absf(sin(t * PI / CADA))
	(rata.get_node("Cabeza") as Node3D).rotation = Vector3(0.45 * tira, 0.35 * sin(t * 26.0), 0.2 * sin(t * 31.0))
	for i in 4:
		(rata.get_node("Pata%d" % i) as Node3D).rotation = Vector3(-1.1 + 0.4 * sin(t * 24.0 + i * 1.7), 0, 0)
	_cola(rata, t * 2.2, 0.7)


static func _cola(rata: Node3D, t: float, cuanto: float) -> void:
	var nudo := rata.get_node("Cola") as Node3D
	for i in 3:
		nudo.rotation = Vector3(0.15 * sin(t * 7.0 - i), cuanto * sin(t * 11.0 - i * 0.9), 0)
		if i < 2:
			nudo = nudo.get_node("Cola%d" % (i + 2))


func dibujar_desde(punto: Vector3) -> void:
	_dibujo.position = to_local(punto)
	_dibujo.scale = Vector3.ONE * 0.45      # sale encajada del cañón y se hincha
	var t := create_tween().set_parallel()
	t.tween_property(_dibujo, "position", Vector3.ZERO, 0.15)
	t.tween_property(_dibujo, "scale", Vector3.ONE * 1.25, 0.15)


func _physics_process(delta: float) -> void:
	_reloj += delta
	_vida += delta
	match _estado:
		"vuela":
			# De morro y girando, con las patas abiertas
			_dibujo.rotation = Vector3(atan2(velocidad.y, Vector2(velocidad.x, velocidad.z).length()), 0, _vida * 17.0 + _desfase)
			correr(_dibujo, _vida, 5.0)
			_mover(delta, true, 5.0 if _vida < 0.6 else 16.0)
		"corre":
			_buscar(delta)
		"salta":
			correr(_dibujo, _vida, 9.0)
			_mover(delta, true)
		"muerde":
			_comer()
		"huye":
			correr(_dibujo, _vida, 8.0)
			_mover(delta, false)
			_dibujo.scale = Vector3.ONE * 1.25 * clampf((1.4 - _reloj) * 3.0, 0.01, 1.0)
			if _reloj > 1.4:
				queue_free()
	if _estado != "muerde" and _estado != "huye" and _vida > VIDA:
		_huir()


## Cae y resbala por paredes. Con `agarra`, si toca a un enemigo se le engancha.
func _mover(delta: float, agarra: bool, cae := 16.0) -> void:
	velocidad.y -= cae * delta
	var paso := velocidad * delta
	if agarra:
		for p: Node3D in get_tree().get_nodes_in_group("pavos"):
			if (p.get_meta("ratas", 0) as int) >= CABEN:
				continue
			var alto := Experimento.alto(p)
			var pies := p.global_position
			var eje := Geometry3D.get_closest_points_between_segments(global_position, global_position + paso, pies + Vector3.UP * alto * 0.2, pies + Vector3.UP * alto * 0.85)
			if eje[0].distance_to(eje[1]) < RADIO + 0.42 * alto / 1.45:
				_engancharse(p, eje[0])
				return
	var espacio := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _bola
	q.collision_mask = 1
	for i in 2:
		q.transform.origin = global_position
		q.motion = paso
		var tramo := espacio.cast_motion(q)
		global_position += paso * tramo[0]
		if tramo[1] >= 1.0:
			break
		q.transform.origin += paso * tramo[1]
		q.motion = Vector3.ZERO
		q.margin = 0.03
		var toque := espacio.get_rest_info(q)
		if toque.is_empty():
			break
		var n: Vector3 = toque.normal
		if n.y > 0.6 and _estado in ["vuela", "salta"]:
			_dibujo.rotation = Vector3.ZERO
			_estado = "corre"
		velocidad = velocidad.slide(n)
		paso = (paso * (1.0 - tramo[0])).slide(n)
	# Si ha quedado metida en algo, la saca: desde dentro ya no choca y se colaría por el suelo
	q.motion = Vector3.ZERO
	q.margin = 0.01
	for i in 2:
		q.transform.origin = global_position
		var dentro := espacio.get_rest_info(q)
		if dentro.is_empty():
			break
		var falta: float = RADIO + 0.006 - (global_position - (dentro.point as Vector3)).dot(dentro.normal)
		if falta <= 0.0:
			break
		global_position += (dentro.normal as Vector3) * falta


func _buscar(delta: float) -> void:
	correr(_dibujo, _vida, 7.0)
	_presa = null
	var cerca := VE
	for p: Node3D in get_tree().get_nodes_in_group("pavos"):
		# Mejor uno que no tenga ya ratas encima
		if (p.get_meta("ratas", 0) as int) >= CABEN:
			continue
		var d := p.global_position.distance_to(global_position) + 2.0 * (p.get_meta("ratas", 0) as int)
		if d < cerca:
			cerca = d
			_presa = p
	var rumbo := -global_basis.z
	if _presa:
		rumbo = _presa.global_position - global_position
		if Vector2(rumbo.x, rumbo.z).length() < SALTA:
			var alto := Experimento.alto(_presa)
			_estado = "salta"
			velocidad = Vector3(rumbo.x, 0, rumbo.z).normalized() * 5.0 + Vector3.UP * (2.4 + 1.4 * alto)
			if randf() < 0.35:
				Sonidos.tocar("rata", global_position, 9.0)
			return
	rumbo.y = 0.0
	rumbo = rumbo.normalized().rotated(Vector3.UP, 0.45 * sin(_vida * 7.0 + _desfase))
	velocidad = Vector3(rumbo.x * CORRE, velocidad.y, rumbo.z * CORRE)
	if rumbo.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-rumbo.x, -rumbo.z), 14.0 * delta)
	_mover(delta, true)


func _engancharse(quien: Node3D, punto: Vector3) -> void:
	_estado = "muerde"
	_reloj = 0.0
	_presa = quien
	quien.set_meta("ratas", (quien.get_meta("ratas", 0) as int) + 1)
	var alto := Experimento.alto(quien)
	var fuera := punto - quien.global_position
	fuera = Vector3(fuera.x, 0, fuera.z).normalized().rotated(Vector3.UP, randf_range(-0.9, 0.9))
	reparent(quien)
	_dibujo.position = Vector3.ZERO
	_dibujo.rotation = Vector3(0, 0, randf_range(-0.7, 0.7))
	global_position = quien.global_position + fuera * (0.46 * alto / 1.45 + 0.02) + Vector3.UP * alto * randf_range(0.35, 0.78)
	look_at(global_position - fuera + Vector3.UP * 0.5)
	if randf() < 0.35:
		Sonidos.tocar("rata", global_position, 10.0)


func _comer() -> void:
	if not is_instance_valid(_presa) or (_presa.get("vida") as int) <= 0:
		_huir()
		return
	morder(_dibujo, _reloj + _desfase)
	if _reloj < CADA * (_mordiscos + 1):
		return
	_mordiscos += 1
	var rumbo := -global_basis.z
	var duele := _mordiscos % BOCADO_DUELE == 0
	Sonidos.tocar("mordisco", global_position, 8.0)
	Polvareda.soltar(get_tree().current_scene, global_position, ["ffffff", "ffe27a"], 2, 0.035)
	if duele:
		_presa.call("recibir_dano", 1, rumbo * 0.2, "dolor_pavo")
	if _mordiscos >= MORDISCOS:
		_huir()


func _huir() -> void:
	var fuera := global_basis.z
	if is_instance_valid(_presa) and _estado == "muerde":
		_presa.set_meta("ratas", maxi((_presa.get_meta("ratas", 1) as int) - 1, 0))
	_estado = "huye"
	_reloj = 0.0
	var suelto := get_tree().current_scene if get_tree().current_scene else get_tree().root
	if get_parent() != suelto:
		reparent(suelto)
	var a := atan2(fuera.x, fuera.z) + randf_range(-0.6, 0.6)
	velocidad = Vector3(sin(a), 0, cos(a)) * CORRE + Vector3.UP * 2.5
	_dibujo.rotation = Vector3.ZERO
	rotation = Vector3(0, a + PI, 0)
	if randf() < 0.25:
		Sonidos.tocar("rata", global_position, 8.0)
