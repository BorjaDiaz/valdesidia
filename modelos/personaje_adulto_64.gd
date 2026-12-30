@tool
class_name PersonajeAdulto64
extends Node3D
## Cazador adulto de invierno, estilo consola de 64 bits (finales de los 90).
##
## Todo se genera por código: mallas (SurfaceTool -> ArrayMesh), texturas
## (Image -> ImageTexture), jerarquía de pivotes y animación. Es autocontenido:
## no usa archivos externos ni depende de personaje_invierno_64.gd.
##
## USO
##   1. Crea un Node3D y asígnale este script: el personaje se ve también en el editor.
##   2. play("walk") reproduce un estado. Para llevar tú el tiempo, desactiva
##      `auto_animar` y llama a animate(tiempo, estado) en cada fotograma.
##   3. Primera persona:
##        var vm := personaje.build_viewmodel()
##        $Camera3D.add_child(vm)
##        personaje.animate_viewmodel(vm, tiempo, "throw")   # en _process
##
## Mira hacia -Z (el "frente" de Godot), tiene los pies en y = 0 y mide 1,8 m con gorro.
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
const ESTADOS: PackedStringArray = ["idle", "walk", "jump", "aim", "throw", "hit"]
## Duración de los estados que no son bucles (en segundos).
const DURACION := {"jump": 0.65, "throw": 0.5, "hit": 0.5}
## Divisor de las texturas al crearlas (1, 2 o 4). Con 2 quedan en 64x64 (chaleco) y 32x32 (telas).
## La cara no se reduce (128x128) para que ojos, cejas y bigote queden limpios.
const SUAVE := 2
## Lienzo en el que se pintan las telas (la cara y el chaleco, al doble). No lo cambies:
## los dibujos usan estas coordenadas. Para emborronar, usa SUAVE.
const RES := 64
const ALTURA_CADERA := 0.46

## Si está activo, el propio nodo avanza el tiempo y llama a animate().
@export var auto_animar := true
@export_enum("idle", "walk", "jump", "aim", "throw", "hit") var estado := "idle":
	set(v):
		estado = v
		_reloj = 0.0
## Repite en bucle los estados de un solo golpe (jump, throw, hit). Útil para previsualizar.
@export var repetir := false
@export var bola_en_mano := true

## Tras cambiar colores en ejecución, llama a construir().
@export_group("Colores")
@export var color_chaleco := Color("6f6a35")
@export var color_forro := Color("d9c9a3")
@export var color_camisa := Color("8c2f3a")
@export var color_cuadros := Color("2b2530")
@export var color_gorro := Color("3f5147")
@export var color_cinta := Color("7a5a3a")
@export var color_pantalon := Color("4a5365")
@export var color_botas := Color("2a211c")
@export var color_guantes := Color("a8783f")
@export var color_piel := Color("dba07a")
@export var color_pelo := Color("4a3a30")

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


