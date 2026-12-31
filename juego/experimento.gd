class_name Experimento
extends Node3D
## Lo que le hace el arma experimental a un enemigo mientras dura: "encoger" lo deja diminuto y
## asustado, muere del primer golpe y el protagonista lo aplasta al pisarlo; "botijo" lo convierte en un botijo con patas que
## corre sin atacar y se rompe del primer golpe. Va colgado del enemigo y lo devuelve a su ser.

const DURA := {encoger = 8.0, botijo = 7.0}
const TALLA := 0.27                ## A lo que se queda al encoger
const PISA := 0.72                 ## A esta distancia, el protagonista le pone el pie encima
const BARRO := Color("c8693a")

var tipo := "encoger"
var _quien: CharacterBody3D
var _modelo: Node3D
var _capsula: CapsuleShape3D
var _forma: CollisionShape3D
var _medidas := Vector2.ZERO
var _base := 1.0                   ## Tamaño de su modelo antes del experimento
var _vida := 0
var _botijo: Node3D
var _reloj := 0.0
var _talla := 1.0
var _queja := 0.6
var _fin := false


## Alto actual de un enemigo, encogido o no.
static func alto(quien: Node3D) -> float:
	for f: CollisionShape3D in quien.find_children("*", "CollisionShape3D", false, false):
		return (f.shape as CapsuleShape3D).height
	return 1.45


static func de(quien: Node) -> Experimento:
	return quien.get_node_or_null("Experimento") as Experimento


static func quitar(quien: Node) -> void:
	var e := de(quien)
	if e:
		e._devolver()


## Un experimento sustituye al anterior.
static func poner(quien: Node3D, cual: String) -> void:
	if not quien is CharacterBody3D or (quien.get("vida") as int) <= 0:
		return
	quitar(quien)
	var e := Experimento.new()
	e.name = "Experimento"
	e.tipo = cual
	quien.add_child(e)
	e._empezar(quien)


func _empezar(quien: Node3D) -> void:
	_quien = quien
	for h in quien.get_children():
		if h.has_node("Raiz"):
			_modelo = h
		elif h is CollisionShape3D:
			_forma = h
			_capsula = h.shape
	_base = _modelo.scale.x
	_medidas = Vector2(_capsula.radius, _capsula.height)
	_vida = quien.get("vida")
	quien.connect("muerto", _al_morir)
	Desatascador.limpiar(quien)
	quien.set_meta("supositorio", null)
	for r: Rata in get_tree().get_nodes_in_group("ratas"):
		if r._presa == quien and r._estado == "muerde":
			r._huir()
	var centro := quien.global_position + Vector3.UP * _medidas.y * 0.5
	if tipo == "encoger":
		quien.set("encogido", true)
		quien.set("vida", 1)
		Sonidos.tocar("encoger", centro, 14.0)
		Polvareda.soltar(get_tree().current_scene, centro, ["ffe94a", "ffffff"], 10, 0.14)
		quien.call("recibir_dano", 0, Vector3.ZERO)
	else:
		_modelo.visible = false
		_botijo = botijo()
		add_child(_botijo)
		quien.set("vida", 1)
		quien.call("cegar", DURA.botijo)
		Sonidos.tocar("botijo", centro, 14.0)
		Polvareda.soltar(get_tree().current_scene, centro, ["ff7ae0", "ffffff", "e08a5a"], 14, 0.2)


## Botijo de barro con patas de pollo y cara de susto. Mide un metro.
static func botijo() -> Node3D:
	var t := Node3D.new()
	var cuerpo := Node3D.new()
	cuerpo.name = "Cuerpo"
	cuerpo.position.y = 0.3
	t.add_child(cuerpo)
	var perfil := [[0.0, 0.16], [0.08, 0.25], [0.22, 0.31], [0.36, 0.28], [0.46, 0.18], [0.51, 0.1]]
	var aros: Array[PackedVector3Array] = []
	for p: Array in perfil:
		var aro := PackedVector3Array()
		for k in 12:
			var a := TAU * k / 12.0
			aro.append(Vector3(cos(a) * p[1], p[0], -sin(a) * p[1]))
		aros.append(aro)
	Vaca._facetas(cuerpo, BARRO, aros, Vector3.ZERO, Vector3(0, 0.52, 0), [], "barro")
	Vaca._prisma(cuerpo, BARRO.lightened(0.35), Vector3(0, 0.3, 0), Vector3(0, 0.335, 0), 0.303, 0.296, 12, "barro")
	# Pitorro a un lado, boca al otro y el asa por encima
	Vaca._prisma(cuerpo, BARRO, Vector3(0.12, 0.42, 0), Vector3(0.3, 0.6, 0), 0.07, 0.028, 8, "barro")
	Vaca._prisma(cuerpo, BARRO, Vector3(-0.13, 0.42, 0), Vector3(-0.23, 0.56, 0), 0.075, 0.062, 8, "barro")
	Vaca._prisma(cuerpo, BARRO.darkened(0.6), Vector3(-0.23, 0.56, 0), Vector3(-0.232, 0.563, 0), 0.045, 0.045, 8, "barro")
	var antes := Vector3(-0.12, 0.45, 0)
	for i in range(1, 7):
		var a := PI - PI * i / 6.0
		var p := Vector3(cos(a) * 0.12, 0.45 + sin(a) * 0.24, 0)
		Vaca._prisma(cuerpo, BARRO.darkened(0.12), antes, p, 0.03, 0.03, 6, "barro")
		antes = p
	for lado: float in [-1.0, 1.0]:
		var ojo := Vector3(0.09 * lado, 0.27, -0.28)
		Gallina._bulto(cuerpo, Croqueta.luz(Color.WHITE), Vector3(0.075, 0.088, 0.04), ojo)
		var pupila := Gallina._bulto(cuerpo, Croqueta.luz(Color("1a1418")), Vector3(0.018, 0.022, 0.012), ojo + Vector3(-0.01 * lado, 0, -0.038))
		pupila.name = "Pupila"
	Gallina._bulto(cuerpo, Croqueta.luz(Color("3a1410")), Vector3(0.05, 0.036, 0.02), Vector3(0, 0.13, -0.275))
	for lado: float in [-1.0, 1.0]:
		var pata := Node3D.new()
		pata.name = "PataI" if lado < 0.0 else "PataD"
		pata.position = Vector3(0.1 * lado, 0.32, 0)
		t.add_child(pata)
		Vaca._prisma(pata, Color("f0a030"), Vector3.ZERO, Vector3(0, -0.29, 0), 0.028, 0.024, 6)
		for d in 3:
			Vaca._prisma(pata, Color("f0a030"), Vector3(0, -0.295, 0), Vector3(0.06 * (d - 1), -0.305, -0.12), 0.026, 0.014, 5)
	return t


