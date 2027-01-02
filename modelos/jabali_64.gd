@tool
class_name Jabali64
extends PavoFurioso64
## Jabalí raso del ejército independentista, con el mismo estilo que el resto de los modelos.
##
## Va siempre a cuatro patas. Solo se levanta si le ponen un pasodoble (ver Baile).
## Reutiliza del pavo solo las herramientas de dibujo (torno, texturas, sombra): no lo cambia.
## Lleva de casco el cascabillo de una bellota y un brazalete con la bellota nacional.
##
## Estados: idle, walk, peck (cabezazo), hit, escarbar, embestir, mareado,
## agachar, saltar, rodar y dormir.
##
## De aquí salen el jabato, el aduanero y el jefe: cambian las medidas en _init() y añaden lo suyo.

const CADERA := 0.33
const TUMBADO := 1.2               ## Cuánto se inclina el tronco para ir a cuatro patas
const HOCICO := Vector3(0, 0.075, -0.24)

const PELO := Color("6b4a33")
const TRIPA := Color("a07a58")
const CRIN := Color("33241b")
const MORRO := Color("c98d80")
const PEZUNA := Color("2b2320")
const MARFIL := Color("f3e9cf")
const CASCO := Color("8a6a35")
const BRAZALETE := Color("3f8a4a")

## Los que ya se han dibujado, para no repetir las texturas en cada jabalí
static var _guardados := {}
## Las mallas ya hechas: el segundo jabalí de cada clase sale casi gratis, y pueden llegar en manada
static var _mallas := {}

var _largo := 1.16                 ## Lo que se estira el tronco
var _alza := 0.1                   ## Lo que sube la grupa
var _erguido := 0.2                ## Lo que se endereza el lomo
var _pelo := PELO
var _tripa := TRIPA
var _colmillo := 0.8               ## Tamaño de los colmillos; 0, sin ellos
var _cerdas := 0.8                 ## Largo de la crin
var _tuerto := false
var _punta: Node3D                 ## El morro, aparte para que se pueda hinchar
var _pieza := 0                    ## Por qué malla va, para encontrarla entre las guardadas
var _volteado := false
var _brazo_i: Node3D
var _brazo_d: Node3D
var _pierna_i: Node3D
var _pierna_d: Node3D


func _crear_materiales() -> void:
	_azar.seed = 1998
	var clave: String = get_script().resource_path
	if not _guardados.has(clave):
		_mat = {}
		_fabricar_materiales()
		_guardados[clave] = _mat
	_mat = _guardados[clave]


func _fabricar_materiales() -> void:
	_mat = {
		"cuerpo": _material(_tex_pelaje()),
		"pelo": _material(_tex_cerdas()),
		"cara": _material(_tex_cara_jabali(false)),
		"cara_dolor": _material(_tex_cara_jabali(true)),
		"crin": _material(_tex_grano(CRIN, 0.12, 8)),
		"morro": _material(_tex_grano(MORRO, 0.05, 8)),
		"punta": _material(_tex_grano(MORRO, 0.05, 8)),
		"negro": _material(_tex_grano(PEZUNA, 0.08, 8)),
		"marfil": _material(_tex_grano(MARFIL, 0.03, 8)),
		"casco": _material(_tex_casco()),
		"brazalete": _material(_tex_brazalete()),
	}
	_mat.cara.texture_repeat = false
	_mat.cara_dolor.texture_repeat = false


