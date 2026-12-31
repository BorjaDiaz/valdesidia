@tool
class_name Manu64
extends Nino64
## Manu, el de familia pobre: la boina, la rebeca y las zapatillas son heredadas de su abuelo, y de tanto llevarlas
## se le han puesto sus gestos. El palillo es para que parezca que ha comido.

func _init() -> void:
	color_parka = Color("8a5f38")
	color_marino = Color("5f3f24")
	color_ribete = Color("6d4a2b")
	color_guantes = Color("dfa583")
	color_pantalon = Color("565a60")
	color_botas = Color("4a5a78")
	color_piel = Color("dfa583")
	color_pelo = Color("2a1d18")


func _telas() -> void:
	_mat.guante = _mat.piel                      # sin guantes
	_mat.camisa = _material(_tex_cuadros(Color("d9dcd2"), Color("4f7a9c"), Color("b04a3c")))
	_mat.parka = _material(_tex_rebeca())
	_mat.manga = _material(_tex_punto(color_parka, 8, 0))
	_mat.ribete = _material(_tex_punto(color_ribete, 4, 0))
	_mat.bota = _material(_tex_zapatilla())
	_mat.bota.uv1_scale = Vector3(3, 1, 1)
	_mat.boina = _material(_tex_grano(Color("2c2b35"), 0.14, 4))
	_mat.palillo = _material(_tex_grano(Color("e6cd95"), 0.05, 4))


func _vestir() -> void:
	# Barriga: el mismo cuerpo, más ancho y más hondo
	for pieza: String in ["Parka", "Bajo"]:
		(_cuerpo.get_node(pieza) as Node3D).scale = Vector3(1.15, 1.0, 1.24)
	_sombra.mesh = _sombra.mesh.duplicate()
	(_sombra.mesh as PlaneMesh).size *= 1.14
	_malla(_cuerpo, "Cuello", _mat.camisa, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.25, 0.3), Vector2(0.338, 0.33), Vector2(0.325, 0.4), Vector2(0.27, 0.45)], 12, 0.98))
	# Papada y mofletes
	_malla(_cabeza, "Mofletes", _mat.piel, func(st: SurfaceTool) -> void:
		_torno(st, _esfera(0.3, 0.1, 5), 12, 0.96, Transform3D(Basis(), Vector3(0, 0.07, -0.05))))
	_malla(_cabeza, "Boina", _mat.boina, func(st: SurfaceTool) -> void:
		var t := Transform3D(Basis.from_euler(Vector3(0.1, 0, -0.1)), Vector3(0.012, 0.03, 0))
		_torno(st, [Vector2(0.42, 0.44), Vector2(0.45, 0.445), Vector2(0.455, 0.49), Vector2(0.54, 0.555), Vector2(0.53, 0.63), Vector2(0.38, 0.71), Vector2(0, 0.735)], 14, 0.96, t)
		_torno(st, [Vector2(0.026, 0.72), Vector2(0.018, 0.8), Vector2(0, 0.805)], 6, 1.0, t))
	_malla(_cabeza, "Palillo", _mat.palillo, func(st: SurfaceTool) -> void:
		_palo(st, Vector3(0.045, 0.122, -0.33), Vector3(0.13, 0.098, -0.5), 0.0075, 4))


func _postura(time: float, state: String) -> void:
	var detras := state in ["idle", "walk"]
	for lado: float in [-1.0, 1.0]:
		var brazo := _brazo_i if lado < 0.0 else _brazo_d
		brazo.position = Vector3(0.333 * lado, 0.28, -0.02)
		if detras:
			# Manos a la espalda, inspeccionando la obra
			brazo.position = Vector3(0.3 * lado, 0.27, 0.13)
			brazo.basis = Basis(Quaternion(Vector3.DOWN, Vector3(-0.2 * lado, -0.15, 0.27).normalized())).scaled_local(Vector3(1, 1.5, 1))
		else:
			brazo.scale = Vector3.ONE
	if state == "idle":
		_cuerpo.rotation.x = 0.05 + 0.02 * sin(time * 1.3)
		var no := _pulso(fposmod(time, 4.6), 2.8, 0.9)      # mira la obra y dice que no
		_cabeza.rotation.y = no * 0.16 * sin(time * 8.0)


func _tex_cara() -> ImageTexture:
	var img := _img_cara(0.42, 0.0, 10, Vector2(0, 2))
	var c := RES
	for i in 14:                                        # boca de "esto con un buen cemento no pasa"
		img.fill_rect(Rect2i(c - 7 + i, 104 + int(absf(i - 6.5) * 0.4), 1, 3), Color("6a2f26"))
	return _textura(img, 1)


func _tex_rebeca() -> ImageTexture:
	var n := RES * 2
	var img := _img_grano(color_parka, 0.05, 2, n)
	for x in range(0, n, 8):
		for y in n:
			img.set_pixel(x, y, color_parka.darkened(0.22))
	var c := n / 2
	# Pico de la rebeca, con la camisa debajo
	for y in 58:
		var medio := int((58 - y) * 0.36)
		img.fill_rect(Rect2i(c - medio - 4, y, medio * 2 + 8, 1), color_ribete)
		for x in range(c - medio, c + medio):
			var cuadro := int(x % 12 < 5) + int(y % 12 < 5)
			img.set_pixel(x, y, Color("d9dcd2").lerp(Color("4f7a9c"), cuadro * 0.42))
	img.fill_rect(Rect2i(c - 4, 58, 8, n - 58), color_ribete)
	for y: int in [66, 86, 106]:
		_ovalo(img, Vector2(c - 0.5, y), Vector2(1.9, 5.5), Color("d9c08a"))
	for lado: int in [-1, 1]:
		img.fill_rect(Rect2i(c + lado * 24 - 9, 88, 18, 22), color_marino)
	return _textura(img)


func _tex_zapatilla() -> ImageTexture:
	var img := _tex_cuadros(color_botas, Color("2b3550"), Color("d9c58a"), 16).get_image()
	img.resize(RES, RES)
	img.clear_mipmaps()
	img.fill_rect(Rect2i(0, 54, RES, 10), Color("cdb98c"))
	return _textura(img)
