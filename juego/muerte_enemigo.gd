class_name MuerteEnemigo
extends Node
## Muerte común a todos los enemigos: sacudida, caída de lado con un pequeño bote,
## un momento quieto en el suelo y el modelo se va borrando poco a poco.
## Al que rematan las ratas a mordiscos se lo comen (ver FestinRatas).
## A quien le queda poca vida y muere con la vaca puesta se lo traga ella (ver VacaVolando.tragar).
##
## Uso: MuerteEnemigo.desplomar(modelo).terminada.connect(queue_free)
## Vale para cualquier modelo con la misma estructura (nodos "Raiz" y "Sombra" y el
## estado "hit" en animate()). No cambia el modelo: solo mueve y transparenta esta copia.

signal terminada

const SACUDIDA := 0.1
const CAIDA := 0.36                ## Segundos en llegar al suelo
const BOTE := 0.22
const QUIETO := 0.55               ## Tiempo tumbado antes de empezar a borrarse
const DESAPARECE := 1.4

var _modelo: Node3D
var _raiz: Node3D
var _sombra: MeshInstance3D
var _materiales: Array[BaseMaterial3D] = []
var _reloj := 0.0
var _lado := 1.0                   ## Hacia qué costado cae
var _grueso := 0.0                 ## Medio ancho del tronco: a esa altura queda tumbado
var _se_borra := true
var _centro := 0.0                 ## Altura del tronco cuando está de pie


static func desplomar(modelo: Node3D) -> MuerteEnemigo:
	var m := MuerteEnemigo.new()
	m._modelo = modelo
	m._raiz = modelo.get_node("Raiz")
	m._sombra = modelo.get_node_or_null("Sombra")
	m._lado = 1.0 if randf() < 0.5 else -1.0
	modelo.set("auto_animar", false)
	modelo.add_child(m)
	var vaca := VacaVolando.puesta_en(modelo)
	if vaca:
		m.set_process(false)       # de esta muerte se encarga la vaca
		vaca.tragar(modelo, m)
	else:
		m._medir()
		m._se_borra = not FestinRatas.empezar(modelo, m)
	return m


func _medir() -> void:
	# El tronco es la pieza más voluminosa: vale para pavos y para personas
	var al_modelo := _raiz.global_transform.affine_inverse()
	var mayor := 0.0
	for malla: MeshInstance3D in _raiz.find_children("*", "MeshInstance3D", true, false):
		if malla.is_in_group("clavados"):
			continue                # lo que lleve encima no cuenta
		var caja := (al_modelo * malla.global_transform) * malla.get_aabb()
		if caja.get_volume() > mayor and malla.name != &"Abanico":
			mayor = caja.get_volume()
			_grueso = caja.size.x / 2.0
			_centro = caja.get_center().y


func _process(delta: float) -> void:
	_reloj += delta
	var t := _reloj
	# Se queda con las alas o los brazos abiertos y los va soltando ya en el suelo
	var pose := 0.05 * minf(t / SACUDIDA, 1.0) + 0.3 * smoothstep(SACUDIDA + CAIDA, SACUDIDA + CAIDA + 0.7, t)
	_modelo.call("animate", pose, "hit")
	var giro := 0.0
	var aplasta := 0.0
	var c := (t - SACUDIDA) / CAIDA
	if c < 0.0:
		giro = -0.12 * sin(t / SACUDIDA * PI)               # se resiste un instante
	elif c < 1.0:
		giro = PI / 2.0 * c * c
	else:
		var b := clampf((c - 1.0) * CAIDA / BOTE, 0.0, 1.0)
		giro = PI / 2.0 - 0.16 * sin(b * PI) * (1.0 - b * 0.4)
		aplasta = 0.14 * (1.0 - b) * sin(minf(b * 4.0, 1.0) * PI)
	# Cae de costado, con el pecho un poco hacia arriba, y se apoya en el tronco
	var s := sin(maxf(giro, 0.0))
	_raiz.rotation = Vector3(0.3 * s, 0.0, giro * _lado)
	_raiz.position = Vector3(_centro * 0.5 * _lado * s, _grueso * s * (1.0 - aplasta), 0.0)
	_raiz.scale *= Vector3(1.0 - aplasta, 1.0 + aplasta * 0.5, 1.0 + aplasta * 0.5)
	if _sombra:
		_sombra.position.x = -_centro * 0.5 * _lado * s
		_sombra.scale = Vector3(1.0 + 0.35 * s, 1.0, 1.0)
	if not _se_borra:
		return                      # el cuerpo es cosa de las ratas
	var borra := clampf((t - SACUDIDA - CAIDA - QUIETO) / DESAPARECE, 0.0, 1.0)
	if borra > 0.0:
		_borrar(1.0 - borra)
	if borra >= 1.0:
		set_process(false)
		_modelo.visible = false
		terminada.emit()


func _borrar(opacidad: float) -> void:
	if _materiales.is_empty():
		_copiar_materiales()
	for m in _materiales:
		m.albedo_color.a = opacidad


## Cada enemigo se borra con copias propias: los demás no se enteran.
func _copiar_materiales() -> void:
	var hechos := {}
	var mallas: Array = _raiz.find_children("*", "MeshInstance3D", true, false)
	if _sombra:
		mallas.append(_sombra)
	for malla: MeshInstance3D in mallas:
		var original := malla.get_active_material(0) as BaseMaterial3D
		if original == null:
			continue
		if not hechos.has(original):
			var copia: BaseMaterial3D = original.duplicate()
			if malla != _sombra:
				# Sigue tapando lo que tiene detrás, para que no se vean las piezas de dentro
				copia.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				copia.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
			hechos[original] = copia
			_materiales.append(copia)
		malla.material_override = hechos[original]
