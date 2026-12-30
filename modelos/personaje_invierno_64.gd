@tool
class_name PersonajeInvierno64
extends Node3D
## Personaje masculino de invierno con proporciones de FPS de 64 bits (1998):
## cabeza enorme (62 % de la altura), sin cuello, torso corto y ancho, y extremidades mínimas.
##
## Todo se genera por código: mallas (SurfaceTool -> ArrayMesh), texturas
## (Image -> ImageTexture), jerarquía de pivotes y animación. No usa archivos externos.
##
## USO
##   1. Crea un Node3D, asígnale este script y verás al personaje también en el editor.
##   2. play("walk") reproduce un estado. Para llevar tú el tiempo, desactiva
##      `auto_animar` y llama a animate(tiempo, estado) en cada fotograma.
##   3. Primera persona:
##        var vm := personaje.build_viewmodel()
##        $Camera3D.add_child(vm)
##        personaje.animate_viewmodel(vm, tiempo, "throw")   # en _process
##
## El personaje mira hacia -Z (el "frente" de Godot, compatible con look_at),
## tiene los pies en y = 0 y mide unos 1,35 m (1,5 con el pompón).
##
## VERSIÓN: Godot 4.4 o posterior. SHADING_MODE_PER_VERTEX no tenía efecto en 4.0-4.3
## (allí se ve igual, pero iluminado por píxel).
##
## FILTRADO TIPO N64 (suave y borroso, nunca pixel-art)
##   - En este script: _material() usa TEXTURE_FILTER_LINEAR_WITH_MIPMAPS y _textura()
##     llama a generate_mipmaps(). Sin mipmaps, la textura "hierve" a distancia.
##   - No uses TEXTURE_FILTER_NEAREST ni NEAREST_WITH_MIPMAPS: dan el aspecto nítido
##     de otras consolas de la época. Evita también las variantes ANISOTROPIC: enfocan de más.
##   - Si cambias estas texturas por PNG: pestaña Importar > Mipmaps > Generate = On y
##     Compress > Mode = Lossless. El filtro no está en la importación: en Godot 4 se elige
##     en el material (Sampling > Filter = Linear Mipmap).
##   - En un ShaderMaterial: uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
##   - Las texturas se pintan nítidas y _textura() las reduce con filtro bilineal, así los bordes
##     ya nacen blandos. Ajusta SUAVE: 1 = más definido, 2 = normal, 4 = muy borroso.
##   - Para emborronar toda la imagen: Proyecto > Rendering >
##     Scaling 3D > Mode = Bilinear y Scale = 0.4-0.5, con MSAA, TAA y FXAA desactivados.

# ---------------------------------------------------------------------------
# Configuración
# ---------------------------------------------------------------------------
const ESTADOS: PackedStringArray = ["idle", "walk", "run", "jump", "aim", "throw", "hit"]
## Duración de los estados que no son bucles (en segundos).
const DURACION := {"jump": 0.55, "throw": 0.45, "hit": 0.45}
## Divisor de las texturas al crearlas (1, 2 o 4). Con 2 quedan en 64x64 (parka) y 32x32 (telas).
## La cara no se reduce (128x128) para que ojos y cejas queden limpios; el filtro bilineal ya la suaviza.
const SUAVE := 2
## Lienzo en el que se pintan las telas (la cara y la parka, al doble). No lo cambies:
## los dibujos usan estas coordenadas. Para emborronar, usa SUAVE.
const RES := 64
const ALTURA_CADERA := 0.14
const SEPARACION_PIES := 0.165

## Si está activo, el propio nodo avanza el tiempo y llama a animate().
@export var auto_animar := true
@export_enum("idle", "walk", "run", "jump", "aim", "throw", "hit") var estado := "idle":
	set(v):
		estado = v
		_reloj = 0.0
## Repite en bucle los estados de un solo golpe (jump, throw, hit). Útil para previsualizar.
@export var repetir := false
@export var bola_en_mano := true

