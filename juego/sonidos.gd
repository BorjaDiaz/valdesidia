extends Node
## Efectos provisionales generados por código, sin archivos de audio.

const FRECUENCIA := 22050
var _efectos := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_efectos["lanzar"] = _crear_soplido()
	_efectos["romper"] = _crear_rotura()
	_efectos["trabuco"] = _crear(0.4, 140.0, 35.0, 0.75, 0.9)
	_efectos["sin_balas"] = _crear(0.05, 900.0, 700.0, 0.0, 0.25)
	_efectos["golpe"] = _crear(0.1, 320.0, 110.0, 0.4, 0.6)
	# Tres graznidos distintos para que no se repita siempre el mismo
	_efectos["golpe_pavo"] = [_crear_graznido(590.0, 13.0), _crear_graznido(520.0, 16.0), _crear_graznido(670.0, 11.0)]
	_efectos["pavo"] = _crear(0.35, 620.0, 380.0, 0.05, 0.35, 24.0)
	_efectos["muerte"] = _crear(0.45, 900.0, 90.0, 0.45, 0.6, 18.0)
	_efectos["dano"] = _crear(0.2, 180.0, 70.0, 0.3, 0.7)
	_efectos["recoger"] = _crear(0.18, 520.0, 1040.0, 0.0, 0.35)


## `alcance` es la distancia a la que empieza a oírse más flojo.
func tocar(nombre: String, donde := Vector3.INF, alcance := 8.0) -> void:
	var sonido: AudioStream = _efectos[nombre].pick_random() if _efectos[nombre] is Array else _efectos[nombre]
	var tono := randf_range(0.92, 1.08)
	if donde == Vector3.INF:
		var a := AudioStreamPlayer.new()
		a.stream = sonido
		a.pitch_scale = tono
		_soltar(a)
		a.play()
	else:
		var b := AudioStreamPlayer3D.new()
		b.stream = sonido
		b.pitch_scale = tono
		b.unit_size = alcance
		_soltar(b)
		b.global_position = donde
		b.play()


func _soltar(nodo: Node) -> void:
	add_child(nodo)
	nodo.connect("finished", nodo.queue_free)


## `ruido` va de 0 (tono puro) a 1. `gorjeo` son los pulsos por segundo.
func _crear(duracion: float, desde: float, hasta: float, ruido: float, volumen: float, gorjeo := 0.0) -> AudioStreamWAV:
	var n := int(duracion * FRECUENCIA)
	var datos := PackedByteArray()
	datos.resize(n * 2)
	var fase := 0.0
	for i in n:
		var t := float(i) / n
		fase += lerpf(desde, hasta, t) / FRECUENCIA
		var v := lerpf(sin(fase * TAU), randf_range(-1.0, 1.0), ruido) * (1.0 - t) * (1.0 - t) * volumen
		if gorjeo > 0.0:
			v *= 0.55 + 0.45 * sin(float(i) / FRECUENCIA * gorjeo * TAU)
		datos.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	return _envolver(datos)


## Brazo cortando el aire: soplido grave que entra suave, pasa rápido y se apaga.
func _crear_soplido() -> AudioStreamWAV:
	var n := int(0.2 * FRECUENCIA)
	var onda := PackedFloat32Array()
	onda.resize(n)
	var bajo := 0.0
	var banda := 0.0
	var bajo_2 := 0.0
	var banda_2 := 0.0
	for i in n:
		var t := float(i) / n
		var ruido := randf_range(-1.0, 1.0)
		# Dos filtros: el cuerpo del soplido, que sube y baja, y un poco de aire por encima
		var f := 2.0 * sin(PI * (130.0 + 210.0 * sin(PI * pow(t, 0.7))) / FRECUENCIA)
		bajo += f * banda
		banda += f * (ruido - bajo - 0.45 * banda)
		var f2 := 2.0 * sin(PI * lerpf(1900.0, 900.0, t) / FRECUENCIA)
		bajo_2 += f2 * banda_2
		banda_2 += f2 * (ruido - bajo_2 - 0.9 * banda_2)
		var forma := smoothstep(0.0, 0.3, t) * pow(1.0 - t, 1.3)
		onda[i] = (banda + 0.09 * banda_2) * forma
	return _normalizar(onda, 0.6)


## Bola de nieve que revienta: chasquido corto, golpe grave que cae y nieve desmoronándose.
func _crear_rotura() -> AudioStreamWAV:
	var n := int(0.24 * FRECUENCIA)
	var onda := PackedFloat32Array()
	onda.resize(n)
	var fase := 0.0
	var suave := 0.0
	for i in n:
		var s := float(i) / FRECUENCIA
		var ruido := randf_range(-1.0, 1.0)
		suave += 0.22 * (ruido - suave)
		fase += (75.0 + 130.0 * exp(-s * 38.0)) / FRECUENCIA
		var golpe := sin(fase * TAU) * exp(-s * 26.0)
		var chasquido := ruido * 0.5 * exp(-s * 260.0)
		var crujido := suave * 1.5 * exp(-s * 24.0) * (0.55 + 0.45 * signf(sin(s * 420.0)))
		onda[i] = (golpe + chasquido + crujido) * minf(1.0, i / 12.0)
	return _normalizar(onda, 0.8)


## Pavo que recibe un bolazo: golpe blando en las plumas y graznido rasgado que cae de tono.
func _crear_graznido(tono: float, temblor: float) -> AudioStreamWAV:
	var n := int(0.36 * FRECUENCIA)
	var onda := PackedFloat32Array()
	onda.resize(n)
	var fase := 0.0
	var fase_golpe := 0.0
	for i in n:
		var s := float(i) / FRECUENCIA
		var t := float(i) / n
		fase_golpe += (80.0 + 120.0 * exp(-s * 35.0)) / FRECUENCIA
		var golpe := sin(fase_golpe * TAU) * exp(-s * 22.0) * 0.9
		# La voz entra justo después del golpe
		var v := clampf((s - 0.02) / 0.34, 0.0, 1.0)
		fase += tono * (1.12 - 0.42 * v) * (1.0 + 0.09 * sin(s * temblor * TAU)) / FRECUENCIA
		var voz := 0.35 * sin(fase * TAU) + sin(fase * 2.0 * TAU) + 0.85 * sin(fase * 3.0 * TAU) \
			+ 0.6 * sin(fase * 4.0 * TAU) + 0.3 * sin(fase * 6.0 * TAU)
		var rasgado := 0.7 + 0.3 * signf(sin(s * 58.0 * TAU))
		var aire := randf_range(-1.0, 1.0) * 0.45
		var forma := smoothstep(0.0, 0.06, v) * pow(1.0 - v, 1.4)
		onda[i] = (golpe + 0.42 * (voz * rasgado + aire) * forma) * minf(1.0, i / 12.0)
	return _normalizar(onda, 0.95)


func _normalizar(onda: PackedFloat32Array, volumen: float) -> AudioStreamWAV:
	var pico := 0.001
	for v in onda:
		pico = maxf(pico, absf(v))
	var datos := PackedByteArray()
	datos.resize(onda.size() * 2)
	for i in onda.size():
		datos.encode_s16(i * 2, int(onda[i] / pico * volumen * 32000.0))
	return _envolver(datos)


func _envolver(datos: PackedByteArray) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = FRECUENCIA
	s.data = datos
	return s
