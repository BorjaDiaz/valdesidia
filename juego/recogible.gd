class_name Recogible
extends Area3D
## Objeto que se coge al pasar por encima: "croqueta", "balones" (una red), "balon" (el primero),
## "desatascador", "tupper", "radiocasete", "gallina", "bazuca", "muneco", "churrera", "dardos" o "bellota".

signal recogido(tipo: String)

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
			# Dos croquetas en su plato de papel
			Pintura.tubo(_malla, Pintura.mat(Color("f3efe2")), Vector3(0, -0.15, 0), Vector3(0, -0.1, 0), 0.2, 0.34, 14)
			for i in 3:
				var c := Croqueta.dibujar()
				c.scale = Vector3.ONE * 2.0
				c.position = [Vector3(-0.09, -0.02, 0.05), Vector3(0.1, -0.02, -0.03), Vector3(0, 0.14, 0.02)][i]
				c.rotation.y = [0.2, 1.1, -0.6][i]
				_malla.add_child(c)
		"bellota":
			var b := Node3D.new()
			b.rotation.x = -PI / 2.0
			b.scale = Vector3.ONE * 2.2
			_malla.add_child(b)
			var oro := Pintura.mat(Color("ffc22e"))
			oro.emission_enabled = true
			oro.emission = Color("7a4a00")
			Pintura.torno(b, oro, [[-0.1, 0.0], [-0.085, 0.03], [-0.02, 0.062], [0.03, 0.062]], 9)
			Pintura.torno(b, Pintura.mat(Color("8a5a24")), [[0.02, 0.074], [0.05, 0.07], [0.085, 0.035], [0.09, 0.012], [0.13, 0.01], [0.13, 0.0]], 9)
		"balones":
			# Una red con tres
			for i in 3:
				var b := MeshInstance3D.new()
				b.mesh = Balon.esfera(0.17)
				b.material_override = Balon.material()
				b.position = Vector3(0.18, 0, 0).rotated(Vector3.UP, TAU * i / 3.0)
				_malla.add_child(b)
		"desatascador":
			var d := Desatascador.dibujar()
			d.scale = Vector3.ONE * 1.5
			d.rotation.x = -PI / 2.0
			d.position.y = -0.35
			_malla.add_child(d)
		"tupper":
			_malla.add_child(ManoTupper.suelto())
		"radiocasete":
			var r := Radiocasete.dibujar()
			r.scale = Vector3.ONE * 1.7
			_malla.add_child(r)
		"gallina":
			_malla.add_child(Gallina.suelta())
		"bazuca":
			_malla.add_child(BazucaVacas.suelto())
		"muneco":
			_malla.add_child(Abuelo.suelto())
		"churrera":
			_malla.add_child(Churrera.suelta())
		"dardos":
			_malla.add_child(Lanzadardos.suelta())
		_:
			_malla.mesh = Balon.esfera(0.26)
	if _malla.mesh:
		_malla.material_override = Balon.material()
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
		"balones": j.coger_balones(4)
		"balon": j.coger_balones(6)
		"desatascador": j.coger_desatascadores(12)
		"tupper": j.coger_croquetas(8)
		"radiocasete": j.coger_radio(6)
		"gallina": j.coger_gallina(20)
		"bazuca": j.coger_bazuca(6)
		"muneco": j.coger_munecos(8)
		"churrera": j.coger_churrera(150)
		"dardos": j.coger_dardos(150)
		"bellota": pass
	Sonidos.tocar("recoger")
	recogido.emit(tipo)
	queue_free()
