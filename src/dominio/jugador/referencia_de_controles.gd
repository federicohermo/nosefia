## El contexto declara qué gesto consume cada acción y cómo se nombra, sin predecir su resultado.
class_name ReferenciaDeControles
extends RefCounted

enum Linea {
	EXAMINAR_LA_MANO,
	EXAMINAR,
	AGARRAR,
	DEJAR,
	INTERACTUAR,
	SACAR_PRODUCTO,
	METER_PRODUCTO,
	ABRIR,
	CERRAR,
	MIRAR,
	HABLAR,
	ENTREGAR,
	LLENAR,
	VACIAR,
	VERTIR,
	MOJAR,
	METER,
	LIMPIAR,
	INTERACTUAR_PRIMARIO,
	MOJAR_PRIMARIO,
	VOLVER,
	CONSUMIR,
	NINGUNA,
}
enum Mira { NADA, LEVANTABLE, FIJO, CAJA }
enum Ruta { GENERICA, PEDIR_USO, ACCIONAR, INTERACTUAR, USAR, IGNORAR }
## Qué cosa es lo que hay en la mano o en la mira: de ella sale el ícono del botón táctil.
enum Familia {
	NINGUNA, OTRO, BALDE, MOPA, CAJA, PRODUCTO, PAPEL, BOLSA, PERSONA, PUERTA, LECTOR, APARATO
}


class Contexto:
	extends RefCounted
	var primario: Linea = Linea.NINGUNA
	var secundario: Linea = Linea.NINGUNA
	var ruta_primaria: Ruta = Ruta.GENERICA
	var ruta_secundaria: Ruta = Ruta.PEDIR_USO
	## La familia del objetivo que no es un objeto: la declara quien lo atiende.
	var familia: Familia = Familia.NINGUNA


const FORMATO := "[%s] %s"
const FAMILIAS_POR_ID: Dictionary[StringName, Familia] = {
	ReglasDeLaLimpieza.ID_DEL_BALDE: Familia.BALDE,
	ReglasDeLaLimpieza.ID_DE_LA_MOPA: Familia.MOPA,
	ReglasDelJugador.ID_DE_LA_CAJA_DE_REPOSICION: Familia.CAJA,
	&"lata_de_tomate": Familia.PRODUCTO,
	&"cuaderno_del_deposito": Familia.PAPEL,
	&"documento_impreso": Familia.PAPEL,
	&"nota_bajo_la_puerta": Familia.PAPEL,
}
const TEXTOS: Dictionary[Linea, String] = {
	Linea.EXAMINAR_LA_MANO: "Examinar (mano)",
	Linea.EXAMINAR: "Examinar",
	Linea.AGARRAR: "Agarrar",
	Linea.DEJAR: "Dejar",
	Linea.INTERACTUAR: "Interactuar",
	Linea.SACAR_PRODUCTO: "Sacar producto",
	Linea.METER_PRODUCTO: "Meter producto",
	Linea.ABRIR: "Abrir",
	Linea.CERRAR: "Cerrar",
	Linea.MIRAR: "Mirar",
	Linea.HABLAR: "Hablar",
	Linea.ENTREGAR: "Entregar",
	Linea.LLENAR: "Llenar",
	Linea.VACIAR: "Vaciar",
	Linea.VERTIR: "Vertir",
	Linea.MOJAR: "Mojar",
	Linea.METER: "Meter",
	Linea.LIMPIAR: "Limpiar",
	Linea.INTERACTUAR_PRIMARIO: "Interactuar",
	Linea.MOJAR_PRIMARIO: "Mojar",
	Linea.VOLVER: "Volver",
	Linea.CONSUMIR: "Consumir",
}


