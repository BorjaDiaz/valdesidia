class_name Cartel
extends StaticBody3D
## Cartel electoral. Sirve de diana para aprender a lanzar.

signal roto

var texto := ""
var _caido := false


func _ready() -> void:
	collision_layer = 1
	var tam := Vector3(1.5, 1.1, 0.08)
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = tam
	forma.shape = caja
	add_child(forma)
	var malla := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	malla.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("e9e3d0")
	malla.material_override = m
	add_child(malla)
	var l := Label3D.new()
	l.text = texto
	l.font_size = 40
	l.outline_size = 0
	l.modulate = Color("8a1f2b")
	l.pixel_size = 0.004
	l.position.z = 0.05
	add_child(l)


func recibir_dano(_cantidad: int, _direccion: Vector3) -> void:
	if _caido:
		return
	_caido = true
	collision_layer = 0
	Sonidos.tocar("golpe", global_position)
	roto.emit()
	var t := create_tween().set_parallel()
	t.tween_property(self, "position:y", 0.06, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(self, "rotation:x", -PI / 2.0, 0.4)
