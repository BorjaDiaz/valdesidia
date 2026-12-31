class_name FestinRatas
extends Node3D
## Lo que pasa cuando las ratas rematan a alguien a mordiscos: acuden en tropel al cuerpo, lo van
## limpiando a trozos y dejan el esqueleto pelado, de dibujos animados. La última eructa y se lleva
## un hueso; la calavera se queja y todo se viene abajo. Lo arranca MuerteEnemigo.

const COMENSALES := 10
const A_LA_VEZ := 3                ## Más festines a la vez no: los demás mueren como siempre
const LLEGAN := 0.5                ## Segundos desde la muerte; hasta entonces está cayendo
const LIMPIO := 2.3                ## Ya no queda nada que comer
const ERUCTO := 2.55
const QUEJA := 2.95
const DERRUMBE := 3.65
const FIN := 4.1
const HUESO := Color("f3ecd6")

var _modelo: Node3D
var _raiz: Node3D
var _muerte: MuerteEnemigo
var _ratas: Array[Rata] = []
var _puesto: Array[int] = []       ## Qué sitio de la mesa ocupa cada rata
var _trozos: Array[MeshInstance3D] = []
var _total := 0
var _huesos: Node3D
var _alto := 1.45
var _reloj := 0.0
var _paso := 0
var _cambian := 0.0
var _caida := 0.0


static func empezar(modelo: Node3D, muerte: MuerteEnemigo) -> bool:
	var quien := modelo.get_parent()
	if quien == null or not quien.has_meta("a_mordiscos") or Experimento.de(quien):
		return false
	if modelo.get_tree().get_nodes_in_group("festines").size() >= A_LA_VEZ:
		return false
	var f := FestinRatas.new()
	f._modelo = modelo
	f._raiz = modelo.get_node("Raiz")
	f._muerte = muerte
	f._alto = Experimento.alto(quien) / modelo.scale.y
	modelo.add_child(f)
	f._convocar(quien)
	return true


func _convocar(quien: Node) -> void:
	add_to_group("festines")
	for r: Rata in get_tree().get_nodes_in_group("ratas"):
		var suya := r._presa == quien and r._estado == "muerde"
		var suelta := r._estado in ["corre", "huye", "salta"] and r.global_position.distance_to(global_position) < 5.0
		if _ratas.size() < COMENSALES and (suya or suelta):
			r.al_festin()
			_ratas.append(r)
	# Las que falten llegan corriendo de alrededor
	while _ratas.size() < COMENSALES:
		var r := Rata.new()
		get_tree().current_scene.add_child(r)
		var a := randf() * TAU
		r.global_position = global_position + Vector3(sin(a) * 2.2, 0.13, cos(a) * 2.2)
		r.al_festin()
		r._dibujo.scale = Vector3.ONE * 0.05
		r.create_tween().tween_property(r._dibujo, "scale", Vector3.ONE * 1.25, 0.2)
		_ratas.append(r)
	for i in COMENSALES:
		_puesto.append(i)
	_puesto.shuffle()
	for m: MeshInstance3D in _raiz.find_children("*", "MeshInstance3D", true, false):
		if not m.is_in_group("clavados") and m.is_visible_in_tree():
			_trozos.append(m)
	# Primero lo que sobresale; el tronco y la cabeza, lo último
	_trozos.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool: return a.get_aabb().get_volume() < b.get_aabb().get_volume())
	_total = _trozos.size()
	_huesos = esqueleto(_alto, _modelo is PavoFurioso64 and not _modelo is Jabali64)
	_huesos.visible = false
	_raiz.add_child(_huesos)
	Sonidos.tocar_luego("festin", LLEGAN - 0.1, global_position, 14.0)


## Sitios alrededor del cuerpo tumbado; los tres últimos, encima.
func _sitio(i: int, comido: float) -> Array:
	var lado := _muerte._lado
	var pies := _muerte._centro * 0.5 * lado
	var k := (float(i % 4) + 0.5) / 4.0
	var gordo := lerpf(_muerte._grueso, 0.1, comido)
	var eje := Vector3(pies - _alto * lado * (0.12 + 0.8 * k), 0.13, 0.0)
	var donde := eje
	if i < 8:
		donde.z = (gordo + 0.17) * (1.0 if i < 4 else -1.0)
	else:
		donde.x = pies - _alto * lado * (0.35 + 0.35 * (i - 8))
		donde.y = 2.0 * gordo + 0.1
		eje = donde + Vector3(lado, 0, 0.4)
	return [_modelo.global_transform * donde, _modelo.global_transform * eje]


