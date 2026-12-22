---
schema_version: 1
capability_id: CAP-CFG
status: ratified
owner: por definir
provenance: fichas «2. Menú de inicio» (sección «Interfaz de configuraciones») y «Pausa y menú de pausa»; rangos, pasos y defectos decididos por el dueño en #378, provisorios hasta que el testing los ajuste; «Controles» (esquema de teclado y mouse) de la ficha «2. Menú de inicio», #379; esquema de joystick de la misma ficha y decisión del dueño del 2026-11-04, #380; pestañas y tecla secundaria de la pantalla de controles, bocetos aprobados por el dueño el 2026-11-08, #929; glifos según el joystick conectado y L3 y R3 como píldora, decisión del dueño del 2026-11-10; modo de entrada, decisiones del dueño del 2026-12-11 sobre los controles para celular, #987; diseño vertical y arrastre con el dedo, GJ-107 y las mismas decisiones, #990; pestaña TÁCTIL, frame «CONTROLES – TÁCTIL (celular)» y decisiones del dueño del 2026-12-11, #994; entrada bloqueada y pestaña TÁCTIL condicionada al soporte táctil salvo con parámetro de debug en la URL, decisiones del dueño del 2026-12-21, #1049
---

# Capacidad: configuraciones

## Propósito

Que el jugador ajuste cómo suena, cómo se ve y cómo responde el juego, qué tecla o botón del
mouse hace cada acción, y que el juego lo recuerde
al volver a abrirlo. Lo único que tiene que hacer bien es **no empeorar el juego que ya está**:
cada defecto es el juego de hoy, ningún ajuste suena más fuerte que hoy y un archivo roto no
impide jugar.

## Lenguaje de la capacidad

| Término | Significado acá | Evitar |
|---|---|---|
| **Configuraciones** | la pantalla donde se ajustan las preferencias, abierta desde el menú de inicio o desde la pausa | opciones, ajustes, settings |
| **Preferencia** | un valor que el jugador ajusta y que cruza sesiones, aparte de la partida | opción, setting, configuración |
| **Barra** | la fila que ajusta una preferencia, con un botón − a la izquierda y uno + a la derecha | slider, control |
| **Paso** | lo que mueve un + o un − | incremento, tick |
| **Tope** | el mínimo o el máximo de una preferencia | límite, borde |
| **Defecto** | el valor de una preferencia que nadie ajustó. Es el juego de hoy | por omisión, inicial |
| **Sensibilidad de fábrica** | los radianes por píxel que el dominio del jugador declara para el giro de la vista y el del examen | — |
| **Acción reasignable** | una de las ocho que el jugador puede cambiar de tecla: movimiento, celular, examinar, agacharse, correr, agarrar / soltar, interactuar y pausa | comando, bind |
| **Entrada** | una tecla o un botón del mouse. Mover el mouse y la rueda no lo son | evento, input |
| **Botón de joystick** | un botón del joystick. Los contratos lo nombran como en PlayStation —X, CÍRCULO, CUADRADO, TRIÁNGULO, L1, R1, L3, R3, START— y, en otra familia, es el que está en el mismo lugar del joystick: X es el de abajo, CÍRCULO el de la derecha, CUADRADO el de la izquierda y TRIÁNGULO el de arriba. Los ejes y los gatillos analógicos no lo son, salvo el gatillo derecho en Correr (`BR-CFG-036`) | — |
| **Gatillo derecho** | el gatillo analógico derecho del joystick: R2 en PlayStation, RT en Xbox y ZR en Nintendo. Cuenta como apretado a partir de la mitad de su recorrido, y como suelto por debajo | disparador, trigger |
| **Familia de joystick** | la marca del joystick conectado, de la que salen los rótulos y los glifos de sus botones: **PlayStation**, **Xbox** o **Nintendo** (Switch, Pro Controller y Joy-Con). Se lee del nombre que el joystick dice de sí mismo; el que no se reconoce es Xbox | marca, tipo de mando |
| **Esquema de joystick** | el botón que cada acción de botón tiene en el joystick, aparte de su tecla o clic | — |
| **Ranura** | el lugar fijo de una entrada dentro de una acción. Toda acción reasignable tiene dos de teclado o mouse, la **principal** y la **secundaria**; las seis de botón suman la del joystick | slot, alias |
| **Principal** | la primera ranura de teclado o mouse de una acción. Nunca queda vacía | primaria, tecla 1 |
| **Secundaria** | la segunda ranura de teclado o mouse de una acción. Puede estar vacía. Las de Movimiento traen las flechas de fábrica | alternativa, tecla 2 |
| **Ranura vacía** | una secundaria sin entrada. La pantalla la muestra como un recuadro punteado tenue | libre, nula |
| **Pestaña** | cada una de las tres vistas de la pantalla de controles: **TECLADO Y MOUSE**, **JOYSTICK** y **TÁCTIL**. Se muestra una sola a la vez | página, sección |
| **Celular de ejemplo** | el dibujo de un teléfono apaisado, en la pestaña TÁCTIL, con los controles del local dentro | maqueta, mockup |
| **Leyenda** | la lista de la pestaña TÁCTIL que dice qué hace cada control, con su ícono | ayuda, referencia |
| **FIJO** | la marca de un renglón que se muestra y no se puede cambiar | bloqueado |
| **Modo de entrada** | la preferencia que elige cuándo se juega con el dedo: Automático, Táctil o Teclado y mouse | tipo de control |
| **Modo táctil** | el juego mientras se juega con el dedo | modo móvil, modo celular |
| **Toque** | un dedo sobre la pantalla | tap, clic táctil |
| **Esquema de fábrica** | la entrada que cada ranura tiene mientras nadie la cambió: las teclas que nombran los demás contratos, y las secundarias vacías, salvo las flechas de Movimiento | por omisión |

## Comportamiento normativo

### BR-CFG-001 — Ocho filas, en un orden fijo

Configuraciones DEBE mostrar ocho filas, en este orden: **efectos, música, brillo,
sensibilidad, textos, lenguaje, controles y entrada**. Las cinco primeras DEBEN ser una barra con un botón − a la
izquierda y un botón + a la derecha. Lenguaje DEBE mostrar el idioma elegido entre un botón < a
la izquierda y un botón > a la derecha, que pasan al idioma anterior y al siguiente. Hoy hay un
solo idioma, «ESPAÑOL», y por eso los dos botones DEBEN estar deshabilitados. Controles DEBE
mostrar un botón «AJUSTAR» (`BR-CFG-015`). Entrada DEBE mostrar el modo de entrada en uso (`BR-CFG-037`) entre un botón < y un botón >. Sin el
parámetro de debug de entrada de la build web, los dos botones DEBEN estar deshabilitados y
apretarlos NO DEBE cambiar el modo ni escribir preferencias. Con el parámetro de debug de entrada
habilitado, Entrada DEBE mostrar el modo elegido y los dos botones DEBEN estar habilitados, pasar al
modo anterior y al siguiente en el orden **Automático, Táctil, Teclado y mouse**, y desde un extremo
DEBEN pasar al otro.

### BR-CFG-002 — Rango, paso y defecto de cada preferencia

El sistema DEBE acotar cada preferencia a su rango y moverla de a un paso:

| Preferencia | Mínimo | Máximo | Paso | Defecto | Valores posibles |
|---|---|---|---|---|---|
| Efectos | 0 % | 100 % | 10 % | 100 % | 11 |
| Música | 0 % | 100 % | 10 % | 100 % | 11 |
| Brillo | 50 % | 150 % | 10 % | 100 % | 11 |
| Sensibilidad | 0,25× | 2× | 0,25× | 1× | 8 |
| Textos | 0,8× | 1,5× | 0,1× | 1× | 8 |

Los valores posibles son (máximo − mínimo) ÷ paso + 1, y los dos topes son valores posibles.

### BR-CFG-003 — Un botón mueve un paso, y el tope no se pasa

CUANDO se aprieta +, el sistema DEBE subir la preferencia un paso; CUANDO se aprieta −, bajarla
un paso. SI la preferencia está en su máximo, ENTONCES + NO DEBE cambiarla; SI está en su
mínimo, ENTONCES − tampoco. Un gesto que no cambia el valor NO DEBE escribir nada.

### BR-CFG-004 — Arrastrar cae en un paso

CUANDO se arrastra una barra, el sistema DEBE dejar la preferencia en el valor posible más
cercano al arrastrado. Arrastrar DEBE dar el mismo valor que llegar ahí con los botones.

### BR-CFG-005 — Efectos y música regulan los buses, sin pasar el volumen de hoy

Efectos DEBE regular juntos los buses de ambiente, efectos e interfaz; música DEBE regular el de
música. Son los cuatro buses de `BR-AMB-003`. En 100 % cada bus DEBE sonar al volumen de hoy,
0 dB, y ninguna barra DEBE hacer sonar un bus más fuerte que eso. En 0 % sus buses DEBEN quedar
en silencio. El volumen DEBE ser proporcional a la amplitud: en v % el bus suena a v/100 de la amplitud de
hoy, o sea 20·log10(v/100) dB. Una barra NO DEBE
cambiar el volumen de los buses de la otra.

### BR-CFG-006 — Sensibilidad multiplica la de fábrica, en la vista y en el examen

El sistema DEBE girar la vista y lo que se examina con la sensibilidad de fábrica multiplicada
por la sensibilidad elegida. Los dos giros DEBEN usar el mismo factor. En 1× DEBEN girar igual
que hoy.

### BR-CFG-007 — Brillo cambia la interfaz y el local

El sistema DEBE multiplicar por el brillo elegido el brillo de todo lo que se dibuja con el tema
de la interfaz: menús, pausa, avisos, computadora y celular. También DEBE multiplicar por él el
brillo de la vista del local en 3D. En 100 % la interfaz y el local DEBEN verse como hoy.

### BR-CFG-008 — Textos multiplica el tamaño de letra de la interfaz

El sistema DEBE multiplicar por la escala elegida el tamaño de letra de todo lo que usa el tema
de la interfaz. La escala se aplica sobre los tamaños de hoy y no sobre la escala anterior: en
1× los tamaños DEBEN ser los de hoy, sin importar por qué escalas pasó antes. Con la escala en
su máximo, ningún texto de Configuraciones DEBE recortarse.
CUANDO se cambia esta escala dentro de Configuraciones, la letra DEBE conservar su tamaño
actual hasta volver al menú anterior, tanto con «Volver» como con Esc. Al volver, la escala
elegida DEBE aplicarse a toda la interfaz.

### BR-CFG-009 — Cada cambio vale en el momento

CUANDO cambia una preferencia distinta de textos, el sistema DEBE aplicarla sin esperar a que se cierre
Configuraciones: el sonido cambia mientras la barra se mueve. La sensibilidad nueva DEBE valer
desde el primer giro después de reanudar.

### BR-CFG-010 — Se abre desde los dos menús

CUANDO se elige configuraciones en el menú de inicio o en la pausa, el sistema DEBE abrir
Configuraciones. Abierta desde la pausa, el juego DEBE seguir en pausa y el cursor suelto
mientras está en pantalla. Cómo la cierra Esc lo dice `BR-SAV-016`. Cerrarla desde la pausa
DEBE dejar el menú de pausa con el foco en reanudar.
Configuraciones DEBE reemplazar los controles y el título del menú anterior, conservando su
vista de fondo. DEBE ofrecer un botón visible «Volver», que cierre la pantalla como Esc.

### BR-CFG-011 — Las preferencias viven aparte de la partida

El sistema DEBE guardar las preferencias aparte del guardado de la partida. Borrar el guardado
—al terminar la partida (`BR-SAV-002`) o al empezar un nuevo juego (`BR-SAV-012`)— NO DEBE
tocarlas. En la web DEBEN sobrevivir a recargar la página en el mismo navegador, igual que el
guardado.

### BR-CFG-012 — Cada cambio se escribe en el momento

CUANDO cambia una preferencia, el sistema DEBE escribirla al disco, sin esperar a que se cierre
Configuraciones ni a que se cierre el juego.

### BR-CFG-013 — Se aplican al abrir el juego

CUANDO abre el juego, el sistema DEBE leer las preferencias y aplicarlas antes de que suene nada
en el menú de inicio. Cada partida que empieza o se retoma DEBE usar las preferencias guardadas,
no los defectos.

### BR-CFG-014 — Un archivo malo no impide jugar

SI a las preferencias les falta un campo, o SI un campo tiene otro tipo, o SI un valor está fuera
de su rango, ENTONCES el sistema DEBE usar el defecto de ese campo y conservar los demás. SI el
archivo es ilegible, ENTONCES DEBE usar todos los defectos y NO DEBE interrumpir el arranque. SI
no hay archivo, ENTONCES DEBE usar todos los defectos.

### BR-CFG-015 — La fila «CONTROLES» abre la pantalla de controles

