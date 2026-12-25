## Agrupa los productos colocados y conserva cuerpos independientes al soltarlos.
extends Node3D

signal unidad_golpeada(nodo: Node3D, rapidez: float)

const ZonaDeReposicion := preload("res://src/escenas/puestos/zona_de_reposicion.gd")
const OclusionDeLaGondola := preload("res://src/escenas/puestos/oclusion_de_la_gondola.gd")
const GrupoDelPiso := preload("res://src/escenas/objetos/grupo_del_piso.gd")
const CajaDelDeposito := preload("res://src/escenas/objetos/caja_de_productos.gd")
const JugadorDelLocal := preload("res://src/escenas/jugador.gd")
const ContenedorDelLocal := preload("res://src/escenas/puestos/contenedor_de_basura.gd")
const OBJETO := preload("res://src/escenas/objetos/objeto_agarrable.tscn")
const CONTORNO := preload("res://src/sistemas/marco/aristas_del_foco.gdshader")
const LATERALES := preload("res://src/sistemas/marco/laterales_del_foco.gdshader")
const SIN_SUPERFICIE := preload("res://src/escenas/puestos/casillero_sin_superficie.gdshader")
const PRODUCTO := preload("res://src/escenas/puestos/producto_de_la_gondola.gdshader")
const POR_COLOCAR := preload("res://src/escenas/puestos/producto_por_colocar.gdshader")
const DISPOSICION_DE_PRUEBA := preload("res://src/escenas/puestos/disposicion_de_prueba.tres")
## La variante de Cindolor con la fecha de vencimiento en rojo en el dorso.
const MODELO_DEL_VENCIDO := preload("res://assets/models/producto_cindolor_vencido.res")
## Mismo arte vectorial de la etiqueta «¡VENCIDO!» del Cindolor para estampar cualquier vencido.
const SVG_ETIQUETA_VENCIDO := '<svg xmlns="http://www.w3.org/2000/svg" width="292" height="94" viewBox="0 0 742 240"><rect width="742" height="240" rx="17" fill="#e6da71"/><path fill="#b5121b" d="M202.46 111.48C202.35 111.28 201.74 110.37 201.54 110.16C201.24 109.76 201.24 109.15 200.93 108.74C200.63 108.23 199.91 108.13 199.3 108.23C198.49 108.33 198.19 109.35 198.29 110.06C198.29 111.08 199.41 112.81 200.22 113.21C200.52 113.42 200.73 113.42 201.03 113.42C201.95 113.42 202.66 112.5 202.46 111.48ZM201.03 173.71C201.44 173 200.83 172.19 200.12 171.78C200.02 171.78 199.61 171.78 199.51 171.68C199.2 170.56 199.1 169.44 199 168.33C198.69 164.66 198.8 161 198.9 157.34C199.1 147.79 199.61 138.23 199.81 128.67C199.81 126.84 200.02 124.91 199.81 122.97C199.71 122.16 198.8 121.75 197.98 121.86C196.76 121.96 196.76 123.69 196.76 124.91C196.66 136.4 195.95 147.99 195.74 159.48C195.74 162.22 195.74 164.97 195.85 167.61C196.05 169.65 196.35 174.12 198.19 175.04C198.49 175.14 198.69 175.24 199 175.24C199.81 175.24 200.63 174.53 201.03 173.71ZM229.91 151.45C231.64 150.94 233.16 149.72 234.28 148.29C243.43 136.19 249.03 113.31 251.57 98.77C252.08 95.93 252.48 93.08 252.69 90.23C252.79 87.89 252.79 85.45 252.08 83.32C251.77 82.3 250.96 81.79 250.35 81.79C249.54 81.79 248.82 82.4 248.82 83.62C248.82 83.72 249.23 84.33 249.23 84.54C249.84 86.16 249.74 87.89 249.64 89.62C249.43 94.3 248.52 99.08 247.5 103.76C245.27 115.14 242.21 126.53 237.23 137.11C235.61 140.57 233.98 144.12 231.33 146.97C230.62 147.79 229.71 148.4 228.69 148.6C228.08 148.6 227.37 148.4 226.76 147.99C225.64 147.28 224.72 146.16 223.91 145.14C219.13 138.02 217.2 128.77 215.67 120.43C213.84 109.65 213.34 98.67 212.22 87.79C212.22 87.28 212.22 86.88 212.12 86.37C212.12 86.27 212.32 85.76 212.32 85.66C212.22 84.44 211.4 83.93 210.69 83.93C209.88 83.93 209.07 84.64 209.07 85.86C209.07 86.57 209.17 87.28 209.17 87.89C210.29 99.49 210.9 111.18 213.03 122.57C214.56 130.8 217.51 143.62 223.91 149.72C224.93 150.53 226.05 151.24 227.27 151.55C228.18 151.65 229.1 151.65 229.91 151.45ZM303.43 149.51C305.26 148.5 303.84 145.85 302.01 146.77C295.5 150.43 290.31 152.26 282.79 152.26C271.09 152.26 263.57 146.36 262.86 134.67C262.65 131.41 262.75 128.06 263.06 124.8C263.26 122.16 263.47 119.62 263.67 116.97C270.79 115.45 277.8 113.52 284.92 112.3C286.55 111.99 288.28 111.69 290.01 111.38C291.94 111.08 291.53 108.43 289.8 108.43C287.57 108.43 280.35 109.96 278.01 110.57C273.33 111.59 268.65 112.81 263.98 113.82C264.99 104.47 266.42 95.21 268.04 85.96C271.3 85.66 274.55 85.25 277.8 84.94C284.41 84.23 291.02 83.83 297.73 83.32C299.77 83.11 299.46 80.06 297.43 80.27C287.87 80.98 278.41 81.79 268.96 82.81C268.75 82.2 268.14 81.79 267.53 81.79C266.82 81.79 266.11 82.2 265.6 83.11C263.98 83.22 262.45 83.32 260.92 83.42C258.79 83.52 258.99 86.57 261.13 86.47C262.35 86.37 263.57 86.27 264.89 86.16C263.26 95.52 261.94 104.87 260.92 114.33H260.52C259.4 114.33 258.89 116.06 259.7 116.77C259.91 117.08 260.31 117.18 260.62 117.28C260.52 117.89 260.52 118.4 260.42 119.01C260.01 123.38 259.7 127.86 259.7 132.43C259.7 147.18 268.35 155.31 282.38 155.31C291.33 155.31 295.9 153.48 303.43 149.51ZM312.17 150.23C312.17 150.12 311.97 149.21 311.97 149.11C311.87 148.4 311.97 147.68 311.97 147.07L312.58 139.75C313.9 123.08 315.22 106.3 318.17 89.83C318.38 88.91 318.58 87.99 318.88 87.08C319.29 88.2 319.6 89.21 319.9 90.33C321.02 94.2 322.04 98.16 323.05 102.03C324.99 109.35 327.02 116.57 329.26 123.79C330.99 129.48 335.36 143.11 340.14 147.07C341.05 147.79 342.48 148.29 343.7 148.29C348.27 148.29 349.9 140.36 350.61 137.01C352.14 129.89 352.75 122.67 353.36 115.55C354.17 105.99 354.47 96.43 353.76 86.98C353.66 85.55 353.36 81.28 351.32 81.28C350.41 81.28 349.7 82 349.8 83.01C349.9 83.42 350.1 83.62 350.2 83.93C350.61 84.84 350.81 88.71 350.92 89.62C351.32 98.98 350.92 108.43 350.1 117.79C349.49 123.99 348.88 130.19 347.66 136.29C347.15 138.74 346.54 141.28 345.32 143.62C345.12 144.12 344.71 144.63 344.31 145.04C344.1 145.24 343.8 145.34 343.49 145.34C341.66 145.34 339.63 141.79 338.92 140.36C336.48 135.79 334.75 130.8 333.12 125.82C330.68 118.4 328.54 110.87 326.51 103.35C325.29 98.67 324.17 93.99 322.85 89.42C322.34 87.69 321.83 85.76 320.82 84.23C320.31 83.42 319.49 82.91 318.68 82.91C317.26 82.91 316.34 84.64 316.04 85.86C314.82 90.03 314.31 94.4 313.7 98.67C311.67 113.11 310.44 127.75 309.33 142.29C309.12 143.72 308.61 149.21 309.12 150.53C309.43 151.24 310.04 151.65 310.65 151.65C311.36 151.65 312.07 151.14 312.17 150.23ZM405.21 135.58C406.23 134.36 405.21 133.04 404.1 133.04C403.69 133.04 403.18 133.24 402.88 133.65C399.11 138.33 395.45 143.11 390.67 146.77C387.62 149.11 383.56 151.34 379.59 151.34C377.96 151.34 376.34 150.84 374.81 150.33C369.32 147.68 366.78 142.19 365.86 136.5C364.64 128.87 365.05 120.84 366.57 113.31C367.49 108.53 368.81 103.76 370.74 99.38C372.47 95.42 376.84 86.57 381.83 86.57C385.49 86.57 387.93 89.21 389.66 92.16C391.08 94.3 391.59 96.94 392.1 99.38C392.4 100.3 392.4 101.42 393.11 102.13C393.42 102.43 393.83 102.64 394.23 102.64C395.05 102.64 395.66 102.13 395.76 101.21C395.86 100.71 395.45 100.2 395.35 99.69C393.83 92.57 390.37 83.52 381.73 83.52C380.91 83.52 380.1 83.62 379.39 83.83C373.08 85.96 368.4 96.43 366.37 102.13C363.73 109.86 362.2 118.19 362.1 126.43C362.1 133.85 362.81 143.01 368 148.8C370.85 152.16 375.01 154.39 379.49 154.39C390.17 154.39 399.11 143.31 405.21 135.58ZM418.03 149.31C417.32 148.8 416.81 146.67 416.71 145.95C416.1 143.31 415.69 140.67 415.38 138.02C414.06 125.92 414.26 113.52 415.28 101.42C415.79 95.01 416.4 88.6 417.42 82.3C417.52 81.69 417.82 81.28 418.13 80.88C418.23 80.67 418.23 80.16 418.13 79.96C417.93 78.84 416.71 78.54 415.79 79.15C414.98 79.76 414.57 80.88 414.37 81.79C413.15 89.52 412.43 97.35 411.93 105.18C411.11 117.48 411.11 129.89 412.84 142.09C413.15 143.82 413.45 145.55 413.86 147.18C414.16 148.6 415.28 151.55 416.71 152.06C418.54 152.56 419.55 150.43 418.03 149.31ZM435.82 154.39C447.62 153.78 463.99 141.07 471.51 131.92C473.65 129.28 475.48 126.23 476.8 122.97C478.33 119.31 479.04 115.25 478.73 111.28C477.41 95.52 464.19 86.06 449.55 84.23C446.7 83.83 443.85 83.62 440.91 83.62C438.36 83.62 435.92 83.83 433.38 84.13C431.96 84.23 428.09 84.74 427.28 85.96C426.37 87.08 427.59 89.11 429.21 88.91C429.52 88.91 429.82 88.71 430.13 88.4C430.23 88.3 430.43 87.79 430.53 87.69C430.74 87.69 430.84 87.69 430.94 87.59C430.64 88.71 430.43 91.05 430.33 91.76C429.42 101.42 427.99 111.08 427.48 120.84C427.18 126.94 427.38 133.04 428.2 139.14C428.7 142.4 429.62 145.95 431.65 148.6C432.26 149.31 433.38 150.02 434.3 150.02C435.11 150.02 435.52 149.41 435.62 148.7C435.72 147.99 435.11 147.38 434.5 147.07C434.09 146.87 433.38 145.65 433.08 145.24C431.86 142.7 431.35 139.75 431.04 136.9C430.33 131.01 430.23 125.01 430.64 119.11C430.74 116.77 433.28 89.72 433.99 88.5C434.3 87.99 434.09 87.49 433.79 87.08C435.92 86.88 438.16 86.77 440.3 86.77C453.01 86.77 466.12 89.83 472.83 101.72C474.87 105.28 475.89 109.65 475.68 113.82C475.17 125.92 465.62 135.07 456.46 141.79C451.38 145.55 445.69 148.9 439.58 150.73C437.55 151.34 435.31 151.34 433.18 151.14C431.04 150.84 430.64 153.89 432.77 154.09C433.79 154.29 434.8 154.39 435.82 154.39ZM529.27 129.28C532.12 122.16 533.24 114.33 532.83 106.7C532.32 99.08 529.37 90.13 522.15 86.37C519.81 85.15 517.07 84.54 514.32 84.03C514.32 84.03 514.12 83.93 514.12 83.83C512.59 83.01 511.07 81.79 509.34 81.79C508.12 81.79 507 82.1 505.88 82.61C503.75 83.42 501.92 84.74 500.29 86.27C493.17 92.88 487.88 101.82 485.34 111.08C483.21 118.81 483.41 127.55 486.36 134.97C489.82 143.01 496.93 148.7 505.78 148.7C516.46 148.7 525.61 138.43 529.27 129.28ZM488.29 131.11C486.36 124.7 486.66 117.38 488.49 110.98C490.93 102.64 495.82 94.5 502.22 88.6C504.15 86.88 506.49 85.05 509.03 84.84C509.14 84.84 509.14 85.15 509.14 85.35C509.14 85.86 509.85 86.37 510.46 86.47C513.61 86.98 516.76 87.38 519.71 88.6C522.86 89.83 525.41 92.77 526.93 95.82C529.27 100.3 529.98 105.69 529.78 110.77C529.57 124.6 522.86 143.01 507.41 145.55C506.8 145.65 506.29 145.65 505.68 145.65C496.93 145.65 490.53 139.04 488.29 131.11ZM544.12 150.94C544.62 150.84 545.74 150.33 545.95 150.02C546.25 149.41 546.35 149.11 546.15 148.4C546.05 148.09 545.64 147.79 545.34 147.58C544.73 147.38 543.51 147.89 542.9 148.19C542.29 148.4 541.98 149.51 542.29 150.23C542.59 150.84 543.4 151.24 544.12 150.94ZM544.32 122.57C544.01 121.65 544.01 120.74 543.91 119.82C543.61 115.35 543.4 110.87 543.3 106.4C543.3 101.62 543.4 96.94 544.22 92.27C544.42 91.15 545.23 88.3 544.52 87.38C544.22 86.98 543.81 86.77 543.4 86.77C542.59 86.77 541.78 87.49 541.68 88.6V89.01C540.86 93.59 540.25 98.26 540.25 103.04C540.25 105.48 540.46 122.26 541.57 123.89C541.98 124.3 542.39 124.5 542.79 124.5C543.71 124.5 544.62 123.69 544.32 122.57Z"/></svg>'

