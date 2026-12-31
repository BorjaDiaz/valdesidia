@tool
class_name Abuelo
extends RefCounted
## El muñeco del abuelo: boina, bigote, pantalón por el pecho y silla de playa. Está hecho con el mismo
## torno, las mismas telas y la misma cara pintada que el Cazador (modelos/personaje_adulto_64.gd).
##
## Sentado en el origen, mirando a +Z. Las patas de la silla llegan a -ALTO y el respaldo, a -FONDO.
## Las posturas se ponen en cada fotograma: colgar(), dormir(), apretar(), agarrarse() y volar().

const ALTO := 0.17
const FONDO := 0.15
const PIEL := Color("dba07a")
const PANTALON := Color("6a5a42")
const CAMISA := Color("dfe0dc")
const RAYA := Color("9fb0c6")
const TIRANTES := Color("8c2f3a")
const PELO := Color("dcdad4")
const BOINA := Color("26252e")
const CUERO := Color("3a2a1e")
const TUBO := Color("c3c9d0")
const ALPARGATA := Color("3f5a8c")
const ROJO := Color(1.0, 0.36, 0.3)

static var _molde: PackedScene          ## El muñeco ya hecho, para copiarlo
static var _caras: Array[Texture2D] = []   ## Dormido y despierto


static func dibujar() -> Node3D:
	if _molde == null:
		var hecho := _hacer()
		for trozo in hecho.find_children("*", "", true, false):
			trozo.owner = hecho
		_molde = PackedScene.new()
		_molde.pack(hecho)
		hecho.free()
	var t := _molde.instantiate() as Node3D
	# Cada uno se pone colorado por su cuenta
	for m: MeshInstance3D in t.get_node("Cuerpo/Cabeza/Piel").get_children():
		m.material_override = m.mesh.surface_get_material(0).duplicate()
	return t


static func _hacer() -> Node3D:
	var s := PersonajeAdulto64.new()        # solo por su torno y sus telas: no entra en la escena
	s._azar.seed = 1998
	var telas := {
		"pantalon": s._material(s._tex_grano(PANTALON, 0.1, 2)),
		"culera": s._material(s._tex_grano(PANTALON.darkened(0.1), 0.1, 2)),
		"camisa": s._material(_tex_camisa(s, true)),
		"manga": s._material(_tex_camisa(s, false)),
		"cuero": s._material(s._tex_grano(CUERO, 0.12, 4)),
		"piel": s._material(s._tex_grano(PIEL, 0.03, 8)),
		"nariz": s._material(s._tex_grano(PIEL.darkened(0.08).lerp(Color("d0705c"), 0.35), 0.03, 8)),
		"pelo": s._material(s._tex_grano(PELO, 0.07, 4)),
		"boina": s._material(s._tex_grano(BOINA, 0.14, 4)),
		"zapatilla": s._material(s._tex_grano(ALPARGATA, 0.12, 4)),
		"suela": s._material(s._tex_grano(Color("c9b083"), 0.12, 4)),
	}
	_caras = [_tex_cara(s, false), _tex_cara(s, true)]
	telas.cara = s._material(_caras[0])
	telas.cara.texture_repeat = false
	var t := Node3D.new()
	t.name = "Abuelo"
	_silla(t)
	var cuerpo := Node3D.new()
	cuerpo.name = "Cuerpo"
	t.add_child(cuerpo)
	# El torno tiene el frente en -Z y el abuelo mira a +Z
	var vuelta := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	# Pantalón hasta el pecho, con el cinturón donde ya no hay cintura
	s._malla(cuerpo, "Pantalon", telas.pantalon, func(st: SurfaceTool) -> void:
		s._torno(st, [Vector2(0, -0.035), Vector2(0.09, -0.032), Vector2(0.116, 0.02), Vector2(0.12, 0.075), Vector2(0.106, 0.152)], 10, 0.9, vuelta))
	s._malla(cuerpo, "Culera", telas.culera, func(st: SurfaceTool) -> void:
		for lado: float in [-1.0, 1.0]:
			s._torno(st, s._esfera(0.062, 0.06, 5), 8, 0.9, Transform3D(Basis(), Vector3(0.05 * lado, 0.03, -0.055))))
	s._malla(cuerpo, "Cinturon", telas.cuero, func(st: SurfaceTool) -> void:
		s._torno(st, [Vector2(0.1, 0.143), Vector2(0.111, 0.144), Vector2(0.109, 0.166), Vector2(0.098, 0.167)], 10, 0.9, vuelta))
	Radiocasete._caja(cuerpo, Desatascador._color(Color("d9b23a")), Vector3(0.03, 0.024, 0.008), Vector3(0, 0.155, 0.097))
	s._malla(cuerpo, "Camisa", telas.camisa, func(st: SurfaceTool) -> void:
		s._torno(st, [Vector2(0.101, 0.155), Vector2(0.104, 0.185), Vector2(0.086, 0.222), Vector2(0.05, 0.245)], 10, 0.88, vuelta))
	for lado: float in [-1.0, 1.0]:
		_pierna(s, telas, cuerpo, lado)
		_brazo(s, telas, cuerpo, lado)
	_cabeza(s, telas, cuerpo, vuelta)
	s.free()
	# Es un muñeco: lleva la etiqueta de lavar cosida al culo y una anilla con cordel en la espalda
	Radiocasete._caja(cuerpo, Desatascador._color(Color("f7f7f2")), Vector3(0.036, 0.05, 0.004), Vector3(0.075, 0.0, -0.1)).rotation = Vector3(0.5, 0, 0.3)
	Radiocasete._palo(cuerpo, Desatascador._color(PELO), Vector3(0, 0.185, -0.08), Vector3(0.0, 0.14, -0.118), 0.005)
	var anilla := TorusMesh.new()
	anilla.inner_radius = 0.014
	anilla.outer_radius = 0.022
	anilla.rings = 10
	anilla.ring_segments = 5
	Radiocasete._poner(cuerpo, anilla, Desatascador._color(Color("e8c23a")), Vector3(0, 0.12, -0.122)).rotation.x = PI / 2.0
	return t


