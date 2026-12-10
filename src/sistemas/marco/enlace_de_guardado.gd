## El llamador del guardado: al cerrar cada jornada le pregunta a la política qué hacer y lo hace.
## Con una cuenta iniciada, lo que escribe o borra también viaja a la nube.
class_name EnlaceDeGuardado
extends Node

var _ciclo: CicloDeJornadas
var _guardado: Guardado
var _nube: TraductorDeLaNube


func _init(ciclo: CicloDeJornadas, guardado: Guardado, nube: TraductorDeLaNube = null) -> void:
	_ciclo = ciclo
	_guardado = guardado
	_nube = nube
	_ciclo.jornada_cerrada.connect(_al_cerrar_la_jornada)


func _al_cerrar_la_jornada(_jornada: int, _cumplidas: int) -> void:
	guardar()


func guardar() -> void:
	var partida := _ciclo.partida()
	match PoliticaDeGuardado.accion(partida):
		PoliticaDeGuardado.Accion.ESCRIBIR:
			var datos := PoliticaDeGuardado.datos(partida)
			_guardado.escribir(datos)
			if _nube != null:
				_nube.subir_la_partida(datos)
		PoliticaDeGuardado.Accion.BORRAR:
			borrar()


## Borra la partida de acá y, con cuenta, la de la nube. Los logros quedan.
func borrar() -> void:
	_guardado.borrar()
	if _nube != null:
		_nube.borrar_la_partida()
