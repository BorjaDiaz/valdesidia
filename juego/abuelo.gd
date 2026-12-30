@tool
class_name Abuelo
extends RefCounted
## El muñeco del abuelo: boina, bigote, pantalón por el pecho y silla de playa. Caras planas, como la vaca.
##
## Sentado en el origen, mirando a +Z. Las patas de la silla llegan a -ALTO y el respaldo, a -FONDO.
## Las posturas se ponen en cada fotograma: colgar(), dormir(), apretar(), agarrarse() y volar().

const ALTO := 0.17
const FONDO := 0.15
const PIEL := Color("eab08a")
const PIEL_OSCURA := Color("d98f6c")
const PANTALON := Color("6d6148")
const CAMISA := Color("f1efe6")
const TIRANTES := Color("a5342c")
const PELO := Color("eceae4")
const BOINA := Color("23222a")
const TUBO := Color("c3c9d0")
const ALPARGATA := Color("3f62a8")
const ROJO := Color(1.0, 0.36, 0.3)


static func dibujar() -> Node3D:
	var t := Node3D.new()
	_silla(t)
	var cuerpo := Node3D.new()
	cuerpo.name = "Cuerpo"
	t.add_child(cuerpo)
	# Pantalón hasta el pecho, con el cinturón donde ya no hay cintura
	Vaca._prisma(cuerpo, PANTALON, Vector3(0, 0.0, 0), Vector3(0, 0.06, 0.005), 0.095, 0.112, 9)
	Vaca._prisma(cuerpo, PANTALON, Vector3(0, 0.06, 0.005), Vector3(0, 0.15, 0), 0.112, 0.098, 9)
	Vaca._prisma(cuerpo, Color("3a2a1e"), Vector3(0, 0.143, 0), Vector3(0, 0.16, 0), 0.102, 0.1, 9)
	Vaca._prisma(cuerpo, Color("d9b23a"), Vector3(0, 0.152, 0.09), Vector3(0, 0.152, 0.104), 0.014, 0.014, 4)
	Vaca._prisma(cuerpo, CAMISA, Vector3(0, 0.158, 0), Vector3(0, 0.225, -0.005), 0.097, 0.066, 9)
	for lado: float in [-1.0, 1.0]:
		var tirante := Desatascador._color(TIRANTES)
		Radiocasete._palo(cuerpo, tirante, Vector3(0.05 * lado, 0.155, 0.088), Vector3(0.042 * lado, 0.226, 0.054), 0.017)
		Radiocasete._palo(cuerpo, tirante, Vector3(0.05 * lado, 0.155, -0.088), Vector3(0.042 * lado, 0.226, -0.064), 0.017)
		_nalga(cuerpo, lado)
		_pierna(cuerpo, lado)
		_brazo(cuerpo, lado)
	_cabeza(cuerpo)
	# Es un muñeco: lleva la etiqueta de lavar cosida al culo y una anilla con cordel en la espalda
	Radiocasete._caja(cuerpo, Desatascador._color(Color("f7f7f2")), Vector3(0.036, 0.05, 0.004), Vector3(0.075, 0.0, -0.1)).rotation = Vector3(0.5, 0, 0.3)
	Radiocasete._palo(cuerpo, Desatascador._color(PELO), Vector3(0, 0.185, -0.08), Vector3(0.0, 0.14, -0.118), 0.005)
	var anilla := TorusMesh.new()
	anilla.inner_radius = 0.014
	anilla.outer_radius = 0.022
	anilla.rings = 10
	anilla.ring_segments = 5
	Radiocasete._poner(cuerpo, anilla, Desatascador._color(Color("e8c23a")), Vector3(0, 0.12, -0.122)).rotation.x = PI / 2.0
	return t


## De pie y en la silla, para recogerlos y para el campo de pruebas.
static func suelto() -> Node3D:
	var t := Node3D.new()
	var uno := dibujar()
	colgar(uno, 0.0, 0.0)
	uno.scale = Vector3.ONE * 0.95
	uno.position = Vector3(-0.2, 0.0, 0.0)
	uno.rotation.y = 0.2
	t.add_child(uno)
	var otro := dibujar()
	dormir(otro, 0.4)
	otro.scale = Vector3.ONE * 0.95
	otro.position = Vector3(0.2, 0.0, 0.0)
	otro.rotation.y = -0.2
	t.add_child(otro)
	return t


