class_name Rata
extends Node3D
## Una rata del arma experimental. Sale como una bala, corre a por el enemigo más cercano, le salta
## encima y se engancha: muerde MORDISCOS veces y cada BOCADO_DUELE le quita un corazón. En cada
## enemigo caben CABEN; las demás buscan a otro.
## Cuando se harta, se suelta y se va. Si da en una pared revienta como una tarta (ver Tartazo), y si remata a
## alguien a mordiscos se lo comen entre todas (ver FestinRatas). Mira a -Z.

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
const ESTAMPADA := 0.6            ## Segundos pegada a la pared antes de escurrirse
const PEGATINAS := 14              ## Las que caben a la vez aplastadas
const SEPARA := 0.105              ## De la piel al centro de la rata, para que agarre con las patas
const SUELTAS := 26               ## Más que estas a la vez, y la más vieja se aburre

var velocidad := Vector3.ZERO
var _dibujo: Node3D
var _estado := "vuela"             ## vuela, corre, salta, muerde, huye, aplastada, festin
var _reloj := 0.0
var _vida := 0.0
var _presa: Node3D
var _mordiscos := 0
var _desfase := randf() * 10.0
var _pared := Vector3.UP           ## Hacia dónde mira la pared en la que se ha estampado
var _suelo := 0.0
var _tartazo: Tartazo
var _tweens: Array[Tween] = []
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
	# Hunde el morro, tira hacia atrás sacudiendo la cabeza y vuelve a por más
	var tira := absf(sin(t * PI / CADA))
	(rata.get_node("Cabeza") as Node3D).rotation = Vector3(-0.75 + 1.15 * tira, 0.4 * sin(t * 27.0) * tira, 0.35 * sin(t * 31.0) * tira)
	for i in 4:
		var lado := 1.0 if i % 2 else -1.0
		# Las de delante, abiertas y clavadas; las de atrás patalean buscando apoyo
		var baila := 0.12 * sin(t * 9.0 + i) if i < 2 else 0.55 * sin(t * 21.0 + i * 2.6)
		(rata.get_node("Pata%d" % i) as Node3D).rotation = Vector3(0.55 if i < 2 else -0.35 + baila, 0, (0.75 if i < 2 else 0.4) * lado + baila * 0.3)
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
	_tweens.append(t)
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
		"aplastada":
			_escurrirse(delta)
		"huye":
			correr(_dibujo, _vida, 8.0)
			_mover(delta, false)
			_dibujo.scale = Vector3.ONE * 1.25 * clampf((1.4 - _reloj) * 3.0, 0.01, 1.0)
			if _reloj > 1.4:
				queue_free()
	if _estado in ["vuela", "corre", "salta"] and _vida > VIDA:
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
		# De frente contra algo, se estampa; de refilón por el suelo, sigue corriendo
		if _estado == "vuela" and (n.y <= 0.6 or -velocidad.dot(n) > 9.0):
			_aplastarse(instance_from_id(toque.collider_id) as Node3D, toque.point, n)
			return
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


## Se agarra a la piel: busca un hueco libre en el propio modelo, pega la barriga y se mueve con
## la parte del cuerpo en la que ha caído.
func _engancharse(quien: Node3D, punto: Vector3) -> void:
	_estado = "muerde"
	_reloj = 0.0
	_presa = quien
	quien.set_meta("ratas", (quien.get_meta("ratas", 0) as int) + 1)
	var venia := _dibujo.global_position
	var sitio := _hueco(quien, punto)
	if sitio.is_empty():
		# Sin modelo a la vista (es un botijo): a la altura de la cápsula
		var alto := Experimento.alto(quien)
		var fuera := punto - quien.global_position
		fuera = Vector3(fuera.x, 0, fuera.z).normalized().rotated(Vector3.UP, randf_range(-0.9, 0.9))
		sitio = {parte = quien, punto = quien.global_position + fuera * 0.36 * alto / 1.45 + Vector3.UP * alto * randf_range(0.35, 0.7), normal = fuera}
	var n: Vector3 = sitio.normal
	var arriba := Vector3.UP - n * n.y
	if arriba.length() < 0.2:
		arriba = -global_basis.z - n * n.dot(-global_basis.z)
	arriba = arriba.normalized().rotated(n, randf_range(-1.1, 1.1))
	reparent(sitio.parte)
	global_transform = Transform3D(Basis.looking_at(arriba, n), sitio.punto + n * SEPARA)
	_dibujo.rotation = Vector3.ZERO
	_dibujo.scale = Vector3.ONE * 1.25
	_dibujo.position = to_local(venia)
	create_tween().tween_property(_dibujo, "position", Vector3.ZERO, 0.09)
	if randf() < 0.35:
		Sonidos.tocar("rata", global_position, 10.0)