# ---------------------------------------------------------------------------
# Construcción del personaje
# ---------------------------------------------------------------------------
## Crea (o rehace) el personaje completo.
func construir() -> void:
	for viejo in [_raiz, _sombra]:
		if is_instance_valid(viejo):
			viejo.free()
	_crear_materiales()

	_sombra = _crear_sombra()
	_raiz = _pivote(self, "Raiz", Vector3.ZERO)
	_cuerpo = _pivote(_raiz, "Cuerpo", Vector3(0, ALTURA_CADERA, 0))

	# --- Torso: camisa de cuadros y, encima, chaleco abierto de verdad (con hueco en la malla) ---
	_malla(_cuerpo, "Camisa", _mat.camisa, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0, -0.05), Vector2(0.272, -0.05), Vector2(0.292, 0.18), Vector2(0.28, 0.42), Vector2(0.2, 0.56), Vector2(0.13, 0.61)], 10, 0.76))
	_malla(_cuerpo, "Cinturon", _mat.bota, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.27, -0.045), Vector2(0.284, -0.045), Vector2(0.288, 0.015), Vector2(0.27, 0.015)], 10, 0.77))
	_malla(_cuerpo, "Chaleco", _mat.chaleco, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.338, -0.1), Vector2(0.336, 0.14), Vector2(0.322, 0.42), Vector2(0.235, 0.575)], 10, 0.8, Transform3D(), 1.0, false, 0.5))
	_malla(_cuerpo, "Cuello", _mat.forro, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.17, 0.52), Vector2(0.262, 0.535), Vector2(0.255, 0.6), Vector2(0.2, 0.635)], 10, 0.84, Transform3D(), 1.0, false, 0.42))

	# --- Cabeza: prisma vertical de ocho caras, un poco más estrecho en la barbilla ---
	_mat.cara.texture_repeat = false             # el pelo del borde se prolonga hasta la nuca
	_cabeza = _pivote(_cuerpo, "Cabeza", Vector3(0, 0.58, 0))
	_malla(_cabeza, "Craneo", _mat.cara, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0, 0), Vector2(0.165, 0), Vector2(0.198, 0.07), Vector2(0.204, 0.38)], 8, 0.96, Transform3D(), 2.0, true))
	_malla(_cabeza, "Nariz", _mat.piel, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0, -0.032), Vector2(0.034, -0.026), Vector2(0.018, 0.036), Vector2(0, 0.04)], 4, 1.1,
				Transform3D(Basis(), Vector3(0, 0.158, -0.192)), 1.0, true))
	# --- Gorro alto y recto, con vuelta de piel y orejeras cortas ---
	_malla(_cabeza, "Gorro", _mat.gorro, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.213, 0.36), Vector2(0.214, 0.7), Vector2(0.196, 0.735), Vector2(0, 0.745)], 10, 0.97))
	_malla(_cabeza, "Vuelta", _mat.cinta, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.2, 0.322), Vector2(0.238, 0.322), Vector2(0.24, 0.425), Vector2(0.21, 0.432)], 10, 0.97)
		for lado: float in [-1.0, 1.0]:
			_torno(st, [Vector2(0, -0.13), Vector2(0.05, -0.12), Vector2(0.075, -0.04), Vector2(0.078, 0.06)], 6, 0.4,
					Transform3D(Basis.from_euler(Vector3(0, PI / 2.0, 0)), Vector3(0.203 * lado, 0.3, 0.025))))

	_brazo_i = _crear_brazo("BrazoIzquierdo", -1.0)
	_brazo_d = _crear_brazo("BrazoDerecho", 1.0)
	_pierna_i = _crear_pierna("PiernaIzquierda", -1.0)
	_pierna_d = _crear_pierna("PiernaDerecha", 1.0)

	_bola = _malla(_brazo_d, "BolaDeNieve", _mat.nieve, func(st: SurfaceTool) -> void:
		_torno(st, _esfera(0.078, 0.078, 5), 8, 1.0, Transform3D(Basis(), Vector3(0, -0.5, -0.05))))
	animate(0.0, estado)


func _crear_brazo(nombre: String, lado: float) -> Node3D:
	var p := _pivote(_cuerpo, nombre, Vector3(0.262 * lado, 0.45, 0))
	_malla(p, "Manga", _mat.manga, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.08, -0.29), Vector2(0.092, -0.14), Vector2(0.098, 0.0), Vector2(0.07, 0.075), Vector2(0, 0.095)], 7))
	_malla(p, "Punno", _mat.ribete, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.06, -0.325), Vector2(0.087, -0.32), Vector2(0.09, -0.275), Vector2(0.075, -0.265)], 7))
	# Mano simple: palma en bloque y pulgar
	_malla(p, "Mano", _mat.guante, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0, -0.45), Vector2(0.05, -0.44), Vector2(0.074, -0.385), Vector2(0.062, -0.31), Vector2(0, -0.3)], 6, 1.15)
		_torno(st, _esfera(0.026, 0.05, 3), 5, 1.0,
				Transform3D(Basis.from_euler(Vector3(0.3, 0, 0.45 * lado)), Vector3(-0.06 * lado, -0.37, -0.045))))
	return p


func _crear_pierna(nombre: String, lado: float) -> Node3D:
	var p := _pivote(_raiz, nombre, Vector3(0.14 * lado, ALTURA_CADERA, 0))
	_malla(p, "Pantalon", _mat.pantalon, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.112, -0.36), Vector2(0.124, -0.16), Vector2(0.128, 0.03), Vector2(0, 0.05)], 7))
	# Bota oscura y plana, con la puntera hacia delante
	_malla(p, "Bota", _mat.bota, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.115, -0.4), Vector2(0.126, -0.3), Vector2(0.1, -0.285)], 7)
		_torno(st, [Vector2(0, -0.46), Vector2(0.125, -0.46), Vector2(0.13, -0.405), Vector2(0.095, -0.36), Vector2(0, -0.345)],
				8, 1.55, Transform3D(Basis(), Vector3(0, 0, -0.06))))
	return p


