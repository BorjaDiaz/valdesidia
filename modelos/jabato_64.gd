@tool
class_name Jabato64
extends Jabali64
## Jabato: la cría, a rayas, cabezona y sin colmillos. Va en grupo y se cree general.

const TALLA := 0.55                ## Escala con la que sale al mapa
const RAYA := Color("f0d9a8")
const MORRITO := 0.62              ## Lo que se le acorta el hocico


func _init() -> void:
	_largo = 0.96
	_alza = 0.04
	_erguido = 0.1
	_colmillo = 0.0
	_cerdas = 0.45
	_pelo = Color("9a6840")
	_tripa = Color("d9b98a")


func construir() -> void:
	super()
	_cabeza.scale = Vector3.ONE * 1.28
	_cabeza.position.y += 0.03


func _crear_cabeza() -> void:
	super()
	# Flequillo que se le sale del casco y un solo diente
	_malla(_cabeza, "Flequillo", _mat.crin, func(st: SurfaceTool) -> void:
		for k in 3:
			_torno(st, [Vector2(0.03, 0), Vector2(0.024, 0.05), Vector2(0, 0.12)], 5, 0.7,
					Transform3D(Basis.from_euler(Vector3(-2.2, 0, 0.45 * (k - 1))), Vector3(0.05 * (k - 1), 0.375, -0.215))))
	_malla(_cabeza, "Diente", _mat.marfil, func(st: SurfaceTool) -> void:
		_torno(st, [Vector2(0.02, 0), Vector2(0.018, 0.035), Vector2(0, 0.05)], 5, 0.6, Transform3D(Basis(), HOCICO + Vector3(0.075, -0.115, -0.17))))
	# Hocico corto, de cría
	for parte: String in ["Hocico", "Mandibula", "Boca", "Diente"]:
		var m := _cabeza.get_node(parte) as Node3D
		m.scale.z = MORRITO
		m.position.z = HOCICO.z * (1.0 - MORRITO)
	_punta.position.z = HOCICO.z - 0.22 * MORRITO


## Rayas claras a lo largo del cuerpo, con los bordes mal pintados.
func _tex_pelaje() -> ImageTexture:
	var n := RES * 4
	var img := _img_grano(_pelo.darkened(0.12), 0.06, 6, n)
	for x in n:
		var u := absf(x / float(n) - 0.5) * 2.0
		for y in n:
			var ola := 0.012 * sin(y * 0.09) + 0.008 * sin(y * 0.31 + x * 0.02)
			var t := fposmod((u + ola) * 6.0, 1.0)
			if u < 0.2 + ola:
				img.set_pixel(x, y, _tono(_tripa, 0.05 * sin(y * 0.7)))
			elif t > 0.3 and t < 0.68:
				img.set_pixel(x, y, _tono(RAYA, -0.12 * absf(sin(y * 0.4 + x))))
	for i in 700:
		var x := _azar.randi_range(0, n - 3)
		var y := _azar.randi_range(0, n - 16)
		img.fill_rect(Rect2i(x, y, 2, _azar.randi_range(6, 14)), _tono(img.get_pixel(x, y), _azar.randf_range(-0.2, 0.08)))
	return _textura(img)