func _process(delta: float) -> void:
	_reloj += delta
	var t := _reloj
	var comido := clampf((t - LLEGAN) / (LIMPIO - LLEGAN), 0.0, 1.0)
	if t < LLEGAN:
		_acercarse(delta)
	elif t < LIMPIO:
		_devorar(comido, delta)
	else:
		_sobremesa(t, delta)


## Mientras cae, las que lleva encima siguen agarradas y las demás esperan alrededor.
func _acercarse(delta: float) -> void:
	for i in _ratas.size():
		var r := _ratas[i]
		if not is_instance_valid(r):
			continue
		if _raiz.is_ancestor_of(r):
			Rata.morder(r._dibujo, r._vida)
		else:
			var s := _sitio(_puesto[i], 0.0)
			r.comer_en((s[0] as Vector3) + ((s[0] as Vector3) - global_position) * 0.35 * Vector3(1, 0, 1), s[1], delta)


func _devorar(comido: float, delta: float) -> void:
	if _paso == 0:
		_paso = 1
		_huesos.visible = true
		for r in _ratas:
			if is_instance_valid(r) and _raiz.is_ancestor_of(r):
				r.reparent(get_tree().current_scene)
				r.basis = Basis(Vector3.UP, r.global_rotation.y)
	_cambian -= delta
	if _cambian <= 0.0:
		# Se quitan el sitio unas a otras
		_cambian = 0.22
		var a := randi() % COMENSALES
		var b := randi() % COMENSALES
		var va := _puesto[a]
		_puesto[a] = _puesto[b]
		_puesto[b] = va
	for i in _ratas.size():
		if is_instance_valid(_ratas[i]):
			var s := _sitio(_puesto[i], comido)
			_ratas[i].comer_en(s[0], s[1], delta)
	# El cuerpo da tirones y va perdiendo trozos
	_raiz.position += Vector3(0.018 * sin(_reloj * 41.0), 0.012 * absf(sin(_reloj * 33.0)), 0.02 * sin(_reloj * 37.0))
	while not _trozos.is_empty() and 1.0 - float(_trozos.size()) / _total < comido:
		var m: MeshInstance3D = _trozos.pop_front()
		var centro := m.global_transform * m.get_aabb().get_center()
		m.create_tween().tween_property(m, "scale", Vector3.ONE * 0.01, 0.12)
		m.get_tree().create_timer(0.12, false).timeout.connect(m.hide)
		Sonidos.tocar("mordisco", centro, 10.0)
		Polvareda.soltar(get_tree().current_scene, centro, ["ffffff", "ffe27a", "c9b8a0"], 5, 0.07)


