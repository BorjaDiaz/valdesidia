@tool
class_name Fabada
extends RefCounted
## Dibujos del arma de pedos: la lata de fabada hinchada. El abuelo va en abuelo.gd.

const METAL := Color("b9bec6")
const ETIQUETA := Color("c62f2b")
const CREMA := Color("f3e3b8")
const ALUBIA := Color("f4ead2")
const CALDO := Color("c9702c")
const GAS := ["9fc23a", "7fa52e", "c3d85a"]


## De pie, con el centro en el origen y la etiqueta hacia +Z. Mide 18 cm. El nodo Tapa baila.
static func lata() -> Node3D:
	var t := Node3D.new()
	Vaca._prisma(t, METAL, Vector3(0, -0.09, 0), Vector3(0, -0.078, 0), 0.078, 0.078, 12)
	Vaca._prisma(t, METAL, Vector3(0, 0.074, 0), Vector3(0, 0.088, 0), 0.078, 0.078, 12)
	# Hinchada: más gorda por el medio
	Vaca._prisma(t, ETIQUETA, Vector3(0, -0.08, 0), Vector3(0, -0.02, 0), 0.071, 0.081, 12)
	Vaca._prisma(t, CREMA, Vector3(0, -0.02, 0), Vector3(0, 0.028, 0), 0.081, 0.081, 12)
	Vaca._prisma(t, ETIQUETA, Vector3(0, 0.028, 0), Vector3(0, 0.076, 0), 0.081, 0.071, 12)
	Radiocasete._letras(t, "FABADA", 64, 0.00042, Color("7a1712"), Vector3(0, 0.0045, 0.0835))
	Radiocasete._letras(t, "LA TRONADORA", 40, 0.00027, CREMA, Vector3(0, -0.032, 0.082))
	Vaca._prisma(t, CALDO, Vector3(0, 0.07, 0), Vector3(0, 0.084, 0), 0.068, 0.068, 12)
	for a: Array in [[-0.03, 0.02, 0.4], [0.025, 0.03, 1.3], [0.0, -0.01, 2.2], [0.035, -0.02, 0.1]]:
		var b := Gallina._bulto(t, Desatascador._color(ALUBIA), Vector3(0.022, 0.012, 0.013), Vector3(a[0], 0.09, a[1]))
		b.rotation.y = a[2]
	Vaca._prisma(t, Color("a5281c"), Vector3(-0.045, 0.09, -0.015), Vector3(-0.01, 0.1, -0.042), 0.016, 0.016, 7)
	# Tapa a medio abrir, con la bisagra atrás
	var tapa := Node3D.new()
	tapa.name = "Tapa"
	tapa.position = Vector3(0, 0.09, -0.07)
	tapa.rotation.x = -0.85
	t.add_child(tapa)
	Vaca._prisma(tapa, METAL, Vector3(0, 0, 0.07), Vector3(0, 0.007, 0.07), 0.071, 0.071, 12)
	Radiocasete._palo(tapa, Desatascador._color(Color("878d96")), Vector3(0, 0.012, 0.075), Vector3(0, 0.02, 0.12), 0.014)
	return t


## Las dos cosas, para recogerlas y para el campo de pruebas.
static func suelto() -> Node3D:
	var t := Node3D.new()
	var l := lata()
	l.scale = Vector3.ONE * 2.0
	l.position = Vector3(-0.12, 0, 0)
	t.add_child(l)
	var a := Abuelo.dibujar()
	Abuelo.dormir(a, 0.4)
	a.scale = Vector3.ONE * 0.95
	a.position = Vector3(0.2, 0.0, 0.0)
	a.rotation.y = -0.2
	t.add_child(a)
	return t
