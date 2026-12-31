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
const LARGO := 1.32                ## Lo que se estira el tronco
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
	_mat["cara_dolor"] = _material(_tex_cara_jefe(true))
	_mat.cara_dolor.texture_repeat = false
	_mat.cuerpo = _material(_tex_pelaje())
	_mat.cara = _material(_tex_cara_jefe(false))
	_mat.cara.texture_repeat = false
	_mat["punta"] = _material(_tex_grano(Color("dd8f86"), 0.05, 8))


func construir() -> void:
	super()
	_quitar(_cuerpo, ["Tronco", "Crin"])
	_quitar(_cola, ["Rabo", "Borla"])
	_sombra.position.y = 0.004         # a esta escala, la del raso le pisa las pezuñas
	# --- Tronco: cruz alta, tripa y grupa redonda ---
	_malla(_cuerpo, "Tronco", _mat.cuerpo, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0, -0.13), Vector2(0.11, -0.118), Vector2(0.21, -0.075), Vector2(0.3, 0.01), Vector2(0.355, 0.12), Vector2(0.385, 0.25),
				Vector2(0.392, 0.38), Vector2(0.36, 0.5), Vector2(0.29, 0.6), Vector2(0.17, 0.67), Vector2(0, 0.7)].map(func(v: Vector2) -> Vector2: return Vector2(v.x, v.y * LARGO)), 16, 0.95))
	# --- Crin en dos hileras, que se acaba antes de la corona ---
	_malla(_cuerpo, "Crin", _mat.crin, func(st: SurfaceTool) -> void:
		for k in 11:
			var a := (0.05 + 0.0375 * k) * LARGO
			var z := 0.95 * _ancho_tronco(a / LARGO) - 0.03
			for lado: float in [-1.0, 1.0]:
				_torno(st, [Vector2(0.055, -0.04), Vector2(0.045, 0.05), Vector2(0, 0.13 + 0.02 * sin(k * 2.1) + 0.05 * sin(PI * k / 10.0))], 5, 1.3,
						Transform3D(Basis.from_euler(Vector3(0.95, 0, -0.28 * lado)), Vector3(0.035 * lado, a + 0.02 * lado, z))))
	# --- Rabo de sacacorchos, corto ---
	_malla(_cola, "Rabo", _mat.pelo, func(st: SurfaceTool) -> void:
		var pts: Array[Vector3] = [Vector3(0, -0.04, 0)]
		var gordo: Array[float] = [0.036]
		for k in 11:
			var a := k * 0.85
			pts.append(Vector3(sin(a) * 0.045, 0.04 + 0.016 * k, 0.045 - cos(a) * 0.045))
			gordo.append(0.032 - 0.0014 * k)
		_tubo(st, pts, gordo, 6))
	_malla(_cola, "Borla", _mat.crin, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.012, -0.01), Vector2(0.042, 0.04), Vector2(0.03, 0.08), Vector2(0, 0.13)], 6, 1.0, Transform3D(Basis.from_euler(Vector3(0.3, 0, -0.5)), Vector3(0.03, 0.2, 0.07))))
	# --- Patas: las de atrás más largas, para que no vaya con el culo caído ---
	for vieja: Node3D in [_brazo_i, _brazo_d, _pierna_i, _pierna_d]:
		vieja.free()
	_brazo_i = _pata_jefe(_cuerpo, "BrazoIzquierdo", Vector3(-0.35, 0.5 * LARGO, -0.02), 0.1, 0.48, 1.35)
	_brazo_d = _pata_jefe(_cuerpo, "BrazoDerecho", Vector3(0.35, 0.5 * LARGO, -0.02), 0.1, 0.48, 1.35)
	_pierna_i = _pata_jefe(_raiz, "PiernaIzquierda", Vector3(-0.2, CADERA + ALZA, 0.0), 0.11, CADERA + ALZA, 1.6)
	_pierna_d = _pata_jefe(_raiz, "PiernaDerecha", Vector3(0.2, CADERA + ALZA, 0.0), 0.11, CADERA + ALZA, 1.6)
	_malla(_brazo_i, "Brazalete", _mat.brazalete, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.1, -0.27), Vector2(0.121, -0.268), Vector2(0.13, -0.14), Vector2(0.1, -0.138)], 10, 1.0,
				Transform3D(Basis.from_euler(Vector3(0, PI / 2.0, 0)), Vector3.ZERO), 2.0))
	_cuerpo.position.y = CADERA + ALZA
	_cabeza.position.y = 0.7 * LARGO - 0.15
	# Cuelgan altos y hacia atrás, justo debajo del rabo, como en los verracos de verdad
	_huevos = _pivote(_raiz, "Huevos", Vector3(0, CADERA + ALZA + 0.12, 0.145))
	_huevo_i = _huevo("HuevoIzquierdo", -1.0, 1.0)
	_huevo_d = _huevo("HuevoDerecho", 1.0, 0.93)
	animate(desfase, estado)


