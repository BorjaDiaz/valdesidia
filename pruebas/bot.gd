extends Node
## Juega solo de la parada al bar para comprobar que el nivel se puede terminar.
## Uso: godot --headless --path . res://pruebas/bot.tscn
##   -- quieto   no dispara, para comprobar que los pavos hacen daño y se reaparece
##   -- meada    juega con el disparo secundario
##   -- rebote   juega con el balón que rebota
##   -- desatascador, -- morreo   juega con el desatascador desde el principio
##   -- tupper, -- ardiendo   juega con las croquetas desde el principio
##   -- pasodoble, -- verbena   los pone a bailar y los remata con bolas de nieve
##   -- gallina, -- francotirador   juega con la gallina desde el principio
##   -- misil, -- deculo   juega con el bazuca de vacas desde el principio
##   -- muneco, -- abuelo   juega con los pedos desde el principio
##   -- churros, -- chocolate   juega con la churrera desde el principio
##   -- dardos, -- supositorio   juega con la Pupamatic desde el principio
##   -- prototipo   juega con el arma experimental y gira la ruleta cada 6 segundos
##   -- jabali   cambia todos los pavos por jabalíes
##   -- camino   juega el mapa 1, de la parada a la entrada del pueblo
##   -- fase1   juega entera la primera fase del mapa 1
##   -- fotos    guarda capturas en user://fotos (necesita pantalla)

const RUTA := [
	Vector2(0, -8), Vector2(0, -14), Vector2(1.0, -26), Vector2(2.2, -31.5), Vector2(3.8, -30.2), Vector2(1.6, -34),
	Vector2(-2, -43), Vector2(-3.5, -47), Vector2(-8.4, -47), Vector2(-7.5, -45.4), Vector2(-3.5, -47), Vector2(0, -50),
	Vector2(1.2, -55), Vector2(3.8, -56), Vector2(0, -63), Vector2(-2.2, -68), Vector2(-3.8, -70), Vector2(0, -72),
	Vector2(0, -80), Vector2(0, -90), Vector2(0, -100),
]
var _limite := 240.0

var _nivel: Node3D
var _ruta: Array[Vector2] = []
var _j: Jugador
var _i := 0
var _bailones := {}                ## Los que han bailado alguna vez
var _t := 0.0
var _quieto := false
var _fotos := false
var _proxima_foto := 0.5
var _max_z := 0.0
var _final := 0
var _vistas := {}
var _ha_caido := false
var _antes := 0
var _rodeos := 0
var _graba_hasta := 9.0
var _grabando := true
var _rodeo := 0.0
var _tirones := 0
var _quieto_ya := 0.0
var _olvidados := {}
var _empeno := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_quieto = "quieto" in OS.get_cmdline_user_args()
	_fotos = "fotos" in OS.get_cmdline_user_args()
	seed(7)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("semilla"):
			seed(a.to_int())
	if "fase1" in OS.get_cmdline_user_args():
		_nivel = load("res://juego/fase1.tscn").instantiate()
		_limite = 900.0
		_ruta.assign(_nivel.ruta().map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.z)))
	elif "camino" in OS.get_cmdline_user_args():
		_nivel = load("res://juego/camino.tscn").instantiate()
		_ruta.assign(range(-6, -160, -8).map(func(z: int) -> Vector2: return Vector2(_nivel._centro(z) + (3.6 if z < -98 and z > -116 else 0.0), z)))
	else:
		_nivel = load("res://juego/calle_mayor.tscn").instantiate()
		_ruta.assign(RUTA)
	add_child(_nivel)
	_j = _nivel._jugador
	if "fase1" in OS.get_cmdline_user_args():
		for e: Encuentro in _nivel._encuentros:
			e.empezado.connect(func() -> void: print("%.0f s  empieza %s, paciencia %d" % [_t, e.nombre, _j.paciencia]))
			e.acabado.connect(func() -> void: print("%.0f s  acaba %s, paciencia %d, balones %d, desatascadores %d" % [_t, e.nombre, _j.paciencia, _j.municion, _j.desatascadores]))
		_j.caido.connect(func() -> void: print("%.0f s  CAE" % _t))
	if "jabali" in OS.get_cmdline_user_args():
		for p: EnemigoPavo in get_tree().get_nodes_in_group("pavos"):
			var j := EnemigoJabali.new()
			j.objetivo = _j
			j.transform = p.transform
			p.get_parent().add_child(j)
			p.free()
	if "meada" in OS.get_cmdline_user_args():
		_j.alternar_disparo()