func construir() -> void:
	for viejo in [_raiz, _sombra]:
		if is_instance_valid(viejo):
			viejo.free()
	_pieza = 0
	_crear_materiales()
	_sombra = _crear_sombra()
	_raiz = _pivote(self, "Raiz", Vector3.ZERO)
	_cuerpo = _pivote(_raiz, "Cuerpo", Vector3(0, CADERA, 0))

	# --- Tronco: cruz alta, tripa y grupa redonda ---
	_malla(_cuerpo, "Tronco", _mat.cuerpo, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0, -0.13), Vector2(0.11, -0.118), Vector2(0.21, -0.075), Vector2(0.3, 0.01), Vector2(0.355, 0.12), Vector2(0.385, 0.25),
				Vector2(0.392, 0.38), Vector2(0.36, 0.5), Vector2(0.29, 0.6), Vector2(0.17, 0.67), Vector2(0, 0.7)].map(func(v: Vector2) -> Vector2: return Vector2(v.x, v.y * _largo)), 16, 0.95))
	# --- Crin en dos hileras, que se acaba antes de la corona ---
	_malla(_cuerpo, "Crin", _mat.crin, func(st: SurfaceTool) -> void:
		for k in 11:
			var a := (0.05 + 0.0375 * k) * _largo
			var z := 0.95 * _ancho_tronco(a / _largo) - 0.03
			for lado: float in [-1.0, 1.0]:
				_torno(st, [Vector2(0.055, -0.04), Vector2(0.045, 0.05), Vector2(0, (0.13 + 0.02 * sin(k * 2.1) + 0.05 * sin(PI * k / 10.0)) * _cerdas)], 5, 1.3,
						Transform3D(Basis.from_euler(Vector3(0.95, 0, -0.28 * lado)), Vector3(0.035 * lado, a + 0.02 * lado, z))))
	_crear_cabeza()

	# --- Rabo de sacacorchos, corto ---
	_cola = _pivote(_cuerpo, "Cola", Vector3(0, 0.04, 0.29))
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
	var hombro := CADERA + _alza + 0.5 * _largo * cos(TUMBADO + _erguido) - 0.02 * sin(TUMBADO + _erguido)
	_brazo_i = _pata(_cuerpo, "BrazoIzquierdo", Vector3(-0.35, 0.5 * _largo, -0.02), 0.1, hombro, 1.35)
	_brazo_d = _pata(_cuerpo, "BrazoDerecho", Vector3(0.35, 0.5 * _largo, -0.02), 0.1, hombro, 1.35)
	_pierna_i = _pata(_raiz, "PiernaIzquierda", Vector3(-0.2, CADERA + _alza, 0.0), 0.11, CADERA + _alza, 1.6)
	_pierna_d = _pata(_raiz, "PiernaDerecha", Vector3(0.2, CADERA + _alza, 0.0), 0.11, CADERA + _alza, 1.6)
	_malla(_brazo_i, "Brazalete", _mat.brazalete, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.1, -0.27), Vector2(0.121, -0.268), Vector2(0.13, -0.14), Vector2(0.1, -0.138)], 10, 1.0,
				Transform3D(Basis.from_euler(Vector3(0, PI / 2.0, 0)), Vector3.ZERO), 2.0))
	_cuerpo.position.y = CADERA + _alza
	_cabeza.position.y = 0.7 * _largo - 0.15
	animate(desfase, estado)


func _malla(padre: Node3D, nombre: String, material: Material, dibujar: Callable) -> MeshInstance3D:
	_pieza += 1
	var clave := "%s %d" % [get_script().resource_path, _pieza]
	if not _mallas.has(clave):
		var nueva := super(padre, nombre, material, dibujar)
		_mallas[clave] = nueva.mesh
		return nueva
	var mi := MeshInstance3D.new()
	mi.name = nombre
	mi.mesh = _mallas[clave]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)
	return mi