static func _silla(t: Node3D) -> void:
	var s := Node3D.new()
	s.name = "Silla"
	t.add_child(s)
	var tubo := Desatascador._color(TUBO)
	for lado: float in [-1.0, 1.0]:
		var x := 0.135 * lado
		Radiocasete._palo(s, tubo, Vector3(x, -ALTO, 0.12), Vector3(x, 0.0, -0.1), 0.013)
		Radiocasete._palo(s, tubo, Vector3(x, -ALTO, -0.12), Vector3(x, 0.0, 0.12), 0.013)
		Radiocasete._palo(s, tubo, Vector3(x, -0.005, 0.13), Vector3(x, -0.005, -0.11), 0.013)
		Radiocasete._palo(s, tubo, Vector3(x, 0.0, -0.105), Vector3(x, 0.27, -FONDO + 0.006), 0.013)
		Radiocasete._palo(s, tubo, Vector3(x, 0.1, -0.12), Vector3(x, 0.1, 0.1), 0.013)
		Radiocasete._palo(s, tubo, Vector3(x, 0.1, 0.1), Vector3(x, 0.0, 0.12), 0.013)
	Radiocasete._palo(s, tubo, Vector3(-0.135, 0.27, -FONDO + 0.006), Vector3(0.135, 0.27, -FONDO + 0.006), 0.013)
	# Lona de rayas
	for i in 7:
		var tela := Desatascador._color(Color("f4ead0") if i % 2 else Color("2f8f6b"))
		var x := -0.111 + 0.037 * i
		Radiocasete._caja(s, tela, Vector3(0.037, 0.008, 0.23), Vector3(x, -0.006, 0.01))
		var respaldo := Radiocasete._caja(s, tela, Vector3(0.037, 0.24, 0.008), Vector3(x, 0.145, -0.124))
		respaldo.rotation.x = -0.14


static func _nalga(cuerpo: Node3D, lado: float) -> void:
	Gallina._bulto(cuerpo, Desatascador._color(PANTALON.darkened(0.08)), Vector3(0.062, 0.058, 0.055), Vector3(0.05 * lado, 0.034, -0.052))


static func _pierna(cuerpo: Node3D, lado: float) -> void:
	var p := Node3D.new()
	p.name = "PiernaD" if lado > 0.0 else "PiernaI"
	p.position = Vector3(0.05 * lado, 0.035, 0.04)
	cuerpo.add_child(p)
	Vaca._prisma(p, PANTALON, Vector3.ZERO, Vector3(0.012 * lado, 0.0, 0.115), 0.047, 0.04, 7)
	var bajo := Node3D.new()
	bajo.name = "Bajo"
	bajo.position = Vector3(0.012 * lado, 0.0, 0.11)
	p.add_child(bajo)
	Vaca._prisma(bajo, PANTALON, Vector3(0, 0.03, 0), Vector3(0, -0.12, 0), 0.04, 0.034, 7)
	Vaca._prisma(bajo, CAMISA, Vector3(0, -0.12, 0), Vector3(0, -0.15, 0), 0.022, 0.022, 6)
	Vaca._prisma(bajo, ALPARGATA, Vector3(0, -0.176, -0.028), Vector3(0, -0.176, 0.066), 0.03, 0.026, 7)


static func _brazo(cuerpo: Node3D, lado: float) -> void:
	var b := Node3D.new()
	b.name = "BrazoD" if lado > 0.0 else "BrazoI"
	b.position = Vector3(0.082 * lado, 0.2, 0.0)
	cuerpo.add_child(b)
	Vaca._prisma(b, CAMISA, Vector3(0, 0.012, 0), Vector3(0.02 * lado, -0.085, 0.01), 0.033, 0.03, 7)
	var bajo := Node3D.new()
	bajo.name = "Bajo"
	bajo.position = Vector3(0.02 * lado, -0.08, 0.01)
	b.add_child(bajo)
	Vaca._prisma(bajo, PIEL, Vector3(0, 0.008, 0), Vector3(0, -0.07, 0), 0.025, 0.021, 7)
	Gallina._bulto(bajo, Desatascador._color(PIEL), Vector3(0.031, 0.034, 0.028), Vector3(0, -0.087, 0))