## Cuántas veces se parte al medio la búsqueda del borde de un apoyo.
const PASOS_DEL_BORDE := 12

## Cuánto puede variar la altura de un apoyo y seguir siendo el mismo, en metros.
const TOLERANCIA_DEL_APOYO := 0.02
## Cuánto sobre su lugar entra la caja a un estante con la tabla de arriba justa, en metros.
const ENTRADA_A_RAS := 0.03

## En cuántos pasos se trae hacia el jugador lo que se soltó adentro de un mueble.
const PASOS_PARA_DESATASCAR := 12

## En cuántos anillos se busca un lugar donde la caja entre, alrededor del punto apuntado.
const PASOS_PARA_ACERCAR := 6

## Cuánto puede errarle la mira al borde de una caja y seguir apuntándole, en metros.
const HOLGURA_DE_LA_MIRA := 0.1

## Hasta cuántas cajas se sube buscando la tapa de una pila. Es un tope de cordura: el techo del
## local corta antes.
const PISOS_DE_UNA_PILA := 8

## Hasta qué altura sobre el piso un apoyo sigue siendo el piso, en metros: una alfombra o una
## mancha. La tapa de un pallet tirado en el piso ya es un mueble.
const A_RAS_DEL_PISO := 0.05

## Las tandas fijas —lo que se repite para completar un estante, y que el jugador NO repone—:
## un `MeshInstance3D` por bloque, en el orden de `DisposicionDeLaGondola.guias`.
##
## **Entra instanciada adentro de este puesto y no cableada por `@export`.** Apuntada desde
## `almacen.tscn` con un `NodePath` hacia otra rama llegaba en `null` con el `node_paths` bien
## escrito, y el puesto moría en `_preparar_la_guia()` con un `Cannot call method 'get_child' on
## a null value` que no nombra ni al `@export` ni a la escena. Siendo hija no hay nada que
## resolver. Medido el 2026-09-19.
const GUIA := "Guia"
## Dónde va el bidón en la mano, desde el punto donde se lleva el balde: con el mismo encuadre que
## el balde. Es 1,4 veces más grande (70 cm contra 50), así que va unas 1,3 veces más lejos sobre
## la misma línea desde el ojo: unos 18° abajo y 26° al costado, casi entero a la vista. Acompaña la
## mira como el balde, para no perderlo de vista al volcarlo.
const BIDON_A_UN_COSTADO := Vector3(0.086, -0.008, -0.18)

static var _cache_de_modelos: Dictionary[Mesh, Array] = {}

@export var repositor: Repositor
@export var jugador: JugadorDelLocal
@export var estante: Node3D
@export var contenido: Node3D

## De dónde cuelga la caja mientras se la lleva: un punto del CUERPO y no de la cámara, porque
## pegada al pitch tapa la mira. Lo mueve este puesto y no `Agarre`, que no puede nombrarla.
@export var punto_de_la_caja: Node3D
## El piso del local y del depósito: sobre él la caja apoyada no se endereza a ningún mueble.
@export var suelo: StaticBody3D
## Dónde va cada unidad de la góndola, y en qué orden.
##
## **Ningún apoyo está escrito acá.** Los mide el `.blend` y llegan en este recurso.
@export var disposicion: DisposicionDeLaGondola

## La raíz entrega sólo las góndolas: su hueco comercial no es soporte físico.
var muebles_con_reserva: Array[PhysicsBody3D] = []

var _unidades: Array[Node3D] = []
## Una unidad por producto, oculta y quieta. En la mano el producto es una malla suelta, y compila
## otra variante que en el lote de la góndola: el calentamiento la prepara con estas.
var _unidades_de_muestra: Array[Node3D] = []
## Los casilleros de cada producto, en el orden de `Producto.Id` y, adentro, en el de su fila.
var _casilleros: Array[Array] = []
## Lo que la mira enfoca, según el jugador. Sólo el casillero enfocado muestra la vista previa.
var _enfocado: Node3D = null
## Los casilleros con papel que la mira podría elegir ahora: los únicos que se le ofrecen.
var _cerca_de_la_mira: Dictionary[ZonaDeReposicion, bool] = {}
## El centro y el radio de la esfera que envuelve cada fila de adelante, en el orden de
## `Producto.Id`: con ellos se descarta de una vez una fila entera que la mira no alcanza.
var _centros_de_las_filas: Array[Vector3] = []
var _radios_de_las_filas: Array[float] = []
var _modelos: Array[Mesh] = []
var _formas: Array[ConvexPolygonShape3D] = []
var _grupos: Array[MultiMeshInstance3D] = []
## Un dibujo por producto para todos sus huecos, sin cuerpos ni permisos propios.
var _huecos: Array[MultiMeshInstance3D] = []
## Los casilleros que dibuja cada producto, en el orden en que los midió el modelo. El dibujo los
## reordena, y de acá sale cada vez: leerlo del dibujo obliga a bajarlo de la placa de video.
var _bloques: Array[PackedFloat32Array] = []
var _sueltos: Array[GrupoDelPiso] = []
## Los envases que hay en las góndolas, como cuerpos que sólo miran las manos y la caja: uno por
## producto, con una forma por copia de su dibujo. Aparte van las formas de los casilleros, en el
## orden de sus casilleros: son las únicas que se prenden y se apagan.
var _mercaderia: Array[CharacterBody3D] = []
var _formas_de_la_mercaderia: Array[Array] = []
## Cindolor vencido: el modelo de la mano y el piso, y los dos dibujos de la góndola y del piso.
var _modelo_vencido: Mesh
var _vencidos_puestos: MultiMeshInstance3D
var _vencidos_sueltos: GrupoDelPiso
var _disponible: ObjetoAgarrable = null
## Las aristas que dibuja el foco. Piden las mallas que arma `AristasDelProducto`.
var _aristas := ShaderMaterial.new()
var _laterales := ShaderMaterial.new()
var _disposicion_completa: DisposicionDeLaGondola
var _disposicion_preparada: DisposicionDeLaGondola
var _generados: Array[Node] = []
var _oclusion: OclusionDeLaGondola = null
var _material_vencido_etiqueta: StandardMaterial3D = null


func unidades_sueltas() -> Array[Node3D]:
	var cuerpos: Array[Node3D] = []
	for grupo: GrupoDelPiso in _sueltos:
		cuerpos.append_array(grupo.cuerpos)
	if _vencidos_sueltos != null:
		cuerpos.append_array(_vencidos_sueltos.cuerpos)
	return cuerpos


## Cuántos casilleros tiene la fila de adelante de cada producto: su cupo, medido del modelo.
##
## Es lo que la apertura de cada jornada le pasa al inventario. **Sale de la disposición, y no
## de un número escrito acá ni del catálogo**: cuántas unidades entran de frente lo dice el
## modelo, y una tanda que el artista alarga en Blender cambia de cupo sin que nadie lo copie.
## Cada lugar de la fila de adelante es un casillero (BR-STK-025).
func casilleros() -> Dictionary[Producto.Id, int]:
	var por_producto: Dictionary[Producto.Id, int] = {}
	for producto in Catalogo.todos():
		por_producto[producto.id] = disposicion.casilleros_de(producto.id)
	return por_producto


## Los casilleros de cada tanda de cada producto, la reponible primero y después cada fija, con
## la numeración de `_armar_los_bloques()`.
##
## Son los hechos del modelo. Cuáles tandas pueden abrir vacías enteras lo decide `Apertura`.
func tandas() -> Dictionary[Producto.Id, Array]:
	var por_producto: Dictionary[Producto.Id, Array] = {}
	for producto in Catalogo.todos():
		var fijas: Array = []
		var siguiente := 0
		for indice in disposicion.productos_de_las_guias.size():
			if disposicion.productos_de_las_guias[indice] == producto.id:
				var fila := disposicion.filas_de_adelante_de_las_guias[indice]
				fijas.append(PackedInt32Array(range(siguiente, siguiente + fila)))
				siguiente += fila
		var reponibles := disposicion.filas_de_adelante[producto.id]
		var reponible := PackedInt32Array(range(siguiente, siguiente + reponibles))
		por_producto[producto.id] = [reponible] + fijas
	return por_producto


## Dónde está cada casillero de cada tanda, en el mismo orden que `tandas()`.
##
## Son las posiciones del modelo. Qué estante queda contiguo y qué columnas se alinean lo decide
## `Apertura`.
func posiciones() -> Dictionary[Producto.Id, Array]:
	var por_producto: Dictionary[Producto.Id, Array] = {}
	for producto in Catalogo.todos():
		var lugares: Array = [
			_lugares_de_adelante(
				disposicion.principales[producto.id], disposicion.filas_de_adelante[producto.id]
			)
		]
		for indice in disposicion.productos_de_las_guias.size():
			if disposicion.productos_de_las_guias[indice] == producto.id:
				lugares.append(
					_lugares_de_adelante(
						disposicion.guias[indice],
						disposicion.filas_de_adelante_de_las_guias[indice]
					)
				)
		por_producto[producto.id] = lugares
	return por_producto


func preparar() -> void:
	if _modelos.is_empty():
		_preparar_materiales_y_modelos()
		_conectar_los_gestos()
	if _disposicion_preparada != disposicion:
		_rehacer_disposicion()
	else:
		for id in _grupos.size():
			_mostrar_lo_puesto(id, false)
		if _oclusion != null:
			_oclusion.subir()
	_actualizar_zonas()


func seleccionar_disposicion(jornada: int) -> void:
	if _disposicion_completa == null:
		_disposicion_completa = disposicion
	disposicion = (
		DISPOSICION_DE_PRUEBA
		if jornada < ReglasDeLaPartida.PRIMERA_JORNADA_COMPLETA
		else _disposicion_completa
	)


## Si la jornada elegida usa el mapa de prueba.
func es_de_prueba() -> bool:
	return disposicion == DISPOSICION_DE_PRUEBA


func _preparar_materiales_y_modelos() -> void:
	_aristas.shader = CONTORNO
	_aristas.set_shader_parameter("color", IndicacionDelFoco.COLOR)
	_aristas.set_shader_parameter("grosor", IndicacionDelFoco.GROSOR_DE_PRODUCTOS)
	_laterales.shader = LATERALES
	_laterales.set_shader_parameter("color", IndicacionDelFoco.COLOR)
	_preparar_modelos()
	for producto in Catalogo.todos():
		var unidad: ObjetoAgarrable = OBJETO.instantiate()
		unidad.freeze = true
		unidad.collision_layer = 0
		unidad.collision_mask = 0
		unidad.material_de_foco = _aristas
		add_child(unidad)
		unidad.remove_from_group(ReglasDelJugador.GRUPO_INTERACTUABLE)
		_vestir(unidad, producto.id)
		unidad.hide()
		_unidades_de_muestra.append(unidad)


func unidades_de_muestra() -> Array[Node3D]:
	return _unidades_de_muestra


func _rehacer_disposicion() -> void:
	_limpiar_unidades()
	_al_perder_el_foco()
	_cerca_de_la_mira.clear()
	if not _generados.is_empty():
		var retirados := Node3D.new()
		retirados.visible = false
		retirados.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(retirados)
		for nodo in _generados:
			nodo.reparent(retirados)
		retirados.queue_free()
	_generados.clear()
	_bloques.clear()
	_grupos.clear()
	_huecos.clear()
	_sueltos.clear()
	_mercaderia.clear()
	_formas_de_la_mercaderia.clear()
	_vencidos_puestos = null
	_vencidos_sueltos = null
	_casilleros.clear()
	_centros_de_las_filas.clear()
	_radios_de_las_filas.clear()
	_preparar_grupos()
	for id in _grupos.size():
		_mostrar_lo_puesto(id, false)
	if _oclusion != null:
		_oclusion.subir()
	_preparar_los_casilleros()
	_disposicion_preparada = disposicion


func _conectar_los_gestos() -> void:
	estante.remove_from_group(ReglasDelJugador.GRUPO_INTERACTUABLE)
	jugador.uso_pedido.connect(
		func(objetivo: Node3D) -> void: usar_la_caja(objetivo, jugador.uso_es_primario())
	)
	jugador.consultar_interaccion_con(_contexto_sobre_la_caja)
	jugador.objetivo_enfocado.connect(_al_enfocar)
	jugador.objetivo_perdido.connect(_al_perder_el_foco)
	repositor.agarre.objeto_agarrado.connect(_actualizar_zonas)
	repositor.agarre.objeto_agarrado.connect(_ampliar_producto_en_mano)
	repositor.agarre.objeto_soltado.connect(_restaurar_tamano_del_producto)
	repositor.agarre.objeto_entregado.connect(_restaurar_tamano_del_producto)
	repositor.agarre.objeto_soltado.connect(_actualizar_zonas)
	repositor.agarre.objeto_entregado.connect(_actualizar_zonas)
	repositor.agarre.objeto_soltado.connect(_desatascar_lo_soltado)
	repositor.agarre.objeto_soltado.connect(_agrupar_suelto)
	repositor.agarre.objeto_agarrado.connect(_retirar_del_grupo)
	repositor.agarre.objeto_soltado.connect(_apoyar_la_caja)
	repositor.agarre.objeto_agarrado.connect(_colgar_la_caja)
	_actualizar_zonas()


## Saca del mueble la unidad que se soltó adentro de él.
##
## **`Agarre` suelta a 1,2 m de la cámara y no puede mirar el mundo**: eso lo contesta la escena,
## y para las cajas lo hace `_apoyar_la_caja`. Una unidad de producto no tenía quién, así que
## parado contra la góndola —el pasillo mide 1,73 m— el punto de soltado caía adentro del
## estante: el producto quedaba detrás del panel, temblando contra la malla y sin rayo que lo
## alcance. Medido el 2026-09-18 soltando desde el pasillo de enfrente: terminaba 1,35 m
## adentro del mueble, detrás del fondo, a distancia `inf` de la mira.
##
## Se lo trae hacia el jugador hasta el primer lugar libre, que es de donde vino.
func _desatascar_lo_soltado(nodo: Node3D) -> void:
	var unidad := nodo as ObjetoAgarrable
	if unidad == null or not unidad.datos is UnidadDeProducto:
		return
	var forma: CollisionShape3D = unidad.get_node("Forma")
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = forma.shape
	# El contacto mide el metal. La reserva de mercadería se pregunta aparte: el hueco
	# comercial no tiene cuerpo y no puede volver a ser una plataforma invisible para cajas.
	# Antes el contorno cumplía ambas funciones; 10 de 75 soltadas entraban sin esa reserva.
	consulta.collision_mask = unidad.collision_mask | ReglasDeLosObjetos.CAPA_DEL_CONTORNO
	consulta.exclude = [unidad.get_rid(), jugador.get_rid()]
	var espacio := get_world_3d().direct_space_state
	var atras := jugador.mira().basis.z.normalized()
	var paso := ReglasDelJugador.ALCANCE_DE_LA_MIRA / PASOS_PARA_DESATASCAR
	for intento in PASOS_PARA_DESATASCAR:
		# **La consulta lleva la vuelta que el producto tiene, no una derecha.** Una unidad se
		# suelta girada —por su frente y por lo que el cuerpo giró al caer—, y una forma
		# derecha ocupa otro volumen que el real: contesta libre donde el producto igual se
		# mete en el panel, que es el caso que esta función existe para sacar.
		consulta.transform = forma.global_transform
		if espacio.intersect_shape(consulta, 1).is_empty() and not _ocupa_una_reserva(forma):
			return
		unidad.global_position += atras * paso


