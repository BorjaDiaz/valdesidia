@tool
class_name ManoGallina
extends Node3D
## La gallina en primera persona: una pata en cada mano, el culo hacia el enemigo y la cara hacia el protagonista.
## En modo francotirador se la acerca al ojo y se mira por dentro de la cola.

const SITIO := Vector3(0.0, -0.262, -0.7)
const APRETAR := 0.09              ## Segundos que aprieta antes de que salga el huevo
const ACERCAR := 0.28              ## Lo que tarda en llevársela al ojo

var quedan := 0
var ojo := 0.0                     ## 0 en las manos, 1 mirando por la cola
var _punteria := false
var _cuerpo: Node3D
var _gallina: Node3D
var _cabeza: Node3D
var _alas: Array[Node3D] = []
var _culo: Node3D
var _cola: Node3D
var _anteojo: Node3D
var _curiosa: Node3D               ## La cabeza que se asoma por dentro de la mira
var _t := -1.0
var _susto := 0.0
var _reloj := 0.0


func construir(guante: Material, ribete: Material, manga: Material) -> void:
	var m: Array[Material] = []
	for uno: Material in [guante, ribete, manga]:
		var copia := uno.duplicate() as Material
		copia.set("use_z_clip_scale", false)
		m.append(copia)
	_cuerpo = Node3D.new()
	add_child(_cuerpo)
	_gallina = Gallina.dibujar(false)
	_cuerpo.add_child(_gallina)
	_cabeza = _gallina.get_node("Cabeza")
	_culo = _gallina.get_node("Culo")
	_cola = _gallina.get_node("Cola")
	_alas = [_gallina.get_node("AlaI"), _gallina.get_node("AlaD")]
	for lado: float in [-1.0, 1.0]:
		var mano := Vector3(0.262 * lado, 0.012, 0.09)
		var cadera := Vector3(0.085 * lado, -0.05, 0.02)
		var eje := (mano - cadera).normalized()
		_bulto_pata(cadera)
		Gallina._pata(_cuerpo, cadera, mano + eje * 0.05 + Vector3(0, 0.04, -0.01), Vector3(0.35 * lado, 0.9, -0.1).normalized(), Vector3.BACK)
		_bola(m[0], Vector3(0.056, 0.062, 0.066), mano)
		_bola(m[0], Vector3(0.036, 0.026, 0.026), mano + Vector3(-0.03 * lado, 0.045, 0.0))
		var hacia := Vector3(0.4 * lado, -0.8, 0.55).normalized()
		_brazo(m[1], 0.054, 0.058, 0.05, mano + hacia * 0.07, hacia)
		_brazo(m[2], 0.064, 0.09, 0.5, mano + hacia * 0.33, hacia)
	_construir_anteojo()
	animar(0.0)


func _bulto_pata(cadera: Vector3) -> void:
	Gallina._bulto(_cuerpo, Desatascador._color(Gallina.PARDO.darkened(0.08)), Vector3(0.05, 0.05, 0.06), cadera)


func _bola(m: Material, semi: Vector3, donde: Vector3) -> void:
	Gallina._bulto(_cuerpo, m, semi, donde)


func _brazo(m: Material, delante: float, detras: float, largo: float, donde: Vector3, hacia: Vector3) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = delante
	c.top_radius = detras
	c.height = largo
	c.radial_segments = 10
	Radiocasete._poner(_cuerpo, c, m, donde).quaternion = Quaternion(Vector3.UP, hacia)


## La cola vista por dentro: tres coronas de plumas alrededor del ojo, de fuera adentro.
func _construir_anteojo() -> void:
	_anteojo = Node3D.new()
	add_child(_anteojo)
	for corona in 3:
		var cuantas: int = [16, 18, 20][corona]
		for i in cuantas:
			var a := TAU * (i + 0.5 * (corona % 2)) / cuantas
			var tono := Gallina.COLA.lightened([0.0, 0.07, 0.16][corona] + 0.05 * (i % 2))
			var p := Gallina.pluma(0.46, [0.09, 0.064, 0.044][corona], tono, Gallina.PUNTA.darkened([0.35, 0.2, 0.0][corona]))
			# Las puntas miran al centro
			var fuera := Vector3(cos(a), sin(a), 0)
			var largo: float = [0.182, 0.194, 0.212][corona] + 0.012 * sin(i * 2.4)
			p.position = fuera * (largo + 0.46) + Vector3(0, 0, -0.5 - 0.03 * (2 - corona))
			p.rotation.z = a + PI / 2.0
			_anteojo.add_child(p)
	_curiosa = Gallina.cabeza()
	_curiosa.scale = Vector3.ONE * 0.95
	_anteojo.add_child(_curiosa)


