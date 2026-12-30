class_name VacaMisil
extends Node3D
## La vaca misil: vuela recta, de cabeza y con fuego en el culo, y explota con lo primero que toca.
## De la explosión sale ella misma por los aires, chamuscada.

const VELOCIDAD := 25.0
const VIDA := 3.5
const RADIO := 0.2
const TALLA := 1.15

var dueno: Jugador
var velocidad := Vector3.ZERO
var _dibujo: Node3D
var _vaca: Node3D
var _llama: Node3D
var _reloj := 0.0
var _humo := 0.0
var _bola := SphereShape3D.new()


func _ready() -> void:
	_bola.radius = RADIO
	_dibujo = Node3D.new()
	add_child(_dibujo)
	_vaca = Vaca.dibujar()
	_vaca.scale = Vector3.ONE * TALLA
	_vaca.position.y = -0.62 * TALLA
	_dibujo.add_child(_vaca)
	_llama = Croqueta.llama()
	_llama.position = Vector3(0, 0.0, 0.5)
	_llama.rotation.x = PI / 2.0
	_llama.scale = Vector3(1.3, 2.4, 1.3)
	_dibujo.add_child(_llama)


func soltar(frente: Vector3) -> void:
	velocidad = frente * VELOCIDAD
	look_at(global_position + frente, Vector3.UP if absf(frente.y) < 0.99 else Vector3.RIGHT)
	Sonidos.seguir("vaca_misil", self, 14.0)


## Sale pequeña de la boca del bazuca y crece enseguida.
func dibujar_desde(punto: Vector3) -> void:
	_dibujo.position = to_local(punto)
	_dibujo.scale = Vector3.ONE * 0.3
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(_dibujo, "position", Vector3.ZERO, 0.18)
	t.tween_property(_dibujo, "scale", Vector3.ONE, 0.22)


func _physics_process(delta: float) -> void:
	_reloj += delta
	Vaca.misil(_vaca, _reloj)
	Croqueta.avivar(_llama, _reloj)
	_dibujo.rotation.z = 0.35 * sin(_reloj * 9.0)
	_humo -= delta
	if _humo <= 0.0 and _reloj > 0.12:
		_humo = 0.05
		Polvareda.soltar(get_parent(), global_position - velocidad.normalized() * 0.8 + Vector3.DOWN * 0.25, ["e9e4da", "b9b2a8", "ffb347"], 1, 0.055, Vector3.ZERO, 0.3)
	var paso := velocidad * delta
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _bola
	q.collision_mask = 1 | 4
	q.transform.origin = global_position
	q.motion = paso
	var tramo := get_world_3d().direct_space_state.cast_motion(q)
	global_position += paso * tramo[0]
	if tramo[1] < 1.0 or _reloj > VIDA:
		_explotar()


func _explotar() -> void:
	set_physics_process(false)
	var atras := -velocidad.normalized()
	var e := Estallido.new()
	e.vaca = true
	get_parent().add_child(e)
	e.estallar(global_position + atras * 0.1, dueno)
	var v := VacaVolando.new()
	v.quemada = true
	get_parent().add_child(v)
	v.global_position = global_position + atras * 0.3 + Vector3.UP * 0.2
	v.rotation.y = rotation.y
	v.velocidad = atras * 1.2 + Vector3.UP * 8.0
	queue_free()
