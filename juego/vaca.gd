@tool
class_name Vaca
extends RefCounted
## Vaca lechera hecha con formas sencillas. Mira a -Z, con las pezuñas en y = 0.
## Los nodos Cabeza, Cola y Pata0 a Pata3 se mueven desde fuera (ver patalear y misil).

const BLANCO := Color("f3efe6")
const NEGRO := Color("26232a")
const ROSA := Color("eea39a")
const CUERNO := Color("e9dcc0")


static func dibujar() -> Node3D:
	var todo := Node3D.new()
	var piel := Desatascador._color(BLANCO)
	var oscuro := Desatascador._color(NEGRO)
	Gallina._bulto(todo, piel, Vector3(0.27, 0.26, 0.42), Vector3(0, 0.6, 0.02))
	for m: Array in [[Vector3(0.2, 0.68, -0.12), Vector3(0.09, 0.14, 0.15)], [Vector3(-0.2, 0.58, 0.12), Vector3(0.09, 0.15, 0.17)],
			[Vector3(0.06, 0.8, 0.14), Vector3(0.16, 0.08, 0.13)], [Vector3(-0.13, 0.75, -0.22), Vector3(0.1, 0.1, 0.1)], [Vector3(0.19, 0.52, 0.26), Vector3(0.07, 0.09, 0.09)]]:
		Gallina._bulto(todo, oscuro, m[1], m[0])
	var rosa := Desatascador._color(ROSA)
	Gallina._bulto(todo, rosa, Vector3(0.12, 0.09, 0.12), Vector3(0, 0.35, 0.18))
	for i in 4:
		Gallina._bulto(todo, rosa, Vector3(0.02, 0.042, 0.02), Vector3(0.05 * (1 if i % 2 else -1), 0.265, 0.14 if i < 2 else 0.22))
	for i in 4:
		var pata := Node3D.new()
		pata.name = "Pata%d" % i
		pata.position = Vector3(0.155 * (1 if i % 2 else -1), 0.46, -0.24 if i < 2 else 0.28)
		todo.add_child(pata)
		Gallina._bulto(pata, piel, Vector3(0.08, 0.12, 0.09), Vector3.ZERO)
		Radiocasete._cilindro(pata, piel, 0.047, 0.36, Vector3(0, -0.2, 0))
		Radiocasete._cilindro(pata, oscuro, 0.055, 0.09, Vector3(0, -0.415, 0))
	var t := trasero(0.42)
	t.position = Vector3(0, 0.6, 0.42)
	todo.add_child(t)
	var cola := t.get_node("Cola")
	t.remove_child(cola)
	(cola as Node3D).position = Vector3(0, 0.75, 0.42)
	todo.add_child(cola)
	var c := cabeza()
	c.position = Vector3(0, 0.82, -0.42)
	todo.add_child(c)
	return todo


## Lo que se ve de la vaca por detrás, mirando a +Z: el ojete rosa y la Cola.
static func trasero(tam := 1.0) -> Node3D:
	var t := Node3D.new()
	var rosa := Desatascador._color(ROSA)
	Gallina._bulto(t, rosa, Vector3(0.075, 0.09, 0.03) * lerpf(0.75, 1.0, tam), Vector3(0, 0.03, 0.02))
	Gallina._bulto(t, Desatascador._color(Color("7a3434")), Vector3(0.03, 0.034, 0.02) * lerpf(0.8, 1.0, tam), Vector3(0, 0.04, 0.045))
	_cola(t, Vector3(0, 0.15, 0.0))
	return t


static func _cola(padre: Node3D, donde: Vector3) -> void:
	var cola := Node3D.new()
	cola.name = "Cola"
	cola.position = donde
	padre.add_child(cola)
	Radiocasete._palo(cola, Desatascador._color(BLANCO), Vector3.ZERO, Vector3(0, -0.32, 0.09), 0.03)
	Gallina._bulto(cola, Desatascador._color(NEGRO), Vector3(0.036, 0.075, 0.036), Vector3(0, -0.36, 0.1))


## El culo entero para asomar por el bazuca, mirando a +Z: dos nalgas, ojete, ubres, patas y Cola.
static func culo() -> Node3D:
	var t := Node3D.new()
	var piel := Desatascador._color(BLANCO)
	var oscuro := Desatascador._color(NEGRO)
	var rosa := Desatascador._color(ROSA)
	for lado: float in [-1.0, 1.0]:
		Gallina._bulto(t, piel, Vector3(0.125, 0.165, 0.15), Vector3(0.098 * lado, 0, 0))
		# Patas abiertas, colgando por fuera de la boca
		var pata := Node3D.new()
		pata.position = Vector3(0.19 * lado, -0.06, 0.02)
		pata.rotation.z = 0.95 * lado
		t.add_child(pata)
		Radiocasete._cilindro(pata, piel, 0.042, 0.2, Vector3(0, -0.12, 0))
		Radiocasete._cilindro(pata, oscuro, 0.052, 0.065, Vector3(0, -0.245, 0))
	Gallina._bulto(t, oscuro, Vector3(0.075, 0.085, 0.08), Vector3(0.15, 0.075, 0.075))
	Gallina._bulto(t, oscuro, Vector3(0.055, 0.06, 0.05), Vector3(-0.165, -0.055, 0.1))
	# La raja, el ojete con su borde y las ubres
	Gallina._bulto(t, Desatascador._color(Color("cdb9ae")), Vector3(0.012, 0.14, 0.05), Vector3(0, 0.0, 0.085))
	Gallina._bulto(t, rosa, Vector3(0.062, 0.07, 0.035), Vector3(0, 0.035, 0.118))
	Gallina._bulto(t, Desatascador._color(Color("d97b74")), Vector3(0.04, 0.045, 0.02), Vector3(0, 0.035, 0.141))
	Gallina._bulto(t, Croqueta.luz(Color("5c2020")), Vector3(0.022, 0.025, 0.012), Vector3(0, 0.035, 0.157))
	Gallina._bulto(t, rosa, Vector3(0.075, 0.055, 0.06), Vector3(0, -0.135, 0.085))
	for lado: float in [-1.0, 1.0]:
		Gallina._bulto(t, rosa, Vector3(0.015, 0.032, 0.015), Vector3(0.032 * lado, -0.185, 0.1))
	_cola(t, Vector3(0, 0.15, 0.06))
	return t


