---
schema_version: 1
capability_id: CAP-SAV
status: ratified
owner: por definir
provenance: GDD «checkpoint al final de cada noche»; ficha «Pantalla entre jornadas» y decisiones de #374; fichas «2. Menú de inicio» y «Pausa y menú de pausa» y decisiones de #378 y #381; decisión del 2026-09-28 de #299; decisiones de #375; migración de los specs 019, 020, 036; historial de devoluciones fechado y compatibilidad con textos legados de #430; checkpoint del cierre, expediente, notas y elección de #436; decisión del usuario del 2026-10-18 sobre la reanudación del cierre; ocho jornadas de #526; instrucciones por jornada de #527; pose de las cajas del depósito de #555; mensajes de Yasmín de la jornada 6 de #458; sorteo del camino de #787; pausa con el joystick de #380; el final 4 de #790; el final 5 de #810; el botón de sesión de #953
---

# Capacidad: guardar y retomar

## Propósito

Que la partida sobreviva a cerrar el juego. Lo único que tiene que hacer bien es **no perder el
legajo**: el sistema de consecuencias sólo se ve funcionar a lo largo de varias noches, y sin
guardado hay que jugar las siete de una sentada.

## Lenguaje de la capacidad

| Término | Significado acá | Evitar |
|---|---|---|
| **Guardado** | el único archivo de la partida. Hay uno, no ranuras | save, slot |
| **Campo** | un dato que cruza la sesión, con su tipo y su valor por defecto | clave, columna |
| **Sanear** | completar un guardado incompleto o mal tipado con sus defectos | migrar, parchear |
| **Retomar** | seguir la partida guardada desde el menú | cargar, continuar |
| **Pausa** | la jornada detenida, con su menú en pantalla. Incluye la jornada ya cerrada, con la devolución debajo | freeze, stop |

## Comportamiento normativo

### BR-SAV-001 — Se guarda al cerrar la jornada

CUANDO cierra una jornada, el sistema DEBE guardar. Es el checkpoint que pide el GDD. Además,
cada paso aceptado de la reflexión de cierre DEBE volver a escribirlo (BR-SAV-021). Fuera de
esos momentos no se escribe.

### BR-SAV-002 — Un final resetea el progreso

SI la partida terminó —por despido, por contrato cumplido, sea el final 1 o el 2 de BR-INV-103, o por los finales 4 y 5 de BR-SHF-060 y BR-SHF-061—, ENTONCES el sistema DEBE **borrar el
guardado** en vez de escribirlo.

### BR-SAV-003 — Decidir y escribir son dos cosas

El sistema DEBE decidir entre escribir y borrar **sin tocar disco**, y DEBE tener exactamente
esas dos acciones. No hay «abortar»: un disco que falla no interrumpe la partida.

### BR-SAV-004 — Un guardado que falla no interrumpe

SI la escritura falla, ENTONCES la partida DEBE seguir y el cierre siguiente DEBE volver a
intentar.

### BR-SAV-005 — Ida y vuelta sin pérdida

CUANDO se guarda y se carga, el sistema DEBE devolver los mismos valores con los mismos tipos.

### BR-SAV-006 — Un guardado viejo se completa, no rompe

SI a un guardado le falta un campo, o SI un campo tiene otro tipo, ENTONCES el sistema DEBE
devolverlo con su valor por defecto. Es lo mismo que le pasa a un archivo editado a mano.

### BR-SAV-007 — Sólo se carga la versión actual, y una futura no se borra

El sistema DEBE cargar un guardado sólo si su versión es la actual. Una anterior, o un guardado
sin versión, cuenta las jornadas con otra numeración (BR-EMP-004): NO DEBE cargarse ni
interpretarse como una partida de la numeración actual. SI la versión es posterior a la actual,
ENTONCES NO DEBE cargarlo **ni borrarlo**.

### BR-SAV-008 — Sin archivo no hay partida

SI no hay guardado, ENTONCES cargar DEBE contestar **vacío**, y quien llama tiene que poder
distinguir «no hay partida» de «hay una en la jornada 1».

### BR-SAV-009 — Un guardado ilegible se borra

SI el archivo está corrupto, ENTONCES el sistema DEBE contestar vacío **y borrarlo**, para que el
arranque siguiente no vuelva a tropezar con él.

### BR-SAV-010 — El juego arranca en el menú

El sistema DEBE abrir el juego en un menú, y no en el almacén. El menú DEBE mostrar cinco
opciones, en este orden: **continuar, nuevo juego, logros, configuraciones y salir**.

### BR-SAV-011 — Continuar está disponible sólo con guardado

SI no hay guardado, ENTONCES «continuar» NO DEBE estar disponible y NO DEBE llevar a ningún lado.

### BR-SAV-012 — Nuevo juego inicia directamente una partida nueva

CUANDO se elige «nuevo juego», con o sin guardado, el sistema DEBE iniciar directamente una
partida nueva sin mostrar una confirmación y borrar el guardado anterior,
fundir el menú a negro durante 0,3 segundos reales, cargar el juego y presentar las instrucciones
de Enrique antes de la entrada a la primera noche. SI falla la carga, ENTONCES DEBE volver al
menú sin quedar en negro.

### BR-SAV-013 — Salir pasa por un solo lugar

El sistema DEBE tener un único camino para cerrar el juego, y sólo la opción de salir lo produce.

### BR-SAV-014 — En la web, salir no se muestra

SI el juego corre en la web, ENTONCES el menú NO DEBE mostrar la opción de salir. La página no
puede cerrar su pestaña. Las otras cuatro opciones DEBEN quedar en el mismo orden. La opción de
sesión de BR-SAV-025 va después de la de logros.

### BR-SAV-015 — Retomar sigue desde lo guardado