func _physics_process(delta: float) -> void:
	_t += delta
	var ahora := Time.get_ticks_usec()
	if _t > 1.0 and ahora - _antes > 30000:
		_tirones += 1
		if "tirones" in OS.get_cmdline_user_args():
			print("%.1f s  tirón de %d ms" % [_t, (ahora - _antes) / 1000])
	_antes = ahora
	_max_z = minf(_max_z, _j.global_position.z)
	if _fotos:
		# Solo dibuja justo antes de cada foto, para ir más rápido. Necesita --fixed-fps.
		RenderingServer.render_loop_enabled = _proxima_foto - _t < 0.1
	if _fotos and _t > _proxima_foto:
		_proxima_foto += 1.5
		DirAccess.make_dir_recursive_absolute("user://fotos")
		get_viewport().get_texture().get_image().save_png("user://fotos/%03d.png" % int(_t * 10))
	if "pelicula" in OS.get_cmdline_user_args():
		_grabar()
	if _nivel._acabado and "pelicula" in OS.get_cmdline_user_args() and _final < 480:
		_final += 1
		_graba_hasta = _t + 1.0
		_pulsar("disparar", false)
		return
	if _nivel._acabado:
		if _fotos and _final < 20:
			RenderingServer.render_loop_enabled = true
			_final += 1
			return
		if _fotos:
			get_viewport().get_texture().get_image().save_png("user://fotos/final.png")
		_salir(true)
		return
	if _t > _limite or (_quieto and _nivel._caidas >= 2 and _j.vivo):
		_salir(_quieto and _nivel._caidas >= 2)
		return
	if not _j.vivo:
		_ha_caido = true
		return
	if _ha_caido:
		_ha_caido = false
		_retomar()
	if "rebote" in OS.get_cmdline_user_args() and _j.arma == 1 and _j.modos[1] == 0:
		_j.alternar_disparo()
	if "morreo" in OS.get_cmdline_user_args() or "desatascador" in OS.get_cmdline_user_args():
		_j.tiene_desatascador = true
		_j.desatascadores = maxi(_j.desatascadores, 3)
		_j.elegir_arma(2)
		if "morreo" in OS.get_cmdline_user_args() and _j.arma == 2 and _j.modos[2] == 0:
			_j.alternar_disparo()
	if "tupper" in OS.get_cmdline_user_args() or "ardiendo" in OS.get_cmdline_user_args():
		_j.tiene_tupper = true
		_j.croquetas = maxi(_j.croquetas, 3)
		_j.elegir_arma(3)
		if "ardiendo" in OS.get_cmdline_user_args() and _j.arma == 3 and _j.modos[3] == 0:
			_j.alternar_disparo()
	if "gallina" in OS.get_cmdline_user_args() or "francotirador" in OS.get_cmdline_user_args():
		_j.tiene_gallina = true
		_j.huevos = maxi(_j.huevos, 3)
		_j.elegir_arma(5)
		if "francotirador" in OS.get_cmdline_user_args() and _j.arma == 5 and _j.modos[5] == 0:
			_j.alternar_disparo()
	if "misil" in OS.get_cmdline_user_args() or "deculo" in OS.get_cmdline_user_args():
		_j.tiene_bazuca = true
		_j.vacas = maxi(_j.vacas, 3)
		_j.elegir_arma(6)
		if "deculo" in OS.get_cmdline_user_args() and _j.arma == 6 and _j.modos[6] == 0:
			_j.alternar_disparo()
	if "muneco" in OS.get_cmdline_user_args() or "abuelo" in OS.get_cmdline_user_args():
		_j.tiene_muneco = true
		_j.munecos = maxi(_j.munecos, 3)
		_j.elegir_arma(7)
		if "abuelo" in OS.get_cmdline_user_args() and _j.arma == 7 and _j.modos[7] == 0:
			_j.alternar_disparo()
	if "churros" in OS.get_cmdline_user_args() or "chocolate" in OS.get_cmdline_user_args():
		_j.tiene_churrera = true
		_j.masa = maxi(_j.masa, 20)
		_j.elegir_arma(8)
		if "chocolate" in OS.get_cmdline_user_args() and _j.arma == 8 and _j.modos[8] == 0:
			_j.alternar_disparo()
	if "dardos" in OS.get_cmdline_user_args() or "supositorio" in OS.get_cmdline_user_args():
		_j.tiene_dardos = true
		_j.dardos = maxi(_j.dardos, 20)
		_j.elegir_arma(9)
		if "supositorio" in OS.get_cmdline_user_args() and _j.arma == 9 and _j.modos[9] == 0:
			_j.alternar_disparo()
	if "prototipo" in OS.get_cmdline_user_args():
		_j.tiene_prototipo = true
		_j.cargas = maxi(_j.cargas, 6)
		_j.elegir_arma(10)
		if _j.arma == 10 and fmod(_t, 6.0) < delta:
			_j.alternar_disparo()
	var presa: EnemigoPavo = null
	for p: EnemigoPavo in get_tree().get_nodes_in_group("pavos"):
		if p._ve_al_jugador() and (presa == null or p.global_position.distance_to(_j.global_position) < presa.global_position.distance_to(_j.global_position)):
			presa = p
	var espera_baile := false
	if "pasodoble" in OS.get_cmdline_user_args() or "verbena" in OS.get_cmdline_user_args():
		_j.tiene_radio = true
		_j.pilas = maxi(_j.pilas, 3)
		if presa and not presa.baila():
			_j.elegir_arma(4)
			espera_baile = presa.global_position.distance_to(_j.global_position) > Radiocasete.ALCANCE - 0.5
			if "verbena" in OS.get_cmdline_user_args() and _j.arma == 4 and _j.modos[4] == 0:
				_j.alternar_disparo()
			if "verbena" in OS.get_cmdline_user_args():
				espera_baile = presa.global_position.distance_to(_j.global_position) > Radiocasete.RADIO
		elif _j._pelota_en < 0.0:
			_j.elegir_arma(0)
	elif _j.arma == 4:
		_j.elegir_arma(0)              # bailando no se mueren: para rematar hace falta otra arma
	for p: EnemigoPavo in get_tree().get_nodes_in_group("pavos"):
		if p.baila():
			_bailones[p] = true
	var meta := Vector3(_ruta[_i].x, 0, _ruta[_i].y)
	# En la fase 1 se desvía a por lo que tenga cerca, como cualquiera, y usa la mejor arma que lleve
	if "fase1" in OS.get_cmdline_user_args():
		if presa == null:
			for r: Node in _nivel.get_children():
				if r is Recogible and not r.is_queued_for_deletion() and (r as Recogible).tipo != "bellota" and (r as Recogible).position.distance_to(_j.global_position) < 13.0 \
						and ((r as Recogible).tipo != "croqueta" or _j.paciencia < 90) and not _olvidados.has(r):
					meta = (r as Recogible).position
					_empeno += delta
					if _empeno > 8.0:
						_olvidados[r] = true      # no llega
						_empeno = 0.0
					break
		if _j._pelota_en < 0.0:
			_j.elegir_arma(2 if _j.desatascadores > 0 else 1 if _j.municion > 0 else 0)
	_quieto_ya = _quieto_ya + delta if presa == null and (_j.get_real_velocity() * Vector3(1, 0, 1)).length() < 0.6 else 0.0
	if _quieto_ya > 4.0 and "fase1" in OS.get_cmdline_user_args():
		_quieto_ya = 0.0
		_retomar()                     # peleando se ha salido del camino
	var falta := meta - _j.global_position
	falta.y = 0
	if Vector2(_j.global_position.x, _j.global_position.z).distance_to(_ruta[_i]) < 0.7 and _i < _ruta.size() - 1:
		_i += 1
	var mira := presa.global_position + Vector3.UP * 0.8 if presa and not _quieto else meta + Vector3.UP * 1.1
	# Sin enemigos, si le corta el paso un cartel, mira hacia arriba y lo tira
	var tapado := presa == null and _j.is_on_wall() and _j.get_real_velocity().length() < 0.5
	if tapado:
		mira = _j.camara.global_position + falta.normalized() * 0.6 + Vector3.UP * 0.4
	var dir := mira - _j.camara.global_position
	var objetivo := atan2(-dir.x, -dir.z)
	_j.rotation.y = rotate_toward(_j.rotation.y, objetivo, 5.0 * delta)
	_j.camara.rotation.x = lerpf(_j.camara.rotation.x, atan2(dir.y, Vector2(dir.x, dir.z).length()), 0.2)
	_pulsar("disparar", (presa != null or tapado) and not _quieto and not espera_baile and absf(angle_difference(_j.rotation.y, objetivo)) < 0.06
		and (not tapado or _j.camara.rotation.x > 0.5))       # al cartel se le da mirando arriba: por debajo pasa el tiro
	# El Morreo se carga manteniendo el botón y sale al soltarlo
	if _j._cargando_morreo and _j._vista.presion_tubos() > 0.6:
		_pulsar("disparar", false)
	# Con enemigos cerca retrocede mientras dispara; si no, sigue la ruta.
	var plano := falta.normalized()
	if presa and not _quieto:
		var d := presa.global_position.distance_to(_j.global_position)
		var corta := "abuelo" in OS.get_cmdline_user_args() and d > 7.0      # el abuelo no llega lejos: hay que arrimarse
		plano = -_j.global_basis.z * (-1.0 if d < 5.0 else 1.0 if corta else 0.0)
		if "fase1" in OS.get_cmdline_user_args():
			if d > 9.0:
				plano = -_j.global_basis.z      # se acerca, que de lejos no se ve nada
			plano += _j.global_basis.x * (0.9 if fmod(_t, 2.6) < 1.3 else -0.9)      # no se queda parado a que le den
	elif _quieto and _i > 3:
		plano = Vector3.ZERO
	if _quieto_ya > 1.2 and _rodeo <= 0.0:
		_rodeo = 1.0
		_rodeos += 1
		if _rodeos % 3 == 0:
			_retomar()
	_rodeo -= delta
	if _rodeo > 0.0 and presa == null:
		plano = _j.global_basis.x * (1.0 if int(_t / 5.0) % 2 else -1.0)      # rodea lo que tenga delante
	var local := _j.global_basis.inverse() * plano
	_eje("izquierda", "derecha", local.x)
	_eje("adelante", "atras", local.z)
	# Si se queda contra un obstáculo, lo salta
	_pulsar("saltar", plano != Vector3.ZERO and _j.is_on_wall() and _j.get_real_velocity().length() < 0.5 and int(_t * 4.0) % 2 == 0)


