@tool
class_name ManoFabada
extends Node3D
## El arma en primera persona: la lata de fabada sobre la manopla, soltando gas, o el abuelo de la siesta
## con el secundario. La lanza por encima del hombro, baja la mano y sube con otra.

const SITIO := Vector3(0.24, -0.215, -0.68)
const GIRO := Vector3(40.0, 8.0, 2.0)
const LANZAR := 0.82
# En segundos desde que se dispara
const ATRAS := 0.11
const SUELTA := 0.19
const SIGUE := 0.29
const ABAJO := 0.44
const BURBUJAS := 5

var quedan := 0
var con_abuelo := false
var _pide_abuelo := false
var _mano: ManoPalma
var _lata: Node3D
var _abuelo: Node3D
var _burbujas: Array[MeshInstance3D] = []
var _t := -1.0                     ## Segundos desde que empezó a lanzar o a cambiar, o -1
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
	_lata = Fabada.lata()
	add_child(_lata)
	_abuelo = Abuelo.dibujar()
	add_child(_abuelo)
	for i in BURBUJAS:
		var b := Gallina._bulto(self, Croqueta.luz(Color(Fabada.GAS[i % 3])), Vector3.ONE * 0.01, Vector3.ZERO)
		_burbujas.append(b)
	animar(0.0)


## Devuelve los segundos hasta que sale de la mano.
func lanzar() -> float:
	_desde = _mano.transform
	_t = 0.0
	return SUELTA


## Baja la mano y sube con lo otro. Devuelve lo que tarda.
func cambiar(si: bool) -> float:
	_pide_abuelo = si
	_desde = _mano.transform
	_t = SIGUE
	return LANZAR - SIGUE


func cancelar() -> void:
	_t = -1.0
	con_abuelo = _pide_abuelo


func boca() -> Vector3:
	return transform * _mano.punto(Vector3(-0.01, 0.12, -0.05))


func animar(delta: float) -> void:
	_reloj += delta
	var casa := Transform3D(Basis.from_euler(GIRO * (PI / 180.0)), SITIO + Vector3(0, 0.006 * sin(_reloj * 2.3), 0))
	var doblez := 0.0
	var con := quedan > 0
	if _t >= 0.0:
		_t += delta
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
			con = false
			_mano.transform = golpe
			_mano.position += Vector3(-0.05, -0.1, 0.0) * (_t - SUELTA) / (SIGUE - SUELTA)
			doblez = 0.85
		elif _t < ABAJO:
			var k := (_t - SIGUE) / (ABAJO - SIGUE)
			var cambia := con_abuelo != _pide_abuelo
			con = con and cambia
			_mano.transform = (_desde if cambia else golpe).interpolate_with(fuera, k * k)
			doblez = 0.0 if cambia else 0.85
		elif _t < LANZAR:
			con_abuelo = _pide_abuelo
			_mano.transform = recoge.interpolate_with(casa, ease((_t - ABAJO) / (LANZAR - ABAJO), 0.35))
		else:
			_t = -1.0
	if _t < 0.0:
		con_abuelo = _pide_abuelo
		_mano.transform = casa
	_mano.doblar(doblez)
	_lata.visible = con and not con_abuelo
	_abuelo.visible = con and con_abuelo
	var palma := _mano.punto(Vector3(-0.012, ManoPalma.ALTURA_PALMA, -0.05))
	var tumba := _mano.basis.get_rotation_quaternion() * Quaternion.from_euler(GIRO * (PI / 180.0)).inverse()
	if _lata.visible:
		# De pie sobre la palma, a punto de reventar: se hincha a golpes y le baila la tapa
		var hipo := maxf(0.0, sin(_reloj * 5.2)) ** 6
		_lata.basis = Basis(tumba) * Basis.from_euler(Vector3(0.28, -0.12 + 0.05 * sin(_reloj * 1.7), 0.03 * sin(_reloj * 31.0) * hipo))
		_lata.scale = Vector3(0.92 + 0.06 * hipo, 0.92 - 0.04 * hipo, 0.92 + 0.06 * hipo)
		_lata.position = palma + _lata.basis.y.normalized() * 0.08
		(_lata.get_node("Tapa") as Node3D).rotation.x = -0.85 - 0.45 * hipo
	elif _abuelo.visible:
		_abuelo.basis = Basis(tumba) * Basis.from_euler(Vector3(0.12, -0.5, 0.03 * sin(_reloj * 2.1))) * Basis.from_scale(Vector3.ONE * 0.42)
		# Dormido en la palma, de cara a Paquito
		Abuelo.dormir(_abuelo, fmod(_reloj / 2.8, 1.0))
		_abuelo.position = palma + _abuelo.basis.y * 0.15
	for i in BURBUJAS:
		var k := fmod(_reloj * 0.75 + float(i) / BURBUJAS, 1.0)
		var b := _burbujas[i]
		b.visible = _lata.visible and _t < 0.0
		b.position = _lata.position + _lata.basis.y * (0.1 + 0.13 * k) + Vector3(0.028 * sin(i * 2.4 + _reloj * 2.0), 0, 0.01)
		b.scale = Vector3.ONE * maxf(0.02 * sin(k * PI), 0.0005)


## Base con el brazo hacia `dedos` y la palma mirando hacia `palma`.
func _orientar(dedos: Vector3, palma: Vector3) -> Basis:
	var z := -dedos.normalized()
	var x := palma.cross(z).normalized()
	return Basis(x, z.cross(x), z)
