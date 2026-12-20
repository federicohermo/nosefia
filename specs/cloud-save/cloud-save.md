---
schema_version: 1
capability_id: CAP-CLD
status: draft
owner: por definir
provenance: ficha «Cuenta y guardado en la nube» de «Features y sistemas»; decisiones de #953, #1012 y #1023
---

# Capacidad: cuenta y guardado en la nube

## Propósito

Que el jugador de la web no pierda su progreso si el navegador borra sus datos, y que pueda
seguir en otro dispositivo. Lo único que tiene que hacer bien es **no pisar nunca una partida ni
perder un logro**, y que la nube **nunca interrumpa** la jornada.

## Lenguaje de la capacidad

| Término | Significado acá | Evitar |
|---|---|---|
| **Cuenta** | la identidad opcional del jugador, un email. Sólo existe en la web | usuario, perfil |
| **Sesión** | la cuenta con el ingreso hecho en esta pestaña del navegador | login, token |
| **Código** | el número de un solo uso que llega al email y entra a la cuenta | contraseña, PIN |
| **Nube** | la copia remota de la partida y los logros de una cuenta | servidor, backend |
| **Fila** | lo que la nube guarda de una cuenta: la partida y los logros | registro, documento |
| **Pendiente** | la marca de que lo local cambió y la nube todavía no lo sabe | sucio, desincronizado |
| **Sincronizar** | subir, bajar o borrar para que los dos lados digan lo mismo | replicar |
| **Conflicto** | los dos lados tienen partidas distintas al iniciar sesión | colisión |

## Comportamiento normativo

### BR-CLD-001 — La cuenta es opcional y sólo de la web

El sistema DEBE ofrecer la cuenta sólo en la versión web. SI no hay sesión iniciada, ENTONCES el
sistema NO DEBE hacer ningún pedido a la nube al guardar, borrar ni cargar, y el juego DEBE
comportarse igual que sin esta capacidad.

### BR-CLD-002 — Se entra con el email y un código de un solo uso

El sistema DEBE iniciar sesión con el email del jugador y un código de un solo uso que le llega
por email. NO DEBE haber contraseña. El campo del código DEBE aceptar al menos ocho dígitos. La pantalla de cuenta DEBE dejar pedir el
código otra vez.

### BR-CLD-003 — Un código equivocado o vencido deja sin sesión

SI el código es equivocado o está vencido, ENTONCES el sistema DEBE dejar al jugador sin sesión,
mostrar un mensaje en la pantalla de cuenta y NO DEBE tocar lo local.

### BR-CLD-004 — La sesión vive hasta cerrar la pestaña o 24 horas sin actividad

La sesión DEBE sobrevivir a recargar la página y a pasar del menú al almacén y volver. La sesión
NO DEBE sobrevivir a cerrar la pestaña ni el navegador: una pestaña nueva DEBE arrancar sin
sesión. Una pestaña duplicada arranca con la sesión de la original, porque el navegador le copia
el almacenamiento de la pestaña.

Además de perderse al cerrar la pestaña o el navegador, la sesión DEBE vencer tras 24 horas
(`86400` segundos) sin actividad según el reloj del dispositivo, aunque la pestaña siga abierta.
Al vencer, el jugador DEBE quedar sin sesión junto con las marcas de cambios pendientes y de
decisión sin resolver, y la partida, los logros y las preferencias locales NO DEBEN cambiar. SI
al volver a iniciar sesión la nube y el dispositivo difieren, ENTONCES decide BR-CLD-005.

Se considera actividad iniciar sesión, sincronizar, empezar o continuar una partida, guardar una
jornada, ganar un logro o realizar un gesto de entrada en el juego. Los gestos de entrada
continuos DEBEN registrar actividad con un intervalo mínimo de 60 segundos entre escrituras. SI
una sesión guardada no tiene registrada su última actividad (por ejemplo de una versión previa
antes de recargar), ENTONCES el sistema DEBE inicializarla con el instante actual al primer uso
mientras la nube esté activa. SI el reloj del dispositivo se atrasa respecto de la última
actividad registrada, ENTONCES la diferencia negativa NO DEBE vencer la sesión. SI la nube está
desactivada (BR-CLD-001, BR-CLD-017), ENTONCES el sistema NO DEBE leer ni escribir la marca de
última actividad.