CUANDO arranca la partida, SI hay guardado, ENTONCES el sistema DEBE seguir en la jornada
guardada y con los apercibimientos guardados. SI no hay guardado, ENTONCES DEBE arrancar una
partida nueva. Retomar un guardado NO DEBE mostrar las instrucciones de otra jornada. SI la
jornada guardada tiene instrucciones propias (BR-EMP-022), ENTONCES DEBE mostrarlas desde su
primera pantalla y anunciar la jornada después de su «OK». Sin ellas, DEBE anunciar directamente
la jornada guardada sobre la persiana baja. En los dos casos, DEBE comenzar a descontar cuando
termine su entrada.
SI el guardado conserva una reflexión de cierre pendiente, ENTONCES DEBE mostrarla antes de esa
entrada (BR-SAV-021).

### BR-SAV-016 — Esc pausa la jornada

CUANDO el jugador aprieta Esc en cualquier momento del juego en el almacén, con la partida en
curso o terminada, el sistema DEBE pausarlo y mostrar el menú de pausa. Un segundo Esc DEBE
reanudarlo, igual que «reanudar». Las excepciones por interfaces abiertas son el celular
abierto en modo libre (BR-INV-021) y la computadora, la caja registradora o una nota (BR-PLY-054).
La pantalla de final es otra excepción, más abajo. Con una interfaz abierta, Esc la cierra y NO DEBE pausar; el Esc siguiente, sin ninguna interfaz abierta, pausa. El
celular fijo no es una excepción. La devolución no es una excepción: con la devolución en
pantalla, Esc DEBE abrir la pausa por encima de ella, y reanudar DEBE dejar la misma devolución,
con el turno todavía detenido y sin abrir la noche siguiente. MIENTRAS la pausa está en pantalla,
la devolución NO DEBE responder a ningún gesto. Lo mismo vale para la reflexión de cierre y la
espera posterior a elegir (BR-INV-046). SI el cursor pasa de tomado a suelto con la ventana
activa y sin que el juego lo suelte, ENTONCES el sistema DEBE pausar: en la web el navegador
consume Esc para soltar el cursor. El cursor que suelta el Esc que cerró una interfaz NO DEBE
pausar: ese Esc ya lo atendió la interfaz. Soltarlo el propio juego NO DEBE pausar, y con la
devolución o la reflexión de cierre en pantalla perder el cursor NO DEBE pausar. Cambiar de pestaña, minimizar o pasar a otra ventana NO DEBE pausar la jornada ni
mostrar el menú de pausa; volver tampoco DEBE abrirlo.

Con la pantalla de final visible, en cualquiera de los finales, ni Esc ni el cursor suelto DEBEN
pausar: la pantalla suelta el cursor para sus botones, y eso no es perderlo.

SI Configuraciones está abierta desde la pausa, ENTONCES Esc DEBE cerrarla y dejar el menú de
pausa en pantalla, **sin reanudar**; el Esc siguiente reanuda, como siempre. SI Configuraciones
está abierta desde el menú de inicio, ENTONCES Esc DEBE cerrarla y dejar el menú de inicio.
Lo mismo vale para la pantalla de logros: abierta desde la pausa, Esc la cierra y deja el menú de
pausa, sin reanudar; abierta desde el menú de inicio, Esc la cierra y deja el menú de inicio.

### BR-SAV-026 — En modo táctil, la pausa tiene un botón

MIENTRAS el juego está en modo táctil ([`settings`](../settings/settings.md), BR-CFG-037), el
botón de pausa y de salida ([`player-actions`](../player-actions/player-actions.md), BR-PLY-087)
DEBE hacer lo mismo que Esc (BR-SAV-016): pausar o cerrar lo que está abierto. CUANDO Esc no hace
nada, NO DEBE haber botón. En pausa tampoco: se reanuda y se vuelve atrás con los botones del menú.

### BR-SAV-017 — El menú de pausa muestra cuatro opciones

El menú de pausa DEBE mostrar cuatro opciones, en este orden: **reanudar, configuraciones, logros
y volver al menú**. Las cuatro DEBEN estar habilitadas: configuraciones DEBE abrir Configuraciones
y logros DEBE abrir la pantalla de logros (BR-ACH-015). El menú de pausa no ofrece salir: el juego se cierra sólo desde el menú de
inicio.

### BR-SAV-018 — Volver al menú abandona la jornada

CUANDO el jugador elige «volver al menú» en la pausa, el sistema DEBE sacar el juego de la pausa,
llevarlo al menú de inicio y NO DEBE escribir ni borrar el guardado. SI la pausa está sobre la
devolución de una partida en curso, ENTONCES el guardado que dejó el cierre DEBE quedar intacto, con la
jornada siguiente y la deuda acumulada exacta, y continuar desde el menú DEBE retomar la
reflexión pendiente si el guardado la conserva (BR-SAV-021), o abrir esa jornada, sin volver a
jugar la noche cerrada. SI la partida terminó, ENTONCES el guardado ya borrado por el
final NO DEBE reaparecer.

### BR-SAV-019 — Las cuentas y las devoluciones cruzan la sesión

CUANDO se guarda, el sistema DEBE escribir, además de la jornada y el legajo, las fallas de cada
obligatoria fija, los llamados de cada motivo, R, los textos de las devoluciones recibidas con identidad, jornada cerrada y orden
(BR-EMP-025, BR-EMP-031, BR-SAV-020), las noches de prueba anotadas (BR-EMP-041), si la mopa ya
se secó una vez (BR-SUB-014), si ya se mostró el pensamiento de la primera pista
(BR-SUB-016) y si la vista ya se giró deslizando
([`player-actions`](../player-actions/player-actions.md), BR-PLY-084). CUANDO se retoma, DEBE restaurarlos exactos: la devolución
siguiente cuenta desde ellos, y el chat de Enrique intercala instrucciones, aperturas y
devoluciones según BR-INV-030. SI falta alguno o tiene otro tipo, ENTONCES DEBE sanearse (BR-SAV-006) con cero
fallas, cero llamados, R = 0, ninguna devolución, ninguna noche de prueba, la mopa sin secarse, la primera pista sin pensar y la vista sin deslizar. Dentro de las cuentas, una obligatoria o un
motivo desconocido, o un valor de otro tipo, DEBE ignorarse sin descartar los demás.