## Conserva orientación y escala de la unidad, sin añadir formas a la simulación. La reserva es la
## de cada pieza del mueble, no la caja que las envuelve a todas.
func _ocupa_una_reserva(forma: CollisionShape3D) -> bool:
	var volumen := LimitesDeForma.de(forma.shape)
	for cuerpo: PhysicsBody3D in muebles_con_reserva:
		var malla := cuerpo.get_parent() as MeshInstance3D
		if malla == null or malla.mesh == null:
			continue
		for pieza: AABB in PiezasDeUnMueble.de_la_malla(malla.mesh):
			if ReservaDeLaGondola.se_superponen(
				volumen, forma.global_transform, pieza, malla.global_transform
			):
				return true
	return false


func _agrupar_suelto(nodo: Node3D) -> void:
	if nodo is ObjetoAgarrable and nodo.datos is UnidadDeProducto:
		_grupo_del_piso_de(nodo.datos).agregar(nodo)


func _retirar_del_grupo(nodo: Node3D) -> void:
	if nodo is ObjetoAgarrable and nodo.datos is UnidadDeProducto:
		var unidad := nodo.datos as UnidadDeProducto
		if unidad.producto != null and unidad.producto.id < _sueltos.size():
			_sueltos[unidad.producto.id].quitar(nodo)
		if _vencidos_sueltos != null:
			_vencidos_sueltos.quitar(nodo)


func quitar_del_piso(nodo: Node3D) -> void:
	_retirar_del_grupo(nodo)


## El grupo que dibuja a esa unidad en el piso: sólo Cindolor tiene modelo vencido horneado.
func _grupo_del_piso_de(unidad: UnidadDeProducto) -> GrupoDelPiso:
	if (
		unidad.vencido
		and unidad.producto != null
		and unidad.producto.id == Producto.Id.CINDOLOR
		and _vencidos_sueltos != null
	):
		return _vencidos_sueltos
	return _sueltos[unidad.producto.id]


## Traduce el gesto recibido al resultado de la caja; no deriva el botón de lo que lleva la mano.
func usar_la_caja(objetivo: Node3D, primario: bool = false) -> void:
	var caja := objetivo as CajaDelDeposito
	if caja == null:
		return
	var acciones: Dictionary[ContenidoDeLaCaja.Gesto, Callable] = {
		ContenidoDeLaCaja.Gesto.SACAR: retirar,
		ContenidoDeLaCaja.Gesto.METER: devolver,
		ContenidoDeLaCaja.Gesto.NADA: func(_id: Producto.Id) -> void: pass,
	}
	var gesto := repositor.caja(caja.producto).uso(repositor.agarre.manos().sostenido(), primario)
	acciones[gesto].call(caja.producto)


## El contenido declara ambos gestos y la capacidad sin sacar ni devolver una unidad.
func _contexto_sobre_la_caja(
	objetivo: Node3D, sostenido: ObjetoDelAlmacen
) -> ReferenciaDeControles.Contexto:
	var caja := objetivo as CajaDelDeposito
	if caja == null:
		return null
	var contenido := repositor.caja(caja.producto)
	if contenido == null:
		return null
	return ReferenciaDeControles.contexto_de_la_caja(contenido, sostenido)


## Mete en su caja la unidad de la mano y guarda su cuerpo, que deja de verse. Si la caja no la
## recibe, la unidad sigue en la mano y acá no pasa nada.
func devolver(id: Producto.Id) -> void:
	var cuerpo := repositor.pedir_devolver(id) as ObjetoAgarrable
	if cuerpo == null:
		return
	_guardar_cuerpo(cuerpo)
	_actualizar_zonas()


## Lo que dice la caja examinada, o nada si lo examinado no es una caja.
##
## El texto lo arma la caja en `dominio/`, donde tiene test, y contado sobre el estante de esta
## noche: sirve al pensamiento de la caja apoyada y al examen en la mano.
func texto_del_examen(nodo: Node3D) -> String:
	var caja := nodo as CajaDelDeposito
	if caja == null:
		return ""
	return repositor.caja(caja.producto).texto_del_examen()


## Baja a la cintura la caja recién levantada y le da su volumen al cuerpo del jugador.
func _colgar_la_caja(nodo: Node3D) -> void:
	if not _se_lleva_como_caja(nodo):
		return
	if punto_de_la_caja == null:
		push_error("ReposicionManual sin punto de la caja cableado: revisar almacen.tscn")
		return
	# El bidón tiene su propio punto: examinarlo lo devuelve a él, y no al medio de la caja.
	repositor.agarre.mover_lo_sostenido(
		punto_de_la_caja if nodo is CajaDelDeposito else _punto_del_bidon()
	)
	jugador.ocupar_el_frente(true)
	despertar_lo_de_arriba(nodo)


## Apoya la caja recién soltada donde el jugador tiene la mira, derecha y de una, y girada como
## se la llevaba: sigue hacia dónde mira el jugador. Sobre un mueble o sobre otra caja se endereza
## antes de buscar el lugar, que con otro giro ocupa otra huella.
##
## Soltar la deja viva: `Agarre` le saca la `freeze` al colgarla del punto de soltado, así que
## acá se le escribe el lugar y se la vuelve a congelar con `quedarse_quieta()`. El `top_level`
## vuelve a `false` por lo mismo, que es lo que soltar deja en `true`.
##
## **Soltar suelta.** Cuando la mira no señala un lugar donde la caja entre, o el camino hasta
## ahí está cortado, la caja va al piso al lado del jugador. Antes se le volvía a la mano, y eso
## era un clic que no hacía nada y no decía por qué: parado cerca de un mueble pasaba seguido.
func _apoyar_la_caja(nodo: Node3D) -> void:
	if not _se_lleva_como_caja(nodo) or punto_de_la_caja == null:
		return
	var caja := nodo as RigidBody3D
	jugador.ocupar_el_frente(false)
	caja.top_level = false
	caja.global_basis = _giro_de_la_mano(caja)
	var apoyo := _apoyo_apuntado(caja)
	if not apoyo.is_empty():
		var giro := _giro_sobre(caja, apoyo["collider"] as Node3D, apoyo["position"])
		if not giro.is_equal_approx(caja.global_basis):
			# Con otro giro ocupa otra huella, y la huella decide el punto apuntado.
			caja.global_basis = giro
			apoyo = _apoyo_apuntado(caja)
	var llego := not apoyo.is_empty() and _cerca_de(caja, apoyo["position"])
	if not llego:
		caja.global_basis = _giro_de_la_mano(caja)
	if not llego and not _al_lado_del_jugador(caja):
		# Ni donde apunta ni al lado: el jugador está metido en un hueco del tamaño de su cuerpo.
		repositor.agarre.pedir_agarrar(caja.get("datos"), caja)
		return
	_quedar_quieta(caja)
	# Se la ubica en vez de dejarla caer: el motor no avisa ningún choque, y el apoyo suena igual.
	caja.emit_signal(&"contacto_recibido", caja, 0.0)


## Cómo queda la caja sobre lo que la sostiene. Sobre otra caja copia su giro: girada encima de
## otra del mismo tamaño le quedan las esquinas en el aire. Una caja del depósito sobre un estante
## del depósito (sin ser de piso) queda alineada con la etiqueta mirando al pasillo. Sobre otro
## mueble —o para un bidón de jabón— va al cuarto de vuelta más cercano al que tenía: derecha, y
## mirando todavía al jugador. En el piso queda como venía, y también sobre lo que está a ras del
## piso: una alfombra no es un mueble.
func _giro_sobre(caja: RigidBody3D, apoyo: Node3D, punto: Vector3) -> Basis:
	if apoyo == null or apoyo == suelo:
		return caja.global_basis
	if _a_ras_del_piso(caja, apoyo, punto):
		return caja.global_basis
	if apoyo is CajaDelDeposito:
		return apoyo.global_basis.orthonormalized()
	if caja is CajaDelDeposito:
		var tabla := apoyo.get_parent() as MeshInstance3D
		if (
			tabla != null
			and str(tabla.name).begins_with("deposito_pallet_")
			and not str(tabla.name).contains("_piso")
		):
			return tabla.global_basis.orthonormalized() * Basis(Vector3.UP, PI / 2.0)
	var del_mueble := apoyo.global_basis.orthonormalized().x
	var desde := atan2(-del_mueble.z, del_mueble.x)
	var propio := caja.global_basis.orthonormalized().x
	var desvio := angle_difference(desde, atan2(-propio.z, propio.x))
	return Basis(Vector3.UP, desde + snappedf(desvio, PI / 2.0))


## Si debajo del apoyo, a menos de `A_RAS_DEL_PISO`, está el piso. El rayo sigue de largo por lo
## que no es el piso: arranca en la cara del apoyo, y el cuerpo del edificio tiene caras a la misma
## altura que el suelo.
func _a_ras_del_piso(caja: RigidBody3D, apoyo: Node3D, punto: Vector3) -> bool:
	var consulta := PhysicsRayQueryParameters3D.create(
		punto + Vector3.UP * TOLERANCIA_DEL_APOYO,
		punto + Vector3.DOWN * A_RAS_DEL_PISO,
		caja.collision_mask
	)
	# `exclude` devuelve una copia: agregarle algo no cambia la consulta.
	var salteados: Array[RID] = [caja.get_rid(), jugador.get_rid()]
	if apoyo is CollisionObject3D:
		salteados.append((apoyo as CollisionObject3D).get_rid())
	for _intento in PISOS_DE_UNA_PILA:
		consulta.exclude = salteados
		var golpe := get_world_3d().direct_space_state.intersect_ray(consulta)
		if golpe.is_empty() or golpe["collider"] == suelo:
			return not golpe.is_empty()
		salteados.append(golpe["rid"])
	return false


## El giro horizontal que la caja tenía en la mano. La mano cuelga del giro del jugador, así que
## no se inclina con la mirada.
func _giro_de_la_mano(caja: RigidBody3D) -> Basis:
	var orientacion: Basis = caja.get("orientacion_en_mano")
	var en_la_mano := punto_de_la_caja.global_basis.orthonormalized() * orientacion
	return Basis(Vector3.UP, atan2(-en_la_mano.x.z, en_la_mano.x.x))


## Deja la caja en el lugar más cercano al punto apuntado donde entra, sobre el mismo apoyo.
##
## **El cursor no tiene que caer en el punto exacto.** Apuntando pegado a una caja vecina, a un
## parante o a la punta de una tabla, la caja no entra justo ahí y entra diez centímetros al
## costado. Antes eso la mandaba al piso al lado del jugador, y el estante tenía agujeros: zonas
## donde soltar no subía la caja sin que nada dijera por qué.
##
## Se prueba el punto y después anillos cada vez más abiertos, hasta una caja de distancia. Sólo
## cuentan los lugares que siguen teniendo el mismo apoyo debajo: correrla no es bajarla.
func _cerca_de(caja: RigidBody3D, punto: Vector3) -> bool:
	var paso := _media_caja(caja).x / PASOS_PARA_ACERCAR * 2.0
	for anillo in PASOS_PARA_ACERCAR + 1:
		for lado in 1 if anillo == 0 else ReglasDeLosObjetos.LADOS_ALREDEDOR:
			var corrido := (
				Basis(Vector3.UP, TAU * lado / ReglasDeLosObjetos.LADOS_ALREDEDOR) * Vector3.RIGHT
			)
			var candidato := punto + corrido * paso * anillo
			if anillo > 0 and not _hay_apoyo(caja, candidato, punto.y):
				continue
			var destino := _apartado(caja, _lugar_sobre(caja, candidato))
			caja.global_position = _llevar_hasta(caja, destino)
			if (
				caja.global_position.distance_to(destino) < TOLERANCIA_DEL_APOYO
				and _entra_entera(caja)
				and not _le_queda_encima_al_jugador(caja)
			):
				return true
	return false


## Despierta lo que una caja estaba sosteniendo, y es lo que desarma una pila: sacada la de
## abajo, las de arriba caen hasta el primer apoyo que encuentren. Vale igual para una caja
## levantada y para una empujada: en los dos casos la caja se fue.
##
## Se mira desde **el lugar que dejó** y no desde donde está: para cuando `objeto_agarrado`
## avisa, `Agarre` ya la colgó de la mano, así que su `global_position` es el puño del jugador y
## ahí arriba no hay ninguna pila.
func despertar_lo_de_arriba(nodo: Node3D) -> void:
	var caja := nodo as CajaDelDeposito
	if caja == null:
		return
	var visitadas: Dictionary[RID, bool] = {}
	_despertar_sobre(caja, caja.apoyo_que_dejo(), visitadas)


