---
schema_version: 1
capability_id: CAP-SUB
status: ratified
owner: por definir
provenance: fichas «Subtítulos», «5. Formas de interacción con objetos», «Interfaces virtuales durante la jornada» y «8. Tarea: Reposición»; columnas «Subtítulo al examinar» de las bases «Productos y cajas contenedoras» y «Otros objetos interactuables»; decisiones de #376; exención de bolsa, producto vencido, ticket y pista de #516; cuartito de limpieza de #541; texto provisorio del depósito trabado de #574; útiles fuera del contenedor de #552, ficha «Subtítulos» revisada el 2026-10-21; pensamiento de la primera pista de #714, ficha «Subtítulos» revisada el 2026-10-30; pensamiento sin luz de #689, ficha «Subtítulos» leída el 2026-11-03; subtítulos de las manchas de #457, ficha «Limpieza» revisada el 2026-10-20; renglones y ancho de #626, ficha «Subtítulos» revisada el 2026-11-03; pensamiento de la primera pista por canal de #762, ficha «Subtítulos» leída el 2026-11-03; router del wifi de #690, fichas «Subtítulos» y «Objetos interactuables» leídas el 2026-11-04; la fila «Palanca» de «Objetos interactuables», de #790; la fila «Llave» de «Objetos interactuables», de #810; cajas del proveedor de #788, fichas «Objetos interactuables» leídas el 2026-11-04; un texto por vez y cola de pensamientos con la ventanilla abierta (#1039, 2026-12-21); mopa berreta sólo al secarse en la mano y sin reemplazar otro texto ni diálogo (#1040, 2026-12-21)
---

# Capacidad: los subtítulos

## Propósito

Decir con una línea de texto qué piensa el protagonista de lo que mira o de lo que lleva. Lo
único que tiene que hacer bien es **no costar ni revelar**: el subtítulo nombra el objeto sin
detener al jugador y sin entregar lo que el objeto esconde.

## Lenguaje de la capacidad

| Término | Significado acá | Evitar |
|---|---|---|
| **Línea de subtítulo** | la única línea de texto abajo al centro de la pantalla donde se lee lo que piensa el protagonista | leyenda, caption |
| **Subtítulo** | el texto que muestra la línea de subtítulo en un instante | mensaje, aviso |
| **Renglón** | cada tramo de un subtítulo entre dos saltos de línea. La línea de subtítulo puede tener varios | línea (es la del cuadro entero) |
| **Pensamiento** | un subtítulo temporal: se ve entero un tiempo y después se desvanece | aviso, notificación |
| **Texto al examinar** | lo que dice un objeto cuando se pide examinarlo. Sale de la ficha, no de la revelación | descripción, revelación |
| **Examen** | el de `investigation`: lo que se lleva en la mano, delante de la cámara, hasta pulsar otra vez la tecla de examinar | observación, inspección |
| **Lo fijo** | un objeto interactuable que no se levanta: un artefacto, una puerta, una nota pegada, un mueble | decorado, estático |

## Comportamiento normativo

### BR-SUB-001 — Una sola línea, un subtítulo por vez

El sistema DEBE mostrar los subtítulos en una sola línea de subtítulo, abajo al centro de la
pantalla. CUANDO llega un subtítulo nuevo con la ventanilla cerrada y sin una cola de pensamientos
en reproducción, el sistema DEBE reemplazar al que se ve. Dos subtítulos NO DEBEN verse a la vez, y
un subtítulo y un diálogo de la ventanilla NO DEBEN verse a la vez.

### BR-SUB-002 — Con las manos vacías, la E piensa

CUANDO el jugador pide examinar con las manos vacías y la mira sobre un objeto interactuable con
texto al examinar, el sistema DEBE mostrar ese texto como pensamiento. Vale para un levantable,
para lo fijo y para una caja del depósito apoyada. El gesto NO DEBE arrancar un examen, retener
al jugador, mover el objeto ni cambiar lo que hay en la mano.

### BR-SUB-003 — Sin texto, la línea no cambia

SI no hay nada en la mira, o lo que se mira no tiene texto al examinar, ENTONCES la E con las
manos vacías NO DEBE cambiar la línea de subtítulo. Un pensamiento que ya se ve sigue su curso.

### BR-SUB-004 — Cuánto dura un pensamiento

El sistema DEBE mostrar un pensamiento entero durante `D(n) = máx(2; 1,5 + n / 25)` segundos
reales, con `n` la cantidad de caracteres de su texto. Los espacios y los signos cuentan, y una
letra con tilde cuenta uno. Después DEBE desvanecerlo en 0,5 segundos reales, sin subir nunca
la opacidad. Al llegar a `D(n) + 0,5` segundos, o pasarse, la línea DEBE quedar vacía.

Desde 13 caracteres, un texto más largo dura estrictamente más. Hasta 12, el piso de 2 segundos
iguala a todos.

CUANDO llega otro pensamiento con uno visible, aunque sea el mismo texto, el sistema DEBE
empezarlo entero con su propia duración. Los tiempos NO DEBEN sumarse.

Los dos valores los decidió el diseño como aproximados, y se corrigen con el testing del juego.

### BR-SUB-005 — El examen deja el texto fijo

CUANDO arranca el examen de lo que se lleva, el sistema DEBE mostrar su texto al examinar y
mantenerlo entero mientras dure el examen. El texto NO DEBE desvanecerse, aunque pase más que
el pensamiento más largo. Reemplaza a un pensamiento visible (BR-SUB-001). CUANDO termina el
examen, el sistema DEBE vaciar la línea en ese mismo cuadro.

### BR-SUB-006 — Otra interfaz o la pausa no piensan

MIENTRAS otra interfaz tiene el control —una nota, la computadora, la caja registradora, la
ventanilla, el celular— o la pausa está abierta, la E NO DEBE mostrar un subtítulo. MIENTRAS la
pausa está abierta, el tiempo de un pensamiento NO DEBE correr: reanudar lo retoma donde quedó,
también mientras se reproduce una cola de pensamientos.

CUANDO se abre la ventanilla con un comprador hablando, el sistema DEBE vaciar la línea de
subtítulo en ese mismo cuadro; el subtítulo que estaba visible NO DEBE volver a mostrarse. MIENTRAS
la ventanilla está abierta, los pensamientos comunes que llegan NO DEBEN mostrarse y DEBEN quedar
encolados en orden de llegada (FIFO), también si el mismo pensamiento llega más de una vez.
`MOPA_BERRETA` NO DEBE mostrarse sobre el diálogo ni entrar en la cola: su regla propia queda en
BR-SUB-014.

CUANDO se cierra la ventanilla —porque termina la conversación inicial o la despedida, el
comprador vence o se cierra el turno—, el sistema DEBE mostrar el primer pensamiento encolado.
Cada siguiente DEBE mostrarse recién cuando el anterior terminó su tiempo y su desvanecido y la
línea quedó vacía; ninguno DEBE pisar a otro. MIENTRAS la cola se está reproduciendo, un
pensamiento común nuevo DEBE agregarse al final de la cola sin pisar al que se ve. Un pensamiento
encolado con lugar (BR-SUB-015) DEBE medir su distancia desde donde está el jugador al mostrarse.

CUANDO cierra la jornada, termina la partida o se abre la jornada siguiente, la cola DEBE quedar
vacía y ninguno de sus pensamientos DEBE mostrarse después. CUANDO la ventanilla está cerrada y
la cola está vacía, un pensamiento nuevo se muestra como hoy y reemplaza al que se ve
(BR-SUB-001).