## De pie y en la silla, para recogerlos y para el campo de pruebas.
static func suelto() -> Node3D:
	var t := Node3D.new()
	var uno := dibujar()
	colgar(uno, 0.0, 0.0)
	uno.scale = Vector3.ONE * 0.95
	uno.position = Vector3(-0.2, 0.0, 0.0)
	uno.rotation.y = 0.2
	t.add_child(uno)
	var otro := dibujar()
	dormir(otro, 0.4)
	otro.scale = Vector3.ONE * 0.95
	otro.position = Vector3(0.2, 0.0, 0.0)
	otro.rotation.y = -0.2
	t.add_child(otro)
	return t


static func _silla(t: Node3D) -> void:
	var s := Node3D.new()
	s.name = "Silla"
	t.add_child(s)
	var tubo := Desatascador._color(TUBO)
	for lado: float in [-1.0, 1.0]:
		var x := 0.135 * lado
		Radiocasete._palo(s, tubo, Vector3(x, -ALTO, 0.12), Vector3(x, 0.0, -0.1), 0.013)
		Radiocasete._palo(s, tubo, Vector3(x, -ALTO, -0.12), Vector3(x, 0.0, 0.12), 0.013)
		Radiocasete._palo(s, tubo, Vector3(x, -0.005, 0.13), Vector3(x, -0.005, -0.11), 0.013)
		Radiocasete._palo(s, tubo, Vector3(x, 0.0, -0.105), Vector3(x, 0.27, -FONDO + 0.006), 0.013)
		Radiocasete._palo(s, tubo, Vector3(x, 0.1, -0.12), Vector3(x, 0.1, 0.1), 0.013)
		Radiocasete._palo(s, tubo, Vector3(x, 0.1, 0.1), Vector3(x, 0.0, 0.12), 0.013)
	Radiocasete._palo(s, tubo, Vector3(-0.135, 0.27, -FONDO + 0.006), Vector3(0.135, 0.27, -FONDO + 0.006), 0.013)
	# Lona de rayas
	for i in 7:
		var tela := Desatascador._color(Color("f4ead0") if i % 2 else Color("2f8f6b"))
		var x := -0.111 + 0.037 * i
		Radiocasete._caja(s, tela, Vector3(0.037, 0.008, 0.23), Vector3(x, -0.006, 0.01))
		var respaldo := Radiocasete._caja(s, tela, Vector3(0.037, 0.24, 0.008), Vector3(x, 0.145, -0.124))
		respaldo.rotation.x = -0.14


