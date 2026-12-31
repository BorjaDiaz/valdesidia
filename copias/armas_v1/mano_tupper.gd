@tool
class_name ManoTupper
extends Node3D
## El arma en primera persona: un tupper de croquetas en la izquierda y la derecha que las lanza.
## En normal lleva un puñado; con el secundario, una ardiendo que se va pasando porque quema.

signal prendida                    ## Acaba de encender otra

const SITIO := Vector3(0.25, -0.2, -0.7)
const GIRO := Vector3(46.0, 8.0, 2.0)
const SITIO_TUPPER := Vector3(-0.12, -0.215, -0.62)
const LANZAR := 0.85               ## Segundos que dura el puñado entero
const LANZAR_ARDIENDO := 1.5
# En segundos desde que se dispara
const ATRAS := 0.09
const SUELTA := 0.17
const SIGUE := 0.26
const DENTRO := 0.42               ## Mete la mano en el tupper
const SACA := 0.58
const EN_MANO := 5

var quedan := 0:
	set(v):
		quedan = v
		_llenar()
var ardiendo := false
var _pide_ardiendo := false
var _derecha: ManoPalma
var _tupper: Node3D
var _monton: Array[Node3D] = []
var _punado: Node3D
var _una: Node3D
var _llama: Node3D
var _t := -1.0                     ## Segundos desde que empezó a lanzar o a cambiar, o -1
var _cambia := false               ## Solo va al tupper a por la otra, no lanza
var _suelto := false
var _reloj := 0.0
var _encendida := 1.0
var _avisado := true
var _desde := Transform3D.IDENTITY


func construir(guante: Material, ribete: Material, manga: Material) -> void:
	# Las del modelo se dibujan siempre delante; aquí la mano tiene que quedar detrás de lo que lleva
	var propios: Array[Material] = []
	for m: Material in [guante, ribete, manga]:
		var copia := m.duplicate() as Material
		copia.set("use_z_clip_scale", false)
		propios.append(copia)
	guante = propios[0]
	ribete = propios[1]
	manga = propios[2]
	_tupper = Node3D.new()
	_tupper.scale = Vector3.ONE * 0.85
	add_child(_tupper)
	_hacer_tupper()
	# Manopla izquierda: la misma, en espejo, sujetando por debajo
	var izquierda := ManoPalma.new()
	_tupper.add_child(izquierda)
	izquierda.construir(guante, ribete, manga)
	izquierda.transform = Transform3D(Basis.from_euler(Vector3(0.1, -0.5, 0.25)).scaled(Vector3(-1, 1, 1)), Vector3(-0.17, -0.06, 0.03))
	_derecha = ManoPalma.new()
	add_child(_derecha)
	_derecha.construir(guante, ribete, manga)
	_punado = Node3D.new()
	add_child(_punado)
	for i in EN_MANO:
		var c := Croqueta.dibujar()
		c.position = [Vector3(-0.06, 0.04, 0.0), Vector3(0.05, 0.04, 0.015), Vector3(-0.005, 0.045, -0.085), Vector3(-0.02, 0.105, -0.03), Vector3(0.03, 0.1, -0.06)][i]
		c.rotation = [Vector3(0, 0.5, 1.5), Vector3(0, -0.6, 1.6), Vector3(0, 0.1, 1.57), Vector3(0.2, 1.0, 1.5), Vector3(0, -0.3, 1.8)][i]
		_punado.add_child(c)
	_una = Node3D.new()
	add_child(_una)
	var sola := Croqueta.dibujar()
	sola.scale = Vector3.ONE * 1.4
	_una.add_child(sola)
	_llama = Croqueta.llama()
	_llama.scale = Vector3.ONE * 1.15
	_una.add_child(_llama)
	_llenar()
	animar(0.0)


## El tupper lleno, sin manos: para recogerlo y para el campo de pruebas.
static func suelto() -> Node3D:
	var t := ManoTupper.new()
	t._tupper = Node3D.new()
	t.add_child(t._tupper)
	t._hacer_tupper()
	t.scale = Vector3.ONE * 1.9
	return t