## Despierta lo apoyado sobre un lugar, y sigue hacia arriba desde cada caja que despierta.
##
## **En cascada, porque una pila es una cadena.** Despertar un solo piso alcanza para dos —la de
## encima cae, y la siguiente se entera de refilón—, y a partir de la tercera no. Una caja
## congelada es estática para el motor, y un cuerpo estático que se va no despierta a nadie.
## Lo que no es una caja se despierta y también se recorre, con el mismo criterio de visita.
##
## Despertar de más no cuesta nada, y por eso no se comprueba si lo de arriba se iba a caer: si
## tiene otro apoyo, el motor lo deja donde está y lo vuelve a dormir. Una caja despierta puede
## sostener otra ya congelada: se atraviesan ambas y los RID visitados cortan la recursión.
func _despertar_sobre(
	caja: CajaDelDeposito, lugar: Vector3, visitadas: Dictionary[RID, bool]
) -> void:
	var id := caja.get_rid()
	if visitadas.has(id):
		return
	visitadas[id] = true
	var forma: CollisionShape3D = caja.get_node("Cuerpo")
	var media := _media_caja(caja)
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = forma.shape
	consulta.transform = Transform3D(
		Basis.IDENTITY.scaled(forma.scale), lugar + Vector3.UP * media.y * 2.0
	)
	# **Ésta es la única consulta del archivo que NO pregunta por la máscara de la caja**, y la
	# razón es el momento: esto corre desde `objeto_agarrado`, y para entonces `Agarre` ya le
	# puso la máscara en 0 para que no choque con nada mientras la llevan. Preguntando por ella
	# no contesta nadie y la pila se queda flotando. Acá filtra el tipo: lo rígido.
	consulta.exclude = [caja.get_rid(), jugador.get_rid()]
	for choque in get_world_3d().direct_space_state.intersect_shape(consulta, 8):
		var encima := choque["collider"] as RigidBody3D
		if encima == null:
			continue
		var caja_de_arriba := encima as CajaDelDeposito
		if caja_de_arriba == null:
			encima.sleeping = false
			Agarre.despertar_lo_apoyado(encima, visitadas)
		else:
			if caja_de_arriba.freeze:
				caja_de_arriba.soltarse()
			_despertar_sobre(caja_de_arriba, caja_de_arriba.global_position, visitadas)


## Deja la caja en el piso al lado del jugador. Devuelve si encontró dónde.
##
## Se prueba alrededor y no sólo adelante: cuando la mira no encontró lugar suele ser porque hay
## un mueble enfrente, y enfrente es justo donde no hay piso libre. Se arranca por donde el
## jugador mira, así que con lugar de sobra la caja cae adelante, que es lo que espera.
##
## El radio sale del cuerpo del jugador y del de la caja, y no de un número escrito acá: más
## cerca, la caja queda adentro del jugador y lo sube arriba de ella.
func _al_lado_del_jugador(caja: RigidBody3D) -> bool:
	var cuerpo: CollisionShape3D = jugador.get_node("Cuerpo")
	var media := _media_caja(caja)
	var radio: float = (cuerpo.shape as CapsuleShape3D).radius + media.length()
	var lugares := LugaresDelPiso.alrededor(
		get_world_3d().direct_space_state,
		jugador.global_position,
		jugador.frente(),
		radio,
		media.y,
		ReglasDeLosObjetos.CAIDA_HASTA_EL_PISO,
		ReglasDeLosObjetos.LADOS_ALREDEDOR,
		caja.collision_mask,
		[caja.get_rid(), jugador.get_rid()]
	)
	for lugar in lugares:
		caja.global_position = _lugar_sobre(caja, lugar)
		if (
			_entra_entera(caja)
			and not _le_queda_encima_al_jugador(caja)
			and not _sobre_el_contenedor(caja)
		):
			return true
	return false


## Si la caja quedó parada en el contenedor. Parado junto a él, el piso de al lado del jugador
## puede ser el fondo.
func _sobre_el_contenedor(caja: RigidBody3D) -> bool:
	var centro := caja.global_position
	var debajo := _rayo(caja, centro, centro + Vector3.DOWN * _media_caja(caja).y * 2.0)
	return debajo.get("collider") is ContenedorDelLocal


## Si en el lugar donde quedó la caja no hay nada más, ni los envases de la góndola. Se encoge para
## preguntar, porque apoyarse sobre algo es tocarlo.
##
## **El barrido solo no alcanza para saberlo.** `cast_motion` contesta que el movimiento entero
## es seguro cuando la forma arranca ya tocando algo, así que el tramo que baja la caja al
## estante la deja metida entre los paneles y dice que llegó. Medido: de 256 soltadas alrededor
## de la góndola del pasillo, 20 quedaban adentro de ella, todas a la altura del estante de
## arriba.
func _entra_entera(caja: RigidBody3D) -> bool:
	var forma: CollisionShape3D = _cuerpo_de(caja)
	var encogida := BoxShape3D.new()
	# Jolt redondea las aristas con el margen, y una esquina metida unos milímetros no choca.
	encogida.margin = 0.0
	encogida.size = _tamano_encogido(forma)
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = encogida
	consulta.transform = Transform3D(caja.global_basis.orthonormalized(), caja.global_position)
	consulta.collision_mask = caja.collision_mask
	consulta.exclude = [caja.get_rid(), jugador.get_rid()]
	if not get_world_3d().direct_space_state.intersect_shape(consulta, 1).is_empty():
		return false
	return not _pisa_la_mercaderia(caja)


## La medida de la caja en metros, achicada porque apoyarse sobre algo es tocarlo. La escala de la
## forma lleva la medida: su caja de colisión es de 2 x 2 x 2.
func _tamano_encogido(forma: CollisionShape3D) -> Vector3:
	return LimitesDeForma.de(forma.shape).size * forma.scale - Vector3.ONE * ReglasDeLosObjetos.ROCE


## Si la caja se mete entre los envases que las góndolas tienen puestos.
##
## **Con la caja ya soltada, los envases no están en la simulación**: sólo los ven las manos
## mientras llevan algo. Se los mide a mano. Los apagados son casilleros sin producto, y ahí la
## caja puede apoyarse.
func _pisa_la_mercaderia(caja: RigidBody3D) -> bool:
	var forma: CollisionShape3D = _cuerpo_de(caja)
	var tamano := _tamano_encogido(forma)
	var volumen := AABB(-tamano / 2.0, tamano)
	var pose := Transform3D(forma.global_basis.orthonormalized(), forma.global_position)
	var del_mundo := pose * volumen
	for cuerpo in _mercaderia:
		for envase: CollisionShape3D in cuerpo.get_children():
			if envase.disabled:
				continue
			var limites := LimitesDeForma.de(envase.shape)
			if (
				(envase.global_transform * limites).intersects(del_mundo)
				and ReservaDeLaGondola.se_superponen(
					volumen, pose, limites, envase.global_transform
				)
			):
				return true
	return false


## Si la caja terminó adentro del cuerpo del jugador es que ahí no hay lugar para apoyarla, y
## dejarla igual lo sube arriba de ella.
func _le_queda_encima_al_jugador(caja: RigidBody3D) -> bool:
	var forma: CollisionShape3D = _cuerpo_de(caja)
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = forma.shape
	consulta.transform = forma.global_transform
	consulta.collision_mask = caja.collision_mask
	consulta.exclude = [caja.get_rid()]
	for choque in get_world_3d().direct_space_state.intersect_shape(consulta, 8):
		if choque["collider"] == jugador:
			return true
	return false


## Sobre qué superficie quiere el jugador apoyar la caja. Vacío cuando ahí no hay ninguna.
##
## Cuatro casos, y son distintos entre sí. **Una tapa** es el lugar, derecho. **El aire** no
## señala una superficie equivocada: no señala ninguna, y entonces el lugar es el apoyo que haya
## debajo del cursor, que resuelve `_apoyo_sobrevolado()`. **El costado de otra caja** es apilar:
## con una caja justo enfrente el cursor cae ahí y no en su tapa. **Cualquier otra cara vertical**
## la resuelve `_apoyo_debajo()`.
func _apoyo_apuntado(caja: RigidBody3D) -> Dictionary:
	var ojo := jugador.mira()
	var lejos := ReglasDelJugador.fin_de_la_mira(ojo.origin, -ojo.basis.z)
	var golpe := _rayo(caja, ojo.origin, lejos)
	var rozada := _caja_rozada(caja, ojo.origin, lejos, golpe)
	if rozada == null:
		rozada = _caja_sobrevolada(caja, ojo.origin, lejos, golpe)
	if rozada != null:
		golpe = _tapa_de_la_pila(caja, rozada)
	elif golpe.is_empty():
		golpe = _apoyo_sobrevolado(caja, ojo.origin, lejos)
	elif not ReglasDeLosObjetos.se_puede_apoyar_en(golpe["normal"].y):
		var enfrente := golpe["collider"] as CajaDelDeposito
		if enfrente != null:
			golpe = _tapa_de_la_pila(caja, enfrente)
		else:
			var pared := golpe
			golpe = _apoyo_debajo(caja, ojo.origin, pared["position"])
			if golpe.is_empty():
				golpe = _tapa_de_ese_canto(caja, pared)
			if golpe.is_empty():
				golpe = _apoyo_al_pie(caja, pared)
	if golpe.is_empty() or not ReglasDeLosObjetos.se_puede_apoyar_en(golpe["normal"].y):
		return {}
	# El contenedor es del mundo fijo y su fondo es horizontal, pero es un vacío donde se tira: no
	# es un lugar donde dejar una caja.
	if golpe["collider"] is ContenedorDelLocal:
		return {}
	return golpe


## El apoyo más alto que la mira sobrevuela cuando termina en el aire.
##
## **Un rack sin fondo no frena la mira.** El rayo cruza el hueco y sale por atrás, y el piso
## debajo de su punta queda detrás del rack: la caja iba a parar ahí, fuera de la vista. Medido a
## 0,7 y 1,1 m del rack del medio del depósito: entre +3 y -7 grados terminaba en el piso de atrás.
##
## Se camina la mira desde la punta hacia el jugador, y en cada paso se baja derecho. Entre dos
## apoyos a la misma altura queda el más lejano: en piso abierto, el que hay debajo de la punta.
##
## **Desde la punta y hasta media caja después del ojo.** La punta es el borde del alcance: no
## frenar ahí dejaba el estante afuera a la distancia normal. Donde está parado el jugador no hay
## lugar.
func _apoyo_sobrevolado(caja: RigidBody3D, desde: Vector3, hasta: Vector3) -> Dictionary:
	var margen := _media_caja(caja).length()
	var recorrido := desde.distance_to(hasta)
	var mejor := {}
	while recorrido > margen:
		var punto := desde.move_toward(hasta, recorrido)
		var golpe := _rayo(
			caja, punto, punto + Vector3.DOWN * ReglasDeLosObjetos.CAIDA_HASTA_EL_PISO
		)
		if (
			not golpe.is_empty()
			and ReglasDeLosObjetos.se_puede_apoyar_en(golpe["normal"].y)
			and (
				mejor.is_empty() or golpe["position"].y > mejor["position"].y + TOLERANCIA_DEL_APOYO
			)
		):
			mejor = golpe
		recorrido -= HOLGURA_DE_LA_MIRA
	return mejor


## La caja que la mira pasó rozando, cuando lo que el rayo tocó queda detrás de ella.
##
## **Errarle al borde de una caja no es apuntar detrás de ella.** El rayo fino que pasa a un
## centímetro del canto pega en el piso del otro lado, y la caja iba a parar ahí: detrás de la
## pila, fuera de la vista. Se barre una esfera chica por la misma línea, y si lo primero que
## toca es una caja que está más cerca que lo apuntado, lo apuntado es esa caja.
##
## Lo que queda **delante** de la caja no cambia: apuntar al piso al pie de una pila sigue
## dejando la caja en el piso, porque ese lugar sí se ve.
func _caja_rozada(
	caja: RigidBody3D, desde: Vector3, hasta: Vector3, golpe: Dictionary
) -> CajaDelDeposito:
	if golpe.get("collider") is CajaDelDeposito:
		return null
	var esfera := SphereShape3D.new()
	esfera.radius = HOLGURA_DE_LA_MIRA
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = esfera
	consulta.transform = Transform3D(Basis.IDENTITY, desde)
	consulta.motion = hasta - desde
	consulta.collision_mask = caja.collision_mask
	consulta.exclude = [caja.get_rid(), jugador.get_rid()]
	var espacio := get_world_3d().direct_space_state
	var avance: float = espacio.cast_motion(consulta)[1]
	if avance >= 1.0:
		return null
	var hasta_lo_apuntado := INF if golpe.is_empty() else desde.distance_to(golpe["position"])
	if consulta.motion.length() * avance >= hasta_lo_apuntado - HOLGURA_DE_LA_MIRA:
		return null
	consulta.transform.origin = desde + consulta.motion * avance
	consulta.motion = Vector3.ZERO
	# Con margen: en el punto de contacto la esfera toca la caja, y tocar no es solaparse.
	consulta.margin = TOLERANCIA_DEL_APOYO
	for choque in espacio.intersect_shape(consulta, 4):
		if choque["collider"] is CajaDelDeposito:
			return choque["collider"]
	return null


## La caja por encima de la que pasa la mira, a menos de una caja de altura de su tapa.
##
## **El cursor está donde quedaría la caja apilada.** Parado pegado a una caja, la mira puesta en
## su borde de arriba pasa por encima de la tapa y pega en el piso de atrás: la caja iba a parar
## ahí, detrás de la otra y fuera de la vista. Medido a 70 cm de una caja: entre -10 y -43 grados
## la mandaba atrás, y recién a -46 la apilaba.
##
## Se camina el rayo a pasos cortos, y en cada uno se mira hacia abajo una caja de altura. Se
## corta en lo que el rayo tocó: lo que queda detrás de una pared no cuenta.
func _caja_sobrevolada(
	caja: RigidBody3D, desde: Vector3, hasta: Vector3, golpe: Dictionary
) -> CajaDelDeposito:
	if golpe.get("collider") is CajaDelDeposito:
		return null
	var fin: Vector3 = golpe.get("position", hasta)
	var largo := desde.distance_to(fin)
	var alto := _media_caja(caja).y * 2.0
	var recorrido := HOLGURA_DE_LA_MIRA
	while recorrido < largo:
		var punto := desde.lerp(fin, recorrido / largo)
		var abajo := _rayo(caja, punto, punto + Vector3.DOWN * alto)
		if (
			abajo.get("collider") is CajaDelDeposito
			and ReglasDeLosObjetos.se_puede_apoyar_en(abajo["normal"].y)
		):
			return abajo["collider"]
		recorrido += HOLGURA_DE_LA_MIRA
	return null


## La tapa de lo que se apuntó de canto: el frente de una tabla o de un mostrador.
##
## Apuntarle al canto de una tabla es apuntarle a la tabla. Se mira apenas adentro de la cara
## tocada, desde una caja más arriba: si ahí hay una tapa, es la de ese mismo mueble. Una pared
## no la tiene —sigue para arriba—, y entonces esto no contesta nada.
##
## **La cara de abajo de una tabla no es un canto.** Encima de ella está esa misma tabla, que la
## mira no ve: la caja tiene que ir a la de abajo, que es la que se mira.
func _tapa_de_ese_canto(caja: RigidBody3D, canto: Dictionary) -> Dictionary:
	var adentro: Vector3 = -canto["normal"]
	adentro.y = 0.0
	if adentro.is_zero_approx():
		return {}
	var punto: Vector3 = canto["position"] + adentro.normalized() * HOLGURA_DE_LA_MIRA
	var alto := _media_caja(caja).y * 2.0
	return _rayo(caja, punto + Vector3.UP * alto, punto + Vector3.DOWN * TOLERANCIA_DEL_APOYO)