static func _pierna(s: PersonajeAdulto64, telas: Dictionary, cuerpo: Node3D, lado: float) -> void:
	var p := s._pivote(cuerpo, "PiernaD" if lado > 0.0 else "PiernaI", Vector3(0.052 * lado, 0.035, 0.04))
	# El muslo sale hacia delante, sentado
	s._malla(p, "Muslo", telas.pantalon, func(st: SurfaceTool) -> void:
		s._torno(st, [Vector2(0, -0.145), Vector2(0.03, -0.138), Vector2(0.044, -0.112), Vector2(0.05, -0.04), Vector2(0.052, 0.01), Vector2(0, 0.035)], 7, 1.0,
				Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO)))
	var bajo := s._pivote(p, "Bajo", Vector3(0.008 * lado, 0.0, 0.108))
	s._malla(bajo, "Pernera", telas.pantalon, func(st: SurfaceTool) -> void:
		s._torno(st, [Vector2(0.03, -0.128), Vector2(0.041, -0.126), Vector2(0.041, -0.05), Vector2(0.042, 0.0), Vector2(0, 0.036)], 7))
	s._malla(bajo, "Calcetin", telas.pelo, func(st: SurfaceTool) -> void:
		s._torno(st, [Vector2(0.024, -0.17), Vector2(0.025, -0.12)], 7))
	s._malla(bajo, "Zapatilla", telas.zapatilla, func(st: SurfaceTool) -> void:
		s._torno(st, [Vector2(0.041, -0.194), Vector2(0.041, -0.176), Vector2(0.03, -0.158), Vector2(0, -0.152)], 8, 1.55, Transform3D(Basis(), Vector3(0, 0, 0.02))))
	s._malla(bajo, "Suela", telas.suela, func(st: SurfaceTool) -> void:
		s._torno(st, [Vector2(0, -0.206), Vector2(0.044, -0.206), Vector2(0.044, -0.192), Vector2(0.036, -0.19)], 8, 1.55, Transform3D(Basis(), Vector3(0, 0, 0.02))))


static func _brazo(s: PersonajeAdulto64, telas: Dictionary, cuerpo: Node3D, lado: float) -> void:
	var b := s._pivote(cuerpo, "BrazoD" if lado > 0.0 else "BrazoI", Vector3(0.09 * lado, 0.198, 0.0))
	s._malla(b, "Manga", telas.manga, func(st: SurfaceTool) -> void:
		s._torno(st, [Vector2(0.03, -0.086), Vector2(0.033, -0.045), Vector2(0.035, -0.005), Vector2(0.025, 0.026), Vector2(0, 0.034)], 7))
	# Remangado
	s._malla(b, "Vuelta", telas.pelo, func(st: SurfaceTool) -> void:
		s._torno(st, [Vector2(0.022, -0.096), Vector2(0.036, -0.094), Vector2(0.037, -0.074), Vector2(0.03, -0.07)], 7))
	var bajo := s._pivote(b, "Bajo", Vector3(0.0, -0.085, 0.0))
	s._malla(bajo, "Antebrazo", telas.piel, func(st: SurfaceTool) -> void:
		s._torno(st, [Vector2(0.019, -0.07), Vector2(0.024, -0.03), Vector2(0.024, 0.0), Vector2(0, 0.018)], 7)
		# Mano de manopla, como la del Cazador: palma en bloque y pulgar
		s._torno(st, [Vector2(0, -0.127), Vector2(0.02, -0.123), Vector2(0.031, -0.1), Vector2(0.026, -0.07), Vector2(0, -0.064)], 6, 1.15)
		s._torno(st, s._esfera(0.011, 0.021, 3), 5, 1.0, Transform3D(Basis.from_euler(Vector3(-0.3, 0, 0.45 * lado)), Vector3(-0.026 * lado, -0.092, 0.019))))


