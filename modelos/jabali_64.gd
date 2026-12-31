@tool
class_name Jabali64
extends PavoFurioso64
## Jabalí raso del ejército independentista, con el mismo estilo que el resto de los modelos.
##
## Va siempre a cuatro patas. Solo se levanta si le ponen un pasodoble (ver Baile).
## Reutiliza del pavo solo las herramientas de dibujo (torno, texturas, sombra): no lo cambia.
## Lleva de casco el cascabillo de una bellota y un brazalete con la bellota nacional.
##
## Estados: idle, walk, peck (cabezazo), hit, escarbar, embestir y mareado.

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

var _brazo_i: Node3D
var _brazo_d: Node3D
var _pierna_i: Node3D
var _pierna_d: Node3D


func _crear_materiales() -> void:
	_azar.seed = 1998
	_mat = {
		"cuerpo": _material(_tex_cerdas(true)),
		"pelo": _material(_tex_cerdas(false)),
		"cara": _material(_tex_cara()),
		"crin": _material(_tex_grano(CRIN, 0.12, 8)),
		"morro": _material(_tex_grano(MORRO, 0.05, 8)),
		"negro": _material(_tex_grano(PEZUNA, 0.08, 8)),
		"marfil": _material(_tex_grano(MARFIL, 0.03, 8)),
		"casco": _material(_tex_casco()),
		"brazalete": _material(_tex_brazalete()),
	}
	_mat.cara.texture_repeat = false


func construir() -> void:
	for viejo in [_raiz, _sombra]:
		if is_instance_valid(viejo):
			viejo.free()
	_crear_materiales()
	_sombra = _crear_sombra()
	_raiz = _pivote(self, "Raiz", Vector3.ZERO)
	_cuerpo = _pivote(_raiz, "Cuerpo", Vector3(0, CADERA, 0))

	# --- Tronco de tonel, más ancho de hombros que de cadera ---
	_malla(_cuerpo, "Tronco", _mat.cuerpo, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0, -0.09), Vector2(0.2, -0.06), Vector2(0.33, 0.06), Vector2(0.385, 0.22), Vector2(0.395, 0.38),
				Vector2(0.35, 0.53), Vector2(0.24, 0.64), Vector2(0, 0.69)], 12, 0.92))
	# --- Crin de cerdas tiesas por todo el lomo ---
	_malla(_cuerpo, "Crin", _mat.crin, func(st: SurfaceTool) -> void:
		for i in 5:
			var a := 0.12 + 0.125 * i
			var z: float = [0.27, 0.34, 0.355, 0.33, 0.25][i]
			_torno(st, [Vector2(0.075, -0.05), Vector2(0.055, 0.05), Vector2(0, [0.13, 0.16, 0.19, 0.2, 0.18][i])], 5, 1.5,
					Transform3D(Basis.from_euler(Vector3(0.75, 0, 0)), Vector3(0, a, z))))

	_crear_cabeza()

	_cola = _pivote(_cuerpo, "Cola", Vector3(0, 0.04, 0.29))
	_malla(_cola, "Rabo", _mat.pelo, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.028, 0), Vector2(0.018, 0.22)], 5))
	_malla(_cola, "Borla", _mat.crin, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.018, 0.19), Vector2(0.045, 0.25), Vector2(0, 0.36)], 5))

	_brazo_i = _extremidad(_cuerpo, "BrazoIzquierdo", Vector3(-0.36, 0.5, -0.02), 0.095, 0.48)
	_brazo_d = _extremidad(_cuerpo, "BrazoDerecho", Vector3(0.36, 0.5, -0.02), 0.095, 0.48)
	_pierna_i = _extremidad(_raiz, "PiernaIzquierda", Vector3(-0.18, CADERA, 0), 0.115, CADERA)
	_pierna_d = _extremidad(_raiz, "PiernaDerecha", Vector3(0.18, CADERA, 0), 0.115, CADERA)
	_malla(_brazo_i, "Brazalete", _mat.brazalete, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.112, -0.19), Vector2(0.118, -0.06)], 9, 1.0, Transform3D(Basis.from_euler(Vector3(0, PI / 2.0, 0)), Vector3.ZERO), 2.0))
	animate(desfase, estado)