## Con --write-movie, dibuja solo el principio de cada pelea y dice en qué segundos, para montar el vídeo.
func _grabar() -> void:
	for e: Encuentro in _nivel._encuentros:
		var nueva := e.estado * 10 + e.ola
		if nueva != _vistas.get(e, 0):
			_vistas[e] = nueva
			if e.estado == Encuentro.PELEA:
				_graba_hasta = _t + (11.0 if e.ola == 0 else 9.0)
			elif e.estado == Encuentro.HECHO and e.cerrado:
				_graba_hasta = _t + 5.0
		if e.estado == Encuentro.ASOMADO and _j.global_position.distance_to(e.centro) < 25.0:
			_graba_hasta = maxf(_graba_hasta, _t + 0.3)
	var graba := _t < _graba_hasta
	if graba != _grabando:
		print("%s %.2f" % ["GRABA" if graba else "CORTA", _t])
		_grabando = graba
	RenderingServer.render_loop_enabled = graba


## Al reaparecer, sigue por el tramo de la ruta en el que ha caído.
func _retomar() -> void:
	var aqui := Vector2(_j.global_position.x, _j.global_position.z)
	var menos := INF
	for i in range(1, _ruta.size()):
		var d := Geometry2D.get_closest_point_to_segment(aqui, _ruta[i - 1], _ruta[i]).distance_to(aqui)
		if d < menos - 0.5:
			menos = d
			_i = i