SI la sesión vence mientras una jornada está en curso o en pausa, ENTONCES el sistema DEBE
cerrarla sin interrumpir la jornada ni el cierre (BR-CLD-012): lo local se guarda igual y no sube
a la nube. SI vence con el menú abierto sin recargar, ENTONCES al recuperar el foco de la ventana
el sistema DEBE limpiar la sesión, avisar que se cerró y volver a mostrar la opción para iniciar
sesión sin hacer pedidos a la nube.

El acceso, la renovación y las marcas de la sesión DEBEN vivir en el almacenamiento de la
pestaña, no en el permanente. SI el navegador bloquea el almacenamiento de la pestaña, ENTONCES
el jugador DEBE quedar sin sesión y lo local NO DEBE cambiar. SI una versión anterior dejó una
sesión en el almacenamiento permanente, ENTONCES el sistema NO DEBE iniciar sesión con ella y
DEBE borrarla al primer ingreso, sin tocar lo local.

SI la sesión venció, ENTONCES el sistema DEBE renovarla sin intervención del jugador. SI la nube
rechaza la renovación, ENTONCES el jugador DEBE quedar sin sesión y lo local NO DEBE cambiar. SI
la renovación no llega o la nube contesta con un error propio, ENTONCES la sesión DEBE seguir y
el pedido cuenta como falla (BR-CLD-012).

### BR-CLD-005 — Qué se hace al iniciar sesión

CUANDO el jugador inicia sesión, el sistema DEBE decidir por el estado de los dos lados. Lo
local tiene dos estados: hay partida o no. La nube tiene **tres**: sin fila, fila sin partida y
fila con partida.

| Partida local | Estado de la nube | Acción |
|---|---|---|
| no | sin fila | nada |
| no | fila sin partida | nada |
| no | fila con partida | bajar |
| sí | sin fila | subir |
| sí | fila sin partida | subir |
| sí | fila con partida igual a la local | nada |
| sí | fila con partida distinta de la local | preguntar |

Qué partidas son iguales lo dice BR-CLD-006.

SI la nube no contesta bien al iniciar sesión, ENTONCES el sistema NO DEBE cambiar nada y DEBE
repetir esta decisión al recargar la página, mientras la pestaña siga abierta. SI la pestaña se
cierra antes de resolverla, ENTONCES la marca se pierde con la sesión, y al iniciar sesión de
nuevo decide otra vez esta regla.

### BR-CLD-006 — El conflicto se pregunta una vez y no pisa nada

SI al iniciar sesión el dispositivo y la nube tienen la misma partida, ENTONCES el sistema NO
DEBE preguntar cuál conservar y NO DEBE subir ni bajar la partida. Dos partidas son la misma
cuando coinciden todos los campos que guarda la partida, sin mirar cuándo se escribió cada una.

SI al iniciar sesión los dos lados tienen partidas distintas, ENTONCES el sistema DEBE preguntar
una sola vez cuál conservar, mostrando la jornada de cada una. La elegida DEBE quedar en los dos
lados. MIENTRAS el jugador no haya elegido, el sistema NO DEBE pisar ninguna de las dos. SI el
jugador recarga la página antes de elegir, ENTONCES la pregunta DEBE volver a aparecer. SI cierra
la pestaña antes de elegir, ENTONCES la marca se pierde con la sesión, y al iniciar sesión de
nuevo decide BR-CLD-005.

### BR-CLD-007 — Los logros se unen

CUANDO el jugador inicia sesión, el sistema DEBE unir los logros, las pistas y los finales del
dispositivo con los de la nube, y DEBE dejar la unión en los dos lados. NO DEBE perderse ningún
logro, pista ni final. Unir un conjunto consigo mismo DEBE dejarlo igual. Esto vale también
cuando las dos partidas son la misma y cuando no hay partida en ningún lado. Se repite CUANDO el
juego abre con sesión iniciada, por ejemplo al recargar la página o al volver al menú.

### BR-CLD-008 — Con sesión, lo que se escribe también sube

MIENTRAS haya sesión, el sistema DEBE subir la partida a la nube cada vez que el cierre de una
jornada guarda, y DEBE subir los logros cada vez que se gana un logro, una pista o un final nuevo.
Dos subidas seguidas de lo mismo DEBEN dejar la nube igual que con una.

### BR-CLD-009 — Con sesión, lo que se borra también se borra

