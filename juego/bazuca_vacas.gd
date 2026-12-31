@tool
class_name BazucaVacas
extends Node3D
## El bazuca de vacas en primera persona. Por la boca asoma la vaca cargada: de cabeza en el disparo
## normal y de culo en el secundario. Se esconde un momento antes del bazucazo.

const SITIO := Vector3(0.16, -0.305, -0.52)
const GIRO := Vector3(7.0, 10.0, 0.0)
const BOCA := Vector3(0, 0, -0.33)
const AGACHAR := 0.16              ## Segundos que se esconde antes del disparo
const RECARGA := 0.65              ## Cuándo asoma la siguiente
const CAMBIO := 0.45
const TALLA_CABEZA := 0.72
const TALLA_CULO := 0.74

var quedan := 0
var de_culo := false
var _tubo: Node3D
var _cabezas: Array[Node3D] = []
var _pellejo: Node3D
var _fuera := 1.0                  ## 0 dentro del tubo, 1 asomada
var _hasta_salir := 0.0
var _t := -1.0
var _culatazo := 0.0
var _cual := 0
var _reloj := 0.0


func construir(guante: Material, ribete: Material, manga: Material) -> void:
	var m: Array[Material] = []
	for uno: Material in [guante, ribete, manga]:
		var copia := uno.duplicate() as Material
		copia.set("use_z_clip_scale", false)
		m.append(copia)
	_tubo = tubo()
	add_child(_tubo)
	for i in 2:
		var c := Vaca.cabeza(false) if i == 0 else Vaca.culo()
		_tubo.add_child(c)
		_cabezas.append(c)
	# Rosca de pellejo que rebosa por la boca cuando va cargada de culo
	_pellejo = Node3D.new()
	_tubo.add_child(_pellejo)
	var aros: Array[PackedVector3Array] = []
	for c: Vector2 in [Vector2(0.03, 0.118), Vector2(0.022, 0.148), Vector2(0.0, 0.162), Vector2(-0.03, 0.152), Vector2(-0.05, 0.12)]:
		var aro := PackedVector3Array()
		for k in 24:
			var a := TAU * k / 24.0
			var r := c.y + 0.006 * sin(a * 7.0 + 1.0)      # pliegues
			aro.append(Vector3(cos(a) * r, sin(a) * r, c.x))
		aros.append(aro)
	Vaca._facetas(_pellejo, Vaca.BLANCO, aros, Vector3(0, 0, 0.03), Vector3(0, 0, -0.05), [], "pelo")
	# Una mano debajo, sujetando, y la otra atrás, en la palanca
	_mano(m, Vector3(-0.105, -0.075, -0.07), Vector3(-0.42, -0.55, 0.72))
	_mano(m, Vector3(0.115, -0.04, 0.12), Vector3(0.45, -0.6, 0.65))
	animar(0.0)


## El tubo solo, apuntando a -Z. También se usa en el suelo y en el campo de pruebas.
static func tubo() -> Node3D:
	var todo := Node3D.new()
	var chapa := Pintura.bazuca()
	var oscuro := Pintura.mat(Color("4b552c"), "metal")
	var franja := Pintura.mat(Color("e8bb30"), "metal")
	var negro := Pintura.mat(Color("2a2a2e"))
	Pintura.torno(todo, chapa, [[0.3, 0.09], [0.295, 0.093], [-0.255, 0.093], [-0.26, 0.09]], 18)
	for z: float in [-0.12, 0.17]:
		_tramo(todo, oscuro, 0.101, 0.101, 0.035, z)
	_tramo(todo, franja, 0.098, 0.098, 0.03, -0.18)
	# Boca y tobera, acampanadas y con el labio gordo
	Pintura.torno(todo, oscuro, [[-0.21, 0.092], [-0.225, 0.099], [-0.285, 0.128], [BOCA.z, 0.131], [BOCA.z - 0.012, 0.137], [BOCA.z - 0.024, 0.131], [BOCA.z - 0.022, 0.124], [BOCA.z + 0.03, 0.112]], 18)
	_tramo(todo, negro, 0.112, 0.112, 0.004, BOCA.z + 0.029)
	Pintura.torno(todo, oscuro, [[0.352, 0.1], [0.36, 0.118], [0.35, 0.124], [0.338, 0.118], [0.29, 0.094]], 18)
	_tramo(todo, negro, 0.1, 0.1, 0.004, 0.353)
	# Mira de hierro
	Radiocasete._caja(todo, negro, Vector3(0.012, 0.05, 0.012), Vector3(0, 0.115, -0.12))
	Gallina._bulto(todo, Croqueta.luz(Color("ff5a3c")), Vector3(0.009, 0.009, 0.009), Vector3(0, 0.143, -0.12))
	# Letrero, mirando a quien lo lleva
	var placa := Node3D.new()
	placa.position = Vector3(0, 0.122, -0.02)
	placa.rotation.x = -1.0
	todo.add_child(placa)
	Radiocasete._caja(placa, franja, Vector3(0.142, 0.06, 0.012), Vector3.ZERO)
	Radiocasete._letras(placa, "RES-PG", 64, 0.00056, Color("232326"), Vector3(0, 0, 0.0075))
	return todo


