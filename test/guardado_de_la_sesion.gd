## Aparta el guardado, las preferencias, los logros y la sesión de la corrida de tests: ningún caso
## lee ni escribe la partida, las preferencias, los logros ni la sesión del usuario.
##
## Las escenas arman su guardado solas, con la ruta por defecto. Esta ruta se fija una vez,
## antes de la primera suite, y la carpeta se borra al terminar. Lo registra `project.godot`,
## en `gdunit4/hooks/session_hooks`.
##
## Cada caso arranca también sin guardado, sin preferencias y sin logros: un caso que cierra la
## noche escribe, y el siguiente que levanta el almacén arrancaría en otra jornada; uno que mueve
## una barra dejaría al siguiente con otro volumen; uno que desbloquea un logro dejaría al siguiente
## sin poder ganarlo; uno que entrega un toque dejaría al siguiente en modo táctil.
extends GdUnitTestSessionHook

## Una carpeta por proceso: `user://` es uno solo por proyecto, y lo comparten todas las
## corridas a la vez, de cualquier worktree. Con una carpeta fija, el cierre de una corrida borra
## el guardado que otra está por leer.
var carpeta := "user://guardado_de_los_tests_%d" % OS.get_process_id()


func _init() -> void:
	super(
		"Guardado de la sesión",
		"Aparta la partida, las preferencias y los logros del usuario de la corrida de tests."
	)


func startup(session: GdUnitTestSession) -> GdUnitResult:
	_borrar_la_carpeta()
	DirAccess.make_dir_recursive_absolute(carpeta)
	Guardado.ruta_por_defecto = carpeta.path_join("partida.guardado")
	ArchivoDePreferencias.ruta_por_defecto = carpeta.path_join("preferencias.datos")
	ArchivoDeLogros.ruta_por_defecto = carpeta.path_join("logros.datos")
	ArchivoDeSesion.ruta_por_defecto = carpeta.path_join("sesion.datos")
	session.test_event.connect(_al_llegar_un_evento)
	return GdUnitResult.success()


func shutdown(_session: GdUnitTestSession) -> GdUnitResult:
	_borrar_la_carpeta()
	return GdUnitResult.success()


func _al_llegar_un_evento(evento: GdUnitEvent) -> void:
	if evento.type() == GdUnitEvent.TESTCASE_BEFORE:
		Guardado.new().borrar()
		ArchivoDePreferencias.new().borrar()
		ArchivoDeLogros.new().borrar()
		ArchivoDeSesion.new().borrar()
		DetectorDeModoDeEntrada.olvidar()


func _borrar_la_carpeta() -> void:
	if not DirAccess.dir_exists_absolute(carpeta):
		return
	for archivo: String in DirAccess.get_files_at(carpeta):
		DirAccess.remove_absolute(carpeta.path_join(archivo))
	DirAccess.remove_absolute(carpeta)
