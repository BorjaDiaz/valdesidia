@tool
class_name PavoFurioso64
extends Node3D
## Pavo furioso, enemigo cómico con estilo de consola de 64 bits (finales de los 90).
##
## Todo se genera por código: mallas (SurfaceTool -> ArrayMesh), texturas
## (Image -> ImageTexture), jerarquía de pivotes y animación. Es autocontenido:
## no usa archivos externos ni depende de los scripts de los personajes humanos.
##
## USO
##   1. Crea un Node3D y asígnale este script: el pavo se ve también en el editor.
##   2. play("walk") reproduce un estado. Para llevar tú el tiempo, desactiva
##      `auto_animar` y llama a animate(tiempo, estado) en cada fotograma.
##   3. Al morir: pavo.explotar() suelta plumas y confeti y oculta el modelo. Las
##      partículas se borran solas. revivir() lo devuelve a su sitio.
##   4. Para un grupo, da a cada uno un `desfase` distinto y no irán al mismo paso.
##
## Mira hacia -Z (el "frente" de Godot), tiene los pies en y = 0 y mide 1,5 m.
## Para hacerlo más grande o más pequeño, cambia la escala del nodo.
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
const ESTADOS: PackedStringArray = ["idle", "walk", "jump", "peck", "hit"]
## Duración de los estados que no son bucles (en segundos).
const DURACION := {"jump": 0.6, "peck": 0.45, "hit": 0.4}
## Divisor de las texturas al crearlas (1, 2 o 4). Con 2 quedan en 64x64 (cuerpo) y 32x32 (resto).
## La cara no se reduce (128x128) para que ojos y cejas queden limpios.
const SUAVE := 2
## Lienzo en el que se pintan las texturas (cara y cuerpo, al doble). No lo cambies:
## los dibujos usan estas coordenadas. Para emborronar, usa SUAVE.
const RES := 64
const ALTURA_CADERA := 0.3
const PLUMAS := 9

## Si está activo, el propio nodo avanza el tiempo y llama a animate().
@export var auto_animar := true
@export_enum("idle", "walk", "jump", "peck", "hit") var estado := "walk":
	set(v):
		estado = v
		_reloj = 0.0
## Repite en bucle los estados de un solo golpe (jump, peck, hit). Útil para previsualizar.
@export var repetir := false
## Segundos que se suman al reloj de los bucles, para que un grupo no vaya sincronizado.
@export var desfase := 0.0

## Tras cambiar colores en ejecución, llama a construir().
@export_group("Colores")
@export var color_cuerpo := Color("4a2c1a")
@export var color_pecho := Color("7a4d2d")
@export var color_ala := Color("38220f")
@export var color_cola := Color("5a3420")
@export var color_crema := Color("e6c892")
@export var color_pico := Color("f5a21b")
@export var color_rojo := Color("d62822")

var _reloj := 0.0
var _mat := {}                       # nombre -> StandardMaterial3D
var _azar := RandomNumberGenerator.new()

# Pivotes animables
var _raiz: Node3D                    # sube y baja (saltos); la sombra se queda en el suelo
var _cuerpo: Node3D                  # pivote en la cadera: cuerpo, cabeza, alas y cola
var _cabeza: Node3D
var _cola: Node3D
var _ala_i: Node3D
var _ala_d: Node3D
var _pata_i: Node3D
var _pata_d: Node3D
var _sombra: MeshInstance3D


func _ready() -> void:
	construir()


func _process(delta: float) -> void:
	if not auto_animar or _raiz == null:
		return
	_reloj += delta
	if repetir and DURACION.has(estado) and _reloj > DURACION[estado] + 0.35:
		_reloj = 0.0
	animate(_reloj if DURACION.has(estado) else _reloj + desfase, estado)


## Cambia de estado empezando desde el principio.
func play(nuevo_estado: String) -> void:
	estado = nuevo_estado


## true cuando un estado de un solo golpe ya ha terminado. Los bucles nunca terminan.
func ha_terminado(time: float, state: String) -> bool:
	return DURACION.has(state) and time >= DURACION[state]