### BR-SAV-020 — Los mensajes nuevos conservan fecha y los antiguos no la inventan

CUANDO se guardan devoluciones nuevas, el sistema DEBE conservar por mensaje texto, identidad,
jornada cerrada y orden dentro de la devolución. CUANDO se retoma, esos datos DEBEN volver
con sus tipos y valores originales y permitir el historial cronológico de `investigation`.
Los guiones de apertura DEBEN reconstruirse por jornada; NO DEBEN serializarse como
devoluciones ni guardar marcas de lectura en sus recursos compartidos.

SI el guardado legado contiene una lista de textos de devoluciones, ENTONCES el sistema DEBE
aceptarla y conservar todos sus textos en el mismo orden, incluidos textos iguales, sin
asignarles una jornada u hora que el archivo no contiene. La falta de fecha NO DEBE vaciar
la lista válida de devoluciones ni borrar el progreso. Su posición entre aperturas
queda sujeta a OQ-INV-005; conservar orden y texto NO DEBE depender de resolver esa pregunta.
Los campos ausentes o de tipo incorrecto DEBEN conservar el saneamiento de BR-SAV-006.

### BR-SAV-021 — El cierre pendiente cruza la sesión

CUANDO se guarda, el sistema DEBE escribir, además de BR-SAV-019, las identidades del expediente
en orden, los mensajes del chat de notas en orden y con su identidad, el paso pendiente de la
reflexión de cierre —cuántos textos de jornada 3 se recibieron, o si falta elegir en jornada 4— y
la identidad elegida en jornada 4. El checkpoint del cierre DEBE conservar el paso pendiente.
CUANDO se acepta un «Continuar» de jornada 3 o una elección de jornada 4, el sistema DEBE
escribir el guardado con la nota y el paso nuevo antes de dejar el cierre.

CUANDO se retoma con un paso pendiente, el sistema DEBE mostrar ese paso sobre la persiana baja,
con el texto siguiente de jornada 3 o con las opciones que habilita el expediente restaurado.
El celular DEBE llegar con su animación: subir desde el margen inferior al centro (BR-INV-027)
y desplazarse a la izquierda en el chat de notas (BR-INV-042). NO DEBE volver a entregar los
mensajes de la devolución, volver a jugar la noche cerrada ni anunciar la jornada guardada antes
de terminar el paso. CUANDO se retoma sin paso pendiente, NO DEBE repetir textos, elección ni notas, y
DEBE seguir BR-SAV-015. Salir por la pausa NO DEBE escribir (BR-SAV-018), y un final laboral DEBE
borrar el guardado sin mostrar reflexión (BR-SAV-002).

SI falta alguno de esos campos o tiene otro tipo, ENTONCES DEBE sanearse (BR-SAV-006) con
expediente vacío, notas vacías, sin paso pendiente y sin elección. Una identidad desconocida
dentro de una lista DEBE ignorarse sin descartar las válidas (BR-INV-036). Una elección que no
está entre las opciones del expediente restaurado DEBE descartarse; si falta elegir, la elección
DEBE volver a ofrecerse. Sanear NO DEBE crear pistas, reflexiones ni elección, ni alterar la
jornada, el legajo, las cuentas o las devoluciones.

### BR-SAV-022 — La pose de las cajas cruza la sesión

CUANDO se guarda, el sistema DEBE escribir, además de BR-SAV-019, la pose de cada caja del
depósito por identidad de caja, tal como estaba al cerrar la jornada (BR-STK-051). CUANDO se
retoma, DEBE restaurarlas exactas: la jornada siguiente abre cada caja según BR-STK-051, igual
que si la sesión no se hubiera cerrado.

SI falta ese campo o tiene otro tipo, ENTONCES DEBE sanearse (BR-SAV-006) sin ninguna pose, y
cada caja abre en su lugar de fábrica. Dentro del campo, una caja desconocida, o una pose que
no es una pose, DEBE ignorarse sin descartar las demás ni la jornada, el legajo o las cuentas.
Una partida nueva NO DEBE traer poses. Un final que borra el guardado (BR-SAV-002) borra
también las poses.

### BR-SAV-023 — Los sorteos del camino cruzan la sesión

CUANDO se guarda, el sistema DEBE escribir, además de BR-SAV-021, el camino que sorteó el
expediente para cada jornada (BR-INV-051), por jornada. CUANDO se retoma, DEBE restaurarlos: la
jornada sorteada abre con el mismo camino que tenía, sin sortear otra vez.

SI falta ese campo o tiene otro tipo, ENTONCES DEBE sanearse (BR-SAV-006) sin ningún sorteo, y el
guardado carga sin fallar. Dentro del campo, un sorteo que ninguna hipótesis de la jornada anterior
respalda DEBE ignorarse sin descartar los demás ni la jornada, el legajo o las cuentas. Sanear NO
DEBE crear sorteos. Un final que borra el guardado (BR-SAV-002) borra también los sorteos.

### BR-SAV-024 — START pausa y CÍRCULO vuelve atrás