func _crear_sombra() -> MeshInstance3D:
	if not _mallas.has("sombra"):
		var nueva := super()
		_mallas["sombra"] = nueva.mesh
		return nueva
	var mi := MeshInstance3D.new()
	mi.name = "Sombra"
	mi.mesh = _mallas["sombra"]
	mi.position.y = 0.015
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _crear_cabeza() -> void:
	_cabeza = _pivote(_cuerpo, "Cabeza", Vector3(0, 0.56, -0.13))
	_malla(_cabeza, "Craneo", _mat.cara, func(st: SurfaceTool) -> void:
		_torno(st, _esfera(0.3, 0.28, 8), 12, 0.95, Transform3D(Basis(), Vector3(0, 0.18, 0)), 2.0))
	var al_frente := Basis(Quaternion(Vector3.UP, Vector3.FORWARD))
	_malla(_cabeza, "Hocico", _mat.pelo, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0, -0.2), Vector2(0.14, -0.17), Vector2(0.195, -0.06), Vector2(0.18, 0.04), Vector2(0.148, 0.14), Vector2(0.128, 0.235)], 12, 0.88, Transform3D(al_frente, HOCICO)))
	# Mandíbula y boca torcida hacia abajo
	_malla(_cabeza, "Mandibula", _mat.pelo, func(st: SurfaceTool) -> void:
		_torno(st, _esfera(0.12, 0.055, 6), 10, 1.35, Transform3D(Basis.from_euler(Vector3(0.12, 0, 0)), HOCICO + Vector3(0, -0.145, -0.045))))
	_malla(_cabeza, "Boca", _mat.negro, func(st: SurfaceTool) -> void:
		_torno(st, _esfera(0.123, 0.018, 4), 10, 1.3, Transform3D(Basis.from_euler(Vector3(0.12, 0, 0)), HOCICO + Vector3(0, -0.118, -0.055))))
	if _colmillo > 0.0:
		_crear_colmillos()
	_punta = _pivote(_cabeza, "Punta", HOCICO + Vector3(0, 0, -0.22))
	_malla(_punta, "Morro", _mat.punta, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.128, -0.005), Vector2(0.15, 0.015), Vector2(0.15, 0.05), Vector2(0.125, 0.065), Vector2(0, 0.07)], 12, 0.86, Transform3D(al_frente, Vector3.ZERO)))
	_malla(_punta, "Narices", _mat.negro, func(st: SurfaceTool) -> void:
		for lado: float in [-1.0, 1.0]:
			_torno(st, _esfera(0.032, 0.048, 4), 6, 0.35, Transform3D(Basis(), Vector3(0.054 * lado, 0.012, -0.071))))
	# --- Orejas de punta, hacia fuera ---
	for lado: float in [-1.0, 1.0]:
		var giro := Basis.from_euler(Vector3(0.15, 0.25 * lado, -0.75 * lado))
		var sitio := Vector3(0.225 * lado, 0.31, 0.03)
		_malla(_cabeza, "Oreja", _mat.pelo, func(st: SurfaceTool) -> void:
			_torno(st, [Vector2(0.055, -0.04), Vector2(0.09, 0.07), Vector2(0.062, 0.16), Vector2(0, 0.26)], 7, 0.45, Transform3D(giro, sitio)))
		_malla(_cabeza, "OrejaDentro", _mat.morro, func(st: SurfaceTool) -> void:
			_torno(st, [Vector2(0, 0.0), Vector2(0.056, 0.07), Vector2(0.036, 0.15), Vector2(0, 0.215)], 6, 0.3, Transform3D(giro, sitio + giro * Vector3(0, 0, -0.03))))
	_crear_gorro()


## Casco: el cascabillo de una bellota, con su rabito ---
func _crear_gorro() -> void:
	_malla(_cabeza, "Casco", _mat.casco, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.225, 0.0), Vector2(0.255, 0.02), Vector2(0.25, 0.075), Vector2(0.195, 0.15), Vector2(0.1, 0.195), Vector2(0, 0.21)], 12, 1.0,
				Transform3D(Basis.from_euler(Vector3(0.1, 0, 0.07)), Vector3(0, 0.345, 0.03))))
	_malla(_cabeza, "Rabito", _mat.crin, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.03, 0), Vector2(0.024, 0.1), Vector2(0, 0.11)], 5, 1.0,
				Transform3D(Basis.from_euler(Vector3(0.1, 0, -0.25)), Vector3(-0.01, 0.54, 0.05))))


