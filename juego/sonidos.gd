extends Node
## Efectos: muchos generados por código; el balón, el chorrito, el desatascador, las croquetas, la gallina, las vacas, los pedos, el abuelo, la churrera, la Pupamatic y el arma experimental salen de grabaciones libres (ver README).

const FRECUENCIA := 22050
## Decibelios que se le quitan a cada sonido, medidos para que ninguno se coma a los demás: lo que
## más se oye son los golpes y las explosiones, luego los disparos y muy por debajo los ronquidos.
const NIVEL := {
	ronquido = -24,
	rayo_encoger = -17, rata = -17,
	cloqueo = -15, rayo_botijo = -15,
	mugido = -14, vaca_misil = -14,
	premio = -16,
	grito_gallina = -12, verbena = -12, tapon = -12, encoger = -12, pasodoble = -12, poner_fuerte = -12, apreton = -12, poner = -12, pavo = -12, jabali = -9, bufido = -9, embestida = -11, huesos = -12, rafaga_ratas = -18,
	queja = -11,
	tapon_fuerte = -10, misil = -10, crujido = -10, romper_barro = -10, dardo = -10, cargar_dardos = -10,
	dolor_pavo = -9, plas = -9, golpe_pavo = -9, golpe_jabali = -10, arcada = -9, huevo = -9, quemar = -9, castaneteo = -9, pedito = -9,
	lanzar_ardiendo = -8, estampar = -14, festin = -8, punado = -8, cinta = -8, dardo_da = -8,
	plas_fuerte = -7, muerte_pavo = -7, muerte_jabali = -10, pisoton = -7, ventosa = -7, botijo = -7, despegar = -7, prender = -7, hurgar = -7, llenar = -7,
	pedorron = -6, encasquetar = -6, mordisco = -6,
	estallido = -7, gas = -8, ruleta = -12, churro = -5,
	bazucazo = -6, chut = -4, ahogado = -4, lanzar = -4, recoger = -4, churro_da = -4,
	estallido_vaca = -6, misil_da = -3, golpe_vaca = -3, eructo = -3,
	chut_fuerte = -2,
	ambiente = -20, pelea = -19, persiana = -7, persiana_sube = -11, sello = -5, silbato = -14, rodar = -9,
}
## Para bajar o subir todos los efectos y la música a la vez.
const GENERAL := 0.0

