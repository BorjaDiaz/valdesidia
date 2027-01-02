class_name EnemigoAduanero
extends EnemigoJabali
## Aduanero: no corre detrás de nadie. Lanza sellos desde lejos y, si se los esquivas, insiste.
## El que te da te deja DENEGADO en mitad de la pantalla. De cerca, cabezazo reglamentario.

const LANZA_HASTA := 24.0
const GUARDA := 8.0                ## Distancia que procura mantener
const LEVANTA := 0.62              ## Segundos con el sello en alto
const TANDA := 3                   ## Sellos seguidos, como en ventanilla

var mesa: Node3D                   ## La suya: mientras siga en pie, no se mueve de detrás
var _sello: Node3D
var _quedan := TANDA
var _lanzado := false
var _cambio_lado := 0.0
var _sin_gorra := false


func _init() -> void:
	super()
	vida_entera = 9
	velocidad = 2.6
	talla = Aduanero64.TALLA


func _ready() -> void:
	super()
	_sello = Sello.dibujar()
	_sello.visible = false
	_sello.position = Vector3(0, 1.35, -0.55)
	_modelo.add_child(_sello)


func _crear_modelo() -> PavoFurioso64:
	return Aduanero64.new()


func _aguanta() -> bool:
	return _estado == "sellar" or _estado == "mareado"


func _puede_girar() -> bool:
	return _estado != "mareado"


func recibir_dano(cantidad: int, direccion: Vector3, grito := "golpe_pavo") -> void:
	super(cantidad, direccion, grito)
	if not _sin_gorra and vida <= vida_entera / 2:
		_sin_gorra = true
		var cabeza := _modelo.get_node("Raiz/Cuerpo/Cabeza")
		var gorra := [cabeza.get_node("Gorra"), cabeza.get_node("Cinta"), cabeza.get_node("Chapa")]
		Despojo.soltar(get_parent(), gorra, Vector3(direccion.x, 0, direccion.z) * 2.5)
		for m: MeshInstance3D in gorra:
			m.visible = false


func _cambiar(estado: String) -> void:
	super(estado)
	if estado == "sellar":
		_modelo.play("peck")          # el mismo cabezazo, con el sello
	if _sello:
		_sello.visible = estado == "sellar"


func _atacar(frente: Vector3, distancia: float, altura: float, delta: float) -> Vector3:
	if _estado == "sellar":
		var k := _reloj / LEVANTA
		_modelo.auto_animar = k >= 0.72
		if k < 0.72:
			_modelo.animate(0.1, "peck")      # cabeza baja, apuntando
			_modelo._reloj = 0.1
		_sello.position = Vector3(0, 1.3 + 0.35 * smoothstep(0.0, 0.6, k), -0.35)
		_sello.rotation = Vector3(0.5 * sin(_reloj * 26.0) * (1.0 - k), 0, 0)
		if not _lanzado and k >= 1.0:
			_lanzado = true
			_sello.visible = false
			_lanzar()
		if _reloj > LEVANTA + 0.3:
			_modelo.auto_animar = true
			_quedan -= 1
			_descanso = 0.12
			if _quedan <= 0:
				_quedan = TANDA
				_descanso = randf_range(1.6, 2.4)
			_cambiar("walk")
		return Vector3.ZERO
	if _estado != "walk" and _estado != "idle":
		_cambiar("walk")
	var puede := _descanso <= 0.0 and _asco <= 0.0 and _picor <= 0.0
	if distancia < ALCANCE and absf(altura) < 1.4:
		if puede:
			_cambiar("peck")
		return Vector3.ZERO
	if puede and distancia > 3.0 and distancia < LANZA_HASTA and _ve_de_lejos():
		_lanzado = false
		_cambiar("sellar")
		return Vector3.ZERO
	var va := frente.cross(Vector3.UP) * _lado * 0.7
	if distancia > GUARDA + 5.0:
		va += frente
	elif distancia < GUARDA and distancia > 3.0:
		va -= frente * 0.8
	_cambio_lado -= delta
	if is_on_wall() and _cambio_lado <= 0.0:
		_lado = -_lado
		_cambio_lado = 0.8
	return va.normalized() * velocidad * (LENTO_ASCO if _asco > 0.0 else 1.0)


func _ve_de_lejos() -> bool:
	var rayo := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.4, objetivo.global_position + Vector3.UP * 0.8, 1)
	return get_world_3d().direct_space_state.intersect_ray(rayo).is_empty()


## Apunta un poco a donde vas a estar: quedarse quieto o correr en línea recta no basta.
func _lanzar() -> void:
	var de := global_position + Vector3.UP * 1.5 - global_basis.z * 0.5
	var a := objetivo.global_position + Vector3.UP * 0.85
	var t := de.distance_to(a) / Sello.VELOCIDAD
	a += Vector3(objetivo.velocity.x, 0, objetivo.velocity.z) * t * randf_range(0.3, 0.85)
	var s := Sello.new()
	s.objetivo = objetivo
	s.velocidad = (a - de).normalized() * Sello.VELOCIDAD + Vector3.UP * Sello.CAIDA * t * 0.5
	get_parent().add_child(s)
	s.global_position = de
	Sonidos.tocar("lanzar", de, 12.0)