func _quitar(padre: Node, nombres: Array) -> void:
	for parte: Node in padre.get_children():
		for n: String in nombres:
			if String(parte.name).begins_with(n):
				parte.free()
				break


## Radio del tronco a esa altura, para apoyar cosas encima.
func _ancho_tronco(y: float) -> float:
	const PERFIL := [[-0.13, 0.0], [-0.118, 0.11], [-0.075, 0.21], [0.01, 0.3], [0.12, 0.355], [0.25, 0.385], [0.38, 0.392], [0.5, 0.36], [0.6, 0.29]]
	for i in PERFIL.size() - 1:
		if y <= PERFIL[i + 1][0]:
			return remap(y, PERFIL[i][0], PERFIL[i + 1][0], PERFIL[i][1], PERFIL[i + 1][1])
	return 0.2


## Pata con muslo, caña y calcetín de cerdas que tapa la junta con la pezuña partida.
func _pata_jefe(padre: Node3D, nombre: String, donde: Vector3, radio: float, largo: float, muslo: float) -> Node3D:
	var p := _pivote(padre, nombre, donde)
	_malla(p, "Pata", _mat.pelo, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(radio * 0.8, 0.07 - largo), Vector2(radio * 0.82, -largo * 0.62), Vector2(radio * 1.02, -largo * 0.42), Vector2(radio * muslo * 0.92, -largo * 0.2),
				Vector2(radio * muslo, 0.0), Vector2(radio * muslo * 0.8, 0.1), Vector2(radio * muslo * 0.4, 0.155), Vector2(0, 0.17)], 10))
	_malla(p, "Calcetin", _mat.crin, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(radio * 0.7, 0.07 - largo), Vector2(radio * 1.12, 0.085 - largo), Vector2(radio * 1.06, 0.12 - largo), Vector2(radio * 0.78, 0.165 - largo)], 10, 1.08,
				Transform3D(Basis(), Vector3(0, 0, -radio * 0.08))))
	_malla(p, "Pezuna", _mat.negro, func(st: SurfaceTool) -> void:
		for lado: float in [-1.0, 1.0]:
			_torno(st, [Vector2(0, 0), Vector2(radio * 0.62, 0), Vector2(radio * 0.5, 0.1), Vector2(0, 0.11)], 8, 1.6,
					Transform3D(Basis.from_euler(Vector3(0, -0.12 * lado, 0)), Vector3(radio * 0.5 * lado, -largo, -radio * 0.28))))
	return p


