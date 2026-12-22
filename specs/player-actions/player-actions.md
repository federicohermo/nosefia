---
schema_version: 1
capability_id: CAP-PLY
status: ratified
owner: por definir
provenance: GDD «Controles»; fichas «8. Tarea: Reposición», «Notas», «Interfaces virtuales durante la jornada» y «Referencia de controles»; decisiones de #368, #369, #370, #373 y #382; migración de los specs 003, 004, 006, 014, 034, 043; fichas de interacción, limpieza y basura revisadas el 2026-10-15; decisiones de #425, bordes de GJ-52 (#428) e interacción directa con compradores (#429); ocho jornadas de #526; cuartito de limpieza de #541; depósito trabado en la jornada 1 y baño abierto en todas de #574; salida voluntaria de #573; ticket escrito de #580; agacharse de #177; empuje de útiles y bolsas de #563; hoja que se frena con lo pesado de #218; patada a la unidad de #219; compuerta del mostrador empujada de #695; Esc que sale de las interfaces de #607; joystick de #380; la fila «7B» de la lista de pistas e hipótesis y la fila «Palanca» de «Objetos interactuables», de #790; la fila «Llave» de «Objetos interactuables», de #810; la tapa del contenedor que ofrece lo mismo que el cuerpo de #868, ficha GJ-84; correr con Shift y agacharse en Ctrl, decididos por el dueño sin issue; correr a 1,4 y agacharse como interruptor, del QA de #942; vista en vertical y referencia dentro de la pantalla, GJ-107 y decisiones del 2026-12-11 (#988); el toque en modo táctil, decisiones del dueño del 2026-12-11 sobre los controles para celular, #987; controles en pantalla, GJ-107, frame «CONTROLES – TÁCTIL» y decisiones del 2026-12-11, #989; controles táctiles según la guía de Apple «Game controls», QA del 2026-12-12 sobre #989; los puestos del local con el dedo y en vertical, GJ-107 y decisiones del 2026-12-11, #992; diseño vertical propio de cada puesto y textos legibles a 390×844, QA del 2026-12-12 sobre #992; varios dedos a la vez, Agacharse al alcance del pulgar y la vista que sigue al paso, QA del 2026-12-13 en un Android sobre #989; los íconos de los botones de acción según la mano y la mira, QA del 2026-12-14 sobre #989; el ícono que sigue al objeto y no al verbo, con el lector, el producto y la caja de tickets, segunda parte del QA del 2026-12-14 sobre #989; el joystick que lleva al jugador en curva y la respuesta al toque con fundidos, tercera parte del QA del 2026-12-14 sobre #989; la mopa dentro del balde de #986, GJ-99, decisiones del 2026-12-10 y 2026-12-11; orientación de la etiqueta de las cajas del depósito al apoyarlas en un estante, #1043; las puertas de paso que se abren al empujarlas, ficha GJ-131, #1064
---

# Capacidad: lo que el empleado puede hacer

## Propósito

Moverse por el local, enfocar lo que está a mano, levantar una cosa por vez y abrir las puertas.
Lo único que tiene que hacer bien es **costar recorrido sin pelear con el jugador**: el precio de
una tarea son los metros, no la torpeza del control.

## Lenguaje de la capacidad

| Término | Significado acá | Evitar |
|---|---|---|
| **Mira** | lo que la vista enfoca, dentro de su alcance y su desvío | cursor, puntero |
| **Foco** | qué objeto está enfocado ahora, y si cambió | selección, target |
| **Manos** | qué se lleva encima. Es una sola | inventario, mochila |
| **Suspender** | apagar juntos la caminata, la mirada y el foco | pausar, bloquear |
| **Interactuable** | lo que contesta cuando se lo usa | clickeable, activable |
| **Nota pegada** | hoja fija del local que se lee, sin levantarse ni entrar al cuaderno | nota de investigación |
| **Casillero** | cada lugar de la fila de adelante de la góndola, vacío u ocupado: lo define [`store-stock`](../store-stock/store-stock.md) | hueco, slot |
| **Primario** | gesto de agarrar y acción contextual, clic izquierdo por defecto | botón fijo |
| **Secundario** | gesto de usar conservado para sacar de cajas y usos no trasladados, clic derecho por defecto | botón fijo |
| **Referencia de controles** | la columna de líneas de arriba a la izquierda que dice qué control sirve ahora para lo que se mira y lo que se lleva | ayuda, tutorial, leyenda |

## Comportamiento normativo

Las reglas de interacción directa sobre la figura, foco de silueta y retorno automático del diálogo
se aplican al recorrido de atención física con comprador representado en el mundo.
Las jornadas 6 y 7 DEBEN conservar su recorrido genérico anterior sin figura, incluido el acceso al
panel de cobro. Sólo en ese recorrido genérico se admite una consulta de acceso en el hueco:
NO DEBE bloquear al jugador ni los objetos sostenidos, ni permanecer activa al usar atención física.
La barrera de vidrio NO DEBE existir en ningún recorrido. Esta excepción NO DEBE convertir el hueco,
marco o antepecho en objetivos de atención física ni inventar figuras para jornadas 6 y 7.

### BR-PLY-001 — La diagonal no camina más rápido

CUANDO se camina en diagonal, el sistema DEBE normalizar la dirección. Es el bug clásico del
controlador de primera persona: no se nota jugando hasta que alguien lo aprovecha.

### BR-PLY-002 — El adelante gira con la mirada

El sistema DEBE rotar la dirección de la caminata con el giro horizontal de la vista. La
velocidad de caminata es de **3,5 metros por segundo**: un almacén se cruza caminando, y correr
es una elección del jugador (BR-PLY-061).

### BR-PLY-003 — La vista no se da vuelta

El sistema DEBE dar la vuelta completa en horizontal y DEBE limitar el vertical a **±1,4
radianes**. Pasarse de ahí da vuelta la cámara, y eso no es un límite de gusto.

### BR-PLY-004 — Se enfoca lo que está a mano

El sistema DEBE enfocar lo que está a mano y dentro de su tolerancia angular
respecto del centro de la vista: **3 grados o menos** para productos y huecos de reposición,
**8 grados o menos** para los otros objetos. A mano es **1,6 metros o menos** desde los ojos,
para todo: es proximidad sobre el piso y no cuenta la altura. El desvío se mide
respecto de la superficie visible. Entre varios candidatos gana el de menor desvío, y con el
mismo desvío el más cercano.

### BR-PLY-005 — El foco avisa sólo cuando cambió

El sistema DEBE avisar del foco **sólo cuando cambia el objeto enfocado o si es interactuable**.
Que cambie la distancia mientras el jugador camina hacia lo mismo NO es un cambio: el rayo se lee
sesenta veces por segundo.

### BR-PLY-006 — Suspender es una sola llamada

CUANDO otra cosa toma el control —la ventanilla, la computadora, el celular, una nota pegada, el programa de tickets, el cierre—, el sistema DEBE
apagar **juntos** la caminata, la mirada y el foco, y DEBE soltar lo enfocado. Con interruptores
sueltos, cada pantalla tiene que acordarse de todos.

### BR-PLY-007 — Una cosa por vez

El sistema DEBE permitir llevar **1 objeto**. Es la mitad del precio de sacar la basura: tres
bolsas y una mano son tres viajes.

### BR-PLY-008 — Los dos rechazos de agarrar, en orden

CUANDO se intenta agarrar, el sistema DEBE rechazar por **no es levantable** primero y por
**manos llenas** después. Al revés, apuntarle a una puerta con algo en la mano contestaría el
motivo que el jugador puede resolver, y al vaciar las manos la puerta seguiría sin levantarse.

### BR-PLY-009 — Soltar con las manos vacías no anuncia nada

SI no se lleva nada, ENTONCES soltar NO DEBE avisar que se soltó algo. Sin eso, cada clic al aire
anuncia un objeto.

### BR-PLY-010 — Lo que se suelta se puede volver a agarrar

El sistema DEBE soltar los objetos **dentro del alcance de la mira**, y NO DEBE apoyar nada más
allá de ese alcance. Las tres distancias de
examinar, llevar y soltar van de la más cerca a la más lejos, y ninguna llega al alcance.

### BR-PLY-011 — La puerta es una intención y una hoja

CUANDO se acciona —clic izquierdo— una puerta que no está trabada, el sistema DEBE alternar
entre abierta y cerrada de inmediato, y DEBE mover la hoja hacia su tope sin pasarse y sin saltar en un cuadro.
Abierta, la hoja queda a **un cuarto de vuelta** y deja pasar.
La salida por la entrada principal usa la secuencia de BR-PLY-041.

### BR-PLY-012 — Una herramienta sirve para algo o para nada

CUANDO se acciona el primario —agarrar, clic izquierdo por defecto— con lo que se lleva
sobre un objetivo que declara una interacción primaria para ese par, el sistema DEBE pedir ese
uso antes de considerar soltar. Qué gesto declara cada par lo asigna BR-PLY-036. DEBE contestar el efecto declarado y ningún efecto de herramienta
para los demás pares o con las manos vacías. Un rechazo por estado DEBE consumir el gesto y
conservar la mano, sin caer a soltado genérico ni ejecutar además el secundario.
El ticket sobre el inodoro DEBE desecharse según `counter-service`; las herramientas DEBEN
conservar los resultados, carga, agua, animaciones y rechazos de `store-cleanup`.

SI la mira enfoca una puerta, ENTONCES el primario DEBE resolver la puerta según BR-PLY-026,
sin usar la herramienta ni pedir reposición. El secundario —usar, clic derecho por defecto—
NO DEBE ejecutar los pares anteriores, salvo los que BR-PLY-036 le asigna: Vertir —jabón o
producto de limpieza habilitado sobre balde—, Mojar —mopa sobre balde— y Limpiar —mopa sobre
mancha—. El uso de la mopa sobre piso despejado conserva su gesto secundario y sus resultados de
BR-CLN-024.
Sin interacción contextual declarada, el primario DEBE conservar agarrar y dejar.

### BR-PLY-013 — Lo que se suelta queda quieto

CUANDO se suelta un objeto sobre una superficie, el sistema DEBE dejarlo llegar al reposo. Un
objeto que se agita sin decaer se ve como un parpadeo, y el jugador no tiene cómo distinguirlo de
un objeto que no se apoyó.

### BR-PLY-014 — Lo que cae no atraviesa el piso

CUANDO un objeto cae desde la altura de la mano o más, el sistema DEBE dejarlo apoyado sobre el
piso. El caso que decide es el producto más delgado.

### BR-PLY-015 — Lo que se agarra no queda adentro de un sólido fijo

CUANDO algo que se agarra se suelta, se empuja o se duerme, el sistema DEBE dejarlo sin
superponerse con el material de ningún sólido fijo: un mueble, una pared, el techo o la fachada.
Apoyado contra una cara, o encima, no es superponerse. El caso que decide es el objeto más chico
contra el sólido más delgado.

Adentro de una heladera nada se apoya suelto: ni en el fondo, ni en un estante, ni sobre la base.
Soltar ahí hace lo mismo que soltar contra una góndola, y lo soltado queda afuera. Colocar un
producto en su casillero no es soltarlo.

### BR-PLY-016 — Lo que igual queda adentro vuelve a un lugar alcanzable

SI algo que se agarra queda superpuesto con un sólido fijo al soltarlo, al terminar un empujón o
al dormirse, ENTONCES el sistema DEBE llevarlo al primero de estos lugares que quede libre y
alcanzable: deshacer el gesto —volver al inicio del empujón o, si se soltó, al piso al lado del
jugador—; alrededor del punto donde entró, hasta una distancia de su tamaño;
encima de lo que ocupa su lugar de origen, si admite otro encima; y su lugar de origen. Libre y
alcanzable es sin superponerse con ningún sólido fijo, apoyado y fuera de las áreas de las
tareas. SI ninguno queda libre, ENTONCES DEBE dejarlo donde está. El sistema NO DEBE devolverlo
a la mano, y NO DEBE cambiar el estado de ninguna tarea por el rescate.

### BR-PLY-017 — La hoja arrastra lo suelto que tiene adelante

MIENTRAS la hoja de una puerta gira, el sistema DEBE correr en el sentido del giro los objetos
sueltos que encuentra en su recorrido, despiertos o dormidos. CUANDO la hoja queda quieta, el
sistema NO DEBE dejar nada adentro de ella: la hoja quieta es un sólido fijo más.

### BR-PLY-018 — Lo soltado se apoya donde se mira

CUANDO se suelta algo con la mira sobre una superficie al alcance, el sistema DEBE apoyarlo sobre
el punto que la mira toca, si esa superficie lo admite. Una superficie lo admite si es
horizontal —con el mismo corte que apoyar una caja— y si lo de abajo es el mundo fijo —salvo lo
que excluye BR-CLN-040— o un objeto que admite otro encima. Admiten otro encima las cajas
contenedoras y las unidades de producto de tapa lisa: las de caja, cajita y lata. No lo admiten
las de envoltorio plástico ni las de botella, el balde, los bidones, la mopa, las bolsas ni el
ticket.

CUANDO se agarra algo que admite otro encima, el sistema DEBE dejar caer lo que estaba apoyado
sobre él, y lo que estaba apoyado sobre eso, cada cosa hasta su apoyo real siguiente. Agarrar algo
que no tiene nada encima NO DEBE mover ningún otro objeto.

SI la superficie no lo admite, o ahí lo soltado queda encimado con algo o adentro de un mueble,
ENTONCES el sistema DEBE soltarlo como sin mira: al frente, o a los pies si adelante no hay
lugar. Una caja contenedora que quedaría metida entre los productos puestos de una góndola cuenta
como encimada con algo, aunque el estante la sostenga: sólo un casillero sin producto la admite.

Los tres bidones de jabón se llevan como el balde: verticales, a un costado y acompañando la
mira, para no perderlos de vista al volcarlos. Se apoyan como las cajas: al soltarlos quedan
derechos donde la mira toca, o al lado del jugador si ahí no entran.

Algunas cosas se apoyan derechas: hoy, sólo el balde. CUANDO se suelta una de ellas, el sistema
DEBE dejarla con su eje vertical, mire adonde mire la vista. SI justo en el punto que la mira
toca no entra, ENTONCES el sistema DEBE probar alrededor de ese punto, sobre el mismo apoyo y
hasta un ancho de lo soltado. SI ahí tampoco entra, o la superficie no la admite, ENTONCES DEBE
dejarla derecha en el piso al lado del jugador. Soltar suelta: el sistema NO DEBE devolverla a la
mano.

CUANDO se suelta una caja contenedora sobre un estante del depósito —que no sea de piso—, el sistema
DEBE dejarla derecha y alineada con ese estante, con sus caras rotuladas mirando al pasillo de esa
estantería, cualquiera sea el ángulo con que el jugador la llevaba o la apoyó. CUANDO se la suelta
sobre otra caja contenedora, el sistema DEBE copiar el giro de la caja de abajo. En el piso o sobre
algo a ras del piso, DEBE conservar el giro horizontal con que se la llevaba. Sobre otro mueble que
no sea un estante del depósito, DEBE dejarla derecha en el cuarto de vuelta más cercano al giro
horizontal con que se la llevaba. SI el giro nuevo impide que la caja entre justo en el punto
apuntado, ENTONCES el sistema DEBE buscar el lugar cercano sobre el mismo apoyo y, si ahí tampoco
entra, dejarla en el piso al lado del jugador con el giro con que se la llevaba. Los bidones de
jabón no tienen etiqueta y conservan el giro con que se apoyan hoy.

### BR-PLY-019 — Cada noche arranca con las puertas cerradas

CUANDO se abre una jornada, el sistema DEBE dejar las puertas interiores cerradas, con la hoja en
su lugar y sin girar hasta él, aunque la noche anterior hayan quedado abiertas o a medio giro.

### BR-PLY-020 — Las trabadas no abren, y cada gesto sobre una puerta avisa

SI una puerta está trabada, ENTONCES el primario NO DEBE abrirla ni girar la hoja, y
DEBE contestar que está trabada, todas las veces. El secundario NO DEBE emitir ese aviso. El portón del depósito y
la oficina del jefe están trabadas en todas las jornadas, y la oficina cede sólo a la excepción de
BR-PLY-060. La entrada permanece trabada salvo
la salida habilitada de BR-PLY-041. La puerta que lleva del local al depósito
DEBE abrir desde la primera jornada. La puerta del cuartito de
limpieza DEBE estar trabada en las jornadas que no piden limpiar, y abrir en las que sí. La puerta
del baño y la de «Solo empleados» no están trabadas en ninguna. La traba de la jornada DEBE decidirse
al abrirla, desde el número de la jornada y las obligatorias que declara, antes de cerrar las
puertas de BR-PLY-019.

CUANDO se acciona una puerta que abre, el sistema DEBE avisar una vez si se abrió o se cerró.
CUANDO se acciona una trabada con el primario, DEBE avisar una vez que está trabada. El aviso de trabada del portón es distinto del de las demás. Cerrar las
puertas al abrir la jornada NO DEBE avisar: no es un gesto del jugador.

### BR-PLY-021 — Cada noche arranca en la entrada

CUANDO se abre una jornada, el sistema DEBE dejar al jugador en el punto de arranque: frente a la
entrada del local, del lado de adentro y mirando hacia el local. Queda con la vista horizontal y
quieto, aunque la noche anterior haya terminado en otro lugar, mirando a otro lado y caminando.
Vale también para la primera noche.

### BR-PLY-022 — Los casilleros vacíos sólo muestran el envase al enfocarlos

El sistema NO DEBE dibujar ningún envase ni contorno en los casilleros vacíos sin foco.
Vale con las manos vacías, con una unidad en la mano y con cualquier otra cosa.
MIENTRAS el jugador lleva en la mano una unidad de un producto, la mira DEBE poder enfocar
cada casillero vacío de ese producto, y ninguno ocupado ni de otro producto. SI la mano está
vacía o lleva cualquier otra cosa, ENTONCES la mira NO DEBE enfocar ningún casillero vacío: una
caja se apoya, no se coloca.

### BR-PLY-023 — El casillero apuntado muestra una vista previa y el clic coloca ahí

CUANDO la mira enfoca un casillero vacío del producto que se lleva en la mano, el sistema DEBE
mostrar la textura correspondiente del producto en blanco y negro, con opacidad del 75%.
La vista previa DEBE ignorar las luces y sombras de la escena para conservar su claridad.
Los demás casilleros vacíos NO DEBEN dibujar envases ni contornos. Al perder el foco,
la vista previa DEBE desaparecer.
CUANDO el jugador hace clic, el sistema DEBE colocar la unidad en ese casillero y en
ningún otro (BR-STK-009). La mira elige entre casilleros como entre cualquier otro candidato
(BR-PLY-004).

### BR-PLY-024 — Con las manos vacías se agarra de la fila de adelante

MIENTRAS las manos están vacías, la mira DEBE poder enfocar cada unidad colocada en la fila de
adelante de la góndola, y CUANDO el jugador hace clic, el sistema DEBE ponérsela en la mano
(BR-STK-033). La unidad enfocada DEBE llevar el contorno del foco sobre su propio aspecto, y
dibujarse una sola vez. La mira NO DEBE enfocar ninguna unidad colocada mientras la mano
lleva algo: agarrar de la góndola es una cosa más por vez (BR-PLY-007).

### BR-PLY-025 — El balde se lleva vertical

MIENTRAS el jugador lleva el balde en la mano, el sistema DEBE sostenerlo en el mismo punto
de carga que las cajas, sin rotación adicional hacia la cara. Su eje DEBE permanecer vertical
respecto del piso al mirar arriba o abajo, y DEBE acompañar el giro horizontal del jugador.
CUANDO se lo suelta, queda derecho sobre el apoyo (BR-PLY-018).

### BR-PLY-026 — El primario acciona lo fijo y conserva la mano

CUANDO se hace el primario sobre una puerta interior, de heladera o trabada, la computadora,
la caja registradora o una nota pegada, el sistema DEBE resolver esa interacción
con las manos vacías o con cualquier cosa en la mano. Las puertas habilitadas DEBEN alternar, salvo la salida de BR-PLY-041;
las trabadas DEBEN avisar una vez por pulsación sin girar, salvo la oficina del jefe con la
palanca o la llave de BR-PLY-060; los paneles DEBEN abrirse y las notas
DEBEN mostrar su lectura. Lo que se lleva DEBE seguir en la mano sin soltarse ni usarse.
La atención DEBE iniciarse sobre la persona según BR-PLY-034, sin abrir el hueco.

CUANDO se hace el secundario sobre esos objetivos cerrados, el sistema NO DEBE abrirlos,
alternarlos ni emitir el aviso de trabada. Una puerta NO DEBE pedir uso de herramienta ni
reposición con ninguno de los dos gestos. SI el control está suspendido, ENTONCES ningún
gesto DEBE abrir ni alternar lo fijo. El clic que cierra una interfaz DEBE consumirse antes
de devolver el control: NO DEBE actuar también sobre el mundo.

### BR-PLY-060 — Con la palanca o la llave en la mano, la oficina del jefe abre

CUANDO se hace el primario sobre la puerta de la oficina del jefe con la palanca (BR-INV-141) o
con la llave (BR-INV-144) en la mano, el sistema DEBE abrirla en vez de avisar que está trabada, y
avisar una vez que se abrió (BR-PLY-020). Con las manos vacías o con cualquier otra cosa en la
mano, la puerta DEBE seguir como en BR-PLY-020: trabada, con su aviso. El secundario, el control
suspendido y la pausa NO DEBEN abrirla. Sólo cuenta la palanca o la llave en la mano: suelta, en el
contenedor o en el piso, NO DEBE abrir nada. La traba sigue siendo de la puerta y la excepción es
sólo por el objeto en la mano. NINGUNA otra puerta trabada DEBE ceder a la palanca ni a la llave, y
la llave abre la oficina por el mismo camino que la palanca: no hay un segundo mecanismo.

### BR-PLY-027 — Asomarse encuadra los bordes visibles y devuelve la vista

CUANDO se inicia un diálogo con el comprador, el sistema DEBE situar la vista frente a los
bordes visibles de su marco,
considerando su ancho, alto y diferencia de profundidad, el campo vertical y el aspecto de
pantalla. Los bordes DEBEN entrar completos y ocupar de borde a borde el eje que limita, sin
que la cáscara ni el antepecho oculten la abertura. El cuerpo y los ángulos efectivos de la
mirada NO DEBEN cambiar. MIENTRAS se está asomado, el encuadre DEBE permanecer estable aunque
el dibujo de la mirada termine de alcanzar su giro.

CUANDO termina el diálogo inicial, recordatorio, rechazo o despedida, o vence el comprador, el
sistema DEBE devolver automáticamente el movimiento y recuperar la posición de reposo de la
vista y su orientación efectiva anterior. Con el dibujo ya alcanzado, DEBE recuperar la pose exacta anterior; con un
giro dibujado pendiente, NO DEBE devolver la vista a los ángulos dibujados atrasados. Abrir de
nuevo sin cerrar DEBE conservar el reposo de la primera apertura. Cerrar sin abrir NO DEBE
mover la vista ni devolver el control tomado por otra cosa. El cierre del turno DEBE devolver
la vista antes de mostrar la devolución y conservar el control suspendido por ese cierre.

SI el ancho, alto o aspecto no son positivos, la profundidad es negativa o el campo vertical
no está entre 0 y 180 grados sin incluir los extremos, ENTONCES el sistema NO DEBE mover la
vista. Una profundidad nula es válida. Cambiar el aspecto mientras se está asomado NO DEBE
recalcular la vista hasta la próxima apertura.

### BR-PLY-028 — Suspendido, el izquierdo no agarra ni suelta

MIENTRAS el control está suspendido por la computadora, la ventanilla, una nota pegada o el programa de tickets, el gesto de agarrar
NO DEBE agarrar lo enfocado ni soltar lo que se lleva. Examinar DEBE conservar su propio
ruteo del gesto. Al salir, lo que se llevaba DEBE seguir en la mano, salvo una entrega aceptada al comprador (BR-PLY-034).

### BR-PLY-029 — Leer una nota pegada

CUANDO el clic izquierdo apunta a una nota pegada, el sistema DEBE mostrar su lectura y
suspender el control. Sólo un clic derecho o Esc (BR-PLY-054) DEBE cerrar y reanudar; un clic
izquierdo NO DEBE cerrarla. Lo que se lleva DEBE conservar su lugar en la mano, sin usarse ni soltarse. Una pantalla abierta o un examen NO DEBE permitir
abrir otra hoja. Leer NO DEBE detener el turno.

CUANDO termina el turno, la lectura DEBE cerrarse antes de la devolución. La pausa DEBE verse
encima de la nota; al reanudar, la nota DEBE continuar abierta y el control suspendido.

### BR-PLY-030 — Lo que dice cada hoja

El sistema DEBE permitir leer las notas de tareas a realizar, mantener el local ordenado,
jabones y manchas, instrucciones de limpieza y no tirar papel. La hoja y la lectura DEBEN
compartir su contenido: texto para las dos del corcho, imagen original completa para las dos de
limpieza y las dos de no tirar papel. Las de jabones y manchas y de instrucciones de limpieza
están pegadas en una pared del cuartito. Hay una hoja de no tirar papel arriba de cada uno de
los dos inodoros del baño, y las dos comparten la misma imagen. Las dos hojas del corcho DEBEN tener formato y tamaño equivalente a
A4, con el contenido visible en el mundo; NO DEBEN presentarse como post its ni como una hoja
por tarea.
Las hojas del cuartito y del baño DEBEN conservar sus imágenes artísticas.