### BR-SUB-007 — La jornada nueva abre con la línea vacía

CUANDO se abre una jornada, el sistema DEBE vaciar la línea de subtítulo. Un pensamiento a
medio desvanecer y el texto fijo de un examen NO DEBEN pasar a la jornada nueva.

### BR-SUB-008 — El subtítulo no es la revelación

El texto al examinar DEBE salir de las tablas de esta capacidad, y NUNCA de la revelación del
objeto. Mostrarlo NO DEBE registrar un hallazgo (BR-INV-001). Lo que revela algo no levantable
sigue su regla (BR-INV-017), y el subtítulo sale igual.

### BR-SUB-009 — Lo que dice cada producto

Cada producto del catálogo DEBE tener un subtítulo asociado a su identidad. Cada unidad DEBE
elegir el subtítulo de su producto. La tabla conserva la redacción de referencia, que es contenido
editable y NO DEBE formar parte de la identidad. Los nombres de productos salen del catálogo.

| Producto del catálogo | Texto al examinar |
|---|---|
| Zucarachas | Una caja de cereal Zucarachas. |
| Frotlups | Una caja de cereal Frot Lups. |
| Coracola | Una lata de Pura-Cola. |
| Marranos | Una lata de atún Marranos. |
| Arvejas | Una lata de arvejas Arvecor. |
| Mayonchis | Un paquete de Mayonchis. |
| Jorgillata | Un alfajor Jorgillata. |
| Marolini | Una caja de fideos Marolini. |
| Uakas | Una caja de fideos Uakalas. |
| Saladik | Una caja de Saladick. |
| Pepitos | Una caja de galletitas Pepito. |
| Oremos | Una caja de galletitas Oremos. |
| Donsaturados | Un paquete de Don Saturados. |
| Petisas | Un paquete de galletitas Petisas. |
| Macumbas | Un paquete de galletitas Macumbas. |
| Prongles | Un tubo de papitas Progres. |
| Laysntt | Un paquete de papitas Laysnnt. |
| Chisitos | Un paquete de Chisitos. |
| Durextra | Una caja de preservativos Durextra. |
| Duronga | Una caja de preservativos Duronga. |
| Actroncito | Una caja de medicamentos Actroncito. |
| Burbaloo | Una caja de chicles Burbaloo. |
| Flinpuf | Una caja de caramelos Flim Pof. |
| Malbardo | Un paquete de cigarrillos Malbardo. |
| Amargadito | Una caja de yerba Amargadito. |
| Cindolor | Una caja de chocolatada Cindolor. |
| Cosa de Maní | Una barra de Cosa de Maní. |
| Feel Ricky Fort | Una caja de barritas Feel Ricky Fort. |
| Fernet God | Una botella de Fernet God. |
| Oaaaa | Una caja de jugo Oaaaa. |
| Terminator | Una caja de vino Terminator. |

### BR-SUB-010 — Lo que dicen los útiles, las bolsas y lo fijo

Cada objeto de la tabla DEBE elegir su subtítulo por identidad, con texto no vacío. La redacción
es contenido editable, como en BR-SUB-009. Todas las instancias
de un mismo objeto DEBEN decir el mismo texto: los dos inodoros, los dos lavatorios, cada nota
con el mismo contenido, y el cuerpo y la tapa del contenedor.

| Objeto | Texto al examinar |
|---|---|
| Mopa | Una mopa para limpiar las manchas del local. |
| Balde | Un balde para hacer las mezclas con los jabones. |
| Jabón azul | Un bidón de jabón azul, marca “2”.<br>Sirve para manchas de humedad. |
| Jabón rosa | Un bidón de jabón rosa, marca “H”.<br>Sirve para manchas de... para manchas marrones. |
| Jabón amarillo | Un bidón de jabón amarillo, marca “O”.<br>Sirve para manchas de polvo. |
| Cada bolsa de basura | Una bolsa de basura. |
| Colilla | Una colilla de cigarrillo. Qué raro… |
| Documento impreso | Una especie de… ¿nota impresa? |
| Llave | Una llave… ¿será? |
| Palanca | Una palanca que se usó<br>para abrir las cajas de madera. |
| Inodoro | Un inodoro. Enrique me pidió encarecidamente<br>que no tire papel en él, porque se tapa. |
| Lavatorio | Un lavatorio. Acá puedo cargar el balde. |
| Nota de jabones y manchas | Una nota explicando qué jabón usar<br>para cada tipo de mancha. |
| Nota de instrucciones de limpieza | Una nota que explica cómo usar<br>los elementos de limpieza. |
| Nota de no tirar papel | “Por favor, no tirar papel en el inodoro” |
| Nota de tareas a realizar | Una lista de las tareas que me dejó Enrique. |
| Nota del local ordenado | Una nota sobre el correcto orden del local.<br>Enrique es medio insoportable con eso… |
| Router | El router del WiFi. Anda más o menos. |
| Computadora | Una computadora medio vieja. El único programa<br>que tiene es el registro de productos vendidos. |
| Caja registradora | La caja registradora. Acá puedo hacer<br>los tickets para los compradores. |
| Lector | El lector de código de barras. Si le paso un producto,<br>lo va a anotar en el programa de la caja. |
| Entrada principal | La entrada principal al local. Queda cerrada<br>con llave durante el turno nocturno. |
| Puerta del jefe | Esta puerta lleva a la “oficina” de Enrique.<br>Así le dice él. Siempre queda cerrada. |
| Puerta del cuartito, trabada | Acá guardan las cosas de limpieza. Está cerrado con llave. |
| Portón del depósito | Un portón que da a la calle. |
| Caja de cartón del proveedor | Esta debe ser una de las cajas en las que Hernán<br>trajo los productos que necesitábamos. |
| Caja de madera | El Fernet God viene en estas cajas de madera.<br>No sé para qué las pasamos a una de cartón.<br>Debe ser un toc de Enrique, no me cabe duda. |
| Contenedor de basura | Un contenedor de basura. |
| Tacho del local | Un tacho de basura para los compradores diurnos. |
| Tacho del escritorio | Un tacho de basura para nosotros,<br>los empleados. |
| Tacho del baño | El tacho de basura del baño.<br>Mejor ni mirar lo que tiene adentro. |

Las puertas interiores, las puertas de las heladeras, la ventanilla, el comprador, la góndola y
las manchas NO DEBEN tener texto al examinar. La excepción es la puerta del
cuartito mientras está trabada (BR-PLY-020 de
[`player-actions`](../player-actions/player-actions.md)): DEBE decir su texto en las
jornadas que la traban, y callar en las demás.

Un tacho DEBE decir su texto con bolsa o sin bolsa. Examinarlo NO DEBE retirar ni cambiar su
bolsa.

### BR-SUB-011 — El ticket dice qué tiene

El subtítulo del ticket DEBE presentar cada producto con su cantidad y su nombre del catálogo.
Los productos DEBEN ir en el orden en que aparecen por primera vez en los renglones. La redacción
actual usa «Un ticket de compra por », separa con «, » y antepone « y » al último de varios productos.

El ticket DEBE conservar su identidad y un resumen ordenado de identidades de producto y cantidades.
La redacción que presenta ese resumen es editable; cambiarla NO DEBE cambiar el resumen ni su orden.

### BR-SUB-012 — La caja dice cuántas tiene, apoyada o en la mano