CUANDO se aprieta el botón «AJUSTAR» de la fila «CONTROLES», que está debajo de lenguaje, el
sistema DEBE abrir la pantalla de controles, que DEBE tener una pestaña por dispositivo
(`BR-CFG-031`) y mostrar, por cada acción, su nombre y su entrada. CUANDO llega la
tecla de Pausa, el sistema DEBE cerrar la pantalla de controles y volver a Configuraciones.
Abierta desde la pausa, el juego DEBE seguir en pausa y el cursor suelto, igual que
Configuraciones.

### BR-CFG-016 — Ocho acciones reasignables

El jugador DEBE poder reasignar ocho acciones: **Movimiento**, **Abrir la interfaz del celular**,
**Examinar**, **Agacharse**, **Correr**, **Agarrar / Soltar**, **Interactuar** y **Pausa**. Ninguna otra
acción se reasigna. Movimiento DEBE abrirse en cuatro renglones, **Adelante**, **Atrás**,
**Izquierda** y **Derecha**. Cada uno de esos renglones, igual que cada una de las otras siete
acciones, DEBE tener una principal y una secundaria, y cada una DEBE poder reasignarse. El esquema
de fábrica DEBE ser: en Movimiento, W, S, A y D de principal y la flecha de esa dirección de
secundaria; Q en celular; E en Examinar; Ctrl en Agacharse; Shift en Correr; el clic izquierdo en
Agarrar / Soltar; el clic derecho en Interactuar; Esc en Pausa. Las secundarias de esas siete
acciones DEBEN estar vacías de fábrica.

### BR-CFG-017 — Cualquier acción acepta una tecla o un botón del mouse

CUANDO el jugador elige una entrada de la pantalla de controles y aprieta una tecla o un botón
del mouse, el sistema DEBE asignársela a esa ranura. Una secundaria DEBE aceptar lo mismo que una
principal. Toda acción DEBE aceptar las dos clases:
un clic se puede pasar a una tecla, y una tecla a un clic. Mover el mouse y la rueda NO DEBEN
ser entradas aceptadas: apretarlos NO DEBE cambiar nada. CUANDO el jugador aprieta la tecla de
Pausa mientras espera una entrada, el sistema DEBE cancelar la espera sin cambiar nada. EN LA WEB, el sistema NO DEBE aceptar
Esc en ninguna acción que no sea Pausa: con el cursor tomado el navegador se come Esc y esa
acción no se podría hacer.

### BR-CFG-018 — Una entrada nunca hace dos cosas

CUANDO la entrada elegida ya la tiene otra ranura, el sistema DEBE intercambiarlas: la otra
ranura DEBE recibir la entrada que tenía la elegida. Ninguna principal DEBE quedar vacía y
ninguna entrada DEBE estar en dos ranuras. El intercambio DEBE valer entre todas las ranuras de
teclado o mouse: también entre la principal y la secundaria de una misma acción, y entre
direcciones. CUANDO la ranura elegida es una secundaria vacía y la entrada elegida está en otra
secundaria, el sistema DEBE moverla y dejar vacía a esa otra. CUANDO la ranura elegida es una
secundaria vacía y la entrada elegida está en una principal, el intercambio dejaría vacía a esa
principal: el sistema NO DEBE cambiar nada ni escribir nada, y la pantalla DEBE avisar
«YA ES LA PRINCIPAL DE» y el nombre de esa acción. CUANDO la entrada elegida es la que la ranura
ya tiene, el sistema NO DEBE cambiar nada ni escribir nada.

### BR-CFG-019 — Cada entrada tiene una ranura estable

Elegir una entrada en pantalla DEBE identificar su acción y su ranura: se elige una celda, no un
renglón. Cambiar la secundaria de una acción DEBE conservar su principal, y al revés. El
intercambio DEBE identificar las dos ranuras, también si pertenecen a la misma acción. Una acción
DEBE responder a su principal y a su secundaria, las dos en el momento (`BR-CFG-020`). CUANDO el
jugador aprieta SUPR sobre una secundaria, el sistema DEBE vaciarla. SUPR sobre una principal, sobre
una ranura de joystick o sobre una secundaria ya vacía NO DEBE cambiar nada.

### BR-CFG-020 — Cada asignación vale en el momento, y las acciones leen la acción

CUANDO cambia una asignación, el sistema DEBE aplicarla sin esperar a que se cierre la pantalla
de controles: la caminata, la mano, el examen, el celular, la agachada, la pausa y cada puesto
DEBEN responder a la entrada nueva y NO DEBEN responder a la que la ranura dejó. Una asignación
hecha desde la pausa DEBE valer al reanudar, sin volver al menú. Pausa DEBE ser la tecla que
pausa, reanuda y cierra Configuraciones y las listas desplegables. Pulsar al comprador en la
ventanilla DEBE seguir a Agarrar / Soltar: el comprador responde a la entrada que tenga esa acción.
Los gestos del cursor sobre una pantalla —avanzar un diálogo, arrastrar para girar lo examinado,
arrastrar la lista de la caja, y pulsar los botones y renglones de las pantallas— NO son una
acción: DEBEN seguir en el botón izquierdo del mouse, sin importar la asignación.

### BR-CFG-021 — En la web, Esc sigue pausando

SI el navegador suelta el cursor con Esc, ENTONCES el sistema DEBE pausar por `BR-SAV-016`,
aunque Pausa tenga otra entrada. Con Pausa en otra tecla, la tecla nueva y Esc DEBEN pausar.

### BR-CFG-022 — Las asignaciones se guardan con las preferencias

El sistema DEBE guardar las asignaciones, las secundarias también, en el mismo archivo de las
preferencias, con su propia clave, y cada cambio DEBE llegar al disco en el momento
(`BR-CFG-012`). Una secundaria vacía DEBE guardarse como vacía, y NO DEBE contar como una entrada
repetida. SI no hay asignaciones guardadas, ENTONCES cada ranura DEBE tener su entrada del esquema
de fábrica. SI el archivo es de antes de las secundarias, ENTONCES DEBE cargar con las secundarias
de fábrica y conservar cada asignación que guardaba, las del joystick incluidas. Volver al menú y
entrar otra vez, y empezar un nuevo juego, NO DEBEN tocarlas (`BR-CFG-011`). CUANDO abre el
juego, el sistema DEBE aplicarlas antes de que el jugador pueda usar una (`BR-CFG-013`).

### BR-CFG-023 — Un esquema roto no deja a una acción sin entrada ni con una repetida

CUANDO el sistema lee las asignaciones, DEBE cargarlas sobre las ranuras de fábrica y validar el
conjunto resultante. SI una asignación es ilegible, o es de una acción o una ranura que no
existe, ENTONCES DEBE ignorarla y esa ranura DEBE volver a su entrada de fábrica. Una principal
guardada como vacía es ilegible. SI el conjunto resultante deja una entrada en dos ranuras,
ENTONCES el
sistema DEBE descartar el bloque de controles completo y restaurar el esquema de fábrica. NO
DEBE aplicar nunca un esquema parcial con entradas repetidas o con una acción sin entrada. Las
demás preferencias del archivo DEBEN conservarse (`BR-CFG-014`).

### BR-CFG-024 — Las teclas que nombran los demás contratos son las de fábrica

Las teclas que nombran los otros contratos —«clic derecho», «clic izquierdo», «Esc», «Ctrl»,
«Shift», «E», «Q»— DEBEN leerse como las del esquema de fábrica de la acción. Una asignación las
reemplaza: lo que un contrato atribuye a una tecla lo hace la entrada que la acción tiene
ahora.

### BR-CFG-025 — El joystick tiene su esquema de fábrica

Seis de las ocho acciones reasignables DEBEN tener además una entrada de joystick, la de fábrica:
**X** en Agarrar / Soltar, **R1** en Interactuar, **L1** en Agacharse, el **gatillo derecho** en
Correr, **CÍRCULO** en Abrir la interfaz del celular y **CUADRADO** en Examinar. Movimiento y Pausa NO DEBEN tener botón de
joystick reasignable: el joystick izquierdo camina y el derecho mira (`BR-PLY-055`, `BR-PLY-056`), y
Pausa en el joystick es START (`BR-SAV-024`). La cruceta, el joystick derecho y X en las interfaces
(`BR-CFG-027`) tampoco se reasignan.

### BR-CFG-026 — La pantalla de controles reasigna los botones del joystick

La pestaña JOYSTICK DEBE mostrar un renglón por cada una de las seis acciones de botón, con su
botón, y tres renglones FIJO que NO DEBEN poder reasignarse: Movimiento, en el joystick izquierdo;
Visión, en el derecho, y Pausa, en START. CUANDO el jugador abre la pestaña, el foco DEBE ir al
botón de la primera acción, y la cruceta DEBE bajar de un renglón de botón al siguiente. CUANDO el
jugador elige el
botón de un renglón y aprieta un botón de joystick, el sistema DEBE asignárselo a esa acción, con el
intercambio de `BR-CFG-018` dentro del joystick: ninguna acción queda sin botón y ningún botón
está en dos acciones. Una ranura de teclado o mouse NO DEBE aceptar un botón de joystick, y una de
joystick NO DEBE aceptar una tecla ni un clic: apretarlos no cambia nada. START no se acepta, porque
es la pausa; un eje o un gatillo analógico tampoco, salvo el derecho en Correr (`BR-CFG-036`). CUANDO el jugador aprieta Pausa —la tecla o
START— mientras espera un botón, el sistema DEBE cancelar la espera sin cambiar nada. Cada
asignación DEBE valer en el momento, como `BR-CFG-020`, y NO DEBE cambiar la tecla ni el clic de la
acción.

### BR-CFG-027 — En las interfaces, la cruceta y el joystick derecho eligen, y X aprieta

MIENTRAS hay una interfaz abierta, la cruceta y el joystick derecho DEBEN elegir, y X DEBE apretar
lo elegido. Arriba y abajo DEBEN pasar de renglón. Hacia los costados, sobre una fila con + y −,
DEBEN sumar o restar una unidad —la planilla de ventas de la computadora y las barras de
Configuraciones—; sobre una fila sin + ni −, NO DEBEN hacer nada. X sobre un botón deshabilitado NO
DEBE hacer nada, igual que un clic. El joystick derecho NO DEBE girar la vista mientras elige
(`BR-PLY-056`).

### BR-CFG-028 — Cada interfaz que se abre deja el foco en un control

CUANDO se abre una interfaz, el sistema DEBE dejar el foco en uno de sus controles habilitados,
para que la cruceta tenga por dónde empezar. Son interfaces: el menú de inicio, la pausa,
Configuraciones, la pantalla de controles, la computadora y sus programas, el programa de tickets y
sus listas, la ventanilla, la pantalla de devolución, las instrucciones del jefe y el celular. La
nota encuadrada no tiene ningún control que elegir, y en la pantalla de devolución el foco llega
con su opción, que aparece cuando llega el último mensaje.

### BR-CFG-029 — Los tres gestos del botón izquierdo tienen su equivalente en el joystick

Avanzar un diálogo DEBE poder hacerse con X. Pulsar al comprador en la ventanilla DEBE seguir al
botón de Agarrar / Soltar, que de fábrica es X. Girar lo examinado DEBE poder hacerse con el
joystick derecho mientras se examina, en proporción a la inclinación y a la velocidad a fondo del
giro de la vista (`BR-PLY-056`); la sensibilidad de Configuraciones es sólo del mouse. CUANDO hay
una nota encuadrada abierta, X NO DEBE cerrarla, como el clic izquierdo (`BR-PLY-029`), y NO DEBE
apretar el control que tenga el foco; la cierra Interactuar.

### BR-CFG-030 — Los botones del joystick se guardan como números

El sistema DEBE guardar los botones del joystick en el mismo archivo y el mismo bloque de controles
que las teclas, cada uno como el número del botón (`BR-CFG-022`). CUANDO lee las asignaciones, DEBE
validarlas como `BR-CFG-023`: un botón ilegible, que no es un botón, que es START, o de una acción
sin botón de joystick, se ignora y esa acción vuelve a su botón de fábrica; dos acciones con el
mismo botón descartan el bloque de controles completo, también las teclas. SI el archivo no guarda
botones de joystick, ENTONCES cada acción DEBE tener su botón de fábrica.

### BR-CFG-031 — La pantalla de controles tiene una pestaña por dispositivo