MIENTRAS una tarea de la jornada está cumplida, su renglón en «TAREAS A REALIZAR» DEBE llevar
tachada toda la oración, número y nombre, con una línea roja, en la hoja pegada y en su lectura.
El tachado DEBE aparecer en el momento en que la tarea se cumple, también con la lectura abierta,
y DEBE irse si la tarea vuelve a quedar sin cumplir. Las tareas sin cumplir NO DEBEN llevar
tachado, y el orden, los nombres y la numeración de los renglones NO DEBEN cambiar.

La nota de tareas DEBE enumerar sólo las obligatorias que declara la jornada, en el orden
atención al cliente, registro de productos vendidos, limpieza, reposición y, al final, la
particular de esa jornada. Ordenar las cajas DEBE llamarse «Ordenar cajas en el depósito» y
la basura, «Tirar la basura». CUANDO se abre otra jornada, la nota DEBE actualizarse con la
lista nueva, sin exigir salir y volver a entrar al local.
Cada tipo declarado DEBE tener nombre. Una lista vacía DEBE conservar el título sin agregar
renglones. La nota de ordenado DEBE presentar las tres viñetas de su criterio, sin reescribirlas.

### BR-PLY-031 — El programa abre sin soltar la mano

CUANDO se hace clic izquierdo sobre la caja registradora, el sistema DEBE abrir su programa y
suspender el control, conservando lo que se lleva y su lugar en la mano. Sólo un clic derecho o
Esc (BR-PLY-054) DEBE cerrar y reanudar; un clic izquierdo, adentro o afuera del panel, NO DEBE cerrarlo. Una pantalla o examen
abiertos NO DEBEN permitir abrir el programa.
Leerlo NO DEBE detener el turno. La pausa DEBE dibujarse por encima y, al reanudar, DEBE
continuar abierto y suspendido. El cierre del turno DEBE cerrarlo antes de mostrar la devolución.

### BR-PLY-032 — El lector usa la unidad sostenida con el primario

CUANDO se hace el primario sobre el lector con algo en la mano, el sistema DEBE pedir su
lectura sin agarrarlo, soltarlo ni usarlo como herramienta. Un rechazo, incluido lector lleno,
DEBE conservar la mano sin soltar. Con la mano vacía NO DEBE pedir lectura ni avisar rechazo.
El secundario NO DEBE pedir lectura. Los rechazos y sus motivos los decide `counter-service`;
si el programa es manual, el lector ausente NO DEBE recibir la solicitud.

### BR-PLY-033 — El ticket es un papel que se lleva

CUANDO se imprime con renglones cargados, el sistema DEBE cerrar el programa y mostrar el
papel saliendo de la ranura con una animación. Al terminar DEBE quedar quieto y levantable,
sin superponerse con sólidos. Agarrarlo durante la salida DEBE detener su animación para
que permanezca en la mano. SI el anterior todavía ocupa
la ranura, ENTONCES DEBE soltarlo y dejarlo caer. Agarrarlo DEBE desocupar la ranura, de modo
que imprimir después NO DEBE soltar el papel de la mano. El ticket DEBE poder agarrarse,
soltarse y examinarse como otro levantable, llamarse «Ticket» y sonar como papel.

La caja, el lector y el papel DEBEN poder enfocarse desde un piso transitable, con el cuerpo
del jugador libre y dentro del alcance. El lector DEBE apoyar sobre el mostrador. El origen
de rescate del papel DEBE ser su pose real al imprimirse, conservando su tamaño pese a la
escala de la caja. La apertura de otra jornada DEBE retirar todos los tickets después de
terminar el examen y vaciar las manos.

Cada ticket impreso DEBE mostrar escrito, sobre el papel del diseño, un número de ticket de
cuatro cifras, el número de la jornada, la hora de la noche en que se imprimió, un renglón por
producto distinto y el total. Los renglones DEBEN ir en el orden en que el programa anotó los
productos, y cada uno DEBE decir la cantidad, el nombre y el precio de lista, con el precio
sumado de todas sus unidades. El precio DEBE llevar punto de miles y estar alineado a la derecha
del renglón, y el renglón DEBE caber en el ancho del papel, también el nombre más largo del
catálogo con tres unidades. El total DEBE ser la suma de los precios de lista de todos los
productos del ticket. El número de ticket NO DEBE repetirse en la partida, y imprimir otro
papel NO DEBE cambiar lo escrito en los que ya existen. La impresión en modo manual DEBE verse
igual que la del lector.

MIENTRAS se lo lleva en la mano, el papel DEBE verse un 40 % más grande que en el mundo, con
su colisión escalada igual. Al soltarlo o apoyarlo DEBE volver a su tamaño del mundo. MIENTRAS se
lo examina, DEBE verse más grande que en la mano, de modo que los renglones y el total se lean
con claridad en 1920 × 1080. El subtítulo del examen NO cambia (BR-SUB-011).

### BR-PLY-034 — Clic sobre el comprador

CUANDO se hace clic izquierdo sobre el comprador físico vigente dentro del alcance, el sistema
DEBE solicitar una sola interacción según el estado de atención. El primer clic DEBE iniciar
la conversación y su encuadre sin un clic previo sobre el hueco, conservando cualquier objeto
sostenido. Antes de terminar la inicial NO DEBE intentar entregarlo. Después, la mano vacía
DEBE pedir recordatorio y la mano ocupada DEBE intentar entrega en esa misma pulsación.
Una aceptación DEBE vaciar la mano y conservar el mismo cuerpo recibido; un rechazo DEBE
mantenerlo en la mano y abrir su diálogo.
MIENTRAS habla, cada izquierdo DEBE avanzar exactamente una entrada, sin entregar ni soltar;
el que abre NO DEBE saltar la primera. Derecho NO DEBE abandonar y Esc DEBE abrir pausa.
El clic que termina un diálogo NO DEBE actuar también sobre el mundo. Vencimiento, salida y
cierre del turno DEBEN retirar el foco y liberar el encuadre; cerrar el turno conserva el control
del cierre. MIENTRAS habla, un clic fuera de la persona NO DEBE agarrar ni soltar.
La referencia DEBE decir «Hablar» antes de terminar la inicial, aun con mano ocupada; después,
«Hablar» con mano vacía y «Entregar» con producto o ticket, según el permiso de atención.

### BR-PLY-035 — La referencia nombra el gesto contextual

MIENTRAS transcurre la jornada, el sistema DEBE mostrar arriba a la izquierda, una por renglón,
las líneas que corresponden a lo enfocado y a lo llevado. Cada línea DEBE leerse
«[<control>] <texto>», con la asignación vigente del gesto (BR-PLY-037). De arriba abajo:
primero el examen, después la acción primaria y por último el secundario disponible.

| Texto | Gesto | Vale cuando |
|---|---|---|
| Examinar (mano) | examinar | hay un levantable en la mano |
| Examinar | examinar | mano vacía y un interactuable enfocado |
| Agarrar | primario | mano vacía y un levantable enfocado |
| Dejar | primario | mano ocupada sin interacción primaria declarada sobre el objetivo |
| Abrir | primario | puerta cerrada o trabada salvo la entrada principal de BR-PLY-041, computadora o caja registradora |
| Cerrar | primario | puerta abierta |
| Mirar | primario | nota pegada |
| Hablar | primario | comprador con inicial pendiente, aun con objeto en mano, o inicial terminada con mano vacía, cuando atención habilita el gesto |
| Entregar | primario | comprador con inicial terminada y objeto en mano, cuando atención habilita el gesto |
| Llenar | primario | balde sobre lavatorio |
| Vaciar | primario | balde sobre inodoro |
| Vertir | secundario | jabón o producto de limpieza habilitado sobre balde |
| Mojar | primario | mopa sobre inodoro |
| Mojar | secundario | mopa sobre balde con agua |
| Meter | primario | mopa sobre balde |
| Meter producto | primario | caja apoyada, unidad coincidente y capacidad de recibirla |
| Sacar producto | secundario | caja apoyada, mano vacía y al menos una unidad |
| Limpiar | secundario | mopa sobre mancha |

«Vertir» DEBE conservar esa escritura literal. Una interacción primaria DEBE reemplazar
«Dejar», nunca coexistir con ella para el mismo clic, incluso cuando el intento se rechace.
Sacar y meter DEBEN respetar existencia y capacidad; una devolución coincidente rechazada
NO DEBE presentarse como «Dejar». Las acciones fuera de esta lista DEBEN conservar su texto
vigente, asociado al gesto que realmente ejecutan: lector, descarte de ticket, tacho, cuerpo
del contenedor y router conservan «Interactuar» sobre el primario; la tapa usa «Abrir» o «Cerrar», salvo
abierta del todo con algo en la mano, que conserva «Interactuar» como el cuerpo.
Preparar las líneas Hablar y Entregar NO DEBE habilitar por sí mismo atención directa.

CUANDO cambian foco y mano en el mismo cuadro, la referencia DEBE usar ambos valores nuevos, sin
combinación intermedia.

### BR-PLY-036 — El contexto no adelanta el resultado

El sistema DEBE decidir sin mutaciones qué interacción declara cada gesto para el par
mano/objetivo. El despacho y la referencia DEBEN usar la misma decisión. Los pares de
limpieza DEBEN conservar Llenar, Vaciar, Vertir y Limpiar aunque el balde esté lleno
o vacío o con la mopa adentro, la mopa seca o el jabón sea incorrecto: mirar una mancha NO DEBE
revelar su jabón. Para el par mopa sobre balde, el sistema DEBE declarar Meter por el primario, y
además Mojar por el secundario cuando el balde tiene agua (sola o teñida). Con el balde vacío, el
secundario NO DEBE nombrar Mojar ni meter la mopa: pide mojar y se rechaza (BR-CLN-018). Vertir
DEBE declararse por el secundario, y el primario con ese jabón sobre el balde DEBE conservar dejar
(BR-PLY-012). Con la mano vacía y la mopa dentro
del balde, ambos objetivos son levantables y declaran Agarrar: la mopa para sacarla y el balde para
llevar ambos juntos.

El lector presente con una unidad, el inodoro con un ticket y el cuerpo del contenedor con
un objeto DEBEN declarar interacción primaria, aunque el resultado pueda rechazarse.
Un tacho sólo DEBE ofrecer extracción con bolsa y mano vacía; una puerta trabada DEBE
ofrecer Abrir, salvo la entrada principal de BR-PLY-041. La tapa DEBE ofrecer
su alternancia, salvo abierta del todo con algo en la mano: entonces DEBE ofrecer lo mismo que el
cuerpo (BR-CLN-025), y nunca alternar y tirar con el mismo clic.
El secundario sobre todos esos objetivos NO DEBE ofrecer los usos del primario;
Sacar producto conserva el secundario, y las acciones ajenas conservan su contrato.
Limpiar DEBE declararse por el secundario, y el primario sobre la mancha con la mopa NO DEBE
limpiar ni soltarla ni ofrecer Dejar.

Con la mano vacía, lector, inodoro, lavatorio y balde NO DEBEN declarar uso de herramienta.
Un tacho vacío u ocupado por la mano NO DEBE ofrecer extracción. El hueco del lector manual
NO DEBE ofrecer lectura. Consultar NO DEBE cambiar mano, herramienta, objetivo ni bolsas.

### BR-PLY-037 — El control sale de la asignación vigente

El control entre corchetes DEBE ser el que el gesto tiene asignado en el momento de mostrar la
línea, no uno escrito: si la asignación cambia, la línea la sigue. El botón izquierdo del mouse
DEBE leerse «Click Izq», el derecho «Click Der», y una tecla con su nombre de teclado. SI el
gesto tiene asignado un control de teclado o mouse y uno de joystick, ENTONCES DEBE leerse el de
teclado o mouse. SI el gesto no tiene ningún control con nombre, ENTONCES su línea NO DEBE
mostrarse.

### BR-PLY-038 — Suspendido, la referencia está vacía

MIENTRAS el control está suspendido —por una nota pegada, la computadora, la caja registradora,
la ventanilla o el celular—, la pausa está abierta o la jornada cerró, la referencia NO DEBE
mostrar ninguna línea. MIENTRAS dura el examen, la referencia DEBE mostrar sólo la línea de
volver, con el control de examinar. Al reanudar, DEBE volver a armarse con lo que la mira
enfoca y lo que se lleva.

### BR-PLY-039 — El foco pertenece a la silueta de la persona

MIENTRAS un comprador está vigente, el sistema DEBE permitir enfocar su figura visible dentro
del alcance y dibujar el contorno de su silueta animada con el color común del foco. Cada cambio
de dibujo DEBE actualizar el contorno, sin enmarcar zonas transparentes. Los sólidos que lo
ocultan DEBEN ocultar también su contorno. Perder foco DEBE restituir su apariencia original.
SI el comprador no llegó, venció o quedó despachado, ENTONCES NO DEBE ofrecer foco ni interacción,
aunque su imagen siga retirándose. El hueco, el marco y el antepecho NO DEBEN ser objetivos de
atención. El hueco NO DEBE tener una barrera de vidrio; sus sólidos reales DEBEN conservarse.

### BR-PLY-040 — Apoyo visible en los bordes del baño y de la góndola