El texto al examinar de una caja del depósito DEBE ser el de BR-STK-031, con la caja apoyada y
con la caja en la mano. Con la caja apoyada es un pensamiento (BR-SUB-002); en la mano queda
fijo durante el examen (BR-SUB-005).

### BR-SUB-015 — Alejarse acorta el pensamiento

Sólo un pensamiento asociado a un objeto y el texto de una entrega del comprador (BR-CTR-050)
DEBEN tener un lugar: el del objeto examinado con las manos vacías, o el de la figura del
comprador en la ventanilla en el momento de decir el texto. MIENTRAS el jugador sigue a menos de
0,75 metros más lejos de ese lugar que cuando apareció el pensamiento, o a menos de 3 metros si
el texto es de una entrega del comprador (margen decidido por el usuario en el QA del
30/10/2026), éste DEBE durar lo de BR-SUB-004. Un aviso de una acción o del estado del jugador NO
DEBE tener anclaje espacial, y DEBE durar siempre lo de BR-SUB-004 aunque el jugador camine. Esto incluye los gestos de
BR-SUB-013, la mopa que se seca de BR-SUB-014 y la primera pista de BR-SUB-016. CUANDO el texto tiene un lugar y el jugador
se aleja más que eso, DEBE empezar a desvanecerse en ese momento, en los mismos 0,5 segundos,
salvo que ya se estuviera desvanecido. Volver a acercarse NO DEBE devolverle la opacidad. El
texto fijo del examen NO DEBE acortarse. Un texto nuevo DEBE medir desde su propio lugar y desde
la distancia a la que el jugador estaba al decirlo, también si ya estaba lejos. El lugar de una
entrega NO DEBE moverse si el comprador se va con el texto visible, y un aviso o un pensamiento
que la reemplaza NO DEBE heredar su lugar ni su margen, y al revés.

### BR-SUB-013 — Los gestos que salen mal piensan

CUANDO un gesto da uno de estos resultados, el sistema DEBE mostrar su pensamiento (BR-SUB-002),
identificado por un ID estable. Ninguno cambia el resultado del gesto. La redacción de la tabla
es contenido editable: cambiarla NO DEBE cambiar la identidad ni la condición que elige el pensamiento.

| Gesto | ID | Pensamiento |
|---|---|---|
| Tirar al contenedor algo que no es una bolsa de basura, un producto vencido, un ticket ni una pista | `MALA_IDEA` | Me parece que eso fue una mala idea… |
| Tirar al contenedor una caja del depósito, que no entra | `CAJA_EN_EL_CONTENEDOR` | Enrique me pidió que no tirara las cajas<br>de productos, ni siquiera las vacías. |
| Tirar al contenedor un útil de limpieza —la mopa, el balde o un jabón—, que no entra | `UTIL_EN_EL_CONTENEDOR` | Meee parece que no debería tirar<br>los elementos de limpieza. |
| Soltar algo que no es un ticket y que queda quieto fuera del local, el depósito y el baño | `POR_LA_VENTANA` | Si Enrique se entera de que estoy tirando<br>cosas por la ventana, me mata. |
| Pasar por una mancha la mopa mojada con el jabón que no es el suyo | `JABON_EQUIVOCADO` | Esto no está funcionando…<br>Creo que no estoy usando el jabón correcto. |
| Pasar por una mancha la mopa mojada con agua sola | `MOPA_SIN_MOJAR` | Necesitaría mojar la mopa en agua con jabón. |
| Pasar por una mancha la mopa seca, sin haberla mojado en esa jornada | `MOPA_SIN_MOJAR` | Necesitaría mojar la mopa en agua con jabón. |
| Pasar por una mancha la mopa seca, después de haberla mojado en esa jornada | `MOPA_YA_SECA` | Ya se secó la mopa… |
| Borrar la caca de la pared del otro inodoro | `PARED_DEL_OTRO_INODORO` | Se ve que alguien no llegó a apuntar bien… |
| Borrar la caca del piso frente a las estanterías del fondo del local, en la jornada 5 | `PISO_DE_LAS_ESTANTERIAS_DEL_FONDO` | Espero que sea vómito… |
| Borrar la caca del techo del baño, en la jornada 6 | `TECHO_SOBRE_UN_CUBICULO` | ¿¿Cómo llegó eso ahí?? |
| Usar la puerta de entrada del local en una jornada de prueba, con alguna obligatoria pendiente | `PUERTA_CON_TAREAS_PENDIENTES` | No debería irme.<br>Todavía me quedan tareas por completar. |
| Hacer clic izquierdo sobre la computadora, la caja registradora o el router con el corte de luz cortado | `SIN_LUZ` | Se cortó la luz…<br>Ningún aparato eléctrico funciona. |
| Hacer clic izquierdo sobre el router con el corte sin cortar: antes del corte de la jornada 6 o en cualquier otra jornada | `ROUTER_ANTES_DEL_CORTE` | Mejor no me pongo a jugar con el router.<br>Ya veo que empieza a andar mal. |
| Hacer clic izquierdo sobre el router con el wifi devuelto después del corte | `ROUTER_YA_RESTAURADO` | Mejor no vuelvo a tocar el router.<br>No sea que falle de nuevo. |

El `<br>` de la tabla es un salto de renglón del subtítulo, tal como lo marca la ficha (BR-SUB-017).

`CAJA_EN_EL_CONTENEDOR` y `UTIL_EN_EL_CONTENEDOR` DEBEN decidirse por lo que se intenta tirar y no
por la tapa: con la tapa cerrada o girando piensan lo mismo que con la tapa abierta. Poético, aun en
la jornada en que sustituye al jabón azul, es un producto y piensa `MALA_IDEA`, no el del útil.
Tirar una bolsa, un producto vencido, un ticket o una pista, borrar cualquier otra mancha, o
pasar la mopa por una mancha ya limpia NO DEBE pensar nada. Pasar la mopa con el jabón equivocado por la caca de la pared piensa
el texto del jabón, no el de la caca.

`PUERTA_CON_TAREAS_PENDIENTES` DEBE decidirse por el cumplimiento de las obligatorias en el
instante de usar la puerta (BR-SHF-024), y no por si el aviso de salida ya se mostró o sigue
esperando (BR-NTF-014): SI todas están cumplidas, ENTONCES NO DEBE pensar nada, aunque el aviso
espere. Una obligatoria que se descumple después de habilitada la salida DEBE devolver el
pensamiento. Desde la primera jornada completa NO DEBE pensarlo. La puerta conserva su sonido de
trabada, y examinarla con E conserva su texto (BR-SUB-010).

`SIN_LUZ` DEBE decidirse por el estado del corte (BR-ANO-012) en el instante del clic y no por la
jornada: MIENTRAS el corte está cortado, la computadora y la caja registradora DEBEN pensarlo y
seguir cerradas. Con el corte sin cortar o restaurado NO DEBEN pensarlo, y se abren como siempre.
Cortarse con una abierta, que se cierra sola, NO DEBE pensarlo. Repetir el clic repite el
pensamiento, como los demás de esta tabla. El router lo piensa con el corte cortado igual que los
otros dos aparatos, y no cambia su estado (BR-ANO-017).

`ROUTER_ANTES_DEL_CORTE` y `ROUTER_YA_RESTAURADO` DEBEN decidirse por el estado del router
(BR-ANO-015, BR-ANO-016) en el instante del clic: el primero, con el corte sin cortar —antes de las
20:58 de la jornada 6 y en las demás jornadas—; el segundo, con el wifi devuelto después del corte.
Ninguno cambia el router. Un clic sobre el router descompuesto o apagado, con la luz restaurada, NO DEBE
pensar nada: apaga o prende (BR-ANO-016).