CUANDO el jugador aprieta START del joystick, el sistema DEBE hacer lo mismo que con Esc
(BR-SAV-016, BR-PLY-054): pausar, reanudar o cerrar la interfaz abierta, según el caso. START NO
DEBE ser reasignable. CUANDO hay una interfaz abierta o la pausa en pantalla, CÍRCULO DEBE volver
atrás: hacer lo que Esc hace en ella —cerrar la computadora, la caja o la nota, reanudar desde la
pausa, cerrar Configuraciones y volver al menú que la abrió, cerrar la pantalla de controles y
volver a Configuraciones—, sin pausar en ningún caso. Sin ninguna interfaz abierta, CÍRCULO NO DEBE
pausar. CÍRCULO DEBE volver atrás aunque el celular se haya reasignado a otro botón.

### BR-SAV-025 — En la web, el menú ofrece la sesión

SI el juego corre en la web, ENTONCES el menú DEBE mostrar una opción de sesión después de la de
logros y antes de la de configuraciones, y SI no, NO DEBE mostrarla. La opción DEBE decir «Iniciar Sesión» sin sesión iniciada y
«Cerrar Sesión» con sesión iniciada. La opción de sesión DEBE estar siempre disponible. CUANDO se
elige, DEBE abrir lo que decide [`cloud-save`](../cloud-save/cloud-save.md) (BR-CLD-019) y NO DEBE
trabar el menú.

### BR-SAV-027 — El menú de inicio, la pausa y la carga se usan con el dedo en apaisado

MIENTRAS la pantalla usa el diseño táctil ([`player-actions`](../player-actions/player-actions.md),
BR-PLY-100), el menú de inicio y el menú de pausa DEBEN cumplir sus medidas: cada botón mide al
menos 44×44 puntos, cada texto al menos 16, los botones del menú de inicio entran dentro del marco
con aire entre ellos y con las barras del marco, y nada queda fuera del área segura. Lo que no entra
en el alto DEBE desplazarse con el dedo, con los botones principales fijos. CUANDO el modo de entrada
cambia con uno de ellos abierto, DEBE reacomodarse sin cerrarse. En apaisado de escritorio DEBEN
verse como siempre. La pantalla de carga, que no tiene controles táctiles, DEBE usar siempre el
diseño de escritorio en apaisado aunque el modo táctil esté activo, escalado dentro del área segura
sin recortes ni solapamientos, y reservar el diseño vertical con su marca para pantallas verticales.

## Criterios de aceptación

### AC-SAV-001 — El cierre guarda una vez *(verifica BR-SAV-001)*

DADO una partida en curso CUANDO cierra la jornada 3 ENTONCES se guarda **exactamente una vez**,
con la partida sin terminar. Lo guardado devuelve la jornada que sigue, la que la partida
tiene por abrir, y esos apercibimientos.

### AC-SAV-002 — El último cierre borra *(verifica BR-SAV-002)*

DADO la última jornada CUANDO cierra ENTONCES hay **una** llamada y no dos, con la partida
terminada, y el archivo queda borrado. Vale con el expediente sin pistas (final 1) y con una pista
registrada (final 2).

### AC-SAV-003 — El despido también resetea *(verifica BR-SAV-002)*

DADO dos noches graves seguidas CUANDO cierra la segunda ENTONCES la partida está terminada y el
guardado se borra.

### AC-SAV-004 — Las dos acciones y ninguna más *(verifica BR-SAV-003)*

DADO la política de guardado ENTONCES sus acciones son exactamente escribir y borrar; con la
partida en curso decide escribir, y terminada, borrar.

### AC-SAV-005 — El disco que falla no frena *(verifica BR-SAV-004)*

DADO una escritura que falla CUANDO cierra la jornada ENTONCES la partida abre la siguiente y su
cierre vuelve a intentar.

### AC-SAV-006 — Ida y vuelta *(verifica BR-SAV-005)*

DADO una partida guardada CUANDO se la carga ENTONCES todos los campos vuelven con su valor y su
tipo.

### AC-SAV-007 — El campo que falta vuelve con su defecto *(verifica BR-SAV-006)*

DADO un guardado sin algunos campos CUANDO se lo sanea ENTONCES están **todos**, y el de la
jornada es la primera jornada citada y no un número escrito.

### AC-SAV-008 — El tipo equivocado vuelve con su defecto *(verifica BR-SAV-006)*

DADO un campo con un valor de otro tipo CUANDO se lo sanea ENTONCES vuelve con su defecto, no con
el valor crudo ni con una excepción.

### AC-SAV-009 — Sólo la versión actual se carga *(verifica BR-SAV-007)*

DADO la versión actual ENTONCES es legible. DADO una anterior y un guardado sin versión ENTONCES
no son legibles, y se cargan como vacío. DADO una posterior ENTONCES tampoco lo es, y no se borra.

### AC-SAV-010 — Sin archivo, vacío *(verifica BR-SAV-008)*

DADO que no hay guardado CUANDO se carga ENTONCES el resultado es vacío.

### AC-SAV-011 — El corrupto se borra *(verifica BR-SAV-009)*

DADO un archivo corrupto CUANDO se carga ENTONCES el resultado es vacío y el archivo ya no está.

### AC-SAV-012 — El juego abre en el menú *(verifica BR-SAV-010)*

DADO el proyecto ENTONCES su escena principal es la del menú, y esa escena instancia en headless.

### AC-SAV-013 — Los tres candados de continuar *(verifica BR-SAV-011)*

DADO que no hay guardado ENTONCES continuar no está disponible, elegirlo no produce ningún pedido
de entrar al juego, y el botón está deshabilitado. Los tres juntos: arreglar uno solo no alcanza
para creer que está cerrado.

### AC-SAV-014 — Nuevo juego es directo con o sin guardado *(verifica BR-SAV-012)*

DADO un guardado CUANDO se elige nuevo juego ENTONCES se borra y se pide una partida nueva
directamente, sin confirmación. DADO ningún guardado ENTONCES el mismo gesto inicia una partida
nueva. CUANDO se repite el clic durante la entrada ENTONCES se emite un único pedido.

### AC-SAV-015 — Salir por un solo lugar *(verifica BR-SAV-013)*

