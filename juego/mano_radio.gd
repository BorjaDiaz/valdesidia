@tool
class_name ManoRadio
extends Node3D
## El radiocasete en primera persona, cogido con las dos manos. En reposo se le ven los altavoces;
## al disparar le da la vuelta y se lo planta en la cara al enemigo.

const SITIO := Vector3(0.03, -0.285, -0.74)
const GIRO := Vector3(-13.0, -14.0, 3.0)
const VUELTA := 0.16               ## Segundos en darle la vuelta; ahí empieza a sonar
const SUENA := 1.35                ## Se queda hacia fuera, botando
const SOLTAR := 0.2                ## Segundos en plantarlo en el suelo
const SACAR := 1.1                 ## Cuándo asoma el siguiente

var quedan := 0
var verbena := false
var _radio: Node3D
var _cuerpo: Node3D                ## Lo que se mueve junto: radio y manos
var _t := -1.0
var _planta := false
var _cambio := 0.0
var _inclina := 0.0
var _reloj := 0.0


func construir(guante: Material, ribete: Material, manga: Material) -> void:
	var propios: Array[Material] = []
	for m: Material in [guante, ribete, manga]:
		var copia := m.duplicate() as Material
		copia.set("use_z_clip_scale", false)
		propios.append(copia)
	_cuerpo = Node3D.new()
	add_child(_cuerpo)
	_radio = Radiocasete.dibujar()
	_cuerpo.add_child(_radio)
	for lado: float in [-1.0, 1.0]:
		_mano(propios, lado)
	animar(0.0)


func _mano(m: Array[Material], lado: float) -> void:
	var c := Vector3(0.232 * lado, -0.065, 0.0)
	_bulto(m[0], 0.062, Vector3(0.85, 1.15, 1.25), c)
	_bulto(m[0], 0.03, Vector3(1.5, 0.9, 0.9), c + Vector3(-0.035 * lado, 0.035, 0.068))
	var hacia := Vector3(0.45 * lado, -0.75, 0.75).normalized()
	_brazo(m[1], 0.058, 0.062, 0.05, c + hacia * 0.075, hacia)
	_brazo(m[2], 0.068, 0.095, 0.5, c + hacia * 0.34, hacia)


func _bulto(m: Material, radio: float, escala: Vector3, donde: Vector3) -> void:
	var e := SphereMesh.new()
	e.radius = radio
	e.height = radio * 2.0
	e.radial_segments = 10
	e.rings = 5
	Radiocasete._poner(_cuerpo, e, m, donde).scale = escala


func _brazo(m: Material, delante: float, detras: float, largo: float, donde: Vector3, hacia: Vector3) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = delante
	c.top_radius = detras
	c.height = largo
	c.radial_segments = 10
	Radiocasete._poner(_cuerpo, c, m, donde).quaternion = Quaternion(Vector3.UP, hacia)


## Devuelve los segundos hasta que suena.
func disparar() -> float:
	_t = 0.0
	_planta = verbena
	return SOLTAR if verbena else VUELTA


func cambiar(si: bool) -> float:
	verbena = si
	_cambio = 1.0
	return 0.3


func cancelar() -> void:
	_t = -1.0
	_cambio = 0.0


func boca() -> Vector3:
	return SITIO + Vector3(0, 0.02, -0.15)


func animar(delta: float) -> void:
	_reloj += delta
	_cambio = move_toward(_cambio, 0.0, delta / 0.3)
	_inclina = move_toward(_inclina, 1.0 if verbena else 0.0, delta * 6.0)
	var sitio := SITIO + Vector3(0, 0.004 * sin(_reloj * 2.2), 0)
	var giro := GIRO * (PI / 180.0)
	giro.x -= 0.4 * _inclina
	sitio.y += 0.02 * _inclina
	var tam := Vector3.ONE
	var media_vuelta := 0.0
	var con_radio := quedan > 0
	if _t >= 0.0:
		_t += delta
		if _planta:
			# Lo baja al suelo, sale por abajo y vuelve con otro
			if _t < SOLTAR:
				var k := _t / SOLTAR
				sitio += Vector3(0, 0.1 * sin(k * PI) - 0.1 * k, -0.22 * k * k)
			elif _t < SACAR:
				var k := (_t - SOLTAR) / 0.25
				con_radio = false
				sitio += Vector3(0, -0.1 - 0.6 * minf(k, 1.0), -0.22 * maxf(1.0 - k, 0.0))
			else:
				var k := (_t - SACAR) / 0.22
				sitio.y -= 0.55 * pow(maxf(1.0 - k, 0.0), 2.0)
				if k >= 1.0:
					_t = -1.0
		else:
			var va := smoothstep(0.0, VUELTA, _t) - smoothstep(VUELTA + SUENA, VUELTA + SUENA + 0.24, _t)
			media_vuelta = PI * va
			sitio += Vector3(-0.01, 0.035, -0.07) * va
			giro.x = lerpf(giro.x, 0.06, va)
			giro.y = lerpf(giro.y, 0.1, va)
			if _t > VUELTA and va > 0.5:
				# Bota y se hincha con el compás
				var g := Baile.golpes()
				var bote := pow(1.0 - fposmod(g * 2.0, 1.0), 2.0)
				sitio += Vector3(0.012 * sin(g * PI), 0.016 * bote, 0.03 * bote)
				giro.z += 0.07 * sin(g * PI)
				tam = Vector3(1.0 + 0.05 * bote, 1.0 + 0.06 * bote, 1.0 + 0.1 * bote)
				Radiocasete.girar(_radio, delta)
			if _t > VUELTA + SUENA + 0.24:
				_t = -1.0
	# Al cambiar de disparo le da un meneo, como para que lea la cinta
	sitio.y += 0.03 * absf(sin(_cambio * TAU))
	giro.z += 0.25 * sin(_cambio * TAU) * _cambio
	_cuerpo.position = sitio
	_cuerpo.rotation = giro
	_radio.rotation.y = media_vuelta
	_radio.scale = tam
	_radio.visible = con_radio