MIENTRAS haya sesión, el sistema DEBE borrar la partida de la nube cada vez que se borra la
partida local: al terminar la partida con un final, con un despido y con «Nuevo juego». Los
logros NO DEBEN borrarse.

### BR-CLD-010 — Qué se hace al abrir el juego con sesión

CUANDO el juego abre con sesión iniciada —por ejemplo al recargar la página o al volver al
menú—, el sistema DEBE decidir por si hay cambios pendientes y por el estado de los dos lados.

| Pendiente | Partida local | Estado de la nube | Acción |
|---|---|---|---|
| sí | sí | cualquiera | subir |
| sí | no | fila con partida | borrar la nube |
| sí | no | sin fila o fila sin partida | nada |
| no | sí | sin fila | subir |
| no | sí | fila sin partida | borrar lo local |
| no | sí | fila con partida | bajar |
| no | no | fila con partida | bajar |
| no | no | sin fila o fila sin partida | nada |

«Pendiente», en esta tabla, es el de la partida. Los logros pendientes se unen aparte
(BR-CLD-007) y no deciden qué partida vale.

«Fila sin partida» con partida local y sin pendientes es que la partida terminó en otro
dispositivo: se borra la local y no se vuelve a subir.

### BR-CLD-011 — Una bajada que no se puede leer no destruye nada

SI la partida de la nube es de una versión más nueva que la que el juego entiende, ENTONCES el
sistema NO DEBE cargarla ni borrarla. SI es ilegible, ENTONCES DEBE contar como una bajada
fallida. En los dos casos la partida local NO DEBE cambiar ni borrarse.

### BR-CLD-012 — La nube que falla no interrumpe

SI una subida o un borrado falla, ENTONCES el sistema DEBE dejar los cambios marcados como
pendientes y NO DEBE interrumpir la jornada ni el cierre. Una respuesta de error, un tiempo
agotado y una respuesta ilegible DEBEN dar el mismo resultado: falló. El guardado local DEBE
escribirse igual. La marca de pendiente DEBE sobrevivir a recargar la página a mitad de una
subida. Al cerrar la pestaña, la marca se pierde con la sesión: el guardado local ya está escrito,
y al iniciar sesión de nuevo decide BR-CLD-005. Subir los logros NO DEBE limpiar lo pendiente de
la partida.

### BR-CLD-013 — Los cambios pendientes se avisan

MIENTRAS haya cambios pendientes, el menú de inicio DEBE mostrar un aviso. CUANDO la subida
siguiente termina bien, el sistema DEBE limpiar la marca y el aviso.

### BR-CLD-014 — Cerrar sesión no borra nada

CUANDO el jugador cierra sesión, el sistema DEBE dejar la partida y los logros en el dispositivo
y NO DEBE borrar nada de la nube. La marca de pendiente DEBE limpiarse: sin sesión no hay a qué
subir, y al volver a iniciar sesión decide BR-CLD-005.

### BR-CLD-015 — Borrar la cuenta borra la nube, no lo local

CUANDO el jugador borra la cuenta, el sistema DEBE borrar de la nube el email, la partida y los
logros, DEBE dejar intactos la partida y los logros del dispositivo y DEBE dejar al jugador sin
sesión. Con cambios pendientes la cuenta DEBE borrarse igual y la marca DEBE limpiarse.

### BR-CLD-016 — Cada jugador ve sólo su fila

Un jugador con sesión NO DEBE poder leer ni escribir la fila de otro jugador. Ninguna clave con
poder de administrador DEBE viajar en el juego ni en su export.

### BR-CLD-017 — El arranque de prueba no sincroniza

SI el juego arranca por la URL de prueba de una jornada, ENTONCES, con o sin sesión iniciada, el
sistema NO DEBE subir ni bajar nada.

### BR-CLD-018 — Las preferencias no viajan

El sistema NO DEBE subir a la nube las preferencias del jugador.

### BR-CLD-019 — La pantalla de cuenta

La pantalla de cuenta DEBE seguir el estilo de la pantalla de logros. SI no hay sesión, ENTONCES
DEBE pedir el email y, después, el código. SI hay sesión, ENTONCES DEBE mostrar el email de la
cuenta y dos botones: «Cerrar sesión» y «Borrar cuenta».

### BR-CLD-020 — El teclado del sistema no tapa el campo

