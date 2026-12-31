@tool
class_name LanzaDesatascadores
extends Node3D
## El arma en primera persona: tres bajantes de PVC atadas con cinta a una bombona de butano.
## En normal van en vertical y dispara la de arriba. Con el Morreo se tumba, coge presión mientras se
## mantiene el botón y al soltarlo salen las tres a la vez.

signal cargado                     ## Ha asomado otro desatascador

const TAMANO := 0.72
const SITIO := Vector3(0.235, -0.185, -0.55)
const GIRO := Vector3(9.0, 9.0, -6.0)
const SITIO_TUMBADO := Vector3(0.05, -0.15, -0.55)
const GIRO_TUMBADO := Vector3(14.0, 3.0, 90.0)
const PASO := 0.112                ## Separación entre tubos
const BOCA := -0.2
const ORDEN := [1, 0, 2]           ## Tumbado, el del centro es el primero que sale y se carga
const TUMBARSE := 0.28             ## Segundos en girar el arma
const PRESION := 1.3               ## Segundos hasta tener toda la presión del Morreo
const ASOMA := 0.16

var quedan := 0
var tumbado := false
var _tubos: Node3D
var _cabezas: Array[Node3D] = []
var _fuera := [0.0, 0.0, 0.0]      ## 0 = dentro del tubo, 1 = asomado
var _espera := [0.0, 0.0, 0.0]
var _giro := 0.0
var _presion := -1.0
var _culatazo := 0.0
var _reloj := 0.0


func construir(guante: Material, ribete: Material, manga: Material) -> void:
	scale = Vector3.ONE * TAMANO
	_tubos = Node3D.new()
	add_child(_tubos)
	var pvc := Desatascador._color(Color("a9adb2"))
	var borde := Desatascador._color(Color("8d9298"))
	var hueco := Desatascador._color(Color("23252a"))
	var cinta := Desatascador._color(Color("6f5a3c"))
	for i in 3:
		var y := PASO * (1 - i)
		_cil(pvc, 0.05, 0.05, 0.42, Vector3(0, y, 0.02))
		_cil(borde, 0.058, 0.058, 0.055, Vector3(0, y, BOCA + 0.025))
		_cil(borde, 0.056, 0.056, 0.035, Vector3(0, y, 0.215))
		_cil(hueco, 0.046, 0.046, 0.004, Vector3(0, y, 0.2335))
		var d := Desatascador.dibujar()
		d.scale = Vector3.ONE * 0.58
		_tubos.add_child(d)
		_cabezas.append(d)
	# Cinta de embalar alrededor de los tres
	for z: float in [-0.09, 0.12]:
		_caja(cinta, Vector3(0.112, PASO * 2.0 + 0.02, 0.05), Vector3(0, 0, z))
		for lado: float in [1.0, -1.0]:
			_cil(cinta, 0.056, 0.056, 0.05, Vector3(0, PASO * lado, z))
	# La bombona, al costado izquierdo, con su asa y su goma
	var butano := Desatascador._color(Color("e8690f"))
	var hierro := Desatascador._color(Color("5b5e66"))
	_cil(butano, 0.082, 0.082, 0.2, Vector3(-0.13, -0.075, 0.06))
	_cil(butano, 0.082, 0.045, 0.035, Vector3(-0.13, -0.075, 0.1775))
	_cil(butano, 0.05, 0.082, 0.03, Vector3(-0.13, -0.075, -0.055))
	_cil(Desatascador._color(Color("f1efe8")), 0.0835, 0.0835, 0.03, Vector3(-0.13, -0.075, 0.07))
	_cil(hierro, 0.022, 0.022, 0.05, Vector3(-0.13, -0.075, 0.215))
	var goma := Desatascador._color(Color("d9792a"))
	var antes := Vector3(-0.13, -0.075, 0.235)
	for p: Vector3 in [Vector3(-0.12, -0.02, 0.262), Vector3(-0.09, 0.05, 0.262), Vector3(-0.05, 0.09, 0.235)]:
		_tramo(goma, antes, p, 0.011)
		antes = p
	# Manopla por debajo, con el brazo hacia la cámara
	var mano := Node3D.new()
	add_child(mano)
	mano.name = "Mano"
	_bulto(mano, guante, 0.075, Vector3(1.0, 0.8, 1.15), Vector3(-0.005, -0.185, 0.03))
	_bulto(mano, guante, 0.036, Vector3(0.9, 1.7, 1.0), Vector3(0.072, -0.14, 0.02))
	_brazo(mano, ribete, 0.062, 0.066, 0.05, 0.1)
	_brazo(mano, manga, 0.075, 0.1, 0.5, 0.36)
	_colocar(0.0)


func _cil(m: Material, delante: float, detras: float, largo: float, donde: Vector3) -> void:
	var c := CylinderMesh.new()
	c.top_radius = detras
	c.bottom_radius = delante
	c.height = largo
	c.radial_segments = 12
	c.rings = 1
	var malla := MeshInstance3D.new()
	malla.mesh = c
	malla.material_override = m
	malla.rotation.x = PI / 2.0
	malla.position = donde
	_tubos.add_child(malla)