## La familia de lo que se levanta. Lo que no tiene una propia es `OTRO`.
static func familia_de(objeto: ObjetoDelAlmacen) -> Familia:
	if objeto == null:
		return Familia.NINGUNA
	if objeto is UnidadDeProducto or ReglasDeLaLimpieza.JABONES.has(objeto.id):
		return Familia.PRODUCTO
	if objeto is Ticket:
		return Familia.PAPEL
	if String(objeto.id).begins_with(ReglasDeLaBasura.PREFIJO_DE_LA_BOLSA):
		return Familia.BOLSA
	return FAMILIAS_POR_ID.get(objeto.id, Familia.OTRO)


## Suspendido, la referencia queda vacía; sólo el examen ofrece la salida, porque se sale con la
## misma tecla que lo abrió y la pantalla no lo dice.
static func lineas(
	con_la_mano: bool, mira: Mira, contexto: Contexto, suspendido: bool, examinando: bool = false
) -> Array[Linea]:
	var valen: Array[Linea] = []
	if suspendido:
		if examinando:
			valen.append(Linea.VOLVER)
		return valen
	if con_la_mano:
		valen.append(Linea.EXAMINAR_LA_MANO)
	elif mira != Mira.NADA:
		valen.append(Linea.EXAMINAR)
	if contexto.ruta_primaria == Ruta.GENERICA:
		if con_la_mano:
			valen.append(Linea.DEJAR)
		elif mira in [Mira.LEVANTABLE, Mira.CAJA]:
			valen.append(Linea.AGARRAR)
	elif contexto.primario != Linea.NINGUNA and mira != Mira.NADA:
		valen.append(contexto.primario)
	if (
		contexto.secundario != Linea.NINGUNA
		and (mira != Mira.NADA or contexto.secundario == Linea.CONSUMIR)
	):
		valen.append(contexto.secundario)
	return valen


static func ruta(primario: bool, contexto: Contexto, suspendido: bool) -> Ruta:
	if suspendido:
		return Ruta.IGNORAR
	return contexto.ruta_primaria if primario else contexto.ruta_secundaria


static func texto(linea: Linea, control: String) -> String:
	return "" if control.is_empty() else FORMATO % [control, TEXTOS[linea]]


static func accion(linea: Linea) -> StringName:
	if linea in [Linea.EXAMINAR_LA_MANO, Linea.EXAMINAR, Linea.VOLVER]:
		return ReglasDeLosObjetos.ACCION_EXAMINAR
	if (
		linea
		in [
			Linea.SACAR_PRODUCTO,
			Linea.INTERACTUAR,
			Linea.LIMPIAR,
			Linea.VERTIR,
			Linea.MOJAR,
			Linea.CONSUMIR,
		]
	):
		return ReglasDelJugador.ACCION_USAR
	return ReglasDeLosObjetos.ACCION_AGARRAR


static func contexto_primario(linea: Linea, destino: Ruta = Ruta.PEDIR_USO) -> Contexto:
	var contexto := Contexto.new()
	contexto.primario = linea
	contexto.ruta_primaria = destino
	contexto.ruta_secundaria = Ruta.IGNORAR
	return contexto


static func contexto_de_la_caja(caja: ContenidoDeLaCaja, sostenido: ObjetoDelAlmacen) -> Contexto:
	var contexto := Contexto.new()
	contexto.ruta_secundaria = Ruta.IGNORAR
	if caja.uso(sostenido, true) == ContenidoDeLaCaja.Gesto.METER:
		contexto.ruta_primaria = Ruta.PEDIR_USO
		if caja.gesto_posible(sostenido, true) == ContenidoDeLaCaja.Gesto.METER:
			contexto.primario = Linea.METER_PRODUCTO
	elif caja.uso(sostenido, false) == ContenidoDeLaCaja.Gesto.SACAR:
		contexto.ruta_secundaria = Ruta.PEDIR_USO
		if caja.gesto_posible(sostenido, false) == ContenidoDeLaCaja.Gesto.SACAR:
			contexto.secundario = Linea.SACAR_PRODUCTO
	return contexto


