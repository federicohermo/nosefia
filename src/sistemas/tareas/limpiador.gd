## El nodo que limpia adentro del motor: recibe cada uso, se lo pasa al dominio y publica lo que el
## dominio contestó.
##
## **Traduce, no decide.** Qué hace cada útil sobre qué, qué jabón borra cada mancha y cuándo el
## piso está limpio son preguntas de `PisoDelLocal`, que es donde tienen test. Los `match` de este
## archivo son el valor que devolvió el dominio y el estado nulo del cableado.
##
## **No lleva un flag de «ya la conté»**: le pide al reloj que complete `Tarea.Tipo.LIMPIAR` cada
## vez que el piso queda limpio, y el `Turno` ya sabe que la segunda vez no cuenta. Un flag acá
## sería esa misma regla escrita en la capa que traduce.
class_name Limpiador
extends Node

## Un gesto que cambió algo. Se llaman por lo que pasó. El audio se ata por el nombre de la señal:
## una fila de la tabla de sonidos las hace sonar sin tocar este archivo.
signal balde_llenado
signal balde_tenido(agua: ReglasDeLaLimpieza.Agua)
signal balde_tenido_con(identidad: StringName, agua: ReglasDeLaLimpieza.Agua)
signal balde_vaciado
signal mopa_mojada(agua: ReglasDeLaLimpieza.Agua)
signal mopa_guardada
signal piso_humedecido

## La pasada que borra una mancha. Es la que suena con la mopa en la tabla de sonidos.
signal pasada_dada(lugar: PisoDelLocal.Lugar)

## Un uso que no hizo nada, con el motivo que contestó el dominio.
signal uso_rechazado(motivo: ReglasDeLaLimpieza.Resultado)
## Una pasada por una mancha que no la borró, con el motivo: es lo que piensa el protagonista.
signal pasada_rechazada(lugar: PisoDelLocal.Lugar, motivo: ReglasDeLaLimpieza.Resultado)
## La pasada que no borró por el jabón. Es la única de los rechazos que suena en la tabla.
signal pasada_con_jabon_equivocado(lugar: PisoDelLocal.Lugar)

## La carga de la mopa llegó a cero en este paso.
signal mopa_secada

## Entra por `@export` y no como autoload: está medido que `gate_de_capas.py` no ve un autoload
## nombrado por su nombre global, así que esa puerta cruzaría capas sin dejar rastro.
@export var reloj: RelojDelTurno

var _piso: PisoDelLocal = null


## Le entrega al limpiador el piso de la noche.
##
## El piso se recibe y no se construye acá para que cada jornada arranque sucia, con el balde vacío
## y la mopa seca, sin que este nodo sepa qué es una jornada.
func arrancar(piso: PisoDelLocal) -> void:
	_piso = piso


func piso() -> PisoDelLocal:
	return _piso


## El reloj sigue siendo el único que descuenta tiempo de la jornada.
func desgastar_mopa(en_la_mano: StringName, segundos: float, metros: float) -> void:
	if _piso == null or reloj == null or not reloj.corriendo():
		return
	if _piso.desgastar_mopa(en_la_mano, segundos, metros):
		mopa_secada.emit()


## Usa lo que se lleva en la mano sobre el balde, el lavatorio o el inodoro.
##
## **Devuelve exactamente lo que contestó el dominio** en vez de traducirlo a un `bool`: los
## rechazos se leen distinto adelante del jugador —«el balde está vacío», «ya tiene jabón»— y
## aplanarlos daría un solo cartel para situaciones que se resuelven distinto.
func usar(
	en_la_mano: StringName, objetivo: StringName, primario: bool = true
) -> ReglasDeLaLimpieza.Resultado:
	if not _cableado():
		return ReglasDeLaLimpieza.Resultado.SIN_EFECTO
	var resultado := _piso.usar(en_la_mano, objetivo, primario)
	match resultado:
		ReglasDeLaLimpieza.Resultado.BALDE_LLENADO:
			balde_llenado.emit()
		ReglasDeLaLimpieza.Resultado.BALDE_TENIDO:
			balde_tenido.emit(_piso.balde().agua())
			balde_tenido_con.emit(en_la_mano, _piso.balde().agua())
		ReglasDeLaLimpieza.Resultado.BALDE_VACIADO:
			balde_vaciado.emit()
		ReglasDeLaLimpieza.Resultado.MOPA_MOJADA:
			mopa_mojada.emit(_piso.mopa().agua())
		PisoDelLocal.MOPA_GUARDADA:
			if _piso.balde().tiene_agua():
				mopa_mojada.emit(_piso.mopa().agua())
			mopa_guardada.emit()
		_:
			uso_rechazado.emit(resultado)
	return resultado


## Pasa lo que se lleva en la mano por la mancha de ese lugar.
func pasar(en_la_mano: StringName, lugar: PisoDelLocal.Lugar) -> ReglasDeLaLimpieza.Resultado:
	if not _cableado():
		return ReglasDeLaLimpieza.Resultado.SIN_EFECTO
	var resultado := _piso.pasar(en_la_mano, lugar)
	if resultado != ReglasDeLaLimpieza.Resultado.MANCHA_BORRADA:
		uso_rechazado.emit(resultado)
		pasada_rechazada.emit(lugar, resultado)
		if resultado == ReglasDeLaLimpieza.Resultado.JABON_EQUIVOCADO:
			pasada_con_jabon_equivocado.emit(lugar)
		return resultado
	pasada_dada.emit(lugar)
	if _piso.esta_limpio():
		reloj.completar(reloj.obligatoria(Tarea.Tipo.LIMPIAR))
	return resultado


func humedecer_piso(en_la_mano: StringName, habilitado: bool) -> ReglasDeLaLimpieza.Resultado:
	if not _cableado():
		return ReglasDeLaLimpieza.Resultado.SIN_EFECTO
	var resultado := _piso.humedecer_piso(en_la_mano, habilitado)
	if resultado == ReglasDeLaLimpieza.Resultado.CHARCO_DEJADO:
		piso_humedecido.emit()
	else:
		uso_rechazado.emit(resultado)
	return resultado


## Un cableado incompleto es un `.tscn` mal armado y no un rechazo del juego: sale por el panel de
## depuración, que es donde se lee.
func _cableado() -> bool:
	if _piso == null or reloj == null:
		push_error("Limpiador sin cablear: revisar almacen.tscn y almacen.gd")
		return false
	return true
