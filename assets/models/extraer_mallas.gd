## Guarda la malla de cada producto del modelo importado. Es el último paso del acomodador, y el
## único que corre adentro de Godot y no de Blender.
##
##     godot --headless --path . --script assets/models/extraer_mallas.gd
##
## Va después de `.claude/scripts/exportar_modelo.py`, que reimporta el `.glb`, y de
## `.claude/scripts/blender/disponer.py`, que escribe la disposición: la unidad de cada producto es
## **el nodo del modelo parado sobre una copia de su tanda**, y se la encuentra por esa posición y
## no por su nombre, que lo decide el `.glb`. Es el mismo criterio de
## `.github/scripts/verificar_modelo_exportado.gd`.
##
## Vive al lado de las mallas que escribe, y no con los scripts de `.claude/scripts/blender/`, que
## son de Blender: éste es de Godot.
##
## La malla viaja intacta, con su material: la vuelta y la escala las lleva el nodo de
## `contenido_del_estante.tscn`. Se sobrescribe su recurso declarado: renombrar el producto en
## el catálogo no debe dejar la escena apuntando a una malla que el extractor ya no actualiza.
extends SceneTree

const MODELO := "res://assets/models/SEPT_JUEGOS_PROTOTIPO.glb"
const DISPOSICION := "res://src/escenas/puestos/disposicion_de_la_gondola.tres"
const CONTENIDO := "res://src/escenas/puestos/contenido_del_estante.tscn"

## Cuánto puede separarse la unidad horneada de la copia sobre la que está parada, en metros.
const TOLERANCIA := 0.002


## Diferido: en `_initialize()` el árbol todavía no está andando, y un nodo agregado ahí no tiene
## posición en el mundo —`global_position` contesta cero con un error por cada nodo—.
func _initialize() -> void:
	_extraer.call_deferred()


func _extraer() -> void:
	var escena: PackedScene = load(MODELO)
	var modelo: Node3D = escena.instantiate()
	root.add_child(modelo)
	var disposicion: DisposicionDeLaGondola = load(DISPOSICION)
	var contenido := (load(CONTENIDO) as PackedScene).instantiate() as Node3D
	var mallas: Array[MeshInstance3D] = []
	for nodo: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		mallas.append(nodo)
	var fallas := 0
	for producto in Catalogo.todos():
		var bloque := disposicion.principales[producto.id]
		var posiciones := PackedVector3Array()
		if bloque.is_empty():
			# Una fuente exportable no necesita exhibición: su pose también sale del .blend.
			posiciones.append((contenido.get_child(producto.id) as Node3D).position)
		else:
			for indice in DisposicionDeLaGondola.copias(bloque):
				posiciones.append(DisposicionDeLaGondola.copia(bloque, indice).origin)
		var encima: Array[MeshInstance3D] = []
		for malla in mallas:
			for posicion in posiciones:
				if malla.global_position.distance_to(posicion) < TOLERANCIA:
					encima.append(malla)
					break
		if encima.size() != 1:
			push_error("%s: %d nodos del modelo sobre su tanda" % [producto.nombre, encima.size()])
			fallas += 1
			continue
		var ruta := ruta_de_la_malla(producto, contenido)
		var error := ResourceSaver.save(encima[0].mesh, ruta)
		if error != OK:
			push_error("%s: no se pudo guardar %s (%d)" % [producto.nombre, ruta, error])
			fallas += 1
			continue
		print("guardada: ", ruta)
	contenido.free()
	modelo.free()
	quit(1 if fallas > 0 else 0)


## El ID conserva la relación con la malla aunque cambie el nombre que lee el jugador.
static func ruta_de_la_malla(producto: Producto, contenido: Node3D) -> String:
	return (contenido.get_child(producto.id) as MeshInstance3D).mesh.resource_path
