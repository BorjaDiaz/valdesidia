@tool
class_name Aduanero64
extends Jabali64
## Aduanero: un jabalí raso con gorra de plato, bigote, gafas de cerca y corbata. Lleva veinte años de interino.

const TALLA := 1.08                ## Escala con la que sale al mapa
const VERDE := Color("2f6b45")


func _init() -> void:
	_largo = 1.12
	_colmillo = 0.62
	_cerdas = 0.6
	_pelo = Color("75604f")        # canoso


func _fabricar_materiales() -> void:
	super()
	_mat["gorra"] = _material(_tex_grano(VERDE, 0.06, 8))
	_mat["visera"] = _material(_tex_grano(Color("1c1d1f"), 0.05, 8))
	_mat["oro"] = _material(_tex_grano(Color("e6b431"), 0.06, 8))
	_mat["cana"] = _material(_tex_grano(Color("a89c8e"), 0.16, 4))
	_mat["corbata"] = _material(_tex_grano(Color("26282c"), 0.08, 8))
	_mat["camisa"] = _material(_tex_grano(Color("e9e6da"), 0.04, 8))


func construir() -> void:
	super()
	# Cuello de camisa y corbata, que le cuelga entre las patas
	_malla(_cuerpo, "Cuello", _mat.camisa, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.27, 0.565 * _largo), Vector2(0.33, 0.56 * _largo), Vector2(0.305, 0.615 * _largo), Vector2(0.24, 0.62 * _largo)], 14, 0.97))
	var c := _pivote(_cuerpo, "Corbata", Vector3(0, 0.575 * _largo, -0.335))
	_malla(c, "Nudo", _mat.corbata, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.0, -0.045), Vector2(0.035, -0.035), Vector2(0.058, 0.03), Vector2(0, 0.04)], 4, 0.8))
	_malla(c, "Tela", _mat.corbata, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0, -0.36), Vector2(0.075, -0.29), Vector2(0.03, -0.03), Vector2(0, -0.02)], 4, 0.35, Transform3D(Basis.from_euler(Vector3(0.12, 0, 0)), Vector3.ZERO)))


func _crear_cabeza() -> void:
	super()
	# Bigote de los de antes, bajo el morro
	_malla(_cabeza, "Bigote", _mat.cana, func(st: SurfaceTool) -> void:
		for lado: float in [-1.0, 1.0]:
			var pts: Array[Vector3] = [HOCICO + Vector3(0, -0.095, -0.255), HOCICO + Vector3(0.07 * lado, -0.115, -0.26), HOCICO + Vector3(0.14 * lado, -0.14, -0.225), HOCICO + Vector3(0.19 * lado, -0.12, -0.185), HOCICO + Vector3(0.215 * lado, -0.07, -0.165)]
			var gordo: Array[float] = [0.034, 0.046, 0.04, 0.022, 0.0]
			_tubo(st, pts, gordo, 7))
	# Gafas de cerca, a media altura del hocico
	_malla(_cabeza, "Gafas", _mat.visera, func(st: SurfaceTool) -> void:
		for lado: float in [-1.0, 1.0]:
			var pts: Array[Vector3] = []
			var gordo: Array[float] = []
			for k in 13:
				var a := TAU * k / 12.0
				pts.append(Vector3(0.088 * lado + cos(a) * 0.07, 0.232 + sin(a) * 0.055, -0.352 + 0.012 * sin(a)))
				gordo.append(0.0095)
			_tubo(st, pts, gordo, 4)
			var patilla: Array[Vector3] = [Vector3(0.158 * lado, 0.24, -0.35), Vector3(0.25 * lado, 0.265, -0.16), Vector3(0.262 * lado, 0.27, 0.02)]
			var fino: Array[float] = [0.009, 0.009, 0.009]
			_tubo(st, patilla, fino, 4)
		var puente: Array[Vector3] = [Vector3(-0.02, 0.236, -0.353), Vector3(0, 0.243, -0.356), Vector3(0.02, 0.236, -0.353)]
		var g: Array[float] = [0.009, 0.009, 0.009]
		_tubo(st, puente, g, 4))


