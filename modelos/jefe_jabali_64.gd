@tool
class_name JefeJabali64
extends Jabali64
## Colmillo I, rey de los jabalíes: el jabalí raso en gigante, con corona de bellotas.
##
## Puntos débiles: el hocico, que se le enciende cuando embiste, y lo que le cuelga detrás.
## Estados nuevos: dolor_hocico y dolor_huevos.

const TALLA := 4.0                 ## Casi cinco metros hasta la corona
const ALZA := 0.17                 ## Lo que sube la grupa respecto al jabalí raso
const ERGUIDO := 0.3               ## Y lo que se endereza el lomo
const HUEVOS := 0.78               ## Tamaño de lo que le cuelga
const ORO := Color("e6b431")
const PIEL := Color("bd7f6c")
const HINCHADO := Color("ff5a48")

var _huevos: Node3D
var _huevo_i: Node3D
var _huevo_d: Node3D
var _punta: Node3D                 ## El morro, aparte para que se hinche


func _crear_materiales() -> void:
	super()
	_mat["oro"] = _material(_tex_grano(ORO, 0.06, 8))
	_mat["terciopelo"] = _material(_tex_grano(Color("9c2430"), 0.08, 8))
	_mat["bellota"] = _material(_tex_grano(Color("a8662c"), 0.08, 8))
	_mat["piel"] = _material(_tex_piel())
	_mat["cara_dolor"] = _material(_tex_cara_dolor())
	_mat.cara_dolor.texture_repeat = false
	_mat["punta"] = _material(_tex_grano(Color("dd8f86"), 0.05, 8))


func construir() -> void:
	super()
	# Patas traseras más largas, para que no vaya con el culo caído
	_pierna_i.free()
	_pierna_d.free()
	_pierna_i = _extremidad(_raiz, "PiernaIzquierda", Vector3(-0.19, CADERA + ALZA, 0.02), 0.125, CADERA + ALZA)
	_pierna_d = _extremidad(_raiz, "PiernaDerecha", Vector3(0.19, CADERA + ALZA, 0.02), 0.125, CADERA + ALZA)
	_cuerpo.position.y = CADERA + ALZA
	# Cuelgan altos y hacia atrás, justo debajo del rabo, como en los verracos de verdad
	_huevos = _pivote(_raiz, "Huevos", Vector3(0, CADERA + ALZA + 0.12, 0.145))
	_huevo_i = _huevo("HuevoIzquierdo", -1.0, 1.0)
	_huevo_d = _huevo("HuevoDerecho", 1.0, 0.93)
	animate(desfase, estado)


func _huevo(nombre: String, lado: float, tam: float) -> Node3D:
	var p := _pivote(_huevos, nombre, Vector3(0.05 * lado, 0, 0))
	_malla(p, "Bolsa", _mat.piel, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0, -0.41 * tam), Vector2(0.09 * tam, -0.39 * tam), Vector2(0.155 * tam, -0.31 * tam), Vector2(0.172 * tam, -0.21 * tam),
				Vector2(0.14 * tam, -0.09 * tam), Vector2(0.085, 0.01), Vector2(0.07, 0.07), Vector2(0, 0.1)], 11, 1.0,
				Transform3D(Basis.from_euler(Vector3(-0.22, 0, 0.36 * lado)), Vector3.ZERO)))
	return p