var _pasodoble: AudioStreamPlayer
var _pelea: AudioStreamPlayer
var _bajada: Tween
var _chocolate: AudioStreamPlayer
var _efectos := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Sin esto, varios golpes a la vez se pasan de volumen y crujen
	var tope := AudioEffectHardLimiter.new()
	tope.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, tope)
	_efectos["lanzar"] = _crear_soplido()
	_efectos["romper"] = _crear_rotura()
	_efectos["cremallera"] = [_crear_cremallera(), _crear_cremallera(), _crear_cremallera()]
	_efectos["chorro"] = [load("res://sonidos/chorro_1.wav"), load("res://sonidos/chorro_2.wav"), load("res://sonidos/chorro_3.wav")]
	_efectos["chof"] = _crear(0.18, 560.0, 150.0, 0.35, 0.5, 34.0)
	_efectos["chut"] = [load("res://sonidos/patada_1.wav"), load("res://sonidos/patada_2.wav")]
	_efectos["chut_fuerte"] = [load("res://sonidos/patadon_1.wav"), load("res://sonidos/patadon_2.wav")]
	_efectos["bote"] = [load("res://sonidos/bote_1.wav"), load("res://sonidos/bote_2.wav"), load("res://sonidos/bote_3.wav")]
	_efectos["plas"] = [_crear_plas(1.0, 0.0), _crear_plas(1.07, 0.0), _crear_plas(0.94, 0.0)]
	_efectos["plas_fuerte"] = [_crear_plas(0.9, 1.0), _crear_plas(0.84, 1.0), _crear_plas(0.96, 1.0)]
	_efectos["tapon"] = [load("res://sonidos/tapon_1.wav"), load("res://sonidos/tapon_2.wav"), load("res://sonidos/tapon_3.wav")]
	_efectos["tapon_fuerte"] = [load("res://sonidos/tapon_fuerte_1.wav"), load("res://sonidos/tapon_fuerte_2.wav")]
	_efectos["ventosa"] = [load("res://sonidos/ventosa_1.wav"), load("res://sonidos/ventosa_2.wav"), load("res://sonidos/ventosa_3.wav")]
	_efectos["despegar"] = load("res://sonidos/despegar_1.wav")
	_efectos["encajar"] = _crear(0.045, 420.0, 760.0, 0.25, 0.3)
	_efectos["gas"] = _crear_gas(LanzaDesatascadores.PRESION)
	_efectos["punado"] = load("res://sonidos/punado_1.wav")
	_efectos["crujido"] = [load("res://sonidos/crujido_1.wav"), load("res://sonidos/crujido_2.wav"), load("res://sonidos/crujido_3.wav")]
	_efectos["prender"] = load("res://sonidos/prender_1.wav")
	_efectos["lanzar_ardiendo"] = load("res://sonidos/lanzar_ardiendo_1.wav")
	_efectos["hurgar"] = load("res://sonidos/hurgar_1.wav")
	_efectos["estallido"] = [load("res://sonidos/estallido_1.wav"), load("res://sonidos/estallido_2.wav")]
	_efectos["pasodoble"] = load("res://sonidos/pasodoble_1.wav")
	_efectos["verbena"] = load("res://sonidos/verbena_1.wav")
	_efectos["cinta"] = load("res://sonidos/cinta_1.wav")
	_efectos["tecla"] = load("res://sonidos/tecla_1.wav")
	_efectos["poner"] = [load("res://sonidos/poner_1.wav"), load("res://sonidos/poner_2.wav"), load("res://sonidos/poner_3.wav")]
	_efectos["poner_fuerte"] = [load("res://sonidos/poner_fuerte_1.wav"), load("res://sonidos/poner_fuerte_2.wav")]
	_efectos["cloqueo"] = [load("res://sonidos/cloqueo_1.wav"), load("res://sonidos/cloqueo_2.wav"), load("res://sonidos/cloqueo_3.wav")]
	_efectos["grito_gallina"] = [load("res://sonidos/grito_gallina_1.wav"), load("res://sonidos/grito_gallina_2.wav")]
	_efectos["huevo"] = [load("res://sonidos/huevo_1.wav"), load("res://sonidos/huevo_2.wav"), load("res://sonidos/huevo_3.wav")]
	_efectos["mugido"] = [load("res://sonidos/mugido_1.wav"), load("res://sonidos/mugido_2.wav"), load("res://sonidos/mugido_3.wav")]
	_efectos["bazucazo"] = [load("res://sonidos/bazucazo_1.wav"), load("res://sonidos/bazucazo_2.wav")]
	_efectos["vaca_misil"] = load("res://sonidos/vaca_misil_1.wav")
	_efectos["estallido_vaca"] = [load("res://sonidos/estallido_vaca_1.wav"), load("res://sonidos/estallido_vaca_2.wav")]
	_efectos["encasquetar"] = [load("res://sonidos/encasquetar_1.wav"), load("res://sonidos/encasquetar_2.wav")]
	_efectos["golpe_vaca"] = [load("res://sonidos/patadon_1.wav"), load("res://sonidos/patadon_2.wav")]
	_efectos["pedorron"] = [load("res://sonidos/pedorron_1.wav"), load("res://sonidos/pedorron_2.wav"), load("res://sonidos/pedorron_3.wav")]
	_efectos["pedito"] = [load("res://sonidos/pedito_1.wav"), load("res://sonidos/pedito_2.wav"), load("res://sonidos/pedito_3.wav")]
	_efectos["ronquido"] = [load("res://sonidos/ronquido_1.wav"), load("res://sonidos/ronquido_2.wav"), load("res://sonidos/ronquido_3.wav")]
	_efectos["queja"] = [load("res://sonidos/queja_1.wav"), load("res://sonidos/queja_2.wav")]
	_efectos["apreton"] = [load("res://sonidos/apreton_1.wav"), load("res://sonidos/apreton_2.wav")]
	_efectos["churro"] = [load("res://sonidos/churro_1.wav"), load("res://sonidos/churro_2.wav"), load("res://sonidos/churro_3.wav")]
	_efectos["churro_da"] = [load("res://sonidos/churro_da_1.wav"), load("res://sonidos/churro_da_2.wav"), load("res://sonidos/churro_da_3.wav")]
	_efectos["quemar"] = [load("res://sonidos/quemar_1.wav"), load("res://sonidos/quemar_2.wav")]
	_efectos["llenar"] = load("res://sonidos/llenar_1.wav")
	_efectos["dardo"] = [load("res://sonidos/dardo_1.wav"), load("res://sonidos/dardo_2.wav"), load("res://sonidos/dardo_3.wav")]
	_efectos["dardo_da"] = [load("res://sonidos/dardo_da_1.wav"), load("res://sonidos/dardo_da_2.wav"), load("res://sonidos/dardo_da_3.wav")]
	_efectos["misil"] = load("res://sonidos/misil_1.wav")
	_efectos["misil_da"] = [load("res://sonidos/misil_da_1.wav"), load("res://sonidos/misil_da_2.wav")]
	_efectos["cargar_dardos"] = load("res://sonidos/cargar_dardos_1.wav")
	_efectos["rata"] = [load("res://sonidos/rata_1.wav"), load("res://sonidos/rata_2.wav"), load("res://sonidos/rata_3.wav"), load("res://sonidos/rata_4.wav")]
	_efectos["mordisco"] = [load("res://sonidos/mordisco_1.wav"), load("res://sonidos/mordisco_2.wav")]
	_efectos["rayo_encoger"] = load("res://sonidos/rayo_encoger.wav")
	_efectos["rayo_botijo"] = load("res://sonidos/rayo_botijo.wav")
	_efectos["estampar"] = [load("res://sonidos/estampar_1.wav"), load("res://sonidos/estampar_2.wav")]
	_efectos["festin"] = load("res://sonidos/festin_1.wav")
	_efectos["eructo"] = load("res://sonidos/eructo_1.wav")
	_efectos["huesos"] = load("res://sonidos/huesos_1.wav")
	_efectos["castaneteo"] = load("res://sonidos/castaneteo_1.wav")
	_efectos["rafaga_ratas"] = [load("res://sonidos/rafaga_ratas_1.wav"), load("res://sonidos/rafaga_ratas_2.wav"), load("res://sonidos/rafaga_ratas_3.wav")]
	_efectos["encoger"] = load("res://sonidos/encoger_1.wav")
	_efectos["botijo"] = load("res://sonidos/botijo_1.wav")
	_efectos["romper_barro"] = [load("res://sonidos/romper_barro_1.wav"), load("res://sonidos/romper_barro_2.wav")]
	_efectos["pisoton"] = load("res://sonidos/pisoton_1.wav")
	_efectos["premio"] = load("res://sonidos/premio_1.wav")
	_efectos["ruleta"] = load("res://sonidos/ruleta_1.wav")
	_efectos["jabali"] = [load("res://sonidos/jabali_1.wav"), load("res://sonidos/jabali_2.wav"), load("res://sonidos/jabali_3.wav"), load("res://sonidos/jabali_4.wav")]
	_efectos["golpe_jabali"] = [load("res://sonidos/golpe_jabali_1.wav"), load("res://sonidos/golpe_jabali_2.wav"), load("res://sonidos/golpe_jabali_3.wav"), load("res://sonidos/golpe_jabali_4.wav")]
	_efectos["muerte_jabali"] = [load("res://sonidos/muerte_jabali_1.wav"), load("res://sonidos/muerte_jabali_2.wav")]
	_efectos["bufido"] = load("res://sonidos/bufido_1.wav")
	_efectos["embestida"] = load("res://sonidos/embestida_1.wav")
	_efectos["sello"] = load("res://sonidos/sello_1.wav")
	_efectos["persiana"] = load("res://sonidos/persiana_1.wav")
	_efectos["persiana_sube"] = load("res://sonidos/persiana_2.wav")
	_efectos["silbato"] = load("res://sonidos/silbato_1.wav")
	_efectos["ambiente"] = load("res://sonidos/ambiente_1.wav")
	_efectos["rodar"] = load("res://sonidos/rodar_1.wav")
	_efectos["pelea"] = load("res://sonidos/pelea_1.wav")
	_efectos["puf"] = _efectos["romper"]
	_efectos["sin_balas"] = _crear(0.05, 900.0, 700.0, 0.0, 0.25)
	_efectos["golpe"] = _crear(0.1, 320.0, 110.0, 0.4, 0.6)
	_crear_pavos()
	_efectos["ahogado"] = _efectos["golpe_pavo"].map(_ahogar) if _efectos["golpe_pavo"] is Array else _ahogar(_efectos["golpe_pavo"])
	_efectos["dano"] = _crear(0.2, 180.0, 70.0, 0.3, 0.7)
	_efectos["recoger"] = _crear(0.18, 520.0, 1040.0, 0.0, 0.35)


