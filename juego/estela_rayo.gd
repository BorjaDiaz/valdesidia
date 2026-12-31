class_name EstelaRayo
extends MeshInstance3D
## El rayo que va dejando el arma experimental desde la boca hasta `punta`: un núcleo blanco, un
## chispazo quebrado y dos hilos enroscados. Cuando se suelta, se afina hasta desaparecer.

const DURA := 0.65
const PASO := 0.32                 ## Metros entre quiebro y quiebro

var color := Color.WHITE
var punta := Vector3.ZERO
var _boca := Vector3.ZERO
var _reloj := 0.0
var _suelta := -1.0
var _dibujo := ImmediateMesh.new()
var _capas: Array[StandardMaterial3D] = []


static func echar(padre: Node, boca: Vector3, tinte: Color) -> EstelaRayo:
	var e := EstelaRayo.new()
	e.color = tinte
	e._boca = boca
	e.punta = boca
	e.top_level = true
	padre.add_child(e)
	return e


func _ready() -> void:
	global_transform = Transform3D.IDENTITY
	mesh = _dibujo
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_to_group("clavados")
	for c: Color in [Color(color, 0.35), color, color.lightened(0.35), Color.WHITE]:
		var m := Croqueta.luz(c)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_capas.append(m)


## Ya ha dado en algo (o se ha perdido): el rayo se queda un instante y se apaga.
func soltar(donde: Vector3) -> void:
	punta = donde
	_suelta = 0.0


func _process(delta: float) -> void:
	_reloj += delta
	var queda := 1.0
	if _suelta >= 0.0:
		_suelta += delta
		queda = 1.0 - _suelta / DURA
		if queda <= 0.0:
			queue_free()
			return
	_dibujo.clear_surfaces()
	var camara := get_viewport().get_camera_3d()
	var largo := _boca.distance_to(punta)
	if camara == null or largo < 0.1:
		return
	var eje := (punta - _boca) / largo
	var x := eje.cross(Vector3.UP if absf(eje.y) < 0.95 else Vector3.RIGHT).normalized()
	var y := x.cross(eje)
	var trozos := clampi(ceili(largo / PASO), 2, 110)
	var recto := PackedVector3Array()
	var quiebro := PackedVector3Array()
	var hilos: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	for i in trozos + 1:
		var k := float(i) / trozos
		var p := _boca + eje * largo * k
		var abre := minf(minf(k, 1.0 - k) * largo * 1.6, 1.0)      # en las puntas se juntan
		recto.append(p)
		quiebro.append(p + (x * randf_range(-0.13, 0.13) + y * randf_range(-0.13, 0.13)) * abre)
		for h in 2:
			var a := largo * k * 4.5 - _reloj * 26.0 + PI * h
			hilos[h].append(p + (x * cos(a) + y * sin(a)) * (0.11 + 0.16 * (1.0 - queda)) * abre)
	_tira(recto, 0.1 * queda, _capas[0], camara.global_position)
	for h in 2:
		_tira(hilos[h], 0.017 * queda, _capas[1], camara.global_position)
	_tira(quiebro, 0.022 * queda, _capas[2], camara.global_position)
	_tira(recto, 0.028 * queda, _capas[3], camara.global_position)


## Cinta siempre de cara a la cámara.
func _tira(puntos: PackedVector3Array, grueso: float, m: Material, ojo: Vector3) -> void:
	_dibujo.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, m)
	for i in puntos.size():
		var va := puntos[mini(i + 1, puntos.size() - 1)] - puntos[maxi(i - 1, 0)]
		var lado := va.cross(ojo - puntos[i]).normalized() * grueso
		_dibujo.surface_add_vertex(puntos[i] + lado)
		_dibujo.surface_add_vertex(puntos[i] - lado)
	_dibujo.surface_end()