## De una pieza: salen de la boca hacia fuera y se curvan hacia arriba.
func _crear_colmillos() -> void:
	_malla(_cabeza, "Colmillos", _mat.marfil, func(st: SurfaceTool) -> void:
		for lado: float in [-1.0, 1.0]:
			var pts: Array[Vector3] = []
			for c: Vector3 in [Vector3(0.06, -0.09, -0.09), Vector3(0.14, -0.105, -0.13), Vector3(0.21, -0.075, -0.165), Vector3(0.252, -0.01, -0.185), Vector3(0.262, 0.07, -0.185), Vector3(0.245, 0.145, -0.165), Vector3(0.215, 0.205, -0.13)]:
				c = Vector3(0.1, -0.09, -0.1) + (c - Vector3(0.1, -0.09, -0.1)) * _colmillo
				pts.append(HOCICO + Vector3(c.x * lado, c.y, c.z))
			var gordo: Array[float] = [0.04, 0.046, 0.045, 0.04, 0.032, 0.019, 0.0]
			for k in gordo.size():
				gordo[k] *= lerpf(1.0, _colmillo, 0.7)
			_tubo(st, pts, gordo, 8))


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
func _pata(padre: Node3D, nombre: String, donde: Vector3, radio: float, largo: float, muslo: float) -> Node3D:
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


