@tool
class_name ManoMuneco
extends Node3D
## El arma en primera persona. Normal: el muñeco del abuelo agarrado por la barriga, de cara a
## el protagonista, que se lanza por encima del hombro. Secundario: el abuelo dormido sobre la palma.

const SITIO := Vector3(0.24, -0.215, -0.68)
const GIRO := Vector3(40.0, 8.0, 2.0)
const SITIO_PUNO := Vector3(0.185, -0.148, -0.66)
const TALLA_PUNO := 0.72
const LANZAR := 0.82
# En segundos desde que se dispara
const ATRAS := 0.11
const SUELTA := 0.19
const SIGUE := 0.29
const ABAJO := 0.44
const BURBUJAS := 5

var quedan := 0
var con_abuelo := false            ## Si lleva el de la silla
var _pide_abuelo := false
var _mano: ManoPalma
var _abuelo: Node3D
var _puno: Node3D
var _muneco: Node3D
var _burbujas: Array[MeshInstance3D] = []
var _t := -1.0                     ## Segundos desde que empezó a lanzar o a cambiar, o -1
var _cambiando := false
var _reloj := 0.0
var _desde := Transform3D.IDENTITY


func construir(guante: Material, ribete: Material, manga: Material) -> void:
	var propios: Array[Material] = []
	for m: Material in [guante, ribete, manga]:
		var copia := m.duplicate() as Material
		copia.set("use_z_clip_scale", false)
		propios.append(copia)
	_mano = ManoPalma.new()
	add_child(_mano)
	_mano.construir(propios[0], propios[1], propios[2])
	_abuelo = Abuelo.dibujar()
	add_child(_abuelo)
	_puno = Node3D.new()
	add_child(_puno)
	_construir_puno(propios[0], propios[1], propios[2])
	_muneco = Abuelo.dibujar()
	_muneco.scale = Vector3.ONE * 0.62
	_puno.add_child(_muneco)
	for i in BURBUJAS:
		_burbujas.append(Gallina._bulto(self, Croqueta.luz(Color(NubePedo.GAS[i % 3])), Vector3.ONE * 0.01, Vector3.ZERO))
	animar(0.0)


## Puño cerrado alrededor del origen: los dedos por detrás del muñeco y el pulgar por delante.
## El brazo sale hacia abajo a la derecha.
func _construir_puno(guante: Material, ribete: Material, manga: Material) -> void:
	_cadena(guante, [
		[Vector3(0.125, -0.085, 0.045), 0.052], [Vector3(0.09, -0.045, -0.02), 0.06],
		[Vector3(0.025, -0.015, -0.085), 0.056], [Vector3(-0.055, 0.0, -0.075), 0.047],
		[Vector3(-0.098, 0.004, -0.012), 0.036]])
	_cadena(guante, [
		[Vector3(0.115, -0.07, 0.05), 0.048], [Vector3(0.085, -0.02, 0.085), 0.038],
		[Vector3(0.03, 0.018, 0.108), 0.033], [Vector3(-0.012, 0.036, 0.106), 0.027]])
	var hacia := Vector3(0.66, -0.62, 0.42).normalized()
	var muneca := Vector3(0.13, -0.09, 0.045)
	_tramo(ribete, muneca + hacia * 0.035, muneca + hacia * 0.115, 0.063, 0.07)
	_tramo(manga, muneca + hacia * 0.11, muneca + hacia * 0.75, 0.074, 0.125)


func _cadena(m: Material, nudos: Array) -> void:
	for i in nudos.size():
		Gallina._bulto(_puno, m, Vector3.ONE * (nudos[i][1] as float), nudos[i][0])
		if i > 0:
			_tramo(m, nudos[i - 1][0], nudos[i][0], nudos[i - 1][1], nudos[i][1])