## Barreño de plástico azul abierto por arriba, con croquetas dentro.
func _hacer_tupper() -> void:
	var plastico := Desatascador._color(Color("4f9ec9"))
	var borde := Desatascador._color(Color("e8453c"))
	var fondo := Desatascador._color(Color("36779c"))
	var ancho := 0.17
	var largo := 0.125
	for lado: float in [-1.0, 1.0]:
		_caja(plastico, Vector3(0.012, 0.12, largo * 2.0), Vector3(ancho * lado, 0, 0), Vector3(0, 0, -0.16 * lado))
		_caja(plastico, Vector3(ancho * 2.0, 0.12, 0.012), Vector3(0, 0, largo * lado), Vector3(0.16 * lado, 0, 0))
		_caja(borde, Vector3(0.028, 0.02, largo * 2.0 + 0.05), Vector3((ancho + 0.011) * lado, 0.062, 0), Vector3.ZERO)
		_caja(borde, Vector3(ancho * 2.0 + 0.05, 0.02, 0.028), Vector3(0, 0.062, (largo + 0.011) * lado), Vector3.ZERO)
	_caja(fondo, Vector3(ancho * 1.95, 0.012, largo * 1.95), Vector3(0, -0.055, 0), Vector3.ZERO)
	# Esparadrapo con el nombre de la dueña
	_caja(Desatascador._color(Color("f3efe2")), Vector3(0.17, 0.05, 0.004), Vector3(0, -0.002, largo + 0.012), Vector3(0.16, 0, 0))
	var nombre := Label3D.new()
	nombre.text = "DEVOLVER"
	nombre.font_size = 48
	nombre.outline_size = 0
	nombre.modulate = Color("23306e")
	nombre.pixel_size = 0.00062
	nombre.position = Vector3(0, -0.002, largo + 0.0155)
	nombre.rotation.x = 0.16
	_tupper.add_child(nombre)
	for i in 14:
		var c := Croqueta.dibujar()
		var capa := i / 6
		var en := i % 6
		c.position = Vector3(-0.095 + 0.095 * (en % 3) + 0.03 * capa, -0.025 + 0.05 * capa, -0.055 + 0.105 * (en / 3) - 0.02 * capa)
		c.rotation = Vector3(0, [0.3, -0.5, 1.2, 0.9, -0.2, 0.5][en] + capa, PI / 2.0)
		_tupper.add_child(c)
		_monton.append(c)


func _caja(m: Material, tam: Vector3, donde: Vector3, giro: Vector3) -> void:
	var b := BoxMesh.new()
	b.size = tam
	var malla := MeshInstance3D.new()
	malla.mesh = b
	malla.material_override = m
	malla.position = donde
	malla.rotation = giro
	_tupper.add_child(malla)


func _llenar() -> void:
	# Un puñado va ya en la mano; lo demás, en el tupper
	for i in _monton.size():
		_monton[i].visible = i < (quedan - 1) * 2


## Devuelve los segundos hasta que salen.
func lanzar() -> float:
	_desde = _derecha.transform
	_t = 0.0
	_cambia = false
	_suelto = false
	return SUELTA


## Suelta lo que lleva y coge la otra. Devuelve lo que tarda.
func cambiar(si: bool) -> float:
	_pide_ardiendo = si
	_desde = _derecha.transform
	_t = SIGUE
	_cambia = true
	_suelto = false
	return (LANZAR_ARDIENDO if si else LANZAR) - SIGUE


func cancelar() -> void:
	_t = -1.0
	_suelto = false
	ardiendo = _pide_ardiendo
	_encendida = 0.0
	_avisado = not ardiendo


func boca() -> Vector3:
	return transform * _derecha.punto(Vector3(-0.01, 0.11, -0.05))


