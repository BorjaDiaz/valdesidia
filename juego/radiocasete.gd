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
## El radiocasete negro de plástico que hay en cada bar, obra y peña. Mide 0,45 de ancho.
## Los altavoces miran a +Z y la pegatina va detrás.
static func dibujar() -> Node3D:
	var todo := Node3D.new()
	var plastico := Desatascador._color(Color("3a3d42"), "plastico")
	var panel := Desatascador._color(Color("4a4e54"), "plastico")
	var negro := Desatascador._color(Color("17181b"), "plastico")
	var rejilla := Desatascador._color(Color("747980"))
	var hueco := Desatascador._color(Color("565a60"))
	var plata := Desatascador._color(Color("d5d9de"), "plastico")
	var blanco := Desatascador._color(Color("f1efe6"))
	_pastilla(todo, plastico, Vector3(0.225, 0.112, 0.064), Vector3.ZERO)
	_pastilla(todo, negro, Vector3(0.14, 0.014, 0.058), Vector3(0, -0.113, 0))
	# Altavoces: rejilla con sus rayas y el agudo brillante en medio
	for lado: float in [-1.0, 1.0]:
		var x := 0.147 * lado
		_pastilla(todo, negro, Vector3(0.066, 0.076, 0.006), Vector3(x, 0.002, 0.062))
		_pastilla(todo, rejilla, Vector3(0.061, 0.071, 0.006), Vector3(x, 0.002, 0.0645))
		for k in 9:
			var y := -0.052 + 0.013 * k
			_caja(todo, hueco, Vector3(0.112 - 9.0 * y * y, 0.0045, 0.003), Vector3(x, y + 0.002, 0.0705))
		_disco(todo, plata, 0.017, 0.006, Vector3(x, 0.012, 0.0715))
		_disco(todo, blanco, 0.007, 0.01, Vector3(x, 0.012, 0.0725))
		# Mandos de arriba
		_cilindro(todo, negro, 0.034, 0.014, Vector3(x, 0.105, 0.012))
		_cilindro(todo, plata, 0.026, 0.026, Vector3(x, 0.12, 0.012))
		_cilindro(todo, blanco, 0.018, 0.004, Vector3(x, 0.134, 0.012))
	# Tapa del CD y teclas de la cinta
	_cilindro(todo, plastico, 0.085, 0.012, Vector3(0, 0.113, -0.012))
	_cilindro(todo, negro, 0.05, 0.004, Vector3(0, 0.12, -0.012))
	for i in 6:
		_caja(todo, plata, Vector3(0.027, 0.014, 0.024), Vector3(-0.0775 + 0.031 * i, 0.112, 0.052)).rotation.x = 0.35
	# Frontal: pantalla y botones
	_pastilla(todo, negro, Vector3(0.1, 0.026, 0.01), Vector3(0, 0.058, 0.063))
	_caja(todo, Croqueta.luz(Color("c9d8b4")), Vector3(0.046, 0.025, 0.004), Vector3(0, 0.058, 0.074))
	var pantalla := _letras(todo, "12", 40, 0.00058, Color("1b2416"), Vector3(0, 0.058, 0.0765))
	pantalla.name = "Pantalla"
	_disco(todo, Croqueta.luz(Color("ff2a1c")), 0.0035, 0.004, Vector3(0.032, 0.066, 0.0735))
	for x: float in [-0.078, -0.06, -0.042, 0.046, 0.063, 0.08]:
		_caja(todo, plata, Vector3(0.013, 0.014, 0.006), Vector3(x, 0.057, 0.073))
	# Pletina, con la cinta a la vista en la ventanilla
	_pastilla(todo, negro, Vector3(0.093, 0.061, 0.008), Vector3(0, -0.032, 0.062))
	_pastilla(todo, panel, Vector3(0.088, 0.056, 0.008), Vector3(0, -0.032, 0.065))
	_pastilla(todo, negro, Vector3(0.05, 0.018, 0.005), Vector3(0, -0.043, 0.0715))
	for lado: float in [-1.0, 1.0]:
		var rollo := Node3D.new()
		rollo.name = "Rollo" + ("A" if lado < 0.0 else "B")
		rollo.position = Vector3(0.024 * lado, -0.043, 0.0775)
		todo.add_child(rollo)
		_disco(rollo, blanco, 0.012, 0.003, Vector3.ZERO)
		_caja(rollo, negro, Vector3(0.019, 0.005, 0.005), Vector3.ZERO)
	_letras(todo, "SONÍO", 48, 0.00062, Color("e4e7ea"), Vector3(0, -0.006, 0.0745))
	# Salpicaduras de pintura: ha estado en alguna obra
	for p: Array in [[-0.09, 0.083, 0.007], [-0.075, 0.077, 0.004], [0.19, -0.075, 0.008], [0.175, -0.088, 0.005], [0.06, -0.078, 0.006], [-0.196, -0.066, 0.005]]:
		_disco(todo, blanco, p[2], 0.004, Vector3(p[0], p[1], 0.0655 if absf(p[0]) > 0.09 or p[1] > 0.0 else 0.0735))
	# Antena partida: doblada por la mitad, con cinta de embalar en el codo y la punta colgando
	var antena := Node3D.new()
	antena.name = "Antena"
	antena.position = Vector3(0.1, 0.1, -0.045)
	todo.add_child(antena)
	_disco(antena, negro, 0.012, 0.016, Vector3(0, 0.008, 0))
	_palo(antena, plata, Vector3.ZERO, Vector3(0.03, 0.075, 0), 0.0095)
	_palo(antena, plata, Vector3(0.03, 0.075, 0), Vector3(0.05, 0.125, 0), 0.0075)
	_palo(antena, Desatascador._color(Color("b98a4e")), Vector3(0.046, 0.115, 0), Vector3(0.056, 0.133, 0), 0.017)
	var punta := Node3D.new()
	punta.name = "Punta"
	punta.position = Vector3(0.053, 0.13, 0)
	antena.add_child(punta)
	_palo(punta, plata, Vector3.ZERO, Vector3(0.062, -0.012, 0), 0.006)
	_palo(punta, plata, Vector3(0.062, -0.012, 0), Vector3(0.088, -0.05, 0), 0.0045)
	_caja(punta, plata, Vector3(0.011, 0.011, 0.011), Vector3(0.089, -0.053, 0))
	# Por detrás: tapa de las pilas y la pegatina
	_caja(todo, negro, Vector3(0.2, 0.036, 0.008), Vector3(0, -0.062, -0.063))
	_caja(todo, blanco, Vector3(0.27, 0.085, 0.006), Vector3(0, 0.022, -0.064))
	_letras(todo, "PEÑA\nEL PORRÓN", 48, 0.00072, Color("b3201c"), Vector3(0, 0.022, -0.069)).rotation.y = PI
	return todo


