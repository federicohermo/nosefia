## Qué hace cada cosa en la mano sobre cada otra: el efecto declarado para ese par, o ninguno.
class_name Uso
extends RefCounted

enum Efecto { NINGUNO, LIMPIAR, LLENAR, TENIR, MOJAR, VACIAR, ENJUAGAR, HUMEDECER, GUARDAR }

const MANCHA: StringName = &"mancha"
const PISO: StringName = &"piso"

var _combinaciones: Dictionary[Array, Efecto] = {}


## El balde se llena, se tiñe y se vacía; la mopa se moja, borra, se enjuaga y deja agua temporal.
static func para_el_almacen(jornada: int = ReglasDeLaPartida.PRIMERA_JORNADA) -> Uso:
	var uso := Uso.new()
	var balde := ReglasDeLaLimpieza.ID_DEL_BALDE
	var mopa := ReglasDeLaLimpieza.ID_DE_LA_MOPA
	uso.registrar(balde, ReglasDeLaLimpieza.ID_DEL_LAVATORIO, Efecto.LLENAR)
	for jabon: StringName in ReglasDeLaLimpieza.JABONES:
		if AnomaliasDeLaJornada.util_disponible(jabon, jornada):
			uso.registrar(jabon, balde, Efecto.TENIR)
	var poetico := AnomaliasDeLaJornada.id_de_poetico()
	if AnomaliasDeLaJornada.sustituye_azul(poetico, jornada):
		uso.registrar(poetico, balde, Efecto.TENIR)
	uso.registrar(mopa, balde, Efecto.MOJAR)
	uso.registrar(balde, ReglasDeLaLimpieza.ID_DEL_INODORO, Efecto.VACIAR)
	uso.registrar(mopa, MANCHA, Efecto.LIMPIAR)
	uso.registrar(mopa, ReglasDeLaLimpieza.ID_DEL_INODORO, Efecto.ENJUAGAR)
	uso.registrar(mopa, PISO, Efecto.HUMEDECER)
	return uso


## El par mopa sobre balde tiene dos gestos: el primario la mete y el secundario la moja en la mano.
static func resolver_con_gesto(efecto: Efecto, primario: bool) -> Efecto:
	if efecto == Efecto.MOJAR and primario:
		return Efecto.GUARDAR
	return efecto


func registrar(herramienta: StringName, objetivo: StringName, efecto: Efecto) -> bool:
	var par := [herramienta, objetivo]
	if efecto == Efecto.NINGUNO or _combinaciones.has(par):
		return false
	_combinaciones[par] = efecto
	return true


func resolver(herramienta: StringName, objetivo: StringName) -> Efecto:
	if herramienta == ObjetoDelAlmacen.SIN_ID:
		return Efecto.NINGUNO
	return _combinaciones.get([herramienta, objetivo], Efecto.NINGUNO)


func cantidad() -> int:
	return _combinaciones.size()