func animar(delta: float) -> void:
	_reloj += delta
	var casa := Transform3D(Basis.from_euler(GIRO * (PI / 180.0)), SITIO)
	var doblez := 0.0
	var salto := 0.0
	var hurga := 0.0
	if _t >= 0.0:
		_t += delta
		if _t >= DENTRO:
			ardiendo = _pide_ardiendo
		var fin := LANZAR_ARDIENDO if ardiendo and _t > SACA else LANZAR
		var atras := Transform3D(casa.basis.rotated(Vector3.RIGHT, 0.75), casa.origin + Vector3(0.09, 0.16, 0.24))
		var golpe := Transform3D(_orientar(Vector3(-0.25, 0.75, -0.6), Vector3(-0.45, -0.35, -0.8)), Vector3(0.17, 0.0, -0.72))
		var cruza := Transform3D(_orientar(Vector3(-0.4, 0.45, -0.8), Vector3(-0.4, -0.7, -0.5)), Vector3(0.1, -0.06, -0.72))
		var encima := Transform3D(_orientar(Vector3(-0.45, 0.1, -0.85), Vector3(-0.35, -0.9, 0.0)), SITIO_TUPPER + Vector3(0.09, 0.13, 0.03))
		if _t < ATRAS:
			_derecha.transform = _desde.interpolate_with(atras, ease(_t / ATRAS, 0.6))
		elif _t < SUELTA:
			var k := (_t - ATRAS) / (SUELTA - ATRAS)
			_derecha.transform = atras.interpolate_with(golpe, k * k)
			doblez = 0.5 * k
		elif _t < SIGUE:
			_suelto = true
			var k := (_t - SUELTA) / (SIGUE - SUELTA)
			_derecha.transform = golpe.interpolate_with(cruza, k)
			doblez = 0.5 + 0.3 * k
		elif _t < DENTRO:
			_suelto = true
			var k := smoothstep(0.0, 1.0, (_t - SIGUE) / (DENTRO - SIGUE))
			_derecha.transform = (_desde if _cambia else cruza).interpolate_with(encima, k)
			_derecha.position.y += 0.05 * sin(k * PI) - 0.05 * k
			doblez = lerpf(0.0 if _cambia else 0.8, 0.5, k)
		elif _t < SACA:
			hurga = sin((_t - DENTRO) / (SACA - DENTRO) * PI)
			_derecha.transform = encima
			_derecha.position += Vector3(0.015 * sin(_t * 60.0), -0.05 - 0.02 * hurga, 0.01 * cos(_t * 47.0))
			doblez = 0.5
		elif _t < fin:
			_suelto = quedan <= 0
			if _avisado and ardiendo and _encendida >= 1.0:
				_encendida = 0.0
				_avisado = false
			var k := ease(clampf((_t - SACA) / 0.27, 0.0, 1.0), 0.5)
			_derecha.transform = encima.interpolate_with(casa, k)
			_derecha.position.y -= 0.05 * (1.0 - k)
			doblez = 0.5 * (1.0 - k)
		else:
			_t = -1.0
	if _t < 0.0:
		_derecha.transform = casa
		_suelto = quedan <= 0
	# La enciende al sacarla: chispazo y llama que sube
	if ardiendo and not _suelto and (_t < 0.0 or _t > SACA + 0.3):
		if not _avisado:
			_avisado = true
			_encendida = 0.01
			prendida.emit()
		_encendida = minf(_encendida + delta * 3.0, 1.0)
	if _t < 0.0:
		if ardiendo:
			# Quema: la va botando deprisa, sin parar quieta
			var c := fmod(_reloj * 2.3, 1.0)
			salto = 4.0 * 0.075 * c * (1.0 - c)
			_derecha.position += Vector3(0.012 * sin(_reloj * 7.2), -0.012 * cos(c * TAU), 0)
		else:
			_derecha.position.y += 0.006 * sin(_reloj * 2.4)
	_derecha.doblar(doblez)
	_punado.visible = not ardiendo and not _suelto
	_una.visible = ardiendo and not _suelto
	var palma := _derecha.punto(Vector3(-0.01, 0.03, -0.05))
	_punado.transform = Transform3D(_derecha.basis, palma)
	_una.position = palma + _derecha.basis.y * 0.05 + Vector3.UP * salto
	_una.rotation = Vector3(0, 0.35 + 0.3 * sin(_reloj * 7.2), 0.25 * sin(_reloj * 14.5))
	_llama.visible = _encendida > 0.0 and _avisado
	_llama.scale = Vector3.ONE * 1.15 * maxf(_encendida, 0.05)
	Croqueta.avivar(_llama, _reloj)
	_tupper.position = SITIO_TUPPER + Vector3(0.012 * sin(_reloj * 55.0) * hurga, 0.004 * sin(_reloj * 2.4 + 1.0) - 0.015 * hurga, 0)
	_tupper.rotation = Vector3(0.42, 0.18, 0.06 + 0.05 * sin(_reloj * 48.0) * hurga)


## Base con el brazo hacia `dedos` y la palma mirando hacia `palma`.
func _orientar(dedos: Vector3, palma: Vector3) -> Basis:
	var z := -dedos.normalized()
	var x := palma.cross(z).normalized()
	return Basis(x, z.cross(x), z)