func nivel(nombre: String) -> float:
	return GENERAL + (NIVEL.get(nombre, 0) as float)


## Sin el tope, lo que suena cerca se oiría más fuerte de lo que le toca.
func _ajustar(a: AudioStreamPlayer3D, nombre: String) -> void:
	a.volume_db = nivel(nombre)
	a.max_db = a.volume_db


## `alcance` es la distancia a la que empieza a oírse más flojo.
func tocar(nombre: String, donde := Vector3.INF, alcance := 8.0) -> void:
	if nombre == "":
		return
	var sonido: AudioStream = _efectos[nombre].pick_random() if _efectos[nombre] is Array else _efectos[nombre]
	var tono := randf_range(0.92, 1.08)
	if donde == Vector3.INF:
		var a := AudioStreamPlayer.new()
		a.stream = sonido
		a.volume_db = nivel(nombre)
		a.pitch_scale = tono
		_soltar(a)
		a.play()
	else:
		var b := AudioStreamPlayer3D.new()
		b.stream = sonido
		_ajustar(b, nombre)
		b.pitch_scale = tono
		b.unit_size = alcance
		_soltar(b)
		b.global_position = donde
		b.play()


## El mismo sonido, más agudo.
func tocar_agudo(nombre: String, donde: Vector3, tono: float, alcance := 8.0) -> void:
	tocar(nombre, donde, alcance)
	var ultimo := get_child(get_child_count() - 1)
	ultimo.set("pitch_scale", tono * randf_range(0.93, 1.07))