DADO todo el código del juego ENTONCES el cierre del juego aparece **una sola vez**, y sólo la
opción de salir lo produce.

### AC-SAV-016 — La web no ofrece salir *(verifica BR-SAV-014)*

DADO el juego en la web ENTONCES el menú muestra cuatro opciones, sin salir, en el mismo orden
que fuera de la web, con la opción de sesión de BR-SAV-025 entre logros y configuraciones.

### AC-SAV-017 — Retomar arranca donde quedó *(verifica BR-SAV-015)*

DADO un guardado en la jornada 3 con apercibimientos CUANDO arranca la partida ENTONCES está en
esa jornada y con esos apercibimientos. Sin guardado, arranca en la primera jornada y sin
apercibimientos.

### AC-SAV-018 — Esc pausa y reanuda *(verifica BR-SAV-016)*

DADO la jornada en curso, sin ninguna interfaz abierta, CUANDO llega Esc ENTONCES el juego queda en pausa; CUANDO llega otro Esc
ENTONCES se reanuda. DADO la devolución en pantalla, con la partida en curso o terminada,
CUANDO llega Esc ENTONCES el menú de pausa se abre por encima de la devolución; mientras tanto,
ni un clic ni Enter despachan la devolución. CUANDO llega otro Esc ENTONCES la pausa se cierra,
la misma devolución sigue en pantalla con los mismos mensajes y la misma opción, el reloj del
turno sigue detenido y la noche siguiente no se abre. DADO la devolución en pantalla CUANDO el cursor queda suelto ENTONCES no se
pausa. DADO el cursor tomado y la ventana activa CUANDO queda suelto sin que el juego lo suelte
ENTONCES el juego queda en pausa; CUANDO lo suelta el propio juego ENTONCES no. DADO una jornada
en curso CUANDO se cambia de pestaña o ventana y se vuelve ENTONCES sigue sin pausa; Esc sigue
abriendo y cerrando la pausa manual. DADO Configuraciones abierta desde la pausa CUANDO llega Esc
ENTONCES Configuraciones se cierra, el menú de pausa está en pantalla y el juego sigue en pausa;
CUANDO llega otro Esc ENTONCES se reanuda. DADO Configuraciones abierta desde el menú de inicio
CUANDO llega Esc ENTONCES Configuraciones se cierra y el menú de inicio está en pantalla.

### AC-SAV-019 — Los cuatro botones de la pausa *(verifica BR-SAV-017)*

DADO el menú de pausa ENTONCES muestra reanudar, configuraciones, logros y volver al menú, en ese
orden, y los cuatro están habilitados.

### AC-SAV-020 — Volver al menú no guarda *(verifica BR-SAV-018)*

DADO el juego en pausa CUANDO se elige volver al menú ENTONCES el juego sale de la pausa, el
pedido de ir al menú se emite una sola vez y no se escribe ningún guardado. DADO la devolución de la
jornada 4 cerrada con la partida en curso y 7 medios de apercibimiento CUANDO se abre la pausa y
se elige volver al menú ENTONCES el guardado no se escribe ni se borra y sigue en la jornada 5 con
7 medios; CUANDO se elige continuar desde el menú ENTONCES vuelve la elección de jornada 4, y
después de elegir se anuncia «NOCHE 5» con 7 medios.
DADO la devolución de una partida terminada CUANDO se sale al menú desde la pausa ENTONCES no hay
guardado y continuar sigue deshabilitado.

### AC-SAV-021 — Continuar evita las instrucciones ajenas *(verifica BR-SAV-015)*

DADO un guardado válido en la jornada 5 con 7 medios de apercibimiento CUANDO se elige continuar
ENTONCES se conservan jornada 5 y 7 medios, se anuncia «NOCHE 5» y las instrucciones no están
en pantalla. El turno permanece retenido hasta terminar la subida de la persiana. DADO un
guardado en la jornada 3 CUANDO se elige continuar ENTONCES se muestran sólo las instrucciones de
la jornada 3, y después de su «OK» se anuncia «NOCHE 3».

### AC-SAV-022 — Nuevo juego funde directamente *(verifica BR-SAV-012)*

DADO un guardado CUANDO se elige nuevo juego ENTONCES se borra el guardado, el menú se funde
a negro en 0,3 segundos reales, se completa la carga y se muestran las instrucciones de Enrique.
DADO ningún guardado CUANDO
se elige nuevo juego ENTONCES se sigue esa misma secuencia sin confirmación. DADO una carga
fallida ENTONCES vuelve a verse el menú y no permanece una pantalla negra.

### AC-SAV-023 — Abandonar durante la preparación no guarda *(verifica BR-SAV-012, BR-SAV-018)*

DADO una partida nueva en las instrucciones, o una partida en la entrada de la noche, CUANDO
se abre la pausa y se elige volver al menú ENTONCES se sale de la pausa y no se escribe ningún
guardado. En la partida nueva, el guardado anterior ya borrado no reaparece y continuar queda
deshabilitado; al continuar una partida existente, su checkpoint previo se conserva.

### AC-SAV-024 — La noche 5 cerrada vuelve igual *(verifica BR-SAV-005, BR-SAV-019)*

DADO una partida con la noche 4 cerrada, reponer cumplido en las noches 1 y 2 y sin cumplir en la
3 y la 4, un llamado por papel en la noche 3 y R = 0 CUANDO se guarda, se lee el archivo y se
retoma ENTONCES reponer tiene 2 fallas, papel 1 llamado, hubo llamados en la partida, R = 0, y
las cuatro devoluciones están en orden y letra por letra en el chat de Enrique, intercalando foto
y texto de apertura 4 entre las devoluciones 3 y 4 y cada devolución de las noches 1 y 2 antes
de los mensajes de la jornada siguiente. CUANDO la noche 5 cierra con reponer sin cumplir ENTONCES su devolución trae la fila n = 3 de Tarea 3,
«De nuevo quedaron algunas góndolas incompletas…».

