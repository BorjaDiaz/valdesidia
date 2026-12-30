class_name Radiocasete
extends Node3D
## El radiocasete de la peña. Aquí está su dibujo, el disparo normal (Pasodoble: hace bailar a los de
## delante) y el secundario (Verbena: se queda en el suelo y baila todo el que se acerque).

const ALCANCE := 10.0
const ABIERTO := 34.0              ## Grados a cada lado
const BAILE := 4.6                 ## Segundos que bailan con el Pasodoble
const RADIO := 6.0                 ## Alcance de la Verbena, en redondo
const VERBENA := 8.6               ## Segundos que dura
const COLORES := ["ffd21c", "f2453a", "46b4ff", "5fd35a"]

var _reloj := 0.0
var _repaso := 0.0
var _golpe := -1
var _dibujo: Node3D
var _musica: Node


# ---------------------------------------------------------------------------
# Disparos
# ---------------------------------------------------------------------------
## Pone a bailar a los que estén delante y a la vista. Devuelve cuántos.
static func pasodoble(padre: Node3D, desde: Vector3, frente: Vector3) -> int:
	var cuantos := 0
	for p: Node3D in padre.get_tree().get_nodes_in_group("pavos"):
		var d := p.global_position + Vector3.UP * 0.8 - desde
		var cerca := d.length() < 1.6
		if d.length() > ALCANCE or (not cerca and d.angle_to(frente) > deg_to_rad(ABIERTO)) or d.dot(frente) < 0.0:
			continue
		if _a_la_vista(padre, desde, p):
			p.call("bailar", BAILE)
			cuantos += 1
	return cuantos


static func _a_la_vista(padre: Node3D, desde: Vector3, quien: Node3D) -> bool:
	var rayo := PhysicsRayQueryParameters3D.create(desde, quien.global_position + Vector3.UP * 0.9, 1)
	return padre.get_world_3d().direct_space_state.intersect_ray(rayo).is_empty()


static func apagar_verbenas(quien: Node) -> void:
	for viejo in quien.get_tree().get_nodes_in_group("verbenas"):
		(viejo as Radiocasete)._apagar()


## Lo planta en el suelo, delante del jugador, y empieza la verbena.
static func plantar(padre: Node3D, desde: Vector3, frente: Vector3) -> Radiocasete:
	apagar_verbenas(padre)
	var plano := Vector3(frente.x, 0, frente.z).normalized()
	var espacio := padre.get_world_3d().direct_space_state
	var hasta := desde + plano * 1.7
	var pared := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(desde, hasta + plano * 0.3, 1))
	if not pared.is_empty():
		hasta = (pared.position as Vector3) - plano * 0.35
	var suelo := espacio.intersect_ray(PhysicsRayQueryParameters3D.create(hasta, hasta + Vector3.DOWN * 6.0, 1))
	var r := Radiocasete.new()
	padre.add_child(r)
	r.global_position = suelo.position if not suelo.is_empty() else hasta
	r.rotation.y = atan2(-plano.x, -plano.z) + PI      # los altavoces miran hacia delante
	r._empezar(desde)
	return r


