---
schema_version: 1
capability_id: CAP-NTF
status: ratified
owner: por definir
provenance: GDD «Notificaciones»; ficha «Logros» y decisiones de #381; ficha «Sistema de investigación (pistas e hipótesis)»; GJ-43; decisiones de los issues 309, 385 y 435; ocho jornadas de #526; salida voluntaria de #573; siete jornadas de #693; salida con productos de #734; lectura en vertical de #991, Backlog GJ-107 y decisiones del 2026-12-11
---

# Capacidad: los avisos durante la noche

## Propósito

Hacer visibles la llegada y salida por cansancio de un comprador y el rechazo del lector lleno.
Avisar también una pista nueva, un logro ganado, la salida habilitada de las jornadas de prueba
y la proximidad del cierre mientras el jugador reparte su atención entre las tareas.
Los avisos acompañan esos sucesos sin cambiar su resultado.

## Lenguaje de la capacidad

| Término | Significado acá | Evitar |
|---|---|---|
| **Notificación** | cartel breve con texto y símbolo de un suceso | ventana, diálogo |
| **Tipo** | llegada, salida por cansancio, salida por cansancio con productos dejados, lectura fallida por renglones llenos, pista nueva, logro, cierre próximo o tareas terminadas | prioridad |
| **Visible** | tipo cuyo tiempo todavía no se agotó | historial |
| **Comprador avisado** | la misma identidad que ya disparó su llegada durante el turno | mismo nombre |
| **Logro** | uno de los nueve de [`achievements`](../achievements/achievements.md), con su nombre | medalla |
| **Pista nueva** | pista cuyo registro acepta investigación por primera vez y desbloquea una hipótesis | objeto revelado, objeto examinado |

## Comportamiento normativo

### BR-NTF-001 — La llegada avisa una vez

CUANDO llega un comprador no avisado, el sistema DEBE mostrar «¡Hay un cliente!» y recordar su
identidad hasta el cierre del turno. SI esa misma identidad vuelve a llegar, ENTONCES el sistema NO
DEBE crear ni renovar la notificación. Una llegada sin comprador no cambia nada.

### BR-NTF-002 — Sólo el lector lleno avisa

CUANDO el lector rechaza una unidad porque sus tres renglones están llenos, el sistema DEBE mostrar
«No se pudo leer». Un rechazo por no ser un producto y una lectura anotada NO DEBEN crear ni renovar
notificaciones. Con el lector ausente en el programa manual tampoco avisa.

### BR-NTF-003 — Tres segundos en ejecución

El sistema DEBE mantener cada notificación durante tres segundos de juego en ejecución.
La llegada de un comprador con horario usa la excepción de BR-NTF-009.
MIENTRAS el juego está en pausa, el sistema NO DEBE consumir su tiempo. CUANDO el tiempo
alcanza la duración, el sistema DEBE retirar el tipo, también si un solo avance supera el
límite. Un avance de cero o negativo no cambia el estado.

### BR-NTF-004 — Un tipo visible no se duplica

CUANDO se avisa un tipo ya visible, el sistema DEBE dejarlo una sola vez, primero, con sus tres
segundos completos, sin renovar los otros tipos. La llegada del mismo comprador sigue la excepción
de BR-NTF-001 y la persistencia de BR-NTF-009. El cierre próximo sigue la unicidad
por jornada de BR-NTF-012 y NO DEBE renovarse por entradas sucesivas de tiempo.
Las tareas terminadas siguen la persistencia de BR-NTF-014.

### BR-NTF-005 — Los tipos conviven en orden

MIENTRAS hay varios tipos visibles, el sistema DEBE mostrar todos, del más nuevo al más
viejo. Consultar o modificar una copia de la lista de tipos no cambia lo que está visible.

### BR-NTF-006 — El cierre vacía el estado

CUANDO cierra el turno, el sistema DEBE retirar todas las notificaciones y olvidar las identidades
avisadas y el disparo de cierre próximo. La siguiente noche empieza sin avisos de la anterior
y puede volver a avisar su propio cierre próximo.

### BR-NTF-007 — El cartel comunica sin tomar el control

El sistema DEBE dibujar los carteles claros en la esquina superior derecha, con el símbolo
del tipo a la izquierda y su texto en mayúsculas a la derecha; sólo el de pista conserva la
capitalización de la ficha, «Nueva pista desbloqueada». Llegada, lectura y pista van sin
punto final; la salida conserva el punto final de su diseño. El aviso de tareas terminadas usa
el símbolo de la puerta principal y el de cierre próximo usa el reloj de arena con exclamación.
Los dos suman un título en letra chica encima de su cuerpo. El comprador
usa la figura con exclamación, el lector usa la cruz y la pista usa el signo de pregunta del diseño.
MIENTRAS computadora, ventanilla u otra interfaz de la jornada están abiertas, incluyendo los diálogos, el cartel
DEBE verse encima y DEBE dejar pasar el clic. El menú
de pausa DEBE dibujarse por encima del cartel.

