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
	# Dani, el normal: dice que no a todo y acaba yendo. Con los nervios le entra hipo
	{
		"mensaje": ["Remedios: ¿Alguien ha visto a Dani? Lleva una bombilla."],
		"salida": ["Remedios: Si te matan, que sea en enero.", "Remedios: Este año todavía cobro la ayuda por ti."],
		"tele": ["Vecina: ¡Niño! No salgas en la tele con esa pinta."],
		"pelota": ["Vecino: Aquí está prohibido jugar a la pelota.", "Están atacando los pa... ¡hip! Los pavos.", "Vecino: Los pavos no pone nada."],
		"carteles": ["Ya está más limpio que con él."],
		"final": ["Hay un muerto en la ba... ¡hip! En la barra.", "Manolo: Lleva ahí desde el vermú. Mientras consuma."],
		"Bola meada": ["Es limo... ¡hip! Limonada."],
		"Croqueta ardiendo": ["Por fuera quema.", "Por dentro sigue congelada."],
		"Verbena": ["Vecina: ¡Baja eso, que mañana se trabaja!", "¿Quién?"],
		"Francotirador": ["Por aquí se ve hasta Cuenca."],
		"De culo": ["Así va la gente al Ayuntamiento."],
		"Abuelo de la siesta": ["Clavado al de verdad.", "Solo se levanta para eso."],
		"Chocolate hirviendo": ["A la temperatura del bar Manolo.", "Se podrá beber en marzo."],
		"Supositorio": ["Lo pone en la caja: vía rectal.", "Por delante también funciona."],
		"balon": ["Un balón de los duros.", "Este dejó sin hijos al profesor de gimnasia."],
		"desatascador": ["Yo eso no lo toco.", "Está sin estrenar. Eso explica el baño."],
		"radiocasete": ["El radiocasete de la peña.", "La cinta lleva dentro desde el 92. No sale."],
		"bazuca": ["No pienso usar un bazuca con vacas.", "Bueno. Una vaca."],
		"muneco": ["Un muñeco de mi abuelo.", "Le aprietas la barriga y hace lo mismo que él."],
		"churrera": ["La churrera de las fiestas.", "El aceite es el mismo desde el 2003."],
		"dardos": ["Una Pupamatic. La retiraron en doce países.", "Yo solo venía a cambiar una bombilla. Trae."],
		"gallina": ["La gallina de mi abuela.", "Pone sola. Solo hay que apretar."],
		"tupper": ["Croquetas de la boda de mi prima.", "Ya se ha divorciado dos veces."],
	},
	# Lucía, la que discute por lo justo: nieta de Angustias, la de la ventanilla. Prefiere tener razón a salvarse
	{
		"mensaje": ["Angustias: ¿Alguien ha visto a mi nieta? Se ha llevado la carpeta."],
		"salida": ["Angustias: Si te matan, trae el justificante.", "Angustias: Sin justificante no es muerte. Es ausencia."],
		"tele": ["Vecina: ¡Niña! No salgas en la tele con esa pinta."],
		"pelota": ["Vecino: Aquí está prohibido jugar a la pelota.", "Artículo siete. También prohíbe tender ahí.", "Vecino: Juega, juega."],
		"carteles": ["Propaganda fuera de plazo. Retirada."],
		"final": ["Ese señor lleva dos días muerto. Quiero la hoja de reclamaciones.", "Manolo: La tiene él."],
		"Bola meada": ["Consta como limonada."],
		"Croqueta ardiendo": ["Quema. Lo advierte la caja.", "Lo he escrito yo. Después."],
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
	# Álvaro, el egoísta que manipula: hijo de Fermín, el concejal. Vende a sus amigos y se ofende si se enteran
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
		"balon": ["Un balón de Manu.", "Se lo guardo yo. Por si se lo roban."],
		"desatascador": ["El desatascador del bar Manolo.", "Pieza única. Empezamos en cien."],
		"radiocasete": ["El radiocasete de la peña.", "Lo alquilo por horas. Por apagarlo cobro el doble."],
		"bazuca": ["Un bazuca con vacas.", "En la factura pone «material de oficina»."],
		"muneco": ["El muñeco de un abuelo.", "Lo hemos empadronado. Ya vota."],
		"churrera": ["La churrera de las fiestas.", "Lleva tres años alquilada. Comprarla era más barato."],
		"dardos": ["Una Pupamatic, del bazar.", "Las trajo mi tío. En la aduana pone «vacunas»."],
		"gallina": ["La gallina de la abuela de Dani.", "Él cree que se ha perdido."],
		"tupper": ["Croquetas de una boda.", "Sobraron doscientas. Se cobraron cuatrocientas."],
	},
	# Manu, el de familia pobre: viste de su abuelo y come en el bar de su tío Manolo. No se queja, informa
	{
		"mensaje": ["Manolo: ¿Alguien ha visto a mi sobrino? Hoy le toca cerrar."],
		"salida": ["Manolo: Si te matan, que sea antes de las ocho.", "Manolo: A partir de esa hora se me llena."],
		"tele": ["Vecina: ¡Niño! No salgas en la tele con esa pinta.", "Esta pinta era de mi abuelo."],
		"pelota": ["Vecino: Aquí está prohibido jugar a la pelota.", "Yo no tengo pelota.", "Vecino: ¿Y esa?", "De su hijo."],
		"carteles": ["Con cuatro de estos mi madre ha puesto el techo."],
		"final": ["¿Ese señor se va a acabar las bravas?", "Manolo: Está muerto.", "Por eso pregunto."],
		"Bola meada": ["En mi casa a esto lo llaman agua caliente."],
		"Croqueta ardiendo": ["En mi casa esto es la calefacción.", "Luego se cena."],
		"Verbena": ["Vecina: ¡Baja eso, que mañana se trabaja!", "¿Dónde? Es para mi padre."],
		"Francotirador": ["Desde aquí se ve la tele del vecino.", "En casa la vemos así."],
		"De culo": ["Esta vaca tiene cuadra propia.", "Las hay con suerte."],
		"Abuelo de la siesta": ["Este tiene silla.", "En mi casa vamos por turnos."],
		"Chocolate hirviendo": ["En casa lo tomamos por Reyes.", "Una taza. Somos cinco."],
		"Supositorio": ["En casa tenemos uno.", "Lo guardamos para algo grave."],
		"balon": ["Un balón de verdad.", "El mío era una lata. También dolía."],
		"desatascador": ["El desatascador de mi tío.", "Los domingos hace de cucharón."],
		"radiocasete": ["Un radiocasete con pilas.", "El nuestro era sin."],
		"bazuca": ["Un bazuca con vacas.", "Tanta carne solo la había visto en un folleto."],
		"muneco": ["Un muñeco de un abuelo.", "El mío es de verdad. De su pensión comemos cinco."],
		"churrera": ["La churrera de las fiestas.", "El aceite me lo llevo. Todavía vale."],
		"dardos": ["Una Pupamatic. La pedí hace cuatro años.", "Me trajeron la caja."],
		"gallina": ["Una gallina.", "No le he puesto nombre. Por si acaso."],
		"tupper": ["Croquetas del mes pasado.", "En mi casa a eso lo llaman recién hechas."],
	},
]