Los pensamientos de la mopa de esta tabla DEBEN aparecer sólo al intentar limpiar una mancha.
Mojarla, transportarla o dejar marcas de agua NO DEBE dispararlos. SI se secó después de mojarla
sólo con agua, ENTONCES al intentar limpiar DEBE decir «Ya se secó la mopa…».

### BR-SUB-014 — La primera vez que se seca la mopa en la mano

CUANDO la carga de la mopa pasa de más de cero a cero en una partida sin la marca, el sistema DEBE
mostrar el pensamiento `MOPA_BERRETA`, cuyo texto actual es «Dios mío, qué mopa berreta.<br>Se
seca a los tres segundos. Literal.», sólo SI se cumplen estas dos condiciones a la vez:

- la mopa está directamente en la mano del jugador (llevar el balde con la mopa adentro, llevar
  otra cosa o tener la mopa apoyada NO cuenta), y
- NO hay otro texto ocupando la pantalla ni una cola de pensamientos en reproducción: la línea de
  subtítulo está vacía (un subtítulo común, una entrega de comprador, un pensamiento en curso o
  desvaneciéndose, o el texto fijo de un examen cuentan como ocupada) y la ventanilla está
  cerrada.

Recién al mostrarse el pensamiento la partida DEBE quedar marcada. Las veces siguientes que la
mopa se seque en esa jornada o en otra, incluso al retomar la partida guardada, NO DEBE mostrarlo.
Una partida nueva lo vuelve a mostrar una vez.

SI la mopa se seca y no se cumple alguna de las condiciones anteriores, ENTONCES el sistema NO
DEBE mostrar `MOPA_BERRETA`, NO DEBE reemplazar el texto en pantalla, NO DEBE encolarlo ni
dejarlo pendiente, y la partida DEBE seguir sin marca. Tampoco DEBE mostrarlo al agarrar la mopa
ya seca, al cerrar la ventanilla ni al terminar el examen. Volver a mojarla y secarla otra vez
cumpliendo ambas condiciones DEBE mostrarlo entonces.

La frase de los tres segundos expresa una queja del protagonista; NO DEBE fijar una duración
exacta ni modificar el desgaste por tiempo y recorrido de
[`store-cleanup`](../store-cleanup/store-cleanup.md) (BR-CLN-022).

### BR-SUB-016 — La primera pista anotada

CUANDO [`investigation`](../investigation/investigation.md) anota la primera pista de la partida,
por cualquier canal, el sistema DEBE mostrar el pensamiento de ese canal. Cada texto tiene dos
renglones, y el segundo es el mismo:

| Canal por el que se anota | Primer renglón | Segundo renglón |
|---|---|---|
| Levantar un objeto | «¿Y esto…? Qué raro…» | «Creo que voy a anotarme estas cosas.» |
| Examinar un objeto que no se levanta | «Hay algo raro acá…» | «Creo que voy a anotarme estas cosas.» |
| Diálogo de un comprador | «Ese comentario fue… curioso…» | «Creo que voy a anotarme estas cosas.» |
| Mensaje en un chat | «Ese mensaje fue… curioso…» | «Creo que voy a anotarme estas cosas.» |

Las pistas siguientes, en esa jornada o en otra, NO DEBEN mostrarlo. Una partida nueva lo vuelve
a mostrar una vez. Un
resultado repetido o desconocido NO DEBE mostrarlo, igual que no produce el aviso de
[`notifications`](../notifications/notifications.md) (BR-NTF-010). Retomar una partida guardada
que ya tiene una pista NO DEBE mostrarlo: restaurar el expediente no es anotar una pista.

SI el celular está abierto al anotarse la pista, ENTONCES el pensamiento DEBE esperar a que se
cierre y mostrarse entonces, con el texto del canal de la primera pista anotada. Recién al
mostrarse cuenta como mostrado: si la jornada cierra antes, se descarta y la partida sigue sin
marca. Anotar otra pista con el pensamiento pendiente NO DEBE duplicarlo ni cambiar el texto,
aunque sea de otro canal. SI otro subtítulo reemplaza al pensamiento ya mostrado, ENTONCES el pensamiento cuenta
como mostrado y NO DEBE volver (BR-SUB-001). El aviso «Nueva pista desbloqueada» NO cambia.

### BR-SUB-017 — Los renglones los marca la ficha

El sistema DEBE cortar un subtítulo en renglones exactamente donde lo corta la ficha «Subtítulos»,
y en ningún otro lugar. Un texto que la ficha no corta DEBE verse en un solo renglón. La línea de
subtítulo NO DEBE tener un ancho fijo: cada renglón DEBE ocupar lo que mide, y el conjunto DEBE
quedar centrado abajo (BR-SUB-001). SI un renglón no entra en el ancho de la ventana, ENTONCES el
sistema DEBE cortarlo igual, para que no se salga de la pantalla. Vale para todo subtítulo,
también el texto al examinar de cada objeto, que se corta donde marca su ficha de «Otros objetos
interactuables» o de «Productos y cajas contenedoras» (BR-SUB-009, BR-SUB-010).

El salto de renglón cuenta como un carácter para la duración (BR-SUB-004).

## Criterios de aceptación

### AC-SUB-001 — Abajo al centro, y uno por vez *(verifica BR-SUB-001)*

DADO el HUD a 1920×1080 y a 1280×720 CUANDO se muestra un pensamiento ENTONCES el centro
horizontal de la línea coincide con el del encuadre y su centro vertical está en la mitad
inferior. DADO el pensamiento «Una bolsa de basura.» visible CUANDO llega «Un alfajor
Jorgillata.» ENTONCES la línea muestra sólo «Un alfajor Jorgillata.».

### AC-SUB-002 — La E con las manos vacías piensa *(verifica BR-SUB-002)*

DADO las manos vacías CUANDO se pide examinar con la mira, por turno, sobre la mopa, sobre un
inodoro y sobre una caja del depósito apoyada con 8 de Actroncito ENTONCES la línea muestra,
respectivamente, «Una mopa para limpiar las manchas del local.», «Un inodoro. Enrique me pidió
encarecidamente que no tire papel en él, porque se tapa.» y «Una caja con 8 cajitas de
Actroncito.». En los tres casos no hay examen, el jugador no queda retenido, el objeto sigue en
su lugar, las manos siguen vacías, y no se avisa que empezó ni que terminó un examen.

### AC-SUB-003 — Sin texto, nada *(verifica BR-SUB-003)*

DADO la línea vacía y las manos vacías CUANDO se pide examinar con la mira sobre una puerta de
heladera, y por separado sin nada en la mira, ENTONCES la línea sigue vacía. DADO el pensamiento
«Una bolsa de basura.» con 1 segundo transcurrido CUANDO se pide examinar sobre la ventanilla
ENTONCES el texto sigue igual y la línea se vacía a los 2,8 segundos del primer gesto.

### AC-SUB-004 — La duración según el largo *(verifica BR-SUB-004)*

DADO un pensamiento de `n` caracteres CUANDO se calcula cuánto se ve entero ENTONCES, con una
tolerancia de 0,001 segundos:

| `n` | Ejemplo | Entero | Vacía a los |
|---|---|---|---|
| 1 | «a» | 2,000 | 2,500 |
| 12 | 12 caracteres | 2,000 | 2,500 |
| 13 | 13 caracteres | 2,020 | 2,520 |
| 15 | 15 caracteres | 2,100 | 2,600 |
| 20 | 20 caracteres de prueba | 2,300 | 2,800 |
| 26 | 26 caracteres de prueba | 2,540 | 3,040 |
| 117 | 117 caracteres de prueba | 6,180 | 6,680 |

La muestra de 117 caracteres dura estrictamente más que la de 20. Las muestras de duración
son artificiales: editar los textos del juego NO DEBE cambiar los valores de estos casos.

### AC-SUB-005 — Entero, desvanecido y vacío *(verifica BR-SUB-004)*

DADO el pensamiento «Una bolsa de basura.» CUANDO avanzan 2,29 segundos ENTONCES se ve el texto
con opacidad 1. CUANDO avanzan 2,55 segundos ENTONCES la opacidad está estrictamente entre 0 y
1, y no es mayor que a los 2,4. CUANDO avanzan exactamente 2,8 ENTONCES la línea está vacía
con opacidad 0. DADO el mismo pensamiento CUANDO avanza de una vez 10 segundos ENTONCES la línea
está vacía. Un avance de cero o negativo no cambia nada.

### AC-SUB-006 — Repetir empieza de nuevo *(verifica BR-SUB-004)*

DADO el pensamiento «Una bolsa de basura.» con 2 segundos transcurridos CUANDO se pide examinar
la misma bolsa otra vez ENTONCES la opacidad es 1, a los 2,29 segundos del segundo gesto sigue
con opacidad 1, y la línea se vacía a los 2,8 segundos del segundo gesto.

### AC-SUB-007 — El examen lo deja fijo *(verifica BR-SUB-005, BR-SUB-001)*

DADO el pensamiento «Una bolsa de basura.» visible y la mopa en la mano CUANDO se pide examinar
ENTONCES arranca el examen y la línea muestra «Una mopa para limpiar las manchas del local.» con
opacidad 1. CUANDO pasan 60 segundos de examen ENTONCES sigue igual. CUANDO termina el examen
ENTONCES la línea está vacía en ese mismo cuadro.

DADO un objeto soltado que queda quieto afuera mientras se examina otro CUANDO corresponde su
pensamiento de la ventana ENTONCES el texto fijo del examen se conserva. CUANDO termina el
examen ENTONCES se muestra el pensamiento pendiente; si la jornada cerró antes, se descarta.

### AC-SUB-008 — Otra interfaz y la pausa *(verifica BR-SUB-006)*

DADO las manos vacías y la mira sobre un inodoro CUANDO se pide examinar con la computadora
abierta, y por separado con la pausa abierta, ENTONCES la línea no cambia. DADO el pensamiento
«Una bolsa de basura.» con 1 segundo transcurrido CUANDO se pausa, pasan 10 segundos reales y se
reanuda ENTONCES se ve con opacidad 1, y la línea se vacía a los 1,8 segundos sin pausa
después de reanudar.

### AC-SUB-009 — La jornada abre vacía *(verifica BR-SUB-007)*

DADO un pensamiento a medio desvanecer, y por separado un examen en curso con su texto fijo,
CUANDO se abre una jornada ENTONCES la línea está vacía.

### AC-SUB-010 — La revelación no sale *(verifica BR-SUB-008)*

DADO la mopa con una revelación y las manos vacías CUANDO se pide examinar ENTONCES la línea
muestra «Una mopa para limpiar las manchas del local.», ningún texto de la revelación, y la
cuenta de hallazgos sigue en 0. DADO algo no levantable con revelación y texto al examinar
CUANDO se pide examinar ENTONCES la línea muestra su texto al examinar y lo revelado se publica
como en AC-INV-019.

### AC-SUB-011 — Cada producto dice su texto *(verifica BR-SUB-009)*

DADO cada producto del catálogo CUANDO se pide su texto al examinar ENTONCES es el asociado a
su identidad. Una unidad elige el mismo subtítulo que su producto. Una identidad sin texto hace
fallar el caso; editar la redacción conservando la identidad no cambia la selección.

### AC-SUB-012 — Cada útil y cada bolsa *(verifica BR-SUB-010)*

DADO la mopa, el balde, los tres jabones y las tres bolsas de basura CUANDO se pide su texto al
examinar ENTONCES cada uno conserva su identidad y devuelve el subtítulo no vacío asociado a ella.

### AC-SUB-013 — Lo fijo dice su texto, y lo demás calla *(verifica BR-SUB-010)*

DADO los dos inodoros, los dos lavatorios, las cinco notas, la computadora, la caja
registradora, el router, el lector, la entrada principal, la puerta del jefe, el portón del depósito, los
tres tachos y el cuerpo y la tapa del contenedor CUANDO se pide su texto al examinar ENTONCES
cada uno devuelve el subtítulo asociado a su identidad. DADO una puerta interior sin traba, una puerta
de heladera, la ventanilla, el comprador, la góndola y una mancha ENTONCES no tienen texto. DADO
un tacho con bolsa y otro sin bolsa CUANDO se pide examinar con las manos vacías ENTONCES los
dos muestran su texto y el primero sigue con su bolsa.

### AC-SUB-022 — La puerta del cuartito habla sólo trabada *(verifica BR-SUB-010)*

DADO la jornada 1 abierta CUANDO se pide examinar la puerta del cuartito con las manos
vacías ENTONCES piensa el subtítulo asociado a la puerta del cuartito trabada. DADO la jornada 2
abierta ENTONCES examinarla no muestra texto y la línea no
cambia. DADO una partida guardada en la 1 CUANDO se retoma ENTONCES vuelve a tener texto.

### AC-SUB-014 — El texto del ticket *(verifica BR-SUB-011)*

DADO un ticket con estos renglones CUANDO se consulta su resumen al examinar ENTONCES conserva
las identidades de producto, cantidades y orden siguientes. Su subtítulo presenta ese resumen.

| Renglones | Resumen ordenado |
|---|---|
| Marolini | Marolini: 1 |
| Marolini, Marolini, Coracola | Marolini: 2; Coracola: 1 |
| Marolini, Coracola, Malbardo | Marolini: 1; Coracola: 1; Malbardo: 1 |
| Malbardo, Malbardo, Malbardo | Malbardo: 3 |
| Coracola, Marolini, Coracola | Coracola: 2; Marolini: 1 |
| Sin renglones | Resumen vacío |

### AC-SUB-015 — La caja apoyada y en la mano *(verifica BR-SUB-012)*

DADO una caja del depósito apoyada con 0 de Actroncito y las manos vacías CUANDO se pide
examinar ENTONCES la línea muestra el subtítulo de esa caja, con 0 unidades y 8 lugares libres, como
pensamiento, sin examen. DADO una caja con 5 de Malbardo en la mano CUANDO se pide examinar
ENTONCES la línea muestra el subtítulo de esa caja, con 5 unidades y 3 lugares libres, fijo hasta que
termina el examen.

### AC-SUB-020 — Irse lo desvanece antes *(verifica BR-SUB-015)*

DADO el pensamiento «Una bolsa de basura.» CUANDO el jugador se aleja 0,7 metros y avanzan 2,29
segundos ENTONCES se ve con opacidad 1. CUANDO se aleja 0,8 metros ENTONCES a los 0,25 segundos
la opacidad está estrictamente entre 0 y 1, y a los 0,5 la línea está vacía. CUANDO vuelve a
acercarse durante el desvanecido ENTONCES la opacidad no sube. DADO un texto fijo CUANDO el
jugador se aleja 10 metros ENTONCES sigue entero.

