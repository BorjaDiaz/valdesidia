@tool
class_name Lanzadardos
extends Node3D
## La Pupamatic en primera persona: ametralladora de juguete de bazar. La mano izquierda bombea sin
## parar, el tambor gira y tres cañones van soltando dardos. Encima, el tubo del supositorio.

const SITIO := Vector3(0.225, -0.165, -0.6)
const TALLA := 0.64
const GIRO := Vector3(7.0, 10.0, 0.0)
const BOCA := Vector3(0, 0.0, -0.3)
const BOCA_GORDA := Vector3(0, 0.105, -0.25)
const BOMBA := Vector3(-0.17, -0.095, -0.1)   ## La palanca de bombear, por debajo del tambor
const TAMBOR := Vector3(-0.142, 0.035, 0.0)
const HUECOS := 9                  ## Dardos del tambor
const CAMBIO := 0.5
const RECARGA := 0.55              ## Cuándo asoma el siguiente supositorio

var quedan := 0
var de_misil := false
var _todo: Node3D
var _arma: Node3D
var _tambor: Node3D
var _bomba: Node3D
var _misil: Node3D
var _cargado := 0.0                ## 0 guardado, 1 asomando por el tubo
var _hasta_cargar := 0.0
var _gira := 0.0
var _paso := 0.0                   ## Hasta dónde tiene que girar el tambor
var _rapidez := 0.0
var _dando := 0.0
var _golpe := 0.0
var _culatazo := 0.0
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
	_arma = arma()
	_todo.add_child(_arma)
	_tambor = _arma.get_node("Tambor")
	_bomba = _arma.get_node("Bomba")
	_misil = _arma.get_node("Misil")
	_mano(_todo, m, Vector3(0.03, -0.1, 0.13), Vector3(0.4, -0.62, 0.68))
	_mano(_bomba, m, Vector3(-0.01, 0, 0), Vector3(-0.42, -0.62, 0.6))
	animar(0.0)