## Devuelve los segundos hasta que sale el huevo.
func disparar() -> float:
	_t = 0.0
	return APRETAR


func punteria(si: bool) -> void:
	_punteria = si


func cancelar() -> void:
	_t = -1.0
	_susto = 0.0
	ojo = 0.0


func boca() -> Vector3:
	return Vector3(0, -0.12, -0.5) if ojo > 0.5 else SITIO + Vector3(0, 0.02, -0.2)


func animar(delta: float) -> void:
	_reloj += delta
	ojo = move_toward(ojo, 1.0 if _punteria else 0.0, delta / ACERCAR)
	_susto = move_toward(_susto, 0.0, delta / 0.55)
	var aprieta := 0.0
	var sale := 0.0
	if _t >= 0.0:
		_t += delta
		aprieta = clampf(_t / APRETAR, 0.0, 1.0) if _t < APRETAR else 0.0
		if _t >= APRETAR:
			if _t - delta < APRETAR:
				_susto = 1.0
			sale = maxf(1.0 - (_t - APRETAR) / 0.22, 0.0)
			if sale <= 0.0:
				_t = -1.0
	var va := smoothstep(0.0, 1.0, ojo)
	_cuerpo.visible = ojo < 0.75
	_anteojo.visible = ojo > 0.45
	var respira := sin(_reloj * 2.6)
	_cuerpo.position = SITIO + Vector3(0, 0.003 * respira, 0) + Vector3(0, 0.0, 0.055) * sale * sale - Vector3(0, 0.012, 0) * aprieta
	_cuerpo.position += Vector3(0, 0.2, 0.32) * va
	_cuerpo.rotation = Vector3(0.12 - 0.13 * sale + 0.5 * va, 0, 0)
	# Aprieta: se encoge a lo largo. Al salir, se estira de golpe
	_gallina.scale = Vector3(1.0 + 0.1 * aprieta - 0.07 * sale, 1.0 + 0.1 * aprieta - 0.05 * sale, 1.0 - 0.15 * aprieta + 0.14 * sale)
	_culo.scale = Vector3.ONE * (1.0 + 0.2 * aprieta + 0.12 * sale * sin(_t * 60.0))
	_cola.rotation.x = 0.18 * aprieta + 0.45 * sale + 0.03 * respira
	# La cabeza va encogida y, con el susto, sale disparada hacia arriba con los ojos fuera
	var s := _susto * _susto * (3.0 - 2.0 * _susto)
	_mover_cabeza(_cabeza, s, aprieta)
	# Siempre por delante del pecho, para que no asome a través del cuerpo
	_cabeza.position = Vector3(0, -0.012 + 0.047 * s, 0.215 + 0.01 * s)
	_cabeza.rotation = Vector3(-0.1 - 0.12 * s + 0.12 * aprieta, 0.22 * sin(_reloj * 0.9) * (1.0 - s), 0.12 * signf(sin(_reloj * 1.7)) * (1.0 - s))
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		var bate := _susto * (0.75 + 0.55 * sin(_reloj * 42.0))
		_alas[i].rotation = Vector3(0, -0.25 * lado * bate, lado * 1.25 * bate)
	# Por la mira: la corona late y la gallina se asoma por abajo a ver qué ha sido eso
	var tam := lerpf(1.7, 1.0, clampf((ojo - 0.45) / 0.55, 0.0, 1.0))
	_anteojo.scale = Vector3.ONE * (tam + 0.07 * aprieta * -1.0 + 0.13 * sale)
	_anteojo.scale.z = 1.0
	_anteojo.rotation.z = 0.012 * sin(_reloj * 1.1) + 0.05 * sale
	_curiosa.visible = s > 0.02
	_curiosa.position = Vector3(0.0, -0.44 + 0.2 * minf(s * 1.6, 1.0), -0.44)
	_mover_cabeza(_curiosa, s, 0.0)


func _mover_cabeza(cual: Node3D, susto: float, aprieta: float) -> void:
	var ojos := cual.get_node("Ojos") as Node3D
	# Al apretar guiña; al salir se le ponen como platos
	ojos.scale = Vector3(1.0 + 0.45 * susto, (1.0 + 0.55 * susto) * (1.0 - 0.75 * aprieta), 1.0 + 0.6 * susto)
	(cual.get_node("PicoAbajo") as Node3D).rotation.x = 0.75 * susto
	(cual.get_node("PicoArriba") as Node3D).rotation.x = -0.25 * susto
