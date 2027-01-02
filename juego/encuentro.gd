class_name Encuentro
extends Node
## Una pelea del mapa. Los enemigos aparecen cuando te acercas, todavía tapados por la niebla, y empieza
## al llegar tú o en cuanto uno te ve. Puede tener varias oleadas y cerrar persianas hasta que se acaba.
## Si caes, solo se repite esta.
##
## Cada oleada es una lista de enemigos: {que, en} y, si hace falta, `de` (entra saltando desde ahí),
## `alto` y `dura` del salto, `tras` (segundos que tarda), `ocio`, `ruta`, `juguete`, `giro` y
## `espera` (está a la vista desde el principio, pero no pelea hasta su oleada).

signal empezado
signal oleada(numero: int)
signal acabado

enum { LEJOS, ASOMADO, PELEA, PAUSA, HECHO }

const ASOMA := 56.0
const RESPIRO := 1.8

var mapa: Mapa
var nombre := ""
var centro := Vector3.ZERO
var radio := 14.0
var control := Vector3.ZERO        ## Dónde se reaparece si caes aquí
var oleadas: Array = []
var cerrado := false               ## Hay que acabarlo para pasar: cuenta los que quedan y pone música
var persianas: Array[Persiana] = []
var estado := LEJOS
var ola := 0
var _cola: Array = []              ## Los que faltan por salir
var _vivos: Array[EnemigoPavo] = []
var _mirones: Array = []           ## [enemigo, oleada] de los que esperan
var _perdidos := {}                ## enemigo -> segundos sin verte
var _reloj := 0.0
var _muertos := 0                  ## Los de este intento: si se repite, no cuentan dos veces


func _physics_process(delta: float) -> void:
	_reloj += delta
	var lejos := mapa._jugador.global_position.distance_to(centro)
	match estado:
		LEJOS:
			if lejos < ASOMA:
				estado = ASOMADO
				for i in oleadas.size():
					for e: Dictionary in oleadas[i]:
						if e.has("espera"):
							_cola.append([e, 0.0, i])
				for e: Dictionary in oleadas[0]:
					if not e.has("de") and not e.has("espera"):
						_cola.append([e, 0.0, -1])
		ASOMADO:
			_sacar()
			var visto := _vivos.any(func(p: Variant) -> bool: return not is_instance_valid(p) or p._despierto)
			if (lejos < radio and mapa._jugador.vivo) or visto:
				_empezar()
		PELEA:
			_sacar()
			_vivos = _vivos.filter(func(p: Variant) -> bool: return is_instance_valid(p) and p.vida > 0)
			if cerrado:
				mapa._ui.rotulos.quedan(_vivos.size() + _cola.size())
				_buscar_perdidos(delta)
			if _vivos.is_empty() and _cola.is_empty():
				ola += 1
				_reloj = 0.0
				estado = PAUSA if ola < oleadas.size() else HECHO
				if estado == HECHO:
					_acabar()
		PAUSA:
			if _reloj > RESPIRO:
				_lanzar_oleada()


func _empezar() -> void:
	mapa._control = control
	var v := centro - control
	mapa._giro_control = atan2(-v.x, -v.z)
	for p in persianas:
		p.cerrar()
	if cerrado:
		Sonidos.pelea(true)
	empezado.emit()
	# En las cerradas, todos a una. En las demás, cada uno cuando te ve
	if cerrado:
		for p in _vivos:
			p.despertar()
	_lanzar_oleada()


func _lanzar_oleada() -> void:
	estado = PELEA
	_reloj = 0.0
	if cerrado and oleadas.size() > 1:
		mapa._ui.rotulos.golpe("¡Oleada %d!" % (ola + 1) if ola < oleadas.size() - 1 else "¡Última oleada!")
	oleada.emit(ola)
	for m: Array in _mirones.filter(func(x: Array) -> bool: return x[1] == ola):
		_mirones.erase(m)
		var e: EnemigoPavo = m[0]
		e.add_to_group("pavos")
		e.collision_layer = 4
		e.set_physics_process(true)
		e.despertar()
		_vivos.append(e)
	for e: Dictionary in oleadas[ola]:
		if not e.has("espera") and (ola > 0 or e.has("de")):
			_cola.append([e, _reloj + (e.get("tras", 0.0) as float), -1])


## Uno por fotograma como mucho, para que no haya tirones.
func _sacar() -> void:
	for c: Array in _cola:
		if _reloj < c[1]:
			continue
		_cola.erase(c)
		var d: Dictionary = c[0]
		var p := _crear(d.que)
		p.ocio = d.get("ocio", "")
		if d.has("ruta"):
			p.ocio_ruta.assign(d.ruta)
		p.juguete = d.get("juguete")
		mapa._poner_enemigo(p, d.en)
		if d.has("giro"):
			p.rotation.y = d.giro
		p.muerto.connect(func() -> void: _muertos += 1)
		p.muerto.connect(mapa._al_caer_enemigo.bind(p))
		if d.has("de"):
			p.entrar(d.de, d.en, d.get("alto", 3.0), d.get("dura", 0.9))
		if c[2] >= 0:
			p.remove_from_group("pavos")
			p.collision_layer = 0
			p.set_physics_process(false)
			_mirones.append([p, c[2]])
		else:
			_vivos.append(p)
		return


static func _crear(que: String) -> EnemigoPavo:
	match que:
		"jabato": return EnemigoJabato.new()
		"jabali": return EnemigoJabali.new()
		"aduanero": return EnemigoAduanero.new()
	return EnemigoPavo.new()


## Nadie se queda enganchado detrás de una caseta: si lleva un rato sin verte, vuelve de un salto.
func _buscar_perdidos(delta: float) -> void:
	for p in _vivos:
		if p._vuelo >= 0.0 or p.global_position.distance_to(mapa._jugador.global_position) < 5.0 or p is EnemigoAduanero:
			_perdidos.erase(p)
			continue
		_perdidos[p] = _perdidos.get(p, 0.0) + delta
		if _perdidos[p] > 7.0 or p.global_position.y < -3.0:
			_perdidos.erase(p)
			if p.global_position.y < -3.0 or not p._ve_al_jugador():
				p.entrar(p.global_position, centro + Vector3(randf_range(-2, 2), 0.1, randf_range(-2, 2)), 3.5, 0.9)


func _acabar() -> void:
	for p in persianas:
		p.abrir()
	if cerrado:
		mapa._ui.rotulos.quedan(-1)
		Sonidos.pelea(false)
		# El último se ve caer despacio
		await get_tree().create_timer(0.07, true, false, true).timeout
		Engine.time_scale = 0.3
		await get_tree().create_timer(0.55, true, false, true).timeout
		Engine.time_scale = 1.0
	acabado.emit()


func activo() -> bool:
	return estado == PELEA or estado == PAUSA


## `pasado`: ya ibas por otra pelea más adelante, así que esta se da por hecha.
func reiniciar(pasado: bool) -> void:
	if estado == HECHO:
		return
	for p in _vivos + _mirones.map(func(m: Array) -> EnemigoPavo: return m[0]):
		if is_instance_valid(p):
			p.queue_free()
	_vivos.clear()
	_mirones.clear()
	_cola.clear()
	_perdidos.clear()
	if not pasado:
		mapa._pavos_muertos -= _muertos
		_muertos = 0
	ola = 0
	estado = HECHO if pasado else LEJOS
	for p in persianas:
		p.abrir()
	if cerrado:
		mapa._ui.rotulos.quedan(-1)
		Sonidos.pelea(false)