## Suena pegado a algo que se mueve y se corta con él.
func seguir(nombre: String, quien: Node3D, alcance := 8.0) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.stream = _efectos[nombre].pick_random() if _efectos[nombre] is Array else _efectos[nombre]
	_ajustar(a, nombre)
	a.unit_size = alcance
	quien.add_child(a)
	a.play()
	return a


## Música, siempre a su tono para no perder el compás. Con `donde`, sale de ese objeto.
func musica(nombre: String, donde: Node3D = null) -> Node:
	var a: Node = AudioStreamPlayer3D.new() if donde else AudioStreamPlayer.new()
	a.set("stream", _efectos[nombre])
	a.add_to_group("musica")
	a.set("volume_db", nivel(nombre))
	if donde:
		_ajustar(a as AudioStreamPlayer3D, nombre)
		a.set("unit_size", 12.0)
		donde.add_child(a)
	else:
		add_child(a)
	a.connect("finished", a.queue_free)
	a.call("play")
	return a


## El pasodoble suena mientras quede baile. Si ya estaba sonando, sigue por donde iba, sin perder el compás.
func pasodoble(segundos: float) -> void:
	if not is_instance_valid(_pasodoble) or _pasodoble.is_queued_for_deletion():
		callar_musica()
		var cinta := _efectos["pasodoble"] as AudioStreamWAV
		cinta.loop_mode = AudioStreamWAV.LOOP_FORWARD
		cinta.loop_end = roundi(cinta.get_length() * cinta.mix_rate)
		_pasodoble = musica("pasodoble") as AudioStreamPlayer
		Baile.empieza_musica()
	if _bajada:
		_bajada.kill()
	_pasodoble.volume_db = nivel("pasodoble")
	_bajada = _pasodoble.create_tween()
	_bajada.tween_interval(segundos - 0.4)
	_bajada.tween_property(_pasodoble, "volume_db", -40.0, 0.5)
	_bajada.tween_callback(_pasodoble.queue_free)