func _crear_cabeza() -> void:
	_cabeza = _pivote(_cuerpo, "Cabeza", Vector3(0, 0.56, -0.13))
	_malla(_cabeza, "Craneo", _mat.cara, func(st: SurfaceTool) -> void:
		_torno(st, _esfera(0.3, 0.28, 8), 12, 0.95, Transform3D(Basis(), Vector3(0, 0.18, 0)), 2.0))
	var al_frente := Basis(Quaternion(Vector3.UP, Vector3.FORWARD))
	_malla(_cabeza, "Hocico", _mat.pelo, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.185, -0.02), Vector2(0.155, 0.1), Vector2(0.128, 0.23)], 10, 0.88, Transform3D(al_frente, HOCICO)))
	_malla(_cabeza, "Morro", _mat.morro, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.128, 0.215), Vector2(0.15, 0.235), Vector2(0.15, 0.27), Vector2(0.125, 0.285), Vector2(0, 0.29)], 10, 0.86,
				Transform3D(al_frente, HOCICO)))
	_malla(_cabeza, "Agujeros", _mat.negro, func(st: SurfaceTool) -> void:
		for lado: float in [-1.0, 1.0]:
			_torno(st, _esfera(0.03, 0.045, 4), 6, 0.35, Transform3D(Basis(), HOCICO + Vector3(0.052 * lado, 0.012, -0.288)))
		# La boca, apretada bajo el morro
		_torno(st, _esfera(0.095, 0.014, 4), 7, 0.9, Transform3D(Basis(), HOCICO + Vector3(0, -0.118, -0.1))))
	# --- Colmillos: salen de la boca hacia fuera y se curvan hacia arriba ---
	_malla(_cabeza, "Colmillos", _mat.marfil, func(st: SurfaceTool) -> void:
		for lado: float in [-1.0, 1.0]:
			var base := HOCICO + Vector3(0.115 * lado, -0.07, -0.13)
			_torno(st, [Vector2(0.036, -0.03), Vector2(0.032, 0.08)], 6, 1.0,
					Transform3D(Basis.from_euler(Vector3(-0.35, 0, -0.75 * lado)), base))
			_torno(st, [Vector2(0.032, 0), Vector2(0.021, 0.09), Vector2(0, 0.16)], 6, 1.0,
					Transform3D(Basis.from_euler(Vector3(-0.1, 0, 0.12 * lado)), base + Vector3(0.05 * lado, 0.055, -0.026))))
	# --- Orejas de punta, hacia fuera ---
	for lado: float in [-1.0, 1.0]:
		var giro := Basis.from_euler(Vector3(0.15, 0.25 * lado, -0.75 * lado))
		var sitio := Vector3(0.225 * lado, 0.31, 0.03)
		_malla(_cabeza, "Oreja", _mat.pelo, func(st: SurfaceTool) -> void:
			_torno(st, [Vector2(0.055, -0.04), Vector2(0.09, 0.07), Vector2(0.062, 0.16), Vector2(0, 0.26)], 7, 0.45, Transform3D(giro, sitio)))
		_malla(_cabeza, "OrejaDentro", _mat.morro, func(st: SurfaceTool) -> void:
			_torno(st, [Vector2(0, 0.0), Vector2(0.056, 0.07), Vector2(0.036, 0.15), Vector2(0, 0.215)], 6, 0.3, Transform3D(giro, sitio + giro * Vector3(0, 0, -0.03))))
	# --- Casco: el cascabillo de una bellota, con su rabito ---
	_malla(_cabeza, "Casco", _mat.casco, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.225, 0.0), Vector2(0.255, 0.02), Vector2(0.25, 0.075), Vector2(0.195, 0.15), Vector2(0.1, 0.195), Vector2(0, 0.21)], 12, 1.0,
				Transform3D(Basis.from_euler(Vector3(0.1, 0, 0.07)), Vector3(0, 0.345, 0.03))))
	_malla(_cabeza, "Rabito", _mat.crin, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.03, 0), Vector2(0.024, 0.1), Vector2(0, 0.11)], 5, 1.0,
				Transform3D(Basis.from_euler(Vector3(0.1, 0, -0.25)), Vector3(-0.01, 0.54, 0.05))))


