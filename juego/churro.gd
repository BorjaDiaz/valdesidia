class_name Churro
extends Desatascador
## Churro de la churrera. Salen a ráfagas y se quedan clavados donde dan. Cada uno quita muy poco:
## hacen falta QUITA_CADA para un corazón, o la mitad si el enemigo está mojado de chocolate.
## Vuela y acierta como el desatascador. En sus ejes propios apunta a -Z.

const RAPIDO := 36.0
const PESA := 5.0                  ## Se suma a la caída del desatascador
const QUITA_CADA := 4
const QUITA_CADA_MOJADO := 2
const CLAVADO := 3.2               ## Segundos que aguanta clavado
const MAXIMO := 70                 ## Clavados a la vez; al pasarse, se va el más viejo
const COLOR := Color("d9963f")
const CHOCOLATE := Color("4a2413")

static var _mallas: Array[Mesh] = []


func _ready() -> void:
	_bola.radius = 0.045
	_dibujo = Node3D.new()
	add_child(_dibujo)
	var c := pieza()
	c.scale = Vector3.ONE * 1.25
	c.rotation.z = randf() * TAU
	_dibujo.add_child(c)


## Un churro de 22 cm a lo largo de Z, estriado y algo torcido. `mojado`, con media punta de chocolate.
static func pieza(mojado := false) -> MeshInstance3D:
	if _mallas.is_empty():
		for chocolate: bool in [false, true]:
			var cortes: Array[PackedVector3Array] = []
			var negras: Array[Vector3i] = []
			for i in 7:
				var z := lerpf(0.11, -0.11, i / 6.0)
				var anillo := PackedVector3Array()
				for k in 12:
					var a := TAU * (k / 12.0 + 0.05 * i)
					var r := (0.027 if k % 2 == 0 else 0.017) * (0.8 if i in [0, 6] else 1.0)
					anillo.append(Vector3(cos(a) * r, sin(a) * r + 0.012 * cos(z * 14.0), z))
				cortes.append(anillo)
			var cuna := Node3D.new()
			Vaca._facetas(cuna, COLOR, cortes, Vector3(0, 0, 0.112), Vector3(0, 0, -0.112), negras)
			var malla := cuna.get_child(0) as MeshInstance3D
			var forma := malla.mesh as ArrayMesh
			if chocolate:
				var datos := forma.surface_get_arrays(0)
				var puntos: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
				var tono: PackedColorArray = datos[Mesh.ARRAY_COLOR]
				for v in puntos.size():
					if puntos[v].z < 0.01:
						tono[v] = CHOCOLATE
				datos[Mesh.ARRAY_COLOR] = tono
				forma = ArrayMesh.new()
				forma.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
			forma.surface_set_material(0, malla.material_override)
			_mallas.append(forma)
			cuna.free()
	var m := MeshInstance3D.new()
	m.mesh = _mallas[1 if mojado else 0]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_to_group("clavados")
	return m


func _physics_process(delta: float) -> void:
	_reloj += delta
	match _estado:
		"vuela":
			velocidad.y -= PESA * delta
			_dibujo.rotate_object_local(Vector3.BACK, 16.0 * delta)
			if _reloj > VIDA:
				queue_free()
			else:
				_volar(delta)
		"pegado":
			# Se queda temblando un momento
			_dibujo.rotation.x = 0.35 * exp(-9.0 * _reloj) * sin(_reloj * 55.0)
			if _reloj > CLAVADO:
				_soltarse()
		"cae":
			velocidad.y -= 14.0 * delta
			global_position += velocidad * delta
			_dibujo.rotate_x(8.0 * delta)
			_dibujo.scale = Vector3.ONE * clampf((0.7 - _reloj) * 4.0, 0.01, 1.0)
			if _reloj > 0.7:
				queue_free()


func _pegar_a_enemigo(golpe: Dictionary) -> void:
	var quien: Node3D = golpe.quien
	var rumbo := _hincar(golpe.punto)
	reparent((golpe.malla as Node3D).get_parent())
	_pegar_dano(quien, rumbo)


func _pegar_a_pared(contra: Node3D, punto: Vector3, _normal: Vector3) -> void:
	var rumbo := _hincar(punto)
	if contra and contra.has_method("recibir_dano"):
		reparent(contra)
		_pegar_dano(contra, rumbo)


func _pegar_dano(quien: Node3D, rumbo: Vector3) -> void:
	var mojado := Chocolate.mojado(quien)
	if mojado:
		(_dibujo.get_child(0) as MeshInstance3D).mesh = pieza(true).mesh if _mallas.is_empty() else _mallas[1]
	var van: int = quien.get_meta("churros", 0) + 1
	var hacen_falta := QUITA_CADA_MOJADO if mojado else QUITA_CADA
	if van >= hacen_falta:
		quien.set_meta("churros", 0)
		quien.call("recibir_dano", 1, rumbo * 0.35)
	else:
		quien.set_meta("churros", van)
		if quien.has_method("despertar"):
			quien.call("despertar")
		if quien.has_signal("golpeado"):
			quien.emit_signal("golpeado")


## Se clava por la punta. Devuelve hacia dónde iba.
func _hincar(punto: Vector3) -> Vector3:
	var rumbo := velocidad.normalized()
	_estado = "pegado"
	_reloj = 0.0
	_dibujo.position = Vector3.ZERO
	global_position = punto - rumbo * 0.085
	look_at(global_position + rumbo, Vector3.UP if absf(rumbo.y) < 0.99 else Vector3.RIGHT)
	Sonidos.tocar("churro_da", punto, 7.0)
	Polvareda.soltar(get_parent(), punto, ["ffffff", "f3d9a0"], 3, 0.03)
	var puestos := get_tree().get_nodes_in_group("churros")
	if puestos.size() >= MAXIMO:
		puestos[0].remove_from_group("churros")
		puestos[0].queue_free()
	add_to_group("churros")
	return rumbo


func _soltarse() -> void:
	_estado = "cae"
	_reloj = 0.0
	remove_from_group("churros")
	var atras := global_basis.z.normalized()
	reparent(get_tree().current_scene if get_tree().current_scene else get_tree().root)
	velocidad = atras * 0.8 + Vector3.UP * 0.8