La pantalla de controles DEBE tener tres pestañas, **TECLADO Y MOUSE**, **JOYSTICK** y **TÁCTIL**,
en ese orden, cada una con el dibujo de su dispositivo, y DEBE mostrar una sola a la vez. La
elegida DEBE verse con el fondo claro y el texto oscuro, salvo JOYSTICK sin joystick y TÁCTIL sin
soporte táctil ni parámetro de debug de entrada (`BR-CFG-057`), que siguen apagadas. CUANDO se abre, DEBE elegir la pestaña del
último dispositivo que el jugador usó: un botón o un eje del joystick elige JOYSTICK, si hay uno
conectado. SI no, ENTONCES DEBE elegir TÁCTIL en modo táctil (`BR-CFG-037`) y TECLADO Y MOUSE fuera
de él. Las pestañas DEBEN elegirse como cualquier botón: con un toque, con el mouse y por foco, con
las flechas, Tab o la cruceta, y X o ENTER. SI hay un joystick conectado, ENTONCES L1 y R1 DEBEN
verse junto a las pestañas (salvo en vertical, `BR-CFG-058`) y pasar a la pestaña anterior y a la
siguiente, sin dar la vuelta,
MIENTRAS la pantalla no espera una entrada; esperando una, DEBEN asignarse. La pestaña JOYSTICK DEBE
mostrar «● JOYSTICK CONECTADO».

SI no hay un joystick conectado, ENTONCES la pantalla NO DEBE mostrar ningún botón del joystick, ni
L1 y R1 junto a las pestañas. La pestaña JOYSTICK DEBE seguir
visible pero apagada, y SI se la elige DEBE mostrar el aviso «CONECTÁ UN JOYSTICK PARA
CONFIGURARLO» en lugar de las acciones. CUANDO un joystick se conecta con la pantalla abierta, la
pestaña DEBE habilitarse y, salvo en vertical (`BR-CFG-058`), L1 y R1 DEBEN aparecer; la pestaña
elegida NO DEBE cambiar. CUANDO se desconecta, la pestaña DEBE apagarse, L1 y R1 DEBEN
desaparecer, y SI JOYSTICK estaba elegida, la pantalla DEBE pasar a TECLADO Y MOUSE.

TECLADO Y MOUSE y JOYSTICK DEBEN tener cada una una sola lista, con sus acciones, sin otro título
que la cabecera de sus columnas. TECLADO Y MOUSE NO DEBE tener renglón de Visión. En JOYSTICK, Visión DEBE ir justo
después de Movimiento, y Movimiento, Visión y Pausa DEBEN llevar la marca **FIJO**, verse más tenues
y no poder elegirse.
Lo que no depende de ninguna acción —ENTER y las flechas en las interfaces, X y CÍRCULO en el
joystick— NO DEBE tener renglón, y la pantalla NO DEBE llevar una ayuda de teclas.

Cada tecla dibujada, de una letra, una flecha o un clic, DEBE medir lo mismo: el ancho de la tecla
más ancha, que es un clic con su nombre en letras. Una tecla angosta se estira a ese ancho, con su
nombre centrado. En cada columna de una pestaña, PRINCIPAL y SECUNDARIA, todas las teclas y glifos
DEBEN arrancar en el mismo borde izquierdo, y la cabecera de la columna también. El recuadro del
foco DEBE enmarcar la tecla elegida con ese mismo ancho. Los
renglones DEBEN ir pegados a la cabecera, con el mismo paso en las dos pestañas y sin repartir el
alto que sobra, que queda debajo de la lista sin llegar a la línea del pie, y la grilla —nombres y
columnas— DEBE quedar centrada respecto de las pestañas. La pantalla DEBE decir qué entrada espera la
celda elegida, y el aviso de una entrada que no se pudo asignar, en una línea debajo de la línea del
pie, sin mover la grilla.

### BR-CFG-032 — Cada entrada se dibuja con su glifo

La pantalla de controles DEBE dibujar los botones del joystick como glifos y no como texto: con un
joystick PlayStation, ✕ ○ □ △ con sus colores; L1, R1, L3, R3 y START como su texto, y los de otra
familia como dice `BR-CFG-034`; los joysticks de Movimiento y Visión, como un círculo con L o
R; la cruceta, con su forma. L3 y R3, cuando una acción se reasigna a ellos, DEBEN dibujarse como
píldora, igual que L1 y R1, y no como círculo: dos caracteres no tienen aire dentro de un círculo
del alto de la tecla. Cada glifo de un botón de una celda o de un renglón FIJO DEBE ir
centrado dentro del rectángulo de una tecla, del mismo ancho y alto que las teclas de TECLADO Y
MOUSE. Los botones de hombro junto a las pestañas se dibujan como píldoras. El texto de una píldora y la letra de un
círculo DEBEN ir en el tamaño de letra de la pantalla, centrados en su contorno y separados de él, con un margen visible y parejo. DEBE dibujar las teclas como teclas
con borde, y cada clic del mouse
también como tecla, con su nombre en letras —CLICK IZQ, CLICK DER— y sin dibujo del
mouse. Una secundaria vacía DEBE dibujarse como un recuadro punteado tenue, del ancho de las teclas, que arranca en el mismo borde izquierdo que las teclas de su columna.

### BR-CFG-033 — El nombre de cada acción dice las funciones de menú que hace

Cada acción que además hace algo en una interfaz abierta DEBE llevar esa función en su nombre, detrás
de una barra: Interactuar cierra la nota encuadrada, la computadora, la caja y la ventanilla; Pausa
vuelve atrás —cierra Configuraciones, los logros, las listas desplegadas y las interfaces— además de
pausar y reanudar; Agarrar / Soltar pulsa al comprador en la ventanilla; el celular se cierra con la
misma acción que lo abre. Una acción que no hace nada en una interfaz —Movimiento, Examinar y
Agacharse— NO DEBE llevar ninguna. Cambiar la entrada de una acción cambia también su función de
menú, y el nombre es lo que lo avisa.

### BR-CFG-034 — Los glifos siguen al joystick conectado

La pantalla de controles DEBE rotular y dibujar cada botón del joystick según la familia del
joystick conectado, y lo mismo vale para los botones de hombro junto a las pestañas, el de Pausa y
el texto de cualquier botón que la pantalla nombre. La familia sale del nombre que el joystick dice
de sí mismo, que incluye el del fabricante cuando el navegador lo informa: un nombre de
PlayStation, DualShock o DualSense es PlayStation; uno de Nintendo, Switch, Joy-Con o Pro
Controller es Nintendo; cualquier otro, o ninguno reconocido, es Xbox. SI hay varios joysticks
conectados, ENTONCES manda el primero de la lista de conectados, el de menor número de dispositivo,
y no el último que se usó. CUANDO el joystick conectado cambia con la pantalla abierta, los glifos
DEBEN cambiar en el acto.

Cada familia DEBE rotular los botones por su posición, con lo que dice el joystick:

- **PlayStation:** ✕ ○ □ △ con sus colores —los glifos de siempre—, L1 y R1, L3 y R3, R2, START.
- **Xbox:** A, B, X e Y, cada una en un círculo y con su color —A verde, B rojo, X azul, Y
  amarillo—; LB y RB; LS y RS; RT; MENU en lugar de START.
- **Nintendo:** las letras van en la posición de Nintendo, no en la de Xbox: el botón de abajo es B,
  el de la derecha A, el de la izquierda Y y el de arriba X, sin color; L y R; LS y RS; ZR; + en lugar
  de START.

El gatillo derecho DEBE dibujarse como una píldora con su texto, igual que L1 y R1. Cada botón y el
gatillo de una familia DEBEN tener un rótulo distinto del de los demás de esa familia.

### BR-CFG-036 — Correr acepta el gatillo derecho

El gatillo derecho DEBE contar como apretado a partir de la mitad de su recorrido, y como suelto
por debajo. La ranura del joystick de Correr DEBE aceptar el gatillo derecho además de un botón de
joystick, y de fábrica DEBE tenerlo. Ninguna otra acción DEBE aceptar un gatillo, y ninguna
acción DEBE aceptar el gatillo izquierdo ni el eje de una palanca. Una ranura de teclado o mouse
NO DEBE aceptar un gatillo.

CUANDO el jugador elige la ranura del joystick de Correr y aprieta el gatillo derecho a más de la
mitad de su recorrido, el sistema DEBE asignárselo, y el botón que Correr tenía DEBE quedar libre
sin pasar a otra acción. CUANDO elige un botón que tiene otra acción mientras Correr está en el
gatillo, el sistema NO DEBE cambiar nada, porque esa otra acción no puede recibir un gatillo en el
intercambio de `BR-CFG-018`; un botón que nadie tiene sí se asigna. Apretar el gatillo derecho
esperando cualquier otra ranura NO DEBE cambiar nada y la espera DEBE seguir. La asignación con el
gatillo DEBE guardarse y leerse como las demás (`BR-CFG-022`, `BR-CFG-023`): una acción que no es
Correr guardada con un gatillo es ilegible. Correr DEBE responder apenas el gatillo pasa la mitad
de su recorrido (`BR-CFG-020`).

### BR-CFG-035 — Un archivo de antes de Correr conserva lo que el jugador eligió

SI el bloque de asignaciones guardado no tiene la acción Correr, ENTONCES el sistema DEBE cargar
Correr con su entrada de fábrica. Y SI además la principal de Agacharse guardada es Espacio,
ENTONCES DEBE cargarla como Ctrl, que es el esquema de fábrica de ahora: Espacio era el de antes de
Correr. SI otra ranura del archivo ya tiene Ctrl, ENTONCES Agacharse DEBE conservar Espacio. Cualquier
otra entrada de Agacharse —su secundaria, su botón de joystick o una principal distinta de
Espacio— DEBE conservarse. Un archivo que ya tiene Correr NO DEBE cambiar Agacharse: lo que
guarda lo eligió el jugador.

### BR-CFG-037 — El modo de entrada decide cuándo se juega con el dedo

El modo de entrada DEBE tener tres valores: **Automático**, que es el defecto, **Táctil** y
**Teclado y mouse**. Sin el parámetro de debug de entrada en la URL de la build web (y siempre fuera
de la web), el juego DEBE operar en Automático e ignorar cualquier modo guardado distinto de
Automático sin reescribir el archivo; los modos fijos **Táctil** y **Teclado y mouse** sólo rigen
con ese parámetro habilitado. Con el parámetro de debug de entrada habilitado, en Táctil el juego
DEBE estar en modo táctil, aunque lleguen un mouse o una tecla, y en Teclado y mouse NO DEBE estarlo,
aunque lleguen toques. En Automático, el primer toque en
la pantalla DEBE activar el modo táctil, y un movimiento del mouse, un clic del mouse o una tecla
DEBEN apagarlo; manda el último que llegó. Antes de la primera entrada NO DEBE estar en modo táctil.
Los movimientos y clics de mouse que el juego recibe como copia de un toque NO DEBEN contar como
mouse: cuentan como el toque. En un dispositivo sin puntero fino —un teléfono sin mouse—, un
movimiento o un clic de mouse NO DEBE apagar el modo táctil: el navegador entrega el dedo que se
arrastra también como movimiento de mouse. Lo que se escribe en un campo de texto NO DEBE apagar
el modo táctil: en el teléfono sale del teclado en pantalla. Un cambio de modo DEBE valer en el momento
(`BR-CFG-009`), sin reiniciar y sin soltar lo que se lleva en la mano. Qué hace un toque en modo
táctil es de [`player-actions`](../player-actions/player-actions.md). CUANDO el modo táctil
cambia —sea desde Configuraciones o de forma automática—, el sistema DEBE mostrar el aviso
«CARGANDO LA NUEVA ENTRADA» con el estilo de carga existente al menos un cuadro antes de reacomodar
las pantallas, y DEBE ocultarlo cuando el diseño nuevo ya está en pantalla. SI hay un dedo o un
botón del mouse apoyado, ENTONCES el reacomodo DEBE esperar a que se suelte y el aviso DEBE seguir
a la vista hasta que termine. MIENTRAS el aviso está a la vista, el sistema NO DEBE aceptar otro
cambio de modo de entrada. Un cambio de preferencia que no cambia el modo táctil NO DEBE mostrar el
aviso ni reacomodar las pantallas. CUANDO el cambio ocurre con Configuraciones abierta —sin la
pantalla de controles encima—, el sistema DEBE conservar visibles el fondo y el marco de
Configuraciones (cabecera y pie), ocultar su lista central de opciones, impedir la interacción con
«Volver» y mostrar el aviso sobre Configuraciones en ese espacio libre; SI la carga empieza con
Configuraciones ya abierta y hay una entrada apoyada, la lista DEBE esperar a que se suelte antes
de ocultarse y «Volver» antes de dejar de responder para que el gesto inicial no se pierda. Al
terminar la carga, o si Configuraciones se cierra, DEBE restaurar la lista y «Volver», y devolver
el foco a un control habilitado cuando Configuraciones sigue abierta. SI Configuraciones se abre
mientras una carga sigue en curso, la lista central DEBE quedar oculta y «Volver» DEBE quedar sin
respuesta de inmediato hasta que termine esa carga —aunque todavía haya una entrada apoyada—, y
ambos DEBEN recuperar la interacción y el foco al cerrarse el aviso. Fuera de Configuraciones, o
con la pantalla de controles abierta, el aviso DEBE mostrarse sobre toda la pantalla con fondo
oscuro.

### BR-CFG-038 — El modo de entrada se guarda con las preferencias