func _pulsar(accion: String, si: bool) -> void:
	if si: Input.action_press(accion)
	else: Input.action_release(accion)


func _eje(menos: String, mas: String, v: float) -> void:
	Input.action_press(menos, maxf(-v, 0.0)) if v < -0.05 else Input.action_release(menos)
	Input.action_press(mas, maxf(v, 0.0)) if v > 0.05 else Input.action_release(mas)


func _salir(bien: bool) -> void:
	if "pasodoble" in OS.get_cmdline_user_args() or "verbena" in OS.get_cmdline_user_args():
		print("han bailado %d" % _bailones.size())
		bien = bien and _bailones.size() >= 5
	if not bien:
		var cerca := get_tree().get_nodes_in_group("pavos").filter(func(p: Node3D) -> bool: return p.global_position.distance_to(_j.global_position) < 40.0)
		print("parado en %s, contra %s, cerca %s" % [_j.global_position, _j.get_slide_collision_count(), cerca.map(func(p: Node3D) -> String: return "%s %s %s ve=%s" % [p.get_script().get_global_name(), p.global_position, p._estado, p._ve_al_jugador()])])
	print("%s t=%.1f z=%.1f pavos=%d carteles=%d caidas=%d paciencia=%d municion=%d ruta=%d" % [
		"BIEN" if bien else "MAL", _t, _max_z, _nivel._pavos_muertos, _nivel._carteles, _nivel._caidas, _j.paciencia, _j.municion, _i])
	get_tree().quit(0 if bien else 1)
