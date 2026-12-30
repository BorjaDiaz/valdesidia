extends Node
## Efectos provisionales generados por código, sin archivos de audio.

const FRECUENCIA := 22050
var _efectos := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_efectos["lanzar"] = _crear_soplido()
	_efectos["romper"] = _crear_rotura()
	_efectos["mear"] = _crear_chorro(true)
	_efectos["chorro"] = _crear_chorro(false)
	_efectos["chof"] = _crear(0.18, 560.0, 150.0, 0.35, 0.5, 34.0)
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


## Chorrito sobre la nieve: goteo rápido con borboteo. Con `cremallera`, se oye antes bajarla.
func _crear_chorro(cremallera: bool) -> AudioStreamWAV:
	var antes := int(0.17 * FRECUENCIA) if cremallera else 0
	var n := int(0.62 * FRECUENCIA)
	var onda := PackedFloat32Array()
	onda.resize(antes + n)
	var bajo := 0.0
	var banda := 0.0
	var diente := 0.0
	for i in antes:
		var t := float(i) / antes
		diente = fposmod(diente + lerpf(95.0, 190.0, t) / FRECUENCIA, 1.0)
		var f := 2.0 * sin(PI * lerpf(1300.0, 3000.0, t) / FRECUENCIA)
		bajo += f * banda
		banda += f * (randf_range(-1.0, 1.0) * exp(-diente * 5.0) - bajo - 0.4 * banda)
		onda[i] = 1.5 * banda * minf(t * 8.0, 1.0) * minf((1.0 - t) * 8.0, 1.0)
	var gota := 0.0
	var tono := 1300.0
	var fase := 0.0
	var falta := 0
	for i in n:
		var t := float(i) / n
		falta -= 1
		if falta <= 0:
			falta = randi_range(130, 420)
			gota = randf_range(0.3, 1.0)
			tono = randf_range(1000.0, 1700.0) if randf() < 0.65 else randf_range(1900.0, 3400.0)
		gota *= 0.988
		tono *= 1.00012
		fase += tono * TAU / FRECUENCIA
		var ruido := randf_range(-1.0, 1.0)
		var f := 2.0 * sin(PI * 1900.0 / FRECUENCIA)
		bajo += f * banda
		banda += f * (ruido - bajo - 0.9 * banda)
		onda[antes + i] = (sin(fase) * gota + 0.28 * banda) * minf(t * 10.0, 1.0) * minf((1.0 - t) * 4.0, 1.0)
	return _normalizar(onda, 0.45)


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


## Voces de pavo. El gluglú de verdad es un grito que sube y un traqueteo muy rápido de la
## garganta (unas 24 veces por segundo) que se va frenando y bajando de tono.
func _crear_pavos() -> void:
	var gluglus := []
	var graznidos := []
	var muertes := []
	for tono: float in [1.0, 0.93, 1.08]:
		gluglus.append(_crear_voz(0.86, tono, [0.0, 550.0, 0.1, 585.0, 0.15, 770.0, 0.23, 690.0, 0.5, 650.0, 0.75, 590.0, 1.0, 530.0],
			Vector2(25.0, 13.0), Vector2(0.15, 0.95), 0.0, 0.42))
	for tono: float in [1.0, 1.1]:
		# Bolazo: el mismo grito, de golpe y cayendo, con un par de sacudidas al final
		graznidos.append(_crear_voz(0.34, tono, [0.0, 690.0, 0.18, 840.0, 0.5, 720.0, 1.0, 500.0],
			Vector2(26.0, 18.0), Vector2(0.05, 0.9), 0.8, 0.65))
		# Muerte: grito largo y gluglú que se queda sin aire
		muertes.append(_crear_voz(1.0, tono, [0.0, 700.0, 0.08, 860.0, 0.26, 720.0, 0.45, 610.0, 0.75, 470.0, 1.0, 330.0],
			Vector2(25.0, 7.0), Vector2(0.1, 1.0), 0.8, 0.65, 0.46))
	_efectos["arcada"] = _crear_voz(0.5, 1.0, [0.0, 330.0, 0.25, 470.0, 0.6, 380.0, 1.0, 240.0],
		Vector2(17.0, 11.0), Vector2(0.7, 0.9), 0.0, 0.5)
	_efectos["pavo"] = gluglus
	_efectos["golpe_pavo"] = graznidos
	_efectos["muerte_pavo"] = muertes


