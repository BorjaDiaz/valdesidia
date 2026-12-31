@tool
class_name ArmaExperimental
extends Node3D
## El arma experimental del ejército, en primera persona: chasis blanco de laboratorio, torreta con
## antenas y un emisor de aros flotantes. A la derecha lleva la ruleta, un tambor que gira al
## conseguirla y con Q, y que decide el disparo. Las luces cogen el color de lo que ha tocado.

signal paso                        ## Pasa una casilla de la ruleta
signal elegido                     ## La ruleta se ha parado

const SITIO := Vector3(0.12, -0.2, -0.6)
const TALLA := 0.68
const GIRO := Vector3(11.0, 3.0, 0.0)
const BOCA := Vector3(0, 0.03, -0.46)
const RULETA := 1.7                ## Segundos girando
const VUELTAS := 3
const CARAS := 6                   ## Cada disparo sale en dos casillas
const CASILLA := Vector2(0.15, 0.118)
const TIPOS := ["ratas", "encoger", "botijo"]
const COLOR := [Color("5dff7a"), Color("ffe51f"), Color("ff5ad8")]
const APAGADO := Color("6fe8ff")
const TINTA := Color("14202c")

var quedan := 0
var toca := 0                      ## Lo que ha elegido la ruleta, de TIPOS
var _todo: Node3D
var _arma: Node3D
var _tambor: Node3D
var _aros: Array[Node3D] = []
var _arcos: Array[MeshInstance3D] = []
var _brillo: StandardMaterial3D
var _agua: StandardMaterial3D
var _de := 0.0
var _a := 0.0
var _gira := -1.0
var _casilla := 0
var _destello := 0.0
var _garra: Node3D
var _fogonazo: Node3D
var _muestras: Node3D
var _bombillas: Array[StandardMaterial3D] = []
var _fogo := 0.0
var _rafaga := 0.0
var _culatazo := 0.0
var _marcha := 1.0
var _reloj := 0.0


func construir(guante: Material, ribete: Material, manga: Material) -> void:
	var m: Array[Material] = []
	for uno: Material in [guante, ribete, manga]:
		var copia := uno.duplicate() as Material
		copia.set("use_z_clip_scale", false)
		m.append(copia)
	_todo = Node3D.new()
	_todo.scale = Vector3.ONE * TALLA
	add_child(_todo)
	_arma = arma()
	_todo.add_child(_arma)
	_tambor = _arma.get_node("Ruleta/Tambor")
	_brillo = _arma.get_meta("brillo")
	_agua = _arma.get_meta("agua")
	_bombillas = _arma.get_meta("bombillas")
	_garra = _arma.get_node("Garra")
	_fogonazo = _arma.get_node("Fogonazo")
	_muestras = _arma.get_node("Muestras")
	for i in 3:
		_aros.append(_arma.get_node("Aro%d" % i) as Node3D)
		_arcos.append(_arma.get_node("Arco%d" % i) as MeshInstance3D)
	_mano(_todo, m, Vector3(0.035, -0.12, 0.13), Vector3(0.4, -0.62, 0.68))
	_mano(_todo, m, Vector3(-0.06, -0.1, -0.13), Vector3(-0.5, -0.6, 0.62))
	animar(0.0)


## Bloque a lo largo de Z con las esquinas achaflanadas. Cada corte es [z, medio ancho arriba, medio ancho abajo, techo, suelo].
static func _bloque(padre: Node3D, color: Color, cortes: Array, x := 0.0, tela := "plastico") -> void:
	var aros: Array[PackedVector3Array] = []
	for c: Array in cortes:
		var esquinas := [Vector3(x + c[1], c[3], c[0]), Vector3(x - c[1], c[3], c[0]), Vector3(x - c[2], c[4], c[0]), Vector3(x + c[2], c[4], c[0])]
		var aro := PackedVector3Array()
		for i in 4:
			var e: Vector3 = esquinas[i]
			for otra: Vector3 in [esquinas[(i + 3) % 4], esquinas[(i + 1) % 4]]:
				aro.append(e.move_toward(otra, minf(0.017, e.distance_to(otra) * 0.3)))
		aros.append(aro)
	var p: Array = cortes[0]
	var u: Array = cortes[-1]
	Vaca._facetas(padre, color, aros, Vector3(x, (p[3] + p[4]) / 2.0, p[0]), Vector3(x, (u[3] + u[4]) / 2.0, u[0]), [], tela)