func _sobremesa(t: float, delta: float) -> void:
	var abajo := (_raiz.global_basis.inverse() * Vector3.DOWN).normalized()
	if _paso == 1:
		_paso = 2
		for m in _trozos:
			m.hide()
		_trozos.clear()
		if _muerte._sombra:
			_muerte._sombra.hide()
		for i in range(1, _ratas.size()):
			if is_instance_valid(_ratas[i]):
				_ratas[i]._huir()
		Sonidos.tocar("huesos", global_position, 12.0)
	# Sin carne que lo sujete, el esqueleto cae al suelo
	_caida = move_toward(_caida, 1.0, delta * 7.0)
	_huesos.position = abajo * maxf(_muerte._grueso - 0.1, 0.0) * _caida * _caida
	var ultima := _ratas[0]
	if is_instance_valid(ultima) and ultima._estado == "festin":
		var sitio := _huesos.global_transform * Vector3(0, _alto * 0.4, 0)
		sitio.y = global_position.y + 0.3
		var cam := get_viewport().get_camera_3d()
		ultima.comer_en(sitio, cam.global_position if cam else sitio + Vector3.BACK, delta)
		if t > ERUCTO - 0.2:
			# Se sienta, abre la boca y lo suelta
			var k := sin(clampf((t - ERUCTO + 0.2) / 0.55, 0.0, 1.0) * PI)
			Rata.correr(ultima._dibujo, 0.0, 0.0)
			ultima._dibujo.rotation = Vector3(0.75 * k, 0, 0)
			ultima._dibujo.scale = Vector3(1.25 + 0.35 * k, 1.25 + 0.2 * k, 1.25)
	if _paso == 2 and t > ERUCTO:
		_paso = 3
		Sonidos.tocar("eructo", global_position, 14.0)
		if is_instance_valid(ultima):
			Polvareda.soltar(get_tree().current_scene, ultima.global_position - ultima.global_basis.z * 0.25 + Vector3.UP * 0.2, ["c9d86a", "a9b84a"], 5, 0.07, -ultima.global_basis.z)
	if _paso == 3 and t > QUEJA:
		_paso = 4
		if is_instance_valid(ultima):
			# El fémur, de recuerdo
			var femur := _huesos.get_node("Femur") as Node3D
			ultima._huir()
			femur.reparent(ultima._dibujo.get_node("Cabeza"))
			femur.transform = Transform3D(Basis(Vector3.BACK, PI / 2.0).scaled(Vector3.ONE * 0.7), Vector3(-0.13, -0.05, -0.14))
	var calavera := _huesos.get_node("Calavera") as Node3D
	if t > QUEJA and t < DERRUMBE:
		# Levanta la calavera, mira a un lado y a otro y castañetea
		var k := smoothstep(QUEJA, QUEJA + 0.15, t)
		var habla := maxf(0.0, sin((t - QUEJA) * 32.0)) if t < DERRUMBE - 0.12 else 0.0
		calavera.rotation = Vector3(0.0, 0.7 * sin((t - QUEJA) * 9.0) * k, 0.45 * k * -_muerte._lado)
		(calavera.get_node("Mandibula") as Node3D).rotation.x = -0.55 * habla
		if fmod(t - QUEJA, 0.196) < delta:
			Sonidos.tocar("castaneteo", calavera.global_position, 10.0)
	elif t >= DERRUMBE:
		if _paso == 4:
			_paso = 5
			Sonidos.tocar("huesos", global_position, 12.0)
			Polvareda.soltar(get_tree().current_scene, _huesos.global_transform * Vector3(0, _alto * 0.45, 0), ["ffffff", "e6dfc8"], 10, 0.12)
		var k := clampf((t - DERRUMBE) / (FIN - DERRUMBE), 0.0, 1.0)
		calavera.rotation.z = lerpf(calavera.rotation.z, 0.9, minf(12.0 * delta, 1.0))
		for h: Node3D in _huesos.get_children():
			if not h.has_meta("talla"):
				h.set_meta("talla", h.scale)
			h.scale = (h.get_meta("talla") as Vector3) * maxf(1.0 - k * k, 0.01)
	if t > FIN and _paso == 5:
		_paso = 6
		_modelo.visible = false
		_muerte.terminada.emit()


