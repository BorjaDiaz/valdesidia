@tool
class_name Alvaro64
extends Nino64
## Álvaro, el hijo del concejal: gomina, chaleco acolchado, jersey por los hombros y el móvil en la mano.

const JERSEY := Color("e79aa0")

func _init() -> void:
	color_parka = Color("263556")
	color_marino = Color("1a2540")
	color_ribete = Color("a9c6e6")
	color_guantes = Color("e8b796")
	color_pantalon = Color("c4a573")
	color_botas = Color("7a4526")
	color_piel = Color("e8b796")
	color_pelo = Color("a8743a")


func _telas() -> void:
	_mat.guante = _mat.piel                      # sin guantes
	_mat.parka = _material(_tex_chaleco())
	_mat.manga = _material(_tex_rayas())
	_mat.bajo = _material(_tex_grano(color_marino, 0.08, 4))
	_mat.jersey = _material(_tex_punto(JERSEY, 8, 0))
	_mat.pelo = _material(_tex_pelo(color_pelo, 0.2))
	_mat.movil = _material(_tex_movil())
	_mat.bota = _material(_tex_mocasin())


func _vestir() -> void:
	(_cuerpo.get_node("Bajo") as MeshInstance3D).material_override = _mat.bajo
	# Hombreras del chaleco: la camisa sale de debajo
	_malla(_cuerpo, "Sisas", _mat.bajo, func(st: SurfaceTool) -> void:
		for lado: float in [-1.0, 1.0]:
			_bola_en(st, Vector3(0.272 * lado, 0.3, -0.01), 0.098, 0.088, Vector3(0, 0, 0.25 * lado)))
	_malla(_cuerpo, "Cuello", _mat.ribete, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.22, 0.32), Vector2(0.3, 0.37), Vector2(0.27, 0.45)], 12, 0.92))
	# Jersey echado por los hombros, con las mangas anudadas delante
	_malla(_cuerpo, "Jersey", _mat.jersey, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.25, 0.275), Vector2(0.342, 0.29), Vector2(0.35, 0.34), Vector2(0.27, 0.385)], 12, 0.92)
		_bola_en(st, Vector3(0, 0.3, -0.325), 0.056, 0.05)
		for lado: float in [-1.0, 1.0]:
			_torno(st, [Vector2(0, -0.17), Vector2(0.05, -0.165), Vector2(0.036, 0.0), Vector2(0, 0.01)], 7, 0.6,
					Transform3D(Basis.from_euler(Vector3(0.1, 0, 0.4 * lado)), Vector3(0.018 * lado, 0.29, -0.335)))
		_bola_en(st, Vector3(0, 0.24, 0.25), 0.24, 0.17, Vector3(0.14, 0, 0), 0.32, 10))

	_malla(_cabeza, "Pelo", _mat.pelo, func(st: SurfaceTool) -> void:
		_casquete(st, 0.32, 0.4)
		# Tupé con gomina: tres ondas peinadas de un lado al otro
		_bola_en(st, Vector3(-0.17, 0.63, -0.245), 0.15, 0.085, Vector3(0.5, 0.3, 0.45), 0.9)
		_bola_en(st, Vector3(0.0, 0.68, -0.255), 0.18, 0.1, Vector3(0.45, 0.0, 0.18), 0.9)
		_bola_en(st, Vector3(0.18, 0.665, -0.21), 0.17, 0.1, Vector3(0.4, -0.35, -0.25), 0.9)
		# Ricitos en la nuca
		for x: float in [-0.2, -0.07, 0.07, 0.2]:
			_bola_en(st, Vector3(x, 0.12, 0.345 - absf(x) * 0.25), 0.07, 0.06))
	_malla(_brazo_i, "Movil", _mat.movil, func(st: SurfaceTool) -> void:
		_caja(st, Vector3(0.03, -0.27, -0.085), Vector3(0.095, 0.02, 0.17)))


func _postura(time: float, state: String) -> void:
	if state == "idle":
		# Mira el móvil y, de vez en cuando, levanta la vista a ver si hay negocio
		var k := 1.0 - _pulso(fposmod(time, 5.0), 3.6, 0.9)
		_brazo_i.rotation = Vector3(1.0, 0.0, 0.14)
		_cabeza.rotation = Vector3(-0.13 * k, 0.16 * k, -0.05 + 0.1 * (1.0 - k))
		_brazo_d.rotation.z = 0.12


func _tex_cara() -> ImageTexture:
	var img := _img_cara(0.36, 0.15, 6, Vector2(-1.5, 1), [0, 5])
	var c := RES
	for i in 16:                                        # sonrisa de medio lado
		img.fill_rect(Rect2i(c - 5 + i, 107 - int(pow(i / 15.0, 2.0) * 6.0), 1, 3), Color("7a3a2c"))
	return _textura(img, 1)


## Chaleco de tubos anchos, sin bolsillos de color y con la cremallera cerrada a medias.
func _tex_chaleco() -> ImageTexture:
	var n := RES * 2
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		var onda := sin(fposmod(y, 18.0) / 18.0 * PI)
		for x in n:
			img.set_pixel(x, y, _tono(color_parka, -0.26 + 0.36 * onda + _azar.randf_range(-0.03, 0.03)))
	var c := n / 2
	img.fill_rect(Rect2i(c - 1, 0, 2, n), Color("c9a24a"))
	img.fill_rect(Rect2i(c + 17, 48, 4, 9), Color("d8b45a"))       # escudito de marca cara
	return _textura(img)


func _tex_rayas() -> ImageTexture:
	var img := _img_grano(Color("dfe9f5"), 0.03, 4, RES)
	for x in range(0, RES, 8):
		img.fill_rect(Rect2i(x, 0, 3, RES), color_ribete.darkened(0.12))
	return _textura(img)


func _tex_mocasin() -> ImageTexture:
	var img := _img_grano(color_botas, 0.08, 4, RES)
	img.fill_rect(Rect2i(0, 52, RES, 12), Color("efe6d2"))
	img.fill_rect(Rect2i(20, 22, 24, 5), Color("e8d9b0"))
	return _textura(img)


func _tex_movil() -> ImageTexture:
	var img := _img_grano(Color("1b1e26"), 0.03, 4, RES)
	img.fill_rect(Rect2i(6, 6, 52, 52), Color("8fd0ec"))
	img.fill_rect(Rect2i(12, 14, 26, 9), Color("f4f7f2"))
	img.fill_rect(Rect2i(26, 29, 26, 9), Color("9fe0a0"))
	return _textura(img, 1)