func _crear_cabeza() -> void:
	super()
	_punta = _pivote(_cabeza, "Punta", HOCICO + Vector3(0, 0, -0.22))
	for parte: Node in _cabeza.get_children():
		var n := String(parte.name)
		if n.begins_with("Casco") or n.begins_with("Rabito"):
			parte.free()
		elif n.begins_with("Morro"):
			parte.reparent(_punta, false)
			(parte as Node3D).position -= _punta.position
			(parte as MeshInstance3D).material_override = _mat.punta
		elif n.begins_with("Colmillos"):
			(parte as Node3D).scale = Vector3.ONE * 1.45
			(parte as Node3D).position = -(HOCICO + Vector3(0, -0.05, -0.1)) * 0.45
	_malla(_punta, "Narices", _mat.negro, func(st: SurfaceTool) -> void:
		for lado: float in [-1.0, 1.0]:
			_torno(st, _esfera(0.032, 0.048, 4), 6, 0.35, Transform3D(Basis(), Vector3(0.054 * lado, 0.012, -0.071))))
	_malla(_cabeza, "Corona", _mat.oro, func(st: SurfaceTool) -> void:
		var t := Transform3D(Basis.from_euler(Vector3(0.12, 0, 0.1)), Vector3(0, 0.37, 0.03))
		_torno(st, [Vector2(0.235, 0.0), Vector2(0.262, 0.0), Vector2(0.262, 0.035), Vector2(0.25, 0.04), Vector2(0.262, 0.125), Vector2(0.24, 0.125), Vector2(0.23, 0.0)], 14, 1.0, t)
		for k in 7:
			var a := TAU * k / 7.0
			_torno(st, [Vector2(0.075, 0), Vector2(0.018, 0.13)], 4, 0.35, t * Transform3D(Basis(Vector3.UP, a), Basis(Vector3.UP, a) * Vector3(0, 0.115, -0.25))))
	_malla(_cabeza, "Forro", _mat.terciopelo, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.235, 0.05), Vector2(0.2, 0.14), Vector2(0.1, 0.18), Vector2(0, 0.19)], 10, 1.0,
				Transform3D(Basis.from_euler(Vector3(0.12, 0, 0.1)), Vector3(0, 0.37, 0.03))))
	for capa: Array in [["bellota", -0.01, [Vector2(0, -0.045), Vector2(0.034, -0.02), Vector2(0.036, 0.02), Vector2(0.012, 0.055), Vector2(0, 0.065)]],
			["casco", -0.02, [Vector2(0, -0.03), Vector2(0.044, -0.022), Vector2(0.046, 0.01), Vector2(0.036, 0.014)]]]:
		_malla(_cabeza, "Bellotas", _mat[capa[0]], func(st: SurfaceTool) -> void:
			for k in 7:
				var a := TAU * k / 7.0
				_torno(st, capa[2], 7, 1.0, Transform3D(Basis.from_euler(Vector3(0.12, 0, 0.1)), Vector3(0, 0.37, 0.03)) * Transform3D(Basis(), Basis(Vector3.UP, a) * Vector3(0, 0.275 + capa[1], -0.25))))


func animate(time: float, state: String) -> void:
	if _huevos == null:
		super(time, "idle")
		return
	var vaiven := Vector3(0.05 * sin(time * 2.2), 0, 0.07 * sin(time * 1.7))
	var separa := 0.03 * sin(time * 2.2)
	var bulto := 1.0
	var rojo_huevos := 0.0
	var rojo_morro := 0.0
	var morro := 1.0
	var dolor := state.begins_with("dolor")
	match state:
		"walk":
			super(time * 0.62, "walk")        # pesa: pasos más lentos
			vaiven = Vector3(0.16 * sin(time * 12.4 - 0.9), 0, 0.42 * sin(time * 6.2 - 0.8))
		"embestir":
			super(time * 0.72, "embestir")
			vaiven = Vector3(0.5 + 0.55 * sin(time * 15.1 - 1.2), 0, 0.12 * sin(time * 7.5))
			separa = 0.16 * absf(sin(time * 7.5))
			rojo_morro = 0.55 + 0.45 * sin(time * 16.0)
			morro = 1.16 + 0.1 * sin(time * 16.0)
		"escarbar":
			super(time, "escarbar")
			vaiven = Vector3(0.12 * sin(time * 20.0), 0, 0.25 * sin(time * 10.5))
			rojo_morro = smoothstep(0.0, 0.6, time)
			morro = 1.0 + 0.16 * rojo_morro
		"dolor_hocico":
			super(time, "mareado")
			rojo_morro = 1.0
			morro = 1.0 + 0.5 * smoothstep(0.0, 0.12, time) * (1.0 + 0.12 * sin(time * 13.0))
			vaiven = Vector3(-0.7 * smoothstep(0.1, 0.35, time), 0, 0.1 * sin(time * 4.6))
		"dolor_huevos":
			_encogerse(time)
			rojo_huevos = 1.0
			bulto = 1.0 + 0.38 * smoothstep(0.0, 0.12, time) * (1.0 + 0.1 * sin(time * 13.0))
			vaiven = Vector3(0.9 * exp(-time * 2.4) * cos(time * 15.0), 0, 0.25 * sin(time * 17.0) * exp(-time * 1.2))
			separa = 0.3 * exp(-time * 2.0)
		_:
			super(time, state)
	if state == "dolor_hocico":
		_raiz.position.y -= ALZA * smoothstep(0.1, 0.35, time)       # sentado, la grupa toca el suelo
	else:
		_cuerpo.rotation.x -= ERGUIDO
		_cabeza.rotation.x += ERGUIDO
		_brazo_i.rotation.x += ERGUIDO
		_brazo_d.rotation.x += ERGUIDO
	_huevos.rotation = vaiven
	_huevos.scale = Vector3.ONE * bulto * HUEVOS
	_huevo_i.rotation.z = -separa
	_huevo_d.rotation.z = separa
	_punta.scale = Vector3.ONE * morro
	(_mat.piel as StandardMaterial3D).albedo_color = Color.WHITE.lerp(HINCHADO, rojo_huevos)
	(_mat.punta as StandardMaterial3D).albedo_color = Color.WHITE.lerp(HINCHADO, clampf(rojo_morro, 0.0, 1.0))
	for c in _cabeza.get_children():
		if String(c.name).begins_with("Craneo"):
			(c as MeshInstance3D).material_override = _mat.cara_dolor if dolor else _mat.cara


