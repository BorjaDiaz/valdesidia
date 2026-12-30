class_name Recogible
extends Area3D
## Objeto que se coge al pasar por encima: "croqueta", "garbanzos" o "trabuco".

signal recogido(tipo: String)

const COLORES := {"croqueta": Color("c98a3a"), "garbanzos": Color("d9c27a"), "trabuco": Color("a98a3c")}

var tipo := "croqueta"
var _malla: MeshInstance3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var forma := CollisionShape3D.new()
	forma.shape = SphereShape3D.new()
	(forma.shape as SphereShape3D).radius = 0.8
	add_child(forma)
	_malla = MeshInstance3D.new()
	match tipo:
		"croqueta":
			var c := CapsuleMesh.new()
			c.radius = 0.13
			c.height = 0.42
			c.radial_segments = 8
			c.rings = 3
			_malla.mesh = c
			_malla.rotation.z = PI / 2.0
		"garbanzos":
			var b := BoxMesh.new()
			b.size = Vector3(0.3, 0.4, 0.2)
			_malla.mesh = b
		_:
			var t := CylinderMesh.new()
			t.top_radius = 0.16
			t.bottom_radius = 0.06
			t.height = 0.9
			t.radial_segments = 8
			_malla.mesh = t
			_malla.rotation.z = PI / 2.4
	var m := StandardMaterial3D.new()
	m.albedo_color = COLORES[tipo]
	_malla.material_override = m
	add_child(_malla)
	body_entered.connect(_al_entrar)


func _process(delta: float) -> void:
	_malla.rotate_y(delta * 2.0)
	_malla.position.y = sin(Time.get_ticks_msec() * 0.004) * 0.06


func _al_entrar(cuerpo: Node3D) -> void:
	var j := cuerpo as Jugador
	if j == null or not j.vivo or (tipo == "croqueta" and j.paciencia >= 100):
		return
	match tipo:
		"croqueta": j.curar(30)
		"garbanzos":
			j.municion += 6
			j.cambio.emit()
		"trabuco": j.coger_trabuco(10)
	Sonidos.tocar("recoger")
	recogido.emit(tipo)
	queue_free()
