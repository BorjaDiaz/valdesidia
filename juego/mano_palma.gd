@tool
class_name ManoPalma
extends Node3D
## Mano derecha abierta con la palma hacia arriba, vista desde los ojos de Paquito.
##
## Ejes propios: +Y sale de la palma, -Z es la punta de los dedos y +X el lado del pulgar
## (en una mano derecha con la palma arriba, el pulgar queda a la derecha).
## Usa los mismos materiales de guante, ribete y manga que el modelo.

## Altura de la palma sobre el origen: ahí se apoya la bola.
const ALTURA_PALMA := 0.034
## Hacia dónde sale el antebrazo desde la muñeca: atrás, abajo y a la derecha.
const ANTEBRAZO := Vector3(0.86, -0.3, 0.42)


func construir(guante: Material, ribete: Material, manga: Material) -> void:
	# Palma aplanada, con las dos almohadillas del talón un poco más altas
	_bola(guante, Vector3(0, 0, 0.0), Vector3(0.112, 0.04, 0.108))
	_bola(guante, Vector3(0.062, 0.012, 0.045), Vector3(0.05, 0.04, 0.062))
	_bola(guante, Vector3(-0.058, 0.01, 0.05), Vector3(0.05, 0.036, 0.058))
	# Meñique a la izquierda, índice a la derecha: [x, giro hacia fuera, largo]
	for d: Array in [[-0.079, 0.3, 0.86], [-0.029, 0.1, 1.0], [0.024, -0.06, 1.04], [0.075, -0.22, 0.95]]:
		var hacia := Vector3(-sin(d[1]), 0.0, -cos(d[1]))
		var base: Vector3 = Vector3(d[0], 0.0, -0.072)
		var nudillo: Vector3 = base + (hacia + Vector3.UP * 0.28).normalized() * 0.075 * d[2]
		var punta: Vector3 = nudillo + (hacia * 0.62 + Vector3.UP).normalized() * 0.052 * d[2]
		_dedo(guante, base, nudillo, 0.031)
		_dedo(guante, nudillo, punta, 0.029)
	# Pulgar: nace junto a la muñeca, se abre a la derecha y se curva hacia arriba
	var raiz := Vector3(0.082, 0.0, 0.035)
	var medio := raiz + Vector3(0.055, 0.022, -0.04)
	_dedo(guante, raiz, medio, 0.036)
	_dedo(guante, medio, medio + Vector3(0.006, 0.042, -0.032), 0.032)
	# Muñeca, puño blanco y manga
	var eje := ANTEBRAZO.normalized()
	var muneca := Vector3(0.03, -0.006, 0.07)
	_tubo(guante, muneca, muneca + eje * 0.08, 0.07, 0.074)
	_tubo(ribete, muneca + eje * 0.055, muneca + eje * 0.135, 0.104, 0.112)
	_tubo(manga, muneca + eje * 0.125, muneca + eje * 0.75, 0.1, 0.15)


func _bola(m: Material, centro: Vector3, radios: Vector3) -> void:
	var e := SphereMesh.new()
	e.radius = 1.0
	e.height = 2.0
	e.radial_segments = 12
	e.rings = 6
	_poner(m, e, Transform3D(Basis.from_scale(radios), centro))


func _dedo(m: Material, a: Vector3, b: Vector3, radio: float) -> void:
	var c := CapsuleMesh.new()
	c.radius = radio
	c.height = a.distance_to(b) + radio * 2.0
	c.radial_segments = 8
	c.rings = 2
	_poner(m, c, _entre(a, b))


func _tubo(m: Material, a: Vector3, b: Vector3, radio_a: float, radio_b: float) -> void:
	var c := CylinderMesh.new()
	c.top_radius = radio_b
	c.bottom_radius = radio_a
	c.height = a.distance_to(b)
	c.radial_segments = 10
	_poner(m, c, _entre(a, b))


## Coloca el eje Y de una pieza a lo largo del segmento a-b.
func _entre(a: Vector3, b: Vector3) -> Transform3D:
	return Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) / 2.0)


func _poner(m: Material, forma: Mesh, donde: Transform3D) -> void:
	var malla := MeshInstance3D.new()
	malla.mesh = forma
	malla.material_override = m
	malla.transform = donde
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(malla)