DADO el pensamiento `MOPA_YA_SECA` o `MALA_IDEA` CUANDO el jugador
camina 5 metros y transcurre 1 segundo desde que apareció ENTONCES sigue con opacidad 1.

### AC-SUB-026 — Irse de la ventanilla acorta la entrega *(verifica BR-SUB-015)*

DADO el texto de una entrega del comprador y el jugador a 1 metro de su figura CUANDO el jugador se
aleja 2,9 metros y avanzan 2,29 segundos ENTONCES se ve con opacidad 1. CUANDO se aleja 3,1
metros ENTONCES a los 0,25 segundos la opacidad está estrictamente entre 0 y 1, y a los 0,5 la
línea está vacía. CUANDO vuelve a acercarse durante el desvanecido ENTONCES la opacidad no sube.
DADO el jugador a 6 metros de la figura al decir la entrega CUANDO se aleja 2,9 metros ENTONCES
sigue entero. DADO ese texto visible CUANDO el comprador se retira y el jugador se aleja 3,1
metros ENTONCES empieza a desvanecerse. DADO ese texto visible CUANDO lo reemplaza un pensamiento
sobre un objeto y el jugador se aleja 0,8 metros ENTONCES el pensamiento empieza a desvanecerse; y
a la inversa, un pensamiento reemplazado por una entrega sigue entero a 0,8 metros. DADO ese texto
visible CUANDO llega un pensamiento de la mopa ya seca y el jugador camina 5 metros ENTONCES el pensamiento sigue con opacidad 1.

### AC-SUB-016 — Lo que se tira *(verifica BR-SUB-013)*

DADO una unidad tirada al contenedor, también una de Poético en la jornada en que sustituye al
jabón azul, ENTONCES el pensamiento es `MALA_IDEA`.
DADO una bolsa, un ticket, una pista o una unidad vencida tirados ENTONCES no hay pensamiento.
DADO una caja del depósito que no entra ENTONCES el pensamiento es `CAJA_EN_EL_CONTENEDOR`; DADO la mano vacía o la tapa cerrada
con algo que entra ENTONCES no hay texto.

### AC-SUB-025 — Los útiles y las cajas que no entran *(verifica BR-SUB-013)*

DADO, por turno, el balde, la mopa y cada uno de los tres jabones sostenidos CUANDO se intenta
tirarlos con la tapa abierta y, por separado, cerrada ENTONCES el pensamiento es
`UTIL_EN_EL_CONTENEDOR`, y nunca `MALA_IDEA` ni `CAJA_EN_EL_CONTENEDOR`. DADO una caja del
depósito con la tapa abierta y con la tapa cerrada ENTONCES el pensamiento sigue siendo
`CAJA_EN_EL_CONTENEDOR`. DADO el intento rechazado ENTONCES el útil sigue en la mano y no hay
llamado. DADO la mano vacía ENTONCES no hay pensamiento.

### AC-SUB-017 — Lo que queda afuera *(verifica BR-SUB-013)*

DADO una unidad o una bolsa soltadas que quedan quietas fuera de las tres habitaciones ENTONCES
el pensamiento es `POR_LA_VENTANA`. DADO un ticket ENTONCES no hay pensamiento.

### AC-SUB-018 — La mopa sobre una mancha *(verifica BR-SUB-013)*

DADO el resultado del jabón equivocado ENTONCES el pensamiento es `JABON_EQUIVOCADO`.
DADO la mopa mojada con agua sola CUANDO se intenta limpiar una mancha ENTONCES el pensamiento
es `MOPA_SIN_MOJAR` y la mancha permanece.
DADO la mopa seca sin haberse mojado en la jornada ENTONCES el pensamiento es `MOPA_SIN_MOJAR`;
DADO la mopa seca después de mojarla, incluso sólo con agua, ENTONCES es `MOPA_YA_SECA`.
DADO una mancha ya limpia o una mancha
borrada ENTONCES no hay texto, salvo la caca de la pared del otro inodoro, la del piso frente a
las estanterías del fondo y la del techo del baño, que al borrarse piensan cada una el suyo. Las
demás manchas de las jornadas 5 a 7, aunque sean de caca, no piensan nada.

### AC-SUB-019 — La mopa berreta, una vez y en la mano *(verifica BR-SUB-014)*

DADO una partida sin la marca CUANDO la mopa se seca directamente en la mano, con la línea de
subtítulo vacía, la ventanilla cerrada y sin cola en reproducción, ENTONCES se muestra
`MOPA_BERRETA` y la partida queda marcada. DADO que la partida ya está marcada CUANDO la mopa se
seca otra vez en la mano en la misma jornada, en otra o después de retomar la partida guardada,
ENTONCES no se muestra. DADO una partida nueva CUANDO la mopa se seca en las mismas condiciones
ENTONCES se muestra una vez.

### AC-SUB-024 — La puerta de entrada con tareas pendientes *(verifica BR-SUB-013, BR-SUB-001)*

DADA cada una de las dos jornadas de prueba con alguna obligatoria pendiente CUANDO se usa la
puerta de entrada ENTONCES el pensamiento es `PUERTA_CON_TAREAS_PENDIENTES` y la puerta no se
abre. DADO ese pensamiento visible CUANDO se usa la puerta otra vez ENTONCES la línea sigue
mostrando sólo ese texto, una vez, y empieza de nuevo.
DADAS todas las obligatorias cumplidas, y el aviso de salida demorado por la computadora abierta,
CUANDO se usa la puerta ENTONCES no hay pensamiento y la noche termina. DADAS todas cumplidas y
después una descumplida CUANDO se usa la puerta ENTONCES el pensamiento vuelve. DADA la primera
jornada completa con obligatorias pendientes CUANDO se usa la puerta ENTONCES no hay pensamiento.
DADA la puerta de entrada en una jornada de prueba con una pendiente CUANDO se la examina con E
ENTONCES dice su texto fijo (BR-SUB-010).

### AC-SUB-027 — La primera pista piensa, una vez *(verifica BR-SUB-016, BR-SUB-001)*

DADA una partida sin la marca CUANDO se anota una pista, por cada canal de anotación, ENTONCES se
muestra el pensamiento de ese canal (AC-SUB-033) con la duración que le da su largo (BR-SUB-004),
y la partida queda marcada; CUANDO se anota la segunda pista, en esa jornada o en otra, ENTONCES no se muestra.
DADO un resultado repetido o desconocido en una partida sin la marca ENTONCES no se muestra y la
partida sigue sin marca. DADA una partida guardada que ya tiene una pista y la marca CUANDO se
retoma ENTONCES no se muestra; DADA una partida nueva ENTONCES se muestra una vez más.
DADO el celular abierto CUANDO se anota la primera pista ENTONCES no se muestra; CUANDO se anota
otra con el celular abierto, de otro canal, ENTONCES sigue habiendo uno solo pendiente; CUANDO se
cierra el celular ENTONCES se muestra el texto del canal de la primera, y recién ahí la partida
queda marcada. DADO el pensamiento pendiente CUANDO
cierra la jornada ENTONCES se descarta y la partida sigue sin marca. DADO el pensamiento visible
CUANDO llega otro subtítulo ENTONCES lo reemplaza y el pensamiento no vuelve.

### AC-SUB-028 — Los renglones de cada pensamiento *(verifica BR-SUB-017, BR-SUB-013, BR-SUB-014, BR-SUB-016)*