@export_group("Colores")
@export var color_parka := Color("2468c8"): set = _set_parka
@export var color_marino := Color("16386e")
@export var color_ribete := Color("f3efe2")
@export var color_bufanda := Color("f5b81b")
@export var color_gorro := Color("d62822")
@export var color_guantes := Color("d62822")
@export var color_pantalon := Color("39414f")
@export var color_botas := Color("5b3a22")
@export var color_piel := Color("e3a982")
@export var color_pelo := Color("3d2516")

var _reloj := 0.0
var _mat := {}                       # nombre -> StandardMaterial3D
var _azar := RandomNumberGenerator.new()

# Pivotes animables
var _raiz: Node3D                    # sube y baja (saltos); la sombra se queda en el suelo
var _cuerpo: Node3D                  # pivote en la cadera: torso, cabeza y brazos
var _cabeza: Node3D
var _brazo_i: Node3D
var _brazo_d: Node3D
var _pierna_i: Node3D
var _pierna_d: Node3D
var _bola: MeshInstance3D
var _sombra: MeshInstance3D


func _ready() -> void:
	construir()


func _process(delta: float) -> void:
	if not auto_animar or _raiz == null:
		return
	_reloj += delta
	if repetir and DURACION.has(estado) and _reloj > DURACION[estado] + 0.35:
		_reloj = 0.0
	animate(_reloj, estado)


## Cambia de estado empezando desde el principio.
func play(nuevo_estado: String) -> void:
	estado = nuevo_estado


## true cuando un estado de un solo golpe ya ha terminado. Los bucles nunca terminan.
func ha_terminado(time: float, state: String) -> bool:
	return DURACION.has(state) and time >= DURACION[state]


func _set_parka(c: Color) -> void:
	color_parka = c
	if is_inside_tree() and is_node_ready():
		construir()


# ---------------------------------------------------------------------------
# Construcción del personaje
# ---------------------------------------------------------------------------
## Crea (o rehace) el personaje completo. Llámalo si cambias colores en ejecución.
func construir() -> void:
	for viejo in [_raiz, _sombra]:
		if is_instance_valid(viejo):
			viejo.free()
	_crear_materiales()

	_sombra = _crear_sombra()
	_raiz = _pivote(self, "Raiz", Vector3.ZERO)
	_cuerpo = _pivote(_raiz, "Cuerpo", Vector3(0, ALTURA_CADERA, 0))

	# --- Parka: campana corta y ancha, sin cintura ---
	_malla(_cuerpo, "Parka", _mat.parka, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0, -0.06), Vector2(0.36, -0.06), Vector2(0.362, 0.08), Vector2(0.335, 0.24), Vector2(0.28, 0.38), Vector2(0.18, 0.44)], 12, 0.84))
	_malla(_cuerpo, "Bajo", _mat.ribete, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.3, -0.075), Vector2(0.372, -0.07), Vector2(0.38, -0.025), Vector2(0.358, 0.01)], 12, 0.84))
	# --- Bufanda: un aro bajo la barbilla; no hay cuello ---
	_malla(_cuerpo, "Bufanda", _mat.bufanda, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.24, 0.31), Vector2(0.325, 0.335), Vector2(0.335, 0.395), Vector2(0.27, 0.45)], 12, 0.9)
		_torno(st, [Vector2(0, -0.17), Vector2(0.062, -0.17), Vector2(0.05, 0.03), Vector2(0, 0.03)], 6, 0.42,
				Transform3D(Basis.from_euler(Vector3(0.2, 0.32, 0.1)), Vector3(-0.12, 0.33, -0.292))))

	_mat.cara.texture_repeat = false             # el pelo del borde se prolonga hasta la nuca
	# --- Cabeza enorme y achatada, hundida en la bufanda. Pivote en la barbilla ---
	_cabeza = _pivote(_cuerpo, "Cabeza", Vector3(0, 0.37, 0))
	_malla(_cabeza, "Craneo", _mat.cara, func(st: SurfaceTool) -> void:
		_torno(st, _esfera(0.44, 0.36, 8), 14, 0.92, Transform3D(Basis(), Vector3(0, 0.36, 0)), 2.0))
	_malla(_cabeza, "Nariz", _mat.piel, func(st: SurfaceTool) -> void:
		_torno(st, _esfera(0.034, 0.03, 4), 6, 0.9, Transform3D(Basis(), Vector3(0, 0.188, -0.36))))
	_malla(_cabeza, "Gorro", _mat.gorro, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.438, 0.5), Vector2(0.43, 0.6), Vector2(0.372, 0.72), Vector2(0.235, 0.805), Vector2(0, 0.84)], 14, 0.94))
	_malla(_cabeza, "Vuelta", _mat.ribete, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.4, 0.425), Vector2(0.457, 0.425), Vector2(0.457, 0.535), Vector2(0.425, 0.545)], 14, 0.94)
		_torno(st, _esfera(0.1, 0.09, 5), 8, 1.0, Transform3D(Basis(), Vector3(0, 0.89, 0))))

	# --- Extremidades mínimas: un solo pivote cada una ---
	_brazo_i = _crear_brazo("BrazoIzquierdo", -1.0)
	_brazo_d = _crear_brazo("BrazoDerecho", 1.0)
	_pierna_i = _crear_pierna("PiernaIzquierda", -1.0)
	_pierna_d = _crear_pierna("PiernaDerecha", 1.0)

	_bola = _malla(_brazo_d, "BolaDeNieve", _mat.nieve, func(st: SurfaceTool) -> void:
		_torno(st, _esfera(0.08, 0.08, 5), 8, 1.0, Transform3D(Basis(), Vector3(0.01, -0.29, -0.095))))
	animate(0.0, estado)