## Pata corta y gorda con pezuña partida. Cuelga de su pivote.
func _extremidad(padre: Node3D, nombre: String, donde: Vector3, radio: float, largo: float) -> Node3D:
	var p := _pivote(padre, nombre, donde)
	_malla(p, "Pata", _mat.pelo, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(radio * 0.72, 0.09 - largo), Vector2(radio * 0.8, -largo * 0.5), Vector2(radio, -0.03), Vector2(radio * 0.7, 0.06), Vector2(0, 0.08)], 8))
	_malla(p, "Pezuna", _mat.negro, func(st: SurfaceTool) -> void:
		for lado: float in [-1.0, 1.0]:
			_torno(st, [Vector2(0, 0), Vector2(radio * 0.58, 0), Vector2(radio * 0.45, 0.1), Vector2(0, 0.11)], 6, 1.7,
					Transform3D(Basis.from_euler(Vector3(0, -0.16 * lado, 0)), Vector3(radio * 0.42 * lado, -largo, -radio * 0.25))))
	return p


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
	_sombra.scale = Vector3(1.0, 1.0, 1.25) * (1.0 - maxf(alto, 0.0) * 0.8)


# ---------------------------------------------------------------------------
# Texturas
# ---------------------------------------------------------------------------
## Cerdas: trazos verticales cortos, claros y oscuros. Con `tripa`, mancha clara al frente.
func _tex_cerdas(tripa: bool) -> ImageTexture:
	var n := RES * 2
	var img := _img_grano(PELO, 0.05, 4, n)
	if tripa:
		for y in n:
			for x in n:
				if Vector2((x - n / 2.0 + 0.5) / 20.0, (y - 74.0) / 42.0).length_squared() < 1.0:
					img.set_pixel(x, y, TRIPA)
	for i in 330:
		var x := _azar.randi_range(0, n - 3)
		var y := _azar.randi_range(0, n - 14)
		img.fill_rect(Rect2i(x, y, 2, _azar.randi_range(7, 14)), _tono(img.get_pixel(x, y), _azar.randf_range(-0.28, 0.16)))
	return _textura(img)


## Ojos blancos y juntos por encima del hocico y cejas negras de enfado.
func _tex_cara() -> ImageTexture:
	var n := RES * 2
	var img := _img_grano(PELO, 0.05, 4, n)
	for i in 200:
		var x := _azar.randi_range(0, n - 3)
		var y := _azar.randi_range(0, n - 10)
		img.fill_rect(Rect2i(x, y, 2, _azar.randi_range(5, 10)), _tono(img.get_pixel(x, y), _azar.randf_range(-0.22, 0.12)))
	var c := n / 2
	for lado: int in [-1, 1]:
		_ovalo(img, Vector2(c - 0.5 + lado * 10.5, 47), Vector2(9.4, 13.0), Color.WHITE)
		_ovalo(img, Vector2(c - 0.5 + lado * 7.5, 50), Vector2(2.7, 4.6), Color("120d0a"))
		for i in 25:
			var x := c + lado * i - (1 if lado < 0 else 0)
			img.fill_rect(Rect2i(x, 37 - int(i * 0.7), 1, 10), Color("17110d"))
	return _textura(img, 1)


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