static func _cabeza(s: PersonajeAdulto64, telas: Dictionary, cuerpo: Node3D, vuelta: Transform3D) -> void:
	var c := s._pivote(cuerpo, "Cabeza", Vector3(0, 0.226, 0.0))
	# Lo que se pone colorado al apretar
	var piel := s._pivote(c, "Piel", Vector3.ZERO)
	s._malla(piel, "Craneo", telas.cara, func(st: SurfaceTool) -> void:
		s._torno(st, [Vector2(0, 0), Vector2(0.092, 0), Vector2(0.113, 0.038), Vector2(0.115, 0.2)], 8, 0.96, vuelta, 2.0, true))
	s._malla(piel, "Nariz", telas.nariz, func(st: SurfaceTool) -> void:
		s._torno(st, [Vector2(0, -0.03), Vector2(0.024, -0.024), Vector2(0.03, -0.006), Vector2(0.014, 0.03), Vector2(0, 0.036)], 6, 1.05, Transform3D(vuelta.basis, Vector3(0, 0.083, 0.112))))
	s._malla(piel, "Orejas", telas.piel, func(st: SurfaceTool) -> void:
		for lado: float in [-1.0, 1.0]:
			s._torno(st, s._esfera(0.024, 0.036, 4), 6, 0.5, Transform3D(Basis.from_euler(Vector3(0, -0.5 * lado, -0.2 * lado)), Vector3(0.118 * lado, 0.085, -0.008))))
	var boca := Gallina._bulto(c, Croqueta.luz(Color("4a1c1a")), Vector3(0.028, 0.022, 0.006), Vector3(0, 0.026, 0.0965))
	boca.name = "Boca"
	s._malla(c, "Boina", telas.boina, func(st: SurfaceTool) -> void:
		var ladeada := Transform3D(Basis.from_euler(Vector3(-0.06, 0, -0.1)), Vector3(0.006, 0, -0.004))
		s._torno(st, [Vector2(0.11, 0.158), Vector2(0.122, 0.158), Vector2(0.123, 0.178), Vector2(0.158, 0.198), Vector2(0.155, 0.22), Vector2(0.085, 0.245), Vector2(0, 0.25)], 12, 0.97, ladeada)
		s._torno(st, [Vector2(0.007, 0.246), Vector2(0.005, 0.274), Vector2(0, 0.276)], 5, 1.0, ladeada))


## Camisa de rayas finas. La del cuerpo lleva pintados los tirantes, por delante y por detrás.
static func _tex_camisa(s: PersonajeAdulto64, con_tirantes: bool) -> ImageTexture:
	var n := 128
	var img := s._img_grano(CAMISA, 0.05, 4, n)
	for x in range(0, n, 8):
		img.fill_rect(Rect2i(x, 0, 2, n), RAYA)
	if con_tirantes:
		img.fill_rect(Rect2i(n / 2 - 1, 0, 3, n), CAMISA.darkened(0.25))
		for x: int in [n / 2 - 15, n / 2 + 9, 9, n - 15]:
			img.fill_rect(Rect2i(x - 1, 0, 8, n), TIRANTES.darkened(0.45))
			img.fill_rect(Rect2i(x, 0, 6, n), TIRANTES)
	return s._textura(img)