func _crear_brazo(nombre: String, lado: float) -> Node3D:
	var p := _pivote(_cuerpo, nombre, Vector3(0.292 * lado, 0.28, -0.02))
	_malla(p, "Manga", _mat.manga, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.084, -0.16), Vector2(0.088, -0.05), Vector2(0.07, 0.045), Vector2(0, 0.08)], 8))
	_malla(p, "Punno", _mat.ribete, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.06, -0.182), Vector2(0.095, -0.175), Vector2(0.094, -0.14), Vector2(0.075, -0.13)], 8))
	_malla(p, "Manopla", _mat.guante, func(st: SurfaceTool) -> void:
		_torno(st, _esfera(0.082, 0.078, 5), 8, 1.0, Transform3D(Basis(), Vector3(0, -0.222, 0)))
		_torno(st, _esfera(0.03, 0.042, 3), 5, 1.0,
				Transform3D(Basis.from_euler(Vector3(0, 0, 0.5 * lado)), Vector3(-0.055 * lado, -0.205, -0.055))))
	return p


func _crear_pierna(nombre: String, lado: float) -> Node3D:
	# Quedan metidas en la parka: solo asoman unos 6 cm de bota
	var p := _pivote(_raiz, nombre, Vector3(SEPARACION_PIES * lado, ALTURA_CADERA, 0))
	_malla(p, "Pantalon", _mat.pantalon, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.13, -0.05), Vector2(0.13, 0.06), Vector2(0, 0.07)], 8))
	_malla(p, "Bota", _mat.bota, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0, -0.14), Vector2(0.148, -0.14), Vector2(0.155, -0.09), Vector2(0.138, -0.04), Vector2(0, -0.02)],
				9, 1.25, Transform3D(Basis(), Vector3(0, 0, -0.045))))
	return p


# ---------------------------------------------------------------------------
# Animación: función pura del tiempo (mismo tiempo y estado = misma pose)
# ---------------------------------------------------------------------------
## Regula de una vez la amplitud de todas las animaciones del cuerpo (1 = contenida; 0 = quieto).
const INTENSIDAD := 1.0
## Giro de los brazos en reposo.
const REPOSO := Vector3(0.0, 0.0, 0.2)         # brazos pegados al costado (z = apertura)

