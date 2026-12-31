@tool
class_name Nino64
extends PersonajeInvierno64
## Base de los otros niños de la pandilla: el mismo cuerpo, las mismas telas y las mismas animaciones que
## Dani (personaje_invierno_64.gd, que no se toca), con otra ropa, otro peinado, otra cara y otra postura.
##
## Cada niño cambia sus colores en _init(), sus telas en _telas() y añade lo suyo en _vestir().
## En _postura() va cómo se queda quieto, que es donde se le nota el carácter.

const QUITAR: Array[String] = ["Cuerpo/Bufanda", "Cuerpo/Cabeza/Gorro", "Cuerpo/Cabeza/Vuelta"]


func construir() -> void:
	super()
	for ruta in QUITAR:
		_raiz.get_node(ruta).free()
	_vestir()
	animate(0.0, estado)


func _crear_materiales() -> void:
	super()
	_telas()


## La bola solo aparece cuando la va a tirar: quieto, cada uno tiene las manos en lo suyo.
func animate(time: float, state: String) -> void:
	bola_en_mano = state in ["aim", "throw"]
	super(time, state)
	if _raiz:
		_postura(time, state)


func _telas() -> void:
	pass


func _vestir() -> void:
	pass


func _postura(_time: float, _state: String) -> void:
	pass


# ---------------------------------------------------------------------------
# Piezas comunes
# ---------------------------------------------------------------------------
## Pelo como un casquete echado hacia atrás: por delante deja la frente y por detrás baja a la nuca.
func _casquete(st: SurfaceTool, desde: float, atras: float, grueso := 0.018) -> void:
	var perfil := [Vector2(cos(desde) * 0.42, sin(desde) * 0.34)]
	for i in 7:
		var a := lerpf(desde, PI / 2.0, i / 6.0)
		perfil.append(Vector2(maxf(cos(a), 0.0) * (0.44 + grueso) if i < 6 else 0.0, sin(a) * (0.36 + grueso)))
	_torno(st, perfil, 14, 0.94, Transform3D(Basis(Vector3.RIGHT, atras), Vector3(0, 0.365, 0.004)))


## Un ovoide suelto, girado y colocado.
func _bola_en(st: SurfaceTool, donde: Vector3, radio: float, alto: float, giro := Vector3.ZERO, prof := 1.0, lados := 8) -> void:
	_torno(st, _esfera(radio, alto, 5), lados, prof, Transform3D(Basis.from_euler(giro), donde))


## Palo recto entre dos puntos.
func _palo(st: SurfaceTool, a: Vector3, b: Vector3, r: float, lados := 5) -> void:
	var largo := a.distance_to(b)
	_torno(st, [Vector2(0, 0), Vector2(r, 0), Vector2(r, largo), Vector2(0, largo)], lados, 1.0,
			Transform3D(Basis(Quaternion(Vector3.UP, (b - a) / largo)), a))


## Caja de cantos rectos, con la textura entera en cada cara.
func _caja(st: SurfaceTool, centro: Vector3, tam: Vector3) -> void:
	for eje in 3:
		for lado: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[eje] = lado
			var arriba := Vector3.UP if eje != 1 else Vector3.FORWARD
			var der := arriba.cross(n)
			for e: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.set_normal(n)
				st.set_uv(e)
				st.add_vertex(centro + (n + der * (e.x * 2 - 1) + arriba * (1 - e.y * 2)) * tam * 0.5)


## Pelo peinado: mechones a lo largo.
func _tex_pelo(c: Color, fuerza := 0.14) -> ImageTexture:
	var img := _img_grano(c, 0.04, 2, RES)
	for x in range(0, RES, 4):
		var k := _azar.randf_range(-fuerza, fuerza)
		for y in RES:
			for i in 4:
				img.set_pixel(x + i, y, _tono(c, k + _azar.randf_range(-0.03, 0.03)))
	return _textura(img)


## Cuadros de falda, camisa o zapatilla.
func _tex_cuadros(c: Color, raya: Color, fina: Color, celda := 16) -> ImageTexture:
	var img := _img_grano(c, 0.05, 2, RES)
	for y in RES:
		for x in RES:
			var dentro := int(x % celda < celda * 3 / 8) + int(y % celda < celda * 3 / 8)
			var p := img.get_pixel(x, y).lerp(raya, dentro * 0.42)
			if x % celda == celda * 3 / 4 or y % celda == celda * 3 / 4:
				p = p.lerp(fina, 0.6)
			img.set_pixel(x, y, p)
	return _textura(img)


## Cara con los mismos trazos que la de Dani. `parpado` tapa parte del ojo (0 = abierto), `caida` inclina la ceja
## (positivo, enfadada; negativo, de pena), `mira` desvía las pupilas y `boca` dibuja la suya sobre la imagen.
func _img_cara(parpado: float, caida: float, grosor: int, mira := Vector2.ZERO, sube := [0, 0]) -> Image:
	var n := RES * 2
	var img := _img_grano(color_piel, 0.0, n, n)
	var c := n / 2
	for y in n:
		for x in n:
			var dx := absf(x - c + 0.5)
			if dx > 37.0 and y < 96 or dx > 46.0 and y < 108:
				img.set_pixel(x, y, _tono(color_pelo, _azar.randf_range(-0.06, 0.08)))
	for i in 2:
		var lado := i * 2 - 1
		var ojo := Vector2(c - 0.5 + lado * 7.5, 79)
		_ovalo(img, ojo, Vector2(6.3, 13.0), Color.WHITE)
		_ovalo(img, Vector2(c - 0.5 + lado * 5.5, 81) + mira, Vector2(1.8, 3.8), Color("120d0a"))
		if parpado > 0.0:
			var hasta := int(66 + 26 * parpado)
			for y in range(65, hasta):
				for x in range(int(ojo.x) - 7, int(ojo.x) + 9):
					if ((Vector2(x, y) - ojo) / Vector2(6.8, 13.4)).length_squared() <= 1.0:
						img.set_pixel(x, y, color_piel.darkened(0.26 if y >= hasta - 2 else 0.09))
		for k in 16:
			var x := c + lado * (2 + k) - (1 if lado < 0 else 0)
			img.fill_rect(Rect2i(x, 62 - int(k * caida) - sube[i], 1, grosor), color_pelo)
	return img