## Pintada como la del Cazador, pero de viejo: cejas y bigote blancos, ojeras y arrugas.
static func _tex_cara(s: PersonajeAdulto64, despierto: bool) -> ImageTexture:
	var n := 128
	var c := n / 2
	var img := s._img_grano(PIEL, 0.0, n, n)
	var arruga := PIEL.darkened(0.24)
	for y in n:
		for x in n:
			var dx := absf(x - c + 0.5)
			if dx > 47.0 and y < 88:
				img.set_pixel(x, y, s._tono(PELO, s._azar.randf_range(-0.12, 0.02)))
	for lado: int in [-1, 1]:
		var ojo := Vector2(c - 0.5 + lado * 9.5, 52)
		s._ovalo(img, ojo + Vector2(0, 3), Vector2(9.2, 14.5), PIEL.darkened(0.13))         # ojeras
		if despierto:
			s._ovalo(img, ojo, Vector2(8.2, 13.0), Color.WHITE)
			s._ovalo(img, ojo + Vector2(-lado * 2.4, 2), Vector2(1.9, 4.0), Color("120d0a"))
		else:
			s._ovalo(img, ojo, Vector2(8.2, 13.0), PIEL.darkened(0.06))
			for i in range(-8, 9):
				img.fill_rect(Rect2i(int(ojo.x) + i, 60 - int(i * i * 0.07), 1, 3), Color("4a2a20"))
		for i in 20:
			var x := c + lado * (i + 2) - (1 if lado < 0 else 0)
			var y := (30 if despierto else 35) + int(i * i * 0.022)
			img.fill_rect(Rect2i(x, y - 1, 1, 11 - i / 5), PELO.darkened(0.3))
			img.fill_rect(Rect2i(x, y, 1, 9 - i / 5), PELO)                                # cejas de viejo
		for i in 26:                                                                         # bigotazo
			var x := c + lado * i - (1 if lado < 0 else 0)
			var y := 83 + int(i * i * 0.022)
			img.fill_rect(Rect2i(x, y - 1, 1, 17 - int(i * 0.42)), PELO.darkened(0.3))
			img.fill_rect(Rect2i(x, y, 1, 15 - int(i * 0.42)), PELO)
		for i in 9:                                                                          # patas de gallo y mofletes
			img.fill_rect(Rect2i(c + lado * (24 + i), 50 - i / 2, 1, 2), arruga)
			img.fill_rect(Rect2i(c + lado * (24 + i), 57 + i / 2, 1, 2), arruga)
			img.fill_rect(Rect2i(c + lado * (30 + i / 3), 76 + i * 2, 2, 2), arruga)
	return s._textura(img, 1)


# ---------------------------------------------------------------------------
# Posturas
# ---------------------------------------------------------------------------
## De trapo, sin silla: brazos y piernas sueltos. `k` de 0 a 1 es lo cerca que está de reventar.
static func colgar(a: Node3D, k: float, reloj: float) -> void:
	(a.get_node("Silla") as Node3D).visible = false
	var tiembla := 0.09 * k * sin(reloj * 55.0)
	_cara(a, true, k, 0.25 + 1.2 * k)
	var cuerpo := a.get_node("Cuerpo") as Node3D
	cuerpo.transform = Transform3D(Basis.from_scale(Vector3(1.0 + 0.45 * k + tiembla, 1.0 + 0.1 * k, 1.0 + 0.45 * k + tiembla)), Vector3.ZERO)
	(cuerpo.get_node("Cabeza") as Node3D).rotation = Vector3(0.06 * sin(reloj * 2.9), 0, 0.09 * sin(reloj * 2.1) + tiembla)
	var mece := 0.12 * sin(reloj * 2.5)
	_miembros(a, Vector3(-0.15 + mece, 0, 0.55 + 0.7 * k), Vector3(-0.35, 0, 0.1), Vector3(1.25 + mece, 0.15 + 0.4 * k, 0), Vector3(0.1 - mece, 0, 0))


## `aire` va de 0 a 1 en cada ronquido: coge aire hasta 0,45 y lo suelta silbando.
static func dormir(a: Node3D, aire: float) -> void:
	var lleno := sin(clampf(aire / 0.45, 0.0, 1.0) * PI / 2.0) if aire < 0.45 else 1.0 - smoothstep(0.45, 0.95, aire)
	_cara(a, false, 0.0, 0.35 + 1.0 * lleno)
	var cuerpo := a.get_node("Cuerpo") as Node3D
	cuerpo.transform = Transform3D(Basis.from_scale(Vector3(1.0 + 0.05 * lleno, 1.0 + 0.03 * lleno, 1.0 + 0.09 * lleno)), Vector3.ZERO)
	(cuerpo.get_node("Cabeza") as Node3D).rotation = Vector3(0.3 - 0.45 * lleno, 0.12, -0.2 + 0.05 * lleno)
	_miembros(a, Vector3(-0.35, 0, -0.1), Vector3(-1.1, 0, -0.95), Vector3(0, 0.12, 0), Vector3.ZERO)


