class_name EnemigoJabali
extends EnemigoPavo
## Jabalí raso: se para, rasca el suelo y embiste en línea recta. No sabe frenar.
## Si te aparta de en medio, sigue hasta que choca: contra una pared se queda sentado viendo
## bellotas, y ahí los golpes le hacen el doble. De cerca, da cabezazos.

const DESDE := 2.6                 ## A menos distancia prefiere el cabezazo
const HASTA := 12.0
const AVISO := 0.75                ## Segundos rascando el suelo antes de salir
const APUNTA := 0.55               ## Hasta aquí te sigue con la mirada; después ya no corrige
const CARRERA := 11.5
const DURA := 1.5                  ## Lo que aguanta corriendo si no choca
const DANO_CARRERA := 24
const MAREO := 2.6
const DESCANSO := 1.3

var _rumbo := Vector3.FORWARD
var _bellotas: Node3D
var _polvo := 0.0


func _init() -> void:
	vida_entera = 5
	velocidad = 3.0
	talla = 1.0
	_voces = {pavo = "jabali", golpe_pavo = "golpe_jabali", dolor_pavo = "golpe_jabali", muerte_pavo = "muerte_jabali"}


func _ready() -> void:
	super()
	# Va a cuatro patas: es más bajo que un pavo
	for forma: CollisionShape3D in find_children("*", "CollisionShape3D", false, false):
		(forma.shape as CapsuleShape3D).radius = 0.47
		(forma.shape as CapsuleShape3D).height = 1.12
		forma.position.y = 0.57


func _crear_modelo() -> PavoFurioso64:
	return Jabali64.new()


## Cuando cae uno de los gordos, tiembla el suelo.
func _aterrizar() -> void:
	super()
	if talla >= 1.0:
		var cerca := 1.0 - objetivo.global_position.distance_to(global_position) / 18.0
		objetivo._temblor = maxf(objetivo._temblor, 0.55 * cerca)
		Polvareda.soltar(get_parent(), global_position + Vector3.UP * 0.1, ["d8c9a8", "b8a788"], 12, 0.3)


func recibir_dano(cantidad: int, direccion: Vector3, grito := "golpe_pavo") -> void:
	super(cantidad * 2 if _estado == "mareado" else cantidad, direccion, grito)


func _aguanta() -> bool:
	return _estado == "embestir" or _estado == "mareado"


func _puede_girar() -> bool:
	return not (_aguanta() or (_estado == "escarbar" and _reloj > APUNTA))


func _cambiar(estado: String) -> void:
	super(estado)
	if _bellotas:
		_bellotas.visible = estado == "mareado"


func _morir() -> void:
	if _bellotas:
		_bellotas.visible = false
	super()


func _atacar(frente: Vector3, distancia: float, altura: float, delta: float) -> Vector3:
	match _estado:
		"escarbar":
			_soltar_polvo(delta, 0.14, 3)
			if _reloj >= AVISO:
				_rumbo = -global_basis.z
				_rumbo.y = 0.0
				_rumbo = _rumbo.normalized()
				Sonidos.tocar("embestida", global_position + Vector3.UP * 0.6, 14.0)
				_cambiar("embestir")
			return Vector3.ZERO
		"embestir":
			_soltar_polvo(delta, 0.07, 2)
			if _choca():
				return Vector3.ZERO
			if _reloj > DURA:
				_descanso = DESCANSO
				_cambiar("walk")
				return Vector3.ZERO
			return _rumbo * CARRERA * minf(0.35 + _reloj * 4.0, 1.0)
		"mareado":
			if _reloj < 0.35:
				rotation.y += PI * delta / 0.35      # sale rebotado y se queda mirando a quien lo ha toreado
			if _reloj > MAREO:
				_descanso = 0.6
				_cambiar("walk")
			return Vector3.ZERO
	if _descanso <= 0.0 and _asco <= 0.0 and _picor <= 0.0 and distancia > DESDE and distancia < HASTA \
			and absf(altura) < 1.0 and is_on_floor() and _ve_al_jugador():
		Sonidos.tocar("bufido", global_position + Vector3.UP * 0.6, 12.0)
		_cambiar("escarbar")
		return Vector3.ZERO
	return super(frente, distancia, altura, delta)


## Mira con qué se ha dado en la carrera anterior. Devuelve true si se acabó la embestida.
func _choca() -> bool:
	for i in get_slide_collision_count():
		var golpe := get_slide_collision(i)
		if golpe.get_normal().dot(_rumbo) > -0.55:
			continue                # el suelo, o una pared que solo ha rozado
		var quien := golpe.get_collider()
		if quien == objetivo:
			_arrollar()
			return true
		if quien is CharacterBody3D and quien.has_method("recibir_dano"):
			quien.recibir_dano(1, _rumbo)          # se lleva por delante a los suyos
			_descanso = DESCANSO
			_cambiar("walk")
			return true
		_estamparse()
		return true
	# Las cápsulas pueden resbalar una contra otra sin chocar de frente
	var falta := objetivo.global_position - global_position
	if absf(falta.y) < 1.2 and Vector2(falta.x, falta.z).length() < 1.05 and falta.dot(_rumbo) > 0.0:
		_arrollar()
		return true
	return false


func _arrollar() -> void:
	objetivo.recibir_dano(DANO_CARRERA, _rumbo * 2.2)
	Sonidos.tocar("chut_fuerte", global_position + Vector3.UP * 0.6, 12.0)
	_descanso = DESCANSO
	_cambiar("walk")


func _estamparse() -> void:
	Sonidos.tocar("golpe_vaca", global_position + Vector3.UP * 0.6, 14.0)
	Sonidos.tocar_luego("golpe_jabali", 0.12, global_position + Vector3.UP * 0.6, 14.0)
	Polvareda.soltar(get_parent(), global_position + _rumbo * 0.8 + Vector3.UP * 0.6, ["d9d2c4", "b9b0a0"], 10, 0.22)
	_empuje = -_rumbo * 5.0
	if _bellotas == null:
		_bellotas = _crear_bellotas()
	_cambiar("mareado")


func _soltar_polvo(delta: float, cada: float, cuantas: int) -> void:
	_polvo -= delta
	if _polvo <= 0.0:
		_polvo = cada
		Polvareda.soltar(get_parent(), global_position + Vector3(0, 0.08, 0), ["c9bfae", "a89d8b"], cuantas, 0.13, global_basis.z * 1.5)


## Tres bellotas que le dan vueltas a la cabeza mientras está mareado.
func _crear_bellotas() -> Node3D:
	var rueda := Node3D.new()
	rueda.position = Vector3(0, 1.2, -0.3)
	_modelo.add_child(rueda)
	for i in 3:
		var b := Node3D.new()
		var a := TAU * i / 3.0
		b.position = Vector3(sin(a), 0, cos(a)) * 0.42
		b.rotation = Vector3(0.3, a, 0.35)
		rueda.add_child(b)
		Pintura.torno(b, Pintura.mat(Color("b8752f"), "madera"), [[-0.1, 0.0], [-0.085, 0.03], [-0.02, 0.062], [0.03, 0.062]], 7).rotation.x = PI / 2.0
		Pintura.torno(b, Pintura.mat(Color("6b4a22"), "grano"), [[0.02, 0.074], [0.05, 0.07], [0.085, 0.035], [0.09, 0.012], [0.13, 0.01], [0.13, 0.0]], 7).rotation.x = PI / 2.0
	rueda.create_tween().set_loops().tween_property(rueda, "rotation:y", TAU, 1.1).from(0.0)
	return rueda