## Tubo que sigue una línea de puntos, cada uno con su radio: colmillos y rabo salen de una pieza.
func _tubo(st: SurfaceTool, pts: Array[Vector3], radios: Array[float], lados: int) -> void:
	var anillos: Array = []
	var x := Vector3.ZERO
	for i in pts.size():
		var va := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if x == Vector3.ZERO:
			x = va.cross(Vector3.UP if absf(va.y) < 0.9 else Vector3.RIGHT).normalized()
		x = (x - va * x.dot(va)).normalized()
		var y := va.cross(x)
		var anillo: Array = []
		for k in lados + 1:
			var a := TAU * k / lados
			var n := x * cos(a) + y * sin(a)
			anillo.append([pts[i] + n * radios[i], n, Vector2(float(k) / lados, float(i) / (pts.size() - 1))])
		anillos.append(anillo)
	for i in anillos.size() - 1:
		for k in lados:
			for tri: Array in [[anillos[i][k], anillos[i + 1][k], anillos[i + 1][k + 1]], [anillos[i][k], anillos[i + 1][k + 1], anillos[i][k + 1]]]:
				var cruz: Vector3 = (tri[1][0] - tri[0][0]).cross(tri[2][0] - tri[0][0])
				if cruz.length_squared() < 1e-12:
					continue
				var orden := [0, 1, 2] if cruz.dot(tri[0][1] + tri[1][1] + tri[2][1]) < 0.0 else [0, 2, 1]
				for o: int in orden:
					st.set_normal(tri[o][1])
					st.set_uv(tri[o][2])
					st.add_vertex(tri[o][0])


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
	_quitar(_cabeza, ["Casco", "Rabito", "Hocico", "Colmillos", "Agujeros"])
	var al_frente := Basis(Quaternion(Vector3.UP, Vector3.FORWARD))
	_malla(_cabeza, "Hocico", _mat.pelo, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0, -0.2), Vector2(0.14, -0.17), Vector2(0.195, -0.06), Vector2(0.18, 0.04), Vector2(0.148, 0.14), Vector2(0.128, 0.235)], 12, 0.88, Transform3D(al_frente, HOCICO)))
	# Mandíbula y boca torcida hacia abajo
	_malla(_cabeza, "Mandibula", _mat.pelo, func(st: SurfaceTool) -> void:
		_torno(st, _esfera(0.12, 0.055, 6), 10, 1.35, Transform3D(Basis.from_euler(Vector3(0.12, 0, 0)), HOCICO + Vector3(0, -0.145, -0.045))))
	_malla(_cabeza, "Boca", _mat.negro, func(st: SurfaceTool) -> void:
		_torno(st, _esfera(0.123, 0.018, 4), 10, 1.3, Transform3D(Basis.from_euler(Vector3(0.12, 0, 0)), HOCICO + Vector3(0, -0.118, -0.055))))
	_malla(_cabeza, "Colmillos", _mat.marfil, func(st: SurfaceTool) -> void:
		for lado: float in [-1.0, 1.0]:
			var pts: Array[Vector3] = []
			for c: Vector3 in [Vector3(0.06, -0.09, -0.09), Vector3(0.14, -0.105, -0.13), Vector3(0.21, -0.075, -0.165), Vector3(0.252, -0.01, -0.185), Vector3(0.262, 0.07, -0.185), Vector3(0.245, 0.145, -0.165), Vector3(0.215, 0.205, -0.13)]:
				pts.append(HOCICO + Vector3(c.x * lado, c.y, c.z))
			var gordo: Array[float] = [0.04, 0.046, 0.045, 0.04, 0.032, 0.019, 0.0]
			_tubo(st, pts, gordo, 8))
	for parte: Node in _cabeza.get_children():
		var n := String(parte.name)
		if n.begins_with("Morro"):
			parte.reparent(_punta, false)
			(parte as Node3D).position -= _punta.position
			(parte as MeshInstance3D).material_override = _mat.punta
	_malla(_punta, "Narices", _mat.negro, func(st: SurfaceTool) -> void:
		for lado: float in [-1.0, 1.0]:
			_torno(st, _esfera(0.032, 0.048, 4), 6, 0.35, Transform3D(Basis(), Vector3(0.054 * lado, 0.012, -0.071))))
	_malla(_cabeza, "Corona", _mat.oro, func(st: SurfaceTool) -> void:
		var t := Transform3D(Basis.from_euler(Vector3(0.07, 0, 0.06)), Vector3(0, 0.335, 0.022))
		_torno(st, [Vector2(0.24, 0.0), Vector2(0.285, 0.0), Vector2(0.285, 0.035), Vector2(0.27, 0.042), Vector2(0.276, 0.13), Vector2(0.25, 0.13), Vector2(0.245, 0.0)], 14, 1.0, t)
		for k in 7:
			var a := TAU * k / 7.0
			_torno(st, [Vector2(0.09, -0.02), Vector2(0.022, 0.14)], 4, 0.38, t * Transform3D(Basis(Vector3.UP, a), Basis(Vector3.UP, a) * Vector3(0, 0.115, -0.255))))
	_malla(_cabeza, "Forro", _mat.terciopelo, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.235, 0.05), Vector2(0.2, 0.14), Vector2(0.1, 0.18), Vector2(0, 0.19)], 10, 1.0,
				Transform3D(Basis.from_euler(Vector3(0.07, 0, 0.06)), Vector3(0, 0.335, 0.022))))
	for capa: Array in [["bellota", -0.01, [Vector2(0, -0.045), Vector2(0.034, -0.02), Vector2(0.036, 0.02), Vector2(0.012, 0.055), Vector2(0, 0.065)]],
			["casco", -0.02, [Vector2(0, -0.03), Vector2(0.044, -0.022), Vector2(0.046, 0.01), Vector2(0.036, 0.014)]]]:
		_malla(_cabeza, "Bellotas", _mat[capa[0]], func(st: SurfaceTool) -> void:
			for k in 7:
				var a := TAU * k / 7.0
				_torno(st, capa[2], 7, 1.0, Transform3D(Basis.from_euler(Vector3(0.07, 0, 0.06)), Vector3(0, 0.335, 0.022)) * Transform3D(Basis(), Basis(Vector3.UP, a) * Vector3(0, 0.275 + capa[1], -0.255))))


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
			morro = 1.0 + 0.36 * smoothstep(0.0, 0.12, time) * (1.0 + 0.12 * sin(time * 13.0))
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
	_cuerpo.rotation.x -= ERGUIDO
	_cabeza.rotation.x += ERGUIDO
	_brazo_i.rotation.x += ERGUIDO
	_brazo_d.rotation.x += ERGUIDO
	_raiz.position.z += 0.35 * (LARGO - 1.0)       # para que siga centrado sobre su sombra
	_sombra.scale.z *= 1.22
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