El sistema DEBE guardar el modo de entrada en el mismo archivo de las preferencias, con su propia
clave, y cada cambio DEBE llegar al disco en el momento (`BR-CFG-012`). Sin el parámetro de debug de
entrada, un modo guardado distinto de Automático DEBE ignorarse al aplicar y NO DEBE borrarse ni
reescribirse del archivo. SI el archivo no lo guarda, o guarda un valor que no es uno de los tres,
ENTONCES DEBE usar Automático y conservar las demás preferencias y asignaciones. Volver al menú y
empezar un nuevo juego NO DEBEN tocarlo (`BR-CFG-011`).

### BR-CFG-047 — Con el diseño táctil, Configuraciones se usa con el dedo

MIENTRAS la pantalla usa el diseño táctil ([`player-actions`](../player-actions/player-actions.md),
BR-PLY-100), Configuraciones DEBE usar un diseño en columna: el nombre de cada fila arriba de sus
controles, y los controles a lo ancho de la pantalla. En apaisado táctil las filas DEBEN
repartirse en dos o tres columnas alineadas, con el nombre de cada fila a la izquierda de sus
controles —todos los controles de una columna arrancando en el mismo borde izquierdo y las barras del
mismo ancho—, de modo que todas entren sin desplazarse y «Volver» quede abajo a la derecha en la
solapa del pie del marco, sin tapar ninguna (BR-PLY-101 de [`player-actions`](../player-actions/player-actions.md));
se usan las menos columnas que lo logran. SI no entran en tres, ENTONCES quedan en una columna, con
el nombre arriba y a lo sumo un ancho de lectura, y la lista se desplaza. En un teléfono de 390×844
puntos, y en apaisado táctil de 863×308, 844×390 y de 1180×820, cada barra y cada botón DEBE medir al
menos 44×44 puntos, y el texto al menos 16 puntos. Con la letra de siempre, en 390×844 la lista DEBE entrar entera, sin desplazarse. El lugar
del bloque y su aire son los de BR-PLY-098 de
[`player-actions`](../player-actions/player-actions.md). «Volver» DEBE quedar al pie del bloque, o abajo a la derecha en apaisado táctil,
quieto mientras la lista se desplaza. Nada DEBE salirse a lo ancho, tampoco con la letra al máximo
(`BR-CFG-008`). Nada DEBE quedar fuera del área segura del teléfono. En apaisado de
escritorio la pantalla DEBE verse como antes de este diseño. CUANDO la pantalla gira, o el modo de
entrada cambia, DEBE reacomodarse sin cerrarse, sin cambiar un valor y sin perder el lugar de la
lista.

### BR-CFG-048 — La lista se desplaza con el dedo, y la barra se arrastra

SI las filas no entran en la pantalla, ENTONCES arrastrar el dedo fuera de las barras DEBE
desplazar la lista, también cuando el arrastre empieza sobre un botón, y ese botón NO DEBE
apretarse. Arrastrar sobre una barra DEBE cambiar su valor (`BR-CFG-004`) y NO DEBE desplazar la
lista.

### BR-CFG-057 — La pestaña TÁCTIL muestra cómo se juega con el dedo

La pestaña **TÁCTIL** DEBE seguir visible siempre, con cualquier modo de entrada y con o sin
joystick. Sin el parámetro de debug de entrada, DEBE estar habilitada sólo cuando el dispositivo
soporta toques —en la web, si informa puntos de toque mayores que cero o un puntero grueso, aunque
todavía no haya llegado ningún toque; fuera de la web, si el motor informa pantalla táctil—. SI no
soporta toques ni está habilitado el parámetro de debug de entrada, ENTONCES la pestaña TÁCTIL DEBE
verse apagada, y SI se la elige DEBE mostrar un aviso en lugar del celular de ejemplo y las
leyendas. Con soporte táctil o con el parámetro de debug de entrada habilitado, DEBE mostrar un
celular de ejemplo con los controles del local del
modo táctil (`player-actions`), en la orientación de la pantalla: apaisado en una pantalla
apaisada y vertical en una vertical. Sus botones DEBEN ser los del local, con el mismo dibujo, en
los mismos lugares y con los mismos tamaños que en una pantalla de esa orientación. El joystick,
que en el local aparece donde apoya el pulgar, DEBE verse en la mitad izquierda bajo un dedo, con
su tamaño y su dibujo, sin tapar ningún botón. El celular de ejemplo NO DEBE mostrar la hora.
Debajo DEBE haber dos leyendas, cada renglón con su ícono y su texto. La primera: «Apoyá a la
izquierda: Moverse», «Deslizar a la derecha: Mirar», «Interactuar», «Examinar» y «Agacharse». La
segunda: «Agarrar / Soltar», «Abrir el celular», «Pausa» y «Salir de interfaces». Junto a las
leyendas DEBE haber una nota que diga que Agarrar, Interactuar y Examinar aparecen cuando se pueden
usar: en apaisado entre las dos, y en vertical debajo. En el diseño apaisado las leyendas llevan el
tamaño de letra de su diseño, y en el vertical, el de la lista. La pestaña es sólo
informativa: NO DEBE ofrecer reasignar nada, NO DEBE esperar una entrada y los controles dibujados
NO DEBEN responder. En el diseño apaisado, una flecha a la izquierda DEBE pasar a la pestaña
JOYSTICK.

### BR-CFG-058 — La pantalla de controles tiene diseño táctil

CUANDO la pantalla usa el diseño táctil ([`player-actions`](../player-actions/player-actions.md),
BR-PLY-100), la pantalla de controles DEBE usar su diseño en columna, que ocupa la pantalla entera: el título arriba, la lista o el celular de ejemplo en el medio y, al
pie, las pestañas en una fila y VOLVER, quietos mientras la lista se desplaza. En apaisado táctil,
las pestañas van en la columna izquierda y VOLVER va abajo a la derecha, alojado en la solapa del
pie del marco igual que en Logros y Configuraciones, sin pisar la línea del pie. En TÁCTIL en
vertical las leyendas van debajo del celular en una sola columna; en apaisado táctil con ancho
suficiente se reparten en dos columnas balanceadas debajo del celular, centradas junto con él, y el
celular de ejemplo conserva la orientación de la pantalla con tamaño legible. Lo que no entra en el alto DEBE alcanzarse
desplazando la lista con el dedo, y nada DEBE salirse a lo ancho. En un teléfono de 360×800 a 430×932, y en apaisado táctil de 640×360 a 1180×820, el texto DEBE medir al menos 16 puntos, cada pestaña, cada tecla y VOLVER al menos 44×44
puntos, y nada DEBE quedar fuera del área segura del teléfono. El diseño táctil
no tiene flecha, porque las pestañas ya quedan a mano. Tampoco DEBE mostrar L1 y R1 junto a ellas,
aunque haya un joystick conectado; los dos siguen pasando de pestaña. CUANDO la pantalla gira, o el modo de entrada cambia, el
sistema DEBE cambiar de diseño en el momento, y NO DEBE cambiar la pestaña elegida ni dejar a medias
la espera de una entrada. En apaisado de escritorio DEBE usar el diseño apaisado.

## Criterios de aceptación

### AC-CFG-001 — Las ocho filas *(verifica BR-CFG-001)*

DADO Configuraciones abierta ENTONCES muestra efectos, música, brillo, sensibilidad, textos,
lenguaje, controles y entrada, en ese orden; cada una de las cinco primeras tiene un − a la izquierda de su barra y un
+ a la derecha; lenguaje muestra «ESPAÑOL» entre un < y un >, y los dos están deshabilitados; controles muestra
un botón «AJUSTAR»; entrada muestra el modo en uso entre un < y un >, y sin el parámetro de debug
de entrada los dos están deshabilitados.

### AC-CFG-002 — La tabla de valores *(verifica BR-CFG-002)*

DADO ninguna preferencia ajustada ENTONCES efectos y música están en 100 %, brillo en 100 %,
sensibilidad en 1× y textos en 1×. DADO cada preferencia CUANDO se la recorre con + desde su
mínimo hasta que + deja de cambiarla ENTONCES pasa por 11 valores en efectos, música y brillo, y
por 8 en sensibilidad y textos, y termina en 100 %, 100 %, 150 %, 2× y 1,5×.

### AC-CFG-003 — Los topes *(verifica BR-CFG-003)*

DADO efectos en 100 % CUANDO se aprieta + ENTONCES sigue en 100 % y no se escribe nada. DADO
música en 0 % CUANDO se aprieta − ENTONCES sigue en 0 % y no se escribe nada. DADO textos en
1,4× CUANDO se aprieta + ENTONCES queda en 1,5×; CUANDO se aprieta + otra vez ENTONCES sigue en
1,5× y no se escribe nada. DADO sensibilidad en 0,5× CUANDO se aprieta − ENTONCES queda en
0,25×; CUANDO se aprieta − otra vez ENTONCES sigue en 0,25×.

### AC-CFG-004 — Arrastrar da lo mismo que los botones *(verifica BR-CFG-004)*

DADO brillo en 100 % CUANDO se arrastra la barra hasta 123 % ENTONCES queda en 120 %, el mismo
valor que dos + desde 100 %. DADO sensibilidad CUANDO se arrastra hasta 1,1× ENTONCES queda en
1×; hasta 1,2×, en 1,25×.

### AC-CFG-005 — Los volúmenes *(verifica BR-CFG-005)*

DADO efectos y música en 100 % ENTONCES los cuatro buses están en 0 dB. DADO efectos en 0 %
ENTONCES ambiente, efectos e interfaz están en silencio y música sigue en 0 dB. DADO música en
0 % ENTONCES música está en silencio y los otros tres siguen en 0 dB. DADO efectos en 50 %
ENTONCES los tres buses están en 20·log10(0,5) ≈ −6,02 dB, y con 10 % en −20 dB.
DADO un archivo con efectos en 150 % CUANDO se lo lee ENTONCES efectos queda en 100 % y ningún
bus pasa de 0 dB.

### AC-CFG-006 — La sensibilidad *(verifica BR-CFG-006)*

DADO un mismo movimiento del mouse ENTONCES con 1× la vista gira lo mismo que con la sensibilidad
de fábrica, con 2× gira el doble y con 0,25× la cuarta parte. DADO algo en examen y el mismo
arrastre ENTONCES con 2× gira el doble que con 1×, y con 0,25× la cuarta parte.

### AC-CFG-007 — El brillo *(verifica BR-CFG-007)*

DADO brillo en 50 % ENTONCES la interfaz se dibuja con su brillo multiplicado por 0,5; en 150 %,
por 1,5; en 100 %, sin cambio. DADO el local con el brillo de hoy CUANDO brillo pasa a 50 %
ENTONCES el brillo del local es el de hoy multiplicado por 0,5; en 150 %, por 1,5; en 100 %, el
de hoy, aunque antes haya pasado por otros valores.

### AC-CFG-008 — Los textos *(verifica BR-CFG-008)*

DADO un texto de la interfaz que hoy mide 40 CUANDO textos pasa a 1,5× ENTONCES mide 60; a 0,8×,
32; a 1×, 40. DADO textos que pasó por 1,5× y después por 0,8× CUANDO vuelve a 1× ENTONCES cada
texto mide lo mismo que antes de tocar la barra. DADO textos en 1,5× ENTONCES ningún texto de
Configuraciones se recorta, ni a 1920 × 1080 ni a 1280 × 720.
DADO Configuraciones abierta CUANDO se cambia textos ENTONCES los tamaños visibles se
conservan; CUANDO se vuelve con «Volver» o Esc ENTONCES se aplica la escala elegida.

### AC-CFG-009 — En el momento *(verifica BR-CFG-009)*

DADO Configuraciones abierta y música en 100 % CUANDO la barra pasa a 50 % ENTONCES el bus de
música ya cambió, con la pantalla todavía abierta. DADO Configuraciones abierta desde la pausa
CUANDO sensibilidad pasa a 2× y se reanuda ENTONCES el primer giro de la vista ya gira el doble
que con 1×.

### AC-CFG-010 — Los dos menús la abren *(verifica BR-CFG-010)*

DADO el menú de inicio CUANDO se elige configuraciones ENTONCES Configuraciones está en
pantalla sobre el mismo fondo, sin los controles ni el título del menú anterior. CUANDO se
elige «Volver» ENTONCES vuelve el menú de inicio. DADO el menú de pausa CUANDO se elige configuraciones ENTONCES Configuraciones está en
pantalla, el juego sigue en pausa y el cursor está suelto; CUANDO se la cierra ENTONCES el menú
de pausa está en pantalla con el foco en reanudar.

### AC-CFG-011 — Borrar la partida no borra las preferencias *(verifica BR-CFG-011)*

DADO música en 30 % y un guardado CUANDO la partida termina y se borra el guardado ENTONCES
música sigue en 30 %. DADO lo mismo CUANDO se empieza un nuevo juego ENTONCES el guardado se
borra y música sigue en 30 %. DADO el juego en la web con música en 30 % CUANDO se recarga la
página en el mismo navegador ENTONCES música sigue en 30 %.