MIENTRAS la pantalla de cuenta pide el email o el código, en vertical o en modo táctil, el campo y
el botón principal DEBEN quedar enteros en la mitad de arriba de la pantalla, que es la que el
teclado del sistema no tapa. En un teléfono de 390×844 puntos, cada paso de la pantalla DEBE entrar
entero, el campo y cada botón DEBEN medir al menos 44×44 puntos, y el texto al menos 16 puntos.
Nada DEBE quedar fuera del área segura del teléfono. CUANDO la pantalla gira, el
campo DEBE conservar su texto y el foco.

## Criterios de aceptación

### AC-CLD-001 — Sin sesión, ningún pedido *(verifica BR-CLD-001)*

DADO que no hay sesión CUANDO se cierra una jornada que guarda, se gana un logro, se borra la
partida por un final y se carga el juego ENTONCES el transporte recibe 0 pedidos.

### AC-CLD-002 — Fuera de la web no hay cuenta *(verifica BR-CLD-001)*

DADO el juego fuera de la web ENTONCES la cuenta no está disponible y no se hace ningún pedido a
la nube.

### AC-CLD-003 — Email y código, sin contraseña *(verifica BR-CLD-002)*

DADO un email CUANDO se pide el código ENTONCES el pedido lleva el email y ningún campo de
contraseña. CUANDO se pide otra vez ENTONCES se hace un segundo pedido de código. CUANDO el
jugador escribe el código correcto ENTONCES hay sesión y se emite que se inició.

### AC-CLD-004 — Un código equivocado o vencido *(verifica BR-CLD-003)*

DADO el pedido de un código CUANDO el jugador escribe uno equivocado ENTONCES no hay sesión, la
pantalla muestra un mensaje y la partida local queda igual. DADO un código vencido ENTONCES el
resultado es el mismo.

### AC-CLD-005 — La sesión vive hasta cerrar la pestaña y se renueva *(verifica BR-CLD-004)*

DADA una sesión iniciada CUANDO se recarga la página ENTONCES sigue iniciada. DADA una sesión
iniciada CUANDO se cierra la pestaña o el navegador y se vuelve a entrar ENTONCES no hay sesión,
la pantalla de cuenta pide el email, y la partida, los logros y las preferencias locales quedan
iguales. DADA una sesión que una versión anterior dejó en el almacenamiento permanente CUANDO se
entra al juego ENTONCES no hay sesión, esa sesión se borra y lo local queda igual. DADO un
navegador que bloquea el almacenamiento de la pestaña CUANDO el jugador inicia sesión ENTONCES no
hay sesión y lo local queda igual. DADA una sesión vencida cuya renovación sale bien ENTONCES
sigue iniciada. DADA una sesión vencida cuya renovación la nube rechaza ENTONCES no hay sesión y
la partida y los logros locales quedan iguales. DADA una sesión vencida cuya renovación no llega
ENTONCES sigue iniciada.

### AC-CLD-006 — Al iniciar sesión, las siete combinaciones *(verifica BR-CLD-005)*

DADA cada fila de la tabla de BR-CLD-005 CUANDO el jugador inicia sesión ENTONCES la acción es la
de la fila: nada, nada, bajar, subir, subir, nada y preguntar.

### AC-CLD-007 — Sólo el dispositivo tiene partida *(verifica BR-CLD-005)*

DADO una partida local en la jornada 3 y una nube sin fila CUANDO se inicia sesión ENTONCES la
nube queda con esa partida y la local no cambia. El resultado es el mismo con una fila sin
partida.

### AC-CLD-008 — Sólo la nube tiene partida *(verifica BR-CLD-005)*

DADO una partida en la nube en la jornada 4 y ninguna local CUANDO se inicia sesión ENTONCES la
partida local queda en la jornada 4 y «Continuar» está disponible.

### AC-CLD-009 — Distintas se preguntan una vez, iguales no *(verifica BR-CLD-006, BR-CLD-007)*

DADO una partida local en la jornada 2 y una de la nube en la jornada 5 CUANDO se inicia sesión
ENTONCES se pregunta una sola vez, la pregunta muestra la jornada 2 y la jornada 5, y ninguna de
las dos partidas cambia hasta que el jugador elige. El resultado es el mismo con dos partidas en
la misma jornada que difieren en otro campo guardado. CUANDO elige la local ENTONCES los dos lados
quedan en la jornada 2. CUANDO elige la de la nube ENTONCES los dos lados quedan en la jornada 5.

