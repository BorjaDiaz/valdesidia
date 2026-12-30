extends Node
## Efectos provisionales generados por código, sin archivos de audio.

const FRECUENCIA := 22050
var _efectos := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_efectos["lanzar"] = _crear(0.12, 500.0, 220.0, 0.5, 0.25)
	_efectos["bote"] = _crear(0.07, 260.0, 160.0, 0.1, 0.5)
	_efectos["trabuco"] = _crear(0.4, 140.0, 35.0, 0.75, 0.9)
	_efectos["sin_balas"] = _crear(0.05, 900.0, 700.0, 0.0, 0.25)
	_efectos["golpe"] = _crear(0.1, 320.0, 110.0, 0.4, 0.6)
	_efectos["pavo"] = _crear(0.35, 620.0, 380.0, 0.05, 0.35, 24.0)
	_efectos["muerte"] = _crear(0.45, 900.0, 90.0, 0.45, 0.6, 18.0)
	_efectos["dano"] = _crear(0.2, 180.0, 70.0, 0.3, 0.7)
	_efectos["recoger"] = _crear(0.18, 520.0, 1040.0, 0.0, 0.35)


func tocar(nombre: String, donde := Vector3.INF) -> void:
	var tono := randf_range(0.92, 1.08)
	if donde == Vector3.INF:
		var a := AudioStreamPlayer.new()
		a.stream = _efectos[nombre]
		a.pitch_scale = tono
		_soltar(a)
		a.play()
	else:
		var b := AudioStreamPlayer3D.new()
		b.stream = _efectos[nombre]
		b.pitch_scale = tono
		b.unit_size = 8.0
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
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = FRECUENCIA
	s.data = datos
	return s