# ---------------------------------------------------------------------------
# Animación
# ---------------------------------------------------------------------------
func animate(time: float, state: String) -> void:
	if _raiz == null:
		return
	# La postura de partida es a cuatro patas; cada estado la mueve desde ahí
	var alto := 0.0
	var atras := 0.3
	var estirar := 1.0
	var cuerpo := Vector3(-TUMBADO, 0, 0)      # X negativo = tronco hacia delante
	var cabeza := Vector3(1.12, 0, 0)          # X positivo = levanta el morro
	var brazo_i := Vector3(TUMBADO, 0, -0.06)
	var brazo_d := Vector3(TUMBADO, 0, 0.06)
	var pierna_i := 0.0
	var pierna_d := 0.0
	var cola := 0.3 * sin(time * 6.0)
	var voltereta := 0.0

	match state:
		"walk":
			# Trote corto: van a la vez las patas cruzadas y la cabeza va marcando el paso
			var f := time * 10.0
			var s := sin(f)
			alto = absf(cos(f)) * 0.045
			cuerpo += Vector3(0.03 * sin(f * 2.0), 0.05 * s, 0.05 * s)
			cabeza += Vector3(0.09 * sin(f * 2.0), 0.06 * s, -0.05 * s)
			brazo_i.x += 0.6 * s
			brazo_d.x -= 0.6 * s
			pierna_i = -0.6 * s
			pierna_d = 0.6 * s
		"escarbar":
			# Baja la cabeza y rasca el suelo con una mano
			var k := smoothstep(0.0, 0.16, time)
			var tira := fmod(time * 3.4, 1.0)
			var raspa := smoothstep(0.0, 0.3, tira) - smoothstep(0.3, 0.95, tira)
			cuerpo += Vector3(-0.05 * k, 0, 0.05 * sin(time * 30.0) * k)
			cabeza += Vector3((-0.42 + 0.12 * raspa) * k, 0, 0.05 * sin(time * 34.0) * k)
			brazo_d.x += (-0.25 + 1.0 * raspa) * k
			atras += 0.08 * smoothstep(0.3, 0.7, time)
			cola = 0.5 * sin(time * 28.0)
		"embestir":
			# Galope, con los colmillos por delante
			var f := time * 21.0
			var s := sin(f)
			var c := cos(f)
			cuerpo += Vector3(0.14 * s, 0, 0.04 * c)
			cabeza += Vector3(-0.28 - 0.16 * s, 0, 0)
			alto = 0.03 + 0.09 * maxf(0.0, c)
			brazo_i.x += 0.85 * s
			brazo_d.x += 0.85 * sin(f + 0.5)
			pierna_i = 0.85 * sin(f + PI)
			pierna_d = 0.85 * sin(f + PI + 0.5)
			estirar = 1.0 + 0.03 * s
			cola = 0.0
		"mareado":
			# Sale rebotado, cae sentado sobre los cuartos traseros y la cabeza le da vueltas
			var golpe := 1.0 - smoothstep(0.0, 0.35, time)
			var sentado := smoothstep(0.1, 0.35, time)
			var g := time * 4.6
			alto = 0.32 * sin(clampf(time / 0.35, 0.0, 1.0) * PI) - 0.2 * sentado
			cuerpo = Vector3(-0.68 + 0.5 * golpe + 0.05 * cos(g), 0, 0.1 * sin(g) * sentado)
			cabeza = Vector3(0.62, 0, 0) + Vector3(0.22 * cos(g + 0.6), 0.2 * sin(g), 0.3 * sin(g + 0.6)) * sentado
			brazo_i = Vector3(0.75 + 0.7 * golpe, 0, -0.22 - 0.6 * golpe)
			brazo_d = Vector3(0.75 + 0.7 * golpe, 0, 0.22 + 0.6 * golpe)
			pierna_i = 1.35 * sentado
			pierna_d = 1.35 * sentado
			atras = lerpf(0.3, 0.15, sentado)
		"agachar":
			# Se encoge como un muelle y menea la grupa antes de saltar
			var k := smoothstep(0.0, 0.14, time)
			alto = -0.1 * k
			atras += 0.16 * k
			cuerpo += Vector3(-0.2 * k, 0.12 * sin(time * 34.0) * k, 0)
			cabeza.x += 0.28 * k
			brazo_i.x += 0.55 * k
			brazo_d.x += 0.55 * k
			pierna_i = -0.5 * k
			pierna_d = -0.5 * k
			estirar = 1.0 - 0.14 * k
			cola = 0.6 * sin(time * 34.0) * k
		"saltar":
			# Cabeza por delante y las cuatro patas estiradas
			var k := smoothstep(0.0, 0.1, time)
			cuerpo.x += (0.3 - 0.9 * clampf(time / 0.55, 0.0, 1.0)) * k
			cabeza.x -= 0.5 * k
			brazo_i.x += 1.15 * k
			brazo_d.x += 1.15 * k
			pierna_i = -1.15 * k
			pierna_d = -1.15 * k
			estirar = 1.0 + 0.1 * k
			cola = 0.0
		"rodar":
			# Se hace una bola y da dos vueltas hacia atrás
			var k := clampf(time / 0.55, 0.0, 1.0)
			voltereta = TAU * 2.0 * (1.0 - pow(1.0 - k, 1.8))
			var bola := smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.82, 1.0, k))
			cabeza.x -= 0.75 * bola
			brazo_i.x += 1.0 * bola
			brazo_d.x += 1.0 * bola
			pierna_i = -0.9 * bola
			pierna_d = -0.9 * bola
			alto = 0.16 * absf(sin(k * PI * 2.0))
		"dormir":
			# Tirado sobre la tripa, con las patas abiertas
			var aire := sin(time * 2.2)
			alto = -0.235 - _alza
			cuerpo.x += 0.02 * aire - 0.1
			cabeza += Vector3(-0.28 + 0.05 * aire, 0.3, 0.22)
			brazo_i += Vector3(1.25, 0, -0.5)
			brazo_d += Vector3(1.05, 0, 0.55)
			pierna_i = -1.45
			pierna_d = -1.3
			estirar = 1.0 + 0.035 * aire
			cola = 0.15 * sin(time * 1.1)
		"peck":
			# Cabezazo de abajo arriba, enganchando con los colmillos
			var carga := smoothstep(0.0, 0.14, time)
			var golpe := smoothstep(0.14, 0.24, time)
			var vuelta := 1.0 - smoothstep(0.28, DURACION.peck, time)
			var sube := lerpf(-0.08 * carga, 0.32 * vuelta, golpe)
			cuerpo.x += sube
			brazo_i.x += sube * -0.5
			brazo_d.x += sube * -0.5
			cabeza.x += lerpf(-0.6 * carga, 0.35 * vuelta, golpe)
			atras += lerpf(0.1 * carga, -0.18 * vuelta, golpe)
		"hit":
			var t := clampf(time / DURACION.hit, 0.0, 1.0)
			var g := (1.0 - t) * (1.0 - t) * smoothstep(0.0, 0.08, t)
			cuerpo += Vector3(0.4 * g, 0, sin(time * 40.0) * 0.15 * g)
			cabeza += Vector3(0.35 * g, 0, sin(time * 47.0) * 0.25 * g)
			brazo_i += Vector3(0.5 * g, 0, -0.5 * g)
			brazo_d += Vector3(0.5 * g, 0, 0.5 * g)
			alto = 0.1 * g
			estirar = 1.0 - 0.1 * g
		_:
			# Olisquea el suelo, levanta la cabeza y mira a los lados
			var n := floorf(time * 0.7)
			var k := smoothstep(0.0, 0.2, time * 0.7 - n)
			var baja := maxf(0.0, sin(time * 1.1))
			cabeza.y = lerpf(sin((n - 1.0) * 2.4), sin(n * 2.4), k) * 0.35
			cabeza.x += -0.3 * baja + 0.05 * sin(time * 17.0) * baja
			estirar = 1.0 + 0.015 * sin(time * 2.6)

	_cuerpo.rotation = cuerpo
	_cabeza.rotation = cabeza
	_cola.rotation = Vector3(1.5, 0, cola)
	_brazo_i.rotation = brazo_i
	_brazo_d.rotation = brazo_d
	_pierna_i.rotation.x = pierna_i
	_pierna_d.rotation.x = pierna_d
	_raiz.position = Vector3(0, alto, atras)
	_raiz.scale = Vector3(2.0 - estirar, estirar, 2.0 - estirar)
	if voltereta != 0.0 or _volteado:
		# Gira alrededor de la tripa, no de los pies
		_volteado = voltereta != 0.0
		_raiz.rotation = Vector3(voltereta, 0, 0)
		_raiz.position += Vector3(0, 0.55, 0) - Basis(Vector3.RIGHT, voltereta) * Vector3(0, 0.55, 0)
	_sombra.scale = Vector3(1.0, 1.0, 1.07 * _largo) * (1.0 - maxf(alto, 0.0) * 0.8)
	_cuerpo.rotation.x -= _erguido
	_cabeza.rotation.x += _erguido
	_brazo_i.rotation.x += _erguido
	_brazo_d.rotation.x += _erguido
	_raiz.position.z += 0.35 * (_largo - 1.0)      # para que siga centrado sobre su sombra
	if state == "mareado":
		_raiz.position.y -= _alza * smoothstep(0.1, 0.35, time)      # sentado, la grupa toca el suelo
	_gesto(state in ["hit", "mareado", "rodar", "dormir"])