DADO una partida local y una de la nube con todos los campos guardados iguales, escritas en
momentos distintos, CUANDO se inicia sesión ENTONCES no se pregunta, no se sube ni se baja la
partida, y los logros se unen igual.

### AC-CLD-010 — La pregunta sin respuesta vuelve *(verifica BR-CLD-006)*

DADO el conflicto sin responder CUANDO se recarga la página ENTONCES la pregunta vuelve a
aparecer y las dos partidas siguen como estaban. CUANDO se cierra la pestaña sin responder
ENTONCES la marca se pierde con la sesión, y al iniciar sesión de nuevo decide BR-CLD-005.

### AC-CLD-011 — Los logros se unen *(verifica BR-CLD-007)*

DADO un dispositivo con un logro A, una pista P1 y el final F1, y una nube con un logro B, una
pista P2 y el final F2 CUANDO se inicia sesión ENTONCES los dos lados tienen A y B, P1 y P2, F1
y F2. Unir un conjunto consigo mismo lo deja igual, y unir con un conjunto vacío lo deja igual.

### AC-CLD-012 — Los logros se unen sin partida *(verifica BR-CLD-007, BR-CLD-005)*

DADO que no hay partida en ningún lado CUANDO se inicia sesión ENTONCES no se sube ni se baja
ninguna partida y los logros quedan unidos en los dos lados.

### AC-CLD-013 — El cierre de jornada sube *(verifica BR-CLD-008)*

DADO una sesión sin pendientes CUANDO se cierra una jornada que guarda ENTONCES se hace 1
subida con la partida recién guardada.

### AC-CLD-014 — Un logro, una pista o un final nuevo suben *(verifica BR-CLD-008)*

DADO una sesión CUANDO se gana un logro nuevo, se descubre una pista nueva o se alcanza un final
nuevo ENTONCES cada uno hace 1 subida de los logros. CUANDO se repite uno ya ganado ENTONCES no
se hace ninguna.

### AC-CLD-015 — Dos subidas seguidas dejan lo mismo *(verifica BR-CLD-008)*

DADO la misma partida subida dos veces seguidas ENTONCES la nube queda igual que con una.

### AC-CLD-016 — Todo borrado local borra la nube *(verifica BR-CLD-009)*

DADO una sesión con partida en la nube CUANDO termina la partida con un final, o con un
despido, o se elige «Nuevo juego» ENTONCES en cada caso se hace 1 borrado de la partida de la
nube y los logros de la nube no cambian.

### AC-CLD-017 — Abrir con sesión, las ocho combinaciones *(verifica BR-CLD-010)*

DADA cada fila de la tabla de BR-CLD-010 CUANDO el juego abre con sesión ENTONCES la acción es la
de la fila: subir, borrar la nube, nada, subir, borrar lo local, bajar, bajar y nada.

### AC-CLD-018 — Abrir con una partida que terminó en otro dispositivo *(verifica BR-CLD-010)*

DADO una partida local, una fila sin partida y ningún pendiente CUANDO el juego abre con sesión
ENTONCES la partida local se borra y no se hace ninguna subida.

### AC-CLD-019 — Una versión más nueva o una bajada ilegible *(verifica BR-CLD-011)*

DADO una partida local y una partida en la nube de una versión más nueva CUANDO se baja ENTONCES
ninguna de las dos se carga ni se borra. DADA una partida en la nube ilegible ENTONCES cuenta
como una bajada fallida y la partida local queda igual.

### AC-CLD-020 — Una subida que falla deja pendiente *(verifica BR-CLD-012)*

DADO un transporte que responde error CUANDO se cierra una jornada ENTONCES el guardado local
se escribe, la jornada cierra, se emite que la sincronización falló y los cambios quedan
pendientes. El resultado es el mismo con un tiempo agotado y con una respuesta ilegible.

### AC-CLD-021 — Un borrado que falla deja pendiente *(verifica BR-CLD-012, BR-CLD-009)*

DADO un transporte que falla CUANDO se elige «Nuevo juego» ENTONCES la partida local se borra,
el juego sigue y el borrado queda pendiente.

### AC-CLD-022 — La marca de pendiente sobrevive a recargar *(verifica BR-CLD-012)*

DADO cambios pendientes CUANDO se recarga la página a mitad de una subida ENTONCES la marca sigue
ahí al volver. CUANDO se cierra la pestaña a mitad de una subida ENTONCES la marca se pierde con
la sesión, el guardado local sigue escrito, y al iniciar sesión de nuevo decide BR-CLD-005.

