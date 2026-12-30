class_name PiernaBalon
extends Node3D
## El balón a los pies y la pierna que lo chuta, vistos en primera persona.

const TIEMPO := 0.4                ## Segundos de la patada entera
const CONTACTO := 0.42             ## Fracción en la que el pie toca el balón
const SITIO := Vector3(0.0, -0.262, -0.64)
const RADIO := 0.135
const TRAER := 0.3                 ## Segundos en poner otro balón
const REMOJAR := 0.35              ## Segundos fuera de la vista al mojarlo

## Postura del tobillo: [momento, sitio, cabeceo en grados]
const PASOS := [
	[0.0, Vector3(0.26, -0.66, -0.2), -25.0],
	[0.2, Vector3(0.24, -0.5, -0.12), -40.0],
	[0.42, Vector3(0.05, -0.29, -0.5), 5.0],
	[0.6, Vector3(-0.05, -0.12, -0.72), 48.0],
	[0.72, Vector3(-0.05, -0.13, -0.7), 50.0],
	[1.0, Vector3(0.12, -0.72, -0.35), 0.0],
]

var quedan := true                 ## Falso si no hay más balones
var _balon: MeshInstance3D
var _pie: Node3D
var _gota: MeshInstance3D
var _materiales: Array[StandardMaterial3D] = []
var _mojado := false
var _pedido := false
var _pateo := -1.0
var _falta := 0.0                  ## Segundos hasta que el balón vuelve a su sitio
var _rueda := 0.0


func construir(pantalon: Material) -> void:
	_materiales = [Balon.material(false), Balon.material(true)]
	_balon = MeshInstance3D.new()
	_balon.mesh = Balon.esfera(RADIO)
	_balon.material_override = _materiales[0]
	add_child(_balon)
	_gota = MeshInstance3D.new()
	var lagrima := Balon.esfera(0.011)
	lagrima.height = 0.034
	_gota.mesh = lagrima
	_gota.material_override = _color(Color("8fc4ea"))
	add_child(_gota)
	_pie = Node3D.new()
	add_child(_pie)
	var cuero := _color(Color("3b3f4a"))
	var suela := _color(Color("e9e4d6"))
	_bulto(cuero, 0.062, Vector3(1.0, 0.8, 1.75), Vector3(0, 0.0, -0.075))
	_bulto(cuero, 0.066, Vector3(1.0, 1.0, 1.0), Vector3(0, 0.02, 0.02))
	_bulto(suela, 0.066, Vector3(1.03, 0.32, 1.95), Vector3(0, -0.045, -0.06))
	for i in 3:
		_bulto(suela, 0.012, Vector3(2.6, 0.7, 0.8), Vector3(0, 0.05 - i * 0.006, -0.045 - i * 0.032))
	# La espinilla va hacia atrás, hacia la cámara
	var atras := Vector3(0.06, 0.5, 0.85).normalized()
	_tubo(_color(Color("f1efe8")), 0.055, 0.06, 0.1, atras, 0.09)
	_tubo(_color(Color("d62822")), 0.061, 0.062, 0.025, atras, 0.1)
	_tubo(pantalon, 0.078, 0.105, 0.6, atras, 0.44)
	_colocar_pie(0.0)
	_pie.visible = false


func _color(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.albedo_color = c
	return m


func _bulto(m: Material, radio: float, escala: Vector3, donde: Vector3) -> void:
	var malla := MeshInstance3D.new()
	var e := Balon.esfera(radio)
	e.radial_segments = 10
	e.rings = 5
	malla.mesh = e
	malla.material_override = m
	malla.scale = escala
	malla.position = donde
	_pie.add_child(malla)


func _tubo(m: Material, abajo: float, arriba: float, largo: float, hacia: Vector3, lejos: float) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = abajo
	c.top_radius = arriba
	c.height = largo
	c.radial_segments = 10
	var malla := MeshInstance3D.new()
	malla.mesh = c
	malla.material_override = m
	malla.position = hacia * lejos
	malla.quaternion = Quaternion(Vector3.UP, hacia)
	_pie.add_child(malla)


func patear() -> void:
	_pateo = 0.0


## Quita el balón y lo trae seco o empapado. Devuelve lo que tarda.
func mojar(si: bool) -> float:
	_pedido = si
	_falta = TRAER + REMOJAR
	return _falta


func animar(delta: float) -> void:
	if _pateo >= 0.0:
		var antes := _pateo
		_pateo += delta / TIEMPO
		if antes < CONTACTO and _pateo >= CONTACTO:
			_falta = TRAER + TIEMPO * (1.0 - CONTACTO)
		if _pateo >= 1.0:
			_pateo = -1.0
	_pie.visible = _pateo >= 0.0
	if _pie.visible:
		_colocar_pie(_pateo)
	_falta = maxf(_falta - delta, 0.0)
	if _falta >= TRAER or not quedan:
		_mojado = _pedido
		_balon.material_override = _materiales[1 if _mojado else 0]
	_balon.visible = quedan and _falta < TRAER
	# Llega botando desde abajo y luego rueda un poco, sin parar quieto
	_rueda += delta
	var k := 1.0 - _falta / TRAER
	var bote := 0.05 * absf(sin(k * PI * 1.5)) * (1.0 - k)
	_balon.position = SITIO + Vector3(sin(_rueda * 1.3) * 0.012, -0.32 * (1.0 - ease(k, 0.4)) + bote, 0)
	_balon.rotation = Vector3(0.5 + sin(_rueda * 0.9) * 0.1, 0.4, -sin(_rueda * 1.3) * 0.12)
	var t := fmod(_rueda, 0.7)
	_gota.visible = _mojado and _balon.visible and _falta == 0.0
	_gota.position = SITIO + Vector3(0.1 if fmod(_rueda, 1.4) < 0.7 else -0.09, 0.06 - 1.2 * t * t, 0.09)


func _colocar_pie(t: float) -> void:
	for i in PASOS.size() - 1:
		if t <= PASOS[i + 1][0]:
			var k: float = (t - PASOS[i][0]) / (PASOS[i + 1][0] - PASOS[i][0])
			if i != 1:
				k = smoothstep(0.0, 1.0, k)      # el latigazo no frena
			else:
				k = k * k
			_pie.position = (PASOS[i][1] as Vector3).lerp(PASOS[i + 1][1], k)
			_pie.rotation = Vector3(deg_to_rad(lerpf(PASOS[i][2], PASOS[i + 1][2], k)), 0.12, 0.0)
			return