## Coloca la pose de `state` a los `time` segundos de haber empezado.
## Estados: idle, walk, run, jump, aim, throw, hit (ver ESTADOS).
##
## El movimiento es contenido a propósito: el muñeco se balancea y bota como un bloque,
## y brazos y piernas apenas se despegan del cuerpo. `INTENSIDAD` lo regula todo a la vez.
## Signos: X positivo lleva un brazo o una pierna hacia delante; el cuerpo se inclina
## hacia delante con X negativo.
func animate(time: float, state: String) -> void:
	if _raiz == null:
		return
	var alto := 0.0
	var estirar := 1.0                         # aplasta/estira todo el muñeco
	var cuerpo := Vector3.ZERO
	var cabeza := Vector3.ZERO
	var brazo_i := Vector3.ZERO                # desviaciones respecto a REPOSO
	var brazo_d := Vector3.ZERO
	var paso := 0.0                            # metros que se adelanta un pie y se atrasa el otro
	var bola := bola_en_mano

	match state:
		"walk", "run":
			var corre := state == "run"
			var f := time * (12.0 if corre else 8.0)
			var s := sin(f)
			alto = absf(cos(f)) * (0.045 if corre else 0.022)
			cuerpo = Vector3(-0.07 if corre else 0.0, 0, s * (0.085 if corre else 0.06))
			cabeza.z = -s * 0.035
			paso = s * (0.055 if corre else 0.035)
			brazo_i.x = -s * (0.24 if corre else 0.15)
			brazo_d.x = -brazo_i.x
		"jump":
			var t := clampf(time / DURACION.jump, 0.0, 1.0)
			var vuelo := clampf((t - 0.12) / 0.76, 0.0, 1.0)
			var aire := sin(vuelo * PI)
			alto = 4.0 * vuelo * (1.0 - vuelo) * 0.24
			estirar = 1.0 - 0.07 * (_pulso(t, 0.06, 0.06) + _pulso(t, 0.94, 0.06)) + 0.03 * aire
			brazo_i.z = 0.1 * aire
			brazo_d.z = 0.1 * aire
			paso = 0.02 * aire
		"aim":
			var k := smoothstep(0.0, 0.15, time)
			brazo_d = Vector3(1.2 + sin(time * 2.4) * 0.02, 0, -0.08) * k         # adelanta la bola sin despegar el brazo
			cuerpo.x = 0.05 * k
		"throw":
			# 0-0,12 s sube la mano | 0,12-0,22 s la baja de golpe (la bola sale a 0,17 s) | vuelve
			var carga := smoothstep(0.0, 0.12, time)
			var golpe := smoothstep(0.12, 0.22, time)
			var vuelta := 1.0 - smoothstep(0.26, DURACION.throw, time)
			brazo_d = Vector3(lerpf(1.6 * carga, 0.6 * vuelta, golpe), 0, -0.05 * carga * vuelta)
			brazo_i.x = -0.2 * golpe * vuelta
			cuerpo.x = lerpf(0.07 * carga, -0.12 * vuelta, golpe)
			paso = 0.03 * golpe * vuelta
			bola = bola and time < 0.17
		"hit":
			var t := clampf(time / DURACION.hit, 0.0, 1.0)
			var g := (1.0 - t) * (1.0 - t) * smoothstep(0.0, 0.08, t)             # golpe seco que se amortigua
			cuerpo = Vector3(0.24 * g, 0, sin(time * 36.0) * 0.07 * g)
			cabeza.x = 0.1 * g
			brazo_i.z = 0.18 * g
			brazo_d.z = 0.18 * g
			estirar = 1.0 - 0.06 * g
		_:                                                                        # idle
			var r := sin(time * 2.0)
			estirar = 1.0 + 0.008 * r
			cuerpo.z = sin(time * 1.0) * 0.012
			brazo_i.z = 0.02 * r
			brazo_d.z = 0.02 * r

	var q := INTENSIDAD
	_cuerpo.rotation = cuerpo * q
	_cabeza.rotation = cabeza * q
	var bi := REPOSO + brazo_i * q
	_brazo_i.rotation = Vector3(bi.x, bi.y, -bi.z)
	_brazo_d.rotation = REPOSO + brazo_d * q
	# Los pies se deslizan unos centímetros bajo la parka en vez de girar como zancos
	_pierna_i.position = Vector3(-SEPARACION_PIES, ALTURA_CADERA + maxf(paso, 0.0) * 0.4 * q, -paso * q)
	_pierna_d.position = Vector3(SEPARACION_PIES, ALTURA_CADERA + maxf(-paso, 0.0) * 0.4 * q, paso * q)
	_raiz.position.y = alto * q
	_raiz.scale = Vector3(2.0 - estirar, estirar, 2.0 - estirar)
	_bola.visible = bola
	_sombra.scale = Vector3.ONE * (1.0 - alto * 0.9)