### AC-CLD-023 — Con pendientes, se sube el dispositivo y se avisa *(verifica BR-CLD-013, BR-CLD-010)*

DADO cambios pendientes ENTONCES el menú de inicio muestra el aviso. CUANDO el juego abre con
sesión ENTONCES sube el estado del dispositivo y no baja el de la nube. CUANDO la subida termina
bien ENTONCES la marca y el aviso desaparecen. SI no hay pendientes ENTONCES el aviso no se muestra.

### AC-CLD-024 — Cerrar sesión *(verifica BR-CLD-014)*

DADO una sesión con partida y logros locales y en la nube CUANDO el jugador cierra sesión
ENTONCES no hay sesión, la partida y los logros locales quedan iguales, y se hacen 0 borrados en
la nube. La marca de pendiente queda limpia.

### AC-CLD-025 — Borrar la cuenta *(verifica BR-CLD-015)*

DADO una sesión con partida y logros locales y en la nube CUANDO el jugador borra la cuenta
ENTONCES la nube queda sin el email, sin la partida y sin los logros, la partida y los logros
locales quedan iguales y no hay sesión. DADO cambios pendientes ENTONCES la cuenta se borra igual
y la marca queda limpia.

### AC-CLD-026 — Cada jugador ve sólo su fila *(verifica BR-CLD-016)*

DADAS dos cuentas contra el proyecto real CUANDO la cuenta A lee y escribe la fila de la cuenta B
ENTONCES no lee nada y no escribe nada, y la cuenta B conserva su fila. La cuenta A lee y escribe
la suya. El resultado se escribe en el PR.

### AC-CLD-027 — Ninguna clave de administrador viaja *(verifica BR-CLD-016)*

DADO el repo y la configuración del export ENTONCES ninguna clave con poder de administrador
aparece en ellos.

### AC-CLD-028 — El arranque de prueba no sincroniza *(verifica BR-CLD-017)*

DADO una sesión iniciada CUANDO el juego arranca por la URL de prueba de una jornada ENTONCES el
transporte recibe 0 pedidos.

### AC-CLD-029 — Las preferencias no suben *(verifica BR-CLD-018)*

DADAS preferencias distintas de las de fábrica CUANDO se sincroniza ENTONCES ningún pedido las
lleva.

### AC-CLD-030 — La pantalla de cuenta *(verifica BR-CLD-019)*

DADO que no hay sesión ENTONCES la pantalla pide un email y no muestra «Cerrar sesión» ni
«Borrar cuenta». DADA una sesión ENTONCES muestra el email de la cuenta y los botones «Cerrar
sesión» y «Borrar cuenta».

### AC-CLD-031 — La nube que no contesta al iniciar sesión *(verifica BR-CLD-005)*

DADA una partida local y una nube que responde error CUANDO se inicia sesión ENTONCES la partida y
los logros locales quedan iguales, no se sube nada y se emite que la sincronización falló. CUANDO se
recarga la página con la nube sana ENTONCES se decide como al iniciar sesión. CUANDO se cierra la
pestaña antes ENTONCES la marca se pierde con la sesión, y al iniciar sesión de nuevo decide
BR-CLD-005.

### AC-CLD-032 — El campo queda sobre el teclado *(verifica BR-CLD-020)*

DADO la pantalla de cuenta en 390×844, o en 844×390 en modo táctil, pidiendo el email o el código
ENTONCES el campo y el botón principal quedan en la mitad de arriba. DADO 390×844 ENTONCES en cada
paso —email, código, cuenta, borrado, conflicto y nube desactivada— nada se sale de la pantalla y
el campo y cada botón miden al menos 44×44 puntos. El texto mide al menos 16 puntos y nada queda
fuera del área segura. DADO un texto a medio escribir CUANDO la
pantalla gira ENTONCES el campo lo conserva y sigue elegido.

### AC-CLD-033 — La sesión vence tras 24 horas sin actividad *(verifica BR-CLD-004, BR-CLD-005)*

