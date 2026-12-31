@tool
class_name Lucia64
extends Nino64
## Lucía, la mandona: gafas, trenzas, trenca y la carpeta de gomas que no suelta. Quieta, te señala con el dedo.

func _init() -> void:
	color_parka = Color("2f7050")
	color_marino = Color("1d4a36")
	color_ribete = Color("e9d9b0")
	color_guantes = Color("8e2f4a")
	color_pantalon = Color("7c2b40")
	color_botas = Color("4a2a20")
	color_piel = Color("e9b48f")
	color_pelo = Color("6d3b1e")


func _telas() -> void:
	_mat.parka = _material(_tex_trenca())
	_mat.manga = _material(_tex_grano(color_parka, 0.09, 4))
	_mat.falda = _material(_tex_cuadros(Color("8e2f4a"), Color("3a1c33"), Color("e8c25a"), 32))
	_mat.falda.uv1_scale = Vector3(8, 0.7, 1)
	_mat.pelo = _material(_tex_pelo(color_pelo))
	_mat.goma = _material(_tex_grano(Color("e0503c"), 0.06, 4))
	_mat.montura = _material(_tex_grano(Color("2a1a22"), 0.05, 4))
	_mat.carpeta = _material(_tex_carpeta())


func _vestir() -> void:
	(_cuerpo.get_node("Bajo") as Node3D).free()
	_malla(_cuerpo, "Falda", _mat.falda, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.3, -0.088), Vector2(0.392, -0.085), Vector2(0.378, 0.0), Vector2(0.34, 0.06)], 14, 0.86))
	# La capucha, caída: hace de cuello
	_malla(_cuerpo, "Capucha", _mat.manga, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.24, 0.3), Vector2(0.33, 0.325), Vector2(0.345, 0.385), Vector2(0.27, 0.45)], 12, 0.92)
		_bola_en(st, Vector3(0, 0.33, 0.27), 0.2, 0.13, Vector3(0.35, 0, 0), 0.6, 10))

	_malla(_cabeza, "Pelo", _mat.pelo, func(st: SurfaceTool) -> void:
		_casquete(st, 0.3, 0.36)
		for lado: float in [-1.0, 1.0]:
			# Flequillo abierto por la raya
			_bola_en(st, Vector3(0.15 * lado, 0.565, -0.3), 0.17, 0.062, Vector3(0.42, -0.42 * lado, -0.42 * lado), 0.55)
			for i in 4:                                 # trenza
				_bola_en(st, Vector3((0.4 + 0.012 * i) * lado, 0.2 - 0.095 * i, -0.06 - 0.03 * i),
						0.074 - 0.007 * i, 0.066, Vector3(0, 0, 0.35 * (1 if i % 2 else -1))))
	_malla(_cabeza, "Gomas", _mat.goma, func(st: SurfaceTool) -> void:
		for lado: float in [-1.0, 1.0]:
			_bola_en(st, Vector3(0.445 * lado, -0.142, -0.163), 0.052, 0.026))
	_malla(_cabeza, "Puntas", _mat.pelo, func(st: SurfaceTool) -> void:
		for lado: float in [-1.0, 1.0]:
			_bola_en(st, Vector3(0.45 * lado, -0.19, -0.172), 0.042, 0.055))
	_malla(_cabeza, "Gafas", _mat.montura, func(st: SurfaceTool) -> void:
		for lado: float in [-1.0, 1.0]:
			var t := Transform3D(Basis(Vector3.UP, -0.2 * lado) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.094 * lado, 0.272, -0.405))
			_torno(st, [Vector2(0.078, -0.01), Vector2(0.096, -0.01), Vector2(0.096, 0.01), Vector2(0.078, 0.01), Vector2(0.078, -0.01)], 14, 1.0, t)
			_palo(st, Vector3(0.18 * lado, 0.285, -0.385), Vector3(0.4 * lado, 0.3, -0.16), 0.01)
		_palo(st, Vector3(-0.012, 0.29, -0.414), Vector3(0.012, 0.29, -0.414), 0.01))
	# Carpeta azul de cartón, apretada contra el costado
	_malla(_brazo_i, "Carpeta", _mat.carpeta, func(st: SurfaceTool) -> void:
		_caja(st, Vector3(0.075, -0.13, -0.17), Vector3(0.27, 0.34, 0.035)))


func _postura(time: float, state: String) -> void:
	if state in ["idle", "walk"]:
		_brazo_i.rotation = Vector3(0.45, 0.2, -0.12)
	if state == "idle":
		# Cada poco levanta la mano y te riñe
		var k := _pulso(fposmod(time, 4.2), 1.5, 1.1)
		_brazo_d.rotation.x += k * (1.5 + 0.22 * sin(time * 15.0))
		_cabeza.rotation.z = 0.05 * k * sin(time * 7.5)


func _tex_cara() -> ImageTexture:
	var img := _img_cara(0.0, -0.2, 5, Vector2.ZERO, [0, 0])
	var c := RES
	for i in 13:                                        # morro torcido de desaprobar
		img.fill_rect(Rect2i(c - 6 + i, 107 - int(sin(i / 12.0 * PI) * 3.0), 1, 3), Color("7a2f2c"))
	for p: Vector2i in [Vector2i(-21, 92), Vector2i(-17, 96), Vector2i(-24, 97), Vector2i(20, 92), Vector2i(16, 96), Vector2i(23, 97)]:
		img.fill_rect(Rect2i(c + p.x, p.y, 2, 2), color_piel.darkened(0.25))      # pecas
	return _textura(img, 1)


func _tex_trenca() -> ImageTexture:
	var n := RES * 2
	var img := _img_grano(color_parka, 0.09, 4, n)
	var c := n / 2
	img.fill_rect(Rect2i(c - 1, 0, 2, n), color_marino)
	for y: int in [34, 60, 86]:
		img.fill_rect(Rect2i(c - 7, y, 14, 6), color_ribete.darkened(0.2))      # presillas
		img.fill_rect(Rect2i(c - 2, y - 5, 4, 16), Color("8a5a2c"))              # y su palito
	for lado: int in [-1, 1]:
		img.fill_rect(Rect2i(c + lado * 22 - 8, 92, 16, 20), color_marino)
	return _textura(img)


func _tex_carpeta() -> ImageTexture:
	var img := _img_grano(Color("3f78b8"), 0.08, 4, RES)
	img.fill_rect(Rect2i(0, 0, RES, 3), Color("2a5485"))
	img.fill_rect(Rect2i(16, 14, 32, 16), Color("f1ead6"))       # etiqueta
	for y: int in [19, 24]:
		img.fill_rect(Rect2i(20, y, 24, 2), Color("56627a"))
	for x: int in [6, 55]:
		img.fill_rect(Rect2i(x, 0, 3, RES), Color("1b2436"))     # gomas
	return _textura(img, 1)
