class_name Empujon
extends Node
## Empuja a un enemigo sin quitarle nada. Si va lanzado y se estampa contra algo, eso sí le duele,
## y también a quien se lleve por delante.

const FRENA := 15.0
const TOPE_FLOJO := 4.2            ## Lo más rápido que lo echan atrás los empujones pequeños juntos
const DUELE := 4.5                 ## Velocidad a la que estamparse quita un corazón

var _v := Vector3.ZERO
var _lanzado := false


## `lanzado` es un empujón de los grandes: sustituye a los demás, lo levanta y puede estamparlo.
static func dar(quien: Node3D, v: Vector3, lanzado := false) -> void:
	if not quien is CharacterBody3D:
		return
	var e := quien.get_node_or_null("Empujon") as Empujon
	if e == null:
		e = Empujon.new()
		e.name = "Empujon"
		quien.add_child(e)
	var plano := Vector3(v.x, 0, v.z)
	if lanzado:
		e._v = plano
		e._lanzado = true
		(quien as CharacterBody3D).velocity.y = v.y
	elif not e._lanzado:
		e._v = (e._v + plano).limit_length(TOPE_FLOJO)


func _physics_process(delta: float) -> void:
	var quien := get_parent() as CharacterBody3D
	var choque := quien.move_and_collide(_v * delta)
	if choque and absf(choque.get_normal().y) < 0.5:
		var contra := choque.get_collider() as Node3D
		if _lanzado and _v.length() > DUELE:
			_estampar(quien, contra, choque.get_position())
			_v = _v.bounce(choque.get_normal()) * 0.25
		else:
			_v = _v.slide(choque.get_normal())
		_lanzado = false
	_v = _v.move_toward(Vector3.ZERO, FRENA * delta)
	if _v == Vector3.ZERO:
		queue_free()


func _estampar(quien: Node3D, contra: Node3D, donde: Vector3) -> void:
	var rumbo := _v.normalized()
	Sonidos.tocar("plas_fuerte", donde, 14.0)
	Polvareda.soltar(quien.get_parent(), donde + Vector3.UP * 0.6, ["ffffff", "ffe27a"], 7, 0.12)
	quien.call("recibir_dano", 1, -rumbo * 0.2)
	if contra and contra.has_method("recibir_dano"):
		contra.call("recibir_dano", 1, rumbo)
