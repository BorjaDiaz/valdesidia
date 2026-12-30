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
	_crear_pavos()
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


## Voces de pavo. Cada nota es [segundos, tono al entrar, en medio y al salir, volumen, ronquera].
func _crear_pavos() -> void:
	var gluglus := []
	var graznidos := []
	var muertes := []
	for tono: float in [1.0, 0.9, 1.12]:
		# "Gluglugluglú": sílabas rápidas que suben y caen, con la última más larga
		var glu := [[0.09, 420.0 * tono, 640.0 * tono, 560.0 * tono, 0.6, 0.1]]
		var silabas := randi_range(5, 7)
		for i in silabas:
			var baja := tono * (1.0 - 0.035 * i)
			glu.append([0.072, 390.0 * baja, 690.0 * baja, 430.0 * baja, 1.0 - 0.07 * i, 0.15])
		glu.append([0.16, 430.0 * tono, 520.0 * tono, 300.0 * tono, 0.55, 0.35])
		gluglus.append(_crear_voz(glu, 0.0, 0.55))
		# Bolazo: grito que se arquea, cae y acaba ronco
		graznidos.append(_crear_voz([
			[0.19, 385.0 * tono, 400.0 * tono, 270.0 * tono, 1.0, 0.2],
			[0.1, 270.0 * tono, 255.0 * tono, 210.0 * tono, 0.6, 0.75]], 0.8, 0.95))
		# Muerte: grito más largo, gluglú que se ahoga y golpe del cuerpo contra el suelo
		var fin := [[0.3, 430.0 * tono, 450.0 * tono, 250.0 * tono, 1.0, 0.3]]
		for i in 4:
			var cae := tono * (0.8 - 0.1 * i)
			fin.append([0.085 + 0.02 * i, 330.0 * cae, 520.0 * cae, 300.0 * cae, 0.6 - 0.12 * i, 0.3 + 0.1 * i])
		muertes.append(_crear_voz(fin, 0.8, 0.95, 0.46))
	_efectos["pavo"] = gluglus
	_efectos["golpe_pavo"] = graznidos
	_efectos["muerte_pavo"] = muertes


## Garganta de ave: zumbido y aire pasados por dos resonancias. `golpe` añade el impacto
## del principio y `suelo` (segundos) el del cuerpo al caer.
func _crear_voz(notas: Array, golpe: float, volumen: float, suelo := -1.0) -> AudioStreamWAV:
	var onda := PackedFloat32Array()
	var fase := 0.0
	var b1 := 0.0
	var a1 := 0.0
	var b2 := 0.0
	var a2 := 0.0
	for nota: Array in notas:
		var n := int(nota[0] * FRECUENCIA)
		for i in n:
			var t := float(i) / n
			var tono: float = lerpf(lerpf(nota[1], nota[2], minf(t * 2.5, 1.0)), nota[3], smoothstep(0.35, 1.0, t))
			tono *= 1.0 + randf_range(-0.25, 0.25) * nota[5]
			fase = fposmod(fase + tono / FRECUENCIA, 1.0)
			var ronquera: float = nota[5]
			var fuente := (fase * 2.0 - 1.0) * (1.0 - 0.5 * ronquera) + randf_range(-1.0, 1.0) * (0.12 + 0.6 * ronquera)
			# La boca se abre y se cierra en cada nota
			var boca := sin(PI * minf(t * 1.15, 1.0))
			var f1 := 2.0 * sin(PI * (950.0 + 650.0 * boca) / FRECUENCIA)
			var f2 := 2.0 * sin(PI * (2100.0 + 700.0 * boca) / FRECUENCIA)
			b1 += f1 * a1
			a1 += f1 * (fuente - b1 - 0.3 * a1)
			b2 += f2 * a2
			a2 += f2 * (fuente - b2 - 0.35 * a2)
			var forma := minf(t * 9.0, 1.0) * minf((1.0 - t) * 3.5, 1.0)
			onda.append((a1 + 0.45 * a2) * forma * nota[4])
	var pico := 0.001
	for v in onda:
		pico = maxf(pico, absf(v))
	for i in onda.size():
		onda[i] /= pico
	# Silencio al final para que quepan los golpes graves
	var final := PackedFloat32Array()
	final.resize(int(0.12 * FRECUENCIA))
	onda.append_array(final)
	if golpe > 0.0:
		_sumar_golpe(onda, 0.0, golpe)
	if suelo >= 0.0:
		_sumar_golpe(onda, suelo, 1.1)
	return _normalizar(onda, volumen)


func _sumar_golpe(onda: PackedFloat32Array, cuando: float, fuerza: float) -> void:
	var fase := 0.0
	var desde := int(cuando * FRECUENCIA)
	for i in range(desde, onda.size()):
		var s := float(i - desde) / FRECUENCIA
		fase += (75.0 + 130.0 * exp(-s * 35.0)) / FRECUENCIA
		onda[i] += sin(fase * TAU) * exp(-s * 22.0) * fuerza * minf(1.0, (i - desde) / 12.0)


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
