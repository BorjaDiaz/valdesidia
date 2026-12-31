@tool
class_name ManoPalma
extends Node3D
## Manopla derecha de una pieza (bloque y pulgar), vista desde los ojos del protagonista.
##
## Ejes propios, con el origen en el centro de la palma: +Y sale de la palma,
## -Z es la punta de los dedos y +X el lado del pulgar. El brazo sale hacia +Z.
## La muñeca se dobla aparte: ver `doblar()`.
## Usa los mismos materiales de guante, ribete y manga que el modelo.

## Altura de la palma sobre el origen: ahí se apoya la bola.
const ALTURA_PALMA := 0.034
const MUNECA := Vector3(0.0, -0.014, 0.095)
const LADOS := 10

var _manopla: Node3D


func construir(guante: Material, ribete: Material, manga: Material) -> void:
	_manopla = Node3D.new()
	_manopla.position = MUNECA
	add_child(_manopla)
	# Bloque de la mano: [centro, medio ancho, medio grosor]. Se curva para acunar la bola.
	_tubo(_manopla, guante, [
		[Vector3(0, -0.014, 0.13), 0.052, 0.042],
		[Vector3(0, -0.015, 0.09), 0.064, 0.05],
		[Vector3(0, -0.017, 0.05), 0.094, 0.055],
		[Vector3(-0.004, -0.018, 0.01), 0.112, 0.054],
		[Vector3(-0.008, -0.008, -0.06), 0.118, 0.046],
		[Vector3(-0.008, 0.02, -0.115), 0.11, 0.04],
		[Vector3(-0.008, 0.058, -0.148), 0.088, 0.03],
		[Vector3(-0.008, 0.076, -0.156), 0.05, 0.014],
	])
	# Pulgar, abierto a la derecha
	_tubo(_manopla, guante, [
		[Vector3(0.05, -0.012, 0.03), 0.046, 0.044],
		[Vector3(0.12, 0.0, -0.012), 0.045, 0.04],
		[Vector3(0.172, 0.022, -0.066), 0.037, 0.034],
		[Vector3(0.19, 0.038, -0.1), 0.02, 0.018],
	])
	# Puño acanalado y manga
	_tubo(self, ribete, [
		[Vector3(0, -0.014, 0.1), 0.082, 0.07],
		[Vector3(0.004, -0.016, 0.18), 0.094, 0.082],
		[Vector3(0.006, -0.017, 0.2), 0.086, 0.074],
	], 0.1)
	_tubo(self, manga, [
		[Vector3(0.006, -0.017, 0.185), 0.072, 0.062],
		[Vector3(0.012, -0.02, 0.24), 0.112, 0.1],
		[Vector3(0.07, -0.05, 0.85), 0.15, 0.135],
	])


## Dobla la muñeca hacia la palma, en radianes. El brazo no se mueve.
func doblar(angulo: float) -> void:
	_manopla.rotation.x = angulo


## Punto de la palma (en ejes de la mano) en el espacio del padre, con la muñeca doblada.
func punto(p: Vector3) -> Vector3:
	return transform * (_manopla.transform * (p - MUNECA))


## Tubo de pocos lados que pasa por varias secciones. `canal` hunde un lado de cada dos.
func _tubo(padre: Node3D, m: Material, secciones: Array, canal := 0.0) -> void:
	var lados := LADOS * 3 if canal > 0.0 else LADOS
	var anillos: Array[PackedVector3Array] = []
	for i in secciones.size():
		var antes: Vector3 = secciones[maxi(i - 1, 0)][0]
		var luego: Vector3 = secciones[mini(i + 1, secciones.size() - 1)][0]
		var eje := (luego - antes).normalized()
		var derecha := eje.cross(Vector3.UP).normalized()
		if derecha.x < 0.0:
			derecha = -derecha
		var arriba := eje.cross(derecha).normalized()
		if arriba.y < 0.0:
			arriba = -arriba
		var anillo := PackedVector3Array()
		for k in lados:
			var a := TAU * k / lados
			var hondo := 1.0 - (canal if k % 2 == 1 else 0.0)
			# Un poco más cuadrado que una elipse
			var cx := signf(cos(a)) * pow(absf(cos(a)), 0.8) * hondo
			var cy := signf(sin(a)) * pow(absf(sin(a)), 0.8) * hondo
			anillo.append(secciones[i][0] + derecha * cx * secciones[i][1] + arriba * cy * secciones[i][2])
		anillos.append(anillo)
	var hacia_z: bool = secciones[-1][0].z > secciones[0][0].z
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in anillos.size() - 1:
		for k in lados:
			var n := (k + 1) % lados
			var u0 := 2.0 * k / lados
			var u1 := 2.0 * (k + 1) / lados
			_cara(st, [anillos[i][k], anillos[i + 1][k], anillos[i + 1][n]],
				[Vector2(u0, i * 0.4), Vector2(u0, i * 0.4 + 0.4), Vector2(u1, i * 0.4 + 0.4)], hacia_z)
			_cara(st, [anillos[i][k], anillos[i + 1][n], anillos[i][n]],
				[Vector2(u0, i * 0.4), Vector2(u1, i * 0.4 + 0.4), Vector2(u1, i * 0.4)], hacia_z)
	for extremo: int in [0, anillos.size() - 1]:
		var centro: Vector3 = secciones[extremo][0]
		for k in lados:
			var n := (k + 1) % lados
			_cara(st, [centro, anillos[extremo][n], anillos[extremo][k]],
				[Vector2(0.5, 0.5), Vector2(0.6, 0.5), Vector2(0.5, 0.6)], hacia_z == (extremo != 0))
	st.generate_normals()
	var malla := MeshInstance3D.new()
	malla.mesh = st.commit()
	malla.material_override = m
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if padre == _manopla:
		malla.position = -MUNECA
	padre.add_child(malla)


func _cara(st: SurfaceTool, puntos: Array, uvs: Array, al_reves: bool) -> void:
	for i: int in ([0, 2, 1] if not al_reves else [0, 1, 2]):
		st.set_uv(uvs[i])
		st.add_vertex(puntos[i])