DADO cada pensamiento de la tabla de BR-SUB-013, `MOPA_BERRETA` y el de cada canal de BR-SUB-016
ENTONCES su texto tiene los renglones de la ficha: dos para el de cada canal de BR-SUB-016,
`CAJA_EN_EL_CONTENEDOR`, `UTIL_EN_EL_CONTENEDOR`,
`POR_LA_VENTANA`, `JABON_EQUIVOCADO`, `MOPA_BERRETA`, `PUERTA_CON_TAREAS_PENDIENTES`,
`SIN_LUZ`, `ROUTER_ANTES_DEL_CORTE` y `ROUTER_YA_RESTAURADO`, y uno para cada uno de los
demás. Ningún renglón queda vacío y el texto no empieza ni termina con un salto.

### AC-SUB-029 — Los mismos renglones en pantalla *(verifica BR-SUB-017, BR-SUB-001)*

DADO el HUD a 1920×1080 y a 1280×720 CUANDO se piensa cada pensamiento del AC-SUB-028 y cada texto
al examinar del AC-SUB-031 ENTONCES la línea muestra tantos renglones como la ficha, sin ningún
corte de más, y queda centrada en el encuadre y en la mitad inferior. La única excepción es un
renglón más ancho que la ventana (BR-SUB-017), que se corta por la red de seguridad: a 1280×720 le
pasa a `MOPA_BERRETA`.

### AC-SUB-030 — Un renglón que no entra se corta *(verifica BR-SUB-017)*

DADO el HUD a 1280×720 y a 1920×1080 CUANDO se piensa un texto de 300 caracteres sin saltos
ENTONCES se ve en más de un renglón y ninguno sale de la ventana.

### AC-SUB-031 — Los renglones de cada texto al examinar *(verifica BR-SUB-017, BR-SUB-009, BR-SUB-010)*

DADO el texto al examinar de cada objeto de la tabla de BR-SUB-010 ENTONCES tiene los
renglones de su ficha: dos para el inodoro, la computadora, la caja registradora, el lector, la
entrada principal, la puerta del jefe, las notas de jabones y manchas, de instrucciones de limpieza
y del local ordenado, los tachos del escritorio y del baño y los tres jabones, y uno para cada uno
de los demás. Ningún renglón queda vacío. Cada producto del catálogo, que la ficha no corta, tiene
un solo renglón.

### AC-SUB-032 — Sin luz, los aparatos piensan *(verifica BR-SUB-013, BR-SUB-001)*

DADO el corte cortado CUANDO se hace clic izquierdo sobre la computadora ENTONCES el pensamiento
es `SIN_LUZ`, con sus dos renglones, y la computadora no se abre. Lo mismo sobre la caja
registradora. DADO ese pensamiento visible CUANDO se hace clic otra vez ENTONCES la línea sigue
mostrando sólo ese texto, una vez, y empieza de nuevo.
DADO el corte sin cortar, o restaurado con el tablero, CUANDO se hace clic sobre cualquiera de las
dos ENTONCES se abre y no hay pensamiento. DADA la computadora abierta CUANDO se corta la luz
ENTONCES se cierra y no hay pensamiento.

### AC-SUB-033 — Cada canal piensa su texto *(verifica BR-SUB-016, BR-SUB-017)*

DADA una partida sin la marca CUANDO la primera pista se anota levantando un objeto ENTONCES la
línea muestra los renglones «¿Y esto…? Qué raro…» y «Creo que voy a anotarme estas cosas.»; por
examinar un objeto que no se levanta, «Hay algo raro acá…» y el mismo segundo renglón; por un
diálogo de un comprador, «Ese comentario fue… curioso…» y el mismo segundo renglón; por un mensaje
en un chat, «Ese mensaje fue… curioso…» y el mismo segundo renglón. En los cuatro, «…» es un solo
carácter. DADO el celular abierto CUANDO se anota una primera pista por un canal y otra por un
canal distinto, y después se cierra el celular, ENTONCES se muestra el texto del canal de la
primera.

### AC-SUB-034 — El router piensa según su estado *(verifica BR-SUB-013, BR-SUB-010, BR-SUB-001)*

DADO el corte cortado CUANDO se hace clic izquierdo sobre el router ENTONCES el pensamiento es
`SIN_LUZ`, con sus dos renglones. DADA cada jornada de 1 a 5 y la 7, y la 6 con el corte sin
cortar, CUANDO se hace clic sobre el router ENTONCES el pensamiento es `ROUTER_ANTES_DEL_CORTE`,
con dos renglones. DADO el router con el wifi devuelto después del corte CUANDO se hace clic
ENTONCES el pensamiento es `ROUTER_YA_RESTAURADO`, con dos renglones. DADO el router descompuesto
o apagado, con la luz restaurada, CUANDO se hace clic ENTONCES no hay pensamiento. DADO cualquier
estado y jornada CUANDO se examina el router con E y las manos vacías ENTONCES se muestra su texto
al examinar, de un renglón.

### AC-SUB-050 — Las cajas del proveedor dicen su texto *(verifica BR-SUB-010)*

DADA la jornada 7 CUANDO se pide examinar la caja de cartón del proveedor con las manos vacías
ENTONCES muestra el texto asociado a su identidad, en dos renglones. CUANDO se pide examinar la caja de
madera ENTONCES muestra el texto asociado a la suya, en tres renglones. Ninguna de las dos dice
el texto de un producto.

### AC-SUB-051 — El documento impreso dice su texto *(verifica BR-SUB-010)*

DADA la jornada 6 con el documento de la pista 6B en el local CUANDO se pide examinarlo con las
manos vacías ENTONCES muestra el texto asociado a su identidad, de un renglón. Ese texto no es el
de la colilla ni el de ninguna nota. «…» es un solo carácter.

### AC-SUB-052 — La palanca dice su texto *(verifica BR-SUB-010)*

DADA la jornada 7 con la palanca de la pista 7B en el local CUANDO se pide examinarla con las manos
vacías ENTONCES muestra el texto asociado a su identidad, de dos renglones. Ese texto no es el de
ningún otro objeto de la tabla. Su identidad no es la de la colilla ni la del documento impreso.

### AC-SUB-053 — La llave dice su texto *(verifica BR-SUB-010)*

DADA la jornada 7 con la llave de la pista 7C en el local CUANDO se pide examinarla con las manos
vacías ENTONCES muestra el texto asociado a su identidad, de un renglón. Ese texto no es el de la
palanca ni el de ningún otro objeto de la tabla, y su identidad no es la de la palanca. «…» es un
solo carácter.

### AC-SUB-054 — Un subtítulo visible se vacía al abrir el diálogo *(verifica BR-SUB-001, BR-SUB-006)*

DADO un pensamiento visible en la línea de subtítulo CUANDO empieza la conversación inicial de un
comprador y se abre la ventanilla ENTONCES la línea queda vacía en ese mismo cuadro y sólo se ve el
diálogo. Ese pensamiento no vuelve a mostrarse al cerrar la ventanilla.

### AC-SUB-055 — Los pensamientos con la ventanilla abierta se encolan en FIFO *(verifica BR-SUB-006)*

DADO la ventanilla abierta con un comprador hablando CUANDO llegan varios pensamientos comunes —y
cuando el mismo pensamiento llega dos veces— ENTONCES no se muestran sobre el diálogo y quedan
encolados en el mismo orden en que llegaron, duplicados incluidos.

### AC-SUB-056 — La cola se reproduce de a uno al cerrar la ventanilla *(verifica BR-SUB-006)*