DADO la noche 3 con reponer pendiente y un llamado por papel, y la 4 impecable sin llamados
CUANDO se guarda y retoma ENTONCES reponer conserva 1 falla, papel 1 llamado y R = 1.

### AC-SAV-025 — Un guardado sin las cuentas *(verifica BR-SAV-006, BR-SAV-019)*

DADO un guardado de la jornada 5 sin fallas, llamados, R ni devoluciones CUANDO se retoma
ENTONCES sigue en la jornada 5 con su legajo, cero fallas, cero llamados, R = 0, sin llamados en
la partida, y el chat de Enrique tiene las entradas de las jornadas 1 a 3 y los mensajes
de apertura 4 reconstruidos, sin devoluciones inventadas. DADO las
fallas con un valor que no es un diccionario, o las devoluciones con un número ENTONCES vuelven
con su defecto. DADO las fallas con una obligatoria desconocida y reponer en 1 ENTONCES reponer
conserva 1 y la desconocida se ignora.

### AC-SAV-026 — La mopa recuerda que se secó *(verifica BR-SAV-005, BR-SAV-019)*

DADO una partida marcada con la mopa ya secada CUANDO se guarda y se retoma ENTONCES sigue
marcada, como booleano; lo mismo con el pensamiento de la primera pista ya mostrado y con la
vista ya deslizada. DADO un guardado sin el campo, o con un número en él, ENTONCES se retoma sin la marca.

### AC-SAV-027 — El checkpoint de jornada 4 conserva el historial fechado *(verifica BR-SAV-020, BR-SAV-019, BR-SAV-005, BR-SAV-015)*

DADO cierre 3 con las devoluciones 1 a 3 fechadas CUANDO se guarda, lee y retoma ENTONCES abre
jornada 4, conserva identidad, texto, jornada y orden de cada mensaje de esas devoluciones, y el
chat ordena los mensajes de las jornadas 1 a 3 intercalados con las devoluciones 1 a 3, y
después la foto y el texto de apertura 4. El guion de Yasmín vuelve con
sus dieciséis mensajes sin leer. No se repiten las instrucciones en modo introductorio.
CUANDO cierra la 4 y se repite guardar y retomar ENTONCES la devolución 4 vuelve detrás de
la apertura 4, sin duplicar ni serializar de nuevo los mensajes del guion.

### AC-SAV-028 — El legado conserva textos iguales sin fechas inventadas *(verifica BR-SAV-020, BR-SAV-006)*

DADO un guardado legado de jornada 2 con la lista de devoluciones «Buen día!», «Buen día!»
y «Seguí así» CUANDO se retoma y vuelve a guardar ENTONCES conserva los tres textos en ese
orden, sin fusionar los dos iguales ni asignarles jornada u hora. El resto del progreso
válido se conserva. DADO lista ausente o campo de devoluciones numérico ENTONCES se sanea a
cero devoluciones, sin perder la jornada ni inventar mensajes de cierre.

### AC-SAV-029 — Salir antes de elegir y retomar *(verifica BR-SAV-021, BR-SAV-015, BR-SAV-018)*

DADO el cierre de jornada 4 con 2A anotada, 7 medios y la elección en pantalla CUANDO se elige
volver al menú desde la pausa ENTONCES no se escribe ni se borra el guardado. CUANDO se elige
continuar ENTONCES la persiana está baja, el celular sube desde el margen inferior al centro y
se desplaza a la izquierda con las notas fijas, no aparece ningún mensaje nuevo de la
devolución, se ofrece sólo 2A, no hay entrada y la jornada 4 no vuelve a jugarse. CUANDO se elige 2A ENTONCES el guardado
se escribe con la elección 2A y su nota antes de la entrada, y después se anuncia «NOCHE 5» con
7 medios.

### AC-SAV-030 — Retomar después de elegir y a mitad de la primera reflexión *(verifica BR-SAV-021)*

DADO la elección 2B aceptada y la salida al menú durante la espera CUANDO se elige continuar
ENTONCES se anuncia «NOCHE 5» sin reflexión, las notas tienen el texto de hipótesis 2B una sola
vez y la elección es 2B. DADO el cierre de jornada 3 con dos textos recibidos y la salida al menú
CUANDO se elige continuar ENTONCES el recuadro muestra el texto 3 y las notas son [texto 1,
texto 2]; CUANDO se pulsa «Continuar» ENTONCES son [texto 1, texto 2, texto 3] y empieza
«NOCHE 4».

### AC-SAV-031 — Un guardado sin los campos del cierre o con tipos ajenos *(verifica BR-SAV-021, BR-SAV-006)*

DADO un guardado de jornada 3 sin esos campos CUANDO se retoma ENTONCES se anuncia «NOCHE 3»
directamente, con expediente y notas vacíos y sin elección. DADO el paso pendiente como texto y
el expediente como número ENTONCES pasa lo mismo, y la jornada, los medios, las cuentas y las
devoluciones son las guardadas. DADO el paso de elegir pendiente, el expediente [2B, una
desconocida, 2B] y la elección 2A CUANDO se retoma ENTONCES el expediente es [2B], la elección
se descarta y se ofrece sólo 2B.

### AC-SAV-032 — El despido gana sobre la reflexión *(verifica BR-SAV-021, BR-SAV-002)*

DADO un despido en jornada 5 CUANDO termina la devolución ENTONCES se ofrece una sola opción de salida
(BR-EMP-011), no aparece la reflexión y no hay guardado. CUANDO se vuelve al menú, desde la
pantalla de final o desde la pausa, ENTONCES continuar sigue deshabilitado.

### AC-SAV-050 — El final 4 también resetea *(verifica BR-SAV-002)*