### AC-CFG-012 — Se escribe en el momento *(verifica BR-CFG-012)*

DADO Configuraciones abierta CUANDO se aprieta + en brillo ENTONCES, antes de cerrar la pantalla,
leer las preferencias del disco devuelve el brillo nuevo. DADO preferencias escritas CUANDO se
las lee en otro arranque ENTONCES vuelven los cinco valores, cada uno con su tipo.

### AC-CFG-013 — Al abrir el juego *(verifica BR-CFG-013)*

DADO preferencias guardadas con música en 0 % CUANDO abre el juego ENTONCES el bus de música ya
está en silencio antes del primer sonido del menú de inicio. DADO sensibilidad 2× guardada
CUANDO se vuelve al menú y se empieza otra partida ENTONCES la vista gira el doble que con 1×.

### AC-CFG-014 — El archivo malo *(verifica BR-CFG-014)*

DADO preferencias sin el campo de textos y con música en 30 % ENTONCES textos queda en 1× y
música en 30 %. DADO efectos con un texto en vez de un número ENTONCES efectos queda en 100 %.
DADO sensibilidad en 0 ENTONCES queda en 1×; en 2,5×, también. DADO brillo en 40 % ENTONCES queda
en 100 %. DADO un archivo ilegible CUANDO abre el juego ENTONCES las cinco preferencias están en
su defecto y el menú de inicio aparece. DADO que no hay archivo ENTONCES las cinco están en su
defecto.

### AC-CFG-015 — La fila y la pantalla de controles *(verifica BR-CFG-015)*

DADO Configuraciones abierta ENTONCES la fila «CONTROLES», con el botón «AJUSTAR», está debajo de
lenguaje. CUANDO se aprieta «AJUSTAR» ENTONCES la pantalla de controles está en pantalla, con sus
tres pestañas; CUANDO llega la tecla de Pausa ENTONCES vuelve Configuraciones y la pantalla
de controles ya no está. DADO Configuraciones abierta desde la pausa CUANDO se abre y se cierra la pantalla de
controles ENTONCES el juego sigue en pausa y el cursor sigue suelto.

### AC-CFG-016 — Las ocho acciones y su esquema de fábrica *(verifica BR-CFG-016)*

DADO ninguna asignación guardada ENTONCES la pestaña TECLADO Y MOUSE muestra once renglones, con
estos nombres: Adelante, Atrás, Izquierda, Derecha, Abrir la interfaz del celular, Examinar,
Agacharse, Correr, Agarrar / Soltar, Interactuar y Pausa. Adelante tiene W de principal y la flecha arriba
de secundaria, Atrás S y la flecha abajo, Izquierda A y la flecha izquierda, y Derecha D y la flecha
derecha. El celular está en Q, Examinar en E, Agacharse en Ctrl, Correr en Shift, Agarrar / Soltar en el
clic izquierdo, Interactuar en el clic derecho y Pausa en Esc, y las secundarias de esas siete
acciones están vacías. DADO la partida recién abierta ENTONCES las entradas de cada acción en el motor son
esas.

### AC-CFG-017 — Una tecla o un botón, en cualquier acción *(verifica BR-CFG-017)*

DADO Agarrar / Soltar en el clic izquierdo CUANDO se elige y se aprieta F ENTONCES queda en F;
DADO Examinar en E CUANDO se elige y se aprieta el clic central ENTONCES queda en el clic
central. DADO Examinar elegida CUANDO se mueve el mouse o se gira la rueda ENTONCES sigue en E y espera
otra entrada; CUANDO llega la tecla de Pausa ENTONCES la espera se cancela y sigue en E.
DADO la web CUANDO se elige Examinar y se aprieta Esc ENTONCES sigue en E; DADO la web CUANDO se
elige Pausa y se aprieta Esc ENTONCES sigue en Esc. DADO el juego de escritorio CUANDO se asigna
Esc a Examinar ENTONCES queda en Esc, y Pausa recibe E.

### AC-CFG-018 — El intercambio *(verifica BR-CFG-018)*

DADO Examinar en E y Agacharse en Ctrl CUANDO se asigna Ctrl a Examinar ENTONCES Examinar
queda en Ctrl y Agacharse en E. DADO Agarrar / Soltar en el clic izquierdo e Interactuar en el
clic derecho CUANDO se asigna el clic izquierdo a Interactuar ENTONCES Interactuar queda en el clic
izquierdo y Agarrar / Soltar en el clic derecho. DADO adelante en W y en la flecha arriba CUANDO se
asigna W a la secundaria de adelante ENTONCES la secundaria queda en W y la principal en la flecha
arriba. DADO izquierda en A y derecha en D CUANDO se asigna D a la principal de izquierda ENTONCES
queda en D y la principal de derecha en A. En cada caso las entradas que no están
vacías son todas distintas. DADO Examinar en E CUANDO se asigna E a Examinar
ENTONCES nada cambia y no se escribe nada.

### AC-CFG-019 — Las ranuras *(verifica BR-CFG-019)*

DADO Movimiento de fábrica CUANDO se asigna la tecla H a la secundaria de adelante ENTONCES
adelante tiene W de principal y H de secundaria, y las demás direcciones conservan sus dos
entradas. DADO adelante en W y en la flecha arriba CUANDO se asigna la flecha arriba a la principal
de adelante ENTONCES la principal queda en la flecha arriba y la secundaria en W, y ninguna otra
acción cambia. DADO una asignación a una acción o a una ranura que no existe ENTONCES no cambia nada.

### AC-CFG-020 — Vale en el momento *(verifica BR-CFG-020)*

DADO Agarrar / Soltar asignada a F CUANDO llega F con algo al alcance ENTONCES la mano lo agarra y
el clic izquierdo ya no lo hace. DADO Pausa asignada a P CUANDO llega P ENTONCES el juego se
pausa; CUANDO llega P otra vez ENTONCES se reanuda; CUANDO llega Esc con la partida en curso
ENTONCES no se pausa por esa tecla. DADO Pausa en P y Configuraciones abierta CUANDO llega P
ENTONCES se cierra, y Esc no la cierra. DADO una asignación hecha con la pausa abierta CUANDO se
reanuda ENTONCES vale sin volver al menú. DADO Agarrar / Soltar en F y la ventanilla abierta con un
comprador CUANDO llega F ENTONCES el comprador avanza, y el clic izquierdo no lo hace. DADO Agarrar
/ Soltar en F ENTONCES el clic izquierdo sigue avanzando un diálogo, girando lo examinado al
arrastrar y arrastrando la lista de la caja.

### AC-CFG-021 — La web sigue pausando con Esc *(verifica BR-CFG-021)*

DADO la web, Pausa en P y el cursor tomado CUANDO el navegador lo suelta con Esc ENTONCES el juego
queda en pausa; CUANDO llega P ENTONCES también. DADO la web y Pausa en Esc CUANDO el navegador
suelta el cursor ENTONCES el juego queda en pausa una sola vez.

### AC-CFG-022 — Las asignaciones se guardan *(verifica BR-CFG-022)*

DADO Examinar asignada a F CUANDO se lee el archivo del disco, antes de cerrar la pantalla,
ENTONCES Examinar está en F. DADO lo mismo CUANDO se vuelve al menú y se entra otra vez ENTONCES
sigue en F. DADO un guardado y Examinar en F CUANDO se empieza un nuevo juego ENTONCES el guardado
se borra y Examinar sigue en F. DADO preferencias guardadas sin asignaciones ENTONCES cada ranura
tiene su entrada de fábrica y las cinco preferencias conservan su valor. DADO un archivo con
música en 30 % y Examinar en F CUANDO abre el juego ENTONCES música está en 30 % y Examinar en F
desde el primer cuadro.

### AC-CFG-023 — El esquema roto *(verifica BR-CFG-023)*

DADO una asignación de una acción que no existe ENTONCES se ignora y las ocho acciones tienen su
entrada de fábrica. DADO Examinar con una entrada ilegible —un tipo desconocido o un código que
no es número— y Agacharse en F ENTONCES Examinar vuelve a E y Agacharse conserva F. DADO Examinar
y Agacharse guardadas las dos en F ENTONCES se descarta el bloque completo: las ocho acciones
tienen su entrada de fábrica. DADO Examinar con una entrada ilegible y Agacharse guardada en E
ENTONCES restaurar Examinar a E repite E, y se descarta el bloque completo. DADO la principal
y la secundaria de adelante guardadas las dos en H ENTONCES se descarta el bloque completo.
DADO un archivo ilegible ENTONCES las cinco preferencias están en su defecto y las ocho acciones
en su entrada de fábrica. En cada caso de descarte, una música guardada en 30 % sigue en 30 %.

### AC-CFG-024 — La tecla de fábrica es la de fábrica *(verifica BR-CFG-024)*

DADO Interactuar asignada a G ENTONCES lo que el contrato de las acciones del jugador atribuye al
clic derecho lo hace G, y el clic derecho no lo hace. DADO Pausa asignada a P ENTONCES lo que
`BR-SAV-016` atribuye a Esc lo hace P.

### AC-CFG-025 — El esquema de fábrica del joystick *(verifica BR-CFG-025)*

DADO ninguna asignación guardada ENTONCES Agarrar / Soltar está en X, Interactuar en R1, Agacharse
en L1, Correr en el gatillo derecho, Abrir la interfaz del celular en CÍRCULO y Examinar en CUADRADO, y cada acción conserva su
tecla o clic de fábrica. DADO Movimiento o Pausa ENTONCES ninguna tiene botón de joystick que se
pueda reasignar.

### AC-CFG-026 — La pantalla de controles reasigna el joystick *(verifica BR-CFG-026)*

DADO la pestaña JOYSTICK ENTONCES muestra seis renglones de botón, cada uno con el suyo, y los
renglones FIJO de Movimiento, Visión y Pausa, que no se pueden elegir para reasignar. DADO la pestaña
abierta CUANDO se abre ENTONCES el foco está en el botón de la primera acción, y CUANDO se aprieta
abajo en la cruceta ENTONCES pasa al renglón de botón siguiente. DADO Examinar en CUADRADO CUANDO se
elige su botón y se aprieta L1 ENTONCES Examinar queda en L1, Agacharse en CUADRADO, y las teclas
de las dos no cambian. DADO Examinar eligiendo su botón CUANDO se aprieta una tecla o un clic
ENTONCES no cambia nada; DADO Examinar eligiendo su tecla CUANDO se aprieta un botón de joystick
ENTONCES no cambia nada. DADO esperando un botón CUANDO se aprieta START o Esc ENTONCES la espera
se cancela y no cambia nada; CUANDO se aprieta un gatillo analógico ENTONCES no cambia nada. DADO
Examinar en L1 CUANDO llega L1 con algo al alcance ENTONCES la mano lo examina y CUADRADO ya no.

### AC-CFG-027 — Cruceta y joystick derecho eligen, y X aprieta *(verifica BR-CFG-027)*

DADO Configuraciones abierta CUANDO se aprieta abajo en la cruceta ENTONCES el foco pasa al
renglón siguiente; CUANDO se inclina el joystick derecho hacia arriba, al anterior. DADO el foco
en la barra de efectos al 50 % CUANDO se aprieta a la derecha ENTONCES sube un paso, y a la
izquierda baja un paso. DADO el foco en el renglón de lenguaje, con los botones deshabilitados,
CUANDO se aprieta a la derecha ENTONCES no cambia nada. DADO la planilla de ventas con una fila
elegida CUANDO se aprieta a los costados ENTONCES suma o resta una unidad. DADO el foco en un botón
CUANDO se aprieta X ENTONCES se aprieta; si está deshabilitado, no pasa nada. DADO una interfaz
abierta y el joystick derecho a fondo ENTONCES la vista no gira.

### AC-CFG-028 — Cada interfaz deja el foco *(verifica BR-CFG-028)*

DADO cada interfaz de la lista, CUANDO se abre ENTONCES el foco está en un control habilitado, y
CUANDO se aprieta abajo en la cruceta ENTONCES el foco se mueve o queda en el último renglón.

### AC-CFG-029 — Los gestos del botón izquierdo con el joystick *(verifica BR-CFG-029)*

DADO un diálogo en pantalla CUANDO se aprieta X ENTONCES avanza, igual que el clic izquierdo. DADO
un comprador en la ventanilla CUANDO se aprieta X ENTONCES se lo pulsa; con Agarrar / Soltar
reasignada a L1, L1 lo pulsa y X no. DADO un objeto examinado CUANDO se inclina el joystick
derecho hacia la derecha ENTONCES el objeto gira, y a inclinación cero no gira. DADO una nota
encuadrada abierta con un botón con el foco CUANDO se aprieta X ENTONCES la nota sigue abierta y
el botón no se aprieta; CUANDO se aprieta Interactuar ENTONCES la nota se cierra.