static func correr_botijo(b: Node3D, t: float) -> void:
	var z := t * 17.0
	(b.get_node("PataI") as Node3D).rotation.x = 1.0 * sin(z)
	(b.get_node("PataD") as Node3D).rotation.x = -1.0 * sin(z)
	var cuerpo := b.get_node("Cuerpo") as Node3D
	cuerpo.position.y = 0.3 + 0.06 * absf(cos(z))
	cuerpo.rotation = Vector3(-0.12, 0, 0.16 * sin(z))


func _process(delta: float) -> void:
	if _fin:
		return
	_reloj += delta
	if tipo == "botijo":
		correr_botijo(_botijo, _reloj)
		# Sale de golpe, gordo, y al final tiembla porque se le pasa
		var sale := minf(_reloj / 0.3, 1.0)
		_botijo.scale = Vector3.ONE * (sale + 0.35 * sin(sale * PI))
		if _reloj > DURA.botijo - 1.2:
			_botijo.position.x = 0.03 * sin(_reloj * 70.0)
	else:
		_encoger(delta)
	if _reloj > (DURA[tipo] as float):
		Sonidos.tocar("puf", global_position)
		Polvareda.soltar(get_tree().current_scene, global_position + Vector3.UP * 0.5, ["ffffff", "ffe94a"], 8, 0.16)
		_devolver()


func _encoger(delta: float) -> void:
	var k := clampf(_reloj / 0.55, 0.0, 1.0)
	# Encoge a tirones, como un globo
	_talla = lerpf(1.0, TALLA, k) + 0.12 * sin(k * TAU * 2.0) * (1.0 - k)
	if _reloj > (DURA.encoger as float) - 1.0:
		_talla = TALLA * (1.0 + 0.18 * sin(_reloj * 40.0))
	_modelo.scale = Vector3.ONE * _talla * _base
	_capsula.radius = _medidas.x * _talla
	_capsula.height = _medidas.y * _talla
	_forma.position.y = _medidas.y * _talla * 0.5
	_queja -= delta
	if _queja <= 0.0:
		_queja = randf_range(0.7, 1.3)
		Sonidos.tocar_agudo("dolor_pavo", global_position, 2.1, 6.0)
	var j := get_tree().get_first_node_in_group("jugador") as Jugador
	if j == null or not j.vivo or k < 1.0:
		return
	var hacia := j.global_position - global_position
	if absf(hacia.y) < 0.9 and Vector2(hacia.x, hacia.z).length() < PISA:
		_pisar(j)


## El protagonista lo pisa: se queda como un sello.
func _pisar(j: Jugador) -> void:
	_fin = true
	Sonidos.tocar("pisoton", global_position, 14.0)
	Polvareda.soltar(get_tree().current_scene, global_position + Vector3.UP * 0.05, ["ffffff", "d8cfc0"], 9, 0.11)
	j.temblar(0.35)
	_quien.call("recibir_dano", 99, Vector3.ZERO)
	_modelo.scale = Vector3(TALLA * 1.9 * _base, 0.02, TALLA * 1.9 * _base)


func _al_morir() -> void:
	if tipo != "botijo":
		_fin = true
		return
	_fin = true
	_botijo.visible = false
	var centro := global_position + Vector3.UP * 0.55
	Sonidos.tocar("romper_barro", centro, 16.0)
	Polvareda.soltar(get_tree().current_scene, centro, ["7fd0ff", "bfeaff"], 9, 0.13, Vector3.DOWN)
	Cacho.reventar(get_tree().current_scene, centro)


func _devolver() -> void:
	_fin = true
	name = "ExperimentoViejo"
	_quien.disconnect("muerto", _al_morir)
	if (_quien.get("vida") as int) > 0:
		_quien.set("vida", _vida)
		_modelo.visible = true
		_modelo.scale = Vector3.ONE * _base
		_capsula.radius = _medidas.x
		_capsula.height = _medidas.y
		_forma.position.y = _medidas.y * 0.5
		if tipo == "botijo":
			_quien.set("_ciego", 0.0)
		else:
			_quien.set("encogido", false)
	queue_free()