DADO una partida guardada en la jornada 7 CUANDO se abre la puerta del jefe con la palanca ENTONCES el
guardado se borra y no se escribe otro. CUANDO se vuelve al menú, desde la pantalla de final o desde la
pausa, ENTONCES continuar sigue deshabilitado.

### AC-SAV-051 — El final 5 también resetea *(verifica BR-SAV-002)*

DADO una partida guardada en la jornada 7 CUANDO se abre la puerta del jefe con la llave ENTONCES el
guardado se borra y no se escribe otro. CUANDO se vuelve al menú, desde la pantalla de final o desde la
pausa, ENTONCES continuar sigue deshabilitado.

### AC-SAV-052 — La pantalla de final no se pausa *(verifica BR-SAV-016)*

DADO la pantalla de final visible CUANDO llega Esc o el cursor queda suelto ENTONCES el juego no
se pausa.

### AC-SAV-033 — Un guardado de otra numeración no se migra *(verifica BR-SAV-007)*

DADO un guardado escrito con las ocho jornadas, en cualquier jornada, CUANDO se carga ENTONCES
el resultado es vacío: no hay partida que continuar, y quien juega empieza una nueva con la
numeración de siete jornadas. Un guardado sin versión se trata igual.

### AC-SAV-034 — La organización del depósito sobrevive al guardado *(verifica BR-SAV-022, BR-SAV-005, BR-SAV-006)*

DADO la jornada 2 cerrada con la caja de Marolini en una pose distinta de su lugar de fábrica,
apoyada en estantería, y la de Uakalas en el piso CUANDO se guarda, se lee el archivo y se
retoma ENTONCES el guardado devuelve las dos poses con los mismos valores y tipos, la de Marolini
abre la jornada 3 en la pose guardada y la de Uakalas abre en una estantería (BR-STK-051). DADO
un guardado de jornada 3 sin el campo, o con un número en él, ENTONCES se retoma en la jornada 3
con todas las cajas en su lugar de fábrica, y la jornada, el legajo y las cuentas son los
guardados. DADO el campo con una caja desconocida, una pose que es un texto y la pose válida de
la caja de Marolini ENTONCES sólo la de Marolini conserva su pose y las demás cajas abren en su
lugar de fábrica. DADO un despido o un contrato cumplido ENTONCES no queda guardado ni poses.

### AC-SAV-035 — El bloque de Yasmín de la jornada 5 se reconstruye una sola vez *(verifica BR-SAV-020, BR-SAV-015)*

DADO un guardado del cierre de la jornada 4, escrito antes del bloque de la jornada 5, CUANDO se
retoma ENTONCES abre la jornada 5 y el chat de Yasmín tiene J2_1 a J2_16 y después J3_1 a J3_10,
una sola vez, todos sin leer, y el chat de Enrique conserva sus devoluciones intactas. CUANDO se
cierra la 5 y se repite guardar y retomar ENTONCES el guardado no contiene mensajes del guion de
Yasmín y la jornada 6 abre con las mismas 26 identidades, sin duplicar ninguna.

### AC-SAV-036 — El camino sorteado sobrevive al guardado *(verifica BR-SAV-023, BR-SAV-005, BR-SAV-006)*

DADO la jornada 4 cerrada sin ninguna pista y la jornada 5 abierta, con un camino sorteado entre
las hipótesis de la 4, CUANDO se cierra la 5, se guarda, se lee el archivo y se retoma ENTONCES el
guardado devuelve ese sorteo con la misma jornada y la misma identidad, y la jornada 6 abre con las
pistas activas del camino que la partida tenía antes de guardar. DADO un guardado de la jornada 5 sin
el campo, o con un número en él, ENTONCES se retoma sin ningún sorteo, sin fallar, y la jornada, el
legajo y las cuentas son los guardados. DADO el campo con un sorteo de una identidad que ninguna
hipótesis de la jornada anterior respalda y otro válido ENTONCES sólo el válido se conserva. DADO un
despido o un contrato cumplido ENTONCES no queda guardado ni sorteos.

### AC-SAV-037 — Esc cierra la pantalla de logros y deja el menú de donde vino *(verifica BR-SAV-016)*

DADO el menú de pausa CUANDO se elige «logros» y se aprieta Esc ENTONCES la pantalla de logros se
cierra, el menú de pausa sigue en pantalla y la jornada sigue pausada; el Esc siguiente reanuda.
DADO el menú de inicio CUANDO se elige «logros» y se aprieta Esc ENTONCES la pantalla se cierra y
queda el menú de inicio.

### AC-SAV-046 — START pausa y CÍRCULO vuelve atrás *(verifica BR-SAV-024, BR-SAV-016)*

DADO la jornada en curso, sin ninguna interfaz abierta, CUANDO se aprieta START ENTONCES el juego
queda en pausa; CUANDO se aprieta otro START ENTONCES se reanuda. DADO la computadora abierta
CUANDO se aprieta START ENTONCES se cierra sin pausa; CUANDO se aprieta otro START ENTONCES el
juego queda en pausa. DADO el juego en pausa CUANDO se aprieta CÍRCULO ENTONCES se reanuda. DADO
Configuraciones abierta desde la pausa CUANDO se aprieta CÍRCULO ENTONCES se cierra, el menú de
pausa está en pantalla y el juego sigue en pausa. DADO la pantalla de controles CUANDO se aprieta
CÍRCULO ENTONCES vuelve a Configuraciones. DADO la computadora abierta CUANDO se aprieta CÍRCULO
ENTONCES se cierra sin pausa. DADO ninguna interfaz abierta CUANDO se aprieta CÍRCULO ENTONCES el
juego no queda en pausa. DADO el celular reasignado a otro botón y Configuraciones abierta CUANDO
se aprieta CÍRCULO ENTONCES se cierra.