## Levanta una nalga y aprieta. `k` de 0 a 1.
static func apretar(a: Node3D, k: float, reloj: float) -> void:
	var tiembla := 0.05 * k * sin(reloj * 61.0)
	_cara(a, true, k, 0.2)
	var cuerpo := a.get_node("Cuerpo") as Node3D
	cuerpo.transform = Transform3D(Basis.from_euler(Vector3(0.12, 0, 0.55 * minf(k * 2.5, 1.0) + tiembla)), Vector3(-0.03, 0.035, 0) * minf(k * 2.5, 1.0))
	(cuerpo.get_node("Cabeza") as Node3D).rotation = Vector3(-0.12, 0, -0.3 * minf(k * 2.5, 1.0) - tiembla * 2.0)
	_miembros(a, Vector3(-0.5, 0, 0.5), Vector3(-0.9, 0, 0), Vector3(-0.25 * k, 0.2, 0), Vector3(-0.3 * k, 0, 0))


## Abrazado a lo que tenga delante, sin silla. `k` de 0 a 1 es lo que le queda para soltarlo.
static func agarrarse(a: Node3D, k: float, reloj: float) -> void:
	(a.get_node("Silla") as Node3D).visible = false
	var empuja := absf(sin(reloj * (5.0 + 5.0 * k)))
	var tiembla := 0.06 * k * sin(reloj * 57.0)
	_cara(a, true, k, 0.25 + 0.5 * empuja * k)
	var cuerpo := a.get_node("Cuerpo") as Node3D
	cuerpo.transform = Transform3D(Basis.from_euler(Vector3(-0.1 + 0.28 * empuja, 0, tiembla)).scaled(Vector3(1.0 + 0.22 * k, 1.0, 1.0 + 0.22 * k)), Vector3.ZERO)
	(cuerpo.get_node("Cabeza") as Node3D).rotation = Vector3(-0.35, 0.9 * sin(reloj * 2.6), tiembla * 2.0)
	_miembros(a, Vector3(-1.5, 0, 0.45), Vector3(-0.1, 0, -0.75), Vector3(0.15, 0.75, 0), Vector3(-0.2, 0, -0.5))


## Por los aires, espatarrado.
static func volar(a: Node3D, reloj: float) -> void:
	_cara(a, true, 0.0, 1.5)
	(a.get_node("Cuerpo") as Node3D).transform = Transform3D.IDENTITY
	(a.get_node("Cuerpo/Cabeza") as Node3D).rotation = Vector3(-0.25, 0, 0.2 * sin(reloj * 15.0))
	var agita := 0.5 * sin(reloj * 22.0)
	_miembros(a, Vector3(-0.4 + agita, 0, 2.3), Vector3(-0.3, 0, 0.2), Vector3(-0.5 - agita * 0.6, 0.45, 0), Vector3(-0.7 + agita, 0, 0))


## Ángulos del lado derecho; el izquierdo sale del revés.
static func _miembros(a: Node3D, brazo: Vector3, codo: Vector3, pierna: Vector3, rodilla: Vector3) -> void:
	for lado: String in ["D", "I"]:
		var s := Vector3(1, 1, 1) if lado == "D" else Vector3(1, -1, -1)
		var b := a.get_node("Cuerpo/Brazo" + lado) as Node3D
		b.rotation = brazo * s
		(b.get_node("Bajo") as Node3D).rotation = codo * s
		var p := a.get_node("Cuerpo/Pierna" + lado) as Node3D
		p.rotation = pierna * s
		(p.get_node("Bajo") as Node3D).rotation = rodilla * s


static func _cara(a: Node3D, despierto: bool, rojo: float, boca: float) -> void:
	var c := a.get_node("Cuerpo/Cabeza") as Node3D
	(c.get_node("Boca") as Node3D).scale = Vector3(0.026, 0.016 * boca, 0.006)
	for m in c.get_node("Piel").get_children():
		var material := (m as MeshInstance3D).material_override as StandardMaterial3D
		material.albedo_color = Color.WHITE.lerp(ROJO, rojo)
		if m.name == &"Craneo":
			material.albedo_texture = _caras[int(despierto)]