## `curva` son pares [momento de 0 a 1, tono en hercios]. `ritmo` son las sacudidas por
## segundo y `hondura` cuánto se corta la voz entre ellas (0 a 1), al empezar y al acabar.
## `golpe` añade el impacto del principio y `suelo` (segundos) el del cuerpo al caer.
func _crear_voz(duracion: float, tono: float, curva: Array, ritmo: Vector2, hondura: Vector2,
		golpe: float, volumen: float, suelo := -1.0) -> AudioStreamWAV:
	var n := int(duracion * FRECUENCIA)
	var onda := PackedFloat32Array()
	onda.resize(n + int(0.1 * FRECUENCIA))
	var tramo := 0
	var fase := 0.0
	var sacudida := 0.0
	var desafina := 0.0
	var fuerza := 1.0
	var filtro_1 := 0.0
	var filtro_2 := 0.0
	var tiembla := 0.0
	var bajo := 0.0
	var banda := 0.0
	for i in n:
		var t := float(i) / n
		while tramo < curva.size() - 4 and t > curva[tramo + 2]:
			tramo += 2
		var f: float = lerpf(curva[tramo + 1], curva[tramo + 3], smoothstep(curva[tramo], curva[tramo + 2], t)) * tono
		# Cada sacudida desafina un poco distinto: si no, suena a máquina
		var antes := floorf(sacudida)
		sacudida += lerpf(ritmo.x, ritmo.y, t * t) / FRECUENCIA
		if floorf(sacudida) > antes:
			desafina = randf_range(-0.07, 0.07)
			fuerza = randf_range(0.55, 1.0)
		var onda_garganta := 0.5 - 0.5 * cos(sacudida * TAU)
		# Entre sacudidas la voz se rompe en ronquera, y solo al final llega a callarse
		var ronca := smoothstep(0.1, 0.26, t) * (1.0 - onda_garganta)
		var corte := lerpf(hondura.x, hondura.y, smoothstep(0.1, 1.0, t))
		tiembla += 0.02 * (randf_range(-1.0, 1.0) - tiembla)
		f *= 1.0 + desafina * minf(t * 6.0, 1.0) + (0.06 + 0.14 * corte) * (onda_garganta - 0.5) + (0.3 + 1.1 * ronca) * tiembla
		fase += f * TAU / FRECUENCIA
		# Lo que más suena es el segundo armónico; el tercero solo destaca en el grito inicial
		var voz := 0.5 * sin(fase) + sin(fase * 2.0 + 0.6) + lerpf(0.85, 0.22, smoothstep(0.08, 0.25, t)) * sin(fase * 3.0) \
			+ 0.16 * sin(fase * 4.0) + 0.1 * sin(fase * 5.0)
		var aire := randf_range(-1.0, 1.0)
		var fa := 2.0 * sin(PI * (f * 2.4) / FRECUENCIA)
		bajo += fa * banda
		banda += fa * (aire - bajo - 0.8 * banda)
		var forma := minf(i / 500.0, 1.0) * minf((n - i) / 900.0, 1.0) * (1.0 - corte * (1.0 - onda_garganta))
		# Saturada, como un animal gritando a pleno pulmón
		var bruto := tanh(1.5 * (voz * (1.0 - 0.85 * ronca) * lerpf(1.0, fuerza, minf(t * 5.0, 1.0)) + (0.6 + 1.5 * ronca) * banda + (0.1 + 0.25 * ronca) * aire) * forma)
		# Sin los agudos de más, que la hacían sonar a radio mal sintonizada
		filtro_1 += 0.72 * (bruto - filtro_1)
		filtro_2 += 0.72 * (filtro_1 - filtro_2)
		onda[i] = filtro_2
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