TODOS los tipos sin título DEBEN presentar su texto en una sola línea, salvo en
vertical o junto al botón del celular táctil (BR-NTF-018), con el tamaño de letra
principal del tema. Un tipo con título DEBE presentar el título en una línea de letra chica y su
cuerpo debajo, con el tamaño de letra principal del tema y en los renglones que fija su diseño. El contenedor DEBE ajustar su ancho al símbolo, la separación, el texto y sus
márgenes, sin una franja vacía de ancho fijo. Los carteles DEBEN compartir el borde derecho
y centrar verticalmente símbolo y texto, sin recortarlos al cambiar la resolución.

### BR-NTF-008 — El comprador que vence avisa su salida

CUANDO una compra vence, el sistema DEBE mostrar «El cliente se cansó de esperar» una vez por
identidad y jornada. SI el comprador ya había recibido al menos un producto, ENTONCES el
sistema DEBE mostrar en su lugar «El cliente se cansó de esperar y dejó los productos», con el
mismo símbolo y presentación. El ticket solo no cuenta como producto. Nunca salen los dos
para la misma identidad y jornada.
DEBE usar la duración, pausa, orden y deduplicación de los demás avisos.
Una compra completa NO DEBE producirlo. El cierre DEBE olvidar las identidades de salida.

### BR-NTF-009 — La llegada espera a la conversación

EN las jornadas 1 a 4, el aviso de llegada DEBE permanecer hasta iniciar la conversación con
ese comprador, sin vencer por tiempo. Abrir o cerrar la ventanilla NO DEBE retirarlo.
El primer clic que inicia la conversación DEBE retirarlo una sola vez; reabrir o volver a
hablar NO DEBE recrearlo. Si el comprador vence antes, su salida DEBE retirar la llegada.
Un evento de otra identidad NO DEBE retirar el aviso del comprador que está esperando.
Los avisos de lectura y de cansancio DEBEN conservar su duración. Las jornadas 5 a 7
conservan el recorrido y duración anteriores hasta que tengan diálogos diseñados.

### BR-NTF-010 — Sólo una pista anotada avisa