### AC-CFG-030 — Los botones del joystick se guardan y se validan *(verifica BR-CFG-030, BR-CFG-022, BR-CFG-023)*

DADO Examinar asignada a L1 CUANDO se lee el archivo del disco ENTONCES guarda el número del botón
de L1 junto a las teclas, sin nombrar ningún evento. DADO eso CUANDO se vuelve al menú y se entra
otra vez ENTONCES sigue en L1. DADO Examinar con un botón ilegible y Agacharse en R1 ENTONCES
Examinar vuelve a CUADRADO y Agacharse conserva R1. DADO Examinar con el botón de START ENTONCES
vuelve a CUADRADO. DADO Examinar y Agacharse guardadas las dos en L1 ENTONCES se descarta el bloque
completo: el joystick y las teclas tienen su entrada de fábrica y una música guardada en 30 % sigue
en 30 %. DADO un archivo sin botones de joystick ENTONCES cada acción tiene su botón de fábrica.

### AC-CFG-031 — Las tres pestañas *(verifica BR-CFG-031)*

DADO la pantalla de controles abierta ENTONCES tiene las pestañas TECLADO Y MOUSE, JOYSTICK y
TÁCTIL, en ese orden, cada una con el dibujo de su dispositivo, y se ve el contenido de una sola.
DADO TECLADO Y MOUSE CUANDO se elige JOYSTICK ENTONCES se ve el contenido de JOYSTICK y no el de
TECLADO Y MOUSE, y al revés. DADO TECLADO Y MOUSE o JOYSTICK ENTONCES tiene una sola lista. DADO TECLADO Y MOUSE ENTONCES no tiene renglón de
Visión, y DADO JOYSTICK, Visión va justo después de Movimiento. DADO cada pestaña ENTONCES sus renglones
van pegados a la cabecera con el mismo paso, el alto que sobra queda debajo sin pisar la línea del
pie, y la lista queda centrada respecto de las pestañas.

### AC-CFG-032 — La pestaña con la que se abre *(verifica BR-CFG-031)*

DADO que el último dispositivo usado fue un botón del joystick, o un eje inclinado a fondo CUANDO se
abre la pantalla ENTONCES está elegida JOYSTICK. DADO que fue una tecla, un clic o mover el mouse,
fuera del modo táctil, ENTONCES está elegida TECLADO Y MOUSE. DADO que no hubo ninguna entrada
todavía, o que el último dispositivo fue el joystick y ya no hay ninguno conectado, fuera del modo
táctil, ENTONCES TECLADO Y MOUSE. DADO un eje del joystick en reposo ENTONCES no cuenta como una
entrada. DADO el modo táctil CUANDO se abre ENTONCES está elegida TÁCTIL, también desde la pausa en
plena noche. DADO el modo táctil y después un botón del joystick ENTONCES está elegida JOYSTICK.

### AC-CFG-033 — L1 y R1 cambian de pestaña *(verifica BR-CFG-031)*

DADO un joystick conectado, TECLADO Y MOUSE y la pantalla sin esperar una entrada CUANDO llega R1
ENTONCES se ve JOYSTICK; CUANDO llega otra vez R1 ENTONCES se ve TÁCTIL; una tercera vez, sigue en
TÁCTIL, sin dar la vuelta. CUANDO llega L1 ENTONCES se ve JOYSTICK; otra vez, TECLADO Y MOUSE; una
tercera, sigue en TECLADO Y MOUSE. DADO la pantalla esperando un botón de joystick CUANDO llega L1
ENTONCES se asigna a la ranura elegida y la pestaña no cambia. DADO un joystick conectado CUANDO se
elige JOYSTICK con el mouse, o por foco, ENTONCES se ve. DADO cada pestaña ENTONCES su botón puede
tomar el foco.

### AC-CFG-034 — La pantalla detecta el joystick *(verifica BR-CFG-031)*

DADO el diseño apaisado y un joystick conectado ENTONCES la pestaña JOYSTICK dice
«● JOYSTICK CONECTADO», está habilitada y L1 y R1 se ven junto a las pestañas; DADO ninguno ENTONCES no dice nada, está apagada y L1 y R1 no
se ven. DADO ningún joystick CUANDO se elige JOYSTICK ENTONCES se ve el aviso de conectar un joystick
y ninguna acción. DADO el diseño apaisado y la pantalla abierta en TECLADO Y MOUSE CUANDO se conecta
un joystick ENTONCES la pestaña se habilita, L1 y R1 aparecen y sigue elegida TECLADO Y MOUSE. DADO la
pantalla abierta en JOYSTICK CUANDO se desconecta ENTONCES la pestaña se apaga, L1 y R1 desaparecen y
pasa a TECLADO Y MOUSE.

### AC-CFG-035 — Los renglones fijos *(verifica BR-CFG-031)*

DADO la pestaña TECLADO Y MOUSE ENTONCES ningún renglón lleva la marca FIJO. DADO la
pestaña JOYSTICK ENTONCES Movimiento, Visión y Pausa la llevan y no se pueden elegir.

### AC-CFG-036 — Los glifos *(verifica BR-CFG-032)*

DADO la pestaña JOYSTICK de un joystick PlayStation ENTONCES el botón de cada acción es un glifo y no
un texto: X, CÍRCULO, CUADRADO y TRIÁNGULO con su color de PlayStation, L1 y R1, y START en Pausa; cada uno, igual que los
glifos de Movimiento y Visión, va centrado dentro de un rectángulo del mismo ancho y alto que una
tecla de TECLADO Y MOUSE, y la letra de Movimiento y Visión, igual que L1 y R1 junto a las pestañas, va centrada en su
contorno, sin tocarlo. DADO la
pestaña TECLADO Y MOUSE ENTONCES una tecla es una tecla con borde y cada clic, una tecla con su nombre en letras, distinto
del clic izquierdo al derecho. DADO un botón de joystick sin glifo propio
ENTONCES se lee por su nombre. DADO Examinar con L3 o con R3 CUANDO se mira su celda ENTONCES el
glifo es una píldora y no un círculo, igual que el de L1, y su texto no toca el borde. DADO cada pestaña ENTONCES cada tecla y cada ranura vacía miden lo mismo, el ancho de
la tecla más ancha, y en cada columna todas arrancan en el mismo borde
izquierdo, como la cabecera de la columna. DADO una celda esperando una entrada ENTONCES no cambia el
tamaño ni la posición de ninguna celda.

### AC-CFG-037 — Las secundarias de fábrica *(verifica BR-CFG-016)*

DADO ninguna asignación guardada ENTONCES Adelante, Atrás, Izquierda y Derecha tienen la flecha de su
dirección de secundaria. DADO Agarrar / Soltar, Interactuar, Examinar, Agacharse, el celular y
Pausa ENTONCES su secundaria está vacía y la pantalla la dibuja como un recuadro punteado, sin texto.

### AC-CFG-038 — Una secundaria acepta y vale *(verifica BR-CFG-019, BR-CFG-017, BR-CFG-020)*

DADO Examinar con la secundaria vacía CUANDO se elige esa celda y se aprieta F ENTONCES la
secundaria queda en F y la principal sigue en E. DADO lo mismo CUANDO se aprieta el clic central
ENTONCES queda en el clic central. DADO esa celda CUANDO se aprieta un botón de joystick ENTONCES no
cambia nada. DADO Examinar con E y F CUANDO llega E ENTONCES la mano examina, y CUANDO llega F
también. DADO Pausa con Esc y P CUANDO llega P ENTONCES se pausa, y CUANDO llega otra vez ENTONCES
se reanuda. DADO la web CUANDO se elige la secundaria de Examinar y se aprieta Esc ENTONCES no cambia
nada; CUANDO se elige la de Pausa ENTONCES queda en Esc.

### AC-CFG-039 — SUPR vacía una secundaria *(verifica BR-CFG-019)*

DADO Examinar con F de secundaria CUANDO se elige esa celda y se aprieta SUPR ENTONCES la secundaria
queda vacía, la principal sigue en E y F ya no examina. DADO la flecha arriba de secundaria de
Adelante CUANDO se le aprieta SUPR ENTONCES queda vacía. DADO la principal de Examinar CUANDO se
aprieta SUPR ENTONCES sigue en E y no se escribe nada. DADO una secundaria vacía CUANDO se aprieta
SUPR ENTONCES no se escribe nada.

### AC-CFG-040 — El intercambio con las secundarias *(verifica BR-CFG-018)*

DADO Examinar en E y Agacharse con F de secundaria CUANDO se asigna F a la principal de Examinar
ENTONCES Examinar queda con F de principal y Agacharse con E de secundaria. DADO la secundaria de
Examinar vacía y F en la secundaria de Agacharse CUANDO se asigna F a la de Examinar ENTONCES
Examinar tiene F y la de Agacharse queda vacía. DADO la secundaria de Examinar vacía CUANDO se
asigna Q, que es la principal del celular, ENTONCES no cambia nada, no se escribe nada y la pantalla
avisa «YA ES LA PRINCIPAL DE» y el nombre del celular. DADO la secundaria de Agacharse vacía CUANDO se
asigna W ENTONCES no cambia nada y la pantalla avisa «YA ES LA PRINCIPAL DE ADELANTE». DADO la
principal de Examinar CUANDO se asigna la flecha arriba, que es la secundaria de Adelante, ENTONCES
Examinar queda en la flecha arriba y Adelante con E de secundaria. En cada caso las entradas que no
están vacías son todas distintas.

### AC-CFG-041 — Las secundarias se guardan y se validan *(verifica BR-CFG-022, BR-CFG-023)*

DADO Examinar con F de secundaria CUANDO se lee el archivo del disco, antes de cerrar la pantalla,
ENTONCES la secundaria de Examinar está en F. DADO una secundaria vaciada CUANDO se vuelve a abrir
el juego ENTONCES sigue vacía. DADO un archivo de antes de las secundarias, con Examinar en F y
Agacharse en L1, ENTONCES Examinar tiene F de principal y la secundaria vacía, Agacharse tiene L1
en el joystick, y las direcciones tienen las flechas de secundaria. DADO una secundaria ilegible
ENTONCES vuelve a su entrada de fábrica. DADO una principal guardada como vacía ENTONCES vuelve a su
entrada de fábrica. DADO la secundaria de Examinar y la principal de Agacharse guardadas las dos en
F ENTONCES se descarta el bloque completo y una música guardada en 30 % sigue en 30 %. DADO dos
secundarias vacías ENTONCES no cuentan como una entrada repetida.

### AC-CFG-042 — El nombre dice las funciones de menú *(verifica BR-CFG-033, BR-CFG-031)*

DADO la lista de acciones ENTONCES el nombre de Interactuar y el del celular incluyen «cerrar»; el de
Pausa, «volver»; el de Agarrar / Soltar, «pulsar»; y el de Movimiento, Examinar y Agacharse no
agrega ninguna función. DADO cada pestaña ENTONCES cada acción se muestra con ese nombre completo, en
una sola línea, y las celdas de todos los renglones quedan alineadas.

### AC-CFG-043 — La familia sale del nombre del joystick *(verifica BR-CFG-034)*

DADO el nombre «PS4 Controller», «DualSense Wireless Controller» o «Sony Interactive Entertainment
Wireless Controller» ENTONCES la familia es PlayStation. DADO «Nintendo Switch Pro Controller»,
«Joy-Con (L)» o un nombre con el fabricante 057e ENTONCES es Nintendo. DADO «Xbox 360 Controller»,
«Controller (XInput)» o un nombre desconocido o vacío ENTONCES es Xbox. DADO ningún joystick
ENTONCES es Xbox. DADO un joystick PlayStation conectado primero y uno Xbox después ENTONCES manda
PlayStation, y al revés manda Xbox.

### AC-CFG-044 — Cada familia rotula sus botones *(verifica BR-CFG-034, BR-CFG-032)*

DADO Xbox ENTONCES los botones de abajo, derecha, izquierda y arriba se rotulan A, B, X e Y, los de
hombro LB y RB, los de palanca LS y RS, y START, MENU. DADO Nintendo ENTONCES el de abajo se rotula
como el de la derecha de Xbox, el de la derecha como el de abajo de Xbox, el de la izquierda como el
de arriba de Xbox y el de arriba como el de la izquierda de Xbox, los de hombro L y R, los de palanca LS y RS, y START, +.
DADO PlayStation ENTONCES se rotulan X, CÍRCULO, CUADRADO y TRIÁNGULO, L1 y R1, L3 y R3, y START.
DADO cada familia ENTONCES no hay dos botones con el mismo rótulo.

### AC-CFG-045 — Los glifos de la pantalla siguen a la familia *(verifica BR-CFG-034, BR-CFG-032)*