CUANDO se suelta una caja sobre el borde superior gris de una división del baño, el sistema
DEBE apoyar su base sobre ese borde visible, sin hundirla hasta la pared blanca ni atravesarlo.
CUANDO se suelta una caja hacia el borde de góndola documentado en
[GJ-52](https://app.notion.com/p/3fa86efecd9d80ebbfdbc900faa03a20), el sistema NO DEBE apoyarla
entre los productos puestos. SI el metal visible no tiene lugar libre de mercadería para la caja
entera, ENTONCES DEBE dejarla en el piso al lado del jugador, estable, recogible y fuera de
sólidos. Un casillero sin producto no cuenta como mercadería.
En ambos encuadres, el soporte físico DEBE corresponder al borde visible; NO DEBE aparecer
una plataforma invisible bajo la caja. El sistema NO DEBE forzar la caída de una caja que
quedó apoyada de forma estable sobre ese metal.
Los apoyos válidos de piso, mostrador, pallet del depósito y otra caja DEBEN conservarse,
incluida la caída en cascada al retirar el apoyo inferior. La regla general para decidir
otros apoyos parciales depende de OQ-PLY-004.

### BR-PLY-041 — La entrada cierra la noche cuando se puede salir

MIENTRAS está habilitada la salida de BR-SHF-021, el primario sobre cualquiera de las dos hojas de entrada
DEBE iniciar la salida de BR-SHF-025 y terminar la jornada por el cierre habitual. El gesto
NO DEBE alternar libremente las hojas ni cerrar antes de completar esa secuencia. La referencia DEBE
ofrecer Interactuar con el control vigente del primario sólo en ese estado. Antes de habilitarse,
al volver a trabarse por una tarea pendiente, o desde la primera jornada completa, NO DEBE
ofrecer esa acción y el primario DEBE conservar el sonido de puerta trabada sin girar ninguna hoja.
La entrada NO DEBE permitir soltar o usar lo
sostenido por ninguno de estos intentos. El secundario NO DEBE cerrar la noche ni sonar trabada.
Con control suspendido, pausa o jornada cerrada, ningún gesto DEBE volver a cerrar la noche.
Las demás puertas DEBEN conservar su referencia y comportamiento.

### BR-PLY-042 — Agacharse es un interruptor de Ctrl

CUANDO se aprieta la acción de agacharse —Ctrl por defecto, y el botón que el joystick tenga
asignado—, el sistema DEBE alternar la postura: de pie pasa a agachado, y agachado pasa a de pie.
Soltar la acción NO DEBE cambiar la postura, y mantenerla apretada NO DEBE alternarla de nuevo.
Agachado, la vista baja a la altura agachado, aproximadamente el centro del hueco del segundo
estante desde el piso de las góndolas; de pie, está a la altura de pie. Las dos alturas salen del
dominio, y la agachado es mayor que cero y menor que la de pie.

La vista NO DEBE saltar de una altura a la otra: DEBE recorrer el trecho entre las dos en una
fracción de segundo, a paso parejo. CUANDO se aprieta la acción a mitad del recorrido, la vista DEBE
seguir hacia la nueva altura desde la que tenga en ese momento.

Agachado, el jugador DEBE caminar más lento que de pie: a una proporción de la velocidad de
BR-PLY-002, que sale del dominio y es mayor que cero y menor que uno. El adelante y la
normalización de la diagonal de BR-PLY-001 y BR-PLY-002 se conservan, y agacharse NO DEBE quitarle
su tecla a la caminata. La mira enfoca desde la altura vigente de la vista (BR-PLY-004), y el
cuerpo conserva su forma de colisión.

MIENTRAS el control está suspendido (BR-PLY-006), la postura NO DEBE cambiar, apriete o suelte
lo que apriete el jugador, y la acción apretada al reanudar NO DEBE alternarla: sólo una apretada
nueva lo hace. CUANDO abre una jornada, el jugador DEBE arrancar de pie, con la vista a la altura de
pie.

Espacio NO DEBE aceptar ni activar el botón que tenga el foco. Enter y
el Enter del teclado numérico lo siguen haciendo, así que Espacio sostenido al terminar la
jornada NO DEBE saltear la placa del cierre.

### BR-PLY-061 — Correr multiplica la caminata mientras se mantiene apretado

MIENTRAS se mantiene apretada la acción de correr —Shift por defecto, y el gatillo derecho del joystick—, el sistema DEBE caminar a **1,4 veces** la velocidad de caminata de
BR-PLY-002, en la misma dirección que sin correr. No es un interruptor: CUANDO se la suelta, la
velocidad DEBE volver a la de caminata. Correr NO DEBE tener límite de tiempo, de distancia ni de
cansancio, y NO DEBE cambiar la postura ni la altura de la vista. Apretada sin entrada de
movimiento, NO DEBE mover al jugador. La normalización de BR-PLY-001 se conserva: la diagonal
corriendo no corre más que el adelante.

MIENTRAS el jugador lleva en la mano una caja de reposición grande o el balde con agua, o está
agachado (BR-PLY-042), correr DEBE acelerar poco y no nada: la velocidad DEBE ser la de caminata, o
la agachado, por un multiplicador del dominio mayor que uno y menor que el de correr (OQ-PLY-007).
Con las dos condiciones a la vez, el multiplicador DEBE aplicarse una sola vez, sobre la velocidad
agachado. Sólo esas dos cosas son pesadas para correr.

MIENTRAS el jugador lleva en la mano un bidón de jabón o una caja pequeña —la caja de reposición
chica o la cajita—, correr DEBE acelerar más que con peso y menos que sin nada: la velocidad DEBE
ser la de caminata por un multiplicador del dominio mayor que el de peso y menor que el de correr
(OQ-PLY-007). Agachado manda el de peso, sin importar lo que se lleve. El balde vacío y todo lo
demás que se lleva —unidades de producto, mopa, bolsas, ticket, llave, palanca— NO frenan, y con
ellos correr da lo mismo que con la mano vacía.

MIENTRAS el control está suspendido (BR-PLY-006), correr NO DEBE mover al jugador. Los pasos
siguen contándose por distancia recorrida (BR-AMB-019): correr no cambia cuántos metros hay entre un paso y otro.

### BR-PLY-050 — Lo que está suelto en el piso se corre al caminar contra ello

CUANDO el jugador camina contra una caja, un útil de limpieza —jabón, mopa o balde— o una bolsa de
basura que están sueltos, el sistema DEBE correrlo en el sentido del paso, y sólo con la parte
del paso que no se pudo dar: el jugador no lo atraviesa ni lo empuja a toda su velocidad. Cada
uno recibe la parte que le declara el dominio, y la de la caja NO DEBE cambiar. El balde se corre
con la misma parte que la caja, y no con la de los demás útiles. Lo corrido NO DEBE superponerse
con ningún sólido fijo ni salir del local (BR-PLY-015), y NO DEBE quedar agitándose (BR-PLY-013).
Lo que se lleva en la mano no se corre.

El balde suelto NO DEBE volcarse: queda derecho al empujarlo, al chocarlo y al soltarlo, y la
mopa sigue pudiendo mojarse en él.

### BR-PLY-051 — Lo pesado frena la hoja y lo liviano no

Pesado es lo que el jugador empuja: hoy, la caja contenedora. Liviano es lo demás que se agarra:
un producto, una bolsa, el balde o la mopa. La clase no depende del tamaño ni de si el objeto
duerme o está despierto.

MIENTRAS la hoja de una puerta gira y lo pesado está en su recorrido, el sistema DEBE girarla
más lenta desde el contacto, sin detenerla, si ese objeto puede correrse; la hoja DEBE llegar a
su tope con el objeto fuera de ella. Puede correrse si tiene lugar para lo que la hoja avanza en
un cuadro ya frenada, no en uno a la velocidad de siempre. SI no puede correrse, ENTONCES el
sistema DEBE detener la hoja donde toca, a cualquier ángulo. Lo pesado que se corre recorre lo
que avanza la hoja donde lo toca, y no sólo lo que recorre su centro. La hoja NO DEBE superponerse
con lo pesado en ningún cuadro. Lo liviano NO DEBE frenar la hoja: se arrastra según BR-PLY-017.
Si hay varios obstáculos, manda el más pesado y los frenos no se acumulan.

**La hoja frena y no hace más.** Detenida contra algo pesado e inmóvil, la hoja NO DEBE
atravesarlo ni retroceder, y la red de seguridad de BR-PLY-016 NO DEBE rescatar lo que la detiene:
el paso puede quedar bloqueado. CUANDO se retira lo que detenía la hoja, ella DEBE reanudar y
llegar a su tope sin un segundo gesto.

Todo rige igual al abrir y al cerrar: el sentido del giro cambia de qué lado se mide, no el freno.
Frenar y reanudar NO DEBEN sumar un sonido ni un aviso a los de abrir, cerrar y trabada, y la hoja
quieta DEBE avisarlo una vez, no por cada cuadro detenida. El freno NO DEBE cambiar el conteo de
las bolsas ni lo que cuenta el contenedor.

### BR-PLY-052 — Una unidad suelta en el piso se patea al caminar contra ella

CUANDO el jugador camina y toca una unidad de producto suelta en el piso, el sistema DEBE correrla
sobre el piso hacia el costado del camino del jugador, y no hacia el frente de la cámara. El
contacto NO DEBE cambiar la velocidad del jugador, y la unidad DEBE quedar detrás de él: no se la
empuja por delante. Cuánto se corre sale del dominio como una fracción de la velocidad del
jugador, mayor que cero y menor que uno, y es menos que el alcance de la mira (BR-PLY-004)
(OQ-PLY-006). MIENTRAS el jugador está quieto, la unidad NO DEBE correrse.

La unidad pateada NO DEBE superponerse con ningún sólido fijo ni salir del local (BR-PLY-015). NO
DEBE subirse a un estante ni entrar en un mueble: SI lo toca, ENTONCES DEBE frenarse y quedar en
el piso. SI está acorralada contra una pared, ENTONCES el jugador la atraviesa y la unidad NO DEBE
moverse. Llevar una caja en la mano NO DEBE cambiar nada de esto.

Sólo se patea la unidad de producto: la caja, la bolsa y los útiles conservan BR-PLY-050. Una
unidad pateada NO cuenta como repuesta: reponer se cumple sólo con el gesto de colocarla en el
estante ([`store-stock`](../store-stock/store-stock.md)).

### BR-PLY-053 — La compuerta del mostrador y las puertas de paso se abren al empujarlas

CUANDO el jugador camina contra la compuerta del mostrador o contra una puerta de paso desde el
lado contrario a sus bisagras —en la compuerta, desde afuera—, y la puerta no está trabada, el
sistema DEBE abrirla alejándola del jugador, como si se accionara (BR-PLY-011), y avisar una sola
vez que se abrió (BR-PLY-020). Son puertas de paso la que lleva del local al depósito, la de
entrada al baño, la del cuartito de limpieza y las de los cubículos del baño. Empujar una puerta
abierta NO DEBE cerrarla: el cuerpo sigue contra la hoja mientras pasa. Desde el lado de sus
bisagras la puerta NO DEBE ceder. Las puertas de las heladeras, la entrada principal, el portón y
la oficina del jefe NO DEBEN abrirse al empujarlas. Sólo empuja el jugador: una caja, un útil u
otro objeto NO DEBEN abrir una puerta. Cerrarla sigue siendo accionarla, y quien la cierra sin
moverse NO DEBE reabrirla.

### BR-PLY-054 — Esc sale de la computadora, de la caja y de las notas

CUANDO el jugador aprieta Esc con la computadora, la caja registradora o una nota abiertas, el
sistema DEBE cerrar esa interfaz igual que el clic derecho (BR-PLY-029, BR-PLY-031) y NO DEBE
pausar la jornada. Lo que se lleva DEBE seguir en la mano, sin usarse ni soltarse, y el control
DEBE volver. SI no hay ninguna interfaz abierta, ENTONCES Esc DEBE pausar (BR-SAV-016): el Esc
que cierra una interfaz no pausa, y el siguiente sí.

MIENTRAS el programa de la caja tiene una lista de productos desplegada, Esc DEBE cerrar esa
lista y dejar la caja abierta y sin pausa; el Esc siguiente DEBE cerrar la caja. La
ventanilla con un comprador hablando NO DEBE cerrarse con Esc: ahí Esc pausa (BR-PLY-034).

MIENTRAS el juego está en modo táctil, la salida NO DEBE depender del clic derecho: la X de salida
(BR-PLY-087) DEBE cerrar la computadora, la caja, las notas y la ventanilla que se puede abandonar,
igual que ese clic. El clic derecho de un mouse DEBE seguir cerrando: el modo táctil agrega un
camino y no quita ninguno.

### BR-PLY-055 — El joystick izquierdo camina

CUANDO el jugador inclina el joystick izquierdo, el sistema DEBE caminar hacia esa dirección,
igual que con las cuatro direcciones del teclado: la dirección sigue a la vista (BR-PLY-002), la
diagonal no corre más (BR-PLY-001) y la velocidad nunca pasa de la de caminata, sin correr. MIENTRAS la
inclinación está dentro de la zona muerta de la entrada, **0,2**, el sistema NO DEBE caminar. SI no
hay joystick —nunca se conectó, se desconectó en medio de la noche o el navegador todavía no lo
entrega—, ENTONCES el sistema NO DEBE fallar ni mover al jugador, y el teclado y el mouse DEBEN
seguir funcionando.

### BR-PLY-056 — El joystick derecho gira la vista

CUANDO el jugador inclina el joystick derecho, el sistema DEBE girar la vista en proporción a la
inclinación: a fondo gira **180 grados por segundo**. De costado gira en horizontal, y hacia
arriba o abajo en vertical. A inclinación cero, y dentro de la zona muerta (BR-PLY-055), NO DEBE
girar. El vertical DEBE respetar BR-PLY-003: a fondo hacia arriba la vista llega a +1,4 radianes y
se queda ahí. CUANDO el mouse y el joystick giran en el mismo paso, el sistema DEBE sumar los dos
giros; ninguno DEBE anular al otro. MIENTRAS el control está suspendido (BR-PLY-006), el joystick
izquierdo NO DEBE caminar y el derecho NO DEBE girar la vista.

### BR-PLY-062 — En modo táctil, un toque no es un mouse

MIENTRAS el juego está en modo táctil ([`settings`](../settings/settings.md), BR-CFG-037), el
sistema NO DEBE pedir el cursor tomado, NO DEBE gastar un toque en volver a tomarlo y NO DEBE girar
la vista con el mouse ni con la copia de mouse de un toque. Un toque o un clic sobre el local NO DEBE
agarrar, soltar ni usar nada. Los controles de las interfaces —botones, campos de texto y listas—
DEBEN seguir respondiendo al toque, y arrastrar el dedo DEBE seguir girando lo examinado. Perder el
cursor NO DEBE pausar: nunca estuvo tomado. Fuera del modo táctil, el clic, la mirada y la pausa por
el cursor perdido no cambian (BR-SAV-016, BR-CFG-021).

### BR-PLY-072 — En vertical la vista no se angosta

MIENTRAS la pantalla está en vertical, el sistema DEBE abrir el campo vertical de la vista lo
necesario para que el campo **horizontal** no baje de **60 grados**. En apaisado, con la pantalla
cuadrada o con un ancho o un alto que no es positivo, el campo vertical DEBE ser el de siempre. La orientación DEBE salir sólo de comparar el ancho con el alto: la vista cambia
CUANDO la pantalla cambia de tamaño, sin umbral aparte. El encuadre de BR-PLY-027 DEBE usar el
campo vigente en cada orientación.

### BR-PLY-073 — La referencia de controles no se sale de la pantalla

CUANDO se pinta, la referencia de controles DEBE quedar anclada arriba a la izquierda y entera
dentro de la pantalla, en vertical y en apaisado. SI una línea no entra a lo ancho, ENTONCES el
sistema DEBE partirla en renglones.

### BR-PLY-082 — En modo táctil el local tiene controles en pantalla

MIENTRAS el juego está en modo táctil ([`settings`](../settings/settings.md), BR-CFG-037) y el
local está en juego, el sistema DEBE mostrar el botón **Agacharse**, el de arriba a la izquierda
(BR-PLY-087) y el del celular (BR-PLY-088). Los botones **Agarrar/Soltar**, **Interactuar** y
**Examinar** se ven según BR-PLY-086, el joystick según BR-PLY-083 y la indicación «DESLIZAR»
según BR-PLY-084. MIENTRAS el control está suspendido (BR-PLY-006) NO DEBE mostrar el joystick, la
indicación ni los botones de acción, salvo **Examinar** mientras se examina algo y
**Agarrar/Soltar** mientras la ventanilla espera ese gesto
([`counter-service`](../counter-service/counter-service.md), BR-CTR-056). MIENTRAS el juego
está en pausa NO DEBE mostrar ningún control. Fuera del modo táctil tampoco.

En modo táctil la referencia de controles (BR-PLY-035) NO DEBE pintarse, y el subtítulo y el
diálogo del comprador DEBEN quedar entre la franja de arriba —la del botón de arriba a la izquierda
y la del celular— y los botones de abajo, partidos en renglones, con la letra en proporción al
lado corto de la pantalla hasta el tope de BR-PLY-089, como los controles. En pantallas con lado
corto mayor al tope esa letra NO DEBE superar 1,30 veces su tamaño en 390×844; fuera del modo
táctil no cambia. A 390×844 esa letra DEBE medir al menos 16 puntos. La mira no cambia. La hora
NO DEBE dibujarse en estos controles.

### BR-PLY-083 — El joystick de la pantalla camina y corre

CUANDO un dedo apoya en la mitad izquierda de la pantalla, fuera de los botones y con el local en
juego, el sistema DEBE mostrar el joystick centrado en ese punto, y CUANDO ese dedo se levanta DEBE
ocultarlo. Sin un dedo que lo tenga, el joystick NO DEBE verse. Mientras un dedo lo tiene, otro que
apoya en la misma zona NO DEBE moverlo.

CUANDO ese dedo se mueve, el sistema DEBE caminar hacia donde apunta desde el centro, con la fuerza
de la distancia al centro medida en radios y con tope en uno. DEBE caminar igual que con el joystick
izquierdo (BR-PLY-055), con su misma zona muerta. La perilla DEBE seguir al dedo sin salir del aro,
y CUANDO el dedo se levanta el jugador DEBE dejar de caminar y de correr, también si el dedo se
levantó fuera del aro.

MIENTRAS la inclinación es **0,9** del radio o más, el sistema DEBE correr (BR-PLY-061); CUANDO
baja de ese valor DEBE dejar de correr. No hay botón de correr.

### BR-PLY-084 — Deslizar en la mitad derecha gira la vista

CUANDO un dedo que empezó en la mitad derecha de la pantalla, fuera de los controles, se desliza,
el sistema DEBE girar la vista con el recorrido del dedo y la sensibilidad vigente
(BR-CFG-006), y DEBE sumar este giro al del mouse y al del joystick (BR-PLY-056). El recorrido DEBE
medirse sobre el lienzo, así el giro no depende de la densidad de la pantalla. Un toque sin
deslizar en esa mitad NO DEBE hacer nada.

MIENTRAS en la partida no se giró la vista deslizando, el sistema DEBE mostrar la indicación
«DESLIZAR» en esa mitad. CUANDO se la gira así por primera vez DEBE ocultarla, y NO DEBE
volver en esa partida, tampoco al retomarla del guardado (BR-SAV-019).

### BR-PLY-085 — Cada dedo maneja un solo control

El sistema DEBE atender varios dedos a la vez: se camina con uno, se gira con otro y se aprieta un
botón sin soltar el joystick. Cada dedo DEBE seguir siendo del control donde empezó hasta que se
levanta: el del joystick que pasa a la mitad derecha sigue caminando, y el que gira y pasa sobre un
botón sigue girando y no lo aprieta.

El recorrido de cada dedo DEBE medirse desde su propia posición anterior, nunca desde la de otro
dedo. MIENTRAS haya un dedo apoyado, un movimiento del puntero NO DEBE dejar el modo táctil ni
soltar ningún control: el navegador del teléfono entrega cada dedo que se mueve también como un
movimiento del puntero.

CUANDO se pausa, se suspende el control, la ventana pierde el foco, el sistema cancela el toque o se
deja el modo táctil, el sistema DEBE soltar todo lo apretado: no queda caminando, corriendo ni con
una acción apretada. CUANDO se reanuda NO DEBE caminar ni correr hasta que un dedo vuelva al
joystick.

MIENTRAS un dedo sigue apoyado en el botón donde empezó, el botón DEBE verse apretado, con un
realce que sobresale de su borde, así el dedo no lo tapa. Vale para los botones de acción, la
pausa o la salida y el celular.

### BR-PLY-086 — Cada botón de acción hace un gesto del mouse

CUANDO se toca un botón de acción, el sistema DEBE hacer **un** gesto de los que ya existen, sin
reglas propias:

- **Agarrar/Soltar** hace el clic izquierdo, con todo lo que ese clic hace en este momento: tomar,
  dejar, abrir, cerrar, mirar, hablar, entregar y los demás.
- **Interactuar** hace el clic derecho: sacar un producto de la caja y limpiar.
- **Examinar** examina, y cierra el examen.
- **Agacharse** es la acción de BR-PLY-042: un toque agacha y el siguiente levanta. No se mantiene
  apretado.

Agarrar/Soltar, Interactuar y Examinar DEBEN verse sólo mientras la referencia (BR-PLY-035)
ofrece su gesto para lo que se mira o lo que se lleva; si no, DEBEN ocultarse. Agacharse se ve
siempre que se puede jugar. Qué ícono muestra cada uno lo dice BR-PLY-097.

### BR-PLY-087 — Arriba a la izquierda está la pausa o la salida

El botón de arriba a la izquierda DEBE ser la **pausa** cuando Esc pausaría y la **X de salida**
cuando Esc cerraría algo, y tocarlo DEBE hacer lo mismo que Esc (BR-SAV-016, BR-PLY-054). Cuando
Esc no hace nada, el botón NO DEBE mostrarse. Con el juego en pausa tampoco: el menú de pausa ya
tiene cómo reanudar. Con la persiana de la noche cerrada o las instrucciones del jefe a la vista
tampoco se ve ningún control táctil: ni éste, ni el celular, ni los de acción, ni el joystick.

En la ventanilla Esc pausa (BR-PLY-034). Por eso, MIENTRAS la ventanilla está abierta y la
atención se puede abandonar con el clic derecho, el botón DEBE ser la X y tocarlo DEBE salir como
ese clic. Si no se puede abandonar, el botón es la pausa.

MIENTRAS la X está a la vista sobre la computadora o el panel de la ventanilla, NO DEBE tapar su
título: el texto DEBE quedar entero a la derecha de la X y dentro de la pantalla, y la cabecera que
lo enmarca DEBE acompañarlo. CUANDO se deja el modo táctil, el título DEBE volver a su lugar.

### BR-PLY-088 — Arriba a la derecha está el botón del celular

MIENTRAS el juego está en modo táctil, el recordatorio del celular DEBE verse arriba a la derecha,
sin la tecla, y tocarlo DEBE hacer lo mismo que la acción del celular: abrirlo y cerrarlo. DEBE
conservar el aviso de mensajes nuevos. Con el juego en pausa NO DEBE verse, tampoco su aviso.
Los avisos del local NO DEBEN taparlo. Con la computadora abierta DEBE seguir a la vista, porque es
el único modo de llegar a la pantalla conjunta.

### BR-PLY-089 — Los controles guardan las medidas del diseño

Los controles DEBEN medir en proporción al lado más corto de la pantalla hasta un tope de 1,30
veces su tamaño en 390×844 —un lado corto de 507 puntos sobre el diseño de 430 de alto—, con las
medidas del diseño: pausa 56, celular 72, joystick 160, botones de acción 80 y el de Interactuar
108, el más grande de los botones de acción. En pantallas con lado corto mayor al tope NO DEBEN
seguir creciendo. En tablet vertical, la zona libre del subtítulo entre la franja de arriba y la
reserva inferior DEBE ocupar al menos la mitad del alto de la pantalla. Los botones DEBEN anclarse a las esquinas.
En apaisado los de acción forman un abanico abajo a la derecha alrededor de Interactuar. En
vertical el abanico no entra a lo ancho: los cuatro DEBEN formar un bloque de dos por dos contra la
esquina de abajo a la derecha, con Interactuar en la esquina, Agacharse sobre él contra el borde
derecho, y Agarrar/Soltar y Examinar a su izquierda, con los mismos tamaños. En toda pantalla
Agacharse, el único botón de acción que se ve siempre, DEBE quedar al alcance del pulgar derecho:
su centro en el tercio derecho y en la mitad de abajo del área segura. Ningún botón DEBE pisar a
otro. En una pantalla de 390×844 ningún botón DEBE medir menos de 44 puntos de lado.

### BR-PLY-092 — En modo táctil la salida es sólo la X

MIENTRAS el juego está en modo táctil, los textos de salida de la computadora, del programa de
tickets, de las notas y del panel de la ventanilla, y el atajo «CLIC DERECHO», NO DEBEN verse: la
salida es la X de BR-PLY-087. Fuera del modo táctil los textos son los de siempre. El cambio de modo
DEBE verse también con la pantalla ya abierta.

### BR-PLY-093 — Las listas se desplazan con el dedo

MIENTRAS el registro de la computadora, la lista de productos del programa de tickets o el pedido de
la ventanilla no entran en su espacio, el sistema DEBE desplazarlos al arrastrar un dedo sobre
ellos, también si el arrastre empieza sobre un botón, y con la rueda. Un arrastre NO DEBE pulsar
ningún botón ni elegir ningún producto. Un toque sin arrastrar DEBE pulsar como un clic. CUANDO la
lista se cierra o se oculta con un arrastre en curso, el arrastre DEBE terminar.

### BR-PLY-094 — Los puestos tienen diseño táctil

MIENTRAS la pantalla usa el diseño táctil (BR-PLY-100), la computadora, el programa de tickets,
las notas y la ventanilla —el panel de cobro y el diálogo— DEBEN usar un diseño propio sobre el
lienzo táctil, de al menos 960 de ancho, que llene la pantalla. En apaisado táctil, la ventanilla y el
programa de tickets DEBEN repartir su contenido en columnas: el alto de un teléfono apaisado no
alcanza para apilarlo. Nada de lo que se lee ni se toca DEBE quedar debajo de
la franja de arriba de BR-PLY-082. Lo que no entra DEBE desplazarse con el dedo, y al soltarlo en
movimiento DEBE seguir con la inercia del celular. Los botones principales DEBEN ir al pie, fijos mientras
el contenido se desplaza. En apaisado sin modo táctil DEBEN verse como siempre. CUANDO la
orientación o el modo de entrada cambian con un puesto abierto, DEBE reacomodarse sin cerrarse ni
perder lo cargado: las cantidades
del registro, los renglones del ticket y el texto del diálogo. La imagen de una nota DEBE entrar
entera. La computadora con el celular a la vista es de
[`investigation`](../investigation/investigation.md).

### BR-PLY-095 — Con el dedo se acierta

En una pantalla de 390×844, y en apaisado táctil de 844×390 y de 1180×820, cada botón, renglón y
fila que se toca en los puestos de BR-PLY-094 DEBE medir al menos 44 puntos de lado, y cada texto
que se lee al menos 16 puntos.

### BR-PLY-098 — Con el diseño táctil, los menús y las lecturas no tocan los bordes

MIENTRAS la pantalla usa el diseño táctil (BR-PLY-100), los menús y las lecturas —las
instrucciones del jefe, el epílogo, la pantalla de final y las hipótesis— DEBEN dejar el aire del
diseño táctil: un
margen fijo, mayor que cero, respecto de los bordes del área segura. En apaisado táctil las
hipótesis, el epílogo y la pantalla de final DEBEN ir centrados en la pantalla. Las instrucciones
del jefe van en dos zonas (BR-SHF-076 de [`shift-cycle`](../shift-cycle/shift-cycle.md)), y su
texto DEBE ir centrado en su zona. Ninguna lectura DEBE pasar de un ancho de lectura: más ancha,
sus renglones no se siguen. Un menú DEBE dejar el aire arriba y
abajo. Una lectura DEBE dejarlo debajo de los botones del pie. El bloque de un menú DEBE ir junto
—el título, el contenido y el botón del pie— y centrado en el alto cuando entra. SI no entra,
ENTONCES DEBE ocupar el alto sin perder el aire. Mientras la cuenta pide el email o el código, su bloque DEBE
subir lo que pide BR-CLD-020 de [`cloud-save`](../cloud-save/cloud-save.md).

### BR-PLY-100 — Cada pantalla tiene tres diseños, y se elige en un solo lugar

El sistema DEBE elegir el diseño de cada pantalla con una sola decisión, que sólo lee la
orientación de la pantalla y si el juego está en modo táctil
([`settings`](../settings/settings.md), BR-CFG-037): **vertical** CUANDO la pantalla es más alta que
ancha, **apaisado táctil** CUANDO no lo es y el juego está en modo táctil, y **apaisado de
escritorio** en los demás casos. La pantalla cuadrada cuenta como apaisada. Ninguna pantalla DEBE
decidir su diseño por su cuenta. El **diseño táctil** es el vertical o el apaisado táctil: los dos
DEBEN usar la misma escala, que mide en puntos de la pantalla (BR-PLY-101 dice cómo se reparte el
apaisado). Sobre pantallas con lado corto mayor al de un teléfono grande (430 puntos), el lienzo
DEBE escalar suavemente con el lado corto hasta un tope de 1,30 veces la escala de teléfono,
coherente con `BR-PLY-089`, y las pantallas más anchas dan más lugar sin agrandar más allá de ese
tope. El lado corto del lienzo DEBE medir al menos 320
puntos en vertical y 300 puntos en apaisado táctil, medido en la pantalla y no en el área segura: lo
que quitan la isla o el indicador de inicio NO DEBE achicar las letras. En una pantalla de lado corto
menor, el lienzo DEBE achicarse entero.

MIENTRAS la pantalla usa el diseño táctil, cada pantalla de esta lista DEBE cumplir las reglas de
esta capacidad: el menú de inicio, la pausa, Configuraciones con todas sus pestañas, la pantalla
de controles, los logros, la cuenta, la carga, las instrucciones del jefe, la persiana de la noche,
las hipótesis y la reflexión de cierre, el epílogo, la pantalla de final, la computadora, la caja,
el programa de tickets, las notas y la ventanilla. Cada botón, fila, pestaña, casilla y barra que se
toca DEBE medir al menos 44×44 puntos, y cada texto que se lee al menos 16 puntos, a 390×844 en
vertical y a 844×390 y 1180×820 en apaisado táctil. Nada de lo que se toca o se lee DEBE quedar
fuera del área segura. Las lecturas y los puestos tampoco DEBEN quedar debajo de la franja de
arriba de los controles táctiles (BR-PLY-082): los menús se abren con el juego en pausa o antes de
jugar, sin controles. Lo que no entra en el alto DEBE desplazarse con el dedo, con la inercia de BR-PLY-093, y los botones
principales de cada pantalla DEBEN quedar fijos al pie mientras el contenido se desplaza.

CUANDO la pantalla gira con una pantalla abierta, el sistema DEBE reacomodarla en el mismo cuadro,
sin cerrarla y sin perder lo cargado: la pestaña de Configuraciones, la pantalla de las
instrucciones, las cantidades del registro, los renglones del ticket y el texto del diálogo. CUANDO
el modo de entrada cambia con una pantalla abierta, el sistema DEBE conservarla abierta y con lo
cargado, y aplicar el reacomodo con el aviso de carga de
[`settings`](../settings/settings.md) (`BR-CFG-037`). SI el toque que activa el modo táctil cae
sobre un botón, ENTONCES el botón DEBE apretarse como siempre, y la pantalla DEBE reacomodarse
cuando se levanta el dedo (`BR-CFG-037`). En apaisado de escritorio, cada pantalla DEBE verse como
antes de este diseño, y en vertical nada cambia.

### BR-PLY-101 — En apaisado táctil las listas se reparten en dos zonas

MIENTRAS la pantalla usa el apaisado táctil, Logros, Configuraciones y la pantalla de controles DEBEN
repartirse en una columna fija a la izquierda y un contenido a la derecha, salvo Configuraciones, que
no lleva columna. La columna lleva, de arriba hacia abajo, las secciones o pestañas de la pantalla
como una lista vertical. En Logros, en Configuraciones y en la pantalla de controles «Volver» queda
abajo a la derecha, alojado en la solapa del pie del marco igual que en escritorio —el marco termina
antes y no queda encima ni adentro de «Volver»—, el contenido termina encima de él y la barra de
desplazamiento vertical queda alineada con su borde derecho. El
contenido ocupa el resto, se desplaza con el dedo y no pasa de lo que cabe a la derecha de la
columna; el de Configuraciones empieza en el margen de la izquierda. Los logros DEBEN mostrarse en una grilla de dos o tres columnas según el ancho, con celdas e íconos bloqueados proporcionados al espacio disponible, y las
filas de Configuraciones y los botones del menú de pausa y de la cuenta NO DEBEN medir más que un
ancho de lectura. En pantallas muy anchas, el marco del menú de pausa y el conjunto de las
instrucciones del jefe (retrato, diálogo, fotos, progreso y botones) DEBEN acotar su ancho útil y
centrarse, con aire cómodo entre los botones y las líneas del marco. Los chaflanes de las cabeceras
y pies con solapa, y de las barras de la pantalla de carga, DEBEN escalar siempre en proporción al
alto para no pisar títulos, botones ni adornos en pantallas anchas. Nada DEBE tocar el borde del marco: la columna, el contenido y su barra de
desplazamiento DEBEN quedar adentro de un margen propio del marco y del área segura. El borde de
cada botón, campo y panel DEBE llegar a un píxel de la pantalla, para que no se vea cortado. En
vertical y en escritorio nada cambia.

### BR-PLY-096 — En modo táctil el joystick lleva al jugador en curva

MIENTRAS un dedo camina con el joystick de la pantalla (BR-PLY-083) y el control no está
suspendido, el paso DEBE ir siempre hacia adelante de la vista, y la parte lateral de la perilla
DEBE girar la vista hacia ese lado en vez de desplazar al jugador de costado: el jugador gira y
camina a la vez, en curva. El paso NO DEBE detenerse al girar: DEBE conservar al menos la
proporción de avance al girar del dominio. Con la perilla a fondo a un costado, la vista DEBE dar
el cuarto de vuelta en menos de un segundo: el giro es claro y rápido, y alcanza para doblar en
un pasillo y entrar a una puerta sólo con el joystick.

El giro DEBE seguir la inclinación de la perilla tal como está: sin la zona muerta del movimiento
(BR-PLY-083) y sin sumar el teclado ni el mando.

Con la perilla casi hacia adelante, dentro de la zona muerta angular del dominio, NO DEBE girar:
se camina derecho. Fuera de ella la velocidad DEBE crecer con el ángulo entre la perilla y
adelante, hasta la velocidad del giro al paso del dominio a 90 grados, y con la inclinación. Con
la perilla hacia atrás, más allá del ángulo de retroceso del dominio, NO DEBE girar: se retrocede
con la misma vista y con el paso de la perilla, sin cambiarlo.

Deslizar en la mitad derecha (BR-PLY-084) DEBE seguir girando la vista también mientras se camina,
y los dos giros DEBEN sumarse. Deslizar es lo que da la vista arriba y abajo, el giro en el lugar
con el jugador quieto y la vista al retroceder. Con teclado y mouse, y con el joystick de un mando,
la vista NO DEBE seguir al paso y el paso NO DEBE cambiar.

### BR-PLY-097 — El ícono de cada botón dice el objeto de la acción

El ícono de **Agarrar/Soltar** e **Interactuar** DEBE decir **el objeto** que la acción del botón
usa en ese momento, no el verbo: un mismo objeto DEBE tener un solo ícono en todas sus acciones.
De arriba abajo, vale lo primero que se cumple:

1. **Entregar:** una mano que entrega.
2. **Una herramienta que la acción usa.** El balde y la mopa DEBEN mostrar su ícono al agarrarlos,
   dejarlos, llenar, vaciar, mojar, meter y limpiar. La de la mano gana sobre la de la mira.
3. **Una persona en la mira:** un globo de diálogo, al hablar y mientras la conversación espera el
   gesto.
4. **Una puerta en la mira:** la puerta. Las de las heladeras, el portón y la compuerta del
   mostrador son puertas.
5. **El lector en la mira:** un lector de códigos de barras.
6. **El objeto de la acción:**

| Objeto | Ícono |
|---|---|
| caja de producto | una caja |
| producto suelto, lata y bidón de jabón | una botella |
| ticket, caja registradora, nota pegada, documento y cuaderno | un ticket |
| bolsa de basura, tacho y contenedor con su tapa | una bolsa |
| router, un aparato que se acciona | una mano |
| llave, palanca, colilla, computadora, tablero y lo demás | una mano |

El objeto de la acción es lo que se lleva al dejar, llenar, vaciar, mojar, meter y limpiar; el producto
al sacarlo de su caja y al meterlo; y lo que está en la mira al agarrar, abrir, cerrar, mirar y
verter. El clic izquierdo que usa algo fijo —un aparato como el router, el lector o la puerta de
salida— muestra lo mirado aunque haya algo en la mano. El que tira algo muestra lo que se tira, y
con la mano vacía, lo mirado.

El botón **Examinar** DEBE mostrar un ojo al examinar y una flecha de volver mientras se examina,
con cualquier objeto. El cambio de ícono NO DEBE cambiar el tamaño ni el lugar del botón.

### BR-PLY-099 — Los controles responden al toque y se funden

MIENTRAS un dedo aprieta un botón, el sistema DEBE mostrar un brillo que sobresale del borde del
botón, a la vista aunque el dedo lo tape, y DEBE hacer vibrar el dispositivo un instante donde el
navegador lo soporta. Donde no lo soporta NO DEBE hacer nada ni dar error. CUANDO el dedo se
levanta el brillo DEBE apagarse de a poco, no de golpe. Vale para los botones de acción, la salida
y el celular. Tocar la pausa pausa el juego y oculta todos los controles en el acto (BR-PLY-087),
sin brillo ni fundido. Con la persiana de la noche o las instrucciones del jefe a la vista también
se ocultan en el acto, sin fundido; al irse una u otras, todos los controles que se ofrecen, la
salida incluida, entran con el fundido desde la transparencia.

CUANDO un botón de acción, la salida, el joystick flotante o la indicación «DESLIZAR»
pasan de ofrecerse a no ofrecerse, o al revés, DEBEN fundirse en un tiempo corto en vez de
aparecer o desaparecer de golpe. Un control que se está yendo NO DEBE recibir toques. CUANDO uno
vuelve a ofrecerse a mitad del fundido DEBE volver desde la transparencia que tenía, sin
parpadear. La duración del fundido, la del brillo y la vibración son valores del dominio.

## Criterios de aceptación

### AC-PLY-001 — La diagonal no corre *(verifica BR-PLY-001)*

DADO una entrada de adelante y derecha a la vez CUANDO se calcula la velocidad ENTONCES su módulo
es la velocidad de caminata y no su raíz de dos.

### AC-PLY-002 — El adelante sigue a la vista *(verifica BR-PLY-002)*

DADO un giro de un cuarto de vuelta CUANDO se camina hacia adelante ENTONCES la dirección es la
que mira la vista, y la entrada nula da el vector cero.

### AC-PLY-003 — El vertical se clava *(verifica BR-PLY-003)*

DADO un giro hacia abajo enorme ENTONCES el ángulo vertical queda en `-1.4`; hacia arriba, en
`1.4`; y el horizontal da la vuelta sin crecer sin límite.

### AC-PLY-004 — Los dos bordes de la mira *(verifica BR-PLY-004)*

DADO un producto u otro objeto a 1,6 metros de los ojos sobre el piso, a cualquier altura, ENTONCES
se enfoca; a 1,7, no. DADO un objeto que no sea
un producto ni un hueco de reposición a 8 grados de desvío
ENTONCES se enfoca; a 9, no.

DADO un producto o un hueco de reposición a 3 grados de desvío ENTONCES se enfoca;
a 6 grados, no. Esta precisión NO DEBE reducir la tolerancia de los otros objetos.

### AC-PLY-005 — Gana el menor desvío *(verifica BR-PLY-004)*

DADO dos candidatos válidos, uno más cerca y otro con menos desvío ENTONCES se enfoca el de menos
desvío; con el mismo desvío, el más cercano.

### AC-PLY-006 — El foco no habla de más *(verifica BR-PLY-005)*

DADO el mismo objeto enfocado CUANDO se lo observa dos veces a distinta distancia ENTONCES la
segunda no avisa cambio; si cambia si es interactuable, sí avisa.

### AC-PLY-007 — Suspender apaga las tres cosas *(verifica BR-PLY-006)*

DADO el control suspendido CUANDO se gira, se camina y se observa ENTONCES la vista no se mueve,
la velocidad es cero, no hay objetivo enfocado y no se pide el cursor tomado.

### AC-PLY-008 — Una sola mano *(verifica BR-PLY-007)*

DADO un objeto en la mano CUANDO se intenta agarrar otro levantable ENTONCES se rechaza por manos
llenas y se sigue llevando el primero.

### AC-PLY-009 — El orden de los rechazos *(verifica BR-PLY-008)*

DADO las manos llenas CUANDO se intenta agarrar algo no levantable ENTONCES el motivo es «no es
levantable» y no «manos llenas».

### AC-PLY-010 — Soltar al aire no anuncia *(verifica BR-PLY-009)*

DADO las manos vacías CUANDO se suelta ENTONCES no se devuelve ningún objeto.

### AC-PLY-011 — Las tres distancias están ordenadas *(verifica BR-PLY-010)*

DADO las distancias de examinar, llevar y soltar ENTONCES crecen en ese orden y todas son
menores al alcance de la mira.

### AC-PLY-012 — La hoja llega al tope y no se pasa *(verifica BR-PLY-011)*

DADO una puerta recién abierta CUANDO se la hace avanzar muchos segundos ENTONCES el ángulo es
exactamente un cuarto de vuelta; y apenas alternada, ya está abierta con el ángulo en cero.

### AC-PLY-013 — La puerta cierra hasta cero *(verifica BR-PLY-011)*

DADO una puerta abierta del todo CUANDO se la cierra y avanza ENTONCES el ángulo llega a `0.0` y
no baja.

### AC-PLY-014 — El uso declarado y los demás *(verifica BR-PLY-012)*

DADO la mopa sobre una mancha ENTONCES el efecto es limpiar; el balde sobre el lavatorio, llenar;
cualquiera de los tres jabones sobre el balde, teñir; la mopa sobre el balde, meter con el primario
y mojar con el secundario; el balde sobre el inodoro, vaciar; la mopa sobre el inodoro, enjuagar; y
el ticket sobre el inodoro, desechar. SI el balde está vacío, ENTONCES mojar se rechaza. Con
cualquier par no declarado —uno de ésos al revés, u otro objeto— o con las manos vacías, no hay
efecto.

### AC-PLY-015 — Lo soltado se duerme *(verifica BR-PLY-013)*

DADO los productos del estante apoyados en el piso CUANDO pasan 8 segundos de física ENTONCES
todos están dormidos, y ninguno pasa de 0,02 rad/s después del segundo 2.

### AC-PLY-016 — El delgado no atraviesa *(verifica BR-PLY-014)*

DADO el producto más delgado soltado desde 1,5 metros ENTONCES su altura mínima no baja del plano
del piso menos 5 centímetros.

### AC-PLY-017 — Adentro de un mueble no hay lugar *(verifica BR-PLY-015)*

DADO una caja puesta entera adentro del mostrador, apoyada en el piso CUANDO el juego pregunta si
la caja entra ahí ENTONCES contesta que no: el mueble ocupa ese lugar.

### AC-PLY-018 — La caja soltada pegada no entra al empujarla *(verifica BR-PLY-015)*

DADO una caja soltada pegada al mostrador CUANDO el jugador camina contra ella hasta quedar
bloqueado, y sigue caminando ENTONCES la caja no se superpone con el mostrador y la mira la puede
enfocar.

### AC-PLY-019 — La unidad no entra en una pared *(verifica BR-PLY-015)*

DADO una unidad de producto en la mano CUANDO se la suelta contra una pared, en cualquiera de
tres giros y cuatro alturas de la mira ENTONCES no se superpone con la pared y la mira la puede
enfocar.

### AC-PLY-020 — La unidad no entra en el mostrador *(verifica BR-PLY-015)*

DADO una unidad de producto en la mano CUANDO se la suelta contra el mostrador, en cualquiera de
tres giros y cuatro alturas de la mira ENTONCES no se superpone con el mostrador y la mira la
puede enfocar.

### AC-PLY-021 — La caja se sigue apoyando en un estante del depósito *(verifica BR-PLY-015)*

DADO una caja en la mano CUANDO se la suelta mirando un estante del depósito ENTONCES queda
apoyada en el estante.

### AC-PLY-022 — La caja se sigue apoyando arriba del mostrador *(verifica BR-PLY-015)*

DADO una caja en la mano CUANDO se la suelta mirando la tapa del mostrador ENTONCES queda
apoyada arriba del mostrador.

### AC-PLY-023 — La caja se sigue apilando *(verifica BR-PLY-015)*

DADO una caja apoyada en el piso CUANDO se suelta otra mirando su tapa ENTONCES la segunda queda
apoyada encima de la primera.

### AC-PLY-024 — La unidad soltada contra una heladera no queda adentro *(verifica BR-PLY-015)*

DADO una unidad de producto en la mano y una heladera con la puerta abierta CUANDO se la suelta
con la mira sobre un estante de su interior y pasa un segundo de física ENTONCES la unidad queda
afuera del volumen de la heladera, no se superpone con sus paneles y la mira la puede enfocar.

### AC-PLY-025 — El empujón que terminó adentro se deshace *(verifica BR-PLY-016)*

DADO una caja empujada que al terminar la racha de empujones queda superpuesta con un sólido
fijo, y con el lugar del inicio de la racha libre CUANDO pasa el primer paso de física sin
empujón ENTONCES la caja vuelve al lugar del inicio de la racha.

### AC-PLY-026 — Lo soltado adentro va al piso al lado del jugador *(verifica BR-PLY-016)*

DADO un objeto que al soltarlo queda superpuesto con un sólido fijo CUANDO pasa un paso de
física ENTONCES queda apoyado en el piso al lado del jugador, sin superponerse con nada fijo.

### AC-PLY-027 — Encima de lo que ocupa el origen *(verifica BR-PLY-016)*

DADO una caja adentro de un sólido, sin lugar libre para deshacer ni alrededor, y con otra caja
en su lugar de origen CUANDO se la rescata ENTONCES queda apoyada encima de esa caja. DADO un
objeto en el mismo caso, con otro objeto en su origen CUANDO se lo rescata ENTONCES queda
encima si ese otro admite otro encima, y no queda encima si no lo admite.

### AC-PLY-028 — El origen es el último recurso *(verifica BR-PLY-016)*

DADO un objeto adentro de un sólido, sin lugar libre para deshacer ni alrededor, y con su lugar
de origen libre CUANDO se lo rescata ENTONCES queda en su lugar de origen.

### AC-PLY-029 — El rescate nunca devuelve a la mano *(verifica BR-PLY-016)*

DADO un objeto adentro de un sólido y ningún candidato libre CUANDO se lo revisa ENTONCES queda
donde está, la mano sigue como estaba, y el rescate queda registrado sin lugar.

### AC-PLY-030 — La unidad arrastrada al abrir *(verifica BR-PLY-017)*

DADO una unidad de producto dormida en el recorrido de la hoja CUANDO se abre la puerta y la hoja
queda quieta ENTONCES la unidad no se superpone con la hoja, se movió en el sentido del giro y se
despertó en algún paso.

### AC-PLY-031 — La unidad arrastrada al cerrar *(verifica BR-PLY-017)*

DADO una unidad de producto dormida en el recorrido de la hoja abierta CUANDO se cierra la puerta
y la hoja queda quieta ENTONCES la unidad no se superpone con la hoja y se movió en el sentido
del giro.

### AC-PLY-032 — Al quedar quieta, nada adentro de la hoja *(verifica BR-PLY-017)*

DADO un objeto que quedó adentro de la hoja al terminar un giro CUANDO la hoja queda quieta
ENTONCES el objeto termina fuera de ella, sin superponerse con ningún sólido fijo.

### AC-PLY-033 — Queda donde se mira *(verifica BR-PLY-018)*

DADO algo en la mano y la mira sobre el piso libre, sobre la tapa de una caja contenedora o sobre
la tapa de una unidad de producto que admite otro encima, a menos del alcance CUANDO se suelta
ENTONCES su base queda sobre el punto que la mira toca, sin encimarse con nada. DADO una unidad de
Marolini apoyada en el piso libre del depósito y otra en la mano CUANDO se suelta mirando la tapa
de la primera ENTONCES la segunda queda encima y, pasados 8 segundos de física, sigue encima y
dormida.

### AC-PLY-034 — Qué superficie admite *(verifica BR-PLY-018)*

DADO una superficie con la inclinación justo debajo del corte de horizontal ENTONCES no admite;
con el corte exacto sobre el piso y los muebles del mundo fijo, sobre una caja contenedora o sobre
una unidad que admite, sí; sobre el contenedor, cuerpo o tapa (BR-CLN-040) y sobre la mopa, no.
Admiten otro encima exactamente las cajas contenedoras y las unidades de producto de caja, cajita
y lata; ningún otro objeto del almacén lo admite. La cara de una lata acostada cuya normal queda
por debajo del corte no admite.

### AC-PLY-035 — Sin superficie que valga, se suelta como siempre *(verifica BR-PLY-018)*

DADO la mira sobre una pared, sobre nada al alcance, sobre un punto donde lo soltado quedaría
encimado con algo o adentro de un mueble, o sobre la tapa de una bolsa, del balde, de un bidón,
de la mopa o de una unidad de envoltorio plástico CUANDO se suelta ENTONCES lo soltado sale del
mismo punto que sin mira.

### AC-PLY-036 — La puerta abierta anoche arranca cerrada *(verifica BR-PLY-019)*

DADO una puerta abierta del todo al cerrar la noche CUANDO se abre la jornada siguiente ENTONCES
la puerta está cerrada, su ángulo es `0.0` y la hoja está en su lugar de cerrada, en el mismo
paso.

### AC-PLY-037 — La puerta a medio giro también *(verifica BR-PLY-019)*

DADO una puerta a medio giro al cerrar la noche CUANDO se abre la jornada siguiente ENTONCES la
puerta está cerrada, su ángulo es `0.0` y la hoja está en su lugar de cerrada, en el mismo paso.

### AC-PLY-038 — La trabada no se abre *(verifica BR-PLY-020)*

DADO una puerta trabada CUANDO se la alterna diez veces ENTONCES las diez contesta que está
trabada, sigue cerrada y, después de avanzar 10 segundos, su ángulo es `0.0`.

### AC-PLY-039 — La que no está trabada alterna *(verifica BR-PLY-011, BR-PLY-020)*

DADO una puerta nueva ENTONCES no está trabada. CUANDO se la alterna ENTONCES contesta que no
está trabada y queda abierta.

### AC-PLY-040 — Qué puertas están trabadas *(verifica BR-PLY-020)*

DADO el almacén armado en cualquier jornada ENTONCES la entrada, el portón del depósito y la
oficina del jefe están trabadas y contestan al primario. DADO la jornada 1 abierta ENTONCES la
puerta que lleva al depósito no está trabada y alterna. DADO la jornada 1 abierta ENTONCES la
puerta del cuartito está trabada, contesta al primario y la hoja no gira. DADO la jornada 2
abierta ENTONCES no está trabada y alterna. DADO el cierre de la 1 CUANDO se sigue a la 2
ENTONCES se destraba; DADO una partida guardada en la 1 con la puerta abierta la noche anterior
CUANDO se retoma ENTONCES abre cerrada y trabada, sin girar ni avisar. La puerta del baño y la de
«Solo empleados» no están trabadas en ninguna jornada: abren y alternan también en la 1 y la 2.

### AC-PLY-041 — Un aviso por gesto *(verifica BR-PLY-020)*

DADO una puerta interior cerrada CUANDO se la acciona dos veces seguidas, con la hoja todavía
girando, ENTONCES avisa una vez que se abrió y después una vez que se cerró. DADO una puerta
trabada CUANDO se acciona diez veces con el primario ENTONCES avisa diez veces que está trabada, el portón con su
propio aviso, y la hoja no gira. DADO la apertura de una jornada ENTONCES ninguna puerta avisa.

### AC-PLY-042 — Rescatar no mueve la mercadería *(verifica BR-PLY-016)*

DADO una caja del depósito o una unidad fuera de la góndola, superpuesta con un sólido fijo
CUANDO se la rescata ENTONCES lo repuesto en la góndola y lo que queda por sacar de cada caja
siguen iguales.

### AC-PLY-043 — Rescatar una bolsa no la cuenta ni la descuenta *(verifica BR-PLY-016)*

DADO una bolsa tirada y otra no tirada superpuesta con un sólido fijo CUANDO se rescatan
ENTONCES la tirada no se mueve ni aparece, la otra se recupera fuera del sólido y la cantidad
de bolsas depositadas no cambia.

### AC-PLY-044 — La jornada arranca en la entrada *(verifica BR-PLY-021)*

DADO un jugador en cualquier lugar, mirando a cualquier lado y en movimiento CUANDO abre una
jornada ENTONCES queda en el punto de arranque, con el yaw del arranque, la vista horizontal y la
velocidad en cero.

### AC-PLY-045 — Los huecos vacíos no muestran envases sin foco *(verifica BR-PLY-022)*

DADO una unidad de Actroncito en la mano, con dos casilleros de Actroncito vacíos y otro producto
con casilleros vacíos, todos al alcance de la mira y ninguno enfocado, ENTONCES ninguno dibuja
un envase ni un contorno. La mira puede enfocar los dos de Actroncito y ninguno del otro producto
ni ninguno ocupado. DADO las manos vacías, una caja o cualquier otro objeto en la mano ENTONCES
la mira no enfoca ningún casillero vacío.

### AC-PLY-047 — La vista previa aparece sólo en el hueco enfocado *(verifica BR-PLY-023)*

DADO una unidad en la mano y dos de sus casilleros vacíos CUANDO la mira enfoca uno ENTONCES ése
muestra la textura del producto en blanco y negro al 75% de opacidad; el otro no dibuja ningún
envase ni contorno. CUANDO la mira pasa al otro ENTONCES la vista previa aparece sólo en el otro.
CUANDO la mira deja de enfocarlos ENTONCES ninguno dibuja envases ni contornos.

### AC-PLY-048 — El clic coloca en el casillero apuntado *(verifica BR-PLY-023)*

DADO una unidad en la mano y la mira sobre uno de sus casilleros vacíos, que no es el primero
CUANDO se hace clic ENTONCES la unidad queda en ese casillero y en ningún otro, y la mano queda
vacía. CUANDO se hace clic otra vez sobre el mismo casillero ENTONCES la góndola no tiene una
unidad más: con la mano vacía, el clic agarra la que acaba de colocar.

### AC-PLY-049 — Con las manos vacías se agarra de la fila de adelante *(verifica BR-PLY-024)*

DADO las manos vacías y la mira sobre una unidad del medio de la fila de adelante CUANDO se hace
clic ENTONCES esa unidad pasa a la mano, su casillero queda vacío y las de al lado siguen donde
estaban. DADO las manos vacías CUANDO la mira enfoca una unidad colocada ENTONCES esa unidad lleva
el contorno del foco sobre su propio aspecto, se dibuja una sola vez y ninguna otra cambia. DADO
cualquier cosa en la mano ENTONCES la mira no enfoca ninguna unidad colocada, y el
clic no la agarra.

### AC-PLY-050 — El balde en la mano permanece vertical *(verifica BR-PLY-025)*

DADO el balde en la mano CUANDO el jugador mira arriba o abajo ENTONCES su eje permanece
vertical respecto del piso, con medio grado de tolerancia, y conserva el punto de carga.
CUANDO gira horizontalmente ENTONCES el balde acompaña ese giro. DADO el balde apoyado
CUANDO se lo vuelve a agarrar ENTONCES vuelve a ese mismo agarre.


### AC-PLY-051 — El balde se apoya derecho donde se mira *(verifica BR-PLY-018)*

DADO el balde en la mano, la vista 40 grados hacia abajo y la mira sobre el piso libre, la tapa
de una caja contenedora o de una unidad que admite otro encima, un estante del depósito o el
mostrador, a menos del alcance CUANDO se
lo suelta ENTONCES su eje queda a menos de 1 grado de la vertical, su base sobre el punto que la
mira toca, sin encimarse con nada, y la mano vacía. CUANDO pasan dos segundos de física ENTONCES
sigue derecho y a menos de 1 centímetro de donde quedó. DADO el balde con agua ENTONCES después
de apoyarlo el agua se sigue viendo, del mismo color.

### AC-PLY-052 — Si justo ahí no entra, cerca y sobre el mismo apoyo *(verifica BR-PLY-018)*

DADO la mira sobre un apoyo que admite, pegada a algo que no deja entrar el balde en ese punto, y
con lugar libre sobre el mismo apoyo a menos de un ancho de balde CUANDO se lo suelta ENTONCES
queda derecho en ese lugar, a la altura de ese apoyo. DADO además otro apoyo libre más cerca del
punto, a otra altura, ENTONCES no queda en ése.

### AC-PLY-053 — Sin superficie que valga, derecho al lado del jugador *(verifica BR-PLY-018)*

DADO el balde en la mano y la mira sobre una pared, sobre nada al alcance, sobre la mopa o sobre
una superficie con la inclinación justo debajo del corte de horizontal CUANDO se lo suelta
ENTONCES queda derecho en el piso al lado del jugador, sin encimarse con nada, y la mano vacía.
DADO la vista 40 grados hacia abajo a medio metro de una pared CUANDO se lo suelta ENTONCES queda
derecho y, al pasar dos segundos de física, a menos de 1 centímetro de donde quedó. DADO el
jugador en un hueco del tamaño de su cuerpo, sin lugar libre al lado, CUANDO se lo suelta
ENTONCES el balde no vuelve a la mano: la mano queda vacía y el balde, derecho.

### AC-PLY-054 — La puerta abre con cualquier mano y la conserva *(verifica BR-PLY-026, BR-PLY-011)*

DADO una puerta interior cerrada y, por turno, las manos vacías, una unidad, una caja, la
mopa, el balde, un jabón y una bolsa en la mano CUANDO se acciona ENTONCES queda abierta, avisa
una vez que se abrió y la mano lleva lo mismo que antes. CUANDO se acciona otra vez ENTONCES
queda cerrada y avisa una vez que se cerró, aunque la hoja todavía esté girando.

### AC-PLY-055 — Agarrar abre lo fijo sin soltar *(verifica BR-PLY-026)*

DADO una puerta interior o la computadora cerradas, con mano vacía y luego con una unidad,
CUANDO se hace el gesto de agarrar ENTONCES se abren y se conserva la mano. DADO la computadora
cerrada CUANDO se usa ENTONCES sigue cerrada. DADO el hueco vacío de atención CUANDO se hace
izquierdo ENTONCES no se abre ninguna interfaz de atención.

### AC-PLY-056 — El panel abre y cierra sin cambiar la mano *(verifica BR-PLY-026, BR-PLY-006)*

DADO la computadora cerrada y cualquier cosa en la mano CUANDO se hace el gesto de agarrar
ENTONCES se abre, el jugador queda suspendido y la mano lleva lo mismo. CUANDO se usa ENTONCES
se cierra, se reanuda y la mano sigue igual. DADO el control suspendido por otra pantalla
ENTONCES ningún gesto abre lo fijo.

### AC-PLY-057 — Lo fijo gana y sólo el primario avisa trabada *(verifica BR-PLY-026, BR-PLY-012, BR-PLY-020)*

DADO entrada, portón y oficina trabados, y la mopa sostenida CUANDO se pulsa diez veces el
primario sobre cada uno ENTONCES cada puerta emite diez avisos de trabada, el portón con su
aviso propio, sin giro, limpieza, reposición ni soltado. CUANDO se pulsa el secundario
ENTONCES hay cero avisos adicionales y la mano conserva la mopa. DADO una puerta interior
CUANDO se hace el secundario ENTONCES no gira ni usa la mopa.

### AC-PLY-058 — La perspectiva encuadra ambos planos *(verifica BR-PLY-027)*

DADO un marco de 1,40 × 1,36 metros, profundidad 0,18 metros y campo vertical 75 grados
CUANDO se encuadra en 16:9, 16:10 y 4:3 ENTONCES la distancia es 0,886193 metros y la elevación
respecto del centro es 0,069059 metros, con 0,00001 metros de tolerancia. DADO un marco plano
de 3 × 1 metros y campo vertical 90 grados ENTONCES la distancia es 1,125 metros en 4:3 y
2 metros en 3:4. DADO uno de 2 × 4 metros, profundidad 1 metro y campo vertical 90 grados
ENTONCES en aspecto 2 la distancia es 2 metros y la elevación 0,5 metros; en aspecto 1:4 son
4,5 metros y 2/9 metros. DADO cualquiera de los datos inválidos de BR-PLY-027 ENTONCES la
distancia es 0 y la vista conserva su pose.

DADO la ventanilla abierta en 16:9 y 4:3 CUANDO pasan varios cuadros ENTONCES sus cuatro
bordes visibles están dentro de la pantalla con medio píxel de tolerancia, y al menos un eje
ocupa sus dos bordes. DADO un cambio de aspecto mientras está abierta ENTONCES conserva esa
vista y usa el aspecto nuevo en la siguiente apertura.

### AC-PLY-059 — El marco visible tiene el recorrido libre *(verifica BR-PLY-027)*

DADO el marco visible de la ventanilla CUANDO se observan sus bordes superiores e inferiores
desde la vista asomada ENTONCES ninguna malla de la cáscara o del antepecho corta el recorrido
antes de llegar a esos puntos, con 2 milímetros de tolerancia. DADO el hueco físico CUANDO se
cruza el muro 2 centímetros por dentro de cada borde ENTONCES el recorrido está libre; 2 centímetros por fuera, está tapado.

### AC-PLY-060 — Salir recupera el reposo y la orientación efectiva *(verifica BR-PLY-027)*

DADO el dibujo de la mirada ya alcanzado CUANDO se abre y cierra ENTONCES la vista recupera
exactamente la pose global anterior, con 0,00001 metros de tolerancia, y los ángulos
efectivos no cambiaron. DADO un giro dibujado pendiente ENTONCES el encuadre permanece estable
y, al cerrar y pasar más cuadros, la vista conserva su posición de reposo y sigue la
orientación efectiva del control, sin volver a los ángulos dibujados atrasados.

DADO dos aperturas sin cerrar CUANDO se cierra ENTONCES se vuelve al reposo de la primera.
DADO el cierre del turno mientras está abierta ENTONCES se devuelve esa vista y desaparece
el panel. DADO ningún asomarse previo ENTONCES cerrar no mueve la vista.

### AC-PLY-061 — Asomado, la mano no suelta *(verifica BR-PLY-028)*

DADO una unidad en la mano y la computadora o la ventanilla abiertas CUANDO se hace el gesto
de agarrar ENTONCES se conserva la misma unidad y su padre; al cerrar se la sigue llevando.

### AC-PLY-062 — Suspendido y vacío no agarra *(verifica BR-PLY-028)*

DADO las manos vacías, un levantable enfocado y el control suspendido por la computadora o
la ventanilla CUANDO se hace el gesto de agarrar ENTONCES las manos siguen vacías y el objeto
permanece donde estaba.

### AC-PLY-063 — Cada hoja abre su lectura y cierra con el derecho *(verifica BR-PLY-029, BR-PLY-006)*

DADO cada una de las seis notas pegadas enfocadas, CUANDO se hace clic izquierdo ENTONCES
aparece su contenido propio y se suspenden caminata, mirada y foco. Un clic izquierdo no la
cierra. CUANDO se hace clic derecho ENTONCES la lectura se cierra y el control vuelve.

### AC-PLY-064 — La lectura conserva lo llevado *(verifica BR-PLY-029, BR-PLY-026)*

DADO una unidad, caja, mopa, balde, jabón o bolsa en la mano, CUANDO se abre, lee y cierra una
nota ENTONCES se conserva el mismo objeto en su lugar en la mano. El clic NO pide usarlo.

### AC-PLY-065 — La nota no toma el derecho ni E para abrir *(verifica BR-PLY-029, BR-PLY-028)*

DADO una nota cerrada y la mano vacía, CUANDO se hace clic derecho o E ENTONCES la lectura
permanece cerrada. DADO algo en la mano ENTONCES el izquierdo abre la lectura sin soltarlo.
DADO la lectura abierta ENTONCES el izquierdo no agarra ni suelta y E no examina.

### AC-PLY-066 — Una pantalla no abre otra nota encima *(verifica BR-PLY-029)*

DADO la computadora, ventanilla o examen abiertos, CUANDO se pide leer una nota ENTONCES no
se abre. DADO una nota abierta, CUANDO se enfoca otra ENTONCES el contenido actual no cambia
hasta cerrar la primera.

### AC-PLY-067 — Reloj, pausa y cierre conservan su orden *(verifica BR-PLY-029)*

DADO una nota abierta, CUANDO pasan cuadros ENTONCES el tiempo del turno disminuye. CUANDO se
pausa ENTONCES la pausa visible se dibuja por encima de la nota; al reanudar, la nota sigue
abierta y el control suspendido. CUANDO termina el turno ENTONCES la nota se cierra y el
control queda suspendido. En las jornadas 1 y 2 baja la persiana y, al terminar de bajar, siguen
las instrucciones de la jornada siguiente, sin celular ni devolución. Desde la jornada 3 queda
sólo la devolución.

### AC-PLY-068 — Ordenado comparte el texto exacto *(verifica BR-PLY-030)*

DADO la nota de ordenado, ENTONCES su hoja y su lectura comparten «MANTENER EL LOCAL ORDENADO»
y las viñetas «No dejar productos tirados.», «Dejar las cajas en el depósito.» y
«Dejar los elementos de limpieza en el cuartito.», exactamente.

### AC-PLY-069 — Las obligatorias dan los renglones de tareas *(verifica BR-PLY-030)*

DADO las obligatorias declaradas, ENTONCES «TAREAS A REALIZAR» las enumera en el orden de la
regla. DADO limpieza y tirar la basura, ENTONCES da «1. Limpieza» y «2. Tirar la basura».
DADO cero, ENTONCES conserva el título y cero renglones. Cada tipo declarado tiene nombre,
y los títulos y renglones son iguales en la hoja y su lectura, con o sin tachado.

### AC-PLY-070 — El cuartito y el baño comparten la imagen artística completa *(verifica BR-PLY-030)*

DADO cada hoja de imagen —jabones y manchas e instrucciones de limpieza, en el cuartito, y las
dos de no tirar papel, en el baño—, ENTONCES su lectura amplía la misma imagen frontal
original completa y no agrega renglones. Las dos de no tirar papel abren la misma imagen.

### AC-PLY-071 — Las notas del corcho, del cuartito y del baño se pueden leer *(verifica BR-PLY-030, BR-PLY-004)*

DADO cada una de las seis notas funcionales, ENTONCES tiene foco y contorno sobre su propia
hoja desde un lugar transitable al alcance. Las dos de limpieza están en una pared del
cuartito y se leen desde adentro. Hay una hoja de no tirar papel arriba de cada inodoro. El corcho presenta dos hojas: tareas a realizar y mantener el local ordenado. No
aparecen papeles vacíos ni una hoja por tarea. Las imágenes originales del cuartito y del baño se conservan
al agregar lectura.

### AC-PLY-072 — La caja abre con cada mano y la conserva *(verifica BR-PLY-031, BR-PLY-026, BR-PLY-006, BR-PLY-028)*

DADO la caja cerrada y, por turno, manos vacías, unidad, caja, mopa, balde, jabón, bolsa y
ticket, CUANDO se hace clic izquierdo ENTONCES abre el programa y suspende el control sin
cambiar lo sostenido ni su padre o pose. Un clic izquierdo, adentro o afuera del panel, no
cierra. CUANDO se hace clic derecho ENTONCES cierra y la mano sigue igual. El derecho y E con mano vacía no abren; abierto,
el izquierdo y E no agarran ni examinan.
DADO otra pantalla o examen abiertos ENTONCES no abre el programa encima.

### AC-PLY-073 — El lector lee sólo el primario y conserva la mano *(verifica BR-PLY-032, BR-PLY-012)*

DADO una unidad sostenida y el programa cerrado CUANDO se hace el primario sobre el lector
ENTONCES se anota su producto y sigue sostenida; abrir el programa muestra la lectura.
DADO el lector lleno CUANDO se repite ENTONCES se rechaza sin soltar ni agregar renglones.
DADO un objeto que no es unidad ENTONCES conserva el rechazo y la mano; con mano vacía,
no pide lectura ni rechazo. El secundario no lee con ninguna mano; E con mano vacía no lee
ni abre el programa. En modo manual, el hueco del lector no recibe lecturas.

### AC-PLY-074 — Reloj, pausa y cierre del programa *(verifica BR-PLY-031)*

DADO el programa abierto, CUANDO pasan cuadros ENTONCES el tiempo disminuye; al pausar,
la pausa visible tiene una capa superior al programa. Al reanudar sigue abierto y el control
suspendido. Al terminar el turno el programa se cierra y el control queda suspendido. En las
jornadas 1 y 2 baja la persiana y, al terminar de bajar, siguen las instrucciones de la jornada
siguiente, sin celular ni devolución. Desde la jornada 3 queda sólo la devolución.

### AC-PLY-075 — El papel se lleva y examina *(verifica BR-PLY-033)*

DADO un ticket impreso enfocado, CUANDO se agarra ENTONCES pasa a la mano; al examinar dice
«Ticket», sin perder sus productos. CUANDO se termina el examen y se suelta ENTONCES la mano
queda vacía y el mismo papel vuelve al mundo. Su sonoridad es papel.

### AC-PLY-076 — Ranura real y segunda impresión *(verifica BR-PLY-033, BR-PLY-004)*

DADO la caja con productos cargados, CUANDO se imprime ENTONCES se cierra el programa y
el ticket sale animado de la ranura. Al terminar se puede enfocar y agarrar desde piso
transitable, sin atravesar sólidos. Caja, lector y papel tienen foco y contorno.
CUANDO se imprime otra vez ENTONCES el primero cae
y el segundo queda en la ranura. DADO el papel agarrado mientras sale CUANDO pasa el tiempo de
la salida ENTONCES sigue en el mismo lugar de la mano. DADO el primero en la mano ENTONCES otra
impresión conserva ese papel congelado en su lugar en la mano.

### AC-PLY-077 — La jornada limpia incluso el papel examinado *(verifica BR-PLY-033)*

DADO un ticket examinado en la mano y otro suelto, CUANDO abre la jornada siguiente ENTONCES
termina el examen, las manos quedan vacías y ambos papeles dejan de existir.

### AC-PLY-105 — Los renglones salen de lo que se anotó *(verifica BR-PLY-033)*

DADO un ticket con un Marolini, una Pura-Cola y otro Marolini, en ese orden, CUANDO se lee lo
escrito ENTONCES hay exactamente dos renglones: el de Marolini con cantidad 2 y el precio de
lista sumado de sus dos unidades, y el de Pura-Cola con cantidad 1 y su precio de lista. El
Marolini va primero. El total es la suma de los tres precios de lista. DADO un ticket con un
solo producto ENTONCES hay un renglón y el total es su precio. DADO un ticket con tres
productos distintos ENTONCES hay tres renglones. Todos los precios llevan punto de miles y
terminan con «$».

### AC-PLY-106 — Todo renglón cabe en el papel *(verifica BR-PLY-033)*

DADO un ticket de tres Feel Ricky Fort, el nombre más largo del catálogo, CUANDO se lee lo
escrito ENTONCES su renglón dice cantidad 3 y el precio de las tres unidades, y entra en el
ancho del papel con el precio alineado a la derecha igual que el de un renglón corto.
DADO un ticket impreso con el programa en modo manual ENTONCES lo escrito se ve igual que el de
uno impreso con el lector, con los mismos productos.

### AC-PLY-107 — Número, jornada y hora de cada ticket *(verifica BR-PLY-033)*

DADO una partida en la que se imprimen varios tickets CUANDO se lee el número de cada uno
ENTONCES tiene cuatro cifras y ningún par repite número. DADO un ticket impreso en la jornada
4 con 60 segundos de la noche transcurridos ENTONCES dice la jornada 4 y la hora que el marcador
da en ese instante, y no cambia cuando la noche avanza.

### AC-PLY-108 — Dos papeles distintos se ven distintos *(verifica BR-PLY-033, BR-PLY-004)*

DADO un ticket con un Marolini y, impreso después, otro con una Pura-Cola CUANDO se ven a la
vez ENTONCES cada papel muestra sus propios productos, y el primero conserva lo suyo después de
la segunda impresión. Los dos están en el mundo, sin perder su tamaño ni su colisión.

### AC-PLY-109 — Más grande en la mano y todavía más al examinar *(verifica BR-PLY-033)*

DADO un ticket en el mundo CUANDO se agarra ENTONCES su papel y su colisión miden 1,4 veces lo
que medían, y CUANDO se lo suelta o se lo apoya ENTONCES vuelven a su tamaño del mundo. DADO el
ticket en la mano CUANDO se lo examina ENTONCES mide más que en la mano, y en 1920 × 1080 el
alto de cada renglón alcanza para leerlo. CUANDO se examina un ticket ENTONCES el subtítulo es
el mismo de antes del cambio.

### AC-PLY-078 — El primario desecha sólo el ticket propio *(verifica BR-PLY-012, BR-PLY-004, BR-PLY-006, BR-PLY-010)*

DADO un ticket propio sostenido y cada inodoro enfocable desde piso transitable al alcance
CUANDO se pulsa primario ENTONCES desaparece el ticket y la mano queda vacía, con un solo
descarte y sin soltado adicional. DADO el mismo papel CUANDO se hace secundario ENTONCES
sigue sostenido y hay cero descartes. Un ticket ajeno o ya descartado no se descarta otra
vez. Un objeto distinto de ticket no se desecha como papel; conserva su uso declarado.
DADO el control suspendido CUANDO se pulsan ambos gestos ENTONCES no hay descarte.

### AC-PLY-079 — Entrega, rechazo y bloqueo *(verifica BR-PLY-034, BR-PLY-028, BR-PLY-027)*

DADO un producto sostenido y el comprador hablando CUANDO se hace izquierdo ENTONCES avanza
una entrada y conserva cuerpo y mano; derecho no cierra y Esc abre pausa. DADO la inicial
terminada y ninguna conversación activa CUANDO se acepta el producto ENTONCES la mano queda
vacía y el puesto retiene ese cuerpo. Al rechazar, cuerpo y mano no cambian y empieza su diálogo.
DADO un diálogo activo CUANDO se pulsa fuera del comprador ENTONCES no se agarra ni suelta.
CUANDO vence ENTONCES se cierra el diálogo y se devuelve automáticamente la vista, sin derecho.

### AC-PLY-080 — La nota cambia con la particular *(verifica BR-PLY-030)*

DADO la jornada 3 CUANDO se lee su nota de tareas ENTONCES enumera, en orden, «Atención al
cliente», «Registro de productos vendidos», «Limpieza», «Reposición» y «Ordenar cajas en el
depósito». CUANDO se sigue a la jornada 4 sin recargar el local ENTONCES el quinto renglón dice
«Tirar la basura». DADO la jornada 5 ENTONCES sólo están los cuatro primeros. En los tres casos,
la hoja visible y su lectura tienen los mismos renglones.

### AC-PLY-081 — El celular conserva la mano y suspende el cuerpo *(verifica BR-PLY-006)*

DADO una unidad en la mano y un objetivo enfocado CUANDO se abre el celular ENTONCES se pierde
el foco y no se puede caminar, girar la vista, enfocar, agarrar ni soltar; el cursor queda libre.
CUANDO se lo cierra ENTONCES vuelven esos controles y la misma unidad sigue en la mano. Los clics
de lectura y de foto mientras está abierto no cambian lo sostenido.

### AC-PLY-082 — Lavatorio y caja muestran el gesto exacto *(verifica BR-PLY-035, BR-PLY-036)*

DADO los controles de fábrica, mano vacía y lavatorio enfocado CUANDO se consulta la referencia
ENTONCES muestra sólo «[E] Examinar». DADO el balde sostenido ENTONCES muestra exactamente
«[E] Examinar (mano)» y «[Click Izq] Llenar». DADO una caja apoyada con una unidad y mano vacía
ENTONCES muestra «[E] Examinar», «[Click Izq] Agarrar» y «[Click Der] Sacar producto».

### AC-PLY-083 — Sacar y meter usan gestos distintos *(verifica BR-PLY-035, BR-PLY-036)*

DADO una caja apoyada con una unidad y mano vacía CUANDO se consulta ENTONCES ofrece
Examinar, Agarrar por primario y Sacar producto por secundario; con cero, sólo las dos primeras.
DADO una unidad coincidente sostenida y capacidad para recibirla ENTONCES ofrece exactamente
«[E] Examinar (mano)» y «[Click Izq] Meter producto». Con la caja llena, no ofrece Meter producto
ni Dejar: el intento coincidente conserva la mano. Con otra caja o unidad de producto ajeno,
ofrece Examinar (mano) y Dejar. Ninguna consulta cambia unidades ni mano.

### AC-PLY-084 — El verbo no predice el éxito *(verifica BR-PLY-036, BR-PLY-035)*

DADO, por turno, mopa seca o de jabón incorrecto sobre mancha, balde lleno sobre lavatorio,
balde vacío sobre inodoro, jabón sobre balde vacío o teñido y mopa sobre balde con agua CUANDO
se consulta ENTONCES ofrece Llenar y Vaciar por primario, según el par; Vertir por secundario, con
Dejar por primario; y la mopa sobre balde con agua ofrece Meter por primario y Mojar por secundario.
La mopa sobre mancha ofrece Limpiar por secundario y ninguna línea primaria. DADO mopa sobre balde
vacío ENTONCES ofrece Meter por primario y no ofrece Mojar ni Dejar. Ninguno de esos casos muta.
DADO mopa sobre inodoro ENTONCES ofrece Mojar por primario. DADO lector lleno y
unidad sostenida ENTONCES conserva Interactuar por primario, no por secundario. DADO una
puerta cerrada o trabada ENTONCES ofrece Abrir, salvo la entrada principal de BR-PLY-041;
abierta, Cerrar; nota, Mirar. Mano vacía ante
lector, inodoro, lavatorio o balde no ofrece esos usos; el lector ausente tampoco.

### AC-PLY-085 — Consultar el tacho no le saca la bolsa *(verifica BR-PLY-036, BR-PLY-035)*

DADO jornada 4, mano vacía y tacho con bolsa CUANDO se consulta ENTONCES ofrece
«[E] Examinar» y «[Click Izq] Interactuar», sin línea secundaria ni cambio de bolsa o mano.
DADO tacho sin bolsa u objeto sostenido ENTONCES no ofrece extracción.

### AC-PLY-086 — Cuerpo y tapa ofrecen una sola acción primaria *(verifica BR-PLY-035, BR-PLY-036)*

DADO una bolsa sostenida y el cuerpo del contenedor enfocado CUANDO se consulta ENTONCES
ofrece Interactuar por primario, sin Dejar ni acción secundaria. DADO la tapa abierta
del todo y la bolsa sostenida ENTONCES ofrece lo mismo que el cuerpo. DADO la tapa abierta y la
mano vacía ENTONCES ofrece Cerrar por primario. DADO la tapa cerrada, también con la bolsa, ENTONCES
ofrece Abrir. Mientras gira, ofrece la acción que invierte el giro: Cerrar si abre, Abrir si cierra.
Pulsar la tapa cerrada conserva la bolsa sin desecharla; pulsar el cuerpo con tapa cerrada
rechaza sin soltar.

### AC-PLY-087 — Sin nada que hacer, nada *(verifica BR-PLY-035)*

DADO la mano vacía y la mira sin foco, o sobre un casillero vacío ENTONCES la referencia no
tiene ninguna línea. DADO la mopa mojada de agua y la mira sobre el piso sin mancha ENTONCES
es «[E] Examinar (mano)» y «[Click Izq] Dejar», sin línea del derecho. DADO la mano vacía y la
mira sobre una unidad de la fila de adelante de la góndola ENTONCES sale «[Click Izq] Agarrar»
y ninguna línea del derecho.

### AC-PLY-088 — Cada verbo sigue la asignación vigente *(verifica BR-PLY-037, BR-PLY-035)*

DADO examinar reasignado a Q y un levantable en la mano CUANDO se consulta ENTONCES la primera
línea dice «[Q] Examinar (mano)». DADO primario reasignado a F y balde sobre lavatorio ENTONCES
la acción dice «[F] Llenar» y F pide llenar. Sacar producto conserva el control secundario.
DADO un gesto con teclado y joystick ENTONCES muestra el teclado; sin control con nombre,
omite su línea y conserva el orden de las demás.

### AC-PLY-089 — Suspendido, vacía *(verifica BR-PLY-038)*

DADO un levantable en la mano y la mira sobre un lavatorio CUANDO se abre, por turno, una nota
pegada, la computadora, la caja registradora, la ventanilla, el celular o la pausa ENTONCES la
referencia no tiene ninguna línea; CUANDO se cierra ENTONCES vuelve a tener las líneas de esa
mano y esa mira. CUANDO cierra la jornada ENTONCES queda vacía. DADO el mismo levantable CUANDO se
abre el examen ENTONCES la referencia tiene una sola línea, volver, con el control de examinar;
CUANDO se abre la pausa sobre el examen ENTONCES queda vacía; CUANDO termina el examen ENTONCES
vuelve a tener las líneas de esa mano y esa mira.

### AC-PLY-090 — El foco y la mano en el mismo cuadro *(verifica BR-PLY-035)*

DADO la mano vacía y la mira sobre un lavatorio CUANDO en el mismo cuadro se pone el balde en
la mano y la mira pasa a una caja del depósito ENTONCES la referencia siguiente es
«[E] Examinar (mano)» y «[Click Izq] Dejar», y no se mostró ninguna combinación de la mano
anterior con la mira nueva ni al revés.

### AC-PLY-091 — Primera pulsación y última pulsación *(verifica BR-PLY-034, BR-PLY-027)*

DADO un comprador sin atender y, por turno, mano vacía, producto, ticket, caja y mopa CUANDO se
pulsa izquierdo sobre su figura ENTONCES se ve su primera entrada y se encuadra en ese clic,
sin recepción ni cambio de mano. DADO un diálogo de una entrada, por turno inicial,
recordatorio, rechazo y despedida, CUANDO se avanza ENTONCES vuelve la vista y el movimiento
normales, conserva la mano resultante y no se ejecuta otra interacción por esa pulsación.

### AC-PLY-092 — Sólo la figura vigente responde *(verifica BR-PLY-039, BR-PLY-004)*

DADO un comprador dentro del alcance CUANDO la mira apunta a su figura visible ENTONCES el
objetivo es la persona. Sobre el hueco vacío, una zona transparente del dibujo, marco o
antepecho no hay objetivo de atención. Antes de llegar, después de vencer y durante su retirada
no hay foco, contorno ni entrega posible. Con el comprador fuera del alcance no hay foco.
El hueco no tiene vidrio que bloquee el paso y conserva los sólidos de sus bordes.

### AC-PLY-093 — Contorno animado y oculto por el mundo *(verifica BR-PLY-039)*

DADO la interfaz cerrada y un comprador enfocado CUANDO se comparan dos dibujos de su animación
ENTONCES el contorno sigue el alfa de cada figura, con el color común del foco, sin rectángulo
sobre transparencia. CUANDO pared o antepecho ocultan parte de la figura ENTONCES también
ocultan esa parte del contorno. Perder foco restaura la apariencia anterior; otro comprador
no hereda el contorno. Desde los laterales accesibles el antepecho oculta el corte inferior.

### AC-PLY-094 — El gesto sigue al estado de la atención *(verifica BR-PLY-034, BR-PLY-035)*

DADO la inicial pendiente y un ticket sostenido CUANDO se consulta la referencia ENTONCES dice
«Hablar». DADO la inicial terminada CUANDO se consulta con mano vacía ENTONCES dice «Hablar»;
con producto o ticket, «Entregar». La consulta no entrega ni inicia diálogos. DADO un diálogo
abierto CUANDO cierra el turno ENTONCES desaparecen foco y encuadre, la vista vuelve y el
control permanece suspendido por el cierre. Pausar y reanudar conserva entrada y mano.

### AC-PLY-097 — Un primario produce un solo efecto contextual *(verifica BR-PLY-012, BR-PLY-026, BR-PLY-036)*

DADO un par que declara el primario (BR-PLY-036) y, por separado, su estado aceptable y
rechazado CUANDO se hace un primario ENTONCES hay una sola solicitud de ese uso y cero
solicitudes de soltado o secundario.
El rechazo conserva el objeto sostenido. DADO una unidad ante un objetivo sin interacción
declarada CUANDO se hace primario ENTONCES se suelta por el recorrido vigente; con mano vacía
y levantable enfocado, se agarra una sola vez.

### AC-PLY-098 — Salir consume el clic antes del mundo *(verifica BR-PLY-026, BR-PLY-028, BR-PLY-038)*

DADO una unidad sostenida y computadora, caja o nota abiertas CUANDO se cierran con secundario,
o nota con primario, o caja con primario fuera de sus márgenes ENTONCES se cierra la interfaz,
se conserva la unidad y hay cero usos, agarres o soltados en el mundo por ese clic.
DADO examen, celular, pausa o cierre CUANDO se pulsan ambos gestos ENTONCES no hay acción del
mundo; la referencia sigue vacía, salvo en el examen, que conserva la línea de volver.

### AC-PLY-099 — La caja descansa sobre el borde gris *(verifica BR-PLY-040, BR-PLY-015, BR-PLY-018)*

DADO una caja chica y otra grande, por separado, y la división del baño del primer encuadre de
GJ-52 CUANDO se suelta mirando su borde gris superior desde piso transitable ENTONCES la base
descansa sobre la cara superior visible, no sobre la pared blanca, y no atraviesa el borde.
La comprobación cruza la base dibujada y la superficie física del mismo contacto.

### AC-PLY-101 — Los bidones se llevan y se apoyan como las cajas *(verifica BR-PLY-018)*

DADO cada bidón de jabón en la mano ENTONCES cuelga del mismo punto que una caja. CUANDO se lo
suelta mirando al piso libre ENTONCES queda derecho donde la mira tocaba y la mano queda vacía.

### AC-PLY-100 — La cabecera no apoya la caja entre los productos *(verifica BR-PLY-040, BR-PLY-013, BR-PLY-015, BR-PLY-018)*

DADO una caja chica y otra grande, por separado, y el segundo encuadre de GJ-52 con productos
puestos sobre ese metal CUANDO se suelta por el mismo gesto real y avanza la física ENTONCES la
caja queda en el piso, estable, recogible, fuera de sólidos y sin superponerse a ningún producto
puesto. La mano queda vacía; ni inventario ni tareas cambian por el acomodo o por la recogida.
Con ese mismo metal sin productos puestos, la caja chica queda apoyada y estable sobre la góndola,
recogible y fuera de sólidos.

### AC-PLY-095 — Los apoyos válidos siguen estables *(verifica BR-PLY-040, BR-PLY-013, BR-PLY-018)*

DADO caja chica y grande, por turno, sobre piso, mostrador, pallet del depósito y otra caja
CUANDO se suelta con apoyo suficiente ENTONCES queda estable y se puede recoger. DADO dos
cajas apiladas CUANDO se retira la inferior ENTONCES la superior cae hasta el soporte real
siguiente, sin inmovilizarse en el aire ni alterar cuerpos ajenos.

### AC-PLY-096 — Hablar y Entregar nombran el contexto de atención *(verifica BR-PLY-035, BR-PLY-036)*

DADO un contexto de atención que habilita hablar, con mano vacía o comprador todavía sin
atender CUANDO se arma la referencia ENTONCES la acción primaria dice «Hablar». DADO atención
terminada y entrega habilitada con objeto sostenido ENTONCES dice «Entregar», sin «Dejar»
simultáneo. Los dos verbos usan el control vigente del primario; declararlos no inicia diálogo
ni entrega por consultar, ni habilita atención directa si el puesto no la ofrece.

### AC-PLY-103 — La entrada ofrece sólo la salida disponible *(verifica BR-PLY-041, BR-PLY-037, BR-PLY-038)*

DADO una jornada de prueba antes del aviso CUANDO se enfoca cualquiera de las dos hojas de entrada ENTONCES no ofrece
acción primaria; el primario suena trabada y no gira ninguna hoja. DADO su salida habilitada
ENTONCES ofrece Interactuar con el control primario vigente. Tras vencer el aviso conserva
esa referencia mientras todas las tareas sigan cumplidas. CUANDO una tarea se descumple
ENTONCES se retira Interactuar y el primario vuelve a sonar trabada sin cerrar la noche.
Recuperar todas las tareas vuelve a ofrecer Interactuar. DADO la primera jornada completa
con todas las tareas hechas ENTONCES no ofrece salida y sigue sonando trabada.
Las otras puertas conservan Abrir y Cerrar.

### AC-PLY-104 — Un primario cierra y conserva la mano *(verifica BR-PLY-041, BR-PLY-026)*

DADO la entrada habilitada y, por separado, mano vacía y un objeto sostenido CUANDO se hace
primario sobre cualquiera de sus dos hojas ENTONCES inicia una sola salida de BR-SHF-025,
abre ambas hojas sin soltar ni usar el objeto. Durante
el giro y la apertura no se puede caminar, controlar la mirada, examinar, agarrar, soltar ni
usar; la referencia permanece vacía y se conserva el objeto. CUANDO se
hace secundario ENTONCES no cierra ni emite traba. DADO el control suspendido o la pausa
abierta ENTONCES ambos gestos dejan la noche abierta. Después del cierre los gestos no lo repiten.

### AC-PLY-140 — Sin obstáculo, la hoja gira a la velocidad vigente *(verifica BR-PLY-051)*

DADO una puerta sin nada en el recorrido CUANDO se abre y después se cierra ENTONCES la hoja
llega a cada tope a la velocidad de siempre, sin frenar ni detenerse antes.

### AC-PLY-141 — Una unidad de producto no frena la hoja *(verifica BR-PLY-051, BR-PLY-017)*

DADO una unidad de producto en el recorrido de la hoja CUANDO se abre y se cierra la puerta
ENTONCES la hoja gira a la velocidad de siempre, llega a cada tope y la unidad queda fuera de
ella.

### AC-PLY-142 — Una caja que se puede correr frena la hoja y se corre *(verifica BR-PLY-051)*

DADO una caja contenedora apoyada en el recorrido, con espacio para correrse, CUANDO se abre la
puerta ENTONCES la hoja gira más lenta que la de siempre desde el contacto, llega al tope y la
caja termina corrida, fuera de la hoja. CUANDO se cierra la hoja también gira más lenta y la caja
se corre; si queda apretada contra la pared, la hoja se detiene donde la toca. En ningún caso la
caja queda adentro de la hoja. Una caja despierta frena igual que una dormida. DADO una caja con
lugar para el paso ya frenado y no para el entero ENTONCES la hoja no se detiene: la caja se
corre.

### AC-PLY-143 — Una caja inmóvil detiene la hoja donde la toca *(verifica BR-PLY-051, BR-PLY-016)*

DADO una caja que no puede correrse CUANDO la hoja la toca, cerca de la bisagra o con el giro ya
avanzado, ENTONCES se detiene antes de tocarla: en ningún cuadro la atraviesa ni se superpone con
ella, la caja no se mueve y la red de seguridad no interviene. Al abrir y al cerrar.

### AC-PLY-144 — Al retirar la caja, la hoja reanuda *(verifica BR-PLY-051)*

DADO una hoja detenida por una caja inmóvil CUANDO se retira la caja ENTONCES la hoja reanuda y
llega a su tope sin un segundo gesto, y avisa que quedó quieta una vez al detenerse y otra al
llegar. Al abrir y al cerrar.

### AC-PLY-145 — El jugador en el recorrido no queda adentro de la hoja *(verifica BR-PLY-051, BR-PLY-017)*

DADO el jugador parado en el recorrido de la hoja CUANDO la puerta se abre ENTONCES, al quedar
quieta, la cápsula no está adentro de la hoja y la hoja llegó a su tope.

### AC-PLY-146 — Un objeto despierto se arrastra como uno dormido *(verifica BR-PLY-017)*

DADO una unidad de producto despierta en el recorrido de la hoja CUANDO se abre la puerta ENTONCES
se corre en el sentido del giro, igual que una dormida, y al quedar quieta la hoja no tiene nada
adentro.

### AC-PLY-148 — La hoja detenida queda en su ángulo *(verifica BR-PLY-051)*

DADO una hoja contra algo pesado que no puede correrse CUANDO se detiene ENTONCES queda en el
ángulo en que está, sea cual sea, sin avanzar ni retroceder. DADO un factor de velocidad fuera de
(0, 1] ENTONCES la hoja gira como con factor 1.

### AC-PLY-149 — La hoja no se superpone con una caja que arrastra *(verifica BR-PLY-051)*

DADO una caja grande en el recorrido de la hoja, contra una pared de frente o de costado, o en un
rincón, y tocada cerca de la bisagra CUANDO se abre y CUANDO se cierra la puerta ENTONCES en
ningún cuadro la caja está adentro de la hoja. Rige con la caja dormida y despierta.

### AC-PLY-110 — Levantar lo de abajo hace caer lo de arriba *(verifica BR-PLY-018)*

DADO una unidad de producto que admite otro encima, dormida debajo de otra unidad CUANDO se agarra
la de abajo y pasan los mismos cuadros de caída que usa la pila de cajas ENTONCES la de arriba
tiene algo debajo a menos de media altura suya y bajó al menos la altura de la de abajo. DADO una
unidad sin nada encima CUANDO se la agarra ENTONCES ningún objeto a un metro se despierta ni se
mueve. DADO una unidad apoyada a caballo entre dos CUANDO se agarra una ENTONCES queda sobre la
otra. DADO lo de arriba ya despierto CUANDO se agarra la de abajo ENTONCES cae igual y no se
duplica ningún aviso.

### AC-PLY-111 — La caída sigue para arriba *(verifica BR-PLY-018)*

DADO tres unidades que admiten otro encima, apiladas y dormidas CUANDO se agarra la de abajo y
pasan los mismos cuadros de caída ENTONCES las otras dos caen, cada una hasta su apoyo real:
la del medio sobre lo que tenga debajo, y la de arriba sobre la del medio.

### AC-PLY-120 — Agachado, la vista baja *(verifica BR-PLY-042)*

DADO el jugador de pie CUANDO se aprieta la acción de agacharse ENTONCES la vista baja hasta la
altura agachado, y no se queda en la de pie.

### AC-PLY-121 — Agacharse es un interruptor *(verifica BR-PLY-042)*

DADO el jugador agachado CUANDO se suelta la acción ENTONCES la altura de la vista sigue siendo la
agachado. CUANDO se aprieta otra vez ENTONCES vuelve a la de pie, y apretarla una tercera vez lo
baja de nuevo. DADO la acción mantenida apretada durante cuadros seguidos ENTONCES la postura
cambia una sola vez.

### AC-PLY-122 — La altura agachado está entre el piso y la de pie *(verifica BR-PLY-042)*

DADO las dos alturas de la vista ENTONCES la agachado es mayor que cero y menor que la de pie.

### AC-PLY-124 — Suspendido, la postura no cambia *(verifica BR-PLY-042, BR-PLY-006)*

DADO el jugador agachado y el control suspendido CUANDO se aprieta y se suelta la acción ENTONCES
la altura sigue siendo la agachado. DADO el jugador de pie y el control suspendido CUANDO se
aprieta la acción ENTONCES la altura sigue siendo la de pie. DADO la acción apretada desde antes de
suspender CUANDO se reanuda ENTONCES la postura no cambia. CUANDO se reanuda y se aprieta de nuevo
ENTONCES la postura alterna.

### AC-PLY-125 — La mira enfoca desde la altura agachado *(verifica BR-PLY-042, BR-PLY-004)*

DADO el jugador agachado, con la bajada completa, ENTONCES la cámara de la mira está a la altura
agachado sobre el piso, y un objeto interactuable apenas debajo de la altura de pie, en línea con la mira agachado, queda
enfocado. CUANDO se aprieta otra vez la acción ENTONCES la cámara vuelve a la altura de pie.

### AC-PLY-126 — Ctrl es de la acción y la acción tiene su nombre *(verifica BR-PLY-042)*

DADO el mapa de entradas del juego ENTONCES la acción de agacharse existe, su tecla es Ctrl y
ninguna otra acción del juego la tiene. DADO el nombre de la acción en el dominio
ENTONCES coincide con el del mapa de entradas.

### AC-PLY-127 — Espacio no acepta el botón con foco *(verifica BR-PLY-042)*

DADO el mapa de entradas del juego ENTONCES la acción de aceptar de la interfaz no tiene Espacio y
sigue teniendo Enter y el Enter del teclado numérico.

### AC-PLY-128 — La vista se mueve sin saltar *(verifica BR-PLY-042)*

DADO el jugador de pie CUANDO se aprieta la acción ENTONCES un cuadro corto baja la vista sin
llegar a la altura agachado. DADO el jugador agachado CUANDO se aprieta otra vez ENTONCES un cuadro
corto la sube sin llegar a la de pie. La vista llega al destino en una duración mayor que cero y menor que
medio segundo, sin pasarse de él, y la misma duración da la misma altura con cuadros de cualquier
largo.

### AC-PLY-129 — Cambiar a mitad del recorrido parte de la altura que haya *(verifica BR-PLY-042)*

DADO el jugador bajando a mitad del recorrido CUANDO se aprieta otra vez la acción ENTONCES la vista
sube desde la altura que tenía, sin volver de golpe a la de pie ni terminar antes la bajada.

### AC-PLY-130 — Agachado se camina a la velocidad agachado *(verifica BR-PLY-042, BR-PLY-002)*

DADO el jugador agachado y una entrada hacia adelante CUANDO se calcula la velocidad ENTONCES su
módulo es la velocidad agachado, también con la acción ya suelta. DADO una entrada en diagonal
ENTONCES su módulo es el mismo, por la normalización de BR-PLY-001. CUANDO se aprieta otra vez la
acción ENTONCES la velocidad vuelve a la de caminata de BR-PLY-002.

### AC-PLY-131 — La velocidad agachado es menor que la de pie y no es cero *(verifica BR-PLY-042)*

DADO las dos velocidades de caminata ENTONCES la agachado es mayor que cero y menor que la de pie.

### AC-PLY-192 — Correr camina a su multiplicador de la caminata *(verifica BR-PLY-061, BR-PLY-001)*

DADO el jugador de pie con la mano vacía y una entrada hacia adelante CUANDO se aprieta correr
ENTONCES la velocidad tiene la dirección de siempre y su módulo es el de caminata por el multiplicador de correr del dominio.
DADO una entrada en diagonal ENTONCES su módulo es el mismo. CUANDO se suelta correr ENTONCES el
módulo vuelve al de caminata. DADO correr apretada y ninguna entrada de movimiento ENTONCES la
velocidad es cero.

### AC-PLY-193 — Correr acelera según lo que se lleva: poco, algo menos o nada *(verifica BR-PLY-061)*

DADO el jugador de pie con una caja de reposición grande en la mano, o con el balde con agua, y una
entrada hacia adelante CUANDO se aprieta correr ENTONCES el módulo es el de caminata por el
multiplicador del dominio, que es mayor que uno y menor que el de correr sin peso, y es mayor que
el de caminata. DADO un jabón o una caja de reposición chica en la mano ENTONCES el módulo es el de
caminata por el multiplicador intermedio del dominio, mayor que el de peso y menor que el de correr
sin peso. DADO el balde vacío, una unidad de producto, la mopa, una bolsa de basura, un ticket, la
llave o la palanca en la mano ENTONCES correr da lo mismo que con la mano vacía. DADO el balde que se llena o se vacía estando en la mano ENTONCES
la velocidad al correr cambia con él. DADO una caja grande en la mano y correr suelta ENTONCES el
módulo es el de caminata.

### AC-PLY-194 — Agachado, correr acelera poco, y una sola vez *(verifica BR-PLY-061, BR-PLY-042)*

DADO el jugador agachado y una entrada hacia adelante CUANDO se aprieta correr ENTONCES el módulo
es la velocidad agachado por el multiplicador del dominio: mayor que la agachado caminando y menor
que la de pie corriendo. DADO además una caja en la mano ENTONCES el módulo es el mismo, sin
aplicar el multiplicador dos veces.

### AC-PLY-195 — Correr no se cansa *(verifica BR-PLY-061)*

DADO correr apretada con una entrada hacia adelante durante diez minutos de cuadros ENTONCES la
velocidad del último cuadro es igual a la del primero.

### AC-PLY-196 — Suspendido, correr no mueve *(verifica BR-PLY-061, BR-PLY-006)*

DADO el control suspendido y correr apretada con una entrada hacia adelante ENTONCES la velocidad
es cero. CUANDO se reanuda con correr apretada ENTONCES corre.

### AC-PLY-197 — Correr tiene su acción, Shift y el gatillo derecho *(verifica BR-PLY-061)*

DADO el mapa de entradas del juego ENTONCES la acción de correr existe, su tecla es Shift, su
entrada de joystick es el gatillo derecho y ninguna otra acción del juego tiene esa tecla ni ese
gatillo. DADO el nombre de
la acción en el dominio ENTONCES coincide con el del mapa de entradas.

### AC-PLY-198 — Una jornada nueva arranca de pie *(verifica BR-PLY-042)*

DADO el jugador agachado CUANDO se abre una jornada ENTONCES la vista está a la altura de pie y la
velocidad al caminar es la de caminata. DADO el jugador agachado con la acción apretada CUANDO se
abre una jornada ENTONCES sigue de pie hasta que se la apriete de nuevo.

### AC-PLY-150 — Un útil suelto se corre en el sentido del paso *(verifica BR-PLY-050)*

DADO un jabón, la mopa o el balde sueltos en el piso, uno por vez CUANDO el jugador camina contra
él ENTONCES se corre en el sentido del paso, y menos distancia que la que avanza el jugador.

### AC-PLY-151 — Una bolsa suelta se corre en el sentido del paso *(verifica BR-PLY-050)*

DADO una bolsa de basura suelta en el piso CUANDO el jugador camina contra ella
ENTONCES se corre en el sentido del paso, y menos distancia que la que avanza el jugador.

### AC-PLY-152 — Lo empujado no atraviesa nada *(verifica BR-PLY-050, BR-PLY-015)*

DADO un útil de limpieza y una bolsa de basura sueltos contra una pared CUANDO el jugador camina
contra cada uno hacia la pared, el tiempo que haga falta para llevarlo hasta ella, ENTONCES ninguno
se superpone con la pared ni sale del local.

### AC-PLY-153 — La caja se empuja con su parte de siempre *(verifica BR-PLY-050)*

DADO una caja suelta en el piso CUANDO el jugador camina contra ella ENTONCES se corre con la
parte del paso que declara el dominio para la caja, y no con la de los útiles ni la de las bolsas.

### AC-PLY-154 — Lo que se lleva en la mano no se corre *(verifica BR-PLY-050)*

DADO un útil de limpieza o una bolsa de basura que no están sueltos, sino sostenidos ENTONCES
recibir el paso del jugador no les cambia ni la posición ni la velocidad.

### AC-PLY-155 — Patear una unidad no frena al jugador y la deja detrás *(verifica BR-PLY-052)*

DADO una unidad suelta en el piso, en el camino del jugador que camina hacia adelante CUANDO la
toca ENTONCES la velocidad del jugador es la misma antes y después del contacto, y la unidad se
corre sobre el piso hacia el costado del camino, menos que el alcance de la mira, y queda detrás
del jugador. DADO el jugador quieto sobre la unidad ENTONCES la unidad no se mueve.

### AC-PLY-156 — Una unidad acorralada contra la pared no se mueve *(verifica BR-PLY-052, BR-PLY-015)*

DADO una unidad suelta entre el camino del jugador y una pared, pegada a ella CUANDO el jugador
camina junto a la unidad ENTONCES la atraviesa, y la unidad conserva su posición y no se superpone
con la pared.

### AC-PLY-157 — Con una caja en la mano también se patea *(verifica BR-PLY-052)*

DADO el jugador con una caja en la mano y una unidad suelta en su camino CUANDO la toca ENTONCES
pasa lo mismo que en AC-PLY-155.

### AC-PLY-158 — Lo pateado no entra en un mueble *(verifica BR-PLY-052, BR-PLY-015)*

DADO una unidad suelta en el piso, cerca del pie de una góndola, de la heladera o de otro mueble
CUANDO el jugador la patea hacia él ENTONCES se frena al tocarlo y queda en el piso: no sube a un
estante ni se superpone con el mueble.

### AC-PLY-159 — Patear cuesta menos que empujar una caja *(verifica BR-PLY-052, BR-PLY-050)*

DADO dos jugadores que caminan el mismo tiempo, uno contra una caja suelta y otro contra una
unidad suelta ENTONCES el que empuja la caja recorre menos que el que patea la unidad.

### AC-PLY-160 — El balde se empuja con la parte de la caja *(verifica BR-PLY-050)*

DADO el balde suelto en el piso CUANDO el jugador camina contra él ENTONCES se corre con la parte
del paso que declara el dominio para la caja, y no con la de los demás útiles.

### AC-PLY-161 — El balde suelto no se vuelca *(verifica BR-PLY-050)*

DADO el balde suelto en el piso CUANDO el jugador camina contra él hasta llevarlo contra una pared,
y CUANDO algo lo golpea fuera de su eje ENTONCES su eje queda a menos de 1 grado de la vertical, y
la mopa se puede mojar en él.

### AC-PLY-162 — Empujar desde afuera abre la compuerta *(verifica BR-PLY-053)*

DADO la compuerta del mostrador cerrada CUANDO un cuerpo camina contra ella desde afuera ENTONCES
la hoja gira hacia adentro hasta abierta, y accionarla después la cierra.

### AC-PLY-163 — Empujar no cierra ni destraba *(verifica BR-PLY-053)*

DADO una puerta abierta CUANDO se la empuja ENTONCES sigue abierta. DADO una puerta trabada CUANDO
se la empuja ENTONCES sigue cerrada.

### AC-PLY-164 — Desde adentro la compuerta no cede *(verifica BR-PLY-053)*

DADO la compuerta del mostrador cerrada CUANDO un cuerpo camina contra ella desde adentro ENTONCES
sigue cerrada.

### AC-PLY-332 — Chocar una puerta de paso la abre *(verifica BR-PLY-053)*

DADO una puerta de paso cerrada y no trabada CUANDO el jugador camina contra ella desde el lado
contrario a sus bisagras ENTONCES la hoja gira alejándose de él hasta abierta, avisa una sola vez
que se abrió y queda abierta después de que pasa; accionarla después la cierra.

### AC-PLY-333 — Desde las bisagras la puerta de paso no cede *(verifica BR-PLY-053)*

DADO una puerta de paso cerrada CUANDO el jugador camina contra ella desde el lado de sus bisagras
ENTONCES sigue cerrada y no avisa nada.

### AC-PLY-334 — El cuartito se empuja sólo sin traba *(verifica BR-PLY-053, BR-PLY-020)*

DADO una jornada que no pide limpiar CUANDO el jugador camina contra la puerta del cuartito desde
cualquiera de sus dos lados ENTONCES sigue cerrada y no avisa nada. DADO una jornada siguiente que
pide limpiar CUANDO la choca desde el lado contrario a sus bisagras ENTONCES se abre.

### AC-PLY-335 — Las demás puertas no ceden al chocarlas *(verifica BR-PLY-053)*

DADO las puertas de las heladeras, la entrada principal, el portón y la oficina del jefe cerradas
CUANDO el jugador camina contra ellas ENTONCES siguen cerradas y no avisan nada.

### AC-PLY-336 — Empuja el jugador y no lo que lleva o suelta *(verifica BR-PLY-053)*

DADO una puerta de paso cerrada CUANDO una caja o un útil sueltos la tocan ENTONCES sigue cerrada.
DADO el jugador con una caja en la mano CUANDO camina contra ella desde el lado contrario a sus
bisagras ENTONCES se abre y la caja sigue en la mano.

### AC-PLY-337 — Cerrarla quieto no la reabre *(verifica BR-PLY-053, BR-PLY-011)*

DADO una puerta de paso abierta y el jugador quieto junto al vano, del lado contrario a sus
bisagras, CUANDO la acciona ENTONCES la hoja cierra del todo y queda cerrada.

### AC-PLY-165 — Una tarea cumplida se tacha en rojo y lo pierde al descumplirse *(verifica BR-PLY-030)*

DADO las obligatorias limpieza y tirar la basura, y ninguna cumplida, ENTONCES ningún renglón
va tachado. CUANDO se cumple limpieza ENTONCES «1. Limpieza» lleva una línea roja sobre toda la
oración, y «2. Tirar la basura» no lleva ninguna, en la hoja y en la lectura, aunque la lectura
esté abierta. CUANDO limpieza vuelve a quedar sin cumplir ENTONCES el tachado se va de las dos.
DADO una jornada que abre con una tarea ya cumplida, ENTONCES su renglón arranca tachado. El
orden, los nombres y la numeración son los mismos con y sin tachado.

### AC-PLY-166 — Esc cierra la computadora, la caja y la nota como el derecho *(verifica BR-PLY-054, BR-PLY-029, BR-PLY-031)*

DADO la computadora, la caja registradora o una nota abiertas, con la mano vacía y luego con
una unidad en la mano, CUANDO llega Esc ENTONCES la interfaz se cierra, el control vuelve, el
juego no queda en pausa y la mano conserva el mismo objeto en su lugar. Esc no usa, agarra ni
suelta nada en el mundo.

### AC-PLY-167 — Sin interfaz abierta Esc pausa, y el siguiente cierra *(verifica BR-PLY-054)*

DADO ninguna interfaz abierta CUANDO llega Esc ENTONCES el juego queda en pausa. DADO la
computadora, la caja o una nota abiertas CUANDO llega Esc ENTONCES se cierra sin pausa; CUANDO
llega otro Esc ENTONCES el juego queda en pausa.

### AC-PLY-168 — Con una lista desplegada Esc cierra primero la lista *(verifica BR-PLY-054)*

DADO la caja abierta y una lista de productos desplegada CUANDO llega Esc ENTONCES la lista se
cierra, la caja sigue abierta y el juego no queda en pausa. CUANDO llega otro Esc ENTONCES la caja
se cierra, también sin pausa. CUANDO llega un tercero ENTONCES el juego queda en pausa.

### AC-PLY-169 — La pausa sobre una interfaz no la cierra, y la ventanilla sigue pausando *(verifica BR-PLY-054, BR-PLY-034)*

DADO la computadora, la caja o una nota abiertas y el juego en pausa CUANDO llega Esc ENTONCES
se reanuda y la interfaz sigue abierta con el control suspendido. DADO un comprador hablando en la
ventanilla CUANDO llega Esc ENTONCES el juego queda en pausa y la conversación no se cierra.

### AC-PLY-170 — El cursor que suelta el Esc de salida no pausa *(verifica BR-PLY-054)*

DADO la computadora, la caja o una nota abiertas y el cursor tomado, CUANDO llega Esc y el cursor
queda suelto sin que el juego lo suelte ENTONCES la interfaz se cierra y el juego no queda en
pausa.

### AC-PLY-171 — El izquierdo camina, y su zona muerta no *(verifica BR-PLY-055)*

DADO el joystick izquierdo a fondo hacia adelante y la vista de frente ENTONCES la velocidad es la
de caminata, hacia adelante. DADO a fondo en una diagonal ENTONCES el módulo es la velocidad de
caminata y no más. DADO una inclinación de 0,19 ENTONCES la velocidad es cero; DADO 0,21 ENTONCES
camina. DADO la vista girada un cuarto de vuelta y el izquierdo hacia adelante ENTONCES camina hacia
donde mira. DADO ningún joystick ENTONCES el juego no falla y el teclado camina.

### AC-PLY-172 — El derecho gira 180 grados por segundo a fondo *(verifica BR-PLY-056)*

DADO el joystick derecho a fondo hacia la derecha CUANDO pasa 1 segundo ENTONCES la vista gira 180
grados hacia la derecha; CUANDO pasa medio segundo, 90. DADO la inclinación a la mitad CUANDO pasa
1 segundo ENTONCES gira 90 grados. DADO inclinación cero ENTONCES no gira. DADO una inclinación de
0,19 ENTONCES no gira; DADO 0,21 ENTONCES gira.

### AC-PLY-173 — El vertical del joystick se clava *(verifica BR-PLY-056, BR-PLY-003)*

DADO el joystick derecho a fondo hacia arriba CUANDO pasan 2 segundos ENTONCES el ángulo vertical
queda en `1.4`; DADO hacia abajo, en `-1.4`. CUANDO sigue inclinado otro paso ENTONCES no cambia.

### AC-PLY-174 — Mouse y joystick se suman *(verifica BR-PLY-056)*

DADO un movimiento del mouse que gira la vista un ángulo A y el joystick derecho que gira otro B en
el mismo paso ENTONCES el giro total es A más B.

### AC-PLY-175 — Suspendido, el joystick no camina ni gira *(verifica BR-PLY-056, BR-PLY-055, BR-PLY-006)*

DADO la computadora abierta y los dos joysticks a fondo ENTONCES el jugador no camina y la vista
no gira. CUANDO se cierra la computadora y los joysticks siguen a fondo ENTONCES camina y gira.

### AC-PLY-190 — La palanca en la mano abre la oficina del jefe *(verifica BR-PLY-060, BR-PLY-020, BR-PLY-026)*

DADO la jornada 7 con la palanca en la mano CUANDO se pulsa el primario sobre la puerta de la oficina
del jefe ENTONCES se abre, avisa una vez que se abrió y no avisa de trabada. DADO las manos vacías, la
mopa en la mano o la palanca suelta en el piso CUANDO se pulsa diez veces el primario sobre esa
puerta ENTONCES emite diez avisos de trabada y la hoja no gira. CUANDO se pulsa el secundario con la
palanca en la mano, o el primario con el control suspendido o en pausa, ENTONCES la puerta sigue
cerrada y trabada, sin avisos. CUANDO se pulsa el primario con la palanca en la mano sobre el portón
del depósito o sobre la entrada ENTONCES avisan de trabada como siempre y no giran.

### AC-PLY-191 — La llave en la mano abre la oficina del jefe *(verifica BR-PLY-060, BR-PLY-020, BR-PLY-026)*

DADO la jornada 7 con la llave en la mano CUANDO se pulsa el primario sobre la puerta de la oficina
del jefe ENTONCES se abre, avisa una vez que se abrió y no avisa de trabada. DADO las manos vacías, la
mopa en la mano o la llave suelta en el piso CUANDO se pulsa diez veces el primario sobre esa
puerta ENTONCES emite diez avisos de trabada y la hoja no gira. CUANDO se pulsa el secundario con la
llave en la mano, o el primario con el control suspendido o en pausa, ENTONCES la puerta sigue
cerrada y trabada, sin avisos. CUANDO se pulsa el primario con la llave en la mano sobre el portón
del depósito o sobre la entrada ENTONCES avisan de trabada como siempre y no giran.

### AC-PLY-199 — Un toque sobre el local no hace nada *(verifica BR-PLY-062)*

DADO el juego en la web, en modo táctil, con el cursor suelto y algo levantable al alcance CUANDO
llega un toque sobre el local, con su copia de clic ENTONCES no se agarra ni se usa nada, el cursor
sigue suelto y no se pide tomado. CUANDO llega la copia de movimiento de ese toque ENTONCES la
vista no gira. DADO algo en la mano CUANDO llega el toque ENTONCES sigue en la mano. DADO modo
táctil y el escritorio CUANDO llega un movimiento de mouse ENTONCES la vista tampoco gira.

### AC-PLY-200 — El modo táctil suelta el cursor *(verifica BR-PLY-062)*

DADO la jornada con el cursor tomado CUANDO el juego pasa a modo táctil ENTONCES el cursor queda
suelto y no se vuelve a pedir, ni al reanudar ni al cerrar una interfaz. CUANDO deja el modo táctil
en el escritorio ENTONCES se vuelve a tomar.

### AC-PLY-201 — Perder el cursor no pausa en modo táctil *(verifica BR-PLY-062)*

DADO modo táctil CUANDO el cursor pasa de tomado a suelto sin que el juego lo suelte ENTONCES el
juego no se pausa. DADO lo mismo fuera del modo táctil ENTONCES se pausa.

### AC-PLY-202 — El toque en lo examinado y en la interfaz *(verifica BR-PLY-062)*

DADO modo táctil y algo en examen CUANDO se arrastra el dedo ENTONCES lo examinado gira. DADO modo
táctil y un botón de una interfaz CUANDO se lo toca ENTONCES se aprieta.

### AC-PLY-209 — En vertical el campo horizontal no baja del mínimo *(verifica BR-PLY-072)*

DADO un campo vertical de 75 grados CUANDO la pantalla mide 390×844 o 820×1180
ENTONCES el campo horizontal es de 60 grados y el vertical supera los 75.

### AC-PLY-210 — En apaisado y en cuadrado la vista es la de siempre *(verifica BR-PLY-072)*

DADO un campo vertical de 75 grados CUANDO la pantalla mide 844×390, 1180×820,
1920×1080, 1000×1000, 0×0 o 0×844 ENTONCES el campo vertical es de 75 grados.

### AC-PLY-211 — Girar la pantalla abre la vista y la devuelve *(verifica BR-PLY-072)*

DADO el local en una pantalla de 844×390 CUANDO pasa a 390×844 ENTONCES el campo vertical se
abre. CUANDO vuelve a 844×390 ENTONCES vuelve a ser el de antes.

### AC-PLY-212 — La ventanilla entra entera en las dos orientaciones *(verifica BR-PLY-072, BR-PLY-027)*

DADO el local en 390×844 o en 844×390 CUANDO el jugador se asoma a la ventanilla ENTONCES sus
cuatro bordes visibles quedan dentro de la pantalla y ocupan de borde a borde el eje que limita.

### AC-PLY-213 — La referencia entra en las dos orientaciones *(verifica BR-PLY-073)*

DADO una línea de referencia más larga que el ancho de la pantalla CUANDO la pantalla mide
390×844 o 844×390 ENTONCES la referencia queda entera dentro de la pantalla, arriba a la
izquierda, y la línea ocupa más de un renglón.

### AC-PLY-219 — Los controles existen sólo en modo táctil *(verifica BR-PLY-082)*

DADO el local en juego fuera del modo táctil ENTONCES no hay ningún control en pantalla y la
referencia se pinta. CUANDO llega un toque ENTONCES se ven «DESLIZAR», Agacharse y la pausa, no se
ven el joystick ni los botones sin gesto, y la referencia no se pinta. CUANDO llega un movimiento de
mouse, en modo Automático, ENTONCES los controles se ocultan y la referencia vuelve.

### AC-PLY-220 — El joystick de la pantalla camina y vuelve al centro *(verifica BR-PLY-083, BR-PLY-055)*

DADO modo táctil CUANDO un dedo apoya en la mitad izquierda y sube medio radio ENTONCES el jugador camina
hacia adelante con la velocidad de un joystick izquierdo a media inclinación. CUANDO sube hasta
salir del aro ENTONCES la perilla queda en el borde y la fuerza es uno. CUANDO se levanta fuera del
aro ENTONCES el joystick se oculta y ninguna dirección queda apretada.

### AC-PLY-221 — El borde del joystick corre *(verifica BR-PLY-083, BR-PLY-061)*

DADO la inclinación para correr del dominio ENTONCES es 0,9. DADO una inclinación apenas menor
ENTONCES no corre; en ese valor y en uno ENTONCES corre. CUANDO el dedo vuelve hacia el centro
ENTONCES deja de correr y sigue caminando.

### AC-PLY-222 — Deslizar a la derecha gira la vista *(verifica BR-PLY-084, BR-PLY-056)*

DADO modo táctil CUANDO un dedo apoya en la mitad derecha, fuera de los controles, y se desliza
ENTONCES la vista gira según el recorrido sobre el lienzo y la sensibilidad vigente, y con el doble
de sensibilidad gira el doble. CUANDO en el mismo paso gira además el mouse o el joystick derecho
ENTONCES los giros se suman. CUANDO el dedo se levanta sin moverse ENTONCES la vista no cambia y no
pasa nada más. CUANDO un dedo se desliza desde la mitad izquierda ENTONCES la vista no gira.

### AC-PLY-223 — Dos dedos y un botón a la vez *(verifica BR-PLY-085)*

DADO un dedo que camina con el joystick CUANDO otro dedo desliza en la mitad derecha ENTONCES el
jugador camina y gira a la vez. CUANDO un tercer dedo toca Agacharse ENTONCES se agacha y sigue
caminando.

### AC-PLY-224 — Cada dedo conserva su control *(verifica BR-PLY-085)*

DADO un dedo que empezó en la mitad izquierda CUANDO pasa a la mitad derecha ENTONCES sigue caminando y la
vista no gira. DADO un dedo que empezó en la mitad derecha CUANDO pasa sobre un botón de acción
ENTONCES sigue girando y el botón no se aprieta.

### AC-PLY-225 — Nada queda apretado *(verifica BR-PLY-085)*

DADO un dedo que corre con el joystick CUANDO se pausa, se suspende el control, la ventana pierde el
foco, el toque se cancela o se deja el modo táctil ENTONCES no queda apretada ninguna dirección ni
correr. CUANDO se reanuda con el dedo quieto ENTONCES el jugador no camina ni corre.

### AC-PLY-226 — Cada botón hace su gesto *(verifica BR-PLY-086)*

DADO algo levantable al alcance CUANDO se toca Agarrar/Soltar ENTONCES queda en la mano. CUANDO se
toca otra vez, sin nada enfocado, ENTONCES se deja. DADO algo en la mano CUANDO se toca Examinar
ENTONCES se examina, y otro toque cierra el examen. DADO una mira sin nada y algo en la mano
ENTONCES Interactuar no se ve, y tocar su lugar no cambia lo que hay en la mano.

### AC-PLY-227 — La caja abre y la mano no *(verifica BR-PLY-086)*

DADO la mira sobre algo que el clic izquierdo abre ENTONCES Agarrar/Soltar se ve e
Interactuar no. CUANDO se toca el lugar de Interactuar ENTONCES no se abre. CUANDO se toca Agarrar/Soltar
ENTONCES se abre. DADO una línea que ofrece el clic derecho ENTONCES la ofrece Interactuar, y toda
línea del clic izquierdo es de Agarrar/Soltar.

### AC-PLY-228 — Agacharse es un toque *(verifica BR-PLY-086, BR-PLY-042)*

DADO el jugador de pie CUANDO toca Agacharse y levanta el dedo en el mismo cuadro ENTONCES baja a
la altura agachado y se queda ahí. CUANDO lo toca otra vez ENTONCES vuelve a la de pie.

### AC-PLY-229 — Ocultos sin gesto *(verifica BR-PLY-086)*

DADO una referencia sin líneas ENTONCES Agarrar/Soltar, Interactuar y Examinar no se ven y
Agacharse sí. CUANDO la referencia ofrece un gesto ENTONCES aparece su botón, y CUANDO deja de
ofrecerlo se oculta.

### AC-PLY-230 — Con una interfaz abierta o examinando *(verifica BR-PLY-082)*

DADO modo táctil y la computadora, la caja o una nota abierta ENTONCES no se ven el joystick ni los
botones de acción. DADO algo en examen ENTONCES de los botones de acción sólo se ve Examinar, y
deslizar gira lo examinado y no la vista.

### AC-PLY-231 — El subtítulo queda libre de controles *(verifica BR-PLY-082)*

DADO modo táctil con un subtítulo largo y con un diálogo de comprador CUANDO la pantalla mide
844×390, 390×844 o 360×800 ENTONCES ninguno de los dos se sale de la pantalla, pisa un botón ni
entra en la franja de arriba, y a 390×844 la letra mide al menos 16 puntos. DADO modo táctil
ENTONCES los controles no dibujan la hora.

### AC-PLY-232 — Pausa o salida, según Esc *(verifica BR-PLY-087, BR-PLY-054)*

DADO el local sin nada abierto ENTONCES el botón de arriba a la izquierda es la pausa, y tocarlo
pausa. DADO el celular libre, la computadora, la caja o una nota abiertos
ENTONCES es la X, y tocarlo hace lo mismo que Esc. DADO la pantalla de final o el epílogo ENTONCES
el botón no se ve.

### AC-PLY-233 — La X sale de la ventanilla *(verifica BR-PLY-087, BR-PLY-034)*

DADO la ventanilla abierta con una atención que se puede abandonar ENTONCES el botón es la X y
tocarlo cierra la ventanilla y devuelve el control, sin pausar. DADO un comprador que todavía
habla y no se puede abandonar ENTONCES el botón es la pausa, y tocarlo pausa sin cerrar la
conversación.

### AC-PLY-234 — El celular se abre desde arriba a la derecha *(verifica BR-PLY-088)*

DADO modo táctil con el recordatorio a la vista ENTONCES está arriba a la derecha, sin la tecla y
con su aviso, y los avisos del local no lo tapan. CUANDO se lo toca ENTONCES el celular se abre, y otro toque lo cierra. DADO la
computadora abierta ENTONCES sigue a la vista y tocarlo abre la pantalla conjunta. CUANDO se deja
el modo táctil ENTONCES el recordatorio vuelve abajo a la izquierda, con la tecla.

### AC-PLY-235 — Los controles entran en cada pantalla *(verifica BR-PLY-089)*

DADO una pantalla de 844×390, 390×844, 1180×820 o 820×1180 ENTONCES cada botón queda entero
dentro de la pantalla y en su esquina, ninguno pisa a otro, el de Interactuar es el más grande de los
botones de acción y la proporción entre ellos es la del diseño. DADO 390×844 ENTONCES ningún botón
mide menos de 44 puntos de lado.

### AC-PLY-255 — El joystick aparece donde apoya el pulgar *(verifica BR-PLY-083)*

DADO modo táctil sin ningún dedo ENTONCES el joystick no se ve. CUANDO un dedo apoya en dos puntos
distintos de la mitad izquierda, uno por vez, ENTONCES el joystick se centra en cada punto y el
jugador no camina hasta que el dedo se mueve, y al levantarlo se oculta. Un segundo dedo en esa
mitad no lo mueve. DADO un dedo que apoya
sobre un botón de esa mitad ENTONCES no aparece.

### AC-PLY-256 — «DESLIZAR» se va con el primer giro *(verifica BR-PLY-084)*

DADO una partida que nunca giró la vista deslizando ENTONCES se ve «DESLIZAR». CUANDO se toca la
mitad derecha sin deslizar, o se desliza con una interfaz abierta, ENTONCES sigue. CUANDO se gira la
vista deslizando ENTONCES se oculta y no vuelve, tampoco al retomar la partida del guardado. DADO
una partida nueva ENTONCES se ve.

### AC-PLY-257 — En pausa no queda ningún control *(verifica BR-PLY-082, BR-PLY-087, BR-PLY-088)*

DADO modo táctil CUANDO se pausa ENTONCES no se ve ningún control, tampoco el botón del celular ni
su aviso. CUANDO se reanuda ENTONCES vuelven.

### AC-PLY-258 — El botón apretado se ve *(verifica BR-PLY-085)*

DADO un botón a la vista CUANDO un dedo lo aprieta ENTONCES se ve con un realce más grande que el
botón, y al levantar el dedo vuelve a como estaba. Vale para los botones de acción y el del celular.

### AC-PLY-259 — El router ofrece su clic *(verifica BR-PLY-035, BR-PLY-086)*

DADO la mira sobre el router, con la mano vacía o con algo en la mano, ENTONCES la referencia ofrece
«Interactuar» sobre el primario y no «Dejar». DADO el router descompuesto en modo táctil CUANDO se
toca Agarrar/Soltar dos veces ENTONCES se apaga y se prende.

### AC-PLY-239 — La X cierra la computadora, la caja y las notas *(verifica BR-PLY-054)*

DADO el modo táctil, con la computadora, la caja o una nota abierta CUANDO se toca el botón de
arriba a la izquierda ENTONCES se cierra esa interfaz, no se pausa y lo sostenido sigue en la mano.
CUANDO en cambio llega el clic derecho de un mouse ENTONCES también se cierra.

### AC-PLY-240 — Los textos de salida *(verifica BR-PLY-092)*

DADO el modo táctil CUANDO se abre la computadora, el programa de tickets, una nota o el panel de la
ventanilla ENTONCES ningún texto de salida se ve, y la X de BR-PLY-087 sí. DADO teclado y mouse
ENTONCES los textos son los de siempre. DADO una pantalla ya abierta CUANDO el modo cambia ENTONCES
los textos aparecen o se esconden sin reabrirla.

### AC-PLY-241 — Arrastrar el registro *(verifica BR-PLY-093)*

DADO el registro más largo que su espacio, en 390×844 y en 844×390 CUANDO un dedo baja sobre un «+»
y se arrastra hacia arriba ENTONCES la lista se desplaza y ninguna cantidad cambia. CUANDO se toca
un «+» sin arrastrar ENTONCES suma una unidad. CUANDO gira la rueda sobre un «+» ENTONCES la lista
se desplaza. CUANDO la computadora se oculta con el dedo apoyado y se reabre ENTONCES mover sin
apoyar no desplaza.

### AC-PLY-242 — El selector y el pedido con el dedo *(verifica BR-PLY-093, BR-PLY-062)*

DADO el programa manual CUANDO se toca un renglón ENTONCES abre su lista; CUANDO se arrastra sobre
la lista ENTONCES se desplaza y no elige nada; CUANDO se toca un producto ENTONCES lo elige; CUANDO
se reabre y se toca la opción vacía ENTONCES vacía el renglón. DADO un pedido más largo que su
espacio en el panel de la ventanilla CUANDO se arrastra ENTONCES se desplaza.

### AC-PLY-243 — Cada puesto en vertical *(verifica BR-PLY-094, BR-PLY-095)*

DADO 320×568, 390×844, 360×800, 430×932 y 820×1180 CUANDO se abre la computadora, el programa de tickets,
una nota de texto, una nota con imagen o la ventanilla ENTONCES cada una usa un lienzo de al menos
960 de ancho que llena la pantalla, y todo lo que se lee y se toca queda dentro de la pantalla y
fuera de la franja de arriba. DADO 390×844 ENTONCES ningún botón, renglón ni fila mide menos de 44 puntos
de lado y ningún texto menos de 16. DADO 390×844, 360×800 o 844×390, con el comprador hablando,
ENTONCES su diálogo, aun el más largo, entra entre la franja de arriba y Agarrar/Soltar sin
pisarlo, y a 390×844 se lee con 16 puntos. DADO el registro soltado mientras se desplaza
ENTONCES sigue desplazándose un rato. DADO 844×390 o 1180×820 sin modo táctil ENTONCES cada elemento está donde
estaba antes.

### AC-PLY-244 — Rotar no cierra ni borra *(verifica BR-PLY-094)*

DADO la computadora con unidades anotadas, el programa con un producto en un renglón o un diálogo
abierto, en apaisado CUANDO la pantalla pasa a vertical y vuelve ENTONCES sigue abierto, con lo
mismo cargado, y en apaisado cada elemento vuelve a su lugar.

### AC-PLY-245 — La X no tapa los títulos *(verifica BR-PLY-087)*

DADO el modo táctil en 1180×820 CUANDO se abre la computadora, también en la pantalla conjunta, o el
panel de la ventanilla ENTONCES cada letra del título queda fuera de la X y dentro de la pantalla, y
en el panel la cabecera acompaña al título. CUANDO se deja el modo táctil ENTONCES el título vuelve a
su lugar.

### AC-PLY-260 — Dos dedos con la copia del navegador *(verifica BR-PLY-085)*

DADO el modo Automático y un dedo que camina con el joystick CUANDO otro dedo desliza en la mitad
derecha y cada movimiento suyo llega también como movimiento del puntero ENTONCES el juego sigue en
modo táctil, el jugador camina y la vista gira. CUANDO un tercer dedo toca Agacharse ENTONCES se
agacha y sigue caminando. CUANDO se levantan todos los dedos y se mueve el mouse ENTONCES el modo
deja de ser táctil.

### AC-PLY-261 — Cada dedo mide su propio recorrido *(verifica BR-PLY-085, BR-PLY-084)*

DADO un dedo en el joystick y otro en la mitad derecha CUANDO el que gira se mueve y su movimiento
llega medido desde la posición del dedo del joystick ENTONCES la vista gira lo mismo que si ese
dedo se hubiera movido solo.

### AC-PLY-262 — Agacharse al alcance del pulgar *(verifica BR-PLY-089)*

DADO una pantalla de 844×390, 390×844, 412×915, 1180×820 o 820×1180 ENTONCES el centro de Agacharse
está en el tercio derecho y en la mitad de abajo. DADO 390×844 o 412×915 ENTONCES Agacharse está
sobre Interactuar y contra el borde derecho, y Agarrar/Soltar y Examinar quedan a su izquierda.

### AC-PLY-263 — Cuánto gira la vista en un paso *(verifica BR-PLY-096)*

DADO la perilla hacia adelante, o dentro de la zona muerta angular ENTONCES la vista no gira. DADO la
perilla apenas fuera de la zona muerta ENTONCES gira, poco. DADO la perilla a fondo a la derecha
durante un segundo ENTONCES la vista gira a la derecha la velocidad del giro al paso, y a la
izquierda lo mismo hacia el otro lado. DADO media inclinación ENTONCES gira la mitad. DADO la perilla
en diagonal hacia adelante ENTONCES gira hacia ese lado y menos que de costado. DADO la perilla
apenas antes del ángulo de retroceso ENTONCES gira; apenas después, o hacia atrás, ENTONCES no gira.
DADO el control suspendido ENTONCES no gira.

### AC-PLY-264 — Sólo el joystick de la pantalla lleva la vista *(verifica BR-PLY-096)*

DADO el modo táctil y un dedo que lleva la perilla a la derecha CUANDO pasa un paso ENTONCES la
vista gira a la derecha, y CUANDO en ese paso otro dedo desliza ENTONCES los giros se suman. DADO la
perilla hacia atrás ENTONCES la vista no gira. DADO la tecla de la derecha, o el joystick izquierdo
de un mando a la derecha, sin el dedo en el joystick de la pantalla ENTONCES la vista no gira y el
jugador se desplaza de costado como siempre.
DADO la perilla hacia adelante y la tecla de la derecha apretada a la vez ENTONCES la vista no gira.

### AC-PLY-265 — Cada línea toma el ícono de lo que usa *(verifica BR-PLY-097)*

DADO una línea de la referencia ENTONCES el botón de su gesto muestra el ícono del objeto que esa
línea usa: lo que se lleva, lo que se mira o el producto. DADO una línea del clic izquierdo y otra
del derecho ENTONCES cada botón muestra la de su gesto. DADO cualquier objeto ENTONCES Examinar
muestra el ojo, o volver.

### AC-PLY-266 — El ícono cambia en el local *(verifica BR-PLY-097)*

DADO la mira sobre una puerta ENTONCES Agarrar/Soltar muestra la puerta, sin cambiar de tamaño ni
de lugar. DADO la mano vacía sobre una caja de producto ENTONCES Agarrar/Soltar muestra la caja e
Interactuar, el producto. DADO la mopa mojada sobre una mancha ENTONCES Interactuar muestra la
mopa. DADO un comprador en la ventanilla y la mira sobre él ENTONCES Agarrar/Soltar muestra el
globo. DADO algo en examen ENTONCES Examinar muestra la flecha de volver, y CUANDO el examen
termina ENTONCES vuelve el ojo.

### AC-PLY-275 — La herramienta conserva su ícono *(verifica BR-PLY-097)*

DADO el balde o la mopa en la mira con la mano vacía, o en la mano, ENTONCES agarrarla y dejarla
muestran su ícono, igual que llenar, vaciar, verter, mojar, meter y limpiar. DADO la mopa en la mano y el
balde en la mira ENTONCES se ve la mopa. DADO un producto en la mano y el balde en la mira sin una
acción que lo use ENTONCES se ve el producto.

### AC-PLY-276 — La conversación conserva el globo *(verifica BR-PLY-097)*

DADO la mira sobre una persona ENTONCES hablar muestra el globo con cualquier cosa en la mano, y
entregar muestra la mano que entrega. CUANDO la conversación se abre y espera el gesto ENTONCES
el botón sigue con el globo.

### AC-PLY-277 — Un objeto, un ícono *(verifica BR-PLY-097)*

DADO una caja, un producto, un papel, una bolsa u otra cosa suelta ENTONCES agarrarla y dejarla
muestran el mismo ícono, y los de objetos distintos no se repiten. DADO una unidad de la góndola
o de su caja ENTONCES sacarla, meterla y dejarla muestran el producto.

### AC-PLY-278 — Frente al lector se ve el lector *(verifica BR-PLY-097)*

DADO un producto en la mano y la mira sobre el lector ENTONCES Agarrar/Soltar muestra el lector
de códigos de barras.

### AC-PLY-279 — Lo que se abre muestra lo que es *(verifica BR-PLY-097)*

DADO la mira sobre la caja registradora ENTONCES Agarrar/Soltar muestra el ticket; sobre la tapa
del contenedor, la bolsa; sobre la computadora, la mano; y sobre una puerta, la puerta. Abrir y
cerrar NO DEBEN mostrar la puerta sobre algo que no lo es.

### AC-PLY-280 — Tirar muestra lo tirado *(verifica BR-PLY-097)*

DADO algo en la mano y la mira sobre donde se tira ENTONCES se ve el ícono de lo que se tira, y
con la mano vacía sobre un tacho, la bolsa. DADO el router, el lector o la puerta de salida
ENTONCES se ve lo mirado aunque haya algo en la mano.

### AC-PLY-281 — Cada cosa que se levanta se conoce *(verifica BR-PLY-097)*

DADO cada objeto del almacén que se puede llevar en la mano ENTONCES se sabe si es balde, mopa,
caja, producto, papel, bolsa u otra cosa.

### AC-PLY-282 — Lo fijo dice qué es *(verifica BR-PLY-097)*

DADO la mira sobre una persona, el lector, un tacho, el contenedor, su tapa o una nota ENTONCES se
sabe qué es, además de la línea que ofrece.

### AC-PLY-283 — El paso va hacia adelante y la perilla gira *(verifica BR-PLY-096)*

DADO la perilla a fondo a un costado ENTONCES el paso va hacia adelante de la vista, sin
desplazamiento lateral, y no se detiene. DADO la perilla hacia adelante, o dentro de la zona muerta
angular ENTONCES el paso va derecho. DADO la perilla pasado el ángulo de retroceso ENTONCES el paso
es el de la perilla, sin cambios. DADO la perilla a fondo a un costado durante el tiempo que el
giro al paso del dominio tarda en dar el cuarto de vuelta ENTONCES la vista giró el cuarto de vuelta
y el jugador avanzó: dobló en curva, y ese tiempo es menor que un segundo.

### AC-PLY-284 — Con el joystick, el cuerpo avanza y no se corre de costado *(verifica BR-PLY-096)*

DADO el modo táctil y un dedo que lleva la perilla a la derecha CUANDO el jugador camina ENTONCES
avanza hacia adelante de su vista y no hacia su derecha. DADO la tecla de la derecha sin el dedo en el
joystick ENTONCES se desplaza hacia su derecha.

### AC-PLY-285 — El botón apretado brilla y se apaga de a poco *(verifica BR-PLY-099, BR-PLY-085)*

DADO un botón a la vista CUANDO un dedo lo aprieta ENTONCES su brillo sobresale del borde del botón
y está a la mitad o más de su intensidad. CUANDO el dedo se levanta ENTONCES a mitad de la duración
del brillo sigue a la vista, menos intenso que apretado, y al cabo de esa duración se apagó. Vale
para los botones de acción, la salida y el celular. La pausa, la persiana y las instrucciones lo
exceptúan: ocultan los controles en el acto, sin brillo.

### AC-PLY-286 — Al apretar vibra donde se puede *(verifica BR-PLY-099)*

DADO un botón a la vista CUANDO un dedo lo aprieta ENTONCES se pide una vibración de la duración del
dominio, una vez. DADO un navegador que no responde al pedido de vibrar ENTONCES apretar no da
error y todo lo demás funciona igual. DADO un navegador sin vibración, apretar tampoco da error:
esa cláusula es verificación manual en la build web, porque las suites no corren en un navegador.

### AC-PLY-287 — Los controles se funden *(verifica BR-PLY-099)*

DADO un botón de acción que deja de ofrecerse ENTONCES sigue a la vista, cada vez más transparente, y
al cabo de la duración del fundido se oculta. DADO uno que empieza a ofrecerse ENTONCES se ve cada
vez más opaco hasta la duración del fundido. Vale también para la salida, el joystick
flotante al apoyar y soltar el pulgar, y la indicación «DESLIZAR». La pausa, la persiana y las
instrucciones lo exceptúan: ocultan los controles en el acto. DADO que la persiana o las
instrucciones se van ENTONCES a mitad de la duración del fundido cada control que se ofrece, la
salida incluida, está a la vista y con una opacidad intermedia.

### AC-PLY-288 — Un control que se va no recibe toques *(verifica BR-PLY-099)*

DADO un botón de acción que dejó de ofrecerse y se está fundiendo CUANDO un dedo lo toca ENTONCES no
pasa nada, y el dedo no queda atado a él. DADO uno que vuelve a ofrecerse a mitad del fundido
ENTONCES continúa desde su transparencia de ese momento, sin pasar por transparente ni por opaco, y
recibe toques.

### AC-PLY-289 — Con la persiana o las instrucciones a la vista no se ve ningún control *(verifica BR-PLY-087)*

DADO el modo táctil CUANDO la persiana de la noche está cerrada, baja o anunciando la jornada ENTONCES
ningún control táctil se ve, tampoco el botón del celular. DADO el modo táctil CUANDO las
instrucciones del jefe están a la vista ENTONCES tampoco. CUANDO se van, los controles vuelven.

### AC-PLY-267 — El bloque de un menú va junto, centrado y con aire *(verifica BR-PLY-098)*

DADO 390×844 CUANDO se abre Configuraciones, la cuenta con sesión o la pausa, ENTONCES el aire de
arriba del bloque es igual al de abajo, ninguno mide menos que el aire de la vista en vertical
adentro del área segura y, donde hay «Volver», queda junto al contenido. DADO 360×640 con la letra al máximo ENTONCES el bloque entra en el área
segura con ese aire.

### AC-PLY-268 — Los pies de las lecturas dejan aire *(verifica BR-PLY-098)*

DADO 390×844 CUANDO se abre las instrucciones del jefe, las hipótesis, el epílogo o la pantalla de
final ENTONCES debajo de los botones del pie queda al menos el aire de la vista en vertical,
adentro del área segura.

### AC-PLY-300 — La decisión tiene tres casos *(verifica BR-PLY-100)*

DADO 390×844, con modo táctil y sin él, ENTONCES el diseño es el vertical. DADO 844×390 y 1180×820
con modo táctil ENTONCES es el apaisado táctil, y sin modo táctil el apaisado de escritorio. DADO
una pantalla cuadrada con modo táctil ENTONCES es el apaisado táctil. DADO un ancho o un alto que
no es positivo ENTONCES es el apaisado de escritorio. DADO 844×390 con modo táctil ENTONCES el
lienzo conserva la escala de 390×844; DADO 1180×820 ENTONCES
escala suavemente hasta el tope de 1,30 veces la escala de teléfono y da más lugar sin explotar.
DADO 667×375, 640×360, 915×340, 640×320 y 863×308
(también con densidad 2,625 y con el área segura de un teléfono con isla) ENTONCES rige la misma
escala, los objetivos de 44 puntos y la letra de lectura de 16 puntos se conservan, y DADO un lado
corto menor que el mínimo (320 puntos en vertical, 300 en apaisado táctil) ENTONCES el lienzo se
achica entero.

### AC-PLY-301 — En apaisado táctil se acierta y se lee *(verifica BR-PLY-100)*

DADO el modo táctil en 844×390 y en 1180×820 CUANDO se abre cada pantalla de la lista de BR-PLY-100
ENTONCES cada botón, fila, pestaña, casilla y barra que se toca mide al menos 44×44 puntos, cada
texto que se lee mide al menos 16 puntos, y nada queda fuera del área segura. DADO una lectura o
un puesto ENTONCES tampoco queda debajo de la franja de arriba de los controles táctiles. DADO la
misma pantalla en 1180×820 ENTONCES sus medidas no superan 1,30 veces las de 844×390.

### AC-PLY-302 — Lo que no entra se desplaza *(verifica BR-PLY-100, BR-PLY-093)*

DADO el modo táctil en 844×390 y una pantalla cuyo contenido no entra en el alto CUANDO se arrastra
el dedo hacia arriba ENTONCES el contenido se desplaza y sigue un rato al soltarlo, y los botones
principales de la pantalla no se mueven del pie.

### AC-PLY-303 — Cambiar de modo reacomoda sin perder lo cargado *(verifica BR-PLY-100)*

DADO una pantalla abierta en 844×390 en modo Automático y sin toques ENTONCES se ve con el diseño
de escritorio. CUANDO llega el primer toque, y cae sobre un botón, ENTONCES el botón se aprieta y,
al levantar el dedo, la pantalla pasa al diseño táctil sin cerrarse. CUANDO llega un clic del mouse
ENTONCES vuelve al diseño de escritorio. CUANDO se elige Táctil en Configuraciones ENTONCES las
pantallas abiertas cambian de diseño tras el aviso de carga de `BR-CFG-037` y conservan lo cargado.

### AC-PLY-304 — En apaisado de escritorio todo queda como estaba *(verifica BR-PLY-100)*

DADO 1920×1080, y 844×390 sin modo táctil, ENTONCES cada pantalla de la lista de BR-PLY-100 ocupa
el lienzo de Manada de 1920×1080 con la posición, el tamaño y la letra de siempre. DADO 390×844
ENTONCES nada cambia.

### AC-PLY-305 — Los puestos en apaisado táctil *(verifica BR-PLY-094, BR-PLY-095)*

DADO el modo táctil en 844×390 y en 1180×820 CUANDO se abre la computadora, el programa de
tickets, una nota con imagen o la ventanilla ENTONCES cada una usa el diseño de BR-PLY-094: todo lo
que se lee y se toca queda dentro de la pantalla y fuera de la franja de arriba, ningún botón,
renglón ni fila mide menos de 44 puntos de lado ni ningún texto menos de 16, y la imagen de la nota
entra entera. DADO las cantidades anotadas del registro, un producto en un renglón del ticket y un
diálogo abierto CUANDO el modo de entrada pasa de Táctil a Teclado y mouse y vuelve ENTONCES
siguen abiertos, con lo mismo cargado.

### AC-PLY-306 — Los menús y las lecturas dejan aire en apaisado táctil *(verifica BR-PLY-098)*

DADO el modo táctil en 844×390 CUANDO se abre el menú de pausa, Configuraciones, las instrucciones
del jefe, las hipótesis, el epílogo o la pantalla de final ENTONCES arriba y abajo del bloque queda
al menos el aire del diseño táctil, adentro del área segura, y donde el bloque no entra ocupa el
alto sin perder ese aire. DADO 915×340 CUANDO se abre la pantalla de final ENTONCES sus dos botones
van lado a lado en una fila y debajo queda al menos ese aire. DADO las hipótesis, el epílogo y la
pantalla de final en 1180×820 ENTONCES lo que se lee queda centrado y no mide más de un ancho de
lectura. DADO las instrucciones del jefe en 1180×820 ENTONCES su texto no mide más de un ancho de
lectura.

### AC-PLY-307 — Las listas en apaisado táctil se reparten en dos zonas *(verifica BR-PLY-101)*

DADO el modo táctil en 863×308, 915×340, 915×412, 844×390 y 1180×820 CUANDO se abre Logros ENTONCES
las tres secciones quedan como una lista vertical a la izquierda y «Volver» abajo a la derecha dentro
de la solapa del pie del marco como en escritorio, no hay flechas ni puntos, las pistas y los logros
se ven en dos o tres columnas según el ancho, nada toca los bordes del área segura y tocar una
sección la muestra. CUANDO se abre Configuraciones ENTONCES las filas empiezan en el margen de la
izquierda, «Volver» queda abajo a la derecha dentro de la solapa del pie del marco como en escritorio
y ninguna fila mide más que un ancho de lectura. CUANDO se abre la pantalla de controles ENTONCES sus
tres pestañas forman una lista a la izquierda, «Volver» queda abajo a la derecha dentro de la solapa
del pie sin pisar la línea del pie, y la lista de controles queda a la derecha, dentro de los márgenes.

### AC-PLY-308 — Los bordes llegan a un píxel y los botones no se estiran *(verifica BR-PLY-101)*

DADO el modo táctil en 915×340, 915×412, 844×390 y 1180×820 CUANDO se abre el menú de inicio, la
pausa, la cuenta, Logros o Configuraciones ENTONCES el borde de cada botón y de cada campo mide al
menos un píxel de la pantalla, y cada botón de la pausa y de la cuenta no mide más que un ancho de
lectura. DADO 1920×1080 sin modo táctil ENTONCES el borde es el del tema de siempre.

### AC-PLY-309 — La referencia de la mopa sobre el balde sigue el estado del agua *(verifica BR-PLY-035, BR-PLY-036)*

DADO la mopa en la mano y el balde vacío enfocado CUANDO se consulta la referencia de controles
ENTONCES la línea primaria es Meter, no hay línea secundaria y no dice Mojar ni Dejar. DADO la mopa
en la mano y el balde con agua (sola o teñida) enfocado ENTONCES la línea primaria es Meter y la
secundaria es Mojar. Consultar no muta la mano, el balde ni la mopa.

### AC-PLY-310 — Con la mano vacía y la mopa adentro cada objetivo responde Agarrar *(verifica BR-PLY-035, BR-PLY-036, BR-PLY-012)*

DADO la mano vacía y la mopa dentro del balde CUANDO la mira enfoca la mopa ENTONCES ofrece Agarrar
y el primario saca sólo la mopa a la mano, dejando el balde donde estaba. CUANDO la mira
enfoca el balde ENTONCES ofrece Agarrar y el primario levanta el balde junto con la mopa adentro.

### AC-PLY-311 — En un estante del depósito la caja queda con la etiqueta al pasillo *(verifica BR-PLY-018)*

DADO una caja contenedora en la mano y un estante del depósito que no sea de piso —de las estanterías
centrales o de la estantería del fondo— CUANDO el jugador la suelta mirándolo de frente, casi
paralelo al pasillo o en diagonal justo a 45° de la normal del estante ENTONCES la caja queda derecha
y alineada con el estante, con sus caras rotuladas mirando al pasillo de esa estantería, igual que
las cajas que nadie movió. SI el giro nuevo cambia la huella y la caja no entra justo en el punto
apuntado, ENTONCES busca el lugar cercano sobre el mismo estante y, si tampoco entra, queda en el
piso al lado del jugador con el giro horizontal con que se la llevaba.

### AC-PLY-312 — Sobre otra caja copia su giro *(verifica BR-PLY-018)*

DADO una caja contenedora en la mano y otra caja contenedora apoyada en un estante del depósito
—derecha o ya girada de costado— CUANDO el jugador la suelta sobre la tapa de la caja de abajo
ENTONCES la caja de arriba queda con el mismo giro que la de abajo.

### AC-PLY-313 — En el piso, sobre otros muebles y con bidones se conserva el giro actual *(verifica BR-PLY-018)*

DADO una caja contenedora en la mano CUANDO el jugador la suelta en el piso o sobre algo a ras del
piso ENTONCES conserva el giro horizontal con que se la llevaba; CUANDO la suelta sobre un mueble
que no es un estante del depósito ENTONCES queda derecha en el cuarto de vuelta más cercano al giro
horizontal con que se la llevaba. DADO un bidón de jabón en la mano CUANDO el jugador lo suelta sobre
un estante del depósito ENTONCES conserva el giro derecho en el cuarto de vuelta más cercano al que
traía en la mano, sin alinearse por etiqueta.

### AC-PLY-314 — Los controles táctiles tienen tope en pantallas grandes *(verifica BR-PLY-089)*

DADO el modo táctil en una pantalla con lado corto mayor al tope (768×1024, 1024×768, 820×1180,
1180×820, 1280×720 y 1920×1080) CUANDO se acomodan los controles ENTONCES cada botón, el joystick,
la pausa y el celular miden como mucho 1,30 veces su tamaño en 390×844 —Interactuar 127 puntos,
joystick 189 y pausa 66— y conservan la disposición en las esquinas, con Agacharse en el tercio
derecho y la mitad inferior. DADO una pantalla con lado corto hasta el tope (360×640, 390×844,
430×932, 844×390 y un celular apaisado muy bajo como 863×308) CUANDO se acomodan los controles
ENTONCES miden en proporción al lado corto sobre 430, sin salto en el borde exacto de 507 puntos de
lado corto, y en 390×844 ningún botón mide menos de 44 puntos. El recorrido del deslizar para mirar
sigue medido sobre el lado corto.

### AC-PLY-315 — La letra del subtítulo y del diálogo táctil usa el mismo tope *(verifica BR-PLY-082, BR-PLY-089)*

DADO el modo táctil en pantallas grandes (768×1024, 1024×768, 820×1180, 1180×820, 1280×720 y
1920×1080) CUANDO se muestra un subtítulo o el diálogo del comprador —en la ventanilla o en el
texto de entrega— ENTONCES su letra usa el mismo tope que los controles: 24 puntos en el subtítulo
y unos 23,7 puntos en el diálogo en 1920×1080 táctil, sin superar 1,30 veces su tamaño en 390×844.
CUANDO se gira la tablet con un subtítulo visible ENTONCES su zona y su letra se recalculan en el
mismo cuadro. CUANDO se pasa al modo de escritorio en 1920×1080 ENTONCES la letra vuelve a la del
diseño de escritorio.

### AC-PLY-316 — En tablet vertical el subtítulo recupera alto *(verifica BR-PLY-082, BR-PLY-089)*

DADO una tablet vertical en modo táctil (768×1024 y 820×1180) CUANDO se calcula la zona libre del
subtítulo entre la franja de arriba y la reserva de abajo ENTONCES ocupa al menos el 50 % del alto
de la pantalla (unos 54 % en 768×1024 y unos 60 % en 820×1180). DADO un celular vertical (360×640,
390×844 y 430×932) ENTONCES la proporción de esa zona no cambia.

### AC-PLY-317 — El lienzo táctil escala suave hasta 1,30× en pantallas grandes *(verifica BR-PLY-100)*

DADO el modo táctil en 390×844 y 844×390 ENTONCES la escala del lienzo táctil conserva `1/3`
(texto de al menos 16 puntos y botones de al menos 44×44 puntos). DADO 820×1180, 1180×820 y
1920×1080 ENTONCES esa escala sube suavemente hasta `1,30 / 3`, reduciendo el lienzo lógico en
lugar de dejarlo clavado en `1/3`.

### AC-PLY-318 — Los chaflanes no se estiran ni pisan títulos ni botones *(verifica BR-PLY-101)*

DADO Logros, Controles, Configuraciones y Pausa en modo táctil a 390×844, 844×390, 820×1180,
1180×820 y 1920×1080 ENTONCES el chaflán de las cabeceras y pies con solapa escala en proporción
al alto y no pisa el título ni el botón «Volver».

### AC-PLY-319 — Logros alinea la barra de scroll y acota el ícono bloqueado *(verifica BR-PLY-101)*

DADO Logros en apaisado táctil a 844×390, 1180×820 y 1920×1080 ENTONCES el borde derecho del área
desplazable coincide con el borde derecho de «Volver», su borde inferior termina encima de «Volver»
con aire, y las celdas e íconos bloqueados de la grilla conservan un alto acotado y proporcionado.

### AC-PLY-320 — La pantalla de carga usa el diseño de escritorio en apaisado y el vertical sólo en vertical *(verifica BR-PLY-101)*

DADO la pantalla de carga en modo táctil a 844×390, 1180×820 y 1920×1080 ENTONCES usa exactamente
el mismo diseño de escritorio que sin modo táctil en esa misma resolución (mismas posiciones,
tamaños, tipografías y adornos, sin marca visible, con barras sin estiramiento horizontal y
escalado proporcional dentro del área segura sin recortes ni solapamientos). DADO la pantalla de
carga en vertical a 390×844 y 820×1180 ENTONCES conserva el diseño vertical con la marca en el
arranque, barra y textos agrandados, detalle en varios renglones y los puntos alineados sin pisar
la barra superior ni el chaflán.

### AC-PLY-321 — Instrucciones y Pausa se centran y acotan su ancho en pantallas anchas *(verifica BR-PLY-101)*

DADO las instrucciones del jefe en apaisado táctil a 1180×820 y 1920×1080 ENTONCES el conjunto
completo (retrato, diálogo, barra de progreso y botones) queda centrado dentro de un ancho máximo
coherente, sin hueco vacío entre el retrato y el diálogo. DADO el menú de pausa en apaisado táctil
a 844×390, 1180×820 y 1920×1080 ENTONCES el marco (cabecera, opciones y pie) acota su ancho útil
centrado y deja aire vertical cómodo entre los cuatro botones y las líneas superior e inferior.

### AC-PLY-322 — Con un jabón sobre el balde, Vertir es del secundario *(verifica BR-PLY-012, BR-PLY-035, BR-PLY-036)*

DADO un jabón en la mano y el balde con agua sin jabón enfocado CUANDO se consulta la referencia
ENTONCES la línea primaria es Dejar y la secundaria es Vertir. CUANDO se hace el secundario ENTONCES
el agua se tiñe de ese jabón y el jabón sigue en la mano. DADO el mismo caso CUANDO se hace el
primario ENTONCES el agua no se tiñe y el jabón se deja.

### AC-PLY-323 — En modo táctil, Meter va en Agarrar/Soltar y Mojar o Vertir en Interactuar *(verifica BR-PLY-035, BR-PLY-036, BR-PLY-089)*

DADO el modo táctil y la mopa en la mano frente al balde vacío ENTONCES Agarrar/Soltar se ve e
Interactuar no. DADO el balde con agua ENTONCES se ven los dos. DADO un jabón en la mano frente al
balde ENTONCES se ven los dos. DADO la mopa en la mano frente al inodoro ENTONCES se ve
Agarrar/Soltar e Interactuar no.

## No objetivos

- Esta capacidad NO decide qué esconde un objeto: eso es de
  [`investigation`](../investigation/investigation.md).
- Esta capacidad NO cuenta unidades ni repone: eso es de
  [`store-stock`](../store-stock/store-stock.md).
- Esta capacidad NO lee el teclado ni el mouse. Recibe la entrada ya traducida a números, y el
  nombre del control de cada gesto ya traducido a texto.
- Esta capacidad NO asigna ni reasigna los controles: la referencia lee la asignación vigente.

## Contratos

- **Entrada:** el vector de movimiento, el delta del mouse, la inclinación del joystick derecho, el yaw del arranque, los candidatos
  que el rayo encontró, el objeto que se quiere agarrar, la superficie que la mira toca, los
  casilleros vacíos y ocupados de cada producto, los segundos del cuadro y el nombre del control
  asignado a cada gesto; el tamaño de la pantalla; la acción primaria o secundaria y el contexto declarado del par
  mano/objetivo, independiente del resultado del intento; la vigencia del comprador, el
  estado de su conversación y su figura animada visible para foco, contorno e interacción directa;
  si las acciones de agacharse y de correr están apretadas, y en modo táctil dónde está cada dedo y si la
  partida ya giró la vista deslizando.
- **Salida:** la velocidad, los dos ángulos de la vista, su altura, qué está enfocado y si cambió, qué se
  lleva en la mano, qué casillero lleva el contorno, el motivo de cada rechazo, el ángulo de
  la hoja, el aviso de cada gesto sobre una puerta, el efecto de un uso y las líneas de la
  referencia de controles, y el impulso que recibe cada unidad de producto que el jugador toca
  en el piso.
- **Falla:** los dos rechazos de agarrar; soltar con las manos vacías no devuelve nada; un uso no
  declarado no tiene efecto; con algo que no es una unidad en la mano, ningún casillero vacío se
  enfoca; un gesto sin control con nombre no da línea en la referencia.

## Señales

- El objetivo enfocado y perdido, el objeto agarrado y soltado, el agarre rechazado, y la
  referencia de controles cuando cambia.

## Dependencias

- [`settings`](../settings/settings.md) (consume): si el juego está en modo táctil (BR-CFG-037).
- [`counter-service`](../counter-service/counter-service.md) (consume y alimenta): el lector
  recibe lo sostenido y contesta lectura o rechazo; imprimir entrega un papel levantable y
  usarlo sobre el inodoro publica su descarte; si el programa es manual, el lector no está.
  La vigencia de la persona y el estado de atención deciden hablar o entregar; terminar el
  diálogo devuelve automáticamente la vista y el movimiento, salvo el control tomado por el cierre.
- [`shift-cycle`](../shift-cycle/shift-cycle.md) (consume): las obligatorias declaradas que
  enumera la nota de tareas y el permiso actual para salir por la entrada durante la prueba.

- [`store-cleanup`](../store-cleanup/store-cleanup.md) (alimenta y consume): qué se lleva en la
  mano decide si se puede limpiar; si un tacho conserva su bolsa decide si el primario ofrece
  extracción.
- [`investigation`](../investigation/investigation.md) (alimenta y consume): qué objeto se
  examina; la apertura del celular suspende el cuerpo conservando lo que se lleva en la mano.
- [`store-stock`](../store-stock/store-stock.md) (consume y alimenta): qué casilleros de cada
  producto están vacíos y cuáles ocupados; el clic sobre un casillero le pide colocar la unidad
  de la mano o agarrar la que está puesta; cuántas unidades tiene una caja del depósito decide
  si se puede sacar o meter.

## Preguntas abiertas

- **OQ-PLY-001 — ¿La segunda mano entra alguna vez?**
  - Por qué sigue abierta: subir las manos a 2 acorta los viajes de sacar la basura, y eso es
    una decisión de balance que nadie tomó.
  - Decide: el dueño del repo, jugando.
  - Bloquea: nada. Movería `BR-PLY-007` y el tercer criterio de
    [`store-cleanup`](../store-cleanup/store-cleanup.md).

- **OQ-PLY-003 — ¿Cuánto margen deja asomarse alrededor del marco?**
  - Por qué sigue abierta: la ficha dice «casi completamente» y no fija un margen.
  - Decide: game design.
  - Bloquea: nada; mientras se decide, los bordes visibles llegan a ambos límites de pantalla
    en el eje que limita (BR-PLY-027).

- **OQ-PLY-004 — ¿Qué condición geométrica decide la estabilidad de cualquier apoyo parcial?**
  - Por qué sigue abierta: GJ-52 decide el resultado de dos encuadres, pero no fija un umbral
    de huella ni una regla general para todos los bordes. El soporte de un punto no la decide.
  - Decide: el dueño del repo con game design, sobre la reproducción y las medidas de los apoyos.
  - Bloquea: introducir un umbral general de estabilidad no decidido; si corregir el caso de
    góndola requiere ese umbral, bloquea su implementación hasta resolverlo. No cambia los
    resultados concretos de BR-PLY-040 ni los apoyos válidos existentes.

- **OQ-PLY-005 — ¿Cuánto frena una caja que se puede correr?**
  - Por qué sigue abierta: el diseño pide que frene la hoja y no fija cuánto. Cualquier número
    es balance y nadie lo decidió.
  - Decide: el dueño del repo, jugando.
  - Bloquea: nada. Mientras se decide rige un factor provisional entre 0 y 1, exclusivos.

- **OQ-PLY-006 — ¿Cuánto se corre una unidad pateada?**
  - Por qué sigue abierta: el diseño pide que se corra «un poco» y no fija la fracción de la
    velocidad del jugador. Hoy es un valor provisional del dominio.
  - Decide: el dueño del repo, jugando.
  - Bloquea: nada; mientras se decide, la unidad se corre menos que el alcance de la mira
    (BR-PLY-052).

- **OQ-PLY-007 — ¿Cuánto acelera correr con peso, con un bidón o una caja pequeña, o agachado?**
  - Por qué sigue abierta: el diseño pide que acelere «poco», y no fija el multiplicador. Hoy es un
    valor provisional del dominio.
  - Decide: el dueño del repo, jugando.
  - Bloquea: nada; mientras se decide, es mayor que uno y menor que el de correr sin peso
    (BR-PLY-061).

- **OQ-PLY-008 — ¿Cómo se deja el charco de agua con el dedo?**
  - Por qué sigue abierta: el charco (BR-CLN-024) sale del secundario sobre piso despejado, y la
    referencia no nombra ese gesto. En modo táctil Interactuar no se ve ahí.
  - Decide: el dueño del repo.
  - Bloquea: nada; el charco no cambia tareas ni penalizaciones.
