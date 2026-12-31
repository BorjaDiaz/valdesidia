@tool
class_name Pintura
extends RefCounted
## Las telas, los plásticos y los metales de las armas, pintados como la ropa de los personajes:
## texturas pequeñas con filtro suave, grano a manchas y luz por vértice, sin brillos.
##
## Las texturas van en grises y el color lo pone el material. Se proyectan por los tres ejes, así que
## cualquier malla vale aunque no tenga coordenadas de textura.

## Repeticiones por metro de cada una
const VECES := {"grano": 6.0, "plastico": 5.0, "metal": 5.0, "madera": 7.0, "pelo": 5.0, "pluma": 7.0, "goma": 6.0, "migas": 7.0, "masa": 7.0, "barro": 1.6, "placas": 5.0}
const BASE := 0.96                 ## Gris medio de las texturas
const AVIVA := 1.12                ## El color se aviva un poco: el difuso suave lo apaga

static var _telas := {}
static var _mallas := {}


static func mat(c: Color, tela := "grano") -> StandardMaterial3D:
	var m := lisa(textura(tela))
	m.albedo_color = Color(minf(c.r * AVIVA, 1.0), minf(c.g * AVIVA, 1.0), minf(c.b * AVIVA, 1.0), c.a)
	m.uv1_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	m.uv1_scale = Vector3.ONE * (VECES[tela] as float)
	return m


