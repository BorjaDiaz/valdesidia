class_name Supositorio
extends Desatascador
## El misil de espuma de la Pupamatic. De frente, pega un porrazo que quita dos corazones y manda al
## enemigo por los aires; si se estampa, le quita otro. Por detrás hace lo que hace un supositorio:
## se queda dentro, el enemigo salta de dolor y al rato sale con todo lo demás.

const RAPIDO := 23.0
const PESA := 2.0
const DANO_PORRAZO := 2
const EMPUJE := 13.5
const LEVANTA := 4.6
const POR_DETRAS := 0.45           ## Cuánto tiene que ir en la misma dirección que mira el enemigo
const DENTRO := 1.7                ## Segundos hasta que sale
const ALTURA := 0.4                ## Dónde entra, sobre el alto del enemigo

var _quien: Node3D
var _suelo := false


func _ready() -> void:
	_bola.radius = 0.1
	_dibujo = Node3D.new()
	add_child(_dibujo)
	_dibujo.add_child(pieza())


## Mide 46 cm de largo, con la punta hacia -Z.
static func pieza() -> Node3D:
	var t := Node3D.new()
	var blanco := Color("fbf5e6")
	var cortes: Array[PackedVector3Array] = []
	for c: Array in [[0.2, 0.062], [0.16, 0.085], [-0.03, 0.1], [-0.13, 0.082], [-0.2, 0.05], [-0.23, 0.02]]:
		var aro := PackedVector3Array()
		for k in 12:
			var a := TAU * k / 12.0
			aro.append(Vector3(cos(a) * c[1], sin(a) * c[1], c[0]))
		cortes.append(aro)
	Vaca._facetas(t, blanco, cortes, Vector3(0, 0, 0.2), Vector3(0, 0, -0.238), [], "masa")
	Vaca._prisma(t, Color("ff7a1f"), Vector3(0, 0, 0.13), Vector3(0, 0, 0.1), 0.096, 0.098, 12, "plastico")
	for i in 4:
		var aleta := Node3D.new()
		aleta.rotation.z = TAU * (i + 0.5) / 4.0
		t.add_child(aleta)
		Radiocasete._caja(aleta, Desatascador._color(Color("ff7a1f"), "plastico"), Vector3(0.02, 0.075, 0.1), Vector3(0, 0.105, 0.17)).rotation.x = -0.35
	for m in t.find_children("*", "MeshInstance3D", true, false):
		m.add_to_group("clavados")
	return t


func _physics_process(delta: float) -> void:
	_reloj += delta
	match _estado:
		"vuela":
			velocidad.y -= PESA * delta
			_dibujo.rotation = Vector3(0.09 * sin(_reloj * 17.0), 0.09 * cos(_reloj * 13.0), _reloj * 5.0)
			if _reloj > VIDA:
				queue_free()
			else:
				_volar(delta)
		"dentro":
			_dibujo.position.z = 0.025 * sin(_reloj * 40.0)
			_dibujo.rotation = Vector3(0.12 * sin(_reloj * 31.0), 0.16 * sin(_reloj * 23.0), 0)
			if not is_instance_valid(_quien) or (_quien.get("vida") as int) <= 0:
				_caer(global_basis.z.normalized() * 1.5 + Vector3.UP)
			elif _reloj > DENTRO:
				_salir()
		"cae":
			_rodar(delta)


func _pegar_a_enemigo(golpe: Dictionary) -> void:
	var quien: Node3D = golpe.quien
	var rumbo := velocidad.normalized()
	var plano := Vector3(rumbo.x, 0, rumbo.z).normalized()
	if plano.dot(-quien.global_basis.z) > POR_DETRAS and not quien.has_meta("supositorio"):
		_entrar(quien, golpe.punto)
		return
	Sonidos.tocar("misil_da", golpe.punto, 14.0)
	Polvareda.soltar(get_parent(), golpe.punto, ["ffffff", "ffe27a", "ff7a1f"], 9, 0.13)
	quien.call("recibir_dano", DANO_PORRAZO, rumbo)
	Empujon.dar(quien, plano * EMPUJE + Vector3.UP * LEVANTA, true)
	global_position = golpe.punto - rumbo * 0.3
	_caer(-plano * 2.6 + Vector3.UP * 3.6)


func _pegar_a_pared(contra: Node3D, punto: Vector3, normal: Vector3) -> void:
	Sonidos.tocar("misil_da", punto, 9.0)
	if contra and contra.has_method("recibir_dano"):
		contra.call("recibir_dano", DANO_PORRAZO, velocidad.normalized())
	global_position = punto + normal * 0.16
	_caer(velocidad.bounce(normal) * 0.22 + Vector3.UP * 1.5)


func _entrar(quien: Node3D, punto: Vector3) -> void:
	_quien = quien
	_estado = "dentro"
	_reloj = 0.0
	quien.set_meta("supositorio", true)
	var frente := -quien.global_basis.z.normalized()
	var alto := 1.45
	for forma: CollisionShape3D in quien.find_children("*", "CollisionShape3D", false, false):
		alto = forma.position.y * 2.0
	var fondo := clampf((quien.global_position - punto).dot(frente), 0.12, 0.42)
	_dibujo.position = Vector3.ZERO
	global_position = quien.global_position + Vector3.UP * alto * ALTURA - frente * (fondo + 0.08)
	look_at(global_position + frente + Vector3.UP * 0.25)
	reparent(quien)
	Sonidos.tocar("encasquetar", global_position, 14.0)
	Polvareda.soltar(get_tree().current_scene, global_position, ["ffffff", "ffe27a"], 5, 0.08)
	quien.call("recibir_dano", 1, frente * 0.2, "dolor_pavo")
	if (quien.get("vida") as int) > 0:
		quien.call("escocer", DENTRO)


func _salir() -> void:
	var frente := -_quien.global_basis.z.normalized()
	var quien := _quien
	Sonidos.tocar("tapon_fuerte", global_position, 12.0)
	Sonidos.tocar("pedorron", global_position, 14.0)
	Polvareda.soltar(get_tree().current_scene, global_position - frente * 0.2, NubePedo.GAS, 10, 0.17, -frente * 2.5, 0.8)
	_caer(-frente * 6.0 + Vector3.UP * 3.0)
	quien.call("recibir_dano", 2, frente)
	Empujon.dar(quien, frente * EMPUJE * 0.75 + Vector3.UP * LEVANTA, true)


## Es de espuma: sale rebotado, da un par de botes y desaparece.
func _caer(empuje: Vector3) -> void:
	if is_instance_valid(_quien):
		_quien.remove_meta("supositorio")
	_quien = null
	_estado = "cae"
	_reloj = 0.0
	_dibujo.position = Vector3.ZERO
	var suelto := get_tree().current_scene if get_tree().current_scene else get_tree().root
	if get_parent() != suelto:
		reparent(suelto)
	velocidad = empuje


func _rodar(delta: float) -> void:
	velocidad.y -= 14.0 * delta
	var paso := velocidad * delta
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + paso + paso.normalized() * 0.1, 1))
	if r.is_empty() or r.normal == Vector3.ZERO:
		global_position += paso
	else:
		velocidad = velocidad.bounce(r.normal) * 0.45
		_suelo = true
	_dibujo.rotate_x((3.0 if _suelo else 11.0) * delta * minf(velocidad.length(), 1.0))
	_dibujo.scale = Vector3.ONE * clampf((2.2 - _reloj) * 3.0, 0.01, 1.0)
	if _reloj > 2.2:
		queue_free()