DADO la pestaña JOYSTICK con un joystick Xbox ENTONCES el botón de abajo, el de la derecha, el de la
izquierda y el de arriba son un círculo con A, B, X e Y, cada uno con un color distinto, y no
✕ ○ □ △; los botones de hombro junto a las pestañas dicen LB y RB y el renglón de Pausa, MENU. DADO
un joystick Nintendo ENTONCES esos cuatro son un círculo con B, A, Y y X, sin color propio, los de
hombro dicen L y R y Pausa, +. DADO un joystick PlayStation ENTONCES siguen ✕ ○ □ △, L1, R1 y
START. DADO la fila de Correr ENTONCES su gatillo se rotula R2 en PlayStation, RT en Xbox y ZR en
Nintendo, como una píldora. DADO un joystick que cambia con la pantalla abierta ENTONCES las celdas, los botones de hombro y
Pausa cambian en el acto, y la asignación guardada no cambia. DADO la espera de un botón de
joystick ENTONCES el mensaje no nombra ninguna marca.

### AC-CFG-046 — Un archivo de antes de Correr migra Agacharse y respeta lo reasignado *(verifica BR-CFG-035)*

DADO un archivo sin Correr, con Agacharse en Espacio y Examinar en E ENTONCES Agacharse está en Ctrl,
Correr en Shift y el gatillo derecho, y Examinar en E. DADO un archivo sin Correr, con Agacharse en F ENTONCES
Agacharse sigue en F y Correr está en Shift. DADO un archivo sin Correr, con Agacharse en Espacio y
una secundaria en G, y L1 en el joystick ENTONCES la principal pasa a Ctrl y la secundaria y L1 se
conservan. DADO un archivo sin Correr, con Agacharse en Espacio y Examinar en Ctrl ENTONCES Agacharse
conserva Espacio y Examinar conserva Ctrl. DADO un archivo con Correr, y Agacharse en Espacio
ENTONCES Agacharse conserva Espacio. DADO un archivo sin asignaciones ENTONCES Agacharse está en
Ctrl y Correr en Shift.

### AC-CFG-047 — El gatillo derecho de Correr *(verifica BR-CFG-036, BR-CFG-020)*

DADO ninguna asignación guardada ENTONCES Correr responde al gatillo derecho apretado al 60 % de
su recorrido y no al 40 %. DADO Correr en el gatillo CUANDO se elige su botón y se aprieta Y
ENTONCES Correr queda en Y y el gatillo ya no la hace correr; CUANDO se elige otra vez y se
aprieta el gatillo ENTONCES vuelve al gatillo e Y queda sin acción. DADO Correr en el gatillo y
Examinar en CUADRADO CUANDO se elige el botón de Correr y se aprieta CUADRADO ENTONCES no cambia
nada. DADO esperando el botón de Examinar CUANDO se aprieta el gatillo derecho ENTONCES no cambia
nada y la espera sigue; DADO esperando la tecla de Correr ENTONCES tampoco. DADO esperando el botón
de Correr CUANDO se aprieta el gatillo izquierdo ENTONCES no cambia nada. DADO Correr en el gatillo
CUANDO se lee el archivo del disco ENTONCES guarda un tipo de entrada y el eje, sin nombrar ningún
evento, y CUANDO se vuelve a abrir el juego ENTONCES sigue en el gatillo. DADO un archivo con el
gatillo derecho guardado en Examinar ENTONCES Examinar vuelve a CUADRADO.

### AC-CFG-048 — Los dos modos fijos *(verifica BR-CFG-037)*

DADO el parámetro de debug de entrada habilitado y el modo en Táctil, sin ninguna entrada todavía
ENTONCES el juego está en modo táctil; CUANDO llegan un movimiento del mouse, un clic y una tecla
ENTONCES sigue en modo táctil. DADO el parámetro de debug de entrada habilitado y el modo en Teclado
y mouse CUANDO llega un toque ENTONCES no está en modo táctil.

### AC-CFG-049 — El modo Automático sigue al último dispositivo *(verifica BR-CFG-037)*

DADO el modo en Automático, sin ninguna entrada todavía ENTONCES no está en modo táctil. CUANDO
llega un toque ENTONCES lo está. CUANDO llegan el clic y el movimiento de mouse que copian ese
toque ENTONCES sigue en modo táctil. CUANDO llega un movimiento del mouse ENTONCES se apaga. DADO
lo mismo, con un clic del mouse o con una tecla en lugar del movimiento ENTONCES también se apaga.
DADO sólo el clic que copia un toque ENTONCES el modo táctil se activa. DADO el modo táctil y el
foco en un campo de texto CUANDO llega una tecla ENTONCES sigue en modo táctil. DADO el modo táctil
en un dispositivo sin puntero fino CUANDO llegan un movimiento y un clic del mouse ENTONCES sigue en
modo táctil, y CUANDO llega una tecla ENTONCES se apaga. Cada vez que el
modo táctil se activa o se apaga se avisa una vez, y una entrada que no lo cambia no avisa.

### AC-CFG-050 — El modo de entrada se guarda *(verifica BR-CFG-038)*

DADO ninguna preferencia ajustada ENTONCES el modo es Automático. DADO el modo en Táctil CUANDO se
escriben las preferencias y se leen en otro arranque ENTONCES sigue en Táctil. DADO un archivo sin
el modo y con música en 30 % ENTONCES el modo es Automático y música queda en 30 %. DADO un archivo
con un modo desconocido y música en 30 % ENTONCES el modo es Automático y música queda en 30 %. DADO
el modo en Táctil y un guardado CUANDO se empieza un nuevo juego ENTONCES el guardado se borra y el
modo sigue en Táctil.

### AC-CFG-051 — La fila de entrada *(verifica BR-CFG-001, BR-CFG-037, BR-CFG-038)*

DADO el parámetro de debug de entrada habilitado y Configuraciones abierta con el modo en Automático
CUANDO se aprieta > ENTONCES muestra Táctil; otra vez, Teclado y mouse; otra vez, Automático. CUANDO
se aprieta < ENTONCES muestra Teclado y mouse. DADO cada cambio ENTONCES, antes de cerrar la
pantalla, leer las preferencias del disco devuelve el modo mostrado, y el juego ya usa ese modo.

### AC-CFG-058 — El diseño vertical entra en un teléfono *(verifica BR-CFG-047)*

DADO Configuraciones en una pantalla de 390×844 ENTONCES el nombre de cada fila queda arriba de
sus controles, cada barra y cada botón miden al menos 44×44 puntos y ninguno se sale a lo ancho,
también con la letra al máximo. El texto mide al menos 16 puntos, nada queda fuera del área
segura, y «Volver» queda al pie del bloque sin moverse cuando la lista llega al final. Con la letra de siempre,
la lista entra entera y no se desplaza. DADO la pantalla en 1920×1080 ENTONCES cada nombre queda a la
izquierda de sus controles, en la misma fila.

### AC-CFG-059 — Arrastrar la lista y arrastrar una barra *(verifica BR-CFG-048, BR-CFG-004)*

DADO Configuraciones en 360×640, donde la lista no entra entera, con pantalla táctil y la lista
arriba de todo CUANDO se arrastra
hacia arriba sobre el nombre de una fila, o sobre un botón, ENTONCES la lista se desplaza y ningún
valor cambia. CUANDO se arrastra sobre una barra de un tope al otro ENTONCES la barra llega al
tope y la lista no se mueve.

### AC-CFG-060 — Girar no cierra ni pierde nada *(verifica BR-CFG-047)*

DADO Configuraciones en 360×640, con un valor cambiado y la lista desplazada CUANDO la pantalla
pasa a 640×360 y vuelve ENTONCES sigue abierta, con el mismo valor, el mismo control elegido y la
lista en el mismo lugar.

### AC-CFG-068 — TÁCTIL con soporte táctil o debug *(verifica BR-CFG-057, BR-CFG-031)*

DADO ningún joystick conectado, el juego fuera del modo táctil y un dispositivo con soporte táctil
(o el parámetro de debug de entrada habilitado) CUANDO se elige TÁCTIL ENTONCES la pestaña está
habilitada y se ven el celular de ejemplo y las dos leyendas. DADO el modo de entrada en Teclado y
mouse, o un joystick conectado, ENTONCES TÁCTIL se ve igual. DADO cada pestaña elegida ENTONCES su
botón tiene el fondo claro y los otros dos no, salvo JOYSTICK sin joystick y TÁCTIL sin soporte
táctil ni debug de entrada, que siguen apagadas.

### AC-CFG-069 — El celular de ejemplo es el local *(verifica BR-CFG-057)*

DADO la pestaña TÁCTIL y los controles del local en una pantalla de 904×430 ENTONCES Agarrar /
Soltar, Interactuar, Examinar, Agacharse, la pausa y DESLIZAR del celular de ejemplo tienen el
mismo lugar, el mismo tamaño y el mismo ícono que en el local. El botón del celular está en el
mismo lugar y con el mismo tamaño que la zona que se toca en el local. El celular de ejemplo es más
ancho que alto y no muestra la hora. DADO una pantalla de 430×904 ENTONCES pasa lo mismo, y el
celular de ejemplo es más alto que ancho. En las dos, el joystick del ejemplo tiene el tamaño y el
dibujo del local, está en la mitad izquierda con un dedo encima, y no pisa ningún botón.

### AC-CFG-070 — Las leyendas *(verifica BR-CFG-057)*

DADO la pestaña TÁCTIL ENTONCES hay dos leyendas, una de cinco renglones y otra de cuatro, cada
renglón tiene un ícono y un texto, y está la nota de los botones que aparecen cuando se pueden usar,
debajo del celular y sin pisar ninguna leyenda. DADO el diseño apaisado de 1920×1080 ENTONCES la
pestaña entra entera sin desplazar. DADO el diseño apaisado ENTONCES la primera queda a la izquierda
de la segunda, sin solaparse, las dos debajo del celular.

### AC-CFG-071 — TÁCTIL es sólo informativa *(verifica BR-CFG-057)*

DADO la pestaña TÁCTIL ENTONCES no tiene ninguna acción para reasignar ni marca FIJO. CUANDO llegan
una tecla, un clic, SUPR o un botón de joystick que no cambia de pestaña ENTONCES ninguna asignación
cambia y la pantalla no espera nada. CUANDO se toca un control del celular de ejemplo ENTONCES no
pasa nada. CUANDO se aprieta la flecha ENTONCES se ve JOYSTICK.

### AC-CFG-072 — El vertical *(verifica BR-CFG-058)*

DADO una pantalla de 360×800, 390×844 o 430×932, en cada pestaña, ENTONCES las tres pestañas están
en una fila al pie, sobre VOLVER, y no se mueven cuando la lista se desplaza hasta el final. Cada
pestaña, cada tecla y VOLVER miden al menos 44×44 puntos y entran en la pantalla, y no hay flecha.
El texto mide al menos 16 puntos, sin contar el dibujo del celular de ejemplo. Nada queda fuera
del área segura, nada se
sale a lo ancho, y lo que no entra en el alto está en la lista que se desplaza. DADO TÁCTIL ENTONCES el celular de ejemplo entra en el ancho y las dos leyendas
quedan debajo, una encima de la otra, sin solaparse. CUANDO la pantalla pasa a 844×390 ENTONCES
sigue la misma pestaña, con el diseño apaisado, y al volver a 390×844, el vertical.

DADO un joystick conectado ENTONCES en 1920×1080 L1 y R1 se ven junto a las pestañas, y en 390×844
no se ven. En 390×844, CUANDO llega R1 ENTONCES se pasa a la pestaña siguiente.

### AC-CFG-073 — Girar no deja la espera a medias *(verifica BR-CFG-058)*

DADO la pestaña JOYSTICK esperando un botón CUANDO la pantalla gira ENTONCES sigue esperando el
botón de esa acción y lo dice, y el botón que llega después se le asigna.

### AC-CFG-080 — Configuraciones en apaisado táctil *(verifica BR-CFG-047)*

DADO Configuraciones con el modo táctil en 844×390 y en 1180×820 ENTONCES cada barra y cada botón
miden al menos 44×44 puntos y ninguno se sale a lo ancho, también con la letra al máximo, y ningún
control queda arriba de su nombre. El texto mide al menos 16 puntos, nada queda
fuera del área segura, y «Volver» queda abajo a la derecha sin moverse cuando la lista llega al final. CUANDO
la pantalla pasa de 844×390 a 1920×1080 sin modo táctil ENTONCES cada nombre queda a la izquierda
de sus controles, y al volver al modo táctil la lista sigue en el mismo lugar y con el mismo valor.

### AC-CFG-081 — Arrastrar la lista y una barra en apaisado táctil *(verifica BR-CFG-048, BR-CFG-004)*

DADO Configuraciones con el modo táctil en 568×320, donde la lista no entra entera, y la lista
arriba de todo CUANDO se arrastra hacia arriba sobre el nombre de una fila, o sobre un botón,
ENTONCES la lista se desplaza y ningún valor cambia. CUANDO se arrastra sobre una barra de un tope
al otro ENTONCES la barra llega al tope y la lista no se mueve.

### AC-CFG-082 — Los controles en apaisado táctil *(verifica BR-CFG-058)*