# ---------------------------------------------------------------------------
# Animación: función pura del tiempo (mismo tiempo y estado = misma pose)
# ---------------------------------------------------------------------------
## Regula de una vez la amplitud de todas las animaciones del cuerpo (1 = normal; 0 = quieto).
const INTENSIDAD := 1.0
## Giro de los brazos en reposo: caen en ángulo hacia fuera (z = apertura).
const REPOSO := Vector3(0.06, 0.0, 0.46)

## Coloca la pose de `state` a los `time` segundos de haber empezado.
## Estados: idle, walk, jump, aim, throw, hit (ver ESTADOS). Uno desconocido cuenta como idle.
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
	var paso := 0.0                            # las piernas van siempre opuestas
	var bola := bola_en_mano

	match state:
		"walk":
			var f := time * 7.5
			var s := sin(f)
			alto = absf(cos(f)) * 0.025
			cuerpo = Vector3(-0.03, -s * 0.06, s * 0.045)                         # andares pesados
			cabeza = Vector3(0.02, s * 0.05, -s * 0.03)
			paso = s * 0.42
			brazo_i.x = -s * 0.32
			brazo_d.x = s * 0.32
		"jump":
			var t := clampf(time / DURACION.jump, 0.0, 1.0)
			var vuelo := clampf((t - 0.14) / 0.72, 0.0, 1.0)
			var aire := sin(vuelo * PI)
			alto = 4.0 * vuelo * (1.0 - vuelo) * 0.32
			estirar = 1.0 - 0.07 * (_pulso(t, 0.07, 0.07) + _pulso(t, 0.93, 0.07)) + 0.02 * aire
			brazo_i.z = 0.3 * aire
			brazo_d.z = 0.3 * aire
			paso = 0.28 * aire
		"aim":
			var k := smoothstep(0.0, 0.18, time)
			brazo_d = Vector3(1.95 + sin(time * 2.2) * 0.02, 0, -0.1) * k         # mano a la altura del hombro
			brazo_i = Vector3(0.75, 0, -0.2) * k
			cuerpo = Vector3(0.04, -0.14, 0) * k
			cabeza.y = 0.14 * k
			paso = 0.14 * k
		"throw":
			# 0-0,14 s sube la mano | 0,14-0,25 s la baja de golpe (la bola sale a 0,19 s) | vuelve
			var carga := smoothstep(0.0, 0.14, time)
			var golpe := smoothstep(0.14, 0.25, time)
			var vuelta := 1.0 - smoothstep(0.3, DURACION.throw, time)
			brazo_d = Vector3(lerpf(2.7 * carga, 0.8 * vuelta, golpe), 0, -0.2 * carga * vuelta)
			brazo_i.x = lerpf(0.6 * carga, -0.25 * vuelta, golpe)
			cuerpo = Vector3(lerpf(0.08 * carga, -0.16 * vuelta, golpe), lerpf(-0.18 * carga, 0.16 * vuelta, golpe), 0)
			cabeza = Vector3(-cuerpo.x * 0.6, -cuerpo.y, 0)
			paso = 0.22 * carga * vuelta
			bola = bola and time < 0.19
		"hit":
			var t := clampf(time / DURACION.hit, 0.0, 1.0)
			var g := (1.0 - t) * (1.0 - t) * smoothstep(0.0, 0.08, t)             # golpe seco que se amortigua
			cuerpo = Vector3(0.3 * g, 0.15 * g, sin(time * 34.0) * 0.06 * g)
			cabeza = Vector3(0.18 * g, 0, 0)
			brazo_i = Vector3(0.5, 0, 0.35) * g
			brazo_d = Vector3(0.5, 0, 0.35) * g
			paso = 0.25 * g
		_:                                                                        # idle
			var r := sin(time * 1.8)
			estirar = 1.0 + 0.006 * r
			cabeza.y = sin(time * 0.6) * 0.1
			brazo_i.z = 0.02 * r
			brazo_d.z = 0.02 * r

	var q := INTENSIDAD
	_cuerpo.rotation = cuerpo * q
	_cabeza.rotation = cabeza * q
	var bi := REPOSO + brazo_i * q
	_brazo_i.rotation = Vector3(bi.x, bi.y, -bi.z)
	_brazo_d.rotation = REPOSO + brazo_d * q
	_pierna_i.rotation = Vector3(paso * q, 0, 0)
	_pierna_d.rotation = Vector3(-paso * q, 0, 0)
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
## Devuelve un Node3D con manga, puño, mano y bola de nieve, listo para colgarlo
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
	# La manga sale de la mano hacia abajo, a la derecha y hacia la cámara
	var eje := Basis(Quaternion(Vector3.DOWN, Vector3(0.62, -0.42, 0.66).normalized()))
	var brazo := Transform3D(eje, Vector3.ZERO)
	_malla(mano, "Manga", m.manga, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.125, -0.75), Vector2(0.105, -0.4), Vector2(0.088, -0.13), Vector2(0, -0.12)], 10, 1.0, brazo))
	_malla(mano, "Punno", m.ribete, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.085, -0.17), Vector2(0.1, -0.16), Vector2(0.104, -0.115), Vector2(0.088, -0.08), Vector2(0, -0.075)], 10, 1.0, brazo))
	_malla(mano, "Guante", m.guante, func(st: SurfaceTool) -> void:
		_torno(st, _esfera(0.092, 0.072, 6), 10, 1.1)
		_torno(st, _esfera(0.034, 0.06, 4), 7, 1.0, Transform3D(Basis.from_euler(Vector3(0.1, 0, 0.35)), Vector3(-0.088, 0.045, 0.01)))
		for i in 3:                              # tres dedos gruesos
			_torno(st, _esfera(0.029, 0.058, 3), 5, 1.0, Transform3D(Basis.from_euler(Vector3(-0.35, 0, 0.12 * (1 - i))), Vector3(-0.042 + 0.045 * i, 0.045, -0.085))))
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
		"walk":
			var f := time * 7.5
			var a := 1.0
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
## Los lados se giran medio paso para que haya una cara plana (y no una arista) al frente.
## `facetado` da a cada lado su propia normal: se ven los planos, como en un prisma.
## `hueco` deja sin cerrar ese ángulo (radianes) a cada lado del frente: chaleco abierto.
## Con facetado = false, normales suaves como el Gouraud de la época, salvo en aristas de más de ~65 grados.
func _torno(st: SurfaceTool, perfil: Array, lados: int, prof := 1.0, t := Transform3D(), u_escala := 1.0,
		facetado := false, hueco := 0.0) -> void:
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
			var a := TAU * (j + 0.5) / lados - PI
			var b := TAU * (j + 1.5) / lados - PI
			if hueco > 0.0:                      # arco que empieza y acaba en los bordes del hueco
				a = hueco + (TAU - 2.0 * hueco) * j / lados
				b = hueco + (TAU - 2.0 * hueco) * (j + 1) / lados
			var medio := (a + b) / 2.0
			var na := medio if facetado else a
			var nb := medio if facetado else b
			var p0: Vector2 = perfil[i]
			var p1: Vector2 = perfil[i + 1]
			var v := [[p0, n0, a, na], [p1, n1, a, na], [p1, n1, b, nb], [p0, n0, b, nb]]
			# Omite el triángulo degenerado cuando el radio es 0 (polos y tapas)
			if p1.x > 0.0001:
				for k: int in [0, 2, 1]:
					_vertice(st, v[k][0], v[k][1], v[k][2], v[k][3], prof, t, y_min, y_max, u_escala)
			if p0.x > 0.0001:
				for k: int in [0, 3, 2]:
					_vertice(st, v[k][0], v[k][1], v[k][2], v[k][3], prof, t, y_min, y_max, u_escala)