## Pájaros y brisa de fondo, en bucle, mientras exista `mapa`.
func ambiente(mapa: Node) -> void:
	var cinta := _efectos["ambiente"] as AudioStreamWAV
	cinta.loop_mode = AudioStreamWAV.LOOP_FORWARD
	cinta.loop_end = roundi(cinta.get_length() * cinta.mix_rate)
	var a := AudioStreamPlayer.new()
	a.stream = cinta
	a.volume_db = nivel("ambiente")
	mapa.add_child(a)
	a.play()


## La música de las peleas con oleadas. Si pones el radiocasete, se calla hasta que acabe.
func pelea(si: bool) -> void:
	if si and not is_instance_valid(_pelea):
		var cinta := _efectos["pelea"] as AudioStreamWAV
		cinta.loop_mode = AudioStreamWAV.LOOP_FORWARD
		cinta.loop_end = roundi(cinta.get_length() * cinta.mix_rate)
		_pelea = AudioStreamPlayer.new()
		_pelea.stream = cinta
		_pelea.volume_db = nivel("pelea")
		add_child(_pelea)
		_pelea.play()
	elif not si and is_instance_valid(_pelea):
		var t := _pelea.create_tween()
		t.tween_property(_pelea, "volume_db", -50.0, 1.2)
		t.tween_callback(_pelea.queue_free)
		_pelea = null


func _process(_delta: float) -> void:
	if is_instance_valid(_pelea):
		_pelea.stream_paused = not get_tree().get_nodes_in_group("musica").is_empty()


func callar_musica() -> void:
	for a in get_tree().get_nodes_in_group("musica"):
		a.queue_free()


func tocar_luego(nombre: String, espera: float, donde: Vector3, alcance := 8.0) -> void:
	if espera > 0.0:
		await get_tree().create_timer(espera, false).timeout
	tocar(nombre, donde, alcance)


## El chorro de la churrera: suena en bucle mientras se le pida y se corta con un suspiro.
func chorro_chocolate(si: bool) -> void:
	if _chocolate == null:
		if not si:
			return
		var cinta := load("res://sonidos/chocolate_1.wav") as AudioStreamWAV
		cinta.loop_mode = AudioStreamWAV.LOOP_FORWARD
		cinta.loop_end = roundi(cinta.get_length() * cinta.mix_rate)
		_chocolate = AudioStreamPlayer.new()
		_chocolate.stream = cinta
		_chocolate.volume_db = -60.0
		add_child(_chocolate)
	if si and not _chocolate.playing:
		_chocolate.play()
	_chocolate.volume_db = move_toward(_chocolate.volume_db, -8.0 + GENERAL if si else -60.0, 14.0 if si else 6.0)
	if not si and _chocolate.volume_db <= -59.0:
		_chocolate.stop()


## Se baja la cremallera y mea.
func mear() -> void:
	tocar("cremallera")
	await get_tree().create_timer(0.44, false).timeout
	tocar("chorro")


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