## El apoyo que hay al pie de una pared, debajo del punto apuntado y a cualquier altura.
##
## **La pared de atrás de un estante señala el estante.** `_apoyo_debajo()` busca hasta una caja
## de altura, y más arriba que eso la mira sobre la pared no daba nada: la caja iba al piso al
## lado del jugador, y la zona donde soltar subía la caja tenía un techo invisible. Se baja
## derecho desde media caja afuera de la pared, que es donde la caja va a quedar.
func _apoyo_al_pie(caja: RigidBody3D, pared: Dictionary) -> Dictionary:
	var afuera: Vector3 = pared["normal"]
	afuera.y = 0.0
	afuera = afuera.normalized()
	var media := _media_caja(caja)
	var desde: Vector3 = pared["position"] + afuera * media.length()
	# **Media caja de tolerancia a lo largo de la pared, y gana el apoyo más alto.** A diez
	# centímetros de la punta de un estante lo que hay debajo ya es el piso, y nadie que apunte
	# ahí con una caja de sesenta quiere el piso.
	var mejor := {}
	for corrido: float in [0.0, -media.x, media.x]:
		var punto := desde + afuera.cross(Vector3.UP) * corrido
		var golpe := _rayo(
			caja, punto, punto + Vector3.DOWN * ReglasDeLosObjetos.CAIDA_HASTA_EL_PISO
		)
		if golpe.is_empty() or not ReglasDeLosObjetos.se_puede_apoyar_en(golpe["normal"].y):
			continue
		if mejor.is_empty() or golpe["position"].y > mejor["position"].y + TOLERANCIA_DEL_APOYO:
			mejor = golpe
	return mejor


## La tapa de la caja más alta de la pila que arranca en `base`.
##
## Se sube de a una: desde el centro de cada caja, un rayo corto hacia arriba encuentra la que
## tiene apoyada encima. Un rayo desde bien arriba no sirve, porque en el depósito pegaría en el
## estante de arriba y no en la pila.
func _tapa_de_la_pila(caja: RigidBody3D, base: CajaDelDeposito) -> Dictionary:
	var tope := base
	for piso in PISOS_DE_UNA_PILA:
		var centro := tope.global_position
		var techo := centro + Vector3.UP * (_media_caja(tope).y + TOLERANCIA_DEL_APOYO)
		var encima := _rayo(caja, centro, techo).get("collider") as CajaDelDeposito
		if encima == null or encima == tope:
			break
		tope = encima
	var tapa := tope.global_position + Vector3.UP * _media_caja(tope).y
	return _rayo(
		caja, tapa + Vector3.UP * TOLERANCIA_DEL_APOYO, tapa + Vector3.DOWN * TOLERANCIA_DEL_APOYO
	)


## La tapa que hay debajo del punto apuntado, y sólo si la caja apoyada ahí lo taparía.
##
## **La mira no es un píxel, y el hueco de un estante es aire**: el rayo lo cruza y pega en el
## panel del fondo, así que apuntar al medio de un estante no daba el estante. Lo que el jugador
## está mirando es el hueco, y el lugar es la tapa que ese hueco tiene abajo.
##
## **El techo de la búsqueda es la caja misma, y de ahí sale la regla entera: si la caja apoyada
## ahí no llega a tapar el punto que apuntaste, no es ése el lugar.** Sin ese techo se vuelve a
## lo de antes —un rayo hasta el piso—, y entonces el frente de la madera manda la caja al suelo
## y el ángulo de la vista decide en lugar del cursor. Medido a 0,9 m del estante del depósito:
## adentro del hueco la tapa queda entre 0,12 y 0,73 m debajo de lo apuntado; desde el frente de
## la madera, a 1,6.
func _apoyo_debajo(caja: RigidBody3D, ojo: Vector3, punto: Vector3) -> Dictionary:
	var media := _media_caja(caja)
	var desde := punto + (ojo - punto).normalized() * media.length()
	return _rayo(caja, desde, desde + Vector3.DOWN * media.y * 2.0)


## Dónde va el centro de la caja para quedar encima del punto apoyado y adentro de su huella.
func _lugar_sobre(caja: RigidBody3D, punto: Vector3) -> Vector3:
	var media := _media_caja(caja)
	var huella := _huella_del_apoyo(caja, punto)
	var lugar := punto + Vector3.UP * media.y
	lugar.x = _adentro(lugar.x, huella.position.x + media.x, huella.end.x - media.x)
	lugar.z = _adentro(lugar.z, huella.position.z + media.z, huella.end.z - media.z)
	return lugar


## Corre el destino hacia afuera de lo que lo estorba, en horizontal.
##
## Apuntar al piso al pie de un mueble da un lugar donde la caja no entra: media caja queda
## adentro de la madera, y entonces el barrido que la baja se frena a mitad de camino.
func _apartado(caja: RigidBody3D, destino: Vector3) -> Vector3:
	var forma: CollisionShape3D = _cuerpo_de(caja)
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = forma.shape
	consulta.transform = Transform3D(forma.global_basis, destino)
	consulta.collision_mask = caja.collision_mask
	consulta.exclude = [caja.get_rid(), jugador.get_rid()]
	# Con margen: correrla hasta el contacto justo la deja rozando, y entonces no baja.
	consulta.margin = TOLERANCIA_DEL_APOYO
	var contactos := get_world_3d().direct_space_state.collide_shape(consulta, 1)
	if contactos.size() < 2:
		return destino
	var salida: Vector3 = contactos[0] - contactos[1]
	salida.y = 0.0
	return destino + salida


## Hasta dónde sigue habiendo superficie a la misma altura alrededor del punto apuntado.
##
## Se mide con rayos y no con el volumen del cuerpo: un mostrador es un pedazo del `.tscn` del
## edificio entero, así que su volumen abarca el local y no dice nada de dónde termina la tapa.
## Se tantea hasta una caja de distancia hacia cada lado: con eso alcanza para correrla media
## caja y que entre entera.
func _huella_del_apoyo(caja: RigidBody3D, punto: Vector3) -> AABB:
	var huella := AABB(punto, Vector3.ZERO)
	for direccion: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		huella = huella.expand(punto + direccion * _borde_del_apoyo(caja, punto, direccion))
	return huella


## Cuánto sigue habiendo apoyo desde el punto hacia un lado, partiendo al medio.
##
## A pasos fijos el canto de un apoyo del tamaño de la caja cae entre dos pasos, y entonces la
## huella sale más chica que la caja y la deja descentrada justo donde tenía que entrar justa.
func _borde_del_apoyo(caja: RigidBody3D, punto: Vector3, direccion: Vector3) -> float:
	var cerca := 0.0
	var lejos := 2.0 * _media_caja(caja).x
	if _hay_apoyo(caja, punto + direccion * lejos, punto.y):
		return lejos
	for paso in PASOS_DEL_BORDE:
		var medio := (cerca + lejos) / 2.0
		if _hay_apoyo(caja, punto + direccion * medio, punto.y):
			cerca = medio
		else:
			lejos = medio
	return cerca


## Si debajo de ese punto hay superficie a la altura dada.
func _hay_apoyo(caja: RigidBody3D, donde: Vector3, altura: float) -> bool:
	var golpe := _rayo(
		caja, donde + Vector3.UP * TOLERANCIA_DEL_APOYO, donde + Vector3.DOWN * TOLERANCIA_DEL_APOYO
	)
	return not golpe.is_empty() and absf(golpe["position"].y - altura) < TOLERANCIA_DEL_APOYO