## Para un dibujo hecho a medida, con las coordenadas de la malla.
static func lisa(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.vertex_color_use_as_albedo = true      # las mallas traen pintados los cantos
	m.vertex_color_is_srgb = true
	return m


## El mismo material para una malla que se va a estirar: el grano no se estira con ella.
static func estirada(m: Material, escala: Vector3) -> Material:
	var s := m as StandardMaterial3D
	if s == null or not s.uv1_triplanar:
		return m
	var otra := s.duplicate() as StandardMaterial3D
	otra.uv1_scale = s.uv1_scale * escala
	return otra


# ---------------------------------------------------------------------------
# Formas
# ---------------------------------------------------------------------------
## Tubo de `a` a `b` con los cantos redondeados y algo oscuros.
static func tubo(padre: Node3D, m: Material, a: Vector3, b: Vector3, ra: float, rb: float, lados := 12) -> MeshInstance3D:
	var malla := Vaca.malla_prisma(Color.WHITE, a, b, ra, rb, lados)
	return Radiocasete._poner(padre, malla, m, Vector3.ZERO)


## Vuelta a lo largo de -Z con las coordenadas puestas, para dibujos a medida. `perfil`: [z, radio].
## u da la vuelta (0,25 queda arriba) y v va del primer punto al último.
static func torno(padre: Node3D, m: Material, perfil: Array, lados := 14) -> MeshInstance3D:
	var anillos: Array[PackedVector3Array] = []
	for p: Array in perfil:
		var aro := PackedVector3Array()
		for k in lados:
			var a := TAU * k / lados
			aro.append(Vector3(cos(a) * p[1], sin(a) * p[1], p[0]))
		anillos.append(aro)
	var malla := Vaca.malla_facetas(Color.WHITE, anillos, Vector3(0, 0, perfil[0][0]), Vector3(0, 0, perfil[-1][0]))
	return Radiocasete._poner(padre, malla, m, Vector3.ZERO)


## Caja de juguete, con los cantos matados.
static func caja(tam: Vector3) -> Mesh:
	var clave := tam.snappedf(0.0001)
	if clave in _mallas:
		return _mallas[clave]
	var malla: Mesh
	var canto := minf(minf(tam.x, minf(tam.y, tam.z)) * 0.28, 0.012)
	if canto < 0.0012:
		var b := BoxMesh.new()
		b.size = tam
		malla = b
	else:
		var s := tam / 2.0
		var anillos: Array[PackedVector3Array] = []
		for c: Vector2 in [Vector2(-s.y, canto), Vector2(-s.y + canto, 0), Vector2(s.y - canto, 0), Vector2(s.y, canto)]:
			var x := s.x - c.y
			var z := s.z - c.y
			anillos.append(PackedVector3Array([Vector3(x, c.x, z - canto), Vector3(x - canto, c.x, z), Vector3(-x + canto, c.x, z), Vector3(-x, c.x, z - canto),
				Vector3(-x, c.x, -z + canto), Vector3(-x + canto, c.x, -z), Vector3(x - canto, c.x, -z), Vector3(x, c.x, -z + canto)]))
		malla = Vaca.malla_facetas(Color.WHITE, anillos, Vector3(0, -s.y, 0), Vector3(0, s.y, 0), [], [0.12, 0.0, 0.0, 0.12])
	_mallas[clave] = malla
	return malla


# ---------------------------------------------------------------------------
# Texturas
# ---------------------------------------------------------------------------
static func textura(tela: String) -> Texture2D:
	if not tela in _telas:
		var azar := RandomNumberGenerator.new()
		azar.seed = 1964
		var img := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
		match tela:
			"plastico":
				grano(img, azar, 8, 0.035)
				_rayones(img, azar, 9, 0.1, 9)
			"metal":
				grano(img, azar, 4, 0.05)
				for y in 64:
					_mover(img, Rect2i(0, y, 64, 1), azar.randf_range(-0.05, 0.03))
				_rayones(img, azar, 16, 0.16, 14)
			"madera":
				grano(img, azar, 4, 0.03)
				for x in 64:
					_mover(img, Rect2i(x, 0, 1, 64), -0.2 * azar.randf() * azar.randf())
			"pelo":
				grano(img, azar, 4, 0.05)
				for i in 210:
					_mover(img, Rect2i(azar.randi() % 64, azar.randi() % 64, 1, azar.randi_range(4, 9)), azar.randf_range(-0.14, 0.05))
			"pluma":
				for y in 64:
					for x in 64:
						var px := (posmod(x + (y / 16 % 2) * 8, 16) - 7.5) / 8.0
						var d := Vector2(px, (15 - y % 16) / 16.0).length()
						_gris(img, x, y, 0.99 - 0.34 * smoothstep(0.7, 1.05, d) + azar.randf_range(-0.03, 0.03))
			"migas":
				grano(img, azar, 2, 0.13)
				for i in 90:
					_mover(img, Rect2i(azar.randi() % 62, azar.randi() % 62, 2, 2), azar.randf_range(-0.3, 0.1))
			"goma":
				grano(img, azar, 4, 0.06)
			"masa":
				grano(img, azar, 8, 0.05)
			"barro":
				grano(img, azar, 4, 0.07)
				for y in range(0, 64, 5):
					_mover(img, Rect2i(0, y, 64, 1), -0.07)
			"placas":
				return placas()
			"vaca":
				img = _pellejo(azar)
			_:
				grano(img, azar, 4, 0.075)
		img.generate_mipmaps()
		_telas[tela] = ImageTexture.create_from_image(img)
	return _telas[tela]


## Manchas cuadradas que el filtro convierte en borrones, como en la ropa del Cazador.
static func grano(img: Image, azar: RandomNumberGenerator, celda: int, fuerza: float, c := Color(BASE, BASE, BASE)) -> void:
	for y in range(0, img.get_height(), celda):
		for x in range(0, img.get_width(), celda):
			var k := 1.0 + azar.randf_range(-fuerza, fuerza)
			img.fill_rect(Rect2i(x, y, celda, celda), Color(c.r * k, c.g * k, c.b * k))


## Manchas negras de vaca sobre blanco. Casan por los bordes.
static func _pellejo(azar: RandomNumberGenerator) -> Image:
	const N := 128
	var img := Image.create_empty(N, N, false, Image.FORMAT_RGB8)
	var bolas: Array[Vector3] = []
	for centro: Vector2 in [Vector2(26, 30), Vector2(88, 18), Vector2(70, 72), Vector2(14, 92), Vector2(108, 104)]:
		for i in 4:
			bolas.append(Vector3(centro.x + azar.randf_range(-11, 11), centro.y + azar.randf_range(-11, 11), azar.randf_range(6, 11)))
	for y in N:
		for x in N:
			var suma := 0.0
			for b in bolas:
				var dx := absf(x - b.x)
				var dy := absf(y - b.y)
				dx = minf(dx, N - dx)
				dy = minf(dy, N - dy)
				suma += b.z * b.z / (dx * dx + dy * dy + 1.0)
			var g := azar.randf_range(-0.03, 0.03)
			img.set_pixel(x, y, Color(0.15 + g, 0.14 + g, 0.17 + g) if suma > 1.25 else Color(BASE + g, BASE + g, BASE + g))
	return img


static func _gris(img: Image, x: int, y: int, k: float) -> void:
	img.set_pixel(x, y, Color(k, k, k))


## Aclara u oscurece un rectángulo, dando la vuelta por los bordes.
static func _mover(img: Image, r: Rect2i, k: float) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var p := Vector2i(posmod(x, img.get_width()), posmod(y, img.get_height()))
			var c := img.get_pixelv(p)
			img.set_pixelv(p, Color(c.r + k, c.g + k, c.b + k))


static func _rayones(img: Image, azar: RandomNumberGenerator, cuantos: int, fuerza: float, largo: int) -> void:
	for i in cuantos:
		var p := Vector2(azar.randi() % 64, azar.randi() % 64)
		var d := Vector2.from_angle(azar.randf_range(-0.5, 0.5))
		var k := azar.randf_range(-fuerza, fuerza * 0.6)
		for j in azar.randi_range(largo / 2, largo):
			_mover(img, Rect2i(Vector2i(p + d * j), Vector2i.ONE), k)


# ---------------------------------------------------------------------------
# Dibujos a medida. En todos, x da la vuelta (0,25 queda arriba) e y va de atrás hacia la boca.
# ---------------------------------------------------------------------------
static func _lienzo(nombre: String, ancho: int, alto: int, pintar: Callable) -> StandardMaterial3D:
	if not nombre in _telas:
		var azar := RandomNumberGenerator.new()
		azar.seed = nombre.hash()
		var img := Image.create_empty(ancho, alto, false, Image.FORMAT_RGB8)
		pintar.call(img, azar)
		img.generate_mipmaps()
		_telas[nombre] = ImageTexture.create_from_image(img)
	return lisa(_telas[nombre])


## Piel de vaca envuelta sobre la malla: `trozo` elige qué manchas caen encima.
static func vaca(trozo: Vector2, veces := Vector2.ONE) -> StandardMaterial3D:
	var m := lisa(textura("vaca"))
	m.uv1_scale = Vector3(veces.x, veces.y, 1.0)
	m.uv1_offset = Vector3(trozo.x, trozo.y, 0.0)
	return m


## Tubo de chapa verde: juntas, remaches, pintura saltada, tierra por debajo y dos rayas de estarcido.
static func bazuca() -> StandardMaterial3D:
	return _lienzo("bazuca", 128, 128, func(img: Image, azar: RandomNumberGenerator) -> void:
		var verde := Color("77843f")
		grano(img, azar, 4, 0.08, verde)
		for x in 128:
			_mover(img, Rect2i(x, 0, 1, 128), -0.09 * maxf(0.0, -sin(TAU * x / 128.0)))
		for y: int in [30, 78]:
			img.fill_rect(Rect2i(0, y, 128, 2), verde.darkened(0.45))
			_mover(img, Rect2i(0, y + 2, 128, 1), 0.08)
			for x in range(4, 128, 16):
				img.fill_rect(Rect2i(x, y + 5, 3, 3), verde.darkened(0.4))
				img.fill_rect(Rect2i(x, y + 5, 2, 2), verde.lightened(0.25))
		for x: int in [14, 46]:
			img.fill_rect(Rect2i(x, 84, 4, 24), Color("e2dfc4"))
			img.fill_rect(Rect2i(x, 92, 4, 2), verde)
		_desconchar(img, azar, 26, Color("a7a99c"), verde.darkened(0.35)))


## Bajante de obra: junta de la pieza, letras de fábrica medio borradas y churretes.
static func pvc() -> StandardMaterial3D:
	return _lienzo("pvc", 128, 128, func(img: Image, azar: RandomNumberGenerator) -> void:
		var gris := Color("b9bdc2")
		grano(img, azar, 8, 0.025, gris)
		for i in 22:
			var x := azar.randi() % 128
			var largo := azar.randi_range(12, 50)
			for j in largo:
				_mover(img, Rect2i(x, 126 - j, 2, 1), -0.1 * (1.0 - float(j) / largo))
		for x: int in [30, 94]:
			var y := 22
			while y < 104:
				var trozo := azar.randi_range(2, 6)
				img.fill_rect(Rect2i(x, y, 5, trozo), Color("4b6f9c"))
				y += trozo + 2
		img.fill_rect(Rect2i(0, 14, 128, 2), gris.darkened(0.3))
		_desconchar(img, azar, 8, gris.darkened(0.25), gris.darkened(0.4)))


## Bombona: naranja con golpes, faja blanca, etiqueta de peligro y óxido en los bordes.
static func butano() -> StandardMaterial3D:
	return _lienzo("butano", 128, 128, func(img: Image, azar: RandomNumberGenerator) -> void:
		var naranja := Color("f0741a")
		grano(img, azar, 4, 0.06, naranja)
		img.fill_rect(Rect2i(0, 52, 128, 15), Color("efece2"))
		img.fill_rect(Rect2i(0, 51, 128, 1), naranja.darkened(0.4))
		img.fill_rect(Rect2i(0, 67, 128, 1), naranja.darkened(0.4))
		for x: int in [22, 86]:
			for j in 18:      # rombo de fuego
				var w := 9 - absi(j - 9)
				img.fill_rect(Rect2i(x - w, 84 + j, w * 2 + 1, 1), Color("c8261c"))
			img.fill_rect(Rect2i(x - 1, 89, 3, 7), Color("f4efe0"))
		_desconchar(img, azar, 20, Color("8a4a22"), Color("5e2f18"))
		for x in 128:
			for y: int in [0, 126]:
				_mover(img, Rect2i(x, y, 1, 2), -0.12 - 0.14 * azar.randf()))


## Cañón de la churrera: rayas de feria con la pintura saltada.
static func rayas() -> StandardMaterial3D:
	return _lienzo("rayas", 64, 128, func(img: Image, azar: RandomNumberGenerator) -> void:
		var rojo := Color("d23a32")
		var crema := Color("f7ecd4")
		for y in 128:
			for x in 64:
				img.set_pixel(x, y, (rojo if posmod(y + x, 32) < 16 else crema).darkened(azar.randf_range(0.0, 0.06)))
		for y: int in [0, 125]:
			_mover(img, Rect2i(0, y, 64, 3), -0.16)
		_desconchar(img, azar, 16, Color("a9a7a2"), Color("6d2a26")))


## Plástico de bazar de dos mitades: rebaba de la junta, tornillos y roces.
static func juguete(c: Color) -> StandardMaterial3D:
	return _lienzo("juguete" + c.to_html(), 64, 64, func(img: Image, azar: RandomNumberGenerator) -> void:
		grano(img, azar, 8, 0.03, c)
		for x: int in [15, 47]:
			img.fill_rect(Rect2i(x, 0, 1, 64), c.darkened(0.35))
			_mover(img, Rect2i(x + 1, 0, 1, 64), 0.12)
		for x: int in [5, 25, 37, 57]:
			for y: int in [12, 50]:
				img.fill_rect(Rect2i(x, y, 3, 3), c.darkened(0.45))
				img.set_pixel(x + 1, y + 1, c.lightened(0.3))
		for y: int in [0, 62]:
			_mover(img, Rect2i(0, y, 64, 2), -0.1)
		_rayones(img, azar, 7, 0.12, 9))


## Carcasa blanca de laboratorio con placas, juntas y rozaduras.
static func placas() -> Texture2D:
	_lienzo("placas", 64, 64, func(img: Image, azar: RandomNumberGenerator) -> void:
		grano(img, azar, 8, 0.02)
		for r: Rect2i in [Rect2i(0, 0, 64, 1), Rect2i(0, 0, 1, 64), Rect2i(36, 0, 1, 40), Rect2i(0, 40, 64, 1), Rect2i(18, 40, 1, 24)]:
			_mover(img, r, -0.3)
			_mover(img, Rect2i(r.position + Vector2i.ONE, r.size), 0.04)
		for p: Vector2i in [Vector2i(4, 4), Vector2i(31, 4), Vector2i(4, 34), Vector2i(58, 34), Vector2i(58, 58), Vector2i(22, 58)]:
			_mover(img, Rect2i(p, Vector2i(2, 2)), -0.35)
		_rayones(img, azar, 9, 0.12, 8))
	return _telas["placas"]


## Pintura saltada: cada desconchón lleva su borde oscuro.
static func _desconchar(img: Image, azar: RandomNumberGenerator, cuantos: int, dentro: Color, borde: Color) -> void:
	for i in cuantos:
		var r := Rect2i(azar.randi() % (img.get_width() - 8), azar.randi() % (img.get_height() - 8), azar.randi_range(1, 5), azar.randi_range(1, 4))
		img.fill_rect(Rect2i(r.position + Vector2i(0, 1), r.size + Vector2i.ONE), borde)
		img.fill_rect(r, dentro)