### AC-SAV-053 — La opción de sesión sólo está en la web *(verifica BR-SAV-025)*

DADO el juego fuera de la web ENTONCES el menú muestra las cinco opciones y ninguna de sesión.
DADO el juego en la web ENTONCES el menú muestra continuar, nuevo juego, logros, la opción de
sesión y configuraciones, en ese orden. DADO que no hay sesión iniciada ENTONCES la opción dice
«Iniciar Sesión». DADA una sesión iniciada ENTONCES dice «Cerrar Sesión». La opción está
disponible con y sin guardado.

### AC-SAV-054 — Elegir la sesión no traba el menú *(verifica BR-SAV-025)*

DADO el juego en la web CUANDO se elige la opción de sesión dos veces seguidas ENTONCES cada
elección emite un pedido de sesión, ninguna emite un pedido de nuevo juego, de continuar ni de
salir, y el menú sigue aceptando un pedido de nuevo juego después.

### AC-SAV-055 — El botón táctil pausa y el menú reanuda *(verifica BR-SAV-026, BR-SAV-016)*

DADO modo táctil y la jornada corriendo CUANDO se toca el botón de pausa ENTONCES el árbol queda en
pausa, se ve el menú y no hay botón. CUANDO se toca «Reanudar» en el menú ENTONCES la jornada se
reanuda. DADO la pantalla de final ENTONCES no hay botón.

### AC-SAV-060 — El menú de inicio, la pausa y la carga en apaisado táctil *(verifica BR-SAV-027)*

DADO el modo táctil en 863×308, 844×390 y en 1180×820 CUANDO se abre el menú de inicio o el menú
de pausa ENTONCES cada botón mide al menos 44×44 puntos, cada texto al menos 16, los botones del
menú de inicio quedan dentro del marco con aire entre sí y respecto de las barras del marco, y nada
queda fuera del área segura. DADO el modo táctil en 844×390, 1180×820 y 1920×1080 CUANDO se abre la
pantalla de carga ENTONCES usa el mismo diseño de escritorio que sin modo táctil en esa resolución,
sin marca visible y con sus adornos, su barra y sus textos enteros dentro del área segura sin
solaparse. DADO el menú con más botones de los que entran en el alto CUANDO se arrastra el dedo
hacia arriba ENTONCES el menú se desplaza y los botones principales no se mueven del pie. DADO el
menú de pausa abierto CUANDO el modo de entrada pasa a Teclado y mouse ENTONCES sigue abierto con el
diseño de escritorio.

## No objetivos

- Esta capacidad NO decide **qué** guarda cada sistema: define el sobre. El inventario entra
  como campo cuando su dueño lo declare.
- Esta capacidad NO reconstruye fechas ausentes del legado ni guarda los guiones o sus
  marcas de lectura; acepta las listas antiguas según BR-SAV-020.
- Esta capacidad NO ofrece ranuras ni autoguardado. La copia en la nube es de
  [`cloud-save`](../cloud-save/cloud-save.md).
- Esta capacidad NO avisa en pantalla que la escritura falló.
- Esta capacidad NO guarda los logros, los finales alcanzados ni las pistas descubiertas: viven
  aparte, en [`achievements`](../achievements/achievements.md), y borrar el guardado no los toca.
- Esta capacidad NO guarda las preferencias del jugador: viven aparte, en
  [`settings`](../settings/settings.md), y borrar el guardado no las toca.

## Contratos

- **Entrada:** el estado de la partida al cerrar, y si hay guardado, al arrancar.
- **Salida:** la acción a ejecutar, el diccionario saneado, si hay guardado, y qué pedido produce
  cada opción del menú.
- **Falla:** sin archivo y con archivo corrupto contestan vacío; una versión futura no se carga;
  una escritura fallida no interrumpe.

## Señales

- Nuevo juego, continuar y salir. Cada una se emite **exactamente una vez** por la opción que la
  produce.
- Pausado, reanudado y volver al menú pedido. Cada una se emite una sola vez por acción.

## Dependencias

- [`employment-record`](../employment-record/employment-record.md) (consume): la jornada, el
  legajo y el final; las cuentas de la devolución y las devoluciones recibidas con identidad, jornada y orden; las
  instrucciones de cada jornada de introducción.
- [`shift-cycle`](../shift-cycle/shift-cycle.md) (alimenta): la jornada que anuncia la entrada
  al empezar o continuar, después de las instrucciones de la jornada guardada si las tiene.
- [`investigation`](../investigation/investigation.md) (alimenta): devoluciones restauradas
  con identidad, jornada y orden cuando existen, sin inventar metadatos del legado.
- [`investigation`](../investigation/investigation.md) (consume y alimenta): expediente, notas,
  reflexión pendiente y elección, que se escriben en cada paso aceptado del cierre.
- [`settings`](../settings/settings.md) (alimenta): los dos menús abren Configuraciones, y Esc
  la cierra.
- [`achievements`](../achievements/achievements.md) (alimenta): los dos menús abren la pantalla de
  logros, y Esc la cierra.
- [`cloud-save`](../cloud-save/cloud-save.md) (alimenta y consume): el menú de la web abre la
  cuenta (BR-SAV-025), y la partida guardada es lo que sube y baja.
- [`store-stock`](../store-stock/store-stock.md) (consume y alimenta): la pose de cada caja al
  cierre, y la que la apertura de la jornada siguiente le pide al retomar (BR-STK-051).

## Preguntas abiertas

- **OQ-SAV-001 — ¿Qué más cruza la jornada además del legajo?**
  - Por qué sigue abierta: el inventario y los objetos movidos, salvo las cajas del depósito
    (BR-SAV-022), no declararon si su estado cruza.
  - Decide: el dueño del repo.
  - Bloquea: nada. Agrega campos a `BR-SAV-005`.