## Con los ojos apretados o normal.
func _gesto(dolor: bool) -> void:
	(_cabeza.get_node("Craneo") as MeshInstance3D).material_override = _mat.cara_dolor if dolor else null


# ---------------------------------------------------------------------------
# Texturas
# ---------------------------------------------------------------------------
## Cerdas: trazos verticales cortos, claros y oscuros.
func _tex_cerdas() -> ImageTexture:
	var n := RES * 2
	var img := _img_grano(_pelo, 0.05, 4, n)
	for i in 330:
		var x := _azar.randi_range(0, n - 3)
		var y := _azar.randi_range(0, n - 14)
		img.fill_rect(Rect2i(x, y, 2, _azar.randi_range(7, 14)), _tono(img.get_pixel(x, y), _azar.randf_range(-0.28, 0.16)))
	return _textura(img)


## Pelaje de cuerpo entero: lomo oscuro, tripa clara y cerdas que siguen el cuerpo.
func _tex_pelaje() -> ImageTexture:
	var n := RES * 4
	var img := _img_grano(_pelo, 0.05, 6, n)
	for y in n:
		for x in n:
			var u := absf(x / float(n) - 0.5) * 2.0           # 0 en la tripa y 1 en el lomo
			var borde := 0.2 + 0.05 * sin(y * 0.21) + 0.03 * sin(y * 0.53 + 1.0)
			var c := img.get_pixel(x, y)
			c = c.lerp(_tripa, 0.85 * (1.0 - smoothstep(borde - 0.05, borde + 0.05, u)))
			img.set_pixel(x, y, c.lerp(CRIN, 0.55 * smoothstep(0.72, 1.0, u)))
	for i in 1500:
		var x := _azar.randi_range(0, n - 3)
		var y := _azar.randi_range(0, n - 20)
		img.fill_rect(Rect2i(x, y, 2, _azar.randi_range(8, 18)), _tono(img.get_pixel(x, y), _azar.randf_range(-0.24, 0.15)))
	return _textura(img)


