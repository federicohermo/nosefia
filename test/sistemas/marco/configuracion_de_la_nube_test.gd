## La configuración de la nube: la clave que viaja en el juego es la pública, y ninguna con poder de
## administrador aparece en el código ni en el export.
extends GdUnitTestSuite

const PREFIJO_DE_LA_CLAVE_PUBLICA := "sb_publishable_"
const CARPETAS := ["res://src"]
const ARCHIVOS := ["res://export_presets.cfg", "res://project.godot"]


## Armada por partes: este mismo archivo no se puede encontrar a sí mismo.
func _clave_de_administrador() -> String:
	return "service" + "_role"


func _textos_del_juego() -> Array[String]:
	var textos: Array[String] = []
	for ruta: String in ARCHIVOS:
		textos.append(FileAccess.get_file_as_string(ruta))
	for carpeta: String in CARPETAS:
		textos.append_array(_textos_de(carpeta))
	return textos


func _textos_de(carpeta: String) -> Array[String]:
	var textos: Array[String] = []
	for archivo: String in DirAccess.get_files_at(carpeta):
		if archivo.ends_with(".gd") or archivo.ends_with(".tscn") or archivo.ends_with(".tres"):
			textos.append(FileAccess.get_file_as_string(carpeta.path_join(archivo)))
	for subcarpeta: String in DirAccess.get_directories_at(carpeta):
		textos.append_array(_textos_de(carpeta.path_join(subcarpeta)))
	return textos


func test_el_proyecto_es_una_url_segura_y_la_clave_es_la_publica() -> void:  # AC-CLD-027
	assert_str(ConfiguracionDeLaNube.URL_DEL_PROYECTO).starts_with("https://")
	assert_str(ConfiguracionDeLaNube.CLAVE_PUBLICA).starts_with(PREFIJO_DE_LA_CLAVE_PUBLICA)


func test_ninguna_clave_de_administrador_viaja_en_el_juego_ni_en_el_export() -> void:  # AC-CLD-027
	var textos := _textos_del_juego()
	assert_bool(textos.size() > 1).is_true()
	for texto: String in textos:
		assert_bool(texto.to_lower().contains(_clave_de_administrador())).is_false()