## De varios sitios de la piel cerca de donde ha dado, el más despejado: {parte, punto, normal}.
func _hueco(quien: Node3D, punto: Vector3) -> Dictionary:
	var alto := Experimento.alto(quien)
	var pies := quien.global_position
	var otras: Array[Vector3] = []
	for r: Rata in get_tree().get_nodes_in_group("ratas"):
		if r != self and r._presa == quien and r._estado == "muerde":
			otras.append(r.global_position)
	var llega := atan2(punto.x - pies.x, punto.z - pies.z)
	var mejor := {}
	var nota := -INF
	for i in 7:
		var a := llega + randf_range(-1.0, 1.0) * (0.25 + 0.28 * i)
		var y := clampf(punto.y - pies.y + randf_range(-0.1, 0.1) * i, alto * 0.25, alto * 0.88)
		var eje := pies + Vector3.UP * y
		var toque := _piel(quien, eje + Vector3(sin(a), 0, cos(a)) * alto * 0.8, eje)
		if toque.is_empty():
			continue
		var libre := 0.6
		for o in otras:
			libre = minf(libre, o.distance_to(toque.punto))
		var vale: float = libre - 0.15 * (toque.punto as Vector3).distance_to(punto)
		if vale > nota:
			nota = vale
			mejor = toque
	return mejor


static func _piel(quien: Node3D, desde: Vector3, hasta: Vector3) -> Dictionary:
	var mejor := {}
	var menos := INF
	for malla: MeshInstance3D in quien.find_children("*", "MeshInstance3D", true, false):
		if malla.name in [&"Sombra", &"Abanico", &"BolaDeNieve"] or malla.is_in_group("clavados") or not malla.is_visible_in_tree():
			continue
		var al_mundo := malla.global_transform
		var a_malla := al_mundo.affine_inverse()
		var a := a_malla * desde
		var b := a_malla * hasta
		if not malla.get_aabb().grow(0.01).intersects_segment(a, b):
			continue
		var t := malla.mesh.generate_triangle_mesh().intersect_segment(a, b)
		if t.is_empty():
			continue
		var punto: Vector3 = al_mundo * t.position
		if punto.distance_to(desde) < menos:
			menos = punto.distance_to(desde)
			var normal: Vector3 = (al_mundo.basis * t.normal).normalized()
			if normal.dot(desde - hasta) < 0.0:
				normal = -normal
			mejor = {parte = malla.get_parent(), punto = punto, normal = normal}
	return mejor


## Contra una pared (o lo que sea que no muerda): se queda plana, con las patas abiertas.
func _aplastarse(contra: Node3D, punto: Vector3, n: Vector3) -> void:
	_estado = "aplastada"
	_reloj = 0.0
	_pared = n
	var viejas := get_tree().get_nodes_in_group("pegatinas")
	if viejas.size() >= PEGATINAS:
		viejas[0].queue_free()
	add_to_group("pegatinas")
	var arriba := Vector3.UP - n * n.y
	if arriba.length() < 0.2:
		arriba = Vector3(velocidad.x, 0, velocidad.z)
	arriba = (arriba - n * arriba.dot(n)).normalized().rotated(n, randf_range(-0.7, 0.7))
	global_transform = Transform3D(Basis.looking_at(arriba, n), punto + n * 0.03)
	var rayo := PhysicsRayQueryParameters3D.create(global_position + n * 0.1, global_position + n * 0.1 + Vector3.DOWN * 12.0, 1)
	var abajo := get_world_3d().direct_space_state.intersect_ray(rayo)
	_suelo = abajo.position.y + 0.12 if abajo else global_position.y - 3.0
	velocidad = Vector3.ZERO
	# La posición aún la estaba llevando la salida del cañón
	for t in _tweens:
		t.kill()
	_dibujo.position = Vector3.ZERO
	_dibujo.rotation = Vector3.ZERO
	Sonidos.tocar("estampar", punto, 10.0)
	_tartazo = Tartazo.dar(contra, punto, n, get_tree())
	Polvareda.soltar(get_tree().current_scene, punto + n * 0.1, ["c81822", "8f0f18", "e2484a"], 9, 0.06, n * 1.6, 0.45)
	if contra and contra.has_method("recibir_dano"):
		reparent(contra)
		contra.call("recibir_dano", 1, -n)
	_escurrirse(0.0)


