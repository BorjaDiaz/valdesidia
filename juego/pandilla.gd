@tool
class_name Pandilla
extends RefCounted
## Los cuatro protagonistas: quién juega, su modelo (de ahí salen sus manos en primera persona) y sus frases.
## Todos ven lo mismo; lo que cambia es lo que se les ocurre decir.
##
## Frase nueva: añade la misma clave a los cuatro. Lo que no lleve "Nombre: " delante lo dice el protagonista.

const NOMBRES: Array[String] = ["Dani", "Lucía", "Álvaro", "Manu"]
const MODELOS := [
	preload("res://modelos/personaje_invierno_64.gd"), preload("res://modelos/lucia_64.gd"),
	preload("res://modelos/alvaro_64.gd"), preload("res://modelos/manu_64.gd"),
]
const TECLA := KEY_P
const OTROS: Array[String] = ["Remedios", "Angustias", "Fermín", "Manolo", "Vecina", "Vecino"]

const FRASES := [
	# Dani, el práctico: solo quiere cambiar la bombilla e irse a cenar
	{
		"mensaje": ["Remedios: ¿Alguien ha visto a Dani? Lleva una bombilla."],
		"salida": ["Remedios: Si te matan, que sea en enero.", "Remedios: Este año todavía cobro la ayuda por ti."],
		"tele": ["Vecina: ¡Niño! No salgas en la tele con esa pinta."],
		"pelota": ["Vecino: Aquí está prohibido jugar a la pelota.", "Están atacando los pavos.", "Vecino: Los pavos no pone nada."],
		"carteles": ["Ya está más limpio que con él."],
		"final": ["Hay un muerto en la barra.", "Manolo: Lleva ahí desde el vermú. Mientras consuma."],
		"Bola meada": ["Es limonada."],
		"Croqueta ardiendo": ["Por fuera quema.", "Por dentro sigue congelada."],
		"Verbena": ["Vecina: ¡Baja eso, que mañana se trabaja!", "¿Quién?"],
		"Francotirador": ["Por aquí se ve hasta Cuenca."],
		"De culo": ["Así va la gente al Ayuntamiento."],
		"Abuelo de la siesta": ["Clavado al de verdad.", "Solo se levanta para eso."],
		"Chocolate hirviendo": ["A la temperatura del bar Manolo.", "Se podrá beber en marzo."],
		"Supositorio": ["Lo pone en la caja: vía rectal.", "Por delante también funciona."],
		"balon": ["Un balón de los duros.", "Este dejó sin hijos al profesor de gimnasia."],
		"desatascador": ["El desatascador del bar Manolo.", "Está sin estrenar. Eso explica el baño."],
		"radiocasete": ["El radiocasete de la peña.", "La cinta lleva dentro desde el 92. No sale."],
		"bazuca": ["Un bazuca con vacas.", "Es de una subvención para la ganadería."],
		"muneco": ["Un muñeco de mi abuelo.", "Le aprietas la barriga y hace lo mismo que él."],
		"churrera": ["La churrera de las fiestas.", "El aceite es el mismo desde el 2003."],
		"dardos": ["Una Pupamatic, del bazar.", "La retiraron en doce países. Aquí la rebajaron."],
		"gallina": ["La gallina de mi abuela.", "Pone sola. Solo hay que apretar."],
		"tupper": ["Croquetas de la boda de mi prima.", "Ya se ha divorciado dos veces."],
	},
	# Lucía, la mandona: nieta de Angustias, la de la ventanilla. Usa las normas para salirse con la suya
	{
		"mensaje": ["Angustias: ¿Alguien ha visto a mi nieta? Se ha llevado la carpeta."],
		"salida": ["Angustias: Si te matan, trae el justificante.", "Angustias: Sin justificante no es muerte. Es ausencia."],
		"tele": ["Vecina: ¡Niña! No salgas en la tele con esa pinta."],
		"pelota": ["Vecino: Aquí está prohibido jugar a la pelota.", "Artículo siete. También prohíbe tender ahí.", "Vecino: Juega, juega."],
		"carteles": ["Propaganda fuera de plazo. Retirada."],
		"final": ["Ese señor lleva dos días muerto.", "Manolo: Y sin pedir la cuenta."],
		"Bola meada": ["Consta como limonada."],
		"Croqueta ardiendo": ["Lleva un aviso de que quema.", "Lo he puesto yo. Después."],
		"Verbena": ["Vecina: ¡Baja eso, que mañana se trabaja!", "Tengo permiso hasta las doce. Lo he firmado yo."],
		"Francotirador": ["Desde aquí se ven tres infracciones."],
		"De culo": ["Así se entra en una reunión de vecinos."],
		"Abuelo de la siesta": ["En horario de descanso no atiende.", "Fuera del horario, tampoco."],
		"Chocolate hirviendo": ["Según la etiqueta es cacao.", "La etiqueta también es de mentira."],
		"Supositorio": ["El prospecto tiene cuarenta páginas.", "En ninguna sale un pavo. Luego se puede."],
		"balon": ["Un balón reglamentario.", "El reglamento no dice a qué altura."],
		"desatascador": ["El del bar Manolo. Sanidad lo pidió en 2016.", "Sanidad no ha vuelto."],
		"radiocasete": ["El radiocasete de la peña.", "No admiten niñas. Se lo he requisado."],
		"bazuca": ["Un bazuca con vacas.", "Las vacas llevan su chip. El bazuca, nada."],
		"muneco": ["El muñeco de un abuelo.", "En mi casa el de verdad hace menos."],
		"churrera": ["Esto no ha pasado una inspección en su vida.", "Hoy tampoco."],
		"dardos": ["Una Pupamatic. De tres a seis años.", "Yo tengo nueve. Es un agravante."],
		"gallina": ["Una gallina sin registrar.", "Si alguien pregunta, es un familiar."],
		"tupper": ["Croquetas sin fecha de caducidad.", "No es que no caduquen. Es que no lo pone."],
	},
	# Álvaro, el listillo: hijo de Fermín, el concejal. De todo saca tajada
	{
		"mensaje": ["Fermín: ¿Alguien ha visto a mi hijo? Lleva mi tarjeta."],
		"salida": ["Fermín: Si te matan, que no salga mi apellido.", "Fermín: Usa el de tu madre."],
		"tele": ["Vecina: ¡Niño! No salgas en la tele con esa pinta.", "Este chaleco vale más que su casa."],
		"pelota": ["Vecino: Aquí está prohibido jugar a la pelota.", "¿Usted sabe quién es mi padre?", "Vecino: Por eso te lo digo."],
		"carteles": ["Por pegarlos me pagó.", "Por quitarlos me va a pagar más."],
		"final": ["Hay un muerto en la barra.", "Manolo: Es el único al que tu padre no le debe nada."],
		"Bola meada": ["Edición limitada."],
		"Croqueta ardiendo": ["En la capital a esto lo llaman flambear.", "Y son dieciocho euros."],
		"Verbena": ["Vecina: ¡Baja eso, que mañana se trabaja!", "Hable con Festejos. Es mi padre."],
		"Francotirador": ["Desde aquí se ve nuestro chalé.", "El que no tenemos."],
		"De culo": ["Así entró mi padre en la lista."],
		"Abuelo de la siesta": ["Ocho horas pegado al mismo sitio.", "Este acaba de asesor."],
		"Chocolate hirviendo": ["El chocolate lo pagó el Ayuntamiento.", "Seis mil euros. Hay dos tazas."],
		"Supositorio": ["Es como la tasa de basuras.", "Primero te dicen que no lo vas a notar."],
		"balon": ["Un balón firmado.", "Por el que me lo vendió."],
		"desatascador": ["El desatascador del bar Manolo.", "Pieza única. Empezamos en cien."],
		"radiocasete": ["El radiocasete de la peña.", "Lo alquilo por horas. Por apagarlo cobro el doble."],
		"bazuca": ["Un bazuca con vacas.", "En la factura pone «material de oficina»."],
		"muneco": ["El muñeco de un abuelo.", "Lo hemos empadronado. Ya vota."],
		"churrera": ["La churrera de las fiestas.", "Lleva tres años alquilada. Comprarla era más barato."],
		"dardos": ["Una Pupamatic, del bazar.", "Las trajo mi tío. En la aduana pone «vacunas»."],
		"gallina": ["La gallina de una vecina.", "Se la he cambiado por una promesa."],
		"tupper": ["Croquetas de una boda.", "Sobraron doscientas. Se cobraron cuatrocientas."],
	},
	# Manu, nueve años y alma de jubilado: se ha criado en el bar de su tío Manolo
	{
		"mensaje": ["Manolo: ¿Alguien ha visto a mi sobrino? Hoy le toca cerrar."],
		"salida": ["Manolo: Si te matan, que sea antes de las ocho.", "Manolo: A partir de esa hora se me llena."],
		"tele": ["Vecina: ¡Niño! No salgas en la tele con esa pinta.", "Señora, yo a su edad ya no miraba por la ventana."],
		"pelota": ["Vecino: Aquí está prohibido jugar a la pelota.", "Y hacen bien. A mi edad ya no se juega.", "Vecino: ¿Cuántos tienes?", "Nueve."],
		"carteles": ["Este en el bar no tiene crédito."],
		"final": ["¿Ese sigue muerto?", "Manolo: Desde el vermú.", "Pues ponle otro."],
		"Bola meada": ["De esto en el bar se cobra a uno cincuenta."],
		"Croqueta ardiendo": ["Esto no es quemar.", "Quemar, quemaba el brasero."],
		"Verbena": ["Vecina: ¡Baja eso, que mañana se trabaja!", "En el 92 esto no le molestaba a nadie.", "Vecina: Tú no habías nacido."],
		"Francotirador": ["Yo de lejos veo bien.", "Lo que no veo son las cuentas."],
		"De culo": ["Así se aparcaba antes."],
		"Abuelo de la siesta": ["Este hombre sabe vivir.", "Que nadie lo despierte. Bueno."],
		"Chocolate hirviendo": ["Esto sí es chocolate.", "El de ahora se puede tragar."],
		"Supositorio": ["Antes te lo curaban todo con esto.", "O te curabas o te callabas."],
		"balon": ["Un balón de los de antes.", "Con uno de estos perdió mi tío el oído. Y el partido."],
		"desatascador": ["El desatascador de mi tío.", "Los domingos hace de cucharón."],
		"radiocasete": ["Esto sí es un aparato.", "Pesa. Lo bueno pesa."],
		"bazuca": ["Un bazuca con vacas.", "Una vaca de las de ahora no llega ni a la esquina."],
		"muneco": ["Un muñeco de un abuelo.", "Por fin alguien de mi edad."],
		"churrera": ["La churrera de las fiestas.", "El churro de antes salía más recto."],
		"dardos": ["Plástico.", "La de madera te dejaba tuerto, pero duraba."],
		"gallina": ["Una gallina.", "La única que madruga en esta calle."],
		"tupper": ["Croquetas del mes pasado.", "Ahora es cuando empiezan a estar buenas."],
	},
]

static var quien := 0              ## Con quién se juega. Se mantiene al reiniciar el mapa


static func nombre() -> String:
	return NOMBRES[quien]


static func modelo() -> PersonajeInvierno64:
	return MODELOS[quien].new()


static func siguiente() -> void:
	quien = (quien + 1) % NOMBRES.size()


## Lo que dice el protagonista en esa situación, con los nombres puestos. Vacío si no tiene nada que decir.
static func frases(clave: String) -> Array:
	return FRASES[quien].get(clave, []).map(func(f: String) -> String:
		return f if f.get_slice(": ", 0) in OTROS else "%s: %s" % [nombre(), f])


static func toca(evento: InputEvent) -> bool:
	var tecla := evento as InputEventKey
	return tecla != null and tecla.pressed and not tecla.echo and tecla.physical_keycode == TECLA