# ---------------------------------------------------------------------------
# Construcción
# ---------------------------------------------------------------------------
## Crea (o rehace) el pavo completo.
func construir() -> void:
	for viejo in [_raiz, _sombra]:
		if is_instance_valid(viejo):
			viejo.free()
	_crear_materiales()

	_sombra = _crear_sombra()
	_raiz = _pivote(self, "Raiz", Vector3.ZERO)
	_cuerpo = _pivote(_raiz, "Cuerpo", Vector3(0, ALTURA_CADERA, 0))

	# --- Cuerpo ovoide y cuello corto; la pechera clara va pintada en la textura ---
	_malla(_cuerpo, "Tronco", _mat.cuerpo, func(st: SurfaceTool) -> void:
		_torno(st, _esfera(0.42, 0.39, 7), 11, 1.12, Transform3D(Basis.from_euler(Vector3(0.12, 0, 0)), Vector3(0, 0.33, 0))))
	_malla(_cuerpo, "Cuello", _mat.cuello, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.24, -0.12), Vector2(0.175, 0.08), Vector2(0.15, 0.3)], 8, 1.0,
				Transform3D(Basis.from_euler(Vector3(-0.18, 0, 0)), Vector3(0, 0.56, -0.26))))

	# --- Cabeza grande con la cara pintada; pico, moco y cresta en geometría ---
	_mat.cara.texture_repeat = false
	_cabeza = _pivote(_cuerpo, "Cabeza", Vector3(0, 0.76, -0.31))
	_malla(_cabeza, "Craneo", _mat.cara, func(st: SurfaceTool) -> void:
		_torno(st, _esfera(0.225, 0.225, 7), 11, 0.98, Transform3D(Basis(), Vector3(0, 0.14, 0)), 2.0))
	var al_frente := Basis(Quaternion(Vector3.UP, Vector3.FORWARD))
	_malla(_cabeza, "Pico", _mat.pico, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.09, 0), Vector2(0.066, 0.1), Vector2(0, 0.21)], 5, 0.8,
				Transform3D(al_frente * Basis.from_euler(Vector3(-0.14, 0, 0)), Vector3(0, 0.098, -0.185)))
		_torno(st, [Vector2(0.062, 0), Vector2(0, 0.13)], 5, 0.6,
				Transform3D(al_frente * Basis.from_euler(Vector3(-0.45, 0, 0)), Vector3(0, 0.04, -0.175))))
	_malla(_cabeza, "Rojo", _mat.rojo, func(st: SurfaceTool) -> void:
		_torno(st, _esfera(0.05, 0.11, 5), 6, 0.8, Transform3D(Basis(), Vector3(0.0, -0.075, -0.2)))
		for i in 3:                              # cresta: tres puntas en fila
			_torno(st, [Vector2(0.075, -0.05), Vector2(0.06, 0.04), Vector2(0, [0.13, 0.17, 0.11][i])], 5, 0.5,
					Transform3D(Basis.from_euler(Vector3(0.25 - 0.3 * i, 0, 0)) * Basis.from_euler(Vector3(0, PI / 2.0, 0)),
					Vector3(0, [0.33, 0.36, 0.32][i], -0.1 + 0.105 * i))))

	# --- Cola en abanico: plumas planas con textura, como se hacía entonces ---
	_cola = _pivote(_cuerpo, "Cola", Vector3(0, 0.42, 0.33))
	_malla(_cola, "Abanico", _mat.pluma, func(st: SurfaceTool) -> void:
		for i in PLUMAS:
			var a := (i - (PLUMAS - 1) / 2.0) * 0.33
			_pluma(st, 0.8, 0.045, 0.125, Transform3D(Basis.from_euler(Vector3(0, 0, -a)), Vector3(0, 0, 0.022 * (i % 2)))))

	_ala_i = _crear_ala("AlaIzquierda", -1.0)
	_ala_d = _crear_ala("AlaDerecha", 1.0)
	_pata_i = _crear_pata("PataIzquierda", -1.0)
	_pata_d = _crear_pata("PataDerecha", 1.0)
	animate(desfase, estado)


func _crear_ala(nombre: String, lado: float) -> Node3D:
	var p := _pivote(_cuerpo, nombre, Vector3(0.375 * lado, 0.47, 0.03))
	_malla(p, "Ala", _mat.ala, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0, -0.33), Vector2(0.12, -0.27), Vector2(0.215, -0.12), Vector2(0.18, 0.02), Vector2(0, 0.08)], 8, 0.34,
				Transform3D(Basis.from_euler(Vector3(-0.35, 0, 0)) * Basis.from_euler(Vector3(0, PI / 2.0, 0)), Vector3(0.02 * lado, 0, 0))))
	return p