## Brinca, junta las patas de atrás y se queda tiritando con el morro al cielo.
func _encogerse(time: float) -> void:
	super.animate(0.0, "idle")
	var k := smoothstep(0.0, 0.14, time)
	var salto := sin(clampf(time / 0.55, 0.0, 1.0) * PI)
	var tirita := sin(time * 46.0) * exp(-time * 0.5)
	_raiz.position = Vector3(0.012 * tirita, 0.42 * salto, 0.3)
	_cuerpo.rotation = Vector3(-TUMBADO - 0.14 * k + 0.45 * salto, 0, 0.03 * tirita)
	_cabeza.rotation = Vector3(1.12 + 0.75 * k, 0, 0.06 * tirita)
	_brazo_i.rotation = Vector3(TUMBADO + 0.14 * k - 0.7 * salto, 0, -0.06 - 0.35 * k)
	_brazo_d.rotation = Vector3(TUMBADO + 0.14 * k - 0.7 * salto, 0, 0.06 + 0.35 * k)
	_pierna_i.rotation = Vector3(-0.5 * salto, 0, 0.42 * k)
	_pierna_d.rotation = Vector3(-0.5 * salto, 0, -0.42 * k)
	_cola.rotation = Vector3(2.9, 0, 0.4 * tirita)


## Piel basta, rosada y con manchas oscuras.
func _tex_piel() -> ImageTexture:
	var n := RES * 2
	var img := _img_grano(PIEL, 0.1, 4, n)
	for i in 70:
		var c := Vector2(_azar.randi_range(3, n - 4), _azar.randi_range(3, n - 4))
		_ovalo(img, c, Vector2(_azar.randf_range(1.0, 3.2), _azar.randf_range(1.0, 2.6)), _tono(PIEL, _azar.randf_range(-0.42, -0.16)))
	return _textura(img)


## La cara con los ojos apretados: > <
func _tex_cara_dolor() -> ImageTexture:
	var n := RES * 2
	var img := _img_grano(PELO, 0.05, 4, n)
	for i in 200:
		var x := _azar.randi_range(0, n - 3)
		var y := _azar.randi_range(0, n - 10)
		img.fill_rect(Rect2i(x, y, 2, _azar.randi_range(5, 10)), _tono(img.get_pixel(x, y), _azar.randf_range(-0.22, 0.12)))
	var c := n / 2
	for lado: int in [-1, 1]:
		_ovalo(img, Vector2(c - 0.5 + lado * 10.5, 47), Vector2(9.4, 11.0), _tono(PELO, 0.16))
		for i in 13:
			for s: int in [-1, 1]:
				img.fill_rect(Rect2i(c + lado * (4 + i) - (2 if lado < 0 else 0), 46 + s * int(i * 0.72), 3, 4), Color("17110d"))
	return _textura(img, 1)