DADO una pantalla de 844×390 y otra de 1180×820, con el modo táctil, en cada pestaña, ENTONCES las
tres pestañas están en la columna izquierda y VOLVER queda abajo a la derecha dentro de la solapa
del pie, sin pisar la línea del pie ni moverse cuando la lista se desplaza hasta el final. Cada pestaña, cada tecla y VOLVER miden al menos 44×44 puntos y entran en la
pantalla, no hay flecha y, con un joystick conectado, no se ven L1 ni R1. El texto mide al menos 16
puntos, sin contar el dibujo del celular de ejemplo, y nada queda fuera del área segura ni se sale
a lo ancho. DADO TÁCTIL en apaisado táctil con ancho suficiente ENTONCES el celular de ejemplo se ve
apaisado con tamaño legible y las dos columnas de leyendas quedan balanceadas debajo, centradas junto
con el celular, sin solaparse. DADO la pestaña JOYSTICK esperando un botón CUANDO el
modo de entrada cambia ENTONCES sigue esperando el botón de esa acción, en la misma pestaña.

### AC-CFG-083 — Las filas entran sin desplazar en apaisado táctil *(verifica BR-CFG-047)*

DADO Configuraciones con el modo táctil en 863×308, 915×340 y en 915×412 ENTONCES cada barra y cada
botón de cada fila se ve entero dentro de la lista, sin desplazarla, mide al menos 44×44 puntos, queda
dentro del área segura, los controles de cada columna arrancan alineados con las barras del mismo
ancho, y ningún control pisa «Volver». DADO ocho filas de 44 puntos ENTONCES se usan las menos
columnas, entre dos y tres, en que entran con «Volver» abajo a la derecha, y ninguna si no entran en
tres. DADO Configuraciones con el modo táctil en 568×320, donde las filas, medidas con el ancho de su
celda, no entran en tres columnas, ENTONCES quedan en una columna, con el nombre de cada fila arriba
de sus controles, y la lista no llega a «Volver».

### AC-CFG-084 — El aviso precede al reacomodo *(verifica BR-CFG-037)*

DADO el juego fuera del modo táctil CUANDO el modo táctil se activa desde Configuraciones o por el
primer toque ENTONCES el aviso «CARGANDO LA NUEVA ENTRADA» está a la vista al menos un cuadro antes
de que empiece el reacomodo de las pantallas. DADO el juego en modo táctil CUANDO un movimiento del
mouse, un clic o una tecla después de un toque, o un cambio en Configuraciones, lo apaga ENTONCES
pasa lo mismo. DADO la pantalla en vertical CUANDO el modo táctil cambia ENTONCES el aviso se
muestra igual. DADO Configuraciones abierta —sin la pantalla de controles encima— CUANDO el modo
táctil cambia ENTONCES el fondo y el marco de Configuraciones siguen visibles, la lista central se
oculta, «Volver» queda sin respuesta y el aviso se muestra sobre Configuraciones en ese espacio
libre. DADO el cambio fuera de Configuraciones —o con la pantalla de controles abierta— ENTONCES
el aviso se muestra sobre toda la pantalla con fondo oscuro.

### AC-CFG-085 — El aviso se oculta al terminar y no reinicia *(verifica BR-CFG-037)*

DADO el aviso «CARGANDO LA NUEVA ENTRADA» a la vista durante un cambio de modo táctil CUANDO el
reacomodo termina y el diseño nuevo queda en pantalla ENTONCES el aviso se oculta, la partida no se
reinicia y lo que se lleva en la mano sigue agarrado. DADO Configuraciones abierta durante la carga
CUANDO el reacomodo termina —o si Configuraciones se cierra— ENTONCES la lista central vuelve a
estar visible y «Volver» vuelve a responder; si Configuraciones sigue abierta sin la pantalla de
controles encima, el foco vuelve a un control habilitado y la navegación vuelve a moverlo. DADO
Configuraciones cerrada mientras la carga sigue en curso CUANDO se abre de nuevo —incluso con una
entrada todavía apoyada— ENTONCES la lista central queda oculta y «Volver» deja de responder desde
el primer instante hasta que termina la carga, y al cerrarse el aviso recuperan la interacción y el
foco en un control habilitado.

### AC-CFG-086 — Mientras carga no entra otro cambio ni se avisa sin cambio *(verifica BR-CFG-037)*

DADO el aviso «CARGANDO LA NUEVA ENTRADA» a la vista CUANDO se aprieta < o > en la fila de entrada,
o llega una entrada que cambiaría el modo táctil, ENTONCES el cambio no entra y el modo sigue siendo
el de la carga en curso. DADO el juego en Automático sin toques previos —fuera del modo táctil—
CUANDO la preferencia pasa a Teclado y mouse ENTONCES el modo táctil no cambia, no se muestra el
aviso y las pantallas no se reacomodan.

### AC-CFG-087 — Esperar a soltar o perder el foco mantiene el aviso *(verifica BR-CFG-037)*

DADO un botón del mouse o un dedo apoyado CUANDO cambia el modo táctil ENTONCES el aviso se muestra
y sigue a la vista mientras el reacomodo espera a que se suelte. DADO la carga en curso con un dedo
o un botón apoyado CUANDO la ventana pierde el foco ENTONCES lo apoyado se olvida, el aviso sigue a
la vista hasta que termina el reacomodo y luego se oculta.

### AC-CFG-094 — Sin debug, ENTRADA queda bloqueada y muestra el modo en uso *(verifica BR-CFG-001, BR-CFG-037)*

DADO que no está habilitado el parámetro de debug de entrada (ni en la web ni fuera de ella) CUANDO
se abre Configuraciones desde el menú de inicio o desde la pausa ENTONCES la fila ENTRADA muestra el
modo en uso decidido por la detección automática y sus botones < y > están deshabilitados. CUANDO se
los aprieta ENTONCES el modo no cambia y no se escriben preferencias.

### AC-CFG-095 — Sin debug, una preferencia guardada fija se ignora sin borrarla *(verifica BR-CFG-037, BR-CFG-038)*

DADO que no está habilitado el parámetro de debug de entrada y el archivo de preferencias guarda
Táctil o Teclado y mouse CUANDO se abre el juego ENTONCES el modo en uso sigue sólo la detección
automática —un toque activa el modo táctil y un clic, movimiento de mouse o tecla lo apagan— y el
archivo de preferencias no se reescribe ni pierde el valor guardado.

### AC-CFG-096 — Sin debug, TÁCTIL se apaga si el dispositivo no soporta toques *(verifica BR-CFG-031, BR-CFG-057)*

DADO que no está habilitado el parámetro de debug de entrada y el dispositivo no soporta toques (en
la web, cero puntos de toque y sin puntero grueso; fuera de ella, sin pantalla táctil) CUANDO se
abre la pantalla de controles ENTONCES la pestaña TÁCTIL sigue visible pero apagada, y CUANDO se la
elige muestra un aviso en lugar del celular de ejemplo y las leyendas.

### AC-CFG-097 — Sin debug, TÁCTIL se habilita si el dispositivo soporta toques *(verifica BR-CFG-031, BR-CFG-057)*

DADO que no está habilitado el parámetro de debug de entrada y el dispositivo soporta toques (en la
web, puntos de toque mayores que cero o puntero grueso, aunque todavía no haya llegado ningún toque;
fuera de ella, con pantalla táctil) CUANDO se abre la pantalla de controles y se elige TÁCTIL
ENTONCES la pestaña está habilitada y muestra el celular de ejemplo y las leyendas.

### AC-CFG-098 — Con debug de entrada se habilitan ENTRADA y TÁCTIL por esa sesión *(verifica BR-CFG-001, BR-CFG-031, BR-CFG-037, BR-CFG-038, BR-CFG-057)*

DADO la build web con `?debug_entrada=1` ENTONCES en Configuraciones los botones < y > de ENTRADA
están habilitados y cambian el modo como en `AC-CFG-051` (mostrando el aviso de carga cuando el modo
táctil cambia), y en la pantalla de controles la pestaña TÁCTIL se abre aunque el dispositivo no
soporte toques. DADO `?debug_entrada=0` u otro valor ENTONCES se ignora y todo queda bloqueado. DADO
que se recarga sin `?debug_entrada=1` ENTONCES todo vuelve a quedar bloqueado y las preferencias
guardadas siguen como estaban.

### AC-CFG-099 — Interacción con `?tactil=1` *(verifica BR-CFG-001, BR-CFG-031, BR-CFG-037, BR-CFG-057)*

DADO `?tactil=1` sin `?debug_entrada=1` ENTONCES el juego queda en modo táctil, la fila ENTRADA
sigue bloqueada mostrando Táctil y la pestaña TÁCTIL sigue el soporte táctil del dispositivo. DADO
`?debug_entrada=1` junto con `?tactil=1` ENTONCES la fila ENTRADA está habilitada, pero elegir
Teclado y mouse no apaga el modo táctil fijado por `?tactil=1`.

## No objetivos

- Esta capacidad NO ajusta el contraste, ni ofrece otro idioma que el español.
- Esta capacidad NO ofrece una sensibilidad ni una vibración del joystick, NO ofrece un botón que
  restablezca el esquema de fábrica y NO acepta como entrada mover el mouse ni la rueda.
- Esta capacidad NO guarda ni borra la partida: eso es de
  [`save-and-resume`](../save-and-resume/save-and-resume.md).
- Esta capacidad NO decide qué suena ni por qué bus: eso es de
  [`ambience`](../ambience/ambience.md). Sólo regula cuán fuerte sale cada bus.
- Esta capacidad NO ofrece perfiles, ranuras ni preferencias en la nube.

## Contratos

- **Entrada:** el + o el − de una barra, el valor arrastrado, la tecla o el botón elegido para
  una ranura, el < o el > del modo de entrada, los toques, el mouse y las teclas que llegan, el
  archivo de preferencias al arrancar.
- **Salida:** el valor de cada preferencia ya acotado a su rango y a su paso; si el gesto la
  cambió; el volumen de cada bus, el brillo y la escala de la interfaz, el factor de giro, la entrada
  de cada ranura y si el juego está en modo táctil.
- **Falla:** + en el máximo y − en el mínimo contestan que no cambió; un campo faltante, de otro
  tipo o fuera de rango vuelve con su defecto; un archivo ilegible o ausente devuelve todos los
  defectos; una escritura le contesta a quien la pidió si llegó al disco; una asignación a una
  acción o ranura inexistente, o a una entrada que no acepta, contesta que no cambió; un bloque de
  controles roto vuelve entero al esquema de fábrica.

## Señales

- Preferencias cambiadas, una vez por cada gesto que cambia un valor. Un gesto en el tope no la
  emite.
- Controles cambiados, una vez por cada asignación que cambia una ranura. Una asignación igual a la
  que ya había no la emite.
- Configuraciones cerrada.
- Pantalla de controles cerrada.
- Modo táctil cambiado, una vez cada vez que se activa o se apaga.

## Dependencias

- [`ambience`](../ambience/ambience.md) (consume): los cuatro buses que declara.
- [`player-actions`](../player-actions/player-actions.md) (alimenta): el factor de giro de la
  vista. También (consume): sus teclas son las de fábrica, que una asignación reemplaza
  (`BR-CFG-024`).
- [`investigation`](../investigation/investigation.md) (alimenta): el factor de giro de lo que
  se examina.
- [`save-and-resume`](../save-and-resume/save-and-resume.md) (consume): los dos menús desde
  desde donde se abre, y la tecla de Pausa y START para cerrarla; en la web, Esc sigue pausando
  (`BR-CFG-021`). Borrar su guardado no toca las preferencias ni las asignaciones.

## Preguntas abiertas

- **OQ-CFG-002 — ¿Cómo se redondea un tamaño de letra que no da entero?**
  - Por qué sigue abierta: una letra de 36 en 0,8× da 28,8, y el tamaño de letra es entero.
    Ninguna ficha dice si se redondea al más cercano, hacia abajo o hacia arriba.
  - Decide: el dueño del repo.
  - Bloquea: nada de los criterios, que usan tamaños que dan entero. Decide un píxel en los
    tamaños que no.
- **OQ-CFG-004 — ¿Un valor del archivo dentro del rango pero fuera de paso vuelve al defecto o
  al paso más cercano?**
  - Por qué sigue abierta: el dueño decidió qué pasa con un valor fuera de rango —su defecto—,
    pero no con uno como 55 % de efectos, que sólo aparece en un archivo editado a mano.
  - Decide: el dueño del repo.
  - Bloquea: nada de los criterios, que no lo ejercen.
- **OQ-CFG-005 — ¿El joystick apaga el modo táctil en Automático?**
  - Por qué sigue abierta: el diseño nombra el mouse y las teclas como lo que lo apaga, y no nombra
    el joystick. Hoy el joystick no lo cambia.
  - Decide: el dueño del repo.
  - Bloquea: nada de los criterios, que no lo ejercen.