func _crear_pata(nombre: String, lado: float) -> Node3D:
	var p := _pivote(_raiz, nombre, Vector3(0.18 * lado, ALTURA_CADERA, 0))
	_malla(p, "Pata", _mat.pico, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.042, -0.28), Vector2(0.046, 0.04)], 6)
		for i in 3:
			var giro := Basis.from_euler(Vector3(0, (1 - i) * 0.55, 0))
			_torno(st, [Vector2(0.05, -0.02), Vector2(0.046, 0.08), Vector2(0, 0.17)], 5, 0.62,
					Transform3D(giro * Basis(Quaternion(Vector3.UP, Vector3.FORWARD)), Vector3(0, -0.27, 0))))
	return p


# ---------------------------------------------------------------------------
# Animación: función pura del tiempo (mismo tiempo y estado = misma pose)
# ---------------------------------------------------------------------------
## Regula de una vez la amplitud de todas las animaciones (1 = normal; 0 = quieto).
const INTENSIDAD := 1.0

## Coloca la pose de `state` a los `time` segundos de haber empezado.
## Estados: idle, walk, jump, peck, hit (ver ESTADOS). Uno desconocido cuenta como idle.
func animate(time: float, state: String) -> void:
	if _raiz == null:
		return
	var alto := 0.0
	var estirar := 1.0
	var cuerpo := Vector3.ZERO                 # X negativo = se inclina hacia delante
	var cabeza := Vector3.ZERO
	var paso := 0.0                            # las patas van siempre opuestas
	var aleteo := 0.0                          # 0 = alas pegadas, 1 = abiertas
	var cola := 0.0                            # ladeo del abanico

	match state:
		"walk":
			# Se ladea exageradamente, bota a cada paso y de vez en cuando pega un brinco
			var f := time * 9.0
			var s := sin(f)
			var brinco := pow(maxf(0.0, sin(time * 2.3)), 10.0)
			alto = absf(cos(f)) * 0.07 + brinco * 0.26
			cuerpo = Vector3(-0.06 + 0.06 * sin(f * 2.0), cos(f) * 0.12, s * 0.2)
			cabeza = Vector3(0.12 * sin(f * 2.0), -cos(f) * 0.1, -s * 0.17)
			paso = s * 0.6
			aleteo = 0.12 + 0.12 * absf(cos(f)) + brinco * (0.6 + 0.3 * sin(time * 45.0))
			cola = -s * 0.1
		"jump":
			var t := clampf(time / DURACION.jump, 0.0, 1.0)
			var vuelo := clampf((t - 0.14) / 0.72, 0.0, 1.0)
			var aire := sin(vuelo * PI)
			alto = 4.0 * vuelo * (1.0 - vuelo) * 0.45
			estirar = 1.0 - 0.12 * (_pulso(t, 0.07, 0.07) + _pulso(t, 0.93, 0.07)) + 0.04 * aire
			cuerpo.x = 0.12 * aire
			paso = 0.3 * aire
			aleteo = aire * (0.75 + 0.3 * sin(time * 42.0))
		"peck":
			# 0-0,14 s echa la cabeza atrás | 0,14-0,22 s picotazo (el daño, a 0,2 s) | vuelve
			var carga := smoothstep(0.0, 0.14, time)
			var golpe := smoothstep(0.14, 0.22, time)
			var vuelta := 1.0 - smoothstep(0.27, DURACION.peck, time)
			cuerpo.x = lerpf(0.2 * carga, -0.5 * vuelta, golpe)
			cabeza.x = lerpf(0.25 * carga, -0.35 * vuelta, golpe)
			aleteo = 0.5 * carga * vuelta
		"hit":
			var t := clampf(time / DURACION.hit, 0.0, 1.0)
			var g := (1.0 - t) * (1.0 - t) * smoothstep(0.0, 0.08, t)
			cuerpo = Vector3(0.45 * g, 0, sin(time * 40.0) * 0.15 * g)
			cabeza = Vector3(0.3 * g, 0, sin(time * 47.0) * 0.25 * g)
			aleteo = 0.9 * g
			alto = 0.1 * g
			estirar = 1.0 - 0.1 * g
		_:                                                                        # idle
			# Cabeceo a tirones, como un ave: cambia de golpe y se queda quieta
			var n := floorf(time * 1.3)
			var k := smoothstep(0.0, 0.12, time * 1.3 - n)
			cabeza.y = lerpf(sin((n - 1.0) * 2.4), sin(n * 2.4), k) * 0.35
			cabeza.z = lerpf(sin((n - 1.0) * 1.7), sin(n * 1.7), k) * 0.12
			estirar = 1.0 + 0.012 * sin(time * 2.6)
			aleteo = 0.05

	var q := INTENSIDAD
	_cuerpo.rotation = cuerpo * q
	_cabeza.rotation = cabeza * q
	_cola.rotation = Vector3(0.3 - cuerpo.x * 0.3 * q, 0, cola * q)
	_ala_i.rotation.z = -(0.14 + 1.25 * aleteo * q)
	_ala_d.rotation.z = 0.14 + 1.25 * aleteo * q
	_pata_i.rotation.x = paso * q
	_pata_d.rotation.x = -paso * q
	_raiz.position.y = alto * q
	_raiz.scale = Vector3(2.0 - estirar, estirar, 2.0 - estirar)
	_sombra.scale = Vector3.ONE * (1.0 - alto * 0.8)


