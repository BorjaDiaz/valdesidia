@tool
class_name Churrera
extends Node3D
## La churrera de feria en primera persona: tolva llena de masa, boquilla de estrella y una manivela
## que la mano izquierda gira mientras dispara. Con el secundario lleva chocolate hirviendo.

const SITIO := Vector3(0.2, -0.185, -0.6)
const TALLA := 0.74
const GIRO := Vector3(6.0, 9.0, 0.0)
const BOCA := Vector3(0, 0, -0.275)
const EJE := Vector3(-0.075, 0.0, 0.075)   ## Centro de la manivela
const BRAZO := 0.062
const CAMBIO := 0.5

var quedan := 0
var con_chocolate := false
var _pide_chocolate := false
var _todo: Node3D
var _maquina: Node3D
var _manivela: Node3D
var _izquierda: Node3D
var _gira := 0.0
var _rapidez := 0.0
var _dando := 0.0                  ## Segundos que le quedan de estar disparando
var _golpe := 0.0
var _t := -1.0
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
	_maquina = maquina()
	_todo.add_child(_maquina)
	_manivela = _maquina.get_node("Manivela")
	_mano(_todo, m, Vector3(0.03, -0.085, 0.13), Vector3(0.4, -0.62, 0.68))
	_izquierda = Node3D.new()
	_todo.add_child(_izquierda)
	_mano(_izquierda, m, Vector3.ZERO, Vector3(-0.5, -0.62, 0.55))
	animar(0.0)


## La máquina sola, apuntando a -Z. También se usa en el suelo y en el campo de pruebas.
static func maquina() -> Node3D:
	var t := Node3D.new()
	var acero := Color("c3c9d0")
	var rojo := Color("c9302b")
	var crema := Color("f6ead0")
	# Cañón de rayas y boquilla de estrella
	Pintura.torno(t, Pintura.rayas(), [[0.152, 0.062], [0.147, 0.067], [-0.175, 0.067], [-0.18, 0.062]], 16)
	Vaca._prisma(t, acero, Vector3(0, 0, 0.165), Vector3(0, 0, 0.148), 0.05, 0.073, 14, "metal")
	Vaca._prisma(t, acero, Vector3(0, 0, -0.178), Vector3(0, 0, -0.2), 0.075, 0.075, 14, "metal")
	Vaca._prisma(t, acero, Vector3(0, 0, -0.2), Vector3(0, 0, BOCA.z), 0.066, 0.036, 14, "metal")
	Radiocasete._caja(t, Desatascador._color(Color("2a2422")), Vector3(0.034, 0.013, 0.006), BOCA)
	Radiocasete._caja(t, Desatascador._color(Color("2a2422")), Vector3(0.034, 0.013, 0.006), BOCA).rotation.z = PI / 3.0
	Radiocasete._caja(t, Desatascador._color(Color("2a2422")), Vector3(0.034, 0.013, 0.006), BOCA).rotation.z = -PI / 3.0
	# Tolva
	Vaca._prisma(t, acero, Vector3(0, 0.05, -0.02), Vector3(0, 0.085, -0.02), 0.045, 0.05, 14, "metal")
	Vaca._prisma(t, acero.lightened(0.15), Vector3(0, 0.085, -0.02), Vector3(0, 0.175, -0.02), 0.05, 0.112, 14, "metal")
	Vaca._prisma(t, rojo, Vector3(0, 0.172, -0.02), Vector3(0, 0.187, -0.02), 0.118, 0.118, 14, "plastico")
	for chocolate: bool in [false, true]:
		var masa := Node3D.new()
		masa.name = "Chocolate" if chocolate else "Masa"
		masa.position = Vector3(0, 0.187, -0.02)
		masa.visible = not chocolate
		t.add_child(masa)
		var tono := Color(Chocolate.COLORES[0]) if chocolate else Color("f2d79b")
		var bulto := Desatascador._color(tono, "masa")
		if chocolate:
			Gallina._bulto(masa, bulto, Vector3(0.105, 0.012, 0.105), Vector3.ZERO)
			for i in 4:
				var burbuja := Gallina._bulto(masa, Desatascador._color(tono.lightened(0.12)), Vector3.ONE * 0.02, Vector3(0.055, 0.01, 0).rotated(Vector3.UP, i * 1.7))
				burbuja.name = "Burbuja%d" % i
		else:
			# Pegote en espiral, como un helado
			for i in 3:
				var r: float = [0.1, 0.072, 0.04][i]
				Gallina._bulto(masa, Desatascador._color(tono.darkened(0.05 * (2 - i)), "masa"), Vector3(r, 0.024, r), Vector3(0.008 * i, 0.004 + 0.026 * i, 0))
			Gallina._bulto(masa, bulto, Vector3(0.014, 0.024, 0.014), Vector3(0.022, 0.076, 0))
	# Cartel de feria, mirando a quien la lleva
	var placa := Node3D.new()
	placa.position = Vector3(0, 0.12, 0.105)
	placa.rotation.x = -0.42
	t.add_child(placa)
	Radiocasete._caja(placa, Desatascador._color(rojo, "plastico"), Vector3(0.19, 0.066, 0.01), Vector3.ZERO)
	Radiocasete._letras(placa, "CHURROS", 64, 0.00062, Color("ffe27a"), Vector3(0, -0.001, 0.0065))
	for i in 12:
		var x := -0.0875 + 0.035 * (i % 6)
		var luz := Gallina._bulto(placa, Croqueta.luz(Color("ffd83a")), Vector3.ONE * 0.0065, Vector3(x, 0.03 if i < 6 else -0.03, 0.007))
		luz.name = "Luz%d" % i
	Radiocasete._palo(t, Desatascador._color(acero, "metal"), Vector3(0, 0.06, 0.09), Vector3(0, 0.11, 0.1), 0.02)
	# Empuñadura y manivela
	Radiocasete._palo(t, Desatascador._color(Color("6a4a32"), "madera"), Vector3(0.02, -0.05, 0.1), Vector3(0.03, -0.15, 0.13), 0.034)
	var manivela := Node3D.new()
	manivela.name = "Manivela"
	manivela.position = EJE
	t.add_child(manivela)
	Radiocasete._palo(manivela, Desatascador._color(acero, "metal"), Vector3(0.02, 0, 0), Vector3(-0.02, 0, 0), 0.02)
	Radiocasete._palo(manivela, Desatascador._color(acero, "metal"), Vector3(-0.02, 0, 0), Vector3(-0.02, BRAZO, 0), 0.015)
	Radiocasete._palo(manivela, Desatascador._color(Color("6a4a32"), "madera"), Vector3(-0.015, BRAZO, 0), Vector3(-0.075, BRAZO, 0), 0.022)
	return t