## Limpiar y verter son del secundario: el primario no suelta la mopa sobre la mancha, y sí deja el
## jabón sobre el balde. Con la mopa, `MOJAR` es el par sobre el balde: mete por primario y moja
## por secundario.
static func contexto_del_uso(efecto: Uso.Efecto, balde_con_agua: bool = false) -> Contexto:
	var verbos := {
		Uso.Efecto.LLENAR: Linea.LLENAR,
		Uso.Efecto.VACIAR: Linea.VACIAR,
		Uso.Efecto.ENJUAGAR: Linea.MOJAR_PRIMARIO,
	}
	match efecto:
		Uso.Efecto.LIMPIAR:
			var contexto := Contexto.new()
			contexto.secundario = Linea.LIMPIAR
			contexto.ruta_primaria = Ruta.IGNORAR
			return contexto
		Uso.Efecto.TENIR:
			var contexto := Contexto.new()
			contexto.secundario = Linea.VERTIR
			return contexto
		Uso.Efecto.MOJAR:
			var contexto := contexto_primario(Linea.METER)
			contexto.ruta_secundaria = Ruta.PEDIR_USO
			if balde_con_agua:
				contexto.secundario = Linea.MOJAR
			return contexto
	return contexto_primario(verbos[efecto]) if verbos.has(efecto) else null


static func contexto_del_lector(sostenido: ObjetoDelAlmacen, presente: bool) -> Contexto:
	if not presente:
		var ausente := Contexto.new()
		ausente.ruta_secundaria = Ruta.IGNORAR
		return ausente
	if sostenido == null:
		return _de(Familia.LECTOR, contexto_primario(Linea.NINGUNA, Ruta.IGNORAR))
	return _de(
		Familia.LECTOR,
		contexto_primario(
			Linea.INTERACTUAR_PRIMARIO if sostenido is UnidadDeProducto else Linea.NINGUNA
		)
	)


static func contexto_del_descarte(sostenido: ObjetoDelAlmacen, destino: StringName) -> Contexto:
	if Ticket.se_desecha_en(sostenido, destino):
		return contexto_primario(Linea.INTERACTUAR_PRIMARIO)
	return null


static func contexto_del_tacho(con_bolsa: bool, con_la_mano: bool) -> Contexto:
	return _de(
		Familia.BOLSA,
		contexto_primario(
			Linea.INTERACTUAR_PRIMARIO if con_bolsa and not con_la_mano else Linea.NINGUNA
		)
	)


static func contexto_de_atencion(habilitada: bool, atendido: bool, con_la_mano: bool) -> Contexto:
	if not habilitada:
		return Contexto.new()
	var linea := Linea.ENTREGAR if atendido and con_la_mano else Linea.HABLAR
	return _de(Familia.PERSONA, contexto_primario(linea))


static func contexto_de_lo_fijo(abierta: bool = false, nota: bool = false) -> Contexto:
	var linea := Linea.MIRAR if nota else (Linea.CERRAR if abierta else Linea.ABRIR)
	var contexto := contexto_primario(linea, Ruta.ACCIONAR)
	return _de(Familia.PAPEL, contexto) if nota else contexto


static func contexto_del_contenedor(con_la_mano: bool) -> Contexto:
	var linea := Linea.INTERACTUAR_PRIMARIO if con_la_mano else Linea.NINGUNA
	return _de(Familia.BOLSA, contexto_primario(linea, Ruta.INTERACTUAR))


## La tapa abierta del todo con algo en la mano es parte del contenedor: desecha como su cuerpo.
## Con la mano vacía, o cerrada o girando, alterna.
static func contexto_de_la_tapa(abierta: bool, recibe: bool, con_la_mano: bool) -> Contexto:
	if recibe and con_la_mano:
		return contexto_del_contenedor(true)
	return _de(Familia.BOLSA, contexto_de_lo_fijo(abierta))


static func _de(familia: Familia, contexto: Contexto) -> Contexto:
	contexto.familia = familia
	return contexto
