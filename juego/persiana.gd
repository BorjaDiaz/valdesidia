class_name Persiana
extends Node3D
## Persiana metálica de las de toda la vida. Cae de golpe lama a lama, con su cartel, y luego se recoge.

const LAMA := 0.3
const CAE := 0.55
const SUBE := 1.5

var ancho := 14.0
var alto := 4.5
var texto := "VUELVO EN\n5 MINUTOS"
var _lamas: Array[MeshInstance3D] = []
var _forma: CollisionShape3D
var _cartel: Node3D
var _k := 0.0                      ## 0 recogida, 1 cerrada
var _meta := 0.0


func _ready() -> void:
	var chapa := Pintura.mat(Color("9aa4a8"), "metal")
	var oscura := Pintura.mat(Color("7d878c"), "metal")
	var caja := BoxMesh.new()
	caja.size = Vector3(ancho, LAMA * 0.94, 0.12)
	for i in ceili(alto / LAMA):
		_lamas.append(Radiocasete._poner(self, caja, oscura if i % 2 else chapa, Vector3.ZERO))
	# El tambor donde se enrolla y las guías
	Pintura.tubo(self, Pintura.mat(Color("5d666b"), "metal"), Vector3(-ancho / 2.0, alto + 0.2, 0), Vector3(ancho / 2.0, alto + 0.2, 0), 0.34, 0.34, 10)
	var guia := BoxMesh.new()
	guia.size = Vector3(0.22, alto + 0.5, 0.3)
	for s: float in [-1.0, 1.0]:
		Radiocasete._poner(self, guia, Pintura.mat(Color("5d666b"), "metal"), Vector3(s * ancho / 2.0, alto / 2.0 + 0.1, 0))
	_cartel = Node3D.new()
	add_child(_cartel)
	for s: float in [-1.0, 1.0]:
		var cara := Node3D.new()
		cara.rotation.y = 0.0 if s > 0.0 else PI
		_cartel.add_child(cara)
		var hoja := BoxMesh.new()
		hoja.size = Vector3(4.6, 2.2, 0.03)
		Radiocasete._poner(cara, hoja, Pintura.mat(Color("f4f0df")), Vector3(0, 0, 0.1)).rotation.z = 0.04
		var l := Label3D.new()
		l.text = texto
		l.font_size = 64
		l.outline_size = 0
		l.modulate = Color("b02a22")
		l.pixel_size = 0.0108
		l.double_sided = false
		l.position.z = 0.125
		l.rotation.z = 0.04
		cara.add_child(l)
	var cuerpo := StaticBody3D.new()
	_forma = CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(ancho, 6.0, 0.5)
	_forma.shape = b
	_forma.position.y = 3.0
	_forma.disabled = true
	cuerpo.add_child(_forma)
	add_child(cuerpo)
	_colocar()
	set_process(false)


func cerrar() -> void:
	if _meta == 1.0:
		return
	_meta = 1.0
	_forma.set_deferred("disabled", false)
	set_process(true)
	Sonidos.tocar("persiana", global_position + Vector3.UP * 2.0, 24.0)


func abrir() -> void:
	if _meta == 0.0:
		return
	_meta = 0.0
	_forma.set_deferred("disabled", true)
	set_process(true)
	Sonidos.tocar("persiana_sube", global_position + Vector3.UP * 2.0, 24.0)


func _process(delta: float) -> void:
	var antes := _k
	_k = move_toward(_k, _meta, delta / (CAE if _meta > 0.5 else SUBE))
	_colocar()
	if _k == _meta:
		set_process(false)
		if _meta > 0.5 and antes < 1.0:
			for s in range(-3, 4):
				Polvareda.soltar(self, global_position + global_basis * Vector3(s * ancho / 7.0, 0.1, 0), ["d8c9a8", "b8a788"], 3, 0.2)


func _colocar() -> void:
	# Al caer acelera; la lama de abajo va la primera
	var baja := (_k * _k if _meta > 0.5 else _k) * alto
	for i in _lamas.size():
		var y := alto - baja + (i + 0.5) * LAMA
		_lamas[i].visible = y < alto + 0.1
		_lamas[i].position = Vector3(0, y, 0.02 if i % 2 else 0.0)
	_cartel.position.y = alto - baja + 2.0
	_cartel.visible = _cartel.position.y < alto - 0.9