## Gorra de plato, con su visera y la bellota de latón.
func _crear_gorro() -> void:
	var t := Transform3D(Basis.from_euler(Vector3(0.06, 0, 0.08)), Vector3(0, 0.335, 0.015))
	_malla(_cabeza, "Gorra", _mat.gorra, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.24, 0.0), Vector2(0.272, 0.0), Vector2(0.272, 0.075), Vector2(0.345, 0.17), Vector2(0.34, 0.2), Vector2(0.18, 0.235), Vector2(0, 0.24)], 14, 1.0, t))
	_malla(_cabeza, "Cinta", _mat.visera, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.27, 0.008), Vector2(0.28, 0.01), Vector2(0.28, 0.055), Vector2(0.27, 0.058)], 14, 1.0, t)
		# Visera: media luna inclinada
		_torno(st, [Vector2(0, -0.006), Vector2(0.17, -0.006), Vector2(0.17, 0.008), Vector2(0, 0.012)], 12, 0.72,
				t * Transform3D(Basis.from_euler(Vector3(-0.2, 0, 0)), Vector3(0, 0.02, -0.27))))
	_malla(_cabeza, "Chapa", _mat.oro, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0, -0.05), Vector2(0.034, -0.02), Vector2(0.038, 0.02), Vector2(0, 0.055)], 7, 0.5, t * Transform3D(Basis.from_euler(Vector3(-0.5, 0, 0)), Vector3(0, 0.115, -0.315))))


## La mesa plegable de la aduana, con su papeleo. Va aparte: se pone delante de él, mirando a -Z como los modelos.
static func mesa() -> Node3D:
	var m := Node3D.new()
	var o := Obra.new(7)
	var chapa := Color("8f9698")
	o.caja(Vector3(0, 0.6, 0), Vector3(1.7, 0.06, 0.72), Color("a9825a"), Vector3.ZERO, "madera")
	for s: float in [-1.0, 1.0]:
		for k: float in [-1.0, 1.0]:
			o.cono(Vector3(0.7 * s, 0, 0.27 * k), Vector3(0.7 * s, 0.58, -0.27 * k), 0.026, 0.026, chapa, 5)
	# Cartel colgado del canto, hacia el que llega
	o.caja(Vector3(0, 0.4, -0.385), Vector3(1.2, 0.3, 0.03), Color("e9e2cc"), Vector3(0, 0, 0.03))
	o.letrero("ADUANA", Vector3(0, 0.41, -0.405), PI, Color("2f6b45"), 0.0036)
	# Montón de pasaportes requisados
	for i in 5:
		o.caja(Vector3(-0.58 + 0.012 * sin(i * 2.6), 0.645 + 0.028 * i, 0.03), Vector3(0.2, 0.026, 0.27), Color("7d2030").darkened(0.06 * (i % 3)), Vector3(0, 0.22 * sin(i * 1.9), 0))
	# Tampón y su almohadilla
	o.caja(Vector3(0.36, 0.645, 0.0), Vector3(0.26, 0.035, 0.18), Color("33425e"))
	o.cono(Vector3(0.62, 0.63, -0.05), Vector3(0.62, 0.68, -0.05), 0.075, 0.07, Color("5b3a22"), 8, "madera")
	o.cono(Vector3(0.62, 0.68, -0.05), Vector3(0.62, 0.79, -0.05), 0.025, 0.045, Color("8c5a34"), 7, "madera")
	# Plato con la tasa: bellotas
	o.cono(Vector3(-0.1, 0.63, -0.1), Vector3(-0.1, 0.665, -0.1), 0.11, 0.17, Color("e6e2d6"), 10)
	for p: Vector2 in [Vector2(-0.05, 0.02), Vector2(0.05, 0.03), Vector2(0.0, -0.06)]:
		var a := Vector3(-0.1 + p.x, 0.69, -0.1 + p.y)
		o.bola(a, Vector3(0.036, 0.036, 0.05), Color("b9702f"))
		o.bola(a + Vector3(0, 0.004, 0.035), Vector3(0.04, 0.04, 0.026), Color("6b4a26"))
	o.choque(Vector3(0, 0.33, 0), Vector3(1.7, 0.66, 0.72))
	o.poner(m)
	return m
