class_name Tartazo
extends Node3D
## La mancha que deja una rata al reventar contra algo, como un tartazo: un manchurrón de sangre de
## dibujos con churretes, gotas sueltas, chorretones que bajan y el rastro de la rata al escurrirse.
## Mira hacia +Y y tiene -Z hacia arriba de la pared.

const RADIO := 0.4
const PICOS := 72                 ## Puntos del borde
const DEDOS := 11                  ## Chorros redondeados que salen del centro
const DURA := 6.0                  ## Segundos en la pared antes de irse
const SE_VA := 1.2
const CABEN := 16
const OSCURA := Color("7d0d16")
const SANGRE := Color("b8151f")
const CLARA := Color("dd3a3c")

var rastro := Vector3.ZERO         ## Hasta dónde ha bajado la rata, en coordenadas del mundo
var _reloj := 0.0
var _material: StandardMaterial3D
var _mancha: MeshInstance3D
var _mojado := ImmediateMesh.new()
var _chorros: Array[Vector3] = []  ## x, z de salida y largo
var _corre := 0.0                  ## 1 en una pared, 0 en el suelo


static func dar(contra: Node3D, punto: Vector3, n: Vector3, arbol: SceneTree) -> Tartazo:
	var viejos := arbol.get_nodes_in_group("tartazos")
	if viejos.size() >= CABEN:
		viejos[0].queue_free()
	var t := Tartazo.new()
	arbol.current_scene.add_child(t)
	t.add_to_group("tartazos")
	var arriba := Vector3.UP - n * n.y
	if arriba.length() < 0.2:
		arriba = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	arriba = (arriba - n * arriba.dot(n)).normalized()
	# Cada una un pelo más afuera que la anterior, para que no parpadeen al cruzarse
	var capa := 0.004 + 0.0012 * (Engine.get_physics_frames() % 9)
	t.global_transform = Transform3D(Basis.looking_at(arriba, n), punto + n * capa)
	t.rastro = t.global_position
	t._corre = 1.0 if n.y < 0.6 else 0.0
	t._pintar(n)
	if contra is Cartel:
		t.reparent(contra)         # si el cartel se cae, se va con él
	return t


func _pintar(n: Vector3) -> void:
	_material = Desatascador._color(Color.WHITE)
	_material.vertex_color_use_as_albedo = true
	_material.vertex_color_is_srgb = true
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	# Un centro gordo y churretes de punta redonda, recortados donde se acaba la pared
	var dedos: Array[Vector3] = []     # ángulo, medio ancho y largo
	for d in DEDOS:
		dedos.append(Vector3(TAU * (d + randf_range(-0.35, 0.35)) / DEDOS, randf_range(0.1, 0.2), randf_range(0.25, 0.95)))
	var borde: Array[float] = []
	for i in PICOS:
		var r := 0.56 + 0.04 * sin(i * 0.7)
		for d in dedos:
			var lejos := absf(angle_difference(TAU * i / PICOS, d.x)) / d.y
			if lejos < 1.0:
				r = maxf(r, 0.56 + d.z * pow(1.0 - lejos * lejos, 0.45))
		borde.append(_cabe(i, RADIO * r, n))
	for capa: Array in [[OSCURA, 1.0, 0.0], [SANGRE, 0.9, 0.0006], [CLARA, 0.36, 0.0012]]:
		st.set_color(capa[0])
		for i in PICOS:
			var j := (i + 1) % PICOS
			var a: Vector3 = _en(i, borde[i] * capa[1]) + Vector3.UP * capa[2]
			var b: Vector3 = _en(j, borde[j] * capa[1]) + Vector3.UP * capa[2]
			for v: Vector3 in [Vector3.UP * capa[2], a, b]:
				st.add_vertex(v)
	# Gotas sueltas alrededor, más pequeñas cuanto más lejos
	st.set_color(SANGRE)
	for g in 11:
		var i := randi() % PICOS
		var lejos := RADIO * randf_range(1.3, 2.3)
		if _cabe(i, lejos + 0.05, n) < lejos + 0.04:
			continue
		var talla := randf_range(0.014, 0.045) * (1.6 - lejos / RADIO * 0.45)
		var centro := _en(i, lejos)
		var fuera := centro.normalized()
		for k in 8:
			for p: float in [-1.0, k, k + 1.0]:
				var d := Vector3.ZERO if p < 0.0 else Vector3(cos(TAU * p / 8.0), 0, sin(TAU * p / 8.0)) * talla
				st.add_vertex(centro + d + fuera * fuera.dot(d) * 0.9)      # estiradas hacia fuera
	_mancha = Radiocasete._poner(self, st.commit(), _material, Vector3.ZERO)
	_mancha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hilos := Radiocasete._poner(self, _mojado, _material, Vector3.UP * 0.0004)
	hilos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 4:
		_chorros.append(Vector3(randf_range(-0.28, 0.28), randf_range(0.05, 0.2), randf_range(0.2, 0.75)))
	_process(0.0)