## El arma sola, apuntando a -Z. También se usa en el suelo y en el campo de pruebas.
static func arma() -> Node3D:
	var t := Node3D.new()
	var azul := Color("18a7c9")
	var naranja := Color("ff7a1f")
	var amarillo := Color("ffd21f")
	var fucsia := Color("e8388a")
	var negro := Color("26222b")
	# Cuerpo de plástico y sus nervios
	Pintura.torno(t, Pintura.juguete(azul), [[0.186, 0.03], [0.18, 0.046], [0.162, 0.06], [0.14, 0.066], [-0.12, 0.066]], 14)
	for z: float in [0.09, 0.03]:
		Vaca._prisma(t, amarillo, Vector3(0, 0, z), Vector3(0, 0, z - 0.018), 0.071, 0.071, 14, "plastico")
	# Morro naranja con los tres cañones
	Pintura.torno(t, Pintura.juguete(naranja), [[-0.12, 0.068], [-0.14, 0.064], [-0.17, 0.052], [-0.255, 0.055], [-0.27, 0.05]], 14)
	for i in 3:
		var d := Vector3.UP.rotated(Vector3.BACK, TAU * i / 3.0) * 0.026
		Vaca._prisma(t, fucsia, Vector3(0, 0, -0.27) + d, BOCA + d, 0.02, 0.02, 10, "plastico")
		Vaca._prisma(t, negro, BOCA + d, BOCA + d + Vector3(0, 0, -0.002), 0.013, 0.013, 8)
	# Tubo del supositorio
	Pintura.torno(t, Pintura.juguete(fucsia), [[0.07, 0.05], [BOCA_GORDA.z, 0.05]], 14).position.y = BOCA_GORDA.y
	Vaca._prisma(t, amarillo, BOCA_GORDA + Vector3(0, 0, 0.03), BOCA_GORDA, 0.057, 0.06, 14, "plastico")
	Vaca._prisma(t, negro, BOCA_GORDA, BOCA_GORDA + Vector3(0, 0, -0.002), 0.048, 0.048, 10)
	Vaca._prisma(t, amarillo, Vector3(0, BOCA_GORDA.y, 0.085), Vector3(0, BOCA_GORDA.y, 0.07), 0.035, 0.055, 14, "plastico")
	Radiocasete._caja(t, Desatascador._color(azul, "plastico"), Vector3(0.03, 0.05, 0.12), Vector3(0, 0.06, -0.03))
	var misil := Node3D.new()
	misil.name = "Misil"
	misil.position = BOCA_GORDA
	t.add_child(misil)
	var s := Supositorio.pieza()
	s.scale = Vector3.ONE * 0.43
	misil.add_child(s)
	# Mirilla de aro, como las de juguete
	var aro := TorusMesh.new()
	aro.inner_radius = 0.019
	aro.outer_radius = 0.026
	aro.rings = 14
	aro.ring_segments = 6
	Radiocasete._poner(t, aro, Desatascador._color(Color("e02a22"), "plastico"), Vector3(0, 0.196, -0.17)).rotation.x = PI / 2.0
	Radiocasete._palo(t, Desatascador._color(Color("e02a22"), "plastico"), Vector3(0, 0.15, -0.17), Vector3(0, 0.176, -0.17), 0.011)
	# Tambor de revólver, al costado y a lo largo del cañón: se ven los dardos por detrás y a cada
	# tiro pasa uno
	var tambor := Node3D.new()
	tambor.name = "Tambor"
	tambor.position = TAMBOR
	t.add_child(tambor)
	var verde := Color("3abf5f")
	Pintura.torno(tambor, Pintura.juguete(verde), [[0.055, 0.076], [0.05, 0.082], [-0.055, 0.082], [-0.064, 0.074]], 18)
	Vaca._prisma(tambor, amarillo, Vector3(0, 0, 0.05), Vector3(0, 0, 0.062), 0.08, 0.077, 18, "plastico")
	for i in HUECOS:
		var d := Vector3(0, 0.056, 0).rotated(Vector3.BACK, TAU * i / HUECOS)
		Vaca._prisma(tambor, Color(Dardo.ESPUMA[i % 3]), d, d + Vector3(0, 0, 0.074), 0.0155, 0.0155, 10, "goma")
		Vaca._prisma(tambor, negro, d + Vector3(0, 0, 0.074), d + Vector3(0, 0, 0.0755), 0.007, 0.007, 8)
	Vaca._prisma(tambor, Color("e02a22"), Vector3(0, 0, 0.06), Vector3(0, 0, 0.08), 0.03, 0.022, 12, "plastico")
	Vaca._prisma(t, azul, Vector3(-0.05, 0, 0.0), TAMBOR, 0.03, 0.03, 8, "plastico")
	# Palanca que bombea la izquierda, por fuera del tambor
	Radiocasete._palo(t, Desatascador._color(Color("d9d9de"), "metal"), Vector3(-0.05, -0.06, -0.15), Vector3(-0.05, -0.06, 0.06), 0.016)
	var bomba := Node3D.new()
	bomba.name = "Bomba"
	bomba.position = BOMBA
	t.add_child(bomba)
	Radiocasete._palo(bomba, Desatascador._color(Color("e02a22"), "plastico"), Vector3(0.12, 0.035, 0), Vector3(0.04, 0.0, 0), 0.02)
	Vaca._prisma(bomba, naranja, Vector3(0.05, 0, 0), Vector3(-0.055, 0, 0), 0.026, 0.026, 10, "plastico")
	# Empuñadura y culata
	Radiocasete._palo(t, Desatascador._color(amarillo, "plastico"), Vector3(0.0, -0.05, 0.1), Vector3(0.02, -0.16, 0.135), 0.04)
	# Pegatina, mirando a quien la lleva
	var placa := Node3D.new()
	placa.position = Vector3(0, 0.08, 0.125)
	placa.rotation.x = -0.45
	t.add_child(placa)
	Radiocasete._caja(placa, Desatascador._color(amarillo, "plastico"), Vector3(0.17, 0.052, 0.008), Vector3.ZERO)
	Radiocasete._letras(placa, "PUPAMATIC", 64, 0.00046, Color("d3202b"), Vector3(0, 0.006, 0.0055))
	Radiocasete._letras(placa, "+3 AÑOS", 64, 0.0002, negro, Vector3(0.0, -0.018, 0.0055))
	return t