func _escurrirse(delta: float) -> void:
	var t := _reloj
	var k := minf(t / 0.06, 1.0)
	var tiembla := 0.22 * exp(-t * 9.0) * cos(t * 45.0)
	var ancho := lerpf(1.25, 2.15 + 1.6 * tiembla, k)
	var largo := lerpf(1.25, 1.75 + tiembla, k)
	for i in 4:
		var lado := 1.0 if i % 2 else -1.0
		(_dibujo.get_node("Pata%d" % i) as Node3D).rotation = Vector3((0.7 if i < 2 else -0.7), 0, 1.4 * lado + 0.12 * sin(t * 40.0 + i) * float(t < 0.5))
	(_dibujo.get_node("Cabeza") as Node3D).rotation = Vector3(0, 0.35 * sin(_desfase), 0)
	_cola(_dibujo, _desfase + minf(t, 0.4), 0.8)
	var fin := 1.0
	if t > ESTAMPADA:
		if _pared.y < 0.6 and global_position.y > _suelo:
			# Se escurre pared abajo, estirándose
			velocidad.y = maxf(velocidad.y - 1.6 * delta, -0.9)      # pringosa: baja despacio
			global_position += (velocidad - _pared * velocidad.dot(_pared)) * delta
			if is_instance_valid(_tartazo):
				_tartazo.rastro = global_position
			largo *= 1.0 + minf(-velocidad.y * 0.12, 0.4)
			_vida = 0.0
		else:
			velocidad = Vector3.ZERO
			fin = 1.0 - _vida / 0.35 if _pared.y < 0.6 else 1.0 - (t - ESTAMPADA) / 0.35
			if fin <= 0.0:
				queue_free()
				return
	_dibujo.scale = Vector3(ancho, lerpf(1.25, 0.16, k), largo) * maxf(fin, 0.01)


func _comer() -> void:
	if not is_instance_valid(_presa) or (_presa.get("vida") as int) <= 0:
		_huir()
		return
	morder(_dibujo, _reloj + _desfase)
	_dibujo.rotation = Vector3(0.14 * sin(_reloj * 15.0 + _desfase), 0.12 * sin(_reloj * 11.0 + _desfase), 0)
	if _reloj < CADA * (_mordiscos + 1):
		return
	_mordiscos += 1
	var rumbo := -global_basis.z
	var duele := _mordiscos % BOCADO_DUELE == 0
	Sonidos.tocar("mordisco", global_position, 8.0)
	Polvareda.soltar(get_tree().current_scene, global_position, ["ffffff", "ffe27a"], 2, 0.035)
	if duele:
		# Si con esto se muere, MuerteEnemigo ve la marca y las deja comer
		_presa.set_meta("a_mordiscos", true)
		_presa.call("recibir_dano", 1, rumbo * 0.2, "dolor_pavo")
		if _estado == "festin":
			return
		_presa.remove_meta("a_mordiscos")
	if _mordiscos >= MORDISCOS:
		_huir()


## Se apunta a un festín: desde aquí la mueve FestinRatas.
func al_festin() -> void:
	for t in _tweens:
		t.kill()
	_estado = "festin"
	_dibujo.scale = Vector3.ONE * 1.25
	_dibujo.position = Vector3.ZERO


## Corre hasta `sitio`, y si ya está, come mirando a `mira`.
func comer_en(sitio: Vector3, mira: Vector3, delta: float) -> void:
	_dibujo.rotation = Vector3.ZERO
	var va := sitio - global_position
	var lejos := va.length()
	global_position = global_position.move_toward(sitio, (3.2 + 3.0 * lejos) * delta)
	var frente := va if lejos > 0.2 else mira - global_position
	frente.y = 0.0
	if frente.length() > 0.02:
		basis = Basis(Vector3.UP, lerp_angle(rotation.y, atan2(-frente.x, -frente.z), minf(16.0 * delta, 1.0)))
	if lejos > 0.2:
		correr(_dibujo, _vida, 8.0)
		_dibujo.position.y = 0.05 * absf(sin(_vida * 24.0))
	else:
		morder(_dibujo, _vida * 1.5 + _desfase)
		_dibujo.position = Vector3(0, 0, 0.035 * sin((_vida * 1.5 + _desfase) * TAU / CADA))
		_dibujo.rotation.y = 0.15 * sin(_vida * 19.0 + _desfase)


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
	_dibujo.position = Vector3.ZERO
	basis = Basis(Vector3.UP, a + PI)
	if randf() < 0.25:
		Sonidos.tocar("rata", global_position, 8.0)