static func _en(i: int, r: float) -> Vector3:
	var a := TAU * i / PICOS
	return Vector3(cos(a), 0, sin(a)) * r


## Hasta dónde llega la pared en esa dirección, como mucho `r`.
func _cabe(i: int, r: float, n: Vector3) -> float:
	var espacio := get_world_3d().direct_space_state
	for intento in 4:
		var p := global_transform * _en(i, r)
		var q := PhysicsRayQueryParameters3D.create(p + n * 0.05, p - n * 0.06, 1)
		if not espacio.intersect_ray(q).is_empty():
			return r
		r *= 0.6
	return 0.02


func _process(delta: float) -> void:
	_reloj += delta
	var t := _reloj
	if t > DURA + SE_VA:
		queue_free()
		return
	# Se abre de golpe, se pasa un poco y se queda
	var k := minf(t / 0.07, 1.0)
	_mancha.scale = Vector3.ONE * (0.25 + 0.75 * k + 0.16 * sin(clampf((t - 0.05) / 0.2, 0.0, 1.0) * PI))
	if t > DURA:
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material.albedo_color.a = 1.0 - (t - DURA) / SE_VA
	_mojado.clear_surfaces()
	if _corre <= 0.0:
		return
	_mojado.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_mojado.surface_set_normal(Vector3.UP)
	var baja := to_local(rastro)
	if baja.z > 0.05:
		_mojado.surface_set_color(SANGRE)
		# Dos patinazos desiguales, no un brochazo
		_tira(Vector3(-0.06, 0, 0), Vector3(baja.x - 0.05, 0, baja.z), 0.07, 0.035)
		_tira(Vector3(0.08, 0, 0), Vector3(baja.x + 0.07, 0, baja.z * 0.8), 0.045, 0.012)
	_mojado.surface_set_color(OSCURA)
	for c in _chorros:
		var largo := c.z * (1.0 - exp(-maxf(t - 0.15, 0.0) * 1.1))
		var fin := Vector3(c.x, 0, c.y + largo)
		_tira(Vector3(c.x, 0, c.y), fin, 0.022, 0.013)
		# La gota del final
		for i in 6:
			for p: float in [-1.0, i, i + 1.0]:
				_mojado.surface_add_vertex(fin + (Vector3.ZERO if p < 0.0 else Vector3(cos(TAU * p / 6.0), 0, sin(TAU * p / 6.0)) * 0.021))
	_mojado.surface_end()


func _tira(a: Vector3, b: Vector3, ancho: float, punta: float) -> void:
	var x := Vector3.RIGHT
	for v: Vector3 in [a - x * ancho, a + x * ancho, b + x * punta, a - x * ancho, b + x * punta, b - x * punta]:
		_mojado.surface_add_vertex(v)