## El arma sola, apuntando a -Z. También se usa en el campo de pruebas.
static func arma() -> Node3D:
	var t := Node3D.new()
	var blanco := Color("e4eaee")
	var metal := Color("3b4652")
	var verde := Color("6f7a34")
	var acero := Desatascador._color(Color("aeb8c2"), "metal")
	var brillo := Croqueta.luz(APAGADO)
	t.set_meta("brillo", brillo)
	# Chasis: cuña blanca por encima, metal oscuro por debajo y una raya de luz en medio
	_bloque(t, blanco, [[0.17, 0.05, 0.074, 0.062, 0.0], [0.1, 0.062, 0.084, 0.078, 0.0], [-0.09, 0.056, 0.074, 0.07, 0.0], [-0.17, 0.03, 0.05, 0.036, 0.0]], 0.0, "placas")
	_bloque(t, metal, [[0.165, 0.07, 0.045, -0.008, -0.062], [-0.09, 0.07, 0.045, -0.008, -0.066], [-0.175, 0.045, 0.028, -0.008, -0.04]])
	Radiocasete._caja(t, brillo, Vector3(0.147, 0.008, 0.25), Vector3(0, -0.004, 0.035))
	# Junta entre placas y tornillos
	for lado: float in [-1.0, 1.0]:
		Radiocasete._caja(t, Desatascador._color(Color("a9b4bd")), Vector3(0.003, 0.002, 0.1), Vector3(0.034 * lado, 0.0785, 0.05)).rotation.x = -0.02
		for z: float in [0.012, 0.09]:
			Gallina._bulto(t, Desatascador._color(metal, "metal"), Vector3(0.005, 0.003, 0.005), Vector3(0.026 * lado, 0.078, z))
	# Trasera: rejilla de luz metida en un marco oscuro
	var culo := Node3D.new()
	culo.position = Vector3(0, 0.031, 0.172)
	t.add_child(culo)
	Radiocasete._caja(culo, Desatascador._color(metal, "metal"), Vector3(0.1, 0.046, 0.008), Vector3.ZERO)
	for i in 5:
		Radiocasete._caja(culo, brillo, Vector3(0.011, 0.034, 0.006), Vector3(-0.036 + 0.018 * i, 0, 0.003)).rotation.z = -0.3
	# Franja naranja de aviso por el lomo
	Radiocasete._caja(t, Desatascador._color(Color("ff7a1f"), "plastico"), Vector3(0.016, 0.004, 0.09), Vector3(0, 0.077, 0.05)).rotation.x = -0.02
	for lado: float in [-1.0, 1.0]:
		# Aletas y tomas de aire
		_bloque(t, Color("ff7a1f"), [[0.13, 0.004, 0.008, 0.103, 0.05], [0.02, 0.003, 0.008, 0.072, 0.05]], 0.05 * lado)
		for i in 3:
			Radiocasete._caja(t, brillo, Vector3(0.004, 0.022, 0.012), Vector3(0.0775 * lado, 0.034, 0.075 - 0.03 * i)).rotation = Vector3(0.45, 0, -0.27 * lado)
	# Torreta verde militar: esfera de presión, tira de testigos y antenas
	var torre: Array[PackedVector3Array] = []
	for c: Array in [[0.065, 0.045, 0.05], [0.105, 0.03, 0.034]]:
		torre.append(PackedVector3Array([Vector3(c[1], c[0], -0.05 - c[2]), Vector3(-c[1], c[0], -0.05 - c[2]), Vector3(-c[1], c[0], -0.05 + c[2]), Vector3(c[1], c[0], -0.05 + c[2])]))
	Vaca._facetas(t, verde, torre, Vector3(0, 0.07, -0.05), Vector3(0, 0.105, -0.05), [], "metal")
	var frente := Node3D.new()
	frente.position = Vector3(0, 0.086, -0.006)
	frente.rotation.x = -0.38
	t.add_child(frente)
	Radiocasete._disco(frente, Desatascador._color(Color("d9d6b0")), 0.016, 0.004, Vector3(0, 0.01, 0))
	Radiocasete._palo(frente, Croqueta.luz(Color("d3202b")), Vector3(0, 0.008, 0.003), Vector3(0.009, 0.016, 0.003), 0.0025)
	Radiocasete._caja(frente, Desatascador._color(metal, "metal"), Vector3(0.078, 0.013, 0.012), Vector3(0, -0.013, 0.004))
	for i in 7:
		Radiocasete._caja(frente, brillo, Vector3(0.007, 0.007, 0.003), Vector3(-0.031 + 0.0103 * i, -0.013, 0.0095))
	for lado: float in [-1.0, 1.0]:
		Radiocasete._palo(t, acero, Vector3(0.018 * lado, 0.1, -0.05), Vector3(0.095 * lado, 0.32, -0.075), 0.006)
		Gallina._bulto(t, brillo, Vector3.ONE * 0.01, Vector3(0.095 * lado, 0.322, -0.075))
	for i in 3:
		var arco := Radiocasete._poner(t, ImmediateMesh.new(), Croqueta.luz(Color("5a7dff") if i else Color("e8f0ff")), Vector3(0, 0, -0.066))
		arco.name = "Arco%d" % i
		(arco.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	# Emisor: núcleo de luz, tres aros sueltos y la cabeza en garra. Va alto para que se vea
	Vaca._prisma(t, metal, Vector3(0, 0.03, -0.14), Vector3(0, 0.03, -0.2), 0.062, 0.05, 6)
	Radiocasete._poner(t, _tubo(0.022, 0.25), brillo, Vector3(0, 0.03, -0.32)).rotation.x = PI / 2.0
	for i in 3:
		var aro := Node3D.new()
		aro.name = "Aro%d" % i
		t.add_child(aro)
		var toro := TorusMesh.new()
		toro.inner_radius = 0.07 + 0.004 * i
		toro.outer_radius = 0.092 + 0.004 * i
		toro.rings = 16
		toro.ring_segments = 5
		Radiocasete._poner(aro, toro, Desatascador._color(blanco if i != 1 else Color("ff7a1f"), "plastico"), Vector3.ZERO).rotation.x = PI / 2.0
	# Seis cañones en corro, que giran como los de una ametralladora
	var garra := Node3D.new()
	garra.name = "Garra"
	garra.position.y = BOCA.y
	t.add_child(garra)
	for i in 6:
		var d := Vector3.UP.rotated(Vector3.BACK, TAU * i / 6.0)
		Vaca._prisma(garra, metal, Vector3(0, 0, -0.18) + d * 0.046, Vector3(0, 0, -0.41) + d * 0.05, 0.013, 0.013, 6)
		Vaca._prisma(garra, Color("ff7a1f") if i % 2 else blanco, Vector3(0, 0, -0.4) + d * 0.05, Vector3(0, 0, BOCA.z) + d * 0.053, 0.018, 0.021, 6)
		Vaca._prisma(garra, metal.darkened(0.5), Vector3(0, 0, BOCA.z) + d * 0.053, Vector3(0, 0, BOCA.z - 0.002) + d * 0.053, 0.012, 0.008, 6)
	Gallina._bulto(t, brillo, Vector3.ONE * 0.032, Vector3(0, 0.03, -0.45))
	# Fogonazo: estrella de luz que solo se ve al soltar una rata
	var fogonazo := Node3D.new()
	fogonazo.name = "Fogonazo"
	fogonazo.position = BOCA
	fogonazo.visible = false
	t.add_child(fogonazo)
	for i in 4:
		var punta := PrismMesh.new()
		punta.size = Vector3(0.05, 0.15, 0.012)
		var giro := TAU * i / 4.0
		Radiocasete._poner(fogonazo, punta, brillo, Vector3.UP.rotated(Vector3.BACK, giro) * 0.09).rotation.z = giro
	# Depósito a la izquierda: cápsula de cristal con una muestra de lo que toca flotando dentro
	var agua := Croqueta.luz(APAGADO)
	agua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	t.set_meta("agua", agua)
	var tanque := Vector3(-0.122, 0.045, 0.03)
	Radiocasete._poner(t, _tubo(0.045, 0.14), agua, tanque).rotation.x = PI / 2.0
	for z: float in [0.078, -0.078]:
		Radiocasete._poner(t, _tubo(0.05, 0.02), Desatascador._color(metal, "metal"), tanque + Vector3(0, 0, z)).rotation.x = PI / 2.0
		Radiocasete._poner(t, _tubo(0.0525, 0.007), Desatascador._color(Color("ff7a1f"), "plastico"), tanque + Vector3(0, 0, z)).rotation.x = PI / 2.0
	Radiocasete._poner(t, _tubo(0.036, 0.004), Desatascador._color(blanco), tanque + Vector3(0, 0, 0.089)).rotation.x = PI / 2.0
	Radiocasete._poner(t, _tubo(0.014, 0.006), brillo, tanque + Vector3(0, 0, 0.091)).rotation.x = PI / 2.0
	Radiocasete._caja(t, Croqueta.luz(Color.WHITE), Vector3(0.004, 0.003, 0.1), tanque + Vector3(-0.012, 0.0445, 0))
	var muestras := Node3D.new()
	muestras.name = "Muestras"
	muestras.position = tanque
	t.add_child(muestras)
	var bichos: Array[Node3D] = [Rata.dibujar(), Rayo.flecha(COLOR[1]), Experimento.botijo()]
	for i in 3:
		var hueco := Node3D.new()
		muestras.add_child(hueco)
		bichos[i].scale = Vector3.ONE * [0.27, 0.07, 0.073][i]
		bichos[i].position = [Vector3(0, 0.004, 0.0), Vector3(0, 0, -0.011), Vector3(0, -0.032, 0)][i]
		hueco.add_child(bichos[i])
	# Tubo corrugado, del depósito al morro
	var antes := Vector3(-0.122, 0.045, -0.05)
	for i in range(1, 12):
		var a := PI * i / 11.0
		var p := Vector3(-0.122 - 0.075 * sin(a) + 0.08 * i / 11.0, 0.045 + 0.03 * sin(a) - 0.03 * i / 11.0, lerpf(-0.05, -0.18, i / 11.0))
		Vaca._prisma(t, Color("9aa5ae") if i % 2 else Color("c6ced4"), antes, p, 0.024 if i % 2 else 0.019, 0.019 if i % 2 else 0.024, 8)
		antes = p
	Radiocasete._palo(t, Desatascador._color(metal, "metal"), Vector3(0.02, -0.06, 0.1), Vector3(0.035, -0.18, 0.135), 0.036)
	_ruleta(t, brillo)
	return t


static func _tubo(radio: float, largo: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = radio
	c.bottom_radius = radio
	c.height = largo
	c.radial_segments = 18
	c.rings = 1
	return c


## La ruleta: un tambor de seis casillas de luz dentro de una carcasa con ventana, que solo deja
## ver la que toca.
static func _ruleta(t: Node3D, brillo: Material) -> void:
	var r := Node3D.new()
	r.name = "Ruleta"
	r.position = Vector3(0.19, 0.05, 0.1)
	# Deshace el giro del arma para quedar recta y de frente al que mira
	r.basis = Basis.from_euler(GIRO * PI / 180.0).inverse() * Basis(Vector3.RIGHT, -0.06)
	r.scale = Vector3.ONE * 0.82
	t.add_child(r)
	var hondo := CASILLA.y / 2.0 / tan(PI / CARAS)
	var marco := Desatascador._color(Color("e4eaee"), "placas")
	var tambor := Node3D.new()
	tambor.name = "Tambor"
	tambor.position.z = -hondo
	r.add_child(tambor)
	for i in CARAS:
		var cara := Node3D.new()
		cara.rotation.x = TAU * i / CARAS
		tambor.add_child(cara)
		var color: Color = COLOR[i % 3]
		Radiocasete._caja(cara, Croqueta.luz(color), Vector3(CASILLA.x, CASILLA.y - 0.004, 0.004), Vector3(0, 0, hondo - 0.002))
		Radiocasete._caja(cara, Croqueta.luz(color.lightened(0.55)), Vector3(CASILLA.x - 0.014, CASILLA.y - 0.018, 0.002), Vector3(0, 0, hondo))
		var d := Node3D.new()
		d.position = Vector3(0, 0, hondo + 0.002)
		cara.add_child(d)
		match i % 3:
			0: _boli_rata(d, Vector2.ZERO, 0.98)
			1:
				_boli_monigote(d, Vector2(-0.042, 0.004), 0.95)
				_trazo(d, [Vector2(-0.014, 0), Vector2(0.02, 0)])
				_trazo(d, [Vector2(0.01, 0.01), Vector2(0.022, 0), Vector2(0.01, -0.01)])
				_boli_monigote(d, Vector2(0.046, -0.022), 0.38)
			2: _boli_botijo(d, Vector2.ZERO, 0.92)
	# Carcasa blanca alrededor del tambor, abierta solo por delante
	var fuera := hondo + 0.034
	var tablas := 10
	for i in tablas:
		var a := deg_to_rad(lerpf(33.0, 327.0, (i + 0.5) / tablas))
		var tabla := Radiocasete._caja(r, marco, Vector3(0.172, 2.0 * fuera * tan(deg_to_rad(294.0 / tablas / 2.0)) + 0.003, 0.008), Vector3(0, sin(a) * fuera, cos(a) * fuera - hondo))
		tabla.rotation.x = -a
	for lado: float in [-1.0, 1.0]:
		Radiocasete._poner(r, _tubo(fuera + 0.006, 0.012), marco, Vector3(0.092 * lado, 0, -hondo)).rotation.z = PI / 2.0
		Radiocasete._poner(r, _tubo(fuera * 0.72, 0.016), Desatascador._color(Color("ff7a1f"), "plastico"), Vector3(0.092 * lado, 0, -hondo)).rotation.z = PI / 2.0
		Radiocasete._poner(r, _tubo(fuera * 0.55, 0.02), brillo, Vector3(0.092 * lado, 0, -hondo)).rotation.z = PI / 2.0
	# Ventana: marco recto con un filo naranja por dentro
	var naranja := Desatascador._color(Color("ff7a1f"), "plastico")
	var z := 0.026
	var alto := CASILLA.y / 2.0
	for lado: float in [-1.0, 1.0]:
		Radiocasete._caja(r, marco, Vector3(0.21, 0.026, 0.026), Vector3(0, (alto + 0.013) * lado, z))
		Radiocasete._caja(r, marco, Vector3(0.026, CASILLA.y + 0.052, 0.026), Vector3(0.092 * lado, 0, z))
		Radiocasete._caja(r, naranja, Vector3(0.166, 0.005, 0.02), Vector3(0, (alto - 0.001) * lado, z))
		Radiocasete._caja(r, naranja, Vector3(0.005, CASILLA.y, 0.02), Vector3(0.0805 * lado, 0, z))
		# Flechas que señalan la casilla
		var flecha := PrismMesh.new()
		flecha.size = Vector3(0.026, 0.02, 0.008)
		Radiocasete._poner(r, flecha, Croqueta.luz(Color("ff3b2f")), Vector3(0.082 * lado, 0, z + 0.013)).rotation.z = PI / 2.0 * lado
	# Bombillas de casino, encendidas a turnos
	var bombillas: Array[StandardMaterial3D] = [Croqueta.luz(Color.WHITE), Croqueta.luz(Color.WHITE)]
	t.set_meta("bombillas", bombillas)
	for lado: float in [-1.0, 1.0]:
		for i in 8:
			Gallina._bulto(r, bombillas[(i + int(lado > 0.0)) % 2], Vector3(0.0075, 0.0075, 0.005), Vector3(-0.0875 + 0.025 * i, (alto + 0.013) * lado, z + 0.013))
	# Eje que la une al arma
	Radiocasete._poner(r, _tubo(0.03, 0.06), Desatascador._color(Color("aeb8c2"), "metal"), Vector3(-0.115, -0.01, -hondo)).rotation.z = PI / 2.0


static func _trazo(padre: Node3D, puntos: Array, cerrado := false) -> void:
	var n := puntos.size()
	for i in (n if cerrado else n - 1):
		var a: Vector2 = puntos[i]
		var b: Vector2 = puntos[(i + 1) % n]
		var p := Radiocasete._caja(padre, Croqueta.luz(TINTA), Vector3(0.0036, a.distance_to(b) + 0.003, 0.001), Vector3((a.x + b.x) / 2.0, (a.y + b.y) / 2.0, 0))
		p.rotation.z = (b - a).angle() - PI / 2.0


static func _aro(padre: Node3D, c: Vector2, rx: float, ry: float) -> void:
	var p := []
	for i in 12:
		p.append(c + Vector2(cos(TAU * i / 12.0) * rx, sin(TAU * i / 12.0) * ry))
	_trazo(padre, p, true)


static func _boli_rata(d: Node3D, c: Vector2, k: float) -> void:
	_aro(d, c + Vector2(0.008, -0.002) * k, 0.036 * k, 0.022 * k)
	_trazo(d, [c + Vector2(-0.024, 0.012) * k, c + Vector2(-0.058, -0.006) * k, c + Vector2(-0.024, -0.016) * k])
	_aro(d, c + Vector2(-0.022, 0.022) * k, 0.011 * k, 0.012 * k)
	_aro(d, c + Vector2(-0.036, 0.004) * k, 0.003 * k, 0.003 * k)
	_trazo(d, [c + Vector2(-0.05, -0.01) * k, c + Vector2(-0.05, -0.024) * k, c + Vector2(-0.042, -0.012) * k])
	_trazo(d, [c + Vector2(0.044, -0.004) * k, c + Vector2(0.058, 0.012) * k, c + Vector2(0.054, 0.028) * k, c + Vector2(0.066, 0.036) * k])
	for x: float in [-0.012, 0.004, 0.018, 0.03]:
		_trazo(d, [c + Vector2(x, -0.021) * k, c + Vector2(x - 0.004, -0.038) * k])


static func _boli_monigote(d: Node3D, c: Vector2, k: float) -> void:
	_aro(d, c + Vector2(0, 0.034) * k, 0.015 * k, 0.015 * k)
	_trazo(d, [c + Vector2(0, 0.018) * k, c + Vector2(0, -0.018) * k])
	_trazo(d, [c + Vector2(-0.018, -0.002) * k, c + Vector2(0, 0.01) * k, c + Vector2(0.018, -0.002) * k])
	_trazo(d, [c + Vector2(-0.014, -0.046) * k, c + Vector2(0, -0.018) * k, c + Vector2(0.014, -0.046) * k])


static func _boli_botijo(d: Node3D, c: Vector2, k: float) -> void:
	_aro(d, c + Vector2(0, -0.006) * k, 0.036 * k, 0.03 * k)
	_trazo(d, [c + Vector2(0.018, 0.018) * k, c + Vector2(0.042, 0.042) * k, c + Vector2(0.03, 0.008) * k])
	_trazo(d, [c + Vector2(-0.022, 0.016) * k, c + Vector2(-0.034, 0.034) * k, c + Vector2(-0.022, 0.038) * k, c + Vector2(-0.01, 0.022) * k])
	_trazo(d, [c + Vector2(-0.012, 0.024) * k, c + Vector2(-0.006, 0.048) * k, c + Vector2(0.008, 0.046) * k, c + Vector2(0.012, 0.024) * k])
	for x: float in [-0.012, 0.012]:
		_aro(d, c + Vector2(x, 0.002) * k, 0.005 * k, 0.006 * k)
		_trazo(d, [c + Vector2(x, -0.034) * k, c + Vector2(x, -0.05) * k, c + Vector2(x - 0.01, -0.052) * k])


static func suelta() -> Node3D:
	var t := Node3D.new()
	var a := arma()
	a.scale = Vector3.ONE * 1.35
	a.position.y = -0.06
	t.add_child(a)
	return t


func _mano(padre: Node3D, m: Array[Material], donde: Vector3, hacia: Vector3) -> void:
	hacia = hacia.normalized()
	Gallina._bulto(padre, m[0], Vector3(0.048, 0.05, 0.056), donde)
	Gallina._bulto(padre, m[0], Vector3(0.022, 0.036, 0.024), donde + Vector3(-0.02 * signf(hacia.x), 0.04, 0.022))
	for a: Array in [[m[1], 0.048, 0.052, 0.045, 0.064], [m[2], 0.057, 0.085, 0.5, 0.325]]:
		var c := CylinderMesh.new()
		c.bottom_radius = a[1]
		c.top_radius = a[2]
		c.height = a[3]
		c.radial_segments = 10
		Radiocasete._poner(padre, c, a[0], donde + hacia * a[4]).quaternion = Quaternion(Vector3.UP, hacia)


## Da la coz. Dispara siempre lo que ha elegido la ruleta.
func disparar() -> float:
	_marcha = 6.0
	if toca == 0:
		# Ráfaga: una sacudida corta por rata
		_culatazo = 0.6
		_rafaga = 1.0
		_fogo = 0.045
		_fogonazo.rotation.z = randf() * TAU
		_fogonazo.scale = Vector3.ONE * randf_range(0.8, 1.25)
	else:
		_culatazo = 1.0
	return 0.0


## Echa a rodar la ruleta para que se pare en `cual`. Devuelve lo que tarda.
func girar(cual: int) -> float:
	toca = cual
	var paso_casilla := TAU / CARAS
	_de = fposmod(_a, TAU)
	# La casilla i está de frente cuando el tambor ha girado -i pasos; las dos valen
	var fin := -paso_casilla * (cual + 3 * (randi() % 2))
	_a = fin + TAU * VUELTAS
	while _a - _de < TAU * (VUELTAS - 0.5):
		_a += TAU
	_gira = 0.0
	_casilla = roundi(_de / paso_casilla)
	return RULETA


func cancelar() -> void:
	_culatazo = 0.0
	if _gira >= 0.0:
		_gira = -1.0
		_tambor.rotation.x = _a


func boca() -> Vector3:
	return transform * (_todo.transform * BOCA)


func animar(delta: float) -> void:
	_reloj += delta
	_culatazo = move_toward(_culatazo, 0.0, delta * 2.1)
	_destello = move_toward(_destello, 0.0, delta * 2.2)
	_marcha = move_toward(_marcha, 4.0 if _gira >= 0.0 else 1.0, delta * 6.0)
	var color: Color = COLOR[toca]
	if _gira >= 0.0:
		_gira += delta
		# Sale lanzada y se va frenando, con un tironcito al encajar
		var k := clampf(_gira / RULETA, 0.0, 1.0)
		var angulo := lerpf(_de, _a, 1.0 - pow(1.0 - k, 2.6)) + 0.09 * sin(k * PI * 6.0) * smoothstep(0.8, 0.95, k) * (1.0 - k) * 6.0
		_tambor.rotation.x = angulo
		var va := roundi(angulo / (TAU / CARAS))
		if va != _casilla:
			_casilla = va
			paso.emit()
		color = COLOR[posmod(-va, 3)]
		if k >= 1.0:
			_gira = -1.0
			_destello = 1.0
			elegido.emit()
	elif quedan <= 0:
		color = Color("39434d")
	_brillo.albedo_color = color.lerp(Color.WHITE, 0.25 + 0.6 * _destello + 0.12 * sin(_reloj * 5.0))
	_agua.albedo_color = Color(color, 0.26)
	for i in 3:
		var aro := _aros[i]
		aro.position = Vector3(0, 0.03, -0.235 - 0.05 * i - 0.006 * sin(_reloj * 3.0 * _marcha + i * 2.0))
		aro.rotation = Vector3(0.12 * sin(_reloj * 2.0 + i), 0.12 * cos(_reloj * 2.3 + i), (1.0 if i != 1 else -1.0) * _reloj * 1.2)
		aro.scale = Vector3.ONE * (1.0 + 0.05 * _marcha * 0.3 * sin(_reloj * 6.0 - i))
	_rafaga = move_toward(_rafaga, 0.0, delta * 1.6)
	_garra.rotate_z(-(0.7 + 20.0 * minf(_rafaga * 1.4, 1.0) + (5.0 if _gira >= 0.0 else 0.0)) * delta)
	_fogo -= delta
	_fogonazo.visible = _fogo > 0.0
	for i in 3:
		var hueco := _muestras.get_child(i) as Node3D
		hueco.visible = i == toca and _gira < 0.0
		# A lo largo de la cápsula, meciéndose como en formol: de través no cabe. El botijo, de pie
		hueco.rotation = Vector3(0, _reloj * 1.3, 0.06 * sin(_reloj * 2.1)) if i == 2 else Vector3(0.05 * sin(_reloj * 1.7), 0.05 * sin(_reloj * 1.1), 0.55 * sin(_reloj * 0.9))
	Rata.enroscar(_muestras.get_child(0).get_child(0), _reloj, 1.5 + 2.0 * _rafaga)
	var turno := int(_reloj * (12.0 if _gira >= 0.0 or _destello > 0.0 else 2.0)) % 2
	for i in 2:
		_bombillas[i].albedo_color = Color("fff6c0") if i == turno or _destello > 0.5 else Color("a8742a")
	_chispear()
	var c := _culatazo * _culatazo * (0.45 if toca == 0 else 0.6)
	var tiembla := 0.0016 * (_marcha - 1.0)
	_todo.position = SITIO + Vector3(tiembla * sin(_reloj * 53.0), 0.003 * sin(_reloj * 2.0) + tiembla * sin(_reloj * 67.0) + 0.06 * c, 0.17 * c)
	_todo.rotation = GIRO * (PI / 180.0) + Vector3(0.6 * c, 0, 0.05 * sin(_reloj * 40.0) * c)


## El arco entre las antenas sube, se rompe y vuelve a empezar abajo.
func _chispear() -> void:
	var sube := fmod(_reloj * (0.9 + 0.5 * _marcha), 1.0)
	for i in _arcos.size():
		var malla := _arcos[i].mesh as ImmediateMesh
		malla.clear_surfaces()
		if i > 0 and _marcha < 1.5 and i == 2:
			continue
		var k := lerpf(0.25, 0.98, fposmod(sube + 0.33 * i, 1.0) if _marcha > 1.5 else sube)
		var x := lerpf(0.018, 0.095, k)
		var y := lerpf(0.1, 0.32, k)
		var grueso := 0.004 if i == 0 else 0.009
		malla.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for p in 9:
			var u := p / 8.0
			var salto := randf_range(-0.014, 0.014) if p > 0 and p < 8 else 0.0
			var punto := Vector3(lerpf(-x, x, u), y + salto + 0.02 * sin(u * PI), 0.001 * (2 - i))
			malla.surface_add_vertex(punto + Vector3(0, grueso, 0))
			malla.surface_add_vertex(punto - Vector3(0, grueso, 0))
		malla.surface_end()
