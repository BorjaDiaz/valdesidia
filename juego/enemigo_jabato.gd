class_name EnemigoJabato
extends EnemigoJabali
## Jabato: va en manada. Mientras dos atacan, los demás te dan vueltas esperando turno.
## Se encoge, menea la grupa y te salta de cabeza. El primer golpe le quita el casco y lo manda
## rodando; el segundo lo despide.

const TURNOS := 2                  ## Cuántos pueden atacar a la vez
const CORRO := 3.9                 ## A qué distancia te rodean
const SALTA_DESDE := 4.8
const ENCOGE := 0.42               ## Segundos de aviso antes del salto
const BRINCO := Vector2(8.2, 4.3)  ## Velocidad hacia delante y hacia arriba
const DANO_SALTO := 7
const RUEDA := 0.55

var _dado := false                 ## En este salto ya te ha dado
var _sin_casco := false
var _sin_atacar := 0.0
var _cambio_lado := 0.0
var _zigzag := randf() * TAU


func _init() -> void:
	super()
	vida_entera = 2
	velocidad = 5.4
	talla = Jabato64.TALLA
	vista = 13.0                   # cortos de vista: da tiempo a ver lo que están haciendo


func _ready() -> void:
	super()
	for forma: CollisionShape3D in find_children("*", "CollisionShape3D", false, false):
		(forma.shape as CapsuleShape3D).radius = 0.34
		(forma.shape as CapsuleShape3D).height = 0.78
		forma.position.y = 0.4


func _crear_modelo() -> PavoFurioso64:
	return Jabato64.new()


func _aguanta() -> bool:
	return false


func _puede_girar() -> bool:
	return not _estado in ["saltar", "rodar"]


func despertar() -> void:
	if not _despierto:
		_descanso = randf_range(0.4, 1.4)
	super()


func recibir_dano(cantidad: int, direccion: Vector3, grito := "golpe_pavo") -> void:
	if vida <= 0:
		return
	super(cantidad, direccion, grito)
	_soltar_casco(direccion)
	if vida > 0 and not baila():
		_empuje = Vector3(direccion.x, 0, direccion.z).normalized() * 8.5
		_cambiar("rodar")
	elif vida <= 0:
		# El último se va volando
		_empuje = Vector3(direccion.x, 0, direccion.z).normalized() * (8.0 + cantidad)
		velocity.y = 5.2


func _soltar_casco(direccion: Vector3) -> void:
	if _sin_casco:
		return
	_sin_casco = true
	var casco := _partes_casco()
	Despojo.soltar(get_parent(), casco, Vector3(direccion.x, 0, direccion.z) * 2.5)
	Sonidos.tocar_agudo("tecla", global_position + Vector3.UP * 0.5, 0.8, 8.0)
	for m: MeshInstance3D in casco:
		m.visible = false


func _partes_casco() -> Array:
	var cabeza := _modelo.get_node("Raiz/Cuerpo/Cabeza")
	return [cabeza.get_node("Casco"), cabeza.get_node("Rabito")]


func reiniciar() -> void:
	super()
	_sin_casco = false
	for m: MeshInstance3D in _partes_casco():
		m.visible = true


func _atacar(frente: Vector3, distancia: float, altura: float, delta: float) -> Vector3:
	match _estado:
		"agachar":
			if _reloj >= ENCOGE:
				_rumbo = frente
				_dado = false
				velocity.y = BRINCO.y
				Sonidos.tocar_agudo("embestida", global_position + Vector3.UP * 0.4, 1.5, 7.0)
				_cambiar("saltar")
			return Vector3.ZERO
		"saltar":
			if not _dado and distancia < 1.15 and absf(altura) < 1.3 and _asco <= 0.0:
				_dado = true
				objetivo.recibir_dano(DANO_SALTO, _rumbo)
				Sonidos.tocar("golpe", global_position)
				_empuje = -_rumbo * 7.0       # rebota
				velocity.y = 2.6
			if _reloj > 0.15 and is_on_floor():
				_descanso = randf_range(1.1, 2.2)
				_lado = -_lado
				Polvareda.soltar(get_parent(), global_position + Vector3.UP * 0.08, ["d8c9a8", "b8a788"], 3, 0.1)
				_cambiar("walk")
			return Vector3.ZERO if _dado else _rumbo * BRINCO.x
		"rodar":
			_soltar_polvo(delta, 0.09, 1)
			if _reloj >= RUEDA:
				_descanso = maxf(_descanso, 0.5)
				_cambiar("walk")
			return Vector3.ZERO
	if _estado != "walk":
		_cambiar("walk")
	_sin_atacar += delta
	_cambio_lado -= delta
	# Lleva un rato sin poder llegar a ti: pasa por encima de lo que haya en medio
	if _sin_atacar > 7.0 and distancia < 12.0 and is_on_floor() and _hay_turno():
		_sin_atacar = 0.0
		entrar(global_position, Vector3(objetivo.global_position.x, objetivo.global_position.y, objetivo.global_position.z) - frente * 1.9, 2.2, 0.75)
		return Vector3.ZERO
	var puede := _asco <= 0.0 and _picor <= 0.0
	if puede and _descanso <= 0.0 and distancia < SALTA_DESDE and distancia > 1.0 and absf(altura) < 1.0 and is_on_floor() and _hay_turno():
		Sonidos.tocar_agudo("bufido", global_position + Vector3.UP * 0.4, 1.6, 6.0)
		_sin_atacar = 0.0
		_cambiar("agachar")
		return Vector3.ZERO
	_zigzag += delta * 5.0
	var costado := frente.cross(Vector3.UP)
	var va := frente + costado * sin(_zigzag) * 0.55
	if distancia < CORRO + 1.6:
		# En el corro: da vueltas y corrige la distancia
		va = costado * _lado + frente * clampf((distancia - CORRO) * 0.8, -1.0, 1.0)
		if is_on_wall() and _cambio_lado <= 0.0:
			_lado = -_lado
			_cambio_lado = 0.8
	va += _apartarse()
	return _rodear(va.normalized(), delta) * velocidad * (LENTO_ASCO if _asco > 0.0 else 1.0)


func _hay_turno() -> bool:
	var atacando := 0
	for p: Node in get_tree().get_nodes_in_group("pavos"):
		if p is EnemigoPavo and (p as EnemigoPavo)._estado in ["agachar", "saltar", "escarbar", "embestir"] and (p as EnemigoPavo)._despierto:
			atacando += 1
	return atacando < TURNOS


## Empujoncito para no ir todos en el mismo sitio.
func _apartarse() -> Vector3:
	var suma := Vector3.ZERO
	for p: Node3D in get_tree().get_nodes_in_group("pavos"):
		if p == self:
			continue
		var v := global_position - p.global_position
		v.y = 0.0
		if v.length() < 1.7 and v.length() > 0.01:
			suma += v.normalized() * (1.7 - v.length())
	return suma