static func _cabeza(cuerpo: Node3D) -> void:
	var c := Node3D.new()
	c.name = "Cabeza"
	c.position = Vector3(0, 0.222, 0.0)
	cuerpo.add_child(c)
	# Lo que se pone colorado al apretar
	var piel := Node3D.new()
	piel.name = "Piel"
	c.add_child(piel)
	Vaca._prisma(piel, PIEL, Vector3(0, -0.02, 0), Vector3(0, 0.05, 0.005), 0.072, 0.115, 9)
	Vaca._prisma(piel, PIEL, Vector3(0, 0.05, 0.005), Vector3(0, 0.14, 0), 0.115, 0.112, 9)
	Vaca._prisma(piel, PIEL, Vector3(0, 0.14, 0), Vector3(0, 0.185, -0.005), 0.112, 0.08, 9)
	Vaca._prisma(piel, PIEL_OSCURA, Vector3(0, 0.105, 0.095), Vector3(0, 0.072, 0.165), 0.022, 0.04, 7)
	for lado: float in [-1.0, 1.0]:
		Vaca._prisma(piel, PIEL_OSCURA, Vector3(0.105 * lado, 0.085, -0.005), Vector3(0.137 * lado, 0.092, -0.02), 0.026, 0.038, 6)
		Vaca._prisma(c, PELO, Vector3(0.1 * lado, 0.125, -0.02), Vector3(0.112 * lado, 0.07, -0.035), 0.03, 0.018, 6)
		var ceja := Desatascador._color(PELO)
		Radiocasete._palo(c, ceja, Vector3(0.018 * lado, 0.143, 0.112), Vector3(0.076 * lado, 0.135, 0.092), 0.018)
		# Bigotazo, con las puntas para abajo
		Vaca._prisma(c, PELO, Vector3(0.0, 0.05, 0.122), Vector3(0.075 * lado, 0.028, 0.096), 0.021, 0.008, 6)
	Vaca._prisma(c, PELO, Vector3(0, 0.1, -0.09), Vector3(0, 0.05, -0.105), 0.055, 0.04, 6)
	var boca := Gallina._bulto(c, Croqueta.luz(Color("5a1c1c")), Vector3(0.028, 0.022, 0.012), Vector3(0, 0.008, 0.098))
	boca.name = "Boca"
	var cerrados := Node3D.new()
	cerrados.name = "Cerrados"
	c.add_child(cerrados)
	var abiertos := Node3D.new()
	abiertos.name = "Abiertos"
	abiertos.visible = false
	c.add_child(abiertos)
	for lado: float in [-1.0, 1.0]:
		var raya := Croqueta.luz(Color("4a2a20"))
		Radiocasete._palo(cerrados, raya, Vector3(0.022 * lado, 0.108, 0.115), Vector3(0.045 * lado, 0.1, 0.112), 0.008)
		Radiocasete._palo(cerrados, raya, Vector3(0.045 * lado, 0.1, 0.112), Vector3(0.068 * lado, 0.108, 0.1), 0.008)
		Gallina._bulto(abiertos, Croqueta.luz(Color.WHITE), Vector3(0.03, 0.036, 0.022), Vector3(0.042 * lado, 0.112, 0.1))
		Gallina._bulto(abiertos, Croqueta.luz(Color("15110f")), Vector3(0.007, 0.009, 0.006), Vector3(0.038 * lado, 0.112, 0.121))
	Vaca._prisma(c, BOINA, Vector3(0, 0.155, -0.005), Vector3(0.012, 0.187, -0.012), 0.118, 0.152, 10)
	Vaca._prisma(c, BOINA, Vector3(0.012, 0.187, -0.012), Vector3(0.016, 0.218, -0.018), 0.152, 0.07, 10)
	Radiocasete._palo(c, Desatascador._color(BOINA), Vector3(0.016, 0.215, -0.018), Vector3(0.022, 0.243, -0.02), 0.012)


# ---------------------------------------------------------------------------
# Posturas
# ---------------------------------------------------------------------------
## De trapo, sin silla: brazos y piernas sueltos. `k` de 0 a 1 es lo cerca que está de reventar.
static func colgar(a: Node3D, k: float, reloj: float) -> void:
	(a.get_node("Silla") as Node3D).visible = false
	var tiembla := 0.09 * k * sin(reloj * 55.0)
	_cara(a, true, k, 0.25 + 1.2 * k)
	var cuerpo := a.get_node("Cuerpo") as Node3D
	cuerpo.transform = Transform3D(Basis.from_scale(Vector3(1.0 + 0.45 * k + tiembla, 1.0 + 0.1 * k, 1.0 + 0.45 * k + tiembla)), Vector3.ZERO)
	(cuerpo.get_node("Cabeza") as Node3D).rotation = Vector3(0.06 * sin(reloj * 2.9), 0, 0.09 * sin(reloj * 2.1) + tiembla)
	var mece := 0.12 * sin(reloj * 2.5)
	_miembros(a, Vector3(-0.15 + mece, 0, 0.55 + 0.7 * k), Vector3(-0.35, 0, 0.1), Vector3(1.25 + mece, 0.15 + 0.4 * k, 0), Vector3(0.1 - mece, 0, 0))