## Esqueleto de pie, mirando a -Z, a la medida de quien lo llevaba dentro. Los pavos tienen pico.
static func esqueleto(alto: float, ave: bool) -> Node3D:
	var t := Node3D.new()
	var blanco := Desatascador._color(HUESO)
	var negro := Croqueta.luz(Color("1c1712"))
	var a := alto
	var grueso := 0.03 * a
	# Espinazo a trozos, costillas y cadera
	for i in 5:
		Gallina._bulto(t, blanco, Vector3(0.032, 0.026, 0.032) * a, Vector3(0, (0.32 + 0.068 * i) * a, 0.02))
	for i in 3:
		var ancho: float = [0.13, 0.155, 0.14][i] * a * (1.15 if ave else 1.0)
		var antes := Vector3.ZERO
		for k in 9:
			var g := TAU * k / 8.0
			var p := Vector3(sin(g) * ancho, (0.41 + 0.075 * i) * a - 0.02 * cos(g), 0.02 + cos(g) * ancho * 0.72)
			if k > 0:
				Vaca._prisma(t, HUESO, antes, p, grueso * 0.55, grueso * 0.55, 5)
			antes = p
	Gallina._bulto(t, blanco, Vector3(0.12, 0.05, 0.07) * a, Vector3(0, 0.3 * a, 0.02))
	for lado: float in [-1.0, 1.0]:
		var hombro := Vector3(0.15 * lado, 0.6, 0) * a
		var codo := Vector3(0.27 * lado, 0.47, -0.02) * a
		_hueso(t, hombro, codo, grueso)
		_hueso(t, codo, Vector3(0.33 * lado, 0.32, -0.08) * a, grueso * 0.85)
		var rodilla := Vector3(0.1 * lado, 0.16, -0.02) * a
		_hueso(t, rodilla, Vector3(0.1 * lado, 0.03, 0) * a, grueso * 0.9)
		Gallina._bulto(t, blanco, Vector3(0.035, 0.02, 0.06) * a, Vector3(0.1 * lado, 0.015, -0.03) * a)
		if lado < 0.0:
			_hueso(t, Vector3(0.08 * lado, 0.29, 0) * a, rodilla, grueso * 1.1)
	var femur := Node3D.new()
	femur.name = "Femur"
	femur.position = Vector3(0.1, 0.16, -0.02) * a
	t.add_child(femur)
	_hueso(femur, Vector3.ZERO, Vector3(-0.02, 0.13, 0.02) * a, grueso * 1.1)
	# Calavera, con la mandíbula suelta
	var c := Node3D.new()
	c.name = "Calavera"
	c.position = Vector3(0, 0.68 * a, 0)
	t.add_child(c)
	var r := (0.105 if ave else 0.135) * a
	Gallina._bulto(c, blanco, Vector3(r, r * 0.95, r), Vector3(0, r * 0.95, 0))
	Gallina._bulto(c, blanco, Vector3(r * 0.62, r * 0.45, r * 0.5), Vector3(0, r * 0.35, -r * 0.55))
	for lado: float in [-1.0, 1.0]:
		Gallina._bulto(c, negro, Vector3(r * 0.29, r * 0.33, r * 0.16), Vector3(r * 0.4 * lado, r * 0.92, -r * 0.86))
	var quijada := Node3D.new()
	quijada.name = "Mandibula"
	quijada.position = Vector3(0, r * 0.12, -r * 0.2)
	c.add_child(quijada)
	if ave:
		Vaca._prisma(c, HUESO.darkened(0.1), Vector3(0, r * 0.5, -r * 0.8), Vector3(0, r * 0.3, -r * 2.0), r * 0.38, r * 0.06, 6)
		Vaca._prisma(quijada, HUESO.darkened(0.15), Vector3(0, r * 0.05, -r * 0.4), Vector3(0, r * 0.02, -r * 1.4), r * 0.28, r * 0.06, 6)
	else:
		Gallina._bulto(c, negro, Vector3(r * 0.1, r * 0.14, r * 0.08), Vector3(0, r * 0.52, -r * 1.0))
		Radiocasete._caja(quijada, blanco, Vector3(r * 0.95, r * 0.3, r * 0.75), Vector3(0, -r * 0.08, -r * 0.42))
		for i in 5:
			Radiocasete._caja(c, blanco, Vector3(r * 0.15, r * 0.2, r * 0.08), Vector3(r * 0.19 * (i - 2), r * 0.06, -r * 0.94))
			Radiocasete._caja(quijada, blanco, Vector3(r * 0.15, r * 0.16, r * 0.08), Vector3(r * 0.19 * (i - 2), r * 0.09, -r * 0.76))
	for m in t.find_children("*", "MeshInstance3D", true, false):
		m.add_to_group("clavados")
	return t


## Hueso de tebeo: una caña con dos bolas en cada punta.
static func _hueso(padre: Node3D, a: Vector3, b: Vector3, grueso: float) -> void:
	Vaca._prisma(padre, HUESO, a, b, grueso * 0.6, grueso * 0.6, 6)
	var eje := (b - a).normalized()
	var x := eje.cross(Vector3.BACK).normalized() * grueso * 0.6
	for p: Vector3 in [a + x, a - x, b + x, b - x]:
		Gallina._bulto(padre, Desatascador._color(HUESO), Vector3.ONE * grueso * 0.85, p)