## Cabeza con el giro en la nuca. Sin cuello ni cencerro es la que asoma por la boca del bazuca.
static func cabeza(con_cuello := true) -> Node3D:
	var c := Node3D.new()
	c.name = "Cabeza"
	var piel := Desatascador._color(BLANCO)
	var oscuro := Desatascador._color(NEGRO)
	if con_cuello:
		Gallina._bulto(c, piel, Vector3(0.12, 0.13, 0.17), Vector3(0, -0.07, 0.09))
	Gallina._bulto(c, piel, Vector3(0.135, 0.135, 0.15), Vector3(0, 0.02, -0.06))
	Gallina._bulto(c, Desatascador._color(ROSA), Vector3(0.11, 0.083, 0.1), Vector3(0, -0.055, -0.2))
	var asta := Desatascador._color(CUERNO)
	for lado: float in [-1.0, 1.0]:
		Gallina._bulto(c, oscuro, Vector3(0.02, 0.022, 0.012), Vector3(0.046 * lado, -0.03, -0.292))
		Gallina._bulto(c, oscuro, Vector3(0.095, 0.03, 0.05), Vector3(0.185 * lado, 0.05, -0.01)).rotation.z = -0.35 * lado
		var tramos: Array[Vector3] = [Vector3(0.075, 0.1, -0.03), Vector3(0.13, 0.13, -0.035), Vector3(0.165, 0.175, -0.055), Vector3(0.16, 0.23, -0.085)]
		for i in 3:
			var signo := Vector3(lado, 1, 1)
			_cono(c, asta, tramos[i] * signo, tramos[i + 1] * signo, [0.033, 0.027, 0.019][i], [0.027, 0.019, 0.004][i])
		# Ojos saltones, cada uno mirando para un lado
		Gallina._bulto(c, Croqueta.luz(Color.WHITE), Vector3(0.047, 0.053, 0.034), Vector3(0.057 * lado, 0.07, -0.175))
		Gallina._bulto(c, Croqueta.luz(Color("15110f")), Vector3(0.015, 0.017, 0.009), Vector3(0.069 * lado, 0.066, -0.206))
	Gallina._bulto(c, oscuro, Vector3(0.075, 0.085, 0.07), Vector3(0.075, 0.07, -0.105))
	if not con_cuello:
		return c
	Radiocasete._cilindro(c, Desatascador._color(Color("8a3a22")), 0.128, 0.03, Vector3(0, -0.09, 0.06))
	Radiocasete._cilindro(c, Desatascador._color(Color("d9a63a")), 0.045, 0.08, Vector3(0, -0.235, 0.0))
	return c


static func _cono(padre: Node3D, m: Material, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = ra
	c.top_radius = rb
	c.height = a.distance_to(b) + 0.006
	c.radial_segments = 7
	c.rings = 1
	Radiocasete._poner(padre, c, m, (a + b) / 2.0).quaternion = Quaternion(Vector3.UP, (b - a).normalized())


## Como un superhéroe: patas de delante al frente, las de atrás estiradas y el cuello recto.
static func misil(quien: Node3D, reloj: float) -> void:
	for i in 4:
		var p := quien.get_node("Pata%d" % i) as Node3D
		p.rotation = Vector3((1.4 if i < 2 else -1.4) + 0.08 * sin(reloj * 40.0 + i), 0, 0)
	(quien.get_node("Cola") as Node3D).rotation = Vector3(-1.4, 0, 0.35 * sin(reloj * 45.0))
	(quien.get_node("Cabeza") as Node3D).rotation = Vector3(0.12, 0, 0.08 * sin(reloj * 31.0))


## En el aire o puesta de sombrero: cada pata por su lado.
static func patalear(quien: Node3D, reloj: float) -> void:
	for i in 4:
		var p := quien.get_node("Pata%d" % i) as Node3D
		p.rotation = Vector3(0.8 * sin(reloj * 17.0 + i * 1.9), 0, 0.3 * (1 if i % 2 else -1))
	(quien.get_node("Cola") as Node3D).rotation = Vector3(-0.8, 0, 0.9 * sin(reloj * 14.0))
	(quien.get_node("Cabeza") as Node3D).rotation = Vector3(0.25 * sin(reloj * 9.0), 0.35 * sin(reloj * 6.0), 0)


## Para cuando va encima de un enemigo.
static func marcar(quien: Node3D) -> void:
	for malla in quien.find_children("*", "MeshInstance3D", true, false):
		malla.add_to_group("clavados")     # ni se tiñe con el enemigo ni para los disparos


## Negra de hollín, menos los ojos.
static func chamuscar(quien: Node3D) -> void:
	var hollin := Desatascador._color(Color("1d1a1c"))
	for malla: MeshInstance3D in quien.find_children("*", "MeshInstance3D", true, false):
		if (malla.material_override as StandardMaterial3D).shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
			malla.material_override = hollin