DADA una sesión iniciada con cambios pendientes y una decisión sin resolver CUANDO pasan `86400`
segundos sin actividad y se recarga la página, se vuelve al menú o se intenta sincronizar ENTONCES
no hay sesión, las marcas de pendientes y de decisión sin resolver quedan limpias, el transporte
recibe 0 pedidos, la pantalla de cuenta pide el email, y la partida, los logros y las preferencias
locales quedan iguales. CUANDO el jugador vuelve a iniciar sesión con partidas distintas en los dos
lados ENTONCES decide BR-CLD-005.

DADA una sesión iniciada CUANDO pasan `86399` segundos sin actividad ENTONCES la sesión sigue
iniciada.

### AC-CLD-034 — La actividad reinicia el reloj de inactividad *(verifica BR-CLD-004, BR-CLD-012)*

DADA una sesión iniciada CUANDO el jugador registra actividad a las 20 horas (`72000` segundos) de
inactividad —iniciar sesión, sincronizar, empezar o continuar una partida, guardar una jornada,
ganar un logro o realizar un gesto de entrada en el juego— ENTONCES el reloj se reinicia y la
sesión sigue iniciada tras otras 20 horas (`72000` segundos), y vence al cumplirse `86400` segundos
desde esa última actividad.

DADOS gestos de entrada continuos en menos de 60 segundos ENTONCES el almacenamiento de la pestaña
no se escribe más de una vez en ese intervalo.

DADA una sesión ya vencida tras `86400` segundos en pausa CUANDO llega actividad tardía o se guarda
una jornada ENTONCES la sesión no se reactiva: queda cerrada sin interrumpir la jornada ni el
cierre, lo local se guarda igual y el transporte recibe 0 pedidos.

### AC-CLD-035 — Vencimiento con el menú abierto al recuperar el foco *(verifica BR-CLD-004)*

DADA una sesión iniciada con el menú abierto sin recargar CUANDO pasan `86400` segundos sin
actividad y la ventana recupera el foco ENTONCES el menú limpia la sesión, emite que la sesión se
cerró, cambia el botón a «INICIAR SESIÓN», el transporte recibe 0 pedidos y lo local queda igual.

### AC-CLD-036 — Última actividad ausente, reloj atrasado y nube desactivada *(verifica BR-CLD-004, BR-CLD-017)*

DADA una sesión guardada sin última actividad (`0`) CUANDO se consulta con la nube activa ENTONCES
se inicializa con el instante actual y la sesión sigue iniciada.

DADA una sesión cuya última actividad es posterior al reloj actual del dispositivo CUANDO se
consulta o se revisa el vencimiento ENTONCES la diferencia negativa no vence la sesión ni rompe el
saneo.

DADO el arranque de prueba o fuera de la web (nube desactivada) CUANDO se consulta la sesión, se
registra actividad o se revisa el vencimiento ENTONCES no se lee ni se escribe la marca de última
actividad y el transporte recibe 0 pedidos.

## No objetivos

- Esta capacidad NO monta un servicio de correo propio: usa el que trae la nube.
- Esta capacidad NO sube las preferencias ni ofrece perfiles, ranuras o varias partidas por cuenta.
- Esta capacidad NO ofrece cuenta fuera de la web.
- Esta capacidad NO decide qué contiene la partida ni qué es un logro: los consume.
- Esta capacidad NO resuelve el conflicto por antigüedad ni por jornada: pregunta al jugador.

## Contratos

- **Entrada:** el email y el código del jugador, el estado local de la partida y los logros, y el
  estado de la nube.
- **Salida:** la acción a ejecutar al iniciar sesión y al abrir el juego, la unión de logros, y la
  señal de lo que pasó.
- **Falla:** una respuesta de error, un tiempo agotado y una respuesta ilegible dan el mismo
  resultado: falló, y queda pendiente. Una bajada que falla no cambia lo local.

## Señales

- Código enviado, sesión iniciada, sesión rechazada, sesión cerrada, cuenta borrada, conflicto
  planteado, sincronizado y sincronización fallida. Cada una se emite una sola vez por suceso, en
  pasado.

## Dependencias

- [`save-and-resume`](../save-and-resume/save-and-resume.md) (consume y alimenta): la partida
  guardada que sube y baja, y el botón de sesión del menú de inicio (BR-SAV-025).
- [`achievements`](../achievements/achievements.md) (consume y alimenta): los logros, las pistas y
  los finales que se suben, y la unión que vuelve.
- [`employment-record`](../employment-record/employment-record.md) (consume): el cierre de
  jornada y el final que disparan subir y borrar.

## Preguntas abiertas

(Ninguna.)