## Joroba suave centrada en c con semiancho w.
func _pulso(t: float, c: float, w: float) -> float:
	return smoothstep(c - w, c, t) * (1.0 - smoothstep(c, c + w, t))


# ---------------------------------------------------------------------------
# Arma en primera persona
# ---------------------------------------------------------------------------
## Devuelve un Node3D con manga, puño, manopla y bola de nieve, listo para colgarlo
## de una Camera3D. No depende de que el personaje esté visible.
func build_viewmodel() -> Node3D:
	if _mat.is_empty():
		_crear_materiales()
	# Materiales propios: en Godot 4.5+ comprimen la profundidad para no atravesar paredes.
	# En 4.4 estas propiedades no existen y se ignoran; ahí baja Camera3D.near a 0.02.
	var m := {}
	for clave: String in ["manga", "ribete", "guante", "nieve"]:
		var copia: StandardMaterial3D = _mat[clave].duplicate()
		if "use_z_clip_scale" in copia:
			copia.set("use_z_clip_scale", true)
			copia.set("z_clip_scale", 0.2)
		m[clave] = copia

	var vm := Node3D.new()
	vm.name = "Viewmodel"
	var mano := _pivote(vm, "Mano", Vector3(0.21, -0.21, -0.66))
	# La manga sale de la manopla hacia abajo, a la derecha y hacia la cámara
	var eje := Basis(Quaternion(Vector3.DOWN, Vector3(0.62, -0.42, 0.66).normalized()))
	var brazo := Transform3D(eje, Vector3.ZERO)
	_malla(mano, "Manga", m.manga, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.125, -0.75), Vector2(0.105, -0.4), Vector2(0.088, -0.13), Vector2(0, -0.12)], 10, 1.0, brazo))
	_malla(mano, "Punno", m.ribete, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.085, -0.17), Vector2(0.1, -0.16), Vector2(0.104, -0.115), Vector2(0.088, -0.08), Vector2(0, -0.075)], 10, 1.0, brazo))
	_malla(mano, "Manopla", m.guante, func(st: SurfaceTool) -> void:
		_torno(st, _esfera(0.092, 0.072, 6), 10, 1.1)
		_torno(st, _esfera(0.034, 0.06, 4), 7, 1.0, Transform3D(Basis.from_euler(Vector3(0.1, 0, 0.35)), Vector3(-0.088, 0.045, 0.01)))
		_torno(st, _esfera(0.06, 0.055, 4), 8, 0.6, Transform3D(Basis.from_euler(Vector3(-0.3, 0, 0)), Vector3(0.015, 0.05, -0.088))))
	_malla(mano, "Bola", m.nieve, func(st: SurfaceTool) -> void:
		_torno(st, _esfera(0.082, 0.082, 7), 11, 1.0, Transform3D(Basis(), Vector3(0, 0.105, -0.005))))
	vm.set_meta("reposo", mano.position)
	return vm


