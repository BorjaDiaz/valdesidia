class_name Baile
extends Node
## Pone a bailar un pasodoble a cualquier modelo, sin cambiarlo: solo mueve sus piezas mientras dura.
## Uso: Baile.poner(modelo, segundos). Todos llevan el mismo compás que la música.

const GOLPE := 0.5                 ## Segundos de cada golpe de la música
const ENCAJA := 0.22               ## Lo que se corta el baile al recibir un golpe
const PAREJA := 3.2                ## Distancia a la que se buscan para bailar juntos

static var compas := 0             ## Fotograma de física en que empezó la música

var resta := 0.0
var _modelo: Node3D
var _raiz: Node3D
var _golpeado := -1.0


static func poner(modelo: Node3D, segundos: float) -> void:
	var b := de(modelo)
	if b == null:
		b = Baile.new()
		b.name = "Baile"
		b._modelo = modelo
		b._raiz = modelo.get_node("Raiz")
		modelo.add_child(b)
		modelo.set("auto_animar", false)
	b.resta = maxf(b.resta, segundos)


## El baile de un modelo, o null si no está bailando.
static func de(modelo: Node3D) -> Baile:
	var b := modelo.get_node_or_null("Baile") as Baile
	return b if b and not b.is_queued_for_deletion() else null


static func quitar(modelo: Node3D) -> void:
	var b := de(modelo)
	if b:
		b._acabar()


static func empieza_musica() -> void:
	compas = Engine.get_physics_frames()


## Golpes de música desde que empezó, con decimales.
static func golpes() -> float:
	return float(Engine.get_physics_frames() - compas) / Engine.physics_ticks_per_second / GOLPE


## Se vuelve hacia el que baila más cerca; sin pareja, gira solo. En el "¡ole!" todos miran al jugador.
static func buscar_pareja(quien: Node3D, delta: float) -> void:
	var en_ocho := fposmod(golpes(), 8.0)
	var camara := quien.get_viewport().get_camera_3d()
	if en_ocho > 5.6 and camara:
		var c := camara.global_position - quien.global_position
		quien.rotation.y = lerp_angle(quien.rotation.y, atan2(-c.x, -c.z), 9.0 * delta)
		return
	var pareja: Node3D = null
	var menos := PAREJA
	for otro: Node3D in quien.get_tree().get_nodes_in_group("pavos"):
		if otro == quien or not otro.call("baila"):
			continue
		var lejos := otro.global_position.distance_to(quien.global_position)
		if lejos < menos:
			menos = lejos
			pareja = otro
	if pareja:
		var d := pareja.global_position - quien.global_position
		quien.rotation.y = lerp_angle(quien.rotation.y, atan2(-d.x, -d.z), 6.0 * delta)
	else:
		quien.rotation.y += 0.9 * delta


## Le han dado: se dobla un instante y sigue bailando.
func encajar() -> void:
	_golpeado = 0.0


func _acabar() -> void:
	_raiz.rotation = Vector3.ZERO
	_raiz.position = Vector3.ZERO
	_modelo.set("auto_animar", true)
	queue_free()


func _process(delta: float) -> void:
	resta -= delta
	if resta <= 0.0:
		_acabar()
		return
	_raiz.rotation = Vector3.ZERO
	if _golpeado >= 0.0:
		_golpeado += delta
		_modelo.call("animate", _golpeado, "hit")
		if _golpeado > ENCAJA:
			_golpeado = -1.0
		return
	_modelo.call("animate", 0.0, "idle")
	var g := golpes()
	var vaiven := sin(g * PI)
	var en_ocho := fposmod(g, 8.0)
	# Saltito en cada golpe, contoneo y una vuelta entera cada ocho
	_raiz.position.y = 0.13 * absf(vaiven)
	_raiz.rotation = Vector3(0.0, TAU * smoothstep(4.2, 6.4, en_ocho), 0.1 * vaiven)
	var cuerpo := _pieza("_cuerpo")
	cuerpo.rotation = Vector3(0.1, 0.35 * vaiven, 0.2 * vaiven)
	_pieza("_cabeza").rotation = Vector3(0.12 * sin(g * TAU), -0.3 * vaiven, -0.22 * vaiven)
	# Cada cuatro golpes cambia de brazo: uno arriba, a lo torero, y el otro en la cadera
	var cambia := smoothstep(3.7, 4.0, en_ocho) - smoothstep(7.7, 8.0, en_ocho)
	var quiebro := 0.18 * sin(g * TAU)
	# En el golpe 7 de cada ocho la gente grita "¡ole!": todos se paran con los dos brazos arriba
	var ole := smoothstep(6.3, 6.9, en_ocho) - smoothstep(7.6, 8.0, en_ocho)
	_raiz.position.y += 0.3 * ole * absf(vaiven)
	_pieza("_cabeza").rotation.x += 0.35 * ole
	if _pieza("_brazo_d"):
		var alto := Vector3(2.75 + quiebro, 0.0, 0.15)
		var cadera := Vector3(0.55, 0.0, 0.85 + quiebro * 0.4)
		var uve := Vector3(3.05, 0.0, 0.6)
		var d := alto.lerp(cadera, cambia).lerp(uve, ole)
		var i := cadera.lerp(alto, cambia).lerp(uve, ole)
		_pieza("_brazo_d").rotation = d
		_pieza("_brazo_i").rotation = Vector3(i.x, i.y, -i.z)
		_pieza("_pierna_d").rotation.x = 0.75 * maxf(vaiven, 0.0)
		_pieza("_pierna_i").rotation.x = 0.75 * maxf(-vaiven, 0.0)
	else:
		_pieza("_ala_d").rotation.z = lerpf(lerpf(1.75, 0.5, cambia), 2.0, ole) + quiebro
		_pieza("_ala_i").rotation.z = -lerpf(lerpf(0.5, 1.75, cambia), 2.0, ole) - quiebro
		_pieza("_cola").rotation = Vector3(0.3, 0.0, -0.4 * vaiven)
		_pieza("_pata_d").rotation.x = 0.85 * maxf(vaiven, 0.0)
		_pieza("_pata_i").rotation.x = 0.85 * maxf(-vaiven, 0.0)


func _pieza(nombre: String) -> Node3D:
	return _modelo.get(nombre) as Node3D