## `aire` va de 0 a 1 en cada ronquido: coge aire hasta 0,45 y lo suelta silbando.
static func dormir(a: Node3D, aire: float) -> void:
	var lleno := sin(clampf(aire / 0.45, 0.0, 1.0) * PI / 2.0) if aire < 0.45 else 1.0 - smoothstep(0.45, 0.95, aire)
	_cara(a, false, 0.0, 0.35 + 1.0 * lleno)
	var cuerpo := a.get_node("Cuerpo") as Node3D
	cuerpo.transform = Transform3D(Basis.from_scale(Vector3(1.0 + 0.05 * lleno, 1.0 + 0.03 * lleno, 1.0 + 0.09 * lleno)), Vector3.ZERO)
	(cuerpo.get_node("Cabeza") as Node3D).rotation = Vector3(0.3 - 0.45 * lleno, 0.12, -0.2 + 0.05 * lleno)
	_miembros(a, Vector3(-0.35, 0, -0.1), Vector3(-1.1, 0, -0.95), Vector3(0, 0.12, 0), Vector3.ZERO)


## Levanta una nalga y aprieta. `k` de 0 a 1.
static func apretar(a: Node3D, k: float, reloj: float) -> void:
	var tiembla := 0.05 * k * sin(reloj * 61.0)
	_cara(a, true, k, 0.2)
	var cuerpo := a.get_node("Cuerpo") as Node3D
	cuerpo.transform = Transform3D(Basis.from_euler(Vector3(0.12, 0, 0.55 * minf(k * 2.5, 1.0) + tiembla)), Vector3(-0.03, 0.035, 0) * minf(k * 2.5, 1.0))
	(cuerpo.get_node("Cabeza") as Node3D).rotation = Vector3(-0.12, 0, -0.3 * minf(k * 2.5, 1.0) - tiembla * 2.0)
	_miembros(a, Vector3(-0.5, 0, 0.5), Vector3(-0.9, 0, 0), Vector3(-0.25 * k, 0.2, 0), Vector3(-0.3 * k, 0, 0))


## Abrazado a lo que tenga delante, sin silla. `k` de 0 a 1 es lo que le queda para soltarlo.
static func agarrarse(a: Node3D, k: float, reloj: float) -> void:
	(a.get_node("Silla") as Node3D).visible = false
	var empuja := absf(sin(reloj * (5.0 + 5.0 * k)))
	var tiembla := 0.06 * k * sin(reloj * 57.0)
	_cara(a, true, k, 0.25 + 0.5 * empuja * k)
	var cuerpo := a.get_node("Cuerpo") as Node3D
	cuerpo.transform = Transform3D(Basis.from_euler(Vector3(-0.1 + 0.28 * empuja, 0, tiembla)).scaled(Vector3(1.0 + 0.22 * k, 1.0, 1.0 + 0.22 * k)), Vector3.ZERO)
	(cuerpo.get_node("Cabeza") as Node3D).rotation = Vector3(-0.35, 0.9 * sin(reloj * 2.6), tiembla * 2.0)
	_miembros(a, Vector3(-1.5, 0, 0.45), Vector3(-0.1, 0, -0.75), Vector3(0.15, 0.75, 0), Vector3(-0.2, 0, -0.5))


## Por los aires, espatarrado.
static func volar(a: Node3D, reloj: float) -> void:
	_cara(a, true, 0.0, 1.5)
	(a.get_node("Cuerpo") as Node3D).transform = Transform3D.IDENTITY
	(a.get_node("Cuerpo/Cabeza") as Node3D).rotation = Vector3(-0.25, 0, 0.2 * sin(reloj * 15.0))
	var agita := 0.5 * sin(reloj * 22.0)
	_miembros(a, Vector3(-0.4 + agita, 0, 2.3), Vector3(-0.3, 0, 0.2), Vector3(-0.5 - agita * 0.6, 0.45, 0), Vector3(-0.7 + agita, 0, 0))


## Ángulos del lado derecho; el izquierdo sale del revés.
static func _miembros(a: Node3D, brazo: Vector3, codo: Vector3, pierna: Vector3, rodilla: Vector3) -> void:
	for lado: String in ["D", "I"]:
		var s := Vector3(1, 1, 1) if lado == "D" else Vector3(1, -1, -1)
		var b := a.get_node("Cuerpo/Brazo" + lado) as Node3D
		b.rotation = brazo * s
		(b.get_node("Bajo") as Node3D).rotation = codo * s
		var p := a.get_node("Cuerpo/Pierna" + lado) as Node3D
		p.rotation = pierna * s
		(p.get_node("Bajo") as Node3D).rotation = rodilla * s


static func _cara(a: Node3D, despierto: bool, rojo: float, boca: float) -> void:
	var c := a.get_node("Cuerpo/Cabeza") as Node3D
	(c.get_node("Cerrados") as Node3D).visible = not despierto
	(c.get_node("Abiertos") as Node3D).visible = despierto
	(c.get_node("Boca") as Node3D).scale = Vector3(0.028, 0.022 * boca, 0.012)
	for m in c.get_node("Piel").get_children():
		var material := (m as MeshInstance3D).material_override as StandardMaterial3D
		material.albedo_color = Color.WHITE.lerp(ROJO, rojo)