## Balón duro contra carne: manotazo seco en la piel, puñetazo grave debajo y el cuero que
## resuena. `fuerza` de 0 a 1 añade más bajo y alarga el golpe.
func _crear_plas(tono: float, fuerza: float) -> AudioStreamWAV:
	var n := int((0.3 + 0.12 * fuerza) * FRECUENCIA)
	var onda := PackedFloat32Array()
	onda.resize(n)
	var fase := 0.0
	var fase_baja := 0.0
	var suave := 0.0
	var grueso := 0.0
	for i in n:
		var t := float(i) / FRECUENCIA
		# Piel: ruido entre 1.200 y 6.000 Hz, de golpe; la segunda capa es el escozor
		var ruido := randf_range(-1.0, 1.0)
		suave += 0.8 * (ruido - suave)
		grueso += 0.3 * (suave - grueso)
		var piel := (suave - grueso) * (3.2 * exp(-t * 120.0) + 0.8 * exp(-t * 32.0))
		piel += 0.35 * sin(t * 1750.0 * tono * TAU) * exp(-t * 130.0)
		# Puñetazo: baja de 380 a 165 Hz en un par de centésimas
		fase += (165.0 + 215.0 * exp(-t * 60.0)) * tono * TAU / FRECUENCIA
		var cuerpo := 1.25 * sin(fase) * exp(-t * (24.0 - 6.0 * fuerza))
		fase_baja += (62.0 + 50.0 * exp(-t * 30.0)) * TAU / FRECUENCIA
		cuerpo += 1.1 * fuerza * sin(fase_baja) * exp(-t * 13.0)
		var cuero := 0.22 * sin(t * 465.0 * tono * TAU) * exp(-t * 17.0)
		# Saturar lo aprieta: suena más fuerte sin subir el volumen
		onda[i] = tanh(2.2 * (piel + cuerpo + cuero)) * minf((n - i) / 500.0, 1.0)
	return _normalizar(onda, 1.0)


## La bombona soltando gas antes del Morreo: siseo que sube de tono y de volumen.
func _crear_gas(dura: float) -> AudioStreamWAV:
	var n := int(dura * FRECUENCIA)
	var onda := PackedFloat32Array()
	onda.resize(n)
	var bajo := 0.0
	var banda := 0.0
	for i in n:
		var t := float(i) / n
		var f := 2.0 * sin(PI * lerpf(1300.0, 3000.0, t) / FRECUENCIA)
		bajo += f * banda
		banda += f * (randf_range(-1.0, 1.0) - bajo - 0.55 * banda)
		onda[i] = banda * (0.25 + 0.75 * t) * minf(t * 25.0, 1.0) * minf((n - i) / 200.0, 1.0)
	return _normalizar(onda, 0.45)


## Un grito con la boca tapada: el mismo, sin agudos.
func _ahogar(grito: AudioStreamWAV) -> AudioStreamWAV:
	var n := grito.data.size() / 2
	var onda := PackedFloat32Array()
	onda.resize(n)
	var a := 0.0
	var b := 0.0
	for i in n:
		a += 0.3 * (grito.data.decode_s16(i * 2) / 32768.0 - a)
		b += 0.3 * (a - b)
		onda[i] = b
	return _normalizar(onda, 0.7)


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