## Joroba suave centrada en c con semiancho w.
func _pulso(t: float, c: float, w: float) -> float:
	return smoothstep(c - w, c, t) * (1.0 - smoothstep(c, c + w, t))


# ---------------------------------------------------------------------------
# Muerte: explosión de plumas y confeti
# ---------------------------------------------------------------------------
## Oculta el pavo y suelta las partículas en el nodo padre, así puedes borrar el pavo
## acto seguido con queue_free(). Las partículas se eliminan solas al terminar.
func explotar() -> void:
	if not is_inside_tree() or not _raiz.visible:
		return
	_raiz.visible = false
	_sombra.visible = false
	_estallido(Vector2(0.09, 0.24), 26, [color_cuerpo, color_pecho, color_cola, color_crema], 1.5, 3.4, Vector3(0, -3.0, 0), 1.6)
	_estallido(Vector2(0.08, 0.08), 16, [Color("ff4f3a"), Color("ffd21c"), Color("3fa0ff"), Color("5fd068"), Color.WHITE], 0.8, 5.0, Vector3(0, -10.0, 0), 0.4)


func revivir() -> void:
	_raiz.visible = true
	_sombra.visible = true
	play("idle")


func _estallido(tam: Vector2, cuantas: int, colores: Array, vida: float, fuerza: float, gravedad: Vector3, freno: float) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES      # siempre de cara a la cámara, como los sprites de entonces
	var hoja := QuadMesh.new()
	hoja.size = tam
	hoja.material = m
	var degradado := Gradient.new()
	degradado.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT         # colores planos, sin mezclas
	degradado.offsets = PackedFloat32Array(range(colores.size()).map(func(i: int) -> float: return float(i) / colores.size()))
	degradado.colors = PackedColorArray(colores)
	var encoge := Curve.new()
	encoge.add_point(Vector2(0, 1))
	encoge.add_point(Vector2(0.65, 1))
	encoge.add_point(Vector2(1, 0))
	var p := CPUParticles3D.new()
	p.mesh = hoja
	p.amount = cuantas
	p.lifetime = vida
	p.one_shot = true
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3 * scale.x
	p.direction = Vector3.UP
	p.spread = 100.0
	p.initial_velocity_min = fuerza * 0.5
	p.initial_velocity_max = fuerza
	p.gravity = gravedad
	p.damping_min = freno
	p.damping_max = freno * 1.5
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.scale_amount_min = 0.7 * scale.x
	p.scale_amount_max = 1.2 * scale.x
	p.scale_amount_curve = encoge
	p.color_initial_ramp = degradado
	p.emitting = false
	get_parent().add_child(p)
	p.global_position = global_position + Vector3(0, 0.7 * scale.y, 0)
	p.finished.connect(p.queue_free)
	p.emitting = true


# ---------------------------------------------------------------------------
# Geometría: un único "torno" genera cilindros, conos, cápsulas y esferas
# ---------------------------------------------------------------------------
## Gira un perfil (x = radio, y = altura, de abajo arriba) alrededor del eje Y.
## `prof` escala la profundidad (Z). u = 0.5 queda en el frente (-Z) y v = 0 arriba.
## `u_escala` = 2 dedica la textura entera a la mitad delantera (así la cara tiene más detalle).
## Los lados se giran medio paso para que haya una cara plana (y no una arista) al frente.
## `facetado` da a cada lado su propia normal: se ven los planos, como en un prisma.
## `hueco` deja sin cerrar ese ángulo (radianes) a cada lado del frente.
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