## Anima el viewmodel con los mismos estados que animate().
func animate_viewmodel(vm: Node3D, time: float, state: String) -> void:
	var mano := vm.get_node("Mano") as Node3D
	var bola := mano.get_node("Bola") as Node3D
	var pos: Vector3 = vm.get_meta("reposo")
	var rot := Vector3.ZERO
	var tam := 1.0
	match state:
		"walk", "run":
			var f := time * (12.0 if state == "run" else 8.0)
			var a := 1.6 if state == "run" else 1.0
			pos += Vector3(sin(f) * 0.014, -absf(cos(f)) * 0.018, 0) * a
			rot.z = sin(f) * 0.03 * a
		"jump":
			pos.y -= sin(clampf(time / DURACION.jump, 0.0, 1.0) * PI) * 0.05
		"aim":
			var k := minf(time / 0.18, 1.0)
			pos += Vector3(0.02, 0.05, 0.1) * k
			rot.x = 0.35 * k
		"throw":
			var carga := smoothstep(0.0, 0.1, time) * (1.0 - smoothstep(0.1, 0.18, time))
			var golpe := smoothstep(0.1, 0.18, time) * (1.0 - smoothstep(0.2, 0.4, time))
			pos += Vector3(0.02, 0.04, 0.08) * carga + Vector3(-0.07, 0.06, -0.14) * golpe
			rot = Vector3(0.3, 0, 0) * carga + Vector3(-0.5, 0.12, 0) * golpe
			tam = 1.0 if time < 0.17 else smoothstep(0.3, DURACION.throw, time)     # sale y aparece otra
		"hit":
			var g := maxf(0.0, 1.0 - time / DURACION.hit)
			pos += Vector3(sin(time * 40.0) * 0.02, -0.06, 0.05) * g
			rot.z = sin(time * 31.0) * 0.15 * g
		_:
			pos.y += sin(time * 2.2) * 0.005
	mano.position = pos
	mano.rotation = rot
	bola.visible = tam > 0.01
	bola.scale = Vector3.ONE * maxf(tam, 0.01)


# ---------------------------------------------------------------------------
# Geometría: un único "torno" genera cilindros, conos, cápsulas y esferas
# ---------------------------------------------------------------------------
## Gira un perfil (x = radio, y = altura, de abajo arriba) alrededor del eje Y.
## `prof` escala la profundidad (Z). u = 0.5 queda en el frente (-Z) y v = 0 arriba.
## `u_escala` = 2 dedica la textura entera a la mitad delantera (así la cara tiene más detalle).
## Normales suaves como el Gouraud de la época, salvo en aristas de más de ~65 grados.
func _torno(st: SurfaceTool, perfil: Array, lados: int, prof := 1.0, t := Transform3D(), u_escala := 1.0) -> void:
	var y_min: float = perfil[0].y
	var y_max: float = perfil[0].y
	var normales: Array[Vector2] = []
	for i in perfil.size():
		y_min = minf(y_min, perfil[i].y)
		y_max = maxf(y_max, perfil[i].y)
		if i > 0:
			var d: Vector2 = perfil[i] - perfil[i - 1]
			normales.append(Vector2(d.y, -d.x).normalized())
	for i in normales.size():
		var n0 := normales[i]
		var n1 := normales[i]
		if i > 0 and normales[i - 1].dot(normales[i]) > 0.42:
			n0 = (normales[i - 1] + normales[i]).normalized()
		if i < normales.size() - 1 and normales[i + 1].dot(normales[i]) > 0.42:
			n1 = (normales[i + 1] + normales[i]).normalized()
		for j in lados:
			var a := TAU * j / lados - PI
			var b := TAU * (j + 1) / lados - PI
			var p0: Vector2 = perfil[i]
			var p1: Vector2 = perfil[i + 1]
			var v := [[p0, n0, a], [p1, n1, a], [p1, n1, b], [p0, n0, b]]
			# Omite el triángulo degenerado cuando el radio es 0 (polos y tapas)
			if p1.x > 0.0001:
				for k: int in [0, 2, 1]:
					_vertice(st, v[k][0], v[k][1], v[k][2], prof, t, y_min, y_max, u_escala)
			if p0.x > 0.0001:
				for k: int in [0, 3, 2]:
					_vertice(st, v[k][0], v[k][1], v[k][2], prof, t, y_min, y_max, u_escala)


func _vertice(st: SurfaceTool, p: Vector2, n: Vector2, a: float, prof: float, t: Transform3D, y_min: float, y_max: float, u_escala: float) -> void:
	st.set_normal((t.basis * Vector3(sin(a) * n.x, n.y, -cos(a) * n.x / prof)).normalized())
	st.set_uv(Vector2(0.5 - a / TAU * u_escala, (y_max - p.y) / maxf(y_max - y_min, 0.0001)))
	st.add_vertex(t * Vector3(sin(a) * p.x, p.y, -cos(a) * p.x * prof))