static func _letras(padre: Node3D, texto: String, cuerpo: int, pixel: float, color: Color, donde: Vector3) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font_size = cuerpo
	l.line_spacing = -14
	l.outline_size = 0
	l.modulate = color
	l.pixel_size = pixel
	l.position = donde
	padre.add_child(l)
	return l


## Hace girar los rollos de la cinta y balancearse la antena rota. En la pantalla sale OLE cuando toca.
static func girar(radio: Node3D, delta: float) -> void:
	(radio.get_node("RolloA") as Node3D).rotate_z(-5.0 * delta)
	(radio.get_node("RolloB") as Node3D).rotate_z(-5.0 * delta)
	(radio.get_node("Antena/Punta") as Node3D).rotation.z = 0.3 * sin(Baile.golpes() * TAU)
	(radio.get_node("Pantalla") as Label3D).text = "OLE" if fposmod(Baile.golpes(), 8.0) > 6.0 else "12"


## Bloque de contorno redondeado, como un jabón, con el canto rebajado. `semi` son sus medias medidas.
static func _pastilla(padre: Node3D, m: Material, semi: Vector3, donde: Vector3) -> MeshInstance3D:
	const LADOS := 28
	var borde := minf(semi.z * 0.6, minf(semi.x, semi.y) * 0.2)
	var capas: Array[Vector2] = [Vector2(-semi.z, borde), Vector2(-semi.z + borde, 0.0), Vector2(semi.z - borde, 0.0), Vector2(semi.z, borde)]
	var aros: Array[PackedVector3Array] = []
	for c in capas:
		var aro := PackedVector3Array()
		for i in LADOS:
			var a := TAU * i / LADOS
			var x := signf(cos(a)) * pow(absf(cos(a)), 0.55) * (semi.x - c.y)
			var y := signf(sin(a)) * pow(absf(sin(a)), 0.55) * (semi.y - c.y)
			aro.append(Vector3(x, y, c.x))
		aros.append(aro)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in LADOS:
		var s := (i + 1) % LADOS
		for k in 3:
			for v: Vector3 in [aros[k][i], aros[k + 1][i], aros[k + 1][s], aros[k][i], aros[k + 1][s], aros[k][s]]:
				st.add_vertex(v)
		for v: Vector3 in [Vector3(0, 0, semi.z), aros[3][s], aros[3][i], Vector3(0, 0, -semi.z), aros[0][i], aros[0][s]]:
			st.add_vertex(v)
	st.generate_normals()
	return _poner(padre, st.commit(), m, donde)


static func _cilindro(padre: Node3D, m: Material, radio: float, alto: float, donde: Vector3) -> void:
	_disco(padre, m, radio, alto, donde).rotation = Vector3.ZERO


## Varilla de un punto a otro.
static func _palo(padre: Node3D, m: Material, a: Vector3, b: Vector3, grueso: float) -> void:
	var p := _caja(padre, m, Vector3(grueso, a.distance_to(b) + 0.004, grueso), (a + b) / 2.0)
	p.quaternion = Quaternion(Vector3.UP, (b - a).normalized())


static func _caja(padre: Node3D, m: Material, tam: Vector3, donde: Vector3) -> MeshInstance3D:
	return _poner(padre, Pintura.caja(tam), m, donde)


static func _disco(padre: Node3D, m: Material, radio: float, grueso: float, donde: Vector3) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = radio
	c.bottom_radius = radio
	c.height = grueso
	c.radial_segments = 14
	c.rings = 1
	var d := _poner(padre, c, m, donde)
	d.rotation.x = PI / 2.0
	return d


static func _poner(padre: Node3D, forma: Mesh, m: Material, donde: Vector3) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.mesh = forma
	malla.material_override = m
	malla.position = donde
	padre.add_child(malla)
	return malla