## Pluma plana de la cola: nace en el origen, crece hacia +Y y acaba en punta redondeada.
func _pluma(st: SurfaceTool, largo: float, base: float, punta: float, t: Transform3D) -> void:
	var c: Array[Vector2] = [Vector2(-base, 0), Vector2(-punta, largo * 0.82), Vector2(-punta * 0.55, largo * 0.97),
			Vector2(punta * 0.55, largo * 0.97), Vector2(punta, largo * 0.82), Vector2(base, 0)]
	for i in range(1, c.size() - 1):
		for p: Vector2 in [c[0], c[i], c[i + 1]]:
			st.set_normal((t.basis * Vector3(p.x * 0.8, 0.25, -1.0)).normalized())
			st.set_uv(Vector2(0.5 + p.x / punta * 0.48, 1.0 - p.y / largo))
			st.add_vertex(t * Vector3(p.x, p.y, 0))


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
	plano.size = Vector2(1.05, 1.15)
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
		"cuerpo": _material(_tex_plumaje(color_cuerpo, true)),
		"cuello": _material(_tex_plumaje(color_cuerpo.lerp(color_pecho, 0.35), false)),
		"cara": _material(_tex_cara()),
		"ala": _material(_tex_ala()),
		"pluma": _material(_tex_pluma()),
		"pico": _material(_tex_grano(color_pico, 0.07, 8)),
		"rojo": _material(_tex_grano(color_rojo, 0.08, 8)),
	}
	_mat.pluma.cull_mode = BaseMaterial3D.CULL_DISABLED        # las plumas son planas: se ven por los dos lados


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


## Plumaje: filas alternas de escamas redondeadas y, si `pechera`, mancha clara al frente.
func _tex_plumaje(c: Color, pechera: bool) -> ImageTexture:
	var n := RES * 2
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		var fila := y / 16
		for x in n:
			var base := c
			if pechera and Vector2((x - n / 2.0 + 0.5) / 21.0, (y - 70.0) / 45.0).length_squared() < 1.0:
				base = color_pecho
			var px := (posmod(x + (fila % 2) * 8, 16) - 7.5) / 8.0
			var d := Vector2(px, (y % 16) / 16.0).length()            # 0 en el centro de la escama, ~1 en el borde
			img.set_pixel(x, y, _tono(base, 0.09 - 0.3 * smoothstep(0.7, 1.05, d) + _azar.randf_range(-0.03, 0.03)))
	return _textura(img)


## Ala oscura con dos franjas claras y plumas marcadas en el borde inferior.
func _tex_ala() -> ImageTexture:
	var img := _img_grano(color_ala, 0.08, 4, RES)
	img.fill_rect(Rect2i(0, 26, RES, 4), color_pecho)
	img.fill_rect(Rect2i(0, 38, RES, 4), color_crema.darkened(0.25))
	for x in range(0, RES, 8):
		img.fill_rect(Rect2i(x, 42, 2, 22), color_ala.darkened(0.45))
	return _textura(img)


## Pluma de la cola: marrón con raquis, banda oscura y punta crema.
func _tex_pluma() -> ImageTexture:
	var img := _img_grano(color_cola, 0.06, 4, RES)
	img.fill_rect(Rect2i(0, 0, RES, 13), color_crema)
	img.fill_rect(Rect2i(0, 13, RES, 7), color_ala.darkened(0.3))
	img.fill_rect(Rect2i(0, 26, RES, 3), color_pecho)
	img.fill_rect(Rect2i(30, 20, 4, 44), color_cola.darkened(0.35))
	for x: int in [0, 60]:
		img.fill_rect(Rect2i(x, 13, 4, 51), color_cola.darkened(0.45))           # bordes: separan una pluma de otra
	return _textura(img)


## Cara con colores planos: ojos ovalados blancos y juntos y cejas negras de enfado.
func _tex_cara() -> ImageTexture:
	var n := RES * 2
	var img := _img_grano(color_pecho.lightened(0.04), 0.0, n, n)
	var c := n / 2
	for lado: int in [-1, 1]:
		_ovalo(img, Vector2(c - 0.5 + lado * 10.5, 53), Vector2(9.2, 15.0), Color.WHITE)
		_ovalo(img, Vector2(c - 0.5 + lado * 7.5, 56), Vector2(2.6, 5.0), Color("120d0a"))
		for i in 23:
			var x := c + lado * i - (1 if lado < 0 else 0)
			img.fill_rect(Rect2i(x, 41 - int(i * 0.75), 1, 11), Color("17110d"))
	return _textura(img, 1)


func _ovalo(img: Image, centro: Vector2, radio: Vector2, c: Color) -> void:
	for y in range(int(centro.y - radio.y) - 1, int(centro.y + radio.y) + 2):
		for x in range(int(centro.x - radio.x) - 1, int(centro.x + radio.x) + 2):
			if ((Vector2(x, y) - centro) / radio).length_squared() <= 1.0:
				img.set_pixel(x, y, c)