## Cremallera de pantalón.
func _crear_cremallera() -> AudioStreamWAV:
	const CREMALLERA := 0.42
	var onda := PackedFloat32Array()
	onda.resize(int((CREMALLERA + 0.01) * FRECUENCIA))

	# Dientes: los primeros se oyen sueltos y luego se aceleran hasta el tope. Cada uno es un
	# clic metálico distinto con un golpecito grave en la tela.
	var n := int(CREMALLERA * FRECUENCIA)
	var clics := PackedFloat32Array()
	clics.resize(n)
	var tela := PackedFloat32Array()
	tela.resize(n)
	var i := 0
	while i < n:
		var t := float(i) / n
		var fuerza := lerpf(0.4, 1.0, t) * randf_range(0.55, 1.0)
		_sumar_diente(clics, i, fuerza)
		_sumar_chasquido(tela, i, fuerza, 0.0015)
		i += int(FRECUENCIA / (lerpf(38.0, 270.0, smoothstep(0.0, 0.8, t)) * randf_range(0.8, 1.2)))
	# Roce del carro: crece con la velocidad
	for j in n:
		var t := float(j) / n
		var fin := minf((1.0 - t) * 22.0, 1.0)
		clics[j] = (clics[j] + randf_range(-0.16, 0.16) * smoothstep(0.1, 0.8, t)) * fin
		tela[j] = (tela[j] + randf_range(-0.2, 0.2) * smoothstep(0.1, 0.6, t)) * fin
		onda[j] += clics[j] * 0.55
	_sumar_resonancia(onda, clics, 0, 950.0, 1500.0, 1.6, 0.8)
	_sumar_resonancia(onda, tela, 0, 230.0, 420.0, 1.5, 2.3)
	# Tope
	_sumar_diente(onda, n - 200, 1.1)
	var lima := 0.0
	for j in n:
		lima += 0.6 * (onda[j] - lima)
		onda[j] = lima
	_nivelar(onda, 0, n, 0.062)

	var pico := 0.0
	for v in onda:
		pico = maxf(pico, absf(v))
	return _normalizar(onda, minf(pico, 0.95))


## Deja ese trozo de la onda con un volumen medio concreto.
func _nivelar(onda: PackedFloat32Array, desde: int, hasta: int, medio: float) -> void:
	var suma := 0.0
	for i in range(desde, hasta):
		suma += onda[i] * onda[i]
	var por := medio / sqrt(maxf(suma / (hasta - desde), 0.000001))
	for i in range(desde, hasta):
		onda[i] *= por


## Clic de un diente de metal: chasquido seco con dos tintineos que cambian en cada diente.
func _sumar_diente(onda: PackedFloat32Array, donde: int, fuerza: float) -> void:
	var tono := randf_range(1900.0, 3100.0) * TAU / FRECUENCIA
	var agudo := randf_range(4200.0, 7600.0) * TAU / FRECUENCIA
	for i in mini(int(0.007 * FRECUENCIA), onda.size() - donde):
		var t := float(i) / FRECUENCIA
		onda[donde + i] += fuerza * (randf_range(-1.0, 1.0) * exp(-t * 1100.0) + 0.3 * sin(tono * i) * exp(-t * 700.0) + 0.3 * sin(agudo * i) * exp(-t * 900.0))


## Un golpecito de ruido que se apaga en `dura` segundos.
func _sumar_chasquido(onda: PackedFloat32Array, donde: int, fuerza: float, dura: float) -> void:
	for i in mini(int(dura * 4.0 * FRECUENCIA), onda.size() - donde):
		onda[donde + i] += randf_range(-1.0, 1.0) * fuerza * exp(-i / (dura * FRECUENCIA))


## Pasa `golpes` por una resonancia de `tono` a `hasta` Hz y la suma a la onda.
func _sumar_resonancia(onda: PackedFloat32Array, golpes: PackedFloat32Array, desde: int, tono: float, hasta: float, q: float, volumen: float) -> void:
	var bajo := 0.0
	var banda := 0.0
	for i in golpes.size():
		var f := 2.0 * sin(PI * lerpf(tono, hasta, float(i) / golpes.size()) / FRECUENCIA)
		bajo += f * banda
		banda += f * (golpes[i] - bajo - banda / q)
		onda[desde + i] += banda / sqrt(q) * volumen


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
	# Balonazo en la piel: chillido que sube de golpe y se va quejando
	var dolores := []
	for tono: float in [1.0, 1.08, 0.94]:
		dolores.append(_crear_voz(0.6, tono, [0.0, 640.0, 0.07, 1180.0, 0.28, 1120.0, 0.5, 860.0, 0.62, 960.0, 1.0, 520.0],
			Vector2(34.0, 14.0), Vector2(0.0, 0.9), 0.0, 0.5))
	_efectos["dolor_pavo"] = dolores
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