DADO pensamientos encolados con la ventanilla abierta CUANDO la ventanilla se cierra —por terminar la
conversación inicial o la despedida, por vencimiento del comprador o por cierre del turno— ENTONCES
se muestra el primero. Cada siguiente se muestra recién cuando el anterior terminó su duración y su
desvanecido y la línea quedó vacía, sin pisarse. MIENTRAS la pausa está abierta durante la
reproducción, el tiempo del pensamiento visible no corre y el siguiente no se adelanta.

### AC-SUB-057 — Un pensamiento nuevo durante la cola va al final *(verifica BR-SUB-006)*

DADO la cola de pensamientos reproduciéndose con uno visible CUANDO llega un pensamiento común
nuevo ENTONCES NO pisa al que se ve y se agrega al final de la cola para mostrarse en su turno.

### AC-SUB-058 — La cola se vacía al cerrar la jornada, terminar la partida o abrir la siguiente *(verifica BR-SUB-006)*

DADO pensamientos encolados CUANDO cierra la jornada, termina la partida o se abre la jornada
siguiente ENTONCES la cola queda vacía y ninguno de esos pensamientos se muestra después.

### AC-SUB-059 — La mopa berreta no se muestra sobre el diálogo ni entra en la cola *(verifica BR-SUB-006, BR-SUB-014)*

DADO la ventanilla abierta y la partida sin la marca de mopa secada CUANDO la mopa se seca y tocaría
`MOPA_BERRETA` ENTONCES no se muestra sobre el diálogo y no entra en la cola de pensamientos.

### AC-SUB-060 — Un pensamiento encolado con lugar mide desde donde está el jugador al mostrarse *(verifica BR-SUB-006, BR-SUB-015)*

DADO un pensamiento con lugar encolado mientras la ventanilla está abierta CUANDO el jugador se
mueve antes de que el pensamiento llegue a mostrarse y luego se cierra la ventanilla ENTONCES al
mostrarse mide el alejamiento respecto de la posición del jugador en el momento de mostrarse.

### AC-SUB-061 — Con ventanilla cerrada y cola vacía, lo nuevo reemplaza *(verifica BR-SUB-001, BR-SUB-006)*

DADO la ventanilla cerrada y la cola vacía con un pensamiento visible CUANDO llega un pensamiento
común nuevo ENTONCES se muestra en el acto y reemplaza al anterior.

### AC-SUB-064 — Secarse fuera de la mano o dentro del balde no muestra ni marca *(verifica BR-SUB-014)*

DADO una partida sin la marca CUANDO la mopa se seca apoyada, con otro objeto en la mano o dentro
del balde que lleva el jugador ENTONCES no se muestra `MOPA_BERRETA` y la partida sigue sin marca.
Agarrar después la mopa ya seca tampoco lo muestra.

### AC-SUB-065 — Secarse en la mano con otro subtítulo o cola no reemplaza ni marca *(verifica BR-SUB-014, BR-SUB-001)*

DADO una partida sin la marca CUANDO la mopa se seca directamente en la mano mientras la línea de
subtítulo está ocupada —por el subtítulo de una mancha recién borrada, una entrega de comprador, un
pensamiento común o un texto que ya se está desvaneciendo— o mientras se reproduce una cola de
pensamientos ENTONCES el texto actual sigue su curso, `MOPA_BERRETA` no se muestra ni se encola, y
la partida sigue sin marca.

### AC-SUB-066 — Secarse en la mano con la ventanilla abierta no muestra ni encola *(verifica BR-SUB-014, BR-SUB-006)*

DADO una partida sin la marca CUANDO la mopa se seca directamente en la mano con la ventanilla
abierta con un diálogo ENTONCES `MOPA_BERRETA` no se muestra, no queda encolado, no sale al cerrar
la ventanilla y la partida sigue sin marca.

### AC-SUB-067 — Secarse en la mano durante un examen no muestra ni queda pendiente *(verifica BR-SUB-014, BR-SUB-005)*

DADO una partida sin la marca y un examen en curso de la mopa con su texto fijo en la línea CUANDO
la mopa se seca ENTONCES el texto fijo del examen continúa, `MOPA_BERRETA` no se muestra, no queda
pendiente, la partida sigue sin marca y al terminar el examen no sale.

### AC-SUB-068 — Un secado omitido permite mostrarla en el próximo secado válido *(verifica BR-SUB-014)*

DADO una partida sin la marca cuyo primer secado —o dos secados seguidos— no mostró `MOPA_BERRETA`
por no estar la mopa directamente en la mano o por haber otro texto, diálogo o cola, CUANDO la mopa
se vuelve a mojar y se seca directamente en la mano con la línea vacía, la ventanilla cerrada y sin
cola en reproducción, ENTONCES se muestra `MOPA_BERRETA` y la partida queda marcada.

## No objetivos

- Esta capacidad NO decide qué esconde un objeto ni registra hallazgos: eso es de
  [`investigation`](../investigation/investigation.md).
- Esta capacidad NO arranca ni termina el examen, ni decide qué se enfoca o qué se lleva: lo
  recibe.
- Esta capacidad NO cuenta lo que tiene una caja ni nombra sus unidades: el texto de la caja es
  de [`store-stock`](../store-stock/store-stock.md).
- Esta capacidad NO cambia el nombre de ningún producto del catálogo.

## Contratos

- **Entrada:** el pedido de examinar, lo que hay en la mira y lo que se lleva en la mano, si
  otra interfaz tiene el control, el comienzo y el fin de un examen, la pausa, la jornada que
  se abre y los segundos reales de cada cuadro.
- **Salida:** el texto de la línea de subtítulo y su opacidad, entre 0 y 1. Sin subtítulo, el
  texto es vacío y la opacidad 0.
- **Falla:** un texto vacío no cambia la línea; un objeto sin texto, la mira vacía, otra
  interfaz al control o la pausa no cambian la línea; un avance de tiempo de cero o negativo no
  cambia nada.

## Señales

- El pedido de un pensamiento, con su texto, cuando la E con las manos vacías encuentra un
  objeto con texto. Un gesto sin texto no emite nada.

## Dependencias

- [`investigation`](../investigation/investigation.md) (consume): cuándo arranca y termina el
  examen de lo que se lleva, y que el subtítulo no es la revelación.
- [`player-actions`](../player-actions/player-actions.md) (consume): qué hay en la mira, qué se
  lleva en la mano y si otra interfaz tiene el control.
- [`store-stock`](../store-stock/store-stock.md) (consume): el texto de la caja del depósito y
  el nombre de cada producto del catálogo.
- [`counter-service`](../counter-service/counter-service.md) (consume): los productos del
  ticket, en el orden de sus renglones.
- [`shift-cycle`](../shift-cycle/shift-cycle.md) (consume): la jornada que se abre y la pausa.
- [`anomalies`](../anomalies/anomalies.md) (consume): el estado del corte y del router, que eligen el
  pensamiento de un clic.

## Preguntas abiertas

- **OQ-SUB-001 — ¿Qué muestra el examen de un levantable sin texto al examinar?**
  - Por qué sigue abierta: la ficha da texto a cada levantable que el juego pone en el local
    —productos, útiles, bolsas, tickets y cajas—, pero no dice qué pasa si aparece uno sin
    texto. Mientras tanto, la regla no le inventa un texto.
  - Decide: el diseño, en la ficha «Subtítulos».
  - Bloquea: nada hoy; condiciona el primer levantable nuevo sin fila en la ficha.