## El grupo de los cuatro: sale igual juegues con quien juegues. Se lanzan desde CalleMayor.MOMENTOS
const GRUPO := {
	"plan": ["Dani: Voy a cambiar una bombilla. Nada más.", "Álvaro: Tengo un plan.", "Lucía: ¿Quién cobra?", "Álvaro: Eso es de la segunda parte."],
	"reclamacion": ["Lucía: Le he puesto una reclamación a un pavo.", "Dani: ¿Y qué ha dicho?", "Lucía: Tiene quince días."],
	"farola": ["Dani: Manu, ¿en tu casa hay luz?", "Manu: Nos la da la farola.", "Dani: Lleva fundida desde 2009.", "Manu: Ya. Pero es gratis."],
	"ayuda": ["Manu: Nos han denegado la ayuda de la luz.", "Lucía: ¿Por qué?", "Manu: Piden un recibo de la luz."],
	"parte": ["Álvaro: He vendido vuestra parte.", "Dani: ¿Qué parte?", "Álvaro: Ya ninguna."],
}

static var quien := 0              ## Con quién se juega. Se mantiene al reiniciar el mapa


static func nombre() -> String:
	return NOMBRES[quien]


static func modelo() -> PersonajeInvierno64:
	return MODELOS[quien].new()


static func siguiente() -> void:
	quien = (quien + 1) % NOMBRES.size()


## Lo que dice el protagonista en esa situación, con los nombres puestos. Vacío si no tiene nada que decir.
static func frases(clave: String) -> Array:
	if GRUPO.has(clave):
		return GRUPO[clave]
	return FRASES[quien].get(clave, []).map(func(f: String) -> String:
		return f if f.get_slice(": ", 0) in OTROS else "%s: %s" % [nombre(), f])


static func toca(evento: InputEvent) -> bool:
	var tecla := evento as InputEventKey
	return tecla != null and tecla.pressed and not tecla.echo and tecla.physical_keycode == TECLA