func _caja(m: Material, tam: Vector3, donde: Vector3) -> void:
	var b := BoxMesh.new()
	b.size = tam
	var malla := MeshInstance3D.new()
	malla.mesh = b
	malla.material_override = m
	malla.position = donde
	_tubos.add_child(malla)


func _tramo(m: Material, a: Vector3, b: Vector3, radio: float) -> void:
	var c := CapsuleMesh.new()
	c.radius = radio
	c.height = a.distance_to(b) + radio * 2.0
	c.radial_segments = 6
	c.rings = 2
	var malla := MeshInstance3D.new()
	malla.mesh = c
	malla.material_override = m
	malla.position = (a + b) / 2.0
	malla.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	_tubos.add_child(malla)


func _bulto(padre: Node3D, m: Material, radio: float, escala: Vector3, donde: Vector3) -> void:
	var e := SphereMesh.new()
	e.radius = radio
	e.height = radio * 2.0
	e.radial_segments = 10
	e.rings = 5
	var malla := MeshInstance3D.new()
	malla.mesh = e
	malla.material_override = m
	malla.scale = escala
	malla.position = donde
	padre.add_child(malla)


func _brazo(padre: Node3D, m: Material, delante: float, detras: float, largo: float, lejos: float) -> void:
	var hacia := Vector3(0.3, -0.35, 0.9).normalized()
	var c := CylinderMesh.new()
	c.bottom_radius = delante
	c.top_radius = detras
	c.height = largo
	c.radial_segments = 10
	var malla := MeshInstance3D.new()
	malla.mesh = c
	malla.material_override = m
	malla.position = Vector3(0, -0.185, 0.03) + hacia * lejos
	malla.quaternion = Quaternion(Vector3.UP, hacia)
	padre.add_child(malla)


## Empieza a coger presión.
func cargar() -> void:
	_presion = 0.0


## Lo cargado que va, de 0 a 1.
func presion() -> float:
	return clampf(_presion / PRESION, 0.0, 1.0)


## Lo llama el jugador cuando salen de verdad.
func salir(cuantos: int) -> void:
	_culatazo = 0.45 + 0.75 * presion() if tumbado else 1.0
	_presion = -1.0
	for i in cuantos:
		var tubo: int = ORDEN[i] if tumbado else 0
		_fuera[tubo] = 0.0
		_espera[tubo] = (0.55 + 0.22 * i) if tumbado else 0.16


## Tumba el arma o la endereza. Devuelve lo que tarda.
func tumbar(si: bool) -> float:
	tumbado = si
	for i in 3:
		_espera[i] = TUMBARSE if i > 0 else 0.0
	return TUMBARSE + ASOMA


func descargar() -> void:
	_presion = -1.0


func cancelar() -> void:
	_presion = -1.0
	_culatazo = 0.0


## Punto de la boca del tubo, en el espacio del padre.
func boca(cual: int) -> Vector3:
	return transform * (_tubos.transform * Vector3(0, PASO * (1 - cual), BOCA - 0.05))


func animar(delta: float) -> void:
	_reloj += delta
	_giro = move_toward(_giro, 1.0 if tumbado else 0.0, delta / TUMBARSE)
	_culatazo = move_toward(_culatazo, 0.0, delta * (2.6 if tumbado else 5.0))
	if _presion >= 0.0:
		_presion += delta
	for i in 3:
		_espera[i] = maxf(_espera[i] - delta, 0.0)
		var toca: bool = quedan > ORDEN.find(i) if tumbado else (i == 0 and quedan > 0)
		if not toca:
			_fuera[i] = move_toward(_fuera[i], 0.0, delta / ASOMA)
		elif _espera[i] <= 0.0 and _fuera[i] < 1.0:
			if _fuera[i] == 0.0:
				cargado.emit()
			_fuera[i] = minf(_fuera[i] + delta / ASOMA, 1.0)
	_colocar(smoothstep(0.0, 1.0, _giro))


func _colocar(g: float) -> void:
	var a := Basis.from_euler(GIRO * (PI / 180.0))
	var b := Basis.from_euler(GIRO_TUMBADO * (PI / 180.0))
	# Los tubos giran dentro de la mano; el brazo casi no se mueve
	var q := a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), g)
	position = SITIO.lerp(SITIO_TUMBADO, g) + Vector3(0, 0.05 * sin(g * PI), 0)
	_tubos.quaternion = q
	var c := _culatazo * _culatazo
	_tubos.position = Vector3(0, 0.012, 0.07) * c
	if _presion >= 0.0:
		# Cogiendo presión: tiembla cada vez más y se echa atrás
		var p := minf(_presion / PRESION, 1.0)
		_tubos.position += Vector3(sin(_reloj * 95.0), cos(_reloj * 83.0), 0) * (0.002 + 0.008 * p * p) + Vector3(0, -0.015, 0.09) * p
	for i in 3:
		var f: float = _fuera[i]
		# Sale con un rebotito, como un tapón
		var s := f + 0.22 * sin(f * PI) * (1.0 if f > 0.4 else 0.0)
		_cabezas[i].visible = f > 0.02
		_cabezas[i].position = Vector3(0, PASO * (1 - i), lerpf(BOCA + 0.09, BOCA - 0.075, s))
		_cabezas[i].scale = Vector3.ONE * 0.58 * lerpf(0.55, 1.0, minf(f * 1.6, 1.0))