## Todas las consultas de este puesto preguntan por la máscara DE LA CAJA, y no por la de todas
## las capas, que es lo que contesta un `PhysicsQueryParameters3D` recién hecho.
##
## Lo que se pregunta es dónde entra la caja, así que lo que vale es contra qué choca la caja.
## En la capa 2 están las cosas que sólo existen para la mira —la mancha del piso, el casillero
## de la góndola—, y una mancha es un cilindro de 6 cm contra una malla de 1 mm: preguntando por
## todas las capas, apoyar una caja sobre una mancha la dejaba flotando 6 cm sobre una tapa
## invisible, y el barrido la frenaba contra ella.
##
## Se lee del nodo y no de una constante porque es la pregunta honesta —contra qué choca ESTA
## caja—, igual que `jugador.gd` al medir la caída. El precio es que `Agarre` le pone la máscara
## en 0 mientras la lleva: esto corre desde `objeto_soltado`, que `soltar()` emite DESPUÉS de
## devolvérsela. Emitirlo antes dejaría todas estas consultas contestando vacío.
func _rayo(caja: RigidBody3D, desde: Vector3, hasta: Vector3) -> Dictionary:
	var consulta := PhysicsRayQueryParameters3D.create(desde, hasta, caja.collision_mask)
	consulta.exclude = [caja.get_rid(), jugador.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(consulta)


## Hasta dónde llega la caja yendo de la mano al destino: sube, entra y baja.
##
## Derecho no alcanza: el labio de un estante queda justo a la altura a la que se la lleva, así
## que el camino recto choca contra él y la caja nunca entra. Una persona la sube y la mete. Y
## nunca por debajo de la mano: bajarla primero la hace chocar contra la tapa de un mostrador.
##
## **Se prueba desde la mano y, si se traba, desde el cuerpo.** Parado contra un estante, la mano
## queda debajo del canto de la tabla de arriba, y la subida choca con él por un par de
## centímetros: la caja no llegaba a un lugar donde entraba de sobra.
##
## **Se entra por tres alturas.** Con la tabla de arriba justa, subirla media caja la frena contra
## ella: entra a ras. Y un estante más bajo que la mano se alcanza sólo bajándola antes: a la
## altura de la mano la tabla del medio corta el paso.
func _llevar_hasta(caja: RigidBody3D, destino: Vector3) -> Vector3:
	var mano := punto_de_la_caja.global_position
	var cuerpo := Vector3(jugador.global_position.x, mano.y, jugador.global_position.z)
	var encima := destino.y + _media_caja(caja).y
	var llegada := mano
	for salida: Vector3 in [mano, cuerpo]:
		for alto: float in [maxf(salida.y, encima), encima, destino.y + ENTRADA_A_RAS]:
			var arriba := _barrer(caja, salida, Vector3(salida.x, alto, salida.z))
			var adentro := _barrer(caja, arriba, Vector3(destino.x, arriba.y, destino.z))
			llegada = _barrer(caja, adentro, destino)
			if llegada.distance_to(destino) < TOLERANCIA_DEL_APOYO:
				return llegada
	return llegada


## El punto más cercano a `hasta` al que la caja llega sin meterse adentro de nada.
func _barrer(caja: RigidBody3D, desde: Vector3, hasta: Vector3) -> Vector3:
	var forma: CollisionShape3D = _cuerpo_de(caja)
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = forma.shape
	consulta.transform = Transform3D(forma.global_basis, desde)
	consulta.motion = hasta - desde
	consulta.collision_mask = caja.collision_mask
	consulta.exclude = [caja.get_rid(), jugador.get_rid()]
	var avance: float = get_world_3d().direct_space_state.cast_motion(consulta)[0]
	return desde + consulta.motion * avance


## El valor adentro del rango, o su medio cuando el rango viene dado vuelta.
static func _adentro(valor: float, desde: float, hasta: float) -> float:
	if desde > hasta:
		return (desde + hasta) / 2.0
	return clampf(valor, desde, hasta)


func _punto_del_bidon() -> Node3D:
	var mano := repositor.agarre.punto_de_carga
	var punto := mano.get_node_or_null("PuntoDelBidon") as Node3D
	if punto == null:
		punto = Node3D.new()
		punto.name = "PuntoDelBidon"
		punto.position = BIDON_A_UN_COSTADO
		mano.add_child(punto)
	return punto


## Lo que se lleva al frente y se apoya como una caja: las cajas del depósito y los bidones de
## jabón.
static func _se_lleva_como_caja(nodo: Node3D) -> bool:
	if nodo is CajaDelDeposito:
		return true
	var objeto := nodo as ObjetoAgarrable
	return (
		objeto != null and objeto.datos != null and ReglasDeLaLimpieza.JABONES.has(objeto.datos.id)
	)


## El volumen de lo que se lleva como caja: la caja lo llama `Cuerpo`; un bidón, `Forma`.
static func _cuerpo_de(caja: RigidBody3D) -> CollisionShape3D:
	var cuerpo := caja.get_node_or_null("Cuerpo") as CollisionShape3D
	return cuerpo if cuerpo != null else caja.get_node("Forma") as CollisionShape3D


## La caja se congela donde quedó. Un bidón sólo se duerme: tiene que caer si le sacan lo de
## abajo, y congelado el útil vuelve al tamaño de la mano.
static func _quedar_quieta(caja: RigidBody3D) -> void:
	var del_deposito := caja as CajaDelDeposito
	if del_deposito != null:
		del_deposito.quedarse_quieta()
		return
	caja.linear_velocity = Vector3.ZERO
	caja.angular_velocity = Vector3.ZERO
	caja.sleeping = true


## La mitad de lo que ocupa en cada eje del mundo: girada, la caja ocupa más que su lado.
func _media_caja(caja: RigidBody3D) -> Vector3:
	var forma: CollisionShape3D = _cuerpo_de(caja)
	var media := LimitesDeForma.de(forma.shape).size * forma.scale / 2.0
	var giro := caja.global_basis.orthonormalized()
	return (Transform3D(giro) * AABB(-media, media * 2.0)).size / 2.0


## Coloca la unidad de la mano en ese casillero de ese producto, o en el primero vacío. Si el
## estante la rechaza, sigue en la mano.
func pedir_colocar(id: Producto.Id, indice: int = Estante.PRIMERO_VACIO) -> void:
	repositor.pedir_colocar_de_la_mano(Catalogo.de(id), indice)
	_actualizar_zonas()


## Pone en la mano la unidad de ese casillero, si la mano está libre y el casillero la tiene. Su
## copia deja de dibujarse, y las de al lado siguen donde estaban.
func agarrar_de_la_gondola(id: Producto.Id, indice: int) -> void:
	var unidad := _cuerpo_para(id)
	if not repositor.pedir_agarrar_de_la_gondola(id, indice, unidad):
		_guardar_cuerpo(unidad)
		return
	_vestir(unidad, id)
	_mostrar_lo_puesto(id)


## Lo que hace el clic sobre un casillero. **Qué gesto toca lo contesta el estante**, en
## `dominio/`, según lo que haya en la mano; acá sólo se busca la acción de ese gesto. Si el
## casillero lo recibe lo contesta después el estante también: un casillero de otro producto se
## rechaza allá, y no acá.
func _usar_el_casillero(id: Producto.Id, indice: int) -> void:
	var acciones: Dictionary[Estante.Gesto, Callable] = {
		Estante.Gesto.COLOCAR: pedir_colocar,
		Estante.Gesto.AGARRAR: agarrar_de_la_gondola,
		Estante.Gesto.NADA: func(_id: Producto.Id, _indice: int) -> void: pass,
	}
	var gesto := repositor.estante().uso(repositor.agarre.manos().sostenido())
	acciones[gesto].call(id, indice)


## Le da a cada casillero su papel con lo que hay en la mano, y lo pinta.
##
## **Qué casilleros esperan la unidad y cuáles se pueden agarrar lo dice el estante** (BR-PLY-022,
## BR-PLY-024): los vacíos de su producto con una unidad en la mano, los ocupados con la mano
## vacía, y ninguno con cualquier otra cosa. Un casillero sin papel no está para la mira: con una
## caja en la mano, un casillero enfocable se comería el clic que la suelta.
func _actualizar_zonas(_nodo: Node3D = null) -> void:
	var de_la_noche := repositor.estante()
	if de_la_noche == null:
		return
	var sostenido := repositor.agarre.manos().sostenido()
	_mostrar_la_mercaderia_a_las_manos(sostenido != null)
	for id in _casilleros.size():
		var producto := Catalogo.de(id)
		var para_colocar := de_la_noche.casilleros_para_colocar(producto, sostenido)
		var para_agarrar := de_la_noche.casilleros_para_agarrar(producto, sostenido)
		for zona: ZonaDeReposicion in _casilleros[id]:
			zona.papel = ZonaDeReposicion.Papel.NINGUNO
			if para_colocar.has(zona.casillero):
				zona.papel = ZonaDeReposicion.Papel.COLOCAR
			elif para_agarrar.has(zona.casillero):
				zona.papel = ZonaDeReposicion.Papel.AGARRAR
			_pintar(zona)


## Le ofrece a la mira sólo los casilleros con papel que podría elegir: los que caen, aunque sea
## en parte, adentro de su alcance y de su desvío (BR-PLY-004).
##
## **Es un costo medido, no una regla.** Con la mano vacía, todas las unidades puestas de la fila
## de adelante se pueden agarrar, y parado en el pasillo de las góndolas la mira tiene entre 43 y
## 54 casilleros al alcance: medirlos a todos lleva la lectura de la mira de 30 µs a 1,5 ms por
## paso de física, medido el 2026-09-30. Los que quedan afuera de este corte la mira no los
## elegiría nunca, así que ofrecerle sólo los de adentro no cambia qué enfoca.
func _physics_process(_delta: float) -> void:
	_ofrecer_a_la_mira()


func _ofrecer_a_la_mira() -> void:
	if _casilleros.is_empty():
		return
	var ojo := jugador.mira()
	var adelante := -ojo.basis.z
	var ahora: Dictionary[ZonaDeReposicion, bool] = {}
	for id in _casilleros.size():
		if not _podria_enfocar(
			ojo.origin, adelante, _centros_de_las_filas[id], _radios_de_las_filas[id]
		):
			continue
		for zona: ZonaDeReposicion in _casilleros[id]:
			if zona.papel == ZonaDeReposicion.Papel.NINGUNO:
				continue
			if _podria_enfocar(ojo.origin, adelante, zona.global_position, zona.radio):
				ahora[zona] = true
	for zona: ZonaDeReposicion in _cerca_de_la_mira:
		if not ahora.has(zona):
			zona.cerca_de_la_mira = false
			_pintar(zona)
	for zona: ZonaDeReposicion in ahora:
		if not _cerca_de_la_mira.has(zona):
			zona.cerca_de_la_mira = true
			_pintar(zona)
	_cerca_de_la_mira = ahora


## Si alguna parte de la esfera de ese centro y ese radio cae adentro del alcance y del desvío de
## la mira, mirando desde `ojo` hacia `adelante`.
static func _podria_enfocar(ojo: Vector3, adelante: Vector3, centro: Vector3, radio: float) -> bool:
	var hacia := centro - ojo
	var distancia := hacia.length()
	if ReglasDelJugador.proximidad(ojo, centro) - radio > ReglasDelJugador.ALCANCE_DE_LA_MIRA:
		return false
	if distancia <= radio:
		return true
	var margen := asin(radio / distancia)
	return adelante.angle_to(hacia) - margen <= ReglasDelJugador.DESVIO_MAXIMO_DE_LA_MIRA


## Pinta un casillero con su papel y con si la mira lo enfoca (BR-PLY-022, BR-PLY-023).
func _pintar(zona: ZonaDeReposicion) -> void:
	zona.pintar(zona == _enfocado)


func _al_enfocar(objetivo: Node3D, _distancia: float) -> void:
	var antes := _enfocado
	_enfocado = objetivo
	_repintar(antes)
	_repintar(objetivo)


func _al_perder_el_foco() -> void:
	var antes := _enfocado
	_enfocado = null
	_repintar(antes)


func _repintar(nodo: Node3D) -> void:
	if not is_instance_valid(nodo):
		return
	var zona := nodo as ZonaDeReposicion
	if zona != null:
		_pintar(zona)


## El casillero de la góndola con ese índice en la fila de ese producto. Sin índice, el primero
## vacío, o el último si la fila está llena.
func casillero(id: Producto.Id, indice: int = Estante.PRIMERO_VACIO) -> ZonaDeReposicion:
	var zonas: Array = _casilleros[id]
	if zonas.is_empty():
		return null
	if indice == Estante.PRIMERO_VACIO:
		var vacios := repositor.estante().casilleros_vacios(Catalogo.de(id))
		indice = zonas.size() - 1 if vacios.is_empty() else vacios[0]
	return zonas[indice]


## Dónde está la unidad de ese casillero, alineado a los ejes del local: donde la mira la
## encuentra. Sin índice, el del primero vacío.
func zona(id: Producto.Id, indice: int = Estante.PRIMERO_VACIO) -> AABB:
	var encontrado := casillero(id, indice)
	if encontrado == null:
		return AABB()
	var elegido := encontrado.casillero
	return global_transform * _copia_del_casillero(id, elegido) * _modelos[id].get_aabb()


## Dónde se apoya la unidad de ese casillero: el pie de su copia. Sin índice, el del primero
## vacío, o el del último si la fila está llena.
##
## Es el **pie** de esa copia y no su centro: la copia trae el origen de su modelo, que según el
## producto cae en el medio o en la base, y la unidad se para sobre el estante. Sale de la caja ya
## transformada y no de la local: una copia con la inclinación que el estante le da ocupa otro
## volumen que el modelo derecho.
func _apoyo(id: Producto.Id, indice: int = Estante.PRIMERO_VACIO) -> Vector3:
	var caja := zona(id, indice)
	return caja.get_center() - Vector3.UP * caja.size.y / 2.0


## Dónde está la copia de ese casillero en el dibujo del producto, como la midió el modelo.
func _copia_del_casillero(id: Producto.Id, indice: int) -> Transform3D:
	return DisposicionDeLaGondola.copia(_bloques[id], indice)


## Cuánto gira el modelo de un producto para mostrarle el frente a la cámara, en grados.
##
## **No se elige: se deriva de su tanda.** El modelo está horneado mirando hacia el pasillo de
## su tanda, que es el lado de la fila de adelante. Medido el 2026-09-19: cuando estaba escrito
## a mano estuvo mal en los doce productos, y el síntoma es mudo —se agarra de costado o dado
## vuelta—.
func _giro_del_frente(id: Producto.Id) -> float:
	var original := _disposicion_completa if _disposicion_completa != null else disposicion
	var frente := DisposicionDeLaGondola.frente(
		original.principales[id], original.filas_de_adelante[id]
	)
	if frente.is_zero_approx():
		var modelo := contenido.get_child(id) as Node3D
		var local: Vector3 = modelo.get_meta("frente_del_modelo")
		frente = (modelo.basis * local).normalized()
	return DisposicionDeLaGondola.giro_hacia_la_camara(global_basis * frente)


## El giro que para derecho el modelo de un producto: lleva a la vertical el eje del envase que
## más se le acerca. En la rampa de una cabecera la unidad va echada hacia atrás lo que baja la
## chapa, y en la mano va derecha como las demás; en un estante plano no gira nada.
##
## Sale del modelo y no de la chapa: es el envase el que va echado, y su eje de arriba no es el
## mismo en todos.
func _derecho(id: Producto.Id) -> Basis:
	var modelo := (contenido.get_child(id) as Node3D).global_basis
	var arriba := Vector3.ZERO
	for columna in 3:
		var eje := modelo[columna].normalized()
		if absf(eje.y) > absf(arriba.y):
			arriba = eje
	return Basis(Quaternion(arriba if arriba.y > 0.0 else -arriba, Vector3.UP))


func _preparar_modelos() -> void:
	for grupo: MeshInstance3D in contenido.get_children():
		var entrada := _modelo_preparado(grupo.mesh, grupo.global_basis, true)
		_modelos.append(entrada[1] as ArrayMesh)
		_formas.append(entrada[2] as ConvexPolygonShape3D)
	var cindolor := contenido.get_child(Producto.Id.CINDOLOR) as MeshInstance3D
	var vencido := _modelo_preparado(MODELO_DEL_VENCIDO, cindolor.global_basis, false)
	_modelo_vencido = vencido[1] as ArrayMesh


static func _modelo_preparado(original: Mesh, vuelta: Basis, con_forma: bool) -> Array:
	var entradas: Array = _cache_de_modelos.get(original, [])
	for entrada: Array in entradas:
		if (entrada[0] as Basis).is_equal_approx(vuelta):
			if con_forma and entrada[2] == null:
				entrada[2] = _forma_del_modelo(entrada[1] as ArrayMesh)
			return entrada
	var modelo := AristasDelProducto.preparar(_malla_con_la_vuelta(original, vuelta))
	var forma: ConvexPolygonShape3D = _forma_del_modelo(modelo) if con_forma else null
	var nueva: Array = [vuelta, modelo, forma]
	if not original.resource_path.is_empty():
		entradas.append(nueva)
		_cache_de_modelos[original] = entradas
	return nueva


static func _forma_del_modelo(modelo: ArrayMesh) -> ConvexPolygonShape3D:
	# **El casco sale de `create_convex_shape` y no de `get_faces()`.** Los vértices crudos
	# vienen repetidos —tres por cada esquina de una caja—, y con esa nube el solver arma un
	# manifiesto de contacto sucio: un producto de caras planas apoyado no termina de
	# asentarse y se lo ve titilar. Medido el 2026-09-18: una caja baja de 36 puntos a 8, y
	# el producto de más caras del catálogo, de 1146 a 129.
	var forma := modelo.create_convex_shape(true, false)
	var puntos := forma.points
	var centro := modelo.get_aabb().get_center()
	for indice in puntos.size():
		puntos[indice] -= centro
	forma.points = puntos
	return forma


func _preparar_grupos() -> void:
	_armar_los_bloques()
	if _oclusion == null:
		_oclusion = OclusionDeLaGondola.new()
		_oclusion.name = "OclusionDeLaGondola"
		add_child(_oclusion)
	else:
		_oclusion.limpiar()
	for producto in Catalogo.todos():
		var malla := _modelos[producto.id]
		var malla_gondola := _malla_de_la_gondola(malla)
		var grupo := _dibujar("ProductosDe" + producto.nombre, malla_gondola, _bloques[producto.id])
		_grupos.append(grupo)
		var materiales: Array[ShaderMaterial] = []
		for superficie in malla_gondola.get_surface_count():
			var mat := malla_gondola.surface_get_material(superficie) as ShaderMaterial
			if mat != null:
				materiales.append(mat)
		_oclusion.preparar_bloque(
			producto.id, malla, materiales, _derecho(producto.id), _bloques[producto.id], false
		)
		var faltantes := _dibujar("HuecosDe" + producto.nombre, malla, _bloques[producto.id])
		faltantes.visible = false
		faltantes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_huecos.append(faltantes)
		var sueltos := GrupoDelPiso.new()
		sueltos.name = "SueltosDe" + producto.nombre
		sueltos.preparar(malla, repositor.estante().cupo(producto))
		add_child(sueltos)
		_generados.append(sueltos)
		_sueltos.append(sueltos)
	_preparar_la_mercaderia()
	_preparar_los_vencidos()


## Un cuerpo por producto con una caja por cada envase de su dibujo, para que lo que se lleva en las
## manos no se meta entre ellos.
##
## **Los envases son sólo dibujo**: un `MultiMeshInstance3D` no choca, y el contorno de la góndola
## sigue el metal. Sin cuerpo, el brazo de la mano no encontraba nada hasta el riel. Es un
## `CharacterBody3D` y no un `StaticBody3D` porque el sonido cuenta como pared a todo estático.
## Las cajas nacen apagadas: `_mostrar_lo_puesto()` prende las que el estante dice ocupadas.
func _preparar_la_mercaderia() -> void:
	for producto in Catalogo.todos():
		var cuerpo := CharacterBody3D.new()
		cuerpo.name = "MercaderiaDe" + producto.nombre
		cuerpo.collision_layer = 0
		cuerpo.collision_mask = 0
		var caja := _modelos[producto.id].get_aabb()
		var forma := BoxShape3D.new()
		forma.size = caja.size
		var bloque := _bloques[producto.id]
		var formas: Array[CollisionShape3D] = []
		for indice in DisposicionDeLaGondola.copias(bloque):
			var copia := DisposicionDeLaGondola.copia(bloque, indice)
			var envase := CollisionShape3D.new()
			envase.shape = forma
			envase.transform = Transform3D(copia.basis, copia * caja.get_center())
			envase.disabled = true
			cuerpo.add_child(envase)
			formas.append(envase)
		add_child(cuerpo)
		_generados.append(cuerpo)
		_mercaderia.append(cuerpo)
		_formas_de_la_mercaderia.append(formas)


## Prende las cajas de los casilleros que el estante tiene ocupados, y apaga el resto. Escribe sólo
## lo que cambia: cada forma que se enciende o se apaga rearma el cuerpo en el motor.
func _sincronizar_la_mercaderia(id: Producto.Id, ocupados: Array) -> void:
	if id >= _formas_de_la_mercaderia.size():
		return
	var formas := _formas_de_la_mercaderia[id]
	for casillero in formas.size():
		var envase: CollisionShape3D = formas[casillero]
		var vacio := not ocupados.has(casillero)
		if envase.disabled != vacio:
			envase.disabled = vacio


## La mercadería sólo se le muestra a las manos mientras llevan algo: con las manos vacías no
## hay qué replegar, y un cuerpo más en el espacio cuenta en cada rayo de la mira y del sonido.
func _mostrar_la_mercaderia_a_las_manos(llevando: bool) -> void:
	var capa := JugadorDelLocal.CAPA_DE_LA_MERCADERIA if llevando else 0
	for cuerpo in _mercaderia:
		if cuerpo.collision_layer != capa:
			cuerpo.collision_layer = capa


## Los dos dibujos de Cindolor vencido: el de los casilleros de la góndola, que arranca igual que
## el de las sanas, y el del piso, con lugar para todos los vencidos de la noche.
func _preparar_los_vencidos() -> void:
	var id := Producto.Id.CINDOLOR
	var malla_vencido := _malla_de_la_gondola(_modelo_vencido)
	_vencidos_puestos = _dibujar("VencidosDeCindolor", malla_vencido, _bloques[id])
	_vencidos_puestos.visible = false
	if _oclusion != null:
		_oclusion.agregar_materiales(id, malla_vencido)
	_vencidos_sueltos = GrupoDelPiso.new()
	_vencidos_sueltos.name = "CindolorVencidoSuelto"
	_vencidos_sueltos.preparar(_modelo_vencido, ReglasDelEstante.CINDOLOR_VENCIDOS)
	add_child(_vencidos_sueltos)
	_generados.append(_vencidos_sueltos)


## El dibujo de un producto en la góndola, con el material de cada parte del modelo.
##
## Cada parte conserva su material sobre el mismo dibujo: el envase y su tapa pueden tener
## brillos distintos. El modelo original sigue disponible para la mano y los productos sueltos.
func _malla_de_la_gondola(original: Mesh) -> ArrayMesh:
	var malla := original.duplicate() as ArrayMesh
	for superficie in malla.get_surface_count():
		malla.surface_set_material(
			superficie, _material_de_la_gondola(original.surface_get_material(superficie))
		)
	return malla


func _material_de_la_gondola(original: BaseMaterial3D) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = PRODUCTO
	material.set_shader_parameter("color", original.albedo_color)
	material.set_shader_parameter("textura", original.albedo_texture)
	material.set_shader_parameter("escala_uv", original.uv1_scale)
	material.set_shader_parameter("desplazamiento_uv", original.uv1_offset)
	material.set_shader_parameter("rugosidad", original.roughness)
	material.set_shader_parameter("metalico", original.metallic)
	material.set_shader_parameter("especular", original.metallic_specular)
	return material


## Un casillero por lugar de la fila de adelante de cada producto: el cuerpo que la mira enfoca,
## puesto donde va la unidad y con su volumen, y el envase que se dibuja ahí.
##
## **Van todos desde el principio, sin papel**: cuál espera la unidad de la mano y cuál se puede
## agarrar cambia con cada gesto, y lo decide el estante. Los dos materiales son los mismos para
## todos los casilleros: lo que cambia entre dos casilleros es la forma y el lugar.
func _preparar_los_casilleros() -> void:
	var sin_superficie := ShaderMaterial.new()
	sin_superficie.shader = SIN_SUPERFICIE
	# La superficie invisible fija la profundidad antes de dibujar las aristas.
	sin_superficie.render_priority = -1
	for producto in Catalogo.todos():
		if disposicion.casilleros_de(producto.id) == 0:
			_casilleros.append([])
			_envolver_la_fila([])
			continue
		var modelo := _modelos[producto.id]
		var fantasma := modelo.duplicate() as ArrayMesh
		for superficie in fantasma.get_surface_count():
			var material := _material_de_la_gondola(modelo.surface_get_material(superficie))
			material.shader = POR_COLOCAR
			fantasma.surface_set_material(superficie, material)
		var fila := Node3D.new()
		fila.name = "ZonaDe" + producto.nombre
		var caja := modelo.get_aabb()
		var centro := caja.get_center()
		var radio := caja.size.length() / 2.0
		var forma := BoxShape3D.new()
		forma.size = caja.size
		var zonas: Array[ZonaDeReposicion] = []
		for indice in disposicion.casilleros_de(producto.id):
			var zona := ZonaDeReposicion.new()
			zona.name = "Casillero%d" % indice
			zona.producto = producto.id
			zona.casillero = indice
			zona.collision_layer = 0
			zona.collision_mask = 0
			zona.add_to_group(ReglasDelJugador.GRUPO_INTERACTUABLE)
			var copia := _copia_del_casillero(producto.id, indice)
			zona.transform = Transform3D(copia.basis, copia * centro)
			var cuerpo := CollisionShape3D.new()
			cuerpo.shape = forma
			zona.add_child(cuerpo)
			var vista := MeshInstance3D.new()
			vista.mesh = modelo
			vista.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			vista.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			vista.position = -centro
			vista.material_override = sin_superficie
			vista.material_overlay = _aristas
			vista.visible = false
			var laterales := MeshInstance3D.new()
			laterales.mesh = modelo
			laterales.material_override = _laterales
			laterales.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			vista.add_child(laterales)
			zona.add_child(vista)
			zona.vista = vista
			zona.sin_superficie = sin_superficie
			var previsualizacion := MeshInstance3D.new()
			previsualizacion.mesh = fantasma
			previsualizacion.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			previsualizacion.position = vista.position
			previsualizacion.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			previsualizacion.visible = false
			zona.add_child(previsualizacion)
			zona.previsualizacion = previsualizacion
			zona.radio = radio
			zona.casillero_usado.connect(_usar_el_casillero)
			fila.add_child(zona)
			zonas.append(zona)
		add_child(fila)
		_generados.append(fila)
		_casilleros.append(zonas)
		_envolver_la_fila(zonas)


## La esfera que envuelve una fila entera: su centro es el promedio de sus casilleros, y su radio
## llega hasta el borde del más lejano.
func _envolver_la_fila(zonas: Array[ZonaDeReposicion]) -> void:
	var centro := Vector3.ZERO
	for zona in zonas:
		centro += zona.global_position / zonas.size()
	var radio := 0.0
	for zona in zonas:
		radio = maxf(radio, centro.distance_to(zona.global_position) + zona.radio)
	_centros_de_las_filas.append(centro)
	_radios_de_las_filas.append(radio)


## El origen de las últimas `adelante` copias de un bloque, que son su fila de adelante.
func _lugares_de_adelante(bloque: PackedFloat32Array, adelante: int) -> PackedVector3Array:
	var lugares := PackedVector3Array()
	var total := DisposicionDeLaGondola.copias(bloque)
	for indice in range(total - adelante, total):
		lugares.append(DisposicionDeLaGondola.copia(bloque, indice).origin)
	return lugares


## El dibujo de cada producto: sus casilleros, la fila de adelante de cada tanda fija suya y al
## final la de su tanda reponible. Un estante al que la apertura no le declara vacíos vacía los
## últimos, que así quedan en la reponible, a la altura de la mano. Lo que el modelo pone detrás
## de una fila no se dibuja: cada tanda se ve en una sola fila (BR-STK-025).
##
## **Cada producto va en un solo dibujo.** Cada nodo que se dibuja le cuesta al motor su
## preparación, y en la web esa preparación es lo que más pesa del cuadro: medido el 2026-09-21,
## las guías sueltas eran el 42 % del tiempo de dibujo mirando la góndola.
func _armar_los_bloques() -> void:
	var flotantes := DisposicionDeLaGondola.FLOTANTES_POR_COPIA
	var casilleros: Array[PackedFloat32Array] = []
	for producto in Catalogo.todos():
		casilleros.append(PackedFloat32Array())
	for indice in disposicion.guias.size():
		var id := disposicion.productos_de_las_guias[indice]
		var bloque := disposicion.guias[indice]
		if disposicion.base_de_guias == DisposicionDeLaGondola.BaseDeGuias.MODELO_DE_GUIA:
			var modelo := get_node(GUIA).get_child(indice) as MeshInstance3D
			var base := (contenido.get_child(id) as Node3D).global_basis
			bloque = _rebasar(bloque, modelo.global_basis, base)
		var atras := DisposicionDeLaGondola.copias(bloque)
		atras -= disposicion.filas_de_adelante_de_las_guias[indice]
		casilleros[id].append_array(bloque.slice(atras * flotantes))
	for producto in Catalogo.todos():
		var principal := disposicion.principales[producto.id]
		var atras := DisposicionDeLaGondola.copias(principal)
		atras -= disposicion.filas_de_adelante[producto.id]
		casilleros[producto.id].append_array(principal.slice(atras * flotantes))
		_bloques.append(casilleros[producto.id])


static func _malla_con_la_vuelta(malla: Mesh, vuelta: Basis) -> ArrayMesh:
	var resultado := ArrayMesh.new()
	for superficie: int in malla.get_surface_count():
		var herramienta := SurfaceTool.new()
		herramienta.append_from(malla, superficie, Transform3D(vuelta, Vector3.ZERO))
		herramienta.set_material(malla.surface_get_material(superficie))
		herramienta.commit(resultado)
	return resultado


## Las copias de un bloque horneado con `desde`, pasadas a una malla horneada con `hacia`.
##
## Cada exhibición hornea la vuelta de su modelo en la malla, y sus copias son relativas a esa
## vuelta. Para dibujarlas con la malla de otra, cada copia se queda con su lugar y cambia la
## vuelta: `copia · desde · hacia⁻¹`, que puesta sobre la otra malla da la misma unidad.
func _rebasar(bloque: PackedFloat32Array, desde: Basis, hacia: Basis) -> PackedFloat32Array:
	var cambio := desde * hacia.inverse()
	var salida := PackedFloat32Array()
	for indice in DisposicionDeLaGondola.copias(bloque):
		var copia := DisposicionDeLaGondola.copia(bloque, indice)
		var b := copia.basis * cambio
		var o := copia.origin
		salida.append_array(
			[b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z]
		)
	return salida


## Prende de la fila de adelante las unidades que la góndola tiene puestas, y apaga el resto.
##
## **Cuáles se ven las dice el estante, y no este puesto**: un número propio acá dibujaría una
## góndola que el inventario no tiene. `visible_instance_count` corta por el final, así que el
## dibujo se reordena: primero los casilleros ocupados y después los vacíos, que quedan fuera del
## corte. Cada copia
## lleva su lugar, así que reordenarlas no mueve ninguna: la que se agarró del medio deja un hueco
## en el medio.
func _mostrar_lo_puesto(id: Producto.Id, subir_oclusion: bool = true) -> void:
	if _bloques[id].is_empty():
		return
	var producto := Catalogo.de(id)
	var de_la_noche := repositor.estante()
	var ocupados := de_la_noche.casilleros_ocupados(producto)
	_sincronizar_la_mercaderia(id, ocupados)
	var vencidos := de_la_noche.vencidos.casilleros(producto)
	var sanos: Array[int] = ocupados.filter(
		func(casillero: int) -> bool: return not vencidos.has(casillero)
	)
	var afuera := de_la_noche.casilleros_vacios(producto)
	var orden := sanos + vencidos + afuera
	var bloque := _bloques[id]
	var flotantes := DisposicionDeLaGondola.FLOTANTES_POR_COPIA
	var dibujo := PackedFloat32Array()
	for puesto in orden:
		var desde := puesto * flotantes
		dibujo.append_array(bloque.slice(desde, desde + flotantes))
	var copias := _grupos[id].multimesh
	if dibujo.size() == bloque.size():
		copias.buffer = dibujo
	copias.visible_instance_count = (
		sanos.size()
		if (id == Producto.Id.CINDOLOR and _vencidos_puestos != null)
		else ocupados.size()
	)
	# Los mismos casilleros, en otro lote: los vacíos primero para cortarlos sin añadir nodos
	# por envase. El estado vuelve a salir del estante en cada cambio de la góndola.
	var corte := ocupados.size() * flotantes
	var por_reponer := dibujo.slice(corte)
	por_reponer.append_array(dibujo.slice(0, corte))
	var huecos := _huecos[id].multimesh
	huecos.buffer = por_reponer
	huecos.visible_instance_count = afuera.size()
	if id == Producto.Id.CINDOLOR and _vencidos_puestos != null:
		# Los vencidos van primero en su lote, y el resto queda fuera del corte.
		var del_lote := dibujo.slice(sanos.size() * flotantes, corte)
		del_lote.append_array(dibujo.slice(0, sanos.size() * flotantes))
		del_lote.append_array(dibujo.slice(corte))
		_vencidos_puestos.multimesh.buffer = del_lote
		_vencidos_puestos.multimesh.visible_instance_count = vencidos.size()
		_vencidos_puestos.visible = not vencidos.is_empty()
	if _oclusion != null:
		_oclusion.sincronizar(id, orden, ocupados.size(), subir_oclusion)


## Un `MultiMeshInstance3D` con todas las copias de un bloque, prendidas.
##
## **El buffer se escribe tal cual viene del recurso**: cada copia ya trae su lugar y su vuelta
## medidos del modelo, y el nodo cuelga de este puesto, que está sin transformar. Convertirlas
## acá sería medirlas dos veces.
func _dibujar(nombre: String, malla: Mesh, bloque: PackedFloat32Array) -> MultiMeshInstance3D:
	var grupo := MultiMeshInstance3D.new()
	grupo.name = nombre
	# Los envases no se mueven: al compactar el buffer cambia el casillero de cada índice.
	# Interpolar entre esos índices hace deslizar las demás unidades al sacar o colocar una.
	grupo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	grupo.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	var copias := MultiMesh.new()
	copias.transform_format = MultiMesh.TRANSFORM_3D
	copias.mesh = malla
	copias.instance_count = DisposicionDeLaGondola.copias(bloque)
	if not bloque.is_empty():
		copias.buffer = bloque
	grupo.visible = not bloque.is_empty()
	copias.visible_instance_count = copias.instance_count
	grupo.multimesh = copias
	add_child(grupo)
	_generados.append(grupo)
	return grupo


func retirar(id: Producto.Id) -> void:
	var contenido := repositor.caja(id).producto.id
	var unidad := _cuerpo_para(contenido)
	if not repositor.pedir_retirar(id, unidad):
		_guardar_cuerpo(unidad)
		return
	_vestir(unidad, contenido)


## Cómo lo inclina la mano. Lo alto va echado hacia arriba. Lo que es más hondo que alto —una
## caja exhibidora, una lata de atún— se muestra por arriba: va hacia abajo y a la izquierda, y
## de frente a la cámara se leería como una figurita plana. Sale del modelo, ya de frente y
## derecho, y no de una lista.
func _inclinacion_en_la_mano(id: Producto.Id) -> Basis:
	var de_frente := Basis(Vector3.UP, deg_to_rad(_giro_del_frente(id))) * _derecho(id)
	var caja: AABB = Transform3D(de_frente, Vector3.ZERO) * _modelos[id].get_aabb()
	if caja.size.z > caja.size.y:
		return Basis.from_euler(Vector3(deg_to_rad(8), deg_to_rad(-40), deg_to_rad(-8)))
	return Basis.from_euler(Vector3(deg_to_rad(-17), deg_to_rad(-20), 0))


## El cuerpo para una unidad de ese producto que va a la mano: el guardado, o uno nuevo.
func _cuerpo_para(id: Producto.Id) -> ObjetoAgarrable:
	var unidad := _disponible
	_disponible = null
	if unidad == null:
		unidad = OBJETO.instantiate()
		add_child(unidad)
		_unidades.append(unidad)
		unidad.add_collision_exception_with(jugador)
		unidad.material_de_foco = _aristas
		unidad.contacto_recibido.connect(
			func(n: Node3D, r: float) -> void: unidad_golpeada.emit(n, r)
		)
	# El frente de cada modelo se alinea antes de darle la inclinación de la mano, y antes de eso
	# se endereza lo que en su estante va echado: la inclinación de la rampa es del estante.
	unidad.orientacion_en_mano = (
		_inclinacion_en_la_mano(id)
		* Basis(Vector3.UP, deg_to_rad(_giro_del_frente(id)))
		* _derecho(id)
	)
	unidad.collision_layer = 1
	# Choca también con el contorno de los muebles: caída al pie de una góndola, la unidad rodaba
	# hacia adentro del estante de abajo.
	unidad.collision_mask = ReglasDeLosObjetos.MASCARA_DEL_PRODUCTO
	return unidad


## Le pone al cuerpo que ya está en la mano la malla y la forma de su producto.
func _vestir(unidad: ObjetoAgarrable, id: Producto.Id) -> void:
	unidad.show()
	var malla := _modelos[id]
	var datos := unidad.datos
	if datos != null and datos.vencido and id == Producto.Id.CINDOLOR:
		malla = _modelo_vencido
	var limites := malla.get_aabb()
	var vista: MeshInstance3D = unidad.get_node("Malla")
	vista.mesh = malla
	vista.scale = Vector3.ONE * 1.1
	vista.position = -limites.get_center() * 1.1
	unidad.get_node("Forma").shape = _formas[id]
	if datos != null and datos.vencido and id != Producto.Id.CINDOLOR:
		marcar_vencido_visual(unidad, 1.1)
	else:
		_quitar_etiqueta_vencido(unidad)


func _obtener_material_etiqueta_vencido() -> StandardMaterial3D:
	if _material_vencido_etiqueta != null:
		return _material_vencido_etiqueta
	var img := Image.new()
	if img.load_svg_from_string(SVG_ETIQUETA_VENCIDO) != OK:
		return null
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.85
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	_material_vencido_etiqueta = mat
	return mat


## Estampa la etiqueta amarilla «¡VENCIDO!» en ambas caras de cualquier unidad vencida.
func marcar_vencido_visual(nodo: Node3D, escala: float = -1.0) -> void:
	if nodo == null or not is_instance_valid(nodo) or not (nodo is ObjetoAgarrable):
		return
	var unidad := nodo as ObjetoAgarrable
	var datos := unidad.datos as UnidadDeProducto
	if datos == null or datos.producto == null or datos.producto.id == Producto.Id.CINDOLOR:
		return
	var vista: MeshInstance3D = unidad.get_node_or_null("Malla") as MeshInstance3D
	if vista == null or vista.mesh == null:
		return
	var mat := _obtener_material_etiqueta_vencido()
	if mat == null:
		return
	var existente := unidad.get_node_or_null("EtiquetaVencido") as Node3D
	if existente != null:
		if escala > 0.0:
			existente.scale = Vector3.ONE * escala
		return
	var tamano: Vector3 = vista.mesh.get_aabb().size
	var contenedor := Node3D.new()
	contenedor.name = "EtiquetaVencido"
	var escala_final: float = escala if escala > 0.0 else vista.scale.x
	contenedor.scale = Vector3.ONE * escala_final
	var frente_en_z: bool = tamano.z <= tamano.x
	var ancho_cara: float = tamano.x if frente_en_z else tamano.z
	var grosor: float = tamano.z if frente_en_z else tamano.x
	var ancho_etq: float = clampf(ancho_cara * 0.78, 0.055, 0.13)
	var alto_etq: float = ancho_etq * (94.0 / 292.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(ancho_etq, alto_etq)
	var offset: float = grosor * 0.5 + 0.0025
	for signo: float in [1.0, -1.0]:
		var cara := MeshInstance3D.new()
		cara.mesh = quad
		cara.material_override = mat
		cara.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if frente_en_z:
			cara.position = Vector3(0.0, 0.0, signo * offset)
			if signo < 0.0:
				cara.rotation.y = PI
		else:
			cara.position = Vector3(signo * offset, 0.0, 0.0)
			cara.rotation.y = PI * 0.5 if signo > 0.0 else -PI * 0.5
		contenedor.add_child(cara)
	unidad.add_child(contenedor)


func _quitar_etiqueta_vencido(unidad: Node3D) -> void:
	var existente := unidad.get_node_or_null("EtiquetaVencido")
	if existente != null:
		existente.queue_free()


func _ampliar_producto_en_mano(nodo: Node3D) -> void:
	if nodo is ObjetoAgarrable and nodo.datos is UnidadDeProducto:
		var vista: MeshInstance3D = nodo.get_node("Malla")
		vista.scale = Vector3.ONE * 1.1
		vista.position = -vista.mesh.get_aabb().get_center() * 1.1
		var etq := nodo.get_node_or_null("EtiquetaVencido") as Node3D
		if etq != null:
			etq.scale = Vector3.ONE * 1.1


func _restaurar_tamano_del_producto(nodo: Node3D) -> void:
	if nodo is ObjetoAgarrable and nodo.datos is UnidadDeProducto:
		var vista: MeshInstance3D = nodo.get_node("Malla")
		vista.scale = Vector3.ONE
		vista.position = -vista.mesh.get_aabb().get_center()
		var etq := nodo.get_node_or_null("EtiquetaVencido") as Node3D
		if etq != null:
			etq.scale = Vector3.ONE


## La unidad que el estante aceptó deja de ser un cuerpo y pasa a ser una copia del dibujo: la de
## su casillero, que el estante ya dice ocupado.
func depositar(unidad: Node3D, producto: Producto, _unidades: int) -> void:
	_mostrar_lo_puesto(producto.id)
	_guardar_cuerpo(unidad)


## Retira de escena un cuerpo de producto suelto o entregado (consumido, roto o vertido).
func retirar_cuerpo_suelto(nodo: Node3D) -> void:
	if nodo == null or not is_instance_valid(nodo):
		return
	_retirar_del_grupo(nodo)
	if nodo is ObjetoAgarrable:
		_guardar_cuerpo(nodo as ObjetoAgarrable)


func _guardar_cuerpo(unidad: ObjetoAgarrable) -> void:
	if unidad.has_meta(&"temp_inicializada"):
		unidad.remove_meta(&"temp_inicializada")
	if unidad.has_meta(&"rota"):
		unidad.remove_meta(&"rota")
	_quitar_etiqueta_vencido(unidad)
	unidad.hide()
	unidad.reparent(self)
	unidad.freeze = true
	unidad.collision_layer = 0
	unidad.collision_mask = 0
	unidad.linear_velocity = Vector3.ZERO
	unidad.angular_velocity = Vector3.ZERO
	unidad.datos = null
	if _disponible != null:
		_unidades.erase(unidad)
		unidad.queue_free()
	else:
		_disponible = unidad


func _limpiar_unidades() -> void:
	var grupos := _sueltos.duplicate()
	if _vencidos_sueltos != null:
		grupos.append(_vencidos_sueltos)
	for grupo: GrupoDelPiso in grupos:
		while not grupo.cuerpos.is_empty():
			grupo.quitar(grupo.cuerpos[-1])
	for unidad in _unidades:
		if is_instance_valid(unidad):
			unidad.queue_free()
	_unidades.clear()
	_disponible = null


func limpiar() -> void:
	_limpiar_unidades()
	# **Se recorre lo que hay y no el catálogo.** La apertura de la jornada llama acá antes de
	# que el puesto se haya preparado, y entonces todavía no hay un grupo por producto: indexar
	# por `id` mata el primer cuadro con un `Out of bounds` que no nombra ni a la jornada ni a
	# este puesto.
	for id in _grupos.size():
		_mostrar_lo_puesto(id, false)
	if _oclusion != null:
		_oclusion.subir()
	_actualizar_zonas()


## Conserva los cuerpos de la recepción y vuelve a agrupar sólo su dibujo. Quedan sobre el apoyo
## de la ventanilla; si ya no entra otra, bajan al piso de adelante en vez de perderse.
func recibir_abandonadas(cuerpos: Array[Node3D], punto: Marker3D) -> void:
	var ocupados: Array[AABB] = []
	for suelta in unidades_sueltas():
		if not is_instance_valid(suelta) or suelta.is_queued_for_deletion():
			continue
		var forma: CollisionShape3D = suelta.get_node("Forma")
		var volumen := forma.global_transform * forma.shape.get_debug_mesh().get_aabb()
		ocupados.append(volumen.grow(TOLERANCIA_DEL_APOYO))
	var preparados: Array[ObjetoAgarrable] = []
	var posiciones: Array[Vector3] = []
	for nodo in cuerpos:
		var cuerpo := nodo as ObjetoAgarrable
		var lugar := _lugar_para_abandonada(cuerpo, punto, ocupados, true)
		if not lugar.is_finite():
			lugar = _lugar_para_abandonada(cuerpo, punto, ocupados, false)
		if not lugar.is_finite():
			push_error("No hay lugar libre en el apoyo ni frente a la ventanilla para la entrega.")
			return
		preparados.append(cuerpo)
		posiciones.append(lugar)
	for indice in preparados.size():
		var cuerpo := preparados[indice]
		cuerpo.reparent(self)
		cuerpo.top_level = false
		cuerpo.global_basis = Basis.IDENTITY
		cuerpo.global_position = posiciones[indice]
		cuerpo.reset_physics_interpolation()
		_restaurar_tamano_del_producto(cuerpo)
		cuerpo.show()
	# Las consultas anteriores ven los sólidos existentes; las huellas reservan este lote
	# antes de que el servidor sincronice los nuevos cuerpos en el próximo cuadro físico.
	for cuerpo in preparados:
		cuerpo.collision_layer = 1
		cuerpo.collision_mask = ReglasDeLosObjetos.MASCARA_DEL_PRODUCTO
		cuerpo.linear_velocity = Vector3.ZERO
		cuerpo.angular_velocity = Vector3.ZERO
		cuerpo.freeze = false
		cuerpo.sleeping = false
		_agrupar_suelto(cuerpo)


## Con `sobre_el_apoyo`, sólo cuenta la cara de arriba del apoyo y se recorre su único renglón,
## cuyo borde de adelante es `punto`: cada unidad queda entera de ese lado, fuera de la abertura.
## Sin él, el piso del local desde ahí hacia adentro. **La abertura no estorba la consulta de
## forma**: esa capa sólo detiene lo que cruza con un comprador. El apoyo vive en esa misma
## capa, que sólo miran los productos: ni la mira ni la cámara lo ven.
func _lugar_para_abandonada(
	cuerpo: ObjetoAgarrable, punto: Marker3D, ocupados: Array[AABB], sobre_el_apoyo: bool
) -> Vector3:
	var forma: CollisionShape3D = cuerpo.get_node("Forma")
	var limites := forma.transform * forma.shape.get_debug_mesh().get_aabb()
	var paso := maxf(limites.size.x, limites.size.z) + TOLERANCIA_DEL_APOYO * 2.0
	var espacio := get_world_3d().direct_space_state
	var consulta := PhysicsShapeQueryParameters3D.new()
	consulta.shape = forma.shape
	consulta.collision_mask = (
		ReglasDeLosObjetos.MASCARA_DEL_PRODUCTO & ~ReglasDeLosObjetos.CAPA_DEL_HUECO
	)
	consulta.exclude = [cuerpo.get_rid()]
	consulta.margin = TOLERANCIA_DEL_APOYO / 4.0
	var pasos := ceili(ReglasDelJugador.ALCANCE_DE_LA_MIRA / paso)
	var renglones := 0 if sobre_el_apoyo else pasos
	var retiro := 0.0
	if sobre_el_apoyo:
		var hacia_la_abertura := punto.global_basis.z.normalized()
		retiro = hacia_la_abertura.abs().dot(limites.size / 2.0)
	var candidatos: Array[Vector3] = []
	for profundidad in range(renglones + 1):
		for lateral in range(-pasos, pasos + 1):
			var desplazamiento := Vector3(lateral * paso, 0.0, -profundidad * paso - retiro)
			if desplazamiento.length() <= ReglasDelJugador.ALCANCE_DE_LA_MIRA:
				candidatos.append(desplazamiento)
	candidatos.sort_custom(
		func(a: Vector3, b: Vector3) -> bool: return a.length_squared() < b.length_squared()
	)
	for desplazamiento in candidatos:
		var lugar := punto.global_transform * desplazamiento
		var rayo := PhysicsRayQueryParameters3D.create(
			lugar + Vector3.UP, lugar + Vector3.DOWN * 3.0, ReglasDeLosObjetos.MASCARA_DEL_PRODUCTO
		)
		rayo.exclude = [cuerpo.get_rid()]
		var piso := espacio.intersect_ray(rayo)
		var firme: Object = piso.get("collider")
		if sobre_el_apoyo:
			if not (firme is Node and (firme as Node).get_parent() == punto):
				continue
		elif firme != suelo:
			continue
		lugar.y = (
			(piso["position"] as Vector3).y - limites.position.y + TOLERANCIA_DEL_APOYO * 4.0
		)
		consulta.transform = Transform3D(Basis.IDENTITY, lugar) * forma.transform
		if not espacio.intersect_shape(consulta, 1).is_empty():
			continue
		var volumen := AABB(lugar + limites.position, limites.size).grow(TOLERANCIA_DEL_APOYO)
		var reservado := false
		for ocupado in ocupados:
			if volumen.intersects(ocupado):
				reservado = true
				break
		if reservado:
			continue
		ocupados.append(volumen)
		return lugar
	return Vector3.INF
