class_name Huevo
extends Desatascador
## Huevo en vuelo. Revienta en lo primero que toca y ahí se queda, frito. Vuela y acierta como el
## desatascador, mirando sobre el propio modelo en qué parte da. El de francotirador va más rápido y
## en la cabeza quita el triple.

const RAPIDO := 46.0
const RAPIDO_PUNTERIA := 130.0
const DANO_CUERPO := 2             ## Los de francotirador
const DANO_CABEZA := 3

var punteria := false              ## Se decide antes de añadirlo a la escena
var _huevo: MeshInstance3D


func _ready() -> void:
	_bola.radius = 0.05
	_dibujo = Node3D.new()
	add_child(_dibujo)
	_huevo = Gallina.huevo()
	_huevo.scale = Vector3.ONE * 1.35
	_dibujo.add_child(_huevo)


func _process(delta: float) -> void:
	_huevo.rotate_x(-16.0 * delta)


func _pegar_a_enemigo(golpe: Dictionary) -> void:
	var quien: Node3D = golpe.quien
	var malla: MeshInstance3D = golpe.malla
	var cabeza := _buscar(quien, "Cabeza")
	var en_cabeza := cabeza != null and cabeza.is_ancestor_of(malla)
	var rumbo := velocidad.normalized()
	var normal: Vector3 = golpe.normal
	if normal.dot(rumbo) > 0.0:
		normal = -normal
	normal = (normal - rumbo * 0.5).normalized()
	var frito := HuevoFrito.new()
	if en_cabeza and _es_cara(cabeza, malla, golpe.punto):
		cabeza.add_child(frito)
		frito.a_la_cara(cabeza)
	else:
		(malla.get_parent() as Node3D).add_child(frito)
		frito.pegar(golpe.punto, normal, 0.75)
	_cascar(golpe.punto, normal)
	var quita := 1
	if punteria:
		quita = DANO_CABEZA if en_cabeza else DANO_CUERPO
	quien.call("recibir_dano", quita, rumbo)


func _pegar_a_pared(contra: Node3D, punto: Vector3, normal: Vector3) -> void:
	var duele := contra != null and contra.has_method("recibir_dano")
	if not duele:
		var frito := HuevoFrito.new()
		get_parent().add_child(frito)
		frito.pegar(punto, normal, 1.25 if punteria else 1.0)
	_cascar(punto, normal)
	if duele:
		contra.call("recibir_dano", DANO_CUERPO if punteria else 1, velocidad.normalized())


func _cascar(punto: Vector3, normal: Vector3) -> void:
	set_physics_process(false)
	var s := Salpicadura.new()
	s.huevo = true
	get_parent().add_child(s)
	s.reventar(punto, normal, false)
	Sonidos.tocar("huevo", punto, 14.0)
	queue_free()