func _empezar(desde: Vector3) -> void:
	add_to_group("verbenas")
	_dibujo = dibujar()
	_dibujo.scale = Vector3.ONE * 1.7
	add_child(_dibujo)
	_dibujo.position = to_local(desde) + Vector3(0, -0.35, 0)
	create_tween().tween_property(_dibujo, "position", Vector3(0, 0.2, 0), 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	Sonidos.callar_musica()
	Baile.empieza_musica()
	_musica = Sonidos.musica("verbena", self)


func _physics_process(delta: float) -> void:
	_reloj += delta
	if _reloj > VERBENA:
		_apagar()
		return
	var g := Baile.golpes()
	if _reloj > 0.22:
		var bote := absf(sin(g * PI))
		_dibujo.scale = Vector3(1.7 + 0.12 * (1.0 - bote), 1.7 - 0.14 * (1.0 - bote), 1.7)
		_dibujo.rotation.z = 0.09 * sin(g * PI)
		_dibujo.position.y = 0.2 + 0.07 * bote
	girar(_dibujo, delta)
	if int(floorf(g)) != _golpe:
		_golpe = int(floorf(g))
		OndaMusica.circulo(get_parent(), global_position, RADIO, _golpe)
	_repaso -= delta
	if _repaso <= 0.0:
		_repaso = 0.2
		for p: Node3D in get_tree().get_nodes_in_group("pavos"):
			var d := p.global_position - global_position
			if Vector2(d.x, d.z).length() < RADIO and absf(d.y) < 2.5 and _a_la_vista(self, global_position + Vector3.UP * 0.6, p):
				p.call("bailar", minf(0.7, maxf(VERBENA - _reloj, 0.05)))


## Se traga la cinta y desaparece.
func _apagar() -> void:
	if not is_in_group("verbenas"):
		return
	remove_from_group("verbenas")
	set_physics_process(false)
	if is_instance_valid(_musica):
		_musica.queue_free()
	Sonidos.tocar("cinta", global_position, 10.0)
	OndaMusica.humo(get_parent(), global_position + Vector3.UP * 0.25)
	var t := create_tween()
	t.tween_property(_dibujo, "scale", Vector3.ONE * 0.02, 0.18).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	t.tween_callback(queue_free)


# ---------------------------------------------------------------------------
# Dibujo
# ---------------------------------------------------------------------------
## Mide 0,44 de ancho. Los altavoces miran a +Z y la pegatina va detrás.
static func dibujar() -> Node3D:
	var todo := Node3D.new()
	var amarillo := Desatascador._color(Color("eab420"))
	var negro := Desatascador._color(Color("24262c"))
	var gris := Desatascador._color(Color("8f959e"))
	var claro := Desatascador._color(Color("cfd3d8"))
	_caja(todo, amarillo, Vector3(0.44, 0.23, 0.11), Vector3.ZERO)
	_caja(todo, negro, Vector3(0.45, 0.028, 0.116), Vector3(0, -0.108, 0))
	_caja(todo, negro, Vector3(0.45, 0.03, 0.116), Vector3(0, 0.1, 0))
	for lado: float in [-1.0, 1.0]:
		_disco(todo, negro, 0.079, 0.02, Vector3(0.137 * lado, -0.004, 0.058))
		_disco(todo, gris, 0.066, 0.02, Vector3(0.137 * lado, -0.004, 0.062))
		_disco(todo, negro, 0.056, 0.02, Vector3(0.137 * lado, -0.004, 0.065))
		_disco(todo, claro, 0.022, 0.024, Vector3(0.137 * lado, -0.004, 0.068))
		# Asa
		_caja(todo, negro, Vector3(0.022, 0.075, 0.03), Vector3(0.18 * lado, 0.148, 0))
	_caja(todo, negro, Vector3(0.38, 0.024, 0.034), Vector3(0, 0.186, 0))
	# Pletina con la cinta dentro
	_caja(todo, negro, Vector3(0.112, 0.082, 0.012), Vector3(0, 0.018, 0.057))
	_caja(todo, Desatascador._color(Color("f3efe2")), Vector3(0.09, 0.056, 0.012), Vector3(0, 0.018, 0.0605))
	_caja(todo, Desatascador._color(Color("d3302a")), Vector3(0.09, 0.014, 0.012), Vector3(0, 0.037, 0.0612))
	for lado: float in [-1.0, 1.0]:
		var rollo := Node3D.new()
		rollo.name = "Rollo" + ("A" if lado < 0.0 else "B")
		rollo.position = Vector3(0.023 * lado, 0.01, 0.068)
		todo.add_child(rollo)
		_disco(rollo, negro, 0.013, 0.006, Vector3.ZERO)
		_caja(rollo, claro, Vector3(0.02, 0.005, 0.008), Vector3.ZERO)
	# Sintonizador y teclas
	_caja(todo, claro, Vector3(0.11, 0.022, 0.012), Vector3(0, -0.055, 0.057))
	_caja(todo, Desatascador._color(Color("e0301e")), Vector3(0.005, 0.024, 0.014), Vector3(0.018, -0.055, 0.058))
	for i in 6:
		_caja(todo, Desatascador._color(Color("e0301e")) if i == 0 else claro, Vector3(0.026, 0.018, 0.034), Vector3(-0.08 + 0.032 * i, 0.122, 0.02))
	# Antena
	var antena := Node3D.new()
	antena.position = Vector3(0.205, 0.11, -0.035)
	antena.rotation.z = -0.5
	todo.add_child(antena)
	_caja(antena, claro, Vector3(0.008, 0.26, 0.008), Vector3(0, 0.13, 0))
	_caja(antena, negro, Vector3(0.016, 0.016, 0.016), Vector3(0, 0.265, 0))
	# Por detrás: tapa de las pilas y la pegatina
	_caja(todo, negro, Vector3(0.2, 0.05, 0.008), Vector3(0, -0.055, -0.057))
	_caja(todo, Desatascador._color(Color("f3efe2")), Vector3(0.26, 0.075, 0.006), Vector3(0, 0.032, -0.057))
	var letras := Label3D.new()
	letras.text = "PEÑA\nEL PORRÓN"
	letras.font_size = 48
	letras.line_spacing = -14
	letras.outline_size = 0
	letras.modulate = Color("b3201c")
	letras.pixel_size = 0.00068
	letras.position = Vector3(0, 0.032, -0.0615)
	letras.rotation.y = PI
	todo.add_child(letras)
	return todo


## Hace girar los rollos de la cinta.
static func girar(radio: Node3D, delta: float) -> void:
	(radio.get_node("RolloA") as Node3D).rotate_z(-5.0 * delta)
	(radio.get_node("RolloB") as Node3D).rotate_z(-5.0 * delta)


static func _caja(padre: Node3D, m: Material, tam: Vector3, donde: Vector3) -> void:
	var b := BoxMesh.new()
	b.size = tam
	_poner(padre, b, m, donde)


static func _disco(padre: Node3D, m: Material, radio: float, grueso: float, donde: Vector3) -> void:
	var c := CylinderMesh.new()
	c.top_radius = radio
	c.bottom_radius = radio
	c.height = grueso
	c.radial_segments = 14
	c.rings = 1
	_poner(padre, c, m, donde).rotation.x = PI / 2.0


static func _poner(padre: Node3D, forma: Mesh, m: Material, donde: Vector3) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.mesh = forma
	malla.material_override = m
	malla.position = donde
	padre.add_child(malla)
	return malla