static func _tramo(padre: Node3D, m: Material, delante: float, detras: float, largo: float, z: float) -> void:
	Pintura.tubo(padre, m, Vector3(0, 0, z - largo / 2.0), Vector3(0, 0, z + largo / 2.0), delante, detras, 18)


static func suelto() -> Node3D:
	var todo := Node3D.new()
	var c := tubo()
	c.scale = Vector3.ONE * 1.5
	c.rotation.x = 0.35
	todo.add_child(c)
	var v := Vaca.cabeza(false)
	v.scale = Vector3.ONE * 0.7
	v.position = BOCA + Vector3(0, 0.02, -0.03)
	c.add_child(v)
	return todo


func _mano(m: Array[Material], donde: Vector3, hacia: Vector3) -> void:
	hacia = hacia.normalized()
	Gallina._bulto(_tubo, m[0], Vector3(0.05, 0.055, 0.065), donde)
	Gallina._bulto(_tubo, m[0], Vector3(0.024, 0.042, 0.026), donde + Vector3(-0.012 * signf(donde.x), 0.05, -0.015))
	for a: Array in [[m[1], 0.05, 0.054, 0.045, 0.068], [m[2], 0.06, 0.085, 0.5, 0.33]]:
		var c := CylinderMesh.new()
		c.bottom_radius = a[1]
		c.top_radius = a[2]
		c.height = a[3]
		c.radial_segments = 10
		Radiocasete._poner(_tubo, c, a[0], donde + hacia * a[4]).quaternion = Quaternion(Vector3.UP, hacia)


## Devuelve los segundos hasta el bazucazo.
func disparar() -> float:
	_t = 0.0
	return AGACHAR


func cambiar(si: bool) -> float:
	de_culo = si
	_hasta_salir = CAMBIO * 0.55
	return CAMBIO


func cancelar() -> void:
	_t = -1.0
	_culatazo = 0.0


func boca() -> Vector3:
	return SITIO + Vector3(-0.03, 0.05, -0.4)


func animar(delta: float) -> void:
	_reloj += delta
	_culatazo = move_toward(_culatazo, 0.0, delta * 1.9)
	var agacha := 0.0
	if _t >= 0.0:
		_t += delta
		agacha = minf(_t / AGACHAR, 1.0)
		if _t >= AGACHAR:
			_t = -1.0
			_culatazo = 1.0
			_fuera = 0.0
			_hasta_salir = RECARGA
	if _hasta_salir > 0.0:
		_hasta_salir -= delta
		_fuera = move_toward(_fuera, 0.0, delta / 0.1)
	else:
		if _fuera <= 0.0:
			_cual = 1 if de_culo else 0
		if quedan > 0:
			_fuera = minf(_fuera + delta / 0.2, 1.0)
		else:
			_fuera = 0.0
	var c := _culatazo * _culatazo
	_tubo.position = SITIO + Vector3(0, 0.05, 0.2) * c + Vector3(0, 0.003 * sin(_reloj * 2.0), 0.015 * agacha)
	_tubo.rotation = GIRO * (PI / 180.0) + Vector3(0.42 * c, 0, 0.05 * sin(_reloj * 40.0) * c)
	var f := _fuera * (1.0 - agacha)
	var bote := f + 0.3 * sin(f * PI)
	# Mira al frente y solo la mueve un poco
	_cabezas[0].visible = _cual == 0 and f > 0.03
	_cabezas[0].position = BOCA + Vector3(0, 0.06 * bote, lerpf(0.25, -0.03, bote))
	_cabezas[0].rotation = Vector3(0.12 + 0.05 * sin(_reloj * 3.0), 0.3 * sin(_reloj * 1.1), 0.06 * sin(_reloj * 2.3))
	_cabezas[0].scale = Vector3.ONE * TALLA_CABEZA * lerpf(0.55, 1.0, minf(f * 1.5, 1.0))
	# El culo apunta al enemigo y va a presión: el pellejo rebosa por el labio y casi no se mueve.
	# Lo que tiembla son las nalgas
	_cabezas[1].visible = _cual == 1 and f > 0.03
	_cabezas[1].position = BOCA + Vector3(0.0, 0.08 * bote, lerpf(0.25, -0.118, bote))
	_cabezas[1].rotation = Vector3(0.0, PI + 0.05 * sin(_reloj * 5.0), 0.05 * sin(_reloj * 2.5))
	var flan := 0.035 * sin(_reloj * 10.0)
	_cabezas[1].scale = Vector3(1.0 + flan, 1.0 - flan, 1.0) * TALLA_CULO * lerpf(0.55, 1.0, minf(f * 1.5, 1.0))
	_pellejo.visible = _cabezas[1].visible
	_pellejo.scale = Vector3.ONE * lerpf(0.7, 1.0, minf(f * 1.3, 1.0)) * (1.0 + 0.4 * absf(flan))
	_pellejo.position = BOCA + Vector3(0, 0, lerpf(0.05, -0.028, f))
	(_cabezas[1].get_node("Grupa/Cola") as Node3D).rotation = Vector3(0, 0, -2.2 + 0.4 * sin(_reloj * 7.5))
