class_name Rulo
extends Node3D
## Una paca redonda de las gordas, cuesta abajo. Aplasta lo que pille, sea del bando que sea.

const RADIO := 1.15
const ANCHO := 1.7
const VELOCIDAD := 10.5
const DANO := 28

var camino: Array[Vector3] = []
var jugador: Jugador
var aparte := 0.0                  ## Hacia qué lado del camino va
var _i := 1
var _bola: Node3D
var _heridos := {}
var _rapidez := 3.0
var _bote := 0.0
var _ruido: AudioStreamPlayer3D


func _ready() -> void:
	position = camino[0]
	_bola = Node3D.new()
	_bola.position.y = RADIO
	add_child(_bola)
	var paja := Pintura.mat(Color("d9b45a"), "pelo")
	Pintura.tubo(_bola, paja, Vector3(-ANCHO / 2.0, 0, 0), Vector3(ANCHO / 2.0, 0, 0), RADIO, RADIO, 18)
	for s: float in [-0.5, 0.0, 0.5]:
		Pintura.tubo(_bola, Pintura.mat(Color("9c5a3a")), Vector3(s - 0.03, 0, 0), Vector3(s + 0.03, 0, 0), RADIO + 0.012, RADIO + 0.012, 18)
	for s: float in [-1.0, 1.0]:
		for k in 3:
			Pintura.tubo(_bola, Pintura.mat(Color("b98a3a").darkened(0.12 * k), "pelo"), Vector3(s * ANCHO / 2.0, 0, 0), Vector3(s * (ANCHO / 2.0 + 0.012 * (k + 1)), 0, 0), RADIO * (0.85 - k * 0.27), RADIO * (0.85 - k * 0.27), 16)
		# Un palo clavado, para que se vea girar
		var palo := BoxMesh.new()
		palo.size = Vector3(0.05, RADIO * 1.5, 0.12)
		Radiocasete._poner(_bola, palo, Pintura.mat(Color("7a5a3a"), "madera"), Vector3(s * (ANCHO / 2.0 + 0.06), 0, 0))
	_ruido = Sonidos.seguir("rodar", self, 16.0)


func _physics_process(delta: float) -> void:
	_rapidez = move_toward(_rapidez, VELOCIDAD, delta * 7.0)
	var va := camino[_i] - camino[_i - 1]
	var lado := va.normalized().cross(Vector3.UP)
	var meta := camino[_i] + lado * aparte
	var falta := meta - position
	falta.y = 0.0
	if falta.length() < 0.6:
		_i += 1
		if _i >= camino.size():
			_romper()
			return
	else:
		position += falta.normalized() * _rapidez * delta
		rotation.y = lerp_angle(rotation.y, atan2(-falta.x, -falta.z), 5.0 * delta)
	_bote += delta * _rapidez
	_bola.position.y = RADIO + absf(sin(_bote * 0.9)) * 0.14
	_bola.rotate_x(-_rapidez * delta / RADIO)
	if randf() < delta * 14.0:
		Polvareda.soltar(get_parent(), position + Vector3.UP * 0.1, ["d9b45a", "b9885a"], 2, 0.14)
	var d := jugador.global_position - position
	if absf(d.y) < 1.9 and Vector2(d.x, d.z).length() < RADIO + 0.45 and not _heridos.has(jugador):
		_heridos[jugador] = true
		jugador.recibir_dano(DANO, (d * Vector3(1, 0, 1)).normalized() * 2.5)
		Sonidos.tocar("golpe_vaca", position, 14.0)
	elif d.length() < 14.0:
		jugador._temblor = maxf(jugador._temblor, 0.3 * (1.0 - d.length() / 14.0))
	for p: EnemigoPavo in get_tree().get_nodes_in_group("pavos"):
		if not _heridos.has(p) and p._vuelo < 0.0 and p.global_position.distance_to(position) < RADIO + 0.5:
			_heridos[p] = true
			p.recibir_dano(4, falta.normalized() * 1.5)


func _romper() -> void:
	set_physics_process(false)
	Sonidos.tocar("estampar", position, 14.0)
	for i in 4:
		Polvareda.soltar(get_parent(), position + Vector3(randf_range(-1, 1), randf_range(0.3, 1.8), randf_range(-1, 1)), ["d9b45a", "b9885a", "f0d68a"], 9, 0.26, Vector3.ZERO, 0.8)
	queue_free()