CUANDO investigación confirma una pista nueva anotada que desbloquea una hipótesis, el sistema
DEBE mostrar «Nueva pista desbloqueada». El disparador es el registro aceptado, según la
[ficha «Notificaciones»](https://app.notion.com/p/3e486efecd9d808bb505c198429d316d).
Un resultado repetido o desconocido NO DEBE crear ni renovar el aviso.
Revelar o examinar un objeto sin registrar una pista NO DEBE producirlo.

El aviso de pista DEBE usar la duración y pausa de BR-NTF-003, la deduplicación de BR-NTF-004,
el orden de BR-NTF-005, el cierre de BR-NTF-006 y la presentación de BR-NTF-007.
Dos pistas distintas anotadas en el mismo cuadro DEBEN dejar un solo cartel de pista.
Una pista nueva con la pausa abierta DEBE aparecer y conservar sus tres segundos hasta reanudar.

### BR-NTF-012 — A las 07:00 avisa una sola vez por jornada

CUANDO el turno está abierto y el tiempo restante alcanza o atraviesa el umbral de
las 07:00 de ficción, el sistema DEBE mostrar un aviso de cierre próximo una sola vez en esa
jornada. El umbral DEBE derivarse de la apertura y duración de BR-SHF-001: duración menos
el intervalo desde la apertura hasta las 07:00 del día siguiente. Con el turno vigente,
equivale a una hora de ficción restante, no a la hora del equipo ni al texto del reloj de pared.
Antes del umbral, con tiempo no positivo o con turno cerrado NO DEBE dispararse.

Una primera entrada ya dentro de la última hora con turno abierto DEBE dispararlo. Un salto
desde antes de las 07:00 hasta después, pero antes del cierre, DEBE dispararlo también.
Las entradas siguientes NO DEBEN repetirlo ni renovarlo, incluso después de que desaparezca.
El cierre DEBE vaciarlo y suprimir un disparo si ese avance llega directamente al final del
turno. Abrir la noche siguiente DEBE habilitar un nuevo disparo, en cualquiera de las cinco
jornadas. Retomar desde el inicio de la jornada DEBE habilitarlo sin guardar una bandera propia.
El reloj detenido de la sexta noche NO DEBE impedir el aviso.

### BR-NTF-013 — El cierre próximo comunica que queda poco tiempo

CUANDO se muestra cierre próximo, el sistema DEBE mostrar el título «¡HORA DE CIERRE!» y el
cuerpo «QUEDA POCO TIEMPO PARA QUE SE TERMINE LA JORNADA.», en dos renglones, con el reloj de
arena con exclamación como símbolo, usando el fondo claro, fuente principal, esquina superior
derecha y ancho ajustado de BR-NTF-007. DEBE permanecer
durante la duración de BR-NTF-003, conservar su resto en pausa, dejar pasar clics y dibujarse
encima de las interfaces de jornada y debajo del menú de pausa. NO DEBE añadir un reloj
permanente al HUD ni cambiar la duración del turno.
DEBE convivir con los demás tipos conservando orden, deduplicación y duración propia de
cada uno; un aviso persistente NO DEBE adquirir un temporizador por la llegada de éste.

### BR-NTF-014 — Las tareas terminadas quedan a la vista mientras la salida está habilitada

CUANDO la jornada habilita la salida según BR-SHF-021, el sistema DEBE mostrar el título
«¡Tareas completadas!» y el cuerpo «Ya podés retirarte por la puerta principal.», en dos
renglones. El aviso DEBE quedar a la vista, sin la duración de BR-NTF-003 y como la llegada
persistente de BR-NTF-009, hasta que la salida se traba o el jugador se va del local. DEBE
seguir el orden, la pausa y la presentación comunes.
Entradas repetidas del mismo cumplimiento NO DEBEN renovarlo ni recrearlo.
Si la salida vuelve a trabarse, el sistema DEBE retirar este aviso para no anunciar un permiso
que ya no vale. Recuperar la salida DEBE mostrarlo otra vez.
Cerrar DEBE retirar el aviso y olvidar su disparo. Una jornada nueva de prueba puede avisar
otra vez. Desde la primera jornada completa NO DEBE aparecer este aviso.

MIENTRAS la computadora está abierta, los cambios de permiso NO DEBEN disparar este aviso.
Un aviso previo que sigue vigente conserva su duración al abrirla.
CUANDO el jugador sale de la computadora, el sistema DEBE mostrar el aviso que
corresponde al estado vigente de la salida, como si el cambio ocurriera en ese instante.
SI sale con el mismo permiso con que entró, ENTONCES NO DEBE dispararse un nuevo aviso de salida.
Una habilitación que se pierde antes de salir NO cuenta como avisada. El retiro del aviso
que ya no vale NO DEBE esperar. SI el turno cierra con la computadora abierta,
ENTONCES salir de ella NO DEBE mostrar un aviso pendiente.

### BR-NTF-017 — Un logro ganado avisa su nombre

CUANDO se desbloquea un logro (BR-ACH-002), el sistema DEBE mostrar «NUEVO LOGRO:» seguido de su
nombre en mayúsculas, en un solo renglón, con el trofeo a la izquierda. El aviso del nombre más
largo DEBE caber entero en el cartel. El aviso DEBE usar la duración, la pausa, el orden, el
borde derecho, el fondo y el clic atravesado de BR-NTF-003, BR-NTF-005 y BR-NTF-007. La identidad
del aviso es el logro: dos logros distintos ganados a la vez DEBEN dejar dos avisos, el más nuevo
primero, y un logro nunca avisa dos veces (BR-ACH-002). El nombre con «¿», «¡» o «…» DEBE verse
entero.

Un logro ganado al cerrar la noche DEBE avisarse después de que BR-NTF-006 vacíe los avisos de esa
noche, y su aviso DEBE verse encima de la pantalla del cierre.

### BR-NTF-018 — En un teléfono los carteles entran y no tapan los botones

MIENTRAS la pantalla está en vertical, cada cartel DEBE verse entero dentro de la pantalla, a la
escala del diseño vertical, y en una pantalla de 390×844 cada renglón, título incluido, DEBE
medir al menos 16 píxeles. SI su texto no entra a lo ancho, ENTONCES el sistema DEBE partirlo en
renglones, como excepción al renglón único de BR-NTF-007. MIENTRAS la pantalla está en vertical,
la pila DEBE quedar debajo de los botones de las esquinas superiores y terminar a la derecha donde
termina el botón del celular. Sin carteles, la pila NO DEBE reservar lugar debajo de los botones. MIENTRAS está en apaisado y el juego en modo táctil, la pila DEBE usar la escala y la letra de
lectura del diseño táctil, igual que en vertical, y DEBE empezar a la altura del botón del celular,
a su izquierda, dentro del área segura y sin tapar ningún botón. En 844×390 y en 1180×820 cada
renglón, título incluido, DEBE medir al menos 16 píxeles, y en pantallas grandes NO DEBE crecer con
el lienzo de escritorio. SI un texto no entra en ese ancho, ENTONCES el sistema DEBE partirlo en
renglones. Fuera del modo táctil, el apaisado conserva la escala de escritorio.

## Criterios de aceptación

### AC-NTF-001 — Identidad y reapertura *(verifica BR-NTF-001, BR-NTF-004)*

DADO un comprador CUANDO llega ENTONCES hay un aviso de llegada. DADO ese aviso con dos segundos
consumidos CUANDO llega el mismo comprador ENTONCES sigue uno solo y sale al consumir el segundo
restante. Si vuelve después de vencido no avisa. Otro comprador sí renueva el tipo, que sigue
visible 2,9 segundos después de esa llegada.

### AC-NTF-002 — Motivo del rechazo *(verifica BR-NTF-002)*

DADO cero avisos CUANDO el lector rechaza por no ser un producto, está ausente o anota una lectura
ENTONCES siguen siendo cero. CUANDO rechaza por sus tres renglones llenos ENTONCES hay exactamente
un aviso de lectura fallida.

### AC-NTF-003 — Antes, en el límite y después *(verifica BR-NTF-003)*

DADO un aviso nuevo CUANDO se consumen 2,9 segundos ENTONCES sigue visible; al completar 3,0
segundos ya no está. Un único avance de diez segundos retira todos los avisos y deja el estado listo
para que uno nuevo dure sus tres segundos completos.

### AC-NTF-004 — Renovar un tipo conserva el otro *(verifica BR-NTF-004, BR-NTF-005)*

DADO dos tipos con dos segundos consumidos CUANDO se avisa otra lectura fallida ENTONCES hay dos
tipos, la lectura fallida primera. Un segundo después la llegada se retiró y queda la lectura
fallida, que todavía sigue visible a los 2,9 segundos desde su renovación.

### AC-NTF-005 — Dos tipos y una copia *(verifica BR-NTF-005)*

DADO el aviso de llegada CUANDO llega el rechazo por lector lleno ENTONCES la lista visible es
lectura fallida, llegada. Vaciar una copia consultada no retira ninguno de los dos.

### AC-NTF-006 — Cerrar y volver a avisar *(verifica BR-NTF-006, BR-NTF-001)*

DADO dos tipos visibles CUANDO cierra el turno ENTONCES hay cero, también en pantalla. Avisar luego
al mismo comprador vuelve a producir su notificación.

### AC-NTF-007 — Entradas sin efecto *(verifica BR-NTF-001, BR-NTF-003)*

DADO cero avisos CUANDO llega un comprador nulo ENTONCES siguen siendo cero. DADO uno con 2,9
segundos consumidos CUANDO se avanza cero o menos diez ENTONCES sigue uno; completar el 0,1 restante
lo retira.

### AC-NTF-008 — La pausa conserva el resto *(verifica BR-NTF-003)*

DADO un aviso con dos segundos consumidos CUANDO se pausa el juego y transcurren cuadros ENTONCES su
procesamiento queda suspendido y el aviso continúa. Al reanudar, 0,9 segundos no lo retiran y
completar el 0,1 restante sí.

### AC-NTF-009 — Texto, símbolos y esquina *(verifica BR-NTF-007)*

DADO llegada, lectura fallida y pista visibles CUANDO se presentan a 1920 × 1080 y 1280 × 720
ENTONCES sus carteles quedan dentro de la esquina superior derecha, sin recorte.
La cruz corresponde a «NO SE PUDO LEER» y
la figura con exclamación a «¡HAY UN CLIENTE!»; el signo de pregunta corresponde a «Nueva pista desbloqueada».
Los tres símbolos están a la izquierda de su texto. Los tres carteles usan la
fuente del tema de Manada y el fondo claro del diseño.

### AC-NTF-010 — Interfaces y clic *(verifica BR-NTF-007)*

DADO un cartel visible y la computadora abierta CUANDO se hace clic en la esquina que ocupa el
cartel ENTONCES el clic llega a la computadora. La pila se dibuja encima de computadora, ventanilla,
diálogos y programa manual; con la lista desplegable real abierta el aviso sigue visible. Al hacer
Esc en esa lista se abre la pausa, sus listas quedan cerradas y el menú de pausa se dibuja encima de
la pila. Reanudar conserva programa, selección y aviso; no reabre las listas automáticamente. Se
comprueba con capturas anteriores a Esc y durante pausa, a ambas resoluciones; comparar sólo los
índices de dibujo no prueba el orden de las ventanas.

### AC-NTF-011 — Vencimiento, duración y renovación *(verifica BR-NTF-008, BR-NTF-003, BR-NTF-004, BR-NTF-005, BR-NTF-006)*

DADO una compra vencida CUANDO se avisa la salida ENTONCES aparece su texto y símbolo, primero.
Repetir esa identidad no renueva. A los 2,9 segundos sigue; a los 3,0 desaparece.
La pausa conserva el resto. Otra identidad renueva el tipo sin duplicarlo ni renovar los otros.
Cerrar y comenzar otra jornada permite avisar otra vez la misma identidad.
Ambos textos de salida siguen estas reglas.

### AC-NTF-012 — Espera y primer clic *(verifica BR-NTF-009, BR-NTF-001, BR-NTF-006)*

DADO un comprador de las jornadas 1 a 4 CUANDO pasan más de tres segundos, se abre o se cierra
la ventanilla ENTONCES la llegada sigue visible. CUANDO el primer clic inicia su conversación
ENTONCES desaparece; avanzar diálogo y reabrir no la repiten. La salida antes de conversar y el
cierre del turno la retiran. Una identidad distinta no puede ocultarla.

### AC-NTF-013 — Una línea y ancho según el contenido *(verifica BR-NTF-007)*

DADO llegada, lectura fallida, cansancio, cansancio con productos y pista CUANDO se muestran a
1920 × 1080 y 1280 × 720 ENTONCES cada texto ocupa una sola línea con la letra principal del
tema, queda completo junto al símbolo y su cartel ajusta el ancho al contenido. Los cinco
comparten el borde derecho dentro de la pantalla; el mensaje más largo ocupa un cartel más ancho.

### AC-NTF-014 — Registro nuevo, repetido y desconocido *(verifica BR-NTF-010)*

DADO cero avisos CUANDO se revela un objeto que no es pista, se repite una pista conocida
o se intenta registrar una desconocida ENTONCES no aparece ningún aviso de pista.
CUANDO investigación acepta una pista nueva ENTONCES aparece exactamente un cartel
«Nueva pista desbloqueada» con el signo de pregunta a su izquierda.
DADO ese aviso con dos segundos consumidos CUANDO se repite la pista o se intenta registrar
una desconocida ENTONCES sigue uno solo y desaparece al consumir el segundo restante.

### AC-NTF-015 — Dos pistas renuevan sólo su tipo *(verifica BR-NTF-010, BR-NTF-003, BR-NTF-004, BR-NTF-005)*

DADO cero avisos CUANDO se anotan dos pistas distintas en el mismo cuadro ENTONCES queda
un solo cartel de pista. DADO un aviso de pista y otro de lectura fallida, ambos con dos
segundos consumidos, CUANDO se anota otra pista nueva ENTONCES la lista es pista, lectura
fallida, sin duplicados. Un segundo después sólo queda pista; sigue visible a los 2,9 segundos
desde su renovación y desaparece al completar 3,0.

DADO cero avisos CUANDO se anota una pista, llega un comprador y el lector rechaza por lleno,
en ese orden y sin avance de tiempo, ENTONCES hay tres carteles: lectura fallida, llegada, pista.

### AC-NTF-016 — Pausa, cierre e interfaces con una pista *(verifica BR-NTF-010, BR-NTF-003, BR-NTF-006, BR-NTF-007)*

DADO el juego pausado CUANDO se anota una pista nueva ENTONCES el cartel aparece debajo del
menú de pausa y conserva sus tres segundos completos aunque transcurran cuadros.
CUANDO se reanuda ENTONCES sigue visible tras 2,9 segundos y desaparece al completar 3,0.
Un único avance de diez segundos también lo retira.

DADO el aviso de pista visible CUANDO se abren computadora, ventanilla o diálogos ENTONCES
el cartel se dibuja encima y el clic atraviesa sus controles hasta la interfaz abierta.
CUANDO se anota una pista justo antes del cierre ENTONCES el cierre retira el cartel;
la siguiente jornada comienza sin ningún aviso heredado.

### AC-NTF-020 — Antes, exactamente en el umbral y después *(verifica BR-NTF-012)*

DADO cada jornada de 1 a 5 abierta con el turno de BR-SHF-001 CUANDO el restante es 3601
segundos de ficción —06:59:59— ENTONCES no hay cierre próximo. CUANDO llega a 3600 —07:00:00—
ENTONCES hay exactamente uno. CUANDO llegan más entradas de 3600 y 3599 ENTONCES sigue uno
sin renovar su tiempo. Los valores se derivan de apertura y duración de BR-SHF-001.

### AC-NTF-021 — El salto y la primera entrada dentro de la última hora *(verifica BR-NTF-012)*

DADO turno abierto sin disparo y restante de 3660 segundos de ficción —06:59— CUANDO un
avance deja 3540 —07:01— ENTONCES avisa una vez. DADO otra ejecución abierta sin disparo
CUANDO la primera entrada es 3540 ENTONCES también avisa. DADO restante cero, negativo o
turno ya cerrado ENTONCES hay cero disparos de cierre próximo.

### AC-NTF-022 — La unicidad sobrevive al vencimiento y se reinicia en otra noche *(verifica BR-NTF-012, BR-NTF-013, BR-NTF-003, BR-NTF-006)*

DADO cierre próximo recién disparado CUANDO pasan 2,9 segundos de juego en ejecución
ENTONCES sigue visible; al completar 3,0 desaparece. CUANDO vuelve a entrar tiempo dentro
de la última hora ENTONCES no reaparece. DADO un avance desde 06:59 hasta el cierre
ENTONCES la pila termina vacía y no aparece sobre la devolución. CUANDO comienza la noche
siguiente, o se retoma esa jornada desde su inicio, ENTONCES puede avisar al alcanzar su umbral.

### AC-NTF-023 — La pausa y el reloj detenido no cambian el disparador *(verifica BR-NTF-012, BR-NTF-013, BR-NTF-003)*

DADO el turno justo antes del umbral CUANDO se pausa y pasan cuadros ENTONCES no consume
tiempo ni dispara. DADO aviso con dos segundos consumidos CUANDO se pausa y reanuda
ENTONCES conserva el segundo restante: 0,9 no lo retiran y completar 0,1 sí.
DADO la jornada 6 con el reloj leyendo `20:58` CUANDO el turno
alcanza las 07:00 ENTONCES llega exactamente un cierre próximo a la pila de avisos.

### AC-NTF-024 — El aviso legible sin tomar el clic *(verifica BR-NTF-013, BR-NTF-007)*

DADO cierre próximo a 1920×1080 y 1280×720 CUANDO se presenta ENTONCES muestra en mayúsculas
«¡HORA DE CIERRE!» como título y «QUEDA POCO TIEMPO PARA QUE SE TERMINE LA JORNADA.» como
cuerpo, en dos renglones, con el reloj de arena con exclamación a la izquierda,
fuente principal y fondo claro. Su ancho se ajusta al contenido y comparte el borde derecho
de la pila. DADO computadora, celular o ventanilla abiertos ENTONCES el aviso queda encima y
deja pasar clics hacia ellos; al abrir pausa, ésta queda encima del aviso. El HUD no incorpora
un reloj permanente y el presupuesto del turno permanece igual.

### AC-NTF-025 — El mismo cuadro conserva los otros tipos *(verifica BR-NTF-012, BR-NTF-013, BR-NTF-004, BR-NTF-005, BR-NTF-009)*

DADO llegada persistente, cansancio y lectura fallida con un segundo consumido CUANDO se
dispara cierre próximo ENTONCES hay cuatro tipos, cierre próximo primero y los otros en su
orden anterior. Una lectura fallida en ese mismo cuadro los conserva y sólo cambia el orden
según la secuencia de recepción. CUANDO vencen los temporizados ENTONCES la llegada
persistente permanece hasta su gesto de retiro; cierre próximo no la temporiza ni se repite.
DADO los cuatro tipos todavía visibles CUANDO cierra el turno ENTONCES retira los cuatro.

### AC-NTF-026 — Un disparo, duración y nueva noche *(verifica BR-NTF-014, BR-NTF-003, BR-NTF-005, BR-NTF-006)*

DADO salida habilitada CUANDO se recibe su confirmación repetidas veces ENTONCES hay un
solo aviso de tareas terminadas, primero entre los otros tipos. Los otros tipos
siguen su duración; el de tareas terminadas no vence. Una entrada repetida no lo recrea.
Cerrar retira todos los tipos y permite avisar de nuevo en la siguiente jornada de prueba.

### AC-NTF-027 — Texto completo con la presentación común *(verifica BR-NTF-014, BR-NTF-007)*

DADO el aviso a 1920×1080 y 1280×720 CUANDO se dibuja ENTONCES muestra en mayúsculas
«¡Tareas completadas!» como título y «Ya podés retirarte por la puerta principal.» como cuerpo
en dos renglones, con fondo claro, símbolo a la izquierda y fuente principal. Su cartel ajusta
el ancho al contenido, comparte el borde derecho de la pila, queda dentro de pantalla y deja
pasar clics.

### AC-NTF-028 — Sólo al completar las tareas de prueba *(verifica BR-NTF-014)*

DADO por separado las jornadas 1, 2 y la primera jornada completa CUANDO falta una tarea
ENTONCES no hay aviso. CUANDO se completa la última ENTONCES las dos primeras muestran
exactamente uno y la primera completa ninguno. DADO el aviso visible CUANDO se descumple
y se recupera una tarea ENTONCES el aviso reaparece; la salida sigue el estado actual de
sus tareas.

### AC-NTF-032 — El aviso de salida espera a que se cierre la computadora *(verifica BR-NTF-014)*

DADO una jornada de prueba sin salida habilitada y la computadora abierta CUANDO se completa
la última tarea ENTONCES la salida queda habilitada y no hay aviso; CUANDO el jugador sale de
la computadora ENTONCES aparece el de tareas terminadas y queda a la vista.
DADO ese aviso visible y la computadora abierta CUANDO una tarea se descumple ENTONCES la
salida se traba y el aviso se retira en el instante; al salir no aparece ninguno. DADO la
salida trabada y la computadora abierta CUANDO se recupera ENTONCES no hay aviso hasta que
el jugador sale y entonces aparece el de tareas terminadas. DADO la computadora abierta
CUANDO se descumple y se recupera una tarea antes de salir ENTONCES al salir aparece el de
tareas terminadas.
DADO una jornada sin salida habilitada CUANDO se cumple y se descumple antes de salir
ENTONCES al salir no hay aviso, y completar después afuera avisa tareas terminadas una vez.
DADO un cambio pendiente CUANDO cierra el turno antes de salir ENTONCES salir no muestra
aviso. Los otros tipos conservan su orden y su tiempo restante durante la espera.
DADO el aviso de tareas terminadas visible CUANDO se abre y se cierra la computadora sin
cambiar el permiso ENTONCES sigue a la vista, sin recrearse.

### AC-NTF-043 — El cartel con título pone el título sobre el cuerpo *(verifica BR-NTF-007, BR-NTF-014)*

DADO el aviso de tareas terminadas visible CUANDO se dibuja ENTONCES el título está encima del
cuerpo, con letra más chica que la del cuerpo, y el cuerpo usa el mismo tamaño de letra que los
demás carteles. El símbolo es el de la puerta principal, no el del comprador. DADO cierre próximo visible CUANDO se dibuja ENTONCES lleva el mismo orden de título y cuerpo, y
su símbolo es el reloj de arena con exclamación. DADO cualquier otro tipo visible CUANDO se dibuja
ENTONCES no tiene título y conserva su texto en una sola línea.

### AC-NTF-044 — Las tareas terminadas no vencen *(verifica BR-NTF-014, BR-NTF-003, BR-NTF-009)*

DADO el aviso de tareas terminadas visible junto a otros tipos CUANDO pasa más tiempo que la
duración de los avisos comunes ENTONCES los otros tipos se retiran y este sigue a la vista, también
con la partida en pausa y tras repetir su confirmación. CUANDO el jugador se va del local
ENTONCES el aviso se retira.

### AC-NTF-045 — Deshacer una tarea retira las tareas terminadas y cumplirlas las devuelve *(verifica BR-NTF-014, BR-NTF-004, BR-NTF-005)*

DADO el aviso de tareas terminadas visible CUANDO una tarea queda sin cumplir ENTONCES el aviso
se retira y no aparece ningún otro en su lugar. CUANDO todas se cumplen otra vez ENTONCES el
aviso vuelve, tantas veces como se repita, también si el cambio ocurrió con la computadora
abierta y el jugador salió después. Los otros tipos conservan su orden relativo y su tiempo
restante durante ambos cambios.

### AC-NTF-033 — Con productos dejados, el aviso largo *(verifica BR-NTF-008, BR-NTF-004)*

DADO un comprador que recibió un producto CUANDO su compra vence ENTONCES aparece
«EL CLIENTE SE CANSÓ DE ESPERAR Y DEJÓ LOS PRODUCTOS.» con el símbolo del aviso de cansancio y
no aparece «EL CLIENTE SE CANSÓ DE ESPERAR.». DADO un comprador que no recibió nada, o sólo el
ticket, CUANDO su compra vence ENTONCES aparece sólo el texto corto. DADO un comprador que
recibió dos productos ENTONCES aparece un solo aviso. DADO una compra completa ENTONCES no
aparece ninguno de los dos. DADO el aviso largo con 2,9 segundos consumidos ENTONCES sigue
visible; al completar 3,0 desaparece. Repetir la misma identidad en la misma jornada no lo
renueva, y cerrar permite avisar otra vez. Un comprador que dejó productos y otro que no
dejaron nada, en la misma jornada, dejan dos avisos, uno de cada texto.

### AC-NTF-046 — El logro avisa su nombre y no se repite *(verifica BR-NTF-017, BR-NTF-003, BR-NTF-005, BR-NTF-006)*

DADO cero avisos CUANDO se desbloquea un logro ENTONCES hay un aviso con «NUEVO LOGRO:» y su nombre
en mayúsculas, en un solo renglón, con el trofeo a la izquierda, que sigue visible a los 2,9 segundos y desaparece
al completar 3,0. DADO dos logros distintos desbloqueados en el mismo cuadro ENTONCES hay dos avisos,
el más nuevo primero. DADO un logro ya ganado CUANDO se cumple otra vez su condición ENTONCES no hay
aviso. DADO un aviso de logro y otro de pista ENTONCES conviven en el orden de BR-NTF-005. A 1920 × 1080
y 1280 × 720 el aviso queda dentro de la esquina superior derecha, comparte el borde derecho de la pila
y deja pasar el clic. Los nombres con «¿», «¡» y «…» se ven enteros con la fuente del tema.
DADO un logro que se gana al cerrar la noche, con avisos visibles CUANDO cierra el turno ENTONCES los
avisos de la noche se retiran y el del logro queda visible, encima de la pantalla del cierre.

### AC-NTF-047 — En vertical cada cartel entra entero *(verifica BR-NTF-018)*

DADO una pantalla de 390×844 CUANDO hay un aviso de cada tipo ENTONCES cada cartel queda dentro de
la pantalla, con todo su texto, cada renglón mide al menos 16 píxeles, y queda debajo de los
botones de las esquinas superiores y sin pasar el borde derecho del botón del celular.

### AC-NTF-048 — En modo táctil apaisado la pila va junto al celular *(verifica BR-NTF-018)*

DADO una pantalla de 844×390 con un aviso CUANDO el juego está en modo táctil ENTONCES el cartel
empieza a la altura del botón del celular, a su izquierda, dentro del área segura y sin tapar
ningún botón. CUANDO el texto no entra en ese ancho ENTONCES se parte en renglones. CUANDO no está
en modo táctil ENTONCES queda en la esquina superior derecha de siempre.

### AC-NTF-049 — Sin carteles no hay franja *(verifica BR-NTF-018)*

DADO una pantalla de 390×844 sin carteles ENTONCES lo que los puestos dejan libre arriba llega sólo
hasta los botones de las esquinas. CUANDO llega un aviso ENTONCES baja hasta su pie, y CUANDO se
vacía ENTONCES vuelve a los botones.

### AC-NTF-050 — En apaisado táctil los avisos usan la escala del diseño táctil *(verifica BR-NTF-018)*

DADO el modo táctil en apaisado a 844×390, 1180×820 y 1920×1080 CUANDO hay un aviso con o sin título
ENTONCES la pila usa la escala y la letra de lectura del diseño táctil, cada renglón mide al menos
16 puntos, no supera 1,30 veces su tamaño en 844×390 y se parte en renglones si no entra en el ancho
disponible junto al botón del celular. DADO el modo de escritorio en 1920×1080 CUANDO hay un aviso
ENTONCES conserva la escala y la letra de escritorio.

## No objetivos

- Esta capacidad NO decide cuándo llegan o se despachan compradores ni acepta lecturas.
- Esta capacidad NO decide el abandono del comprador ni qué es una pista o qué hipótesis desbloquea.
- Esta capacidad NO decide cuándo se gana un logro: lo decide [`achievements`](../achievements/achievements.md).
- Esta capacidad NO guarda avisos entre sesiones.

## Contratos

- **Entrada:** un logro desbloqueado, identidad de quien llega o vence y si ya había recibido un producto, motivo de lectura, confirmación de pista nueva
  anotada por investigación, tiempo en ejecución, tiempo restante de ficción del turno abierto,
  salida habilitada o vuelta a trabar, computadora abierta o cerrada y cierre.
- **Salida:** tipos visibles ordenados, texto y símbolo correspondientes.
- **Falla:** identidad nula, motivo que no es lector lleno y tiempo no positivo no cambian nada.
  Una pista repetida o desconocida y una revelación sin pista no crean ni renuevan avisos.

## Señales

- Escucha llegada, vencimiento, rechazo, pista nueva anotada, logro desbloqueado, tiempo restante, salida habilitada
  o vuelta a trabar y cierre.
  No emite decisiones a las capacidades que los publican.

## Dependencias

- `counter-service` (consume): comprador llegado o vencido y motivo del rechazo del lector.
- `shift-cycle` (consume): apertura, duración, tiempo restante y cierre del turno.
- `player-actions` (consume): suspensión del procesamiento durante la pausa.
- [`investigation`](../investigation/investigation.md) (consume): confirmación de pista nueva
  anotada que desbloquea una hipótesis; una revelación de objeto no reemplaza esa confirmación.
- [`achievements`](../achievements/achievements.md) (consume): el logro recién desbloqueado y su nombre.

## Preguntas abiertas

Ninguna para estos tipos. Los demás disparadores están fuera de sus objetivos.