## Con unos dardos al lado, para recogerla y para el campo de pruebas.
static func suelta() -> Node3D:
	var t := Node3D.new()
	var a := arma()
	a.scale = Vector3.ONE * 1.55
	(a.get_node("Misil") as Node3D).position += Vector3(0, 0, -0.03)
	t.add_child(a)
	for i in 3:
		var d := Dardo.pieza(i)
		d.position = Vector3(0.24, -0.12 + 0.04 * (i % 2), -0.08 + 0.08 * i)
		d.rotation.y = 0.5 * i
		d.scale = Vector3.ONE * 1.6
		t.add_child(d)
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


## Se llama en cada tiro. Con los dardos sigue bombeando mientras no pare; el supositorio da coz.
func dar() -> float:
	if de_misil:
		_culatazo = 1.0
		_cargado = 0.0
		_hasta_cargar = RECARGA
	else:
		_dando = 0.14
		_golpe = 1.0
		_paso += TAU / HUECOS           # a cada tiro, el dardo siguiente
	return 0.0


func cambiar(si: bool) -> float:
	de_misil = si
	_hasta_cargar = CAMBIO * 0.55
	_t = 0.0
	return CAMBIO


func cancelar() -> void:
	_t = -1.0
	_dando = 0.0
	_culatazo = 0.0


func boca() -> Vector3:
	return transform * (_todo.transform * (BOCA_GORDA if de_misil else BOCA))


func animar(delta: float) -> void:
	_reloj += delta
	_dando = maxf(_dando - delta, 0.0)
	_golpe = move_toward(_golpe, 0.0, delta * 15.0)
	_culatazo = move_toward(_culatazo, 0.0, delta * 2.0)
	var baja := 0.0
	if _t >= 0.0:
		_t += delta
		baja = sin(clampf(_t / CAMBIO, 0.0, 1.0) * PI)
		if _t >= CAMBIO:
			_t = -1.0
	_hasta_cargar = maxf(_hasta_cargar - delta, 0.0)
	var asoma := de_misil and quedan > 0 and _hasta_cargar <= 0.0
	_cargado = move_toward(_cargado, 1.0 if asoma else 0.0, delta / 0.12)
	_misil.visible = _cargado > 0.02
	_misil.position = BOCA_GORDA + Vector3(0, 0, lerpf(0.13, 0.03, _cargado))
	_rapidez = lerpf(_rapidez, 1.0 if _dando > 0.0 else 0.0, 1.0 - exp(-14.0 * delta))
	_gira += _rapidez * 26.0 * delta
	var c := _culatazo * _culatazo
	# Con el supositorio, bombea una vez para cargar el siguiente
	var carga := sin(clampf(1.0 - absf(_hasta_cargar - 0.2) / 0.2, 0.0, 1.0) * PI * 0.5) if de_misil else 0.0
	_bomba.position = BOMBA + Vector3(0, 0, 0.1 * (0.5 - 0.5 * cos(_gira)) * _rapidez + 0.13 * carga)
	_tambor.rotation.z = lerpf(_tambor.rotation.z, _paso, 1.0 - exp(-30.0 * delta))
	if _dando <= 0.0 and _paso - _tambor.rotation.z < 0.002:
		_paso = fmod(_paso, TAU)
		_tambor.rotation.z = _paso
	_todo.position = SITIO + Vector3(0, 0.003 * sin(_reloj * 2.0) - 0.2 * baja + 0.07 * c, 0.013 * _golpe + 0.17 * c)
	_todo.rotation = GIRO * (PI / 180.0) + Vector3(0.018 * _golpe - 0.25 * baja + 0.4 * c, 0, 0)      # solo cabecea: ni se ladea ni da vueltas