## La cara al doble de detalle. Con `dolor`, los ojos apretados: > <
func _tex_cara_jabali(dolor: bool) -> ImageTexture:
	var n := RES * 4
	var img := _img_grano(_pelo, 0.05, 6, n)
	for i in 650:
		var x := _azar.randi_range(0, n - 3)
		var y := _azar.randi_range(0, n - 18)
		img.fill_rect(Rect2i(x, y, 3, _azar.randi_range(8, 17)), _tono(img.get_pixel(x, y), _azar.randf_range(-0.22, 0.12)))
	var c := n / 2
	var negro := Color("17110d")
	for lado: int in [-1, 1]:
		var ojo := Vector2(c - 0.5 + lado * 21, 94)
		if dolor:
			_ovalo(img, ojo, Vector2(19, 22), _tono(_pelo, 0.16))
			for i in 27:
				for s: int in [-1, 1]:
					img.fill_rect(Rect2i(c + lado * (8 + i) - (5 if lado < 0 else 0), 92 + s * int(i * 0.72), 5, 7), negro)
		else:
			_ovalo(img, ojo, Vector2(20.5, 27.5), _tono(_pelo, -0.45))
			_ovalo(img, ojo, Vector2(18.8, 26), Color("f7f3e6") if lado > 0 or not _tuerto else Color("d9dccb"))
			# Al tuerto, el ojo se le quedó velado
			_ovalo(img, Vector2(c - 0.5 + lado * 15, 100), Vector2(5.6, 9.4), Color("120d0a") if lado > 0 or not _tuerto else Color("9fa89c"))
			if lado > 0 or not _tuerto:
				_ovalo(img, Vector2(c + lado * 15 - 2, 96), Vector2(1.8, 2.6), Color.WHITE)
			for i in 50:
				var x := c + lado * i - (1 if lado < 0 else 0)
				img.fill_rect(Rect2i(x, 74 - int(i * 0.7), 1, 20), negro)
	_marcar_cara(img)
	return _textura(img, 1)


## Para que el jefe añada su cicatriz.
func _marcar_cara(_img: Image) -> void:
	pass


## Cascabillo: escamas pequeñas en hileras.
func _tex_casco() -> ImageTexture:
	var img := Image.create_empty(RES, RES, false, Image.FORMAT_RGB8)
	for y in RES:
		for x in RES:
			var px := (posmod(x + (y / 8 % 2) * 4, 8) - 3.5) / 4.0
			var d := Vector2(px, (y % 8) / 8.0).length()
			img.set_pixel(x, y, _tono(CASCO, 0.12 - 0.42 * smoothstep(0.55, 1.05, d)))
	return _textura(img, 1)


## Verde con un redondel blanco y la bellota nacional.
func _tex_brazalete() -> ImageTexture:
	var img := _img_grano(BRAZALETE, 0.04, 8, RES)
	_ovalo(img, Vector2(31.5, 31.5), Vector2(13, 27), Color("f4efe0"))
	_ovalo(img, Vector2(31.5, 37), Vector2(6.5, 15), Color("a8662c"))
	_ovalo(img, Vector2(31.5, 24), Vector2(8.5, 8), Color("5d3d1c"))
	return _textura(img, 1)