## Con unos churros al lado, para recogerla y para el campo de pruebas.
static func suelta() -> Node3D:
	var t := Node3D.new()
	var m := maquina()
	m.scale = Vector3.ONE * 1.6
	t.add_child(m)
	for i in 3:
		var c := Churro.pieza(i == 1)
		c.position = Vector3(0.26, -0.1 + 0.045 * (i % 2), -0.06 + 0.06 * i)
		c.rotation.y = 0.3 * i
		c.scale = Vector3.ONE * 1.4
		t.add_child(c)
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


## Se llama en cada churro o trago: mientras no pare, sigue dándole a la manivela.
func dar() -> float:
	_dando = 0.14
	_golpe = 1.0
	return 0.0


func cambiar(si: bool) -> float:
	_pide_chocolate = si
	_t = 0.0
	return CAMBIO


func cancelar() -> void:
	_t = -1.0
	con_chocolate = _pide_chocolate
	_dando = 0.0


func boca() -> Vector3:
	return transform * (_todo.transform * BOCA)


func animar(delta: float) -> void:
	_reloj += delta
	_dando = maxf(_dando - delta, 0.0)
	_golpe = move_toward(_golpe, 0.0, delta * 14.0)
	var baja := 0.0
	if _t >= 0.0:
		_t += delta
		baja = sin(clampf(_t / CAMBIO, 0.0, 1.0) * PI)
		if _t > CAMBIO * 0.5:
			con_chocolate = _pide_chocolate
		if _t >= CAMBIO:
			_t = -1.0
	_rapidez = lerpf(_rapidez, 21.0 if _dando > 0.0 else 0.0, 1.0 - exp(-14.0 * delta))
	_gira += _rapidez * delta
	var fuerza := clampf(_rapidez / 21.0, 0.0, 1.0)
	_todo.position = SITIO + Vector3(0.004 * sin(_reloj * 47.0) * fuerza, 0.003 * sin(_reloj * 2.0) + 0.005 * sin(_reloj * 61.0) * fuerza - 0.2 * baja, 0.018 * _golpe)
	_todo.rotation = GIRO * (PI / 180.0) + Vector3(0.03 * _golpe - 0.25 * baja, 0, 0.018 * sin(_gira))
	_manivela.rotation.x = -_gira
	_izquierda.position = EJE + Vector3(-0.055, BRAZO, 0).rotated(Vector3.RIGHT, -_gira)
	var masa := _maquina.get_node("Masa") as Node3D
	var choco := _maquina.get_node("Chocolate") as Node3D
	masa.visible = not con_chocolate and quedan > 0
	choco.visible = con_chocolate and quedan > 0
	masa.rotation.y = _gira * 0.25
	masa.scale = Vector3(1.0, 1.0 + 0.12 * sin(_reloj * 33.0) * fuerza, 1.0)
	for i in 4:
		var b := choco.get_node("Burbuja%d" % i) as Node3D
		b.scale = Vector3.ONE * maxf(0.024 * absf(sin(_reloj * (2.2 + 3.0 * fuerza) + i * 1.9)), 0.001)
	var placa_luz := int(_reloj * (12.0 if fuerza > 0.3 else 2.5))
	for luz: Node3D in _maquina.find_children("Luz*", "MeshInstance3D", true, false):
		var i := int(String(luz.name).trim_prefix("Luz"))
		luz.scale = Vector3.ONE * (0.0085 if (i % 6 + i / 6 + placa_luz) % 2 == 0 else 0.0045)