func _vertice(st: SurfaceTool, p: Vector2, n: Vector2, a: float, an: float, prof: float, t: Transform3D, y_min: float, y_max: float, u_escala: float) -> void:
	st.set_normal((t.basis * Vector3(sin(an) * n.x, n.y, -cos(an) * n.x / prof)).normalized())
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
	plano.size = Vector2(0.95, 0.8)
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
		"camisa": _material(_tex_cuadros(4)),
		"manga": _material(_tex_cuadros(2)),
		"ribete": _material(_tex_grano(color_camisa.darkened(0.35), 0.06, 4)),
		"chaleco": _material(_tex_chaleco()),
		"forro": _material(_tex_grano(color_forro, 0.12, 4)),
		"gorro": _material(_tex_punto(color_gorro, 4, 0)),
		"cinta": _material(_tex_grano(color_cinta, 0.16, 4)),
		"guante": _material(_tex_grano(color_guantes, 0.08, 4)),
		"pantalon": _material(_tex_grano(color_pantalon, 0.1, 2)),
		"bota": _material(_tex_grano(color_botas, 0.12, 4)),
		"cara": _material(_tex_cara()),
		"piel": _material(_tex_grano(color_piel, 0.02, 8)),
		"nieve": _material(_tex_grano(Color("eef4fa"), 0.07, 8)),
	}
	_mat.chaleco.cull_mode = BaseMaterial3D.CULL_DISABLED      # al estar abierto se ve por dentro
	_mat.forro.cull_mode = BaseMaterial3D.CULL_DISABLED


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