## Perfil de un ovoide centrado en el origen, para pasárselo a _torno().
func _esfera(radio: float, alto: float, tramos: int) -> Array:
	var r := []
	for i in tramos + 1:
		var a := PI * i / tramos - PI / 2.0
		r.append(Vector2(maxf(0.0, cos(a) * radio) if i > 0 and i < tramos else 0.0, sin(a) * alto))
	return r


func _malla(padre: Node3D, nombre: String, material: Material, dibujar: Callable) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	dibujar.call(st)
	st.index()                                   # comparte vértices iguales
	var malla: ArrayMesh = st.commit()
	malla.surface_set_material(0, material)
	var mi := MeshInstance3D.new()
	mi.name = nombre
	mi.mesh = malla
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # la sombra es un disco, como entonces
	padre.add_child(mi)
	return mi


func _pivote(padre: Node, nombre: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = nombre
	n.position = pos
	padre.add_child(n)
	return n


func _crear_sombra() -> MeshInstance3D:
	var img := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			img.set_pixel(x, y, Color(0.3, 0.4, 0.54, 0.6 * (1.0 - smoothstep(0.72, 0.98, d))))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_repeat = false
	var plano := PlaneMesh.new()
	plano.size = Vector2(1.0, 0.88)
	plano.material = m
	var mi := MeshInstance3D.new()
	mi.name = "Sombra"
	mi.mesh = plano
	mi.position.y = 0.015
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


# ---------------------------------------------------------------------------
# Materiales y texturas procedurales
# ---------------------------------------------------------------------------
func _crear_materiales() -> void:
	_azar.seed = 1998                            # el mismo grano siempre
	_mat = {
		"parka": _material(_tex_parka()),
		"manga": _material(_tex_acolchado(color_parka)),
		"ribete": _material(_tex_grano(color_ribete, 0.1, 4)),
		"bufanda": _material(_tex_punto(color_bufanda, 8, 10)),
		"gorro": _material(_tex_punto(color_gorro, 4, 0)),
		"guante": _material(_tex_grano(color_guantes, 0.09, 4)),
		"pantalon": _material(_tex_grano(color_pantalon, 0.12, 2)),
		"bota": _material(_tex_bota()),
		"cara": _material(_tex_cara()),
		"piel": _material(_tex_grano(color_piel, 0.03, 8)),
		"nieve": _material(_tex_grano(Color("eef4fa"), 0.07, 8)),
	}


func _material(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX             # Gouraud
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP                # difuso suave, sin corte duro de sombra
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.metallic = 0.0
	m.roughness = 1.0
	# SAMPLER: bilineal con mipmaps. Aquí se cambia el filtro (ver la cabecera). Nunca NEAREST.
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.texture_repeat = true
	return m


## Reduce con filtro bilineal (bordes blandos) y añade mipmaps.
func _textura(img: Image, divisor := SUAVE) -> ImageTexture:
	if divisor > 1:
		img.resize(img.get_width() / divisor, img.get_height() / divisor, Image.INTERPOLATE_BILINEAR)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Aclara (> 0) u oscurece (< 0) un color.
func _tono(c: Color, k: float) -> Color:
	return c.lightened(k) if k > 0.0 else c.darkened(-k)


## Color liso con manchas de `celda` píxeles: tela, piel o nieve.
func _tex_grano(c: Color, fuerza: float, celda: int, lado := RES) -> ImageTexture:
	return _textura(_img_grano(c, fuerza, celda, lado))


func _img_grano(c: Color, fuerza: float, celda: int, lado: int) -> Image:
	var img := Image.create_empty(lado, lado, false, Image.FORMAT_RGB8)
	for y in range(0, lado, celda):
		for x in range(0, lado, celda):
			img.fill_rect(Rect2i(x, y, celda, celda), _tono(c, _azar.randf_range(-fuerza, fuerza)))
	return img


## Punto de lana: canalé vertical y, si `franja` > 0, líneas horizontales.
func _tex_punto(c: Color, canal: int, franja: int) -> ImageTexture:
	var img := _img_grano(c, 0.05, 2, RES)
	for x in range(0, RES, canal):
		for y in RES:
			img.set_pixel(x, y, c.darkened(0.24))
			img.set_pixel(x + 1, y, c.darkened(0.1))
	if franja > 0:
		for y in range(franja / 2, RES, franja):
			img.fill_rect(Rect2i(0, y, RES, 2), c.darkened(0.16))
	return _textura(img)


## Tela acolchada de las mangas: costuras horizontales con volumen pintado.
func _tex_acolchado(c: Color) -> ImageTexture:
	var img := Image.create_empty(RES, RES, false, Image.FORMAT_RGB8)
	for y in RES:
		var onda := sin(fposmod(y, 16.0) / 16.0 * PI)
		for x in RES:
			img.set_pixel(x, y, _tono(c, -0.22 + 0.28 * onda + _azar.randf_range(-0.03, 0.03)))
	return _textura(img)


## Parka: acolchado, canesú y bolsillos azul marino, cremallera blanca y luz pintada.
func _tex_parka() -> ImageTexture:
	var n := RES * 2
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		var v := float(y) / n
		var onda := sin(fposmod(y, 26.0) / 26.0 * PI)
		for x in n:
			var k := -0.2 + 0.2 * onda + 0.1 * (1.0 - v) + _azar.randf_range(-0.03, 0.03)
			img.set_pixel(x, y, _tono(color_marino if v < 0.2 else color_parka, k))
	var c := n / 2
	img.fill_rect(Rect2i(c - 7, 0, 14, n), color_marino)
	img.fill_rect(Rect2i(c - 2, 0, 4, n), color_ribete)
	for y in range(0, n, 6):
		img.fill_rect(Rect2i(c - 2, y, 4, 1), color_ribete.darkened(0.3))        # dientes
	for lado: int in [-1, 1]:
		var x := c + lado * 20 - 8
		img.fill_rect(Rect2i(x, 74, 16, 24), color_marino)
		img.fill_rect(Rect2i(x, 74, 16, 5), color_ribete.darkened(0.08))
	return _textura(img)


func _tex_bota() -> ImageTexture:
	var img := _img_grano(color_botas, 0.1, 4, RES)
	img.fill_rect(Rect2i(0, 50, RES, 14), color_botas.darkened(0.55))            # suela
	img.fill_rect(Rect2i(0, 0, RES, 12), color_botas.lightened(0.16))            # caña
	for y in range(16, 44, 8):
		img.fill_rect(Rect2i(26, y, 12, 3), color_bufanda.darkened(0.1))         # cordones
	return _textura(img)


## Cara pintada en la textura, con colores planos: pelo, cejas gruesas, ojos ovalados y boca mínima.
func _tex_cara() -> ImageTexture:
	var n := RES * 2
	var img := _img_grano(color_piel, 0.0, n, n)
	var c := n / 2
	for y in n:
		for x in n:
			var dx := absf(x - c + 0.5)
			if dx > 37.0 and y < 96 or dx > 46.0 and y < 108:
				img.set_pixel(x, y, _tono(color_pelo, _azar.randf_range(-0.06, 0.08)))
	# La parte visible va de y = 52 (borde del gorro) a y = 116 (bufanda)
	for lado: int in [-1, 1]:
		_ovalo(img, Vector2(c - 0.5 + lado * 7.5, 79), Vector2(6.3, 13.0), Color.WHITE)
		_ovalo(img, Vector2(c - 0.5 + lado * 5.5, 81), Vector2(1.8, 3.8), Color("120d0a"))
		for i in 16:                                                             # ceja: bloque macizo inclinado
			var x := c + lado * (2 + i) - (1 if lado < 0 else 0)
			img.fill_rect(Rect2i(x, 62 - int(i * 0.45), 1, 9), color_pelo)
	img.fill_rect(Rect2i(c - 5, 105, 10, 3), Color("5a2a22"))
	return _textura(img, 1)


func _ovalo(img: Image, centro: Vector2, radio: Vector2, c: Color) -> void:
	for y in range(int(centro.y - radio.y) - 1, int(centro.y + radio.y) + 2):
		for x in range(int(centro.x - radio.x) - 1, int(centro.x + radio.x) + 2):
			if ((Vector2(x, y) - centro) / radio).length_squared() <= 1.0:
				img.set_pixel(x, y, c)