func _tramo(m: Material, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = ra
	c.top_radius = rb
	c.height = a.distance_to(b)
	c.radial_segments = 10
	c.rings = 1
	Radiocasete._poner(_puno, c, m, (a + b) / 2.0).quaternion = Quaternion(Vector3.UP, (b - a).normalized())


## Devuelve los segundos hasta que sale de la mano.
func lanzar() -> float:
	_desde = _mano.transform
	_cambiando = false
	_t = 0.0
	return SUELTA


## Baja la mano y sube con lo otro. Devuelve lo que tarda.
func cambiar(si: bool) -> float:
	_pide_abuelo = si
	_desde = _mano.transform
	_cambiando = true
	_t = SIGUE
	return LANZAR - SIGUE


func cancelar() -> void:
	_t = -1.0
	con_abuelo = _pide_abuelo


func boca() -> Vector3:
	if con_abuelo:
		return transform * _mano.punto(Vector3(-0.01, 0.12, -0.05))
	return transform * _puno.position


func animar(delta: float) -> void:
	_reloj += delta
	if _t >= 0.0:
		_t += delta
		if _t >= ABAJO:
			con_abuelo = _pide_abuelo
		if _t >= LANZAR:
			_t = -1.0
	else:
		con_abuelo = _pide_abuelo
	var con := quedan > 0 and (_t < SUELTA or _t >= ABAJO or _cambiando)
	_mano.visible = con_abuelo
	_abuelo.visible = con and con_abuelo
	_puno.visible = not con_abuelo
	_muneco.visible = con
	if con_abuelo:
		_animar_palma()
	else:
		_animar_puno()
	for i in BURBUJAS:
		var k := fmod(_reloj * 0.6 + float(i) / BURBUJAS, 1.0)
		var b := _burbujas[i]
		b.visible = con and not con_abuelo and _t < 0.0
		# Se le escapan por detrás
		b.position = _puno.transform * Vector3(-0.11 - 0.07 * k + 0.012 * sin(i * 2.4 + _reloj * 2.0), -0.075 + 0.13 * k, -0.06)
		b.scale = Vector3.ONE * maxf(0.015 * sin(k * PI), 0.0005)


## Como en el 64: sube el muñeco por encima del hombro derecho, lo suelta y baja la mano.
func _animar_puno() -> void:
	var casa := _pose(SITIO_PUNO + Vector3(0, 0.006 * sin(_reloj * 2.3), 0), Vector3(0.05, 0.12, -0.16 + 0.025 * sin(_reloj * 1.7)))
	var atras := _pose(Vector3(0.33, 0.1, -0.6), Vector3(0.55, 0.0, -0.5))
	var golpe := _pose(Vector3(0.05, -0.08, -0.78), Vector3(-0.75, 0.2, 0.35))
	var fuera := _pose(Vector3(0.0, -0.56, -0.66), Vector3(-1.1, 0.2, 0.5))
	var recoge := _pose(Vector3(0.26, -0.66, -0.62), Vector3(0.2, 0.12, -0.5))
	var empuje := 0.0
	if _t < 0.0:
		_puno.transform = casa
	elif _t < ATRAS:
		_puno.transform = casa.interpolate_with(atras, ease(_t / ATRAS, 0.6))
	elif _t < SUELTA:
		var k := (_t - ATRAS) / (SUELTA - ATRAS)
		_puno.transform = atras.interpolate_with(golpe, k * k)
		empuje = k
	elif _t < SIGUE:
		_puno.transform = golpe.interpolate_with(fuera, 0.25 * (_t - SUELTA) / (SIGUE - SUELTA))
	elif _t < ABAJO:
		var k := (_t - SIGUE) / (ABAJO - SIGUE)
		_puno.transform = casa.interpolate_with(recoge, k * k) if _cambiando else golpe.interpolate_with(fuera, 0.25 + 0.75 * k)
	else:
		_puno.transform = recoge.interpolate_with(casa, ease((_t - ABAJO) / (LANZAR - ABAJO), 0.35))
	# Cada poco se le escapa uno y pega un respingo
	var hipo := maxf(0.0, sin(_reloj * 1.9)) ** 14
	Abuelo.colgar(_muneco, 0.35 * hipo, _reloj + empuje)
	_muneco.position = Vector3(0, -0.062, 0.0)


func _animar_palma() -> void:
	var casa := Transform3D(Basis.from_euler(GIRO * (PI / 180.0)), SITIO + Vector3(0, 0.006 * sin(_reloj * 2.3), 0))
	var doblez := 0.0
	if _t < 0.0:
		_mano.transform = casa
	else:
		var atras := Transform3D(casa.basis.rotated(Vector3.RIGHT, 0.85), casa.origin + Vector3(0.1, 0.17, 0.26))
		var golpe := Transform3D(_orientar(Vector3(-0.25, 0.75, -0.6), Vector3(-0.45, -0.35, -0.8)), Vector3(0.17, 0.0, -0.74))
		var fuera := Transform3D(_orientar(Vector3(-0.4, 0.3, -0.8), Vector3(-0.4, -0.7, -0.4)), Vector3(0.12, -0.56, -0.62))
		var recoge := Transform3D(casa.basis.rotated(Vector3.BACK, 0.6), Vector3(SITIO.x - 0.05, -0.58, SITIO.z))
		if _t < ATRAS:
			_mano.transform = _desde.interpolate_with(atras, ease(_t / ATRAS, 0.6))
		elif _t < SUELTA:
			var k := (_t - ATRAS) / (SUELTA - ATRAS)
			_mano.transform = atras.interpolate_with(golpe, k * k)
			doblez = 0.6 * k
		elif _t < SIGUE:
			_mano.transform = golpe
			_mano.position += Vector3(-0.05, -0.1, 0.0) * (_t - SUELTA) / (SIGUE - SUELTA)
			doblez = 0.85
		elif _t < ABAJO:
			var k := (_t - SIGUE) / (ABAJO - SIGUE)
			_mano.transform = (_desde if _cambiando else golpe).interpolate_with(fuera, k * k)
			doblez = 0.0 if _cambiando else 0.85
		else:
			_mano.transform = recoge.interpolate_with(casa, ease((_t - ABAJO) / (LANZAR - ABAJO), 0.35))
	_mano.doblar(doblez)
	var palma := _mano.punto(Vector3(-0.012, ManoPalma.ALTURA_PALMA, -0.05))
	var tumba := _mano.basis.get_rotation_quaternion() * Quaternion.from_euler(GIRO * (PI / 180.0)).inverse()
	# Dormido en la palma, de cara al protagonista
	_abuelo.basis = Basis(tumba) * Basis.from_euler(Vector3(0.12, -0.5, 0.03 * sin(_reloj * 2.1))) * Basis.from_scale(Vector3.ONE * 0.42)
	Abuelo.dormir(_abuelo, fmod(_reloj / 2.8, 1.0))
	_abuelo.position = palma + _abuelo.basis.y * 0.15


func _pose(donde: Vector3, giro: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(giro) * Basis.from_scale(Vector3.ONE * TALLA_PUNO), donde)


## Base con el brazo hacia `dedos` y la palma mirando hacia `palma`.
func _orientar(dedos: Vector3, palma: Vector3) -> Basis:
	var z := -dedos.normalized()
	var x := palma.cross(z).normalized()
	return Basis(x, z.cross(x), z)
