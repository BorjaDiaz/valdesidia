class_name Dardo
extends Desatascador
## Dardo de espuma con ventosa. Salen a chorro y desperdigados. Quitan poquísimo (QUITA_CADA para un
## corazón), pero cada uno pica y echa un poco para atrás, así que a quien le cae la ráfaga no avanza.
## Se quedan pegados por la ventosa; en las paredes, alguno rebota. En sus ejes propios apunta a -Z.

const RAPIDO := 31.0
const PESA := 5.5                  ## Se suma a la caída del desatascador
const QUITA_CADA := 5
const EMPUJA := 1.7
const PEGADO_DARDO := 4.0
const REBOTA := 0.22               ## Los que no se pegan a la pared
const MAXIMO := 80
const ESPUMA := ["ff4f9a", "ffd21f", "46d2ff"]

static var _formas: Array[Mesh] = []


func _ready() -> void:
	_bola.radius = 0.04
	_dibujo = Node3D.new()
	add_child(_dibujo)
	var d := pieza(randi() % ESPUMA.size())
	d.scale = Vector3.ONE * 1.75
	_dibujo.add_child(d)


## Un dardo de 16 cm a lo largo de Z: ventosa delante, espuma y el agujero detrás.
static func pieza(color := 0) -> MeshInstance3D:
	if _formas.is_empty():
		for c: String in ESPUMA:
			var cuna := Node3D.new()
			Vaca._prisma(cuna, Color(c), Vector3(0, 0, 0.09), Vector3(0, 0, -0.045), 0.019, 0.019, 10, "goma")
			Vaca._prisma(cuna, Color(c).darkened(0.65), Vector3(0, 0, 0.0915), Vector3(0, 0, 0.09), 0.009, 0.009, 8)
			Vaca._prisma(cuna, Color("e8452c"), Vector3(0, 0, -0.045), Vector3(0, 0, -0.06), 0.013, 0.011, 8)
			Vaca._prisma(cuna, Color("e8452c"), Vector3(0, 0, -0.06), Vector3(0, 0, -0.075), 0.013, 0.027, 8)
			var st := SurfaceTool.new()
			for m: MeshInstance3D in cuna.get_children():
				st.append_from(m.mesh, 0, Transform3D.IDENTITY)
			st.set_material((cuna.get_child(0) as MeshInstance3D).material_override)
			_formas.append(st.commit())
			cuna.free()
	var malla := MeshInstance3D.new()
	malla.mesh = _formas[color % _formas.size()]
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.add_to_group("clavados")
	return malla


func _physics_process(delta: float) -> void:
	_reloj += delta
	match _estado:
		"vuela":
			velocidad.y -= PESA * delta
			if _reloj > VIDA:
				queue_free()
			else:
				_volar(delta)
		"pegado":
			# Cimbrea agarrado por la ventosa
			_dibujo.rotation.x = 0.5 * exp(-5.0 * _reloj) * sin(_reloj * 48.0)
			if _reloj > PEGADO_DARDO:
				_caer(global_basis.z.normalized() * 0.7 + Vector3.UP * 0.6)
		"cae":
			velocidad.y -= 14.0 * delta
			global_position += velocidad * delta
			_dibujo.rotate_x(13.0 * delta)
			_dibujo.scale = Vector3.ONE * clampf((0.7 - _reloj) * 4.0, 0.01, 1.0)
			if _reloj > 0.7:
				queue_free()


func _pegar_a_enemigo(golpe: Dictionary) -> void:
	var quien: Node3D = golpe.quien
	var rumbo := velocidad.normalized()
	var normal: Vector3 = golpe.normal
	if normal.dot(rumbo) > 0.0:
		normal = -normal
	_ventosa(golpe.punto, (normal - rumbo * 0.8).normalized())
	reparent((golpe.malla as Node3D).get_parent())
	Sonidos.tocar("dardo_da", golpe.punto, 9.0)
	Empujon.dar(quien, rumbo * EMPUJA)
	_picar(quien, rumbo)


func _pegar_a_pared(contra: Node3D, punto: Vector3, normal: Vector3) -> void:
	var rumbo := velocidad.normalized()
	Sonidos.tocar("dardo_da", punto, 5.0)
	var rompible := contra != null and contra.has_method("recibir_dano")
	if not rompible and randf() < REBOTA:
		global_position = punto + normal * 0.08
		_caer(velocidad.bounce(normal) * 0.12 + Vector3.UP * 2.0)
		return
	_ventosa(punto, normal)
	if rompible:
		reparent(contra)
		_picar(contra, rumbo)


func _picar(quien: Node3D, rumbo: Vector3) -> void:
	var van: int = quien.get_meta("dardos", 0) + 1
	if van >= QUITA_CADA:
		quien.set_meta("dardos", 0)
		quien.call("recibir_dano", 1, rumbo * 0.35, "dolor_pavo") if quien.is_in_group("pavos") else quien.call("recibir_dano", 1, rumbo * 0.35)
		return
	quien.set_meta("dardos", van)
	if quien.has_method("despertar"):
		quien.call("despertar")
	if quien.has_signal("golpeado"):
		quien.emit_signal("golpeado")


## Se agarra por la goma, con el dardo saliendo hacia `sale`.
func _ventosa(punto: Vector3, sale: Vector3) -> void:
	_estado = "pegado"
	_reloj = 0.0
	_dibujo.position = Vector3.ZERO
	global_position = punto + sale * 0.125
	look_at(punto, Vector3.UP if absf(sale.y) < 0.99 else Vector3.RIGHT)
	var puestos := get_tree().get_nodes_in_group("dardos")
	if puestos.size() >= MAXIMO:
		puestos[0].remove_from_group("dardos")
		puestos[0].queue_free()
	add_to_group("dardos")


func _caer(empuje: Vector3) -> void:
	_estado = "cae"
	_reloj = 0.0
	_dibujo.position = Vector3.ZERO
	remove_from_group("dardos")
	reparent(get_tree().current_scene if get_tree().current_scene else get_tree().root)
	velocidad = empuje