## Camisa de cuadros. `n` = cuadros por vuelta: más en el torso que en la manga.
func _tex_cuadros(n: int) -> ImageTexture:
	var img := _img_grano(color_camisa, 0.04, 2, RES)
	var lado := RES / n
	for y in RES:
		for x in RES:
			var franjas := int(posmod(x, lado) < lado * 0.4) + int(posmod(y, 16) < 6)
			if franjas > 0:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(color_cuadros, 0.38 * franjas))
	return _textura(img)


## Chaleco: tela gastada, ribete claro en la abertura, hombreras y cuatro bolsillos con solapa.
func _tex_chaleco() -> ImageTexture:
	var n := RES * 2
	var img := _img_grano(color_chaleco, 0.07, 4, n)
	img.fill_rect(Rect2i(0, 0, n, 22), color_chaleco.darkened(0.25))
	img.fill_rect(Rect2i(0, n - 8, n, 8), color_chaleco.darkened(0.3))
	var c := n / 2
	for lado: int in [-1, 1]:
		var borde := c + lado * 11 - 2
		img.fill_rect(Rect2i(borde, 0, 4, n), color_forro.darkened(0.12))
		_bolsillo(img, Rect2i(c + lado * 23 - 8, 72, 16, 30))
		_bolsillo(img, Rect2i(c + lado * 22 - 6, 34, 12, 22))
	img.fill_rect(Rect2i(0, 26, 3, n - 34), color_chaleco.darkened(0.2))         # costura de la espalda
	return _textura(img)


func _bolsillo(img: Image, r: Rect2i) -> void:
	img.fill_rect(r.grow(1), color_chaleco.darkened(0.5))
	img.fill_rect(r, color_chaleco.lightened(0.1))
	img.fill_rect(Rect2i(r.position, Vector2i(r.size.x, r.size.y / 3)), color_chaleco.darkened(0.18))
	img.fill_rect(Rect2i(r.position.x + r.size.x / 2 - 1, r.position.y + r.size.y / 3 - 3, 3, 3), color_forro)


## Cara con colores planos: ojos ovalados juntos, línea de cejas maciza, bigote y boca mínima.
func _tex_cara() -> ImageTexture:
	var n := RES * 2
	var img := _img_grano(color_piel, 0.0, n, n)
	var c := n / 2
	for y in n:
		for x in n:
			var dx := absf(x - c + 0.5)
			if dx > 44.0 and y < 84 or dx > 54.0 and y < 100:
				img.set_pixel(x, y, _tono(color_pelo, _azar.randf_range(-0.06, 0.08)))
	# La parte visible empieza en y = 20 (borde del gorro); v = 0 es la parte alta del cráneo
	for lado: int in [-1, 1]:
		_ovalo(img, Vector2(c - 0.5 + lado * 7.5, 50), Vector2(6.6, 13.5), Color.WHITE)
		_ovalo(img, Vector2(c - 0.5 + lado * 5.8, 52), Vector2(1.8, 4.0), Color("120d0a"))
		for i in 17:
			var x := c + lado * i - (1 if lado < 0 else 0)
			img.fill_rect(Rect2i(x, 32 - int(i * 0.2), 1, 9), color_pelo.darkened(0.25))     # cejas, casi unidas
			if i < 15:
				img.fill_rect(Rect2i(x, 82 + int(i * i * 0.035), 1, 11 - int(i * 0.35)), color_pelo)       # bigote
	img.fill_rect(Rect2i(c - 5, 100, 10, 3), Color("5a2a22"))
	return _textura(img, 1)


func _ovalo(img: Image, centro: Vector2, radio: Vector2, c: Color) -> void:
	for y in range(int(centro.y - radio.y) - 1, int(centro.y + radio.y) + 2):
		for x in range(int(centro.x - radio.x) - 1, int(centro.x + radio.x) + 2):
			if ((Vector2(x, y) - centro) / radio).length_squared() <= 1.0:
				img.set_pixel(x, y, c)