## Pelaje de cuerpo entero: lomo oscuro, tripa clara y cerdas que siguen el cuerpo.
func _tex_pelaje() -> ImageTexture:
	var n := RES * 4
	var img := _img_grano(PELO, 0.05, 6, n)
	for y in n:
		for x in n:
			var u := absf(x / float(n) - 0.5) * 2.0           # 0 en la tripa y 1 en el lomo
			var borde := 0.2 + 0.05 * sin(y * 0.21) + 0.03 * sin(y * 0.53 + 1.0)
			var c := img.get_pixel(x, y)
			c = c.lerp(TRIPA, 0.85 * (1.0 - smoothstep(borde - 0.05, borde + 0.05, u)))
			img.set_pixel(x, y, c.lerp(CRIN, 0.55 * smoothstep(0.72, 1.0, u)))
	for i in 1500:
		var x := _azar.randi_range(0, n - 3)
		var y := _azar.randi_range(0, n - 20)
		img.fill_rect(Rect2i(x, y, 2, _azar.randi_range(8, 18)), _tono(img.get_pixel(x, y), _azar.randf_range(-0.24, 0.15)))
	return _textura(img)


## La cara al doble de detalle, con la cicatriz que le cruza un ojo. Con `dolor`, los ojos apretados: > <
func _tex_cara_jefe(dolor: bool) -> ImageTexture:
	var n := RES * 4
	var img := _img_grano(PELO, 0.05, 6, n)
	for i in 650:
		var x := _azar.randi_range(0, n - 3)
		var y := _azar.randi_range(0, n - 18)
		img.fill_rect(Rect2i(x, y, 3, _azar.randi_range(8, 17)), _tono(img.get_pixel(x, y), _azar.randf_range(-0.22, 0.12)))
	var c := n / 2
	var negro := Color("17110d")
	for lado: int in [-1, 1]:
		var ojo := Vector2(c - 0.5 + lado * 21, 94)
		if dolor:
			_ovalo(img, ojo, Vector2(19, 22), _tono(PELO, 0.16))
			for i in 27:
				for s: int in [-1, 1]:
					img.fill_rect(Rect2i(c + lado * (8 + i) - (5 if lado < 0 else 0), 92 + s * int(i * 0.72), 5, 7), negro)
		else:
			_ovalo(img, ojo, Vector2(20.5, 27.5), _tono(PELO, -0.45))
			_ovalo(img, ojo, Vector2(18.8, 26), Color("f7f3e6") if lado > 0 else Color("d9dccb"))
			# El ojo de la cicatriz se le quedó velado
			_ovalo(img, Vector2(c - 0.5 + lado * 15, 100), Vector2(5.6, 9.4), Color("120d0a") if lado > 0 else Color("9fa89c"))
			if lado > 0:
				_ovalo(img, Vector2(c + 13, 96), Vector2(1.8, 2.6), Color.WHITE)
			for i in 50:
				var x := c + lado * i - (1 if lado < 0 else 0)
				img.fill_rect(Rect2i(x, 74 - int(i * 0.7), 1, 20), negro)
	# Cicatriz: de la frente a la mejilla, con sus puntos mal dados
	for y in range(40, 150):
		var k := (y - 40) / 110.0
		var x := c - 20 - int(k * 26.0 + 2.5 * sin(k * 9.0))
		var gordo := int(1.0 + 4.0 * sin(PI * k))
		img.fill_rect(Rect2i(x - gordo - 1, y, gordo * 2 + 3, 1), Color("7d3a34"))
		img.fill_rect(Rect2i(x - gordo + 1, y, maxi(gordo * 2 - 1, 1), 1), Color("e79a8c"))
	for k: float in [0.12, 0.27, 0.72, 0.87]:
		var y := 40 + int(k * 110.0)
		var x := c - 20 - int(k * 26.0 + 2.5 * sin(k * 9.0))
		for i in range(-9, 10):
			img.fill_rect(Rect2i(x + i, y + int(i * 0.3), 1, 3), Color("5a2622"))
	return _textura(img, 1)
