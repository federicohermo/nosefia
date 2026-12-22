---
schema_version: 1
capability_id: CAP-AMB
status: ratified
owner: por definir
provenance: GDD «Ambiente»; migración de los specs 021, 040
---

# Capacidad: el ambiente del local

## Propósito

Que el juego suene, sin que agregar un sonido toque código. Lo único que tiene que hacer bien es
**no sonar por el canal equivocado**: un bus que no existe no da error, cae al maestro en
silencio y el mezclador deja de servir.

## Lenguaje de la capacidad

| Término | Significado acá | Evitar |
|---|---|---|
| **Evento** | algo que pasa en el juego y puede sonar | trigger, acción |
| **Fila** | la declaración de un evento: qué señal lo dispara, por qué bus sale | entrada, regla |
| **Bus** | uno de los cuatro canales de mezcla del local | pista, canal |
| **Voz** | uno de los reproductores que se reparten los sonidos cortos | slot, player |
| **Sonoridad** | cómo suena una cosa al agarrarla o al dejarla | familia, material, envase |
| **Evento de objeto** | agarrar un objeto, que un objeto soltado toque algo, colocar un producto o devolver una unidad a su caja | — |
| **Golpe** | un contacto de un objeto soltado que cuenta para sonar | choque, impacto |
| **Gesto con el balde** | llenarlo, teñir su agua con un jabón, vaciarlo o mojar la mopa en él | — |

## Comportamiento normativo

### BR-AMB-001 — Los eventos se declaran en un solo lugar

El sistema DEBE tener **una lista cerrada de eventos que pueden sonar**, y agregar un sonido DEBE
ser sumar un evento y su fila. Ningún sistema lleva una lista propia.

### BR-AMB-002 — Lo que se emite por cuadro no suena

El sistema NO DEBE poder enganchar un sonido a una señal que se emite en cada cuadro. Sería pedir
un sonido por cuadro.

### BR-AMB-003 — Cuatro buses, declarados una vez

El sistema DEBE tener **cuatro buses** —ambiente, efectos, interfaz y música— y el mezclador de
la escena DEBE declarar los mismos nombres. Un bus renombrado deja su canal sonando por el
maestro sin que nada avise.

### BR-AMB-004 — Una fila con un bus inventado no suena

SI el bus de una fila no es uno de los cuatro, ENTONCES el sistema DEBE declararla inválida en
vez de dejarla sonar.

### BR-AMB-005 — La tabla cubre todos los eventos

El sistema DEBE tener una fila por cada evento declarado, y DEBE poder decir **cuáles faltan**.
Dos filas del mismo evento darían el número correcto con un evento mudo.

### BR-AMB-006 — El enlace es por nombre de señal

El sistema DEBE enganchar cada fila a su señal **por nombre**, como dato. Una fila cuya señal
todavía no existe queda sin fuente y se declara, en vez de romper.

### BR-AMB-007 — Las voces se reparten por turno

CUANDO suena algo corto, el sistema DEBE usar la voz siguiente y volver al principio al terminar
la vuelta. Son **8 voces**: sin repartir, dos sonidos seguidos se pisarían en la misma voz.

### BR-AMB-008 — Cada bucle tiene su voz

MIENTRAS un sonido va en bucle, el sistema DEBE dejarlo fuera de la ronda y darle una voz propia.
Dos bucles distintos, como la música y el ambiente, DEBEN sonar a la vez sin cortarse. Una ronda
con un bucle adentro se queda sin voces.

### BR-AMB-009 — Una ronda sin voces no divide por cero

SI no hay ninguna voz, ENTONCES el sistema DEBE contestar que no hay y no ocupar ninguna.

### BR-AMB-010 — Un evento de objeto suena según la sonoridad del objeto

CUANDO pasa un evento de objeto, el sistema DEBE usar la fila de ese evento para la sonoridad
del objeto. Agarrar suena el alzar de esa sonoridad; tocar algo, colocar y devolver suenan el
dejar. SI no hay fila para ese par, ENTONCES el sistema DEBE contestar que no hay.

### BR-AMB-011 — La tabla cubre cada sonoridad de cada evento de objeto

El sistema DEBE tener una fila por cada par de evento de objeto y sonoridad, y DEBE poder decir
**qué pares faltan**. Los demás eventos tienen una sola fila.

### BR-AMB-012 — Una sonoridad sin audio no suena

SI la fila de una sonoridad no tiene audio, ENTONCES el sistema NO DEBE sonar, DEBE declarar el
rechazo y NO DEBE usar el audio de otra sonoridad.

### BR-AMB-013 — Lo soltado suena al tocar algo, y cada golpe más bajo

CUANDO un objeto soltado deja de caer contra cualquier cosa, el sistema DEBE contar un golpe. El
primer contacto DEBE contar aunque sea lento: lo que se apoya donde se mira no cae. Después, un
contacto más lento que el umbral de golpe NO DEBE contar ni gastar un golpe. Soltar no suena.
El sistema DEBE sonar sólo los tres primeros golpes, desde que se suelta hasta que se agarra
otra vez:

| Golpe | Volumen | Filtro pasa-altos |
|---|---|---|
| 1.º | 0 dB | ninguno |
| 2.º | −6 dB | un corte |
| 3.º | −12 dB | un corte más alto que el del 2.º |
| 4.º en adelante | no suena | — |

CUANDO el objeto se agarra otra vez, el sistema DEBE volver a contar desde el 1.º.

### BR-AMB-014 — Colocar y devolver suenan una vez

CUANDO un producto se coloca en la góndola, o una unidad vuelve a su caja, el sistema DEBE sonar
el dejar de su sonoridad una vez, a 0 dB y sin filtro. Colocar y devolver NO DEBEN contar golpes.
SI la caja no recibe la unidad, ENTONCES el sistema NO DEBE sonar.

### BR-AMB-015 — La música suena toda la noche

CUANDO se abre una jornada, el sistema DEBE sonar la música en bucle por el bus de música. SI la
música ya suena, ENTONCES NO DEBE empezarla de nuevo. CUANDO se cierra la jornada, el sistema
DEBE cortarla, aunque la computadora esté abierta.

### BR-AMB-016 — Lo que pasa en un lugar suena desde ese lugar

Que un sonido salga del espacio o salga plano DEBE ser un dato de su fila. CUANDO suena una fila
del espacio, el sistema DEBE sonarla desde el objeto que la produjo o, si no hay objeto, desde el
emisor fijo que la fila nombra. El sonido DEBE quedar donde empezó aunque el objeto se mueva o se
borre. SI una fila del espacio no tiene de dónde sonar, ENTONCES el sistema DEBE rechazarla con
un motivo propio, en vez de sonarla plana. La interfaz, el fin del turno, la música y los pasos
suenan planos.

### BR-AMB-017 — El ambiente suena desde sus emisores, con un tope

El ambiente del local DEBE sonar en bucle desde la heladera y desde los tubos del salón, por el
bus de ambiente. MIENTRAS suena, el sistema DEBE sonar sólo los emisores más cercanos al jugador,
hasta el tope de emisores; los demás esperan. Dos emisores a la misma distancia DEBEN quedar en el
mismo orden entre cuadros. Con cero emisores, NO DEBE sonar nada ni fallar.

### BR-AMB-018 — Una fila puede tener variantes

Una fila DEBE poder tener varios audios, sus variantes. CUANDO suena una fila con variantes, el
sistema DEBE elegir una que no sea la que sonó la vez anterior. SI la fila tiene una sola
variante, ENTONCES DEBE repetirla. La elección DEBE salir de un sorteo que entra por parámetro:
con la misma semilla, la misma secuencia.

### BR-AMB-019 — Los pasos suenan por lo que se camina

MIENTRAS el jugador camina, el sistema DEBE sonar un paso cada cierta distancia recorrida de
verdad, no cada cierto tiempo. Quieto o empujando una pared NO DEBE sonar. SI un cuadro recorre
más de una distancia de paso, ENTONCES DEBE sonar un solo paso. Lo que sobra de un paso DEBE
contar para el siguiente. Los pasos suenan por el bus de efectos.

### BR-AMB-020 — Lo que suena del otro lado llega apagado

CUANDO entre un sonido del espacio y el oído del jugador hay obstáculos, el sistema DEBE bajarlo
y filtrarlo con un pasa-bajos. Dos obstáculos DEBEN apagar más que uno, hasta el máximo de
obstáculos; desde ahí NO DEBE apagar más. Con cero obstáculos, el sonido NO DEBE cambiar.

- Una pared es un obstáculo. Una puerta cerrada, también. Una puerta abierta, no: cuenta como
  abierta desde que se pide abrirla.
- El oído es la cámara, no el cuerpo.
- Lo que el jugador lleva en la mano no es un obstáculo para sus propios sonidos.
- Lo que encierra al sonido no lo tapa.
- CUANDO cambia la cantidad de obstáculos, el volumen y el corte DEBEN llegar al nuevo valor en
  más de un cuadro, sin un salto.
- Un sonido plano NO DEBE apagarse nunca.

### BR-AMB-021 — Los gestos con el balde suenan planos

CUANDO se hace un gesto con el balde, el sistema DEBE sonar el audio de ese gesto una vez, plano
y por el bus de efectos: cada vez que pasa, el jugador está al lado del balde. SI el uso no cambia
nada, ENTONCES el sistema NO DEBE sonar.

### BR-AMB-022 — Durante el corte sólo queda la luz de emergencia del panel

MIENTRAS el corte de luz de la séptima noche está cortado (BR-ANO-012 de
[`anomalies`](../anomalies/anomalies.md)), el sistema DEBE dejar encendida sólo la luz de
emergencia sobre el panel eléctrico del depósito. El resto de las luces del local DEBEN quedar
apagadas, y el local DEBE recibir sólo la luz exterior tenue. CUANDO el corte pasa a restaurado, o
con el corte sin corte, el sistema DEBE devolver la iluminación normal. NO DEBE haber una luz de
emergencia encendida fuera del corte además de la del panel.

### BR-AMB-023 — Anotar una pista suena como un mensaje enviado

CUANDO se anota una pista nueva, el sistema DEBE sonar el audio de mensaje enviado una vez, plano
y por el bus de interfaz, aunque la pista agregue más de una nota al chat de notas. Las notas de
una pista NO DEBEN sonar como mensaje recibido. Los mensajes de los demás chats DEBEN seguir
sonando como mensaje recibido. SI la pista es repetida o desconocida, o el expediente se
restaura al retomar una partida, ENTONCES el sistema NO DEBE sonar.

## Criterios de aceptación

### AC-AMB-001 — Un evento, una fila *(verifica BR-AMB-001, BR-AMB-005)*

DADO la tabla de sonidos ENTONCES cubre todos los eventos declarados, y la lista de los que
faltan está vacía.

### AC-AMB-002 — Lo que se emite por cuadro no está *(verifica BR-AMB-002)*

DADO la lista de eventos ENTONCES el consumo de tiempo del turno no es uno de ellos.

### AC-AMB-003 — Los cuatro buses coinciden *(verifica BR-AMB-003)*

DADO los cuatro buses declarados y el mezclador de la escena ENTONCES los nombres son los mismos,
y el maestro no es uno de los cuatro.

### AC-AMB-004 — El bus inventado se rechaza *(verifica BR-AMB-004)*

DADO una fila con un bus que no está declarado ENTONCES es inválida, y aparece en la lista de
filas inválidas.

### AC-AMB-005 — La fila sin señal se declara *(verifica BR-AMB-006)*

DADO una fila sin señal ENTONCES dice que no tiene fuente, y la tabla carga igual.

### AC-AMB-006 — La ronda vuelve al principio *(verifica BR-AMB-007)*

DADO una ronda de 8 voces CUANDO se piden 9 ENTONCES los índices van de 0 a 7 y el noveno es 0.

### AC-AMB-007 — La ronda vacía contesta que no hay *(verifica BR-AMB-009)*

DADO una ronda de 0 voces CUANDO se pide una ENTONCES contesta que no hay, sin dividir por cero.

### AC-AMB-008 — La fila sale del par *(verifica BR-AMB-010)*

DADO la tabla del juego CUANDO se pide agarrar para la lata ENTONCES contesta el alzar de lata,
y colocar para la cajita contesta el dejar de cajita. DADO una tabla sin la fila de agarrar para
el papel CUANDO se la pide ENTONCES contesta que no hay.

### AC-AMB-009 — Falta un par y la tabla lo nombra *(verifica BR-AMB-011)*

DADO la tabla del juego ENTONCES no falta ningún par. DADO una tabla con todas las filas menos
la de tocar algo para la bolsa ENTONCES no cubre todo, y el par que falta es ése.

### AC-AMB-010 — La caja no suena y no cae a otro audio *(verifica BR-AMB-012)*

DADO la fila de agarrar para la caja, sin audio, CUANDO se agarra una caja ENTONCES no ocupa
ninguna voz y el rechazo es «sin sonido».

### AC-AMB-011 — Tres golpes que se apagan *(verifica BR-AMB-013)*

DADO un objeto soltado CUANDO toca algo cinco veces, más rápido que el umbral ENTONCES el 1.º
suena a 0 dB sin filtro, el 2.º a −6 dB con un corte, el 3.º a −12 dB con un corte más alto que
el del 2.º, y el 4.º y el 5.º no suenan.

### AC-AMB-012 — Lo lento no gasta salvo el primero, y agarrar reinicia *(verifica BR-AMB-013)*

DADO un objeto recién soltado CUANDO toca algo justo por debajo del umbral ENTONCES suena el 1.º.
CUANDO vuelve a tocar algo justo por debajo del umbral ENTONCES no suena, y el contacto
siguiente, por encima, es el 2.º. DADO un objeto con dos golpes CUANDO se lo agarra y
se lo suelta ENTONCES el golpe siguiente es otra vez el 1.º.

### AC-AMB-013 — Agarrar y colocar suenan por su sonoridad *(verifica BR-AMB-010, BR-AMB-014)*

DADO una lata CUANDO se la agarra ENTONCES suena el alzar de lata. CUANDO se la suelta y todavía
no toca nada ENTONCES no suena. DADO un producto de cajita CUANDO se lo coloca ENTONCES suena el
dejar de cajita a 0 dB, sin filtro, y el contacto siguiente no cuenta como golpe.

### AC-AMB-014 — La música y el ambiente a la vez *(verifica BR-AMB-008)*

DADO la música y el ambiente, los dos en bucle CUANDO se piden los dos ENTONCES los dos quedan
pedidos, cada uno en su voz, y ninguna voz de la ronda queda ocupada.

### AC-AMB-015 — La música de jornada en jornada *(verifica BR-AMB-015)*

DADO la música sonando CUANDO se abre la jornada otra vez ENTONCES no se pide de nuevo. CUANDO se
cierra la jornada ENTONCES su voz queda sin nada pedido. CUANDO se abre la siguiente ENTONCES
suena otra vez.

### AC-AMB-016 — El lugar es un dato de la fila *(verifica BR-AMB-016)*

DADO una fila del espacio y un objeto en (1, 0, 2) CUANDO el objeto la produce ENTONCES suena en
una voz del espacio, en (1, 0, 2), y la voz se queda ahí aunque el objeto se mueva o se borre.
DADO una fila del espacio con un emisor fijo CUANDO suena sin objeto ENTONCES suena en la
posición del emisor.
DADO una fila del espacio sin objeto y sin emisor ENTONCES se rechaza por no tener posición.
DADO una fila plana ENTONCES suena en una voz plana.

### AC-AMB-017 — El tope de emisores *(verifica BR-AMB-017)*

DADO distancias 5, 1 y 3 y un tope de 2 ENTONCES suenan el segundo y el tercero. DADO un tope de
3 ENTONCES suenan los tres. DADO dos emisores a la misma distancia en el borde del tope ENTONCES
suena el primero de la lista, las dos veces. DADO cero emisores ENTONCES no suena ninguno.

### AC-AMB-018 — La variante no repite la anterior *(verifica BR-AMB-018)*

DADO una fila con cuatro variantes y una semilla fija CUANDO suena veinte veces ENTONCES nunca
suena la misma dos veces seguidas, y con la misma semilla la secuencia es la misma. DADO una
fila con una sola variante CUANDO suena dos veces ENTONCES suena la misma las dos veces.

### AC-AMB-019 — Un paso por distancia *(verifica BR-AMB-019)*

DADO la distancia de paso CUANDO se recorre cero durante cien cuadros ENTONCES no suena ningún
paso. CUANDO se recorre justo menos que la distancia ENTONCES no suena; CUANDO se pasa ENTONCES
suena uno y lo que sobra cuenta para el siguiente. CUANDO un cuadro recorre dos distancias y
media ENTONCES suena uno solo. DADO el mismo tramo a dos velocidades ENTONCES suenan los mismos
pasos.

### AC-AMB-020 — Más obstáculos, más apagado, hasta el máximo *(verifica BR-AMB-020)*

DADO cero obstáculos ENTONCES el volumen baja 0 dB y no hay corte. DADO uno ENTONCES baja y
corta. DADO dos ENTONCES baja más y corta más abajo que con uno. DADO el máximo y el máximo más
uno ENTONCES apagan igual.

### AC-AMB-021 — La pared y la puerta *(verifica BR-AMB-020)*

DADO una pared entre un sonido del espacio y el oído ENTONCES cuenta un obstáculo. DADO una
puerta cerrada en el mismo lugar ENTONCES cuenta uno; CUANDO se la pide abierta ENTONCES cuenta
cero. DADO el objeto que produjo el sonido entre los dos ENTONCES no cuenta. DADO un sonido
adentro de algo fijo ENTONCES eso no cuenta.

### AC-AMB-022 — Sin salto *(verifica BR-AMB-020)*

DADO un sonido sin obstáculos CUANDO aparece uno y pasa un cuadro de 1/60 s ENTONCES el volumen
y el corte todavía no llegaron al valor de un obstáculo, y CUANDO pasa un segundo ENTONCES sí.

### AC-AMB-023 — Lo plano no se apaga *(verifica BR-AMB-020)*

DADO un sonido plano con una pared entre el jugador y cualquier cosa ENTONCES su volumen no
cambia.

### AC-AMB-024 — El balde suena por su sonoridad *(verifica BR-AMB-010, BR-AMB-011, BR-AMB-013)*

DADO el balde CUANDO se lo agarra ENTONCES suena el alzar del balde. CUANDO se lo suelta y toca
algo cuatro veces, más rápido que el umbral, ENTONCES los tres primeros suenan el dejar del balde
a 0, −6 y −12 dB, y el cuarto no suena. DADO la tabla del juego ENTONCES el balde tiene su fila en
cada evento de objeto, y colocarlo o devolverlo suena también el dejar del balde.

### AC-AMB-025 — Los gestos con el balde *(verifica BR-AMB-021)*

DADO el balde vacío CUANDO se lo llena, se tiñe su agua, se moja la mopa en él y se lo vacía
ENTONCES suenan, en ese orden, el llenar del balde, el verter del jabón en el balde, el mojar de
la mopa en el balde y el vaciar del balde: cuatro sonidos, cada uno plano y por el bus de efectos.
DADO un uso que no cambia nada —llenar un balde que ya tiene agua, teñir uno ya teñido, y vaciar,
teñir o mojar la mopa en uno vacío— ENTONCES no suena. DADO la mopa en la mano y el balde con
agua CUANDO se la mete ENTONCES suena una vez el mojar de la mopa. DADO el balde vacío, o sin
lugar para la mopa, CUANDO se intenta meterla ENTONCES no suena ese mojar.

### AC-AMB-026 — Devolver suena como colocar *(verifica BR-AMB-010, BR-AMB-014, BR-AMB-016)*

DADO una unidad de cajita en la mano CUANDO se la devuelve a su caja ENTONCES suena el dejar de
cajita una vez, a 0 dB, sin filtro y desde donde está la unidad. DADO una unidad que ya gastó sus
tres golpes CUANDO se la devuelve ENTONCES suena igual, a 0 dB y sin filtro. DADO la tabla del
juego ENTONCES devolver suena, en cada sonoridad, el mismo audio que colocar.

### AC-AMB-027 — Devolver suena sólo si la caja la recibe *(verifica BR-AMB-014)*

DADO una unidad devuelta CUANDO se la devuelve otra vez ENTONCES no suena. DADO una caja llena y
una unidad de su producto en la mano CUANDO se la devuelve ENTONCES no suena, y con una unidad de
otro producto tampoco.

### AC-AMB-028 — La luz sigue al corte *(verifica BR-AMB-022)*

DADO el corte cortado ENTONCES la luz sobre el panel está encendida y ninguna otra luz del local
lo está. DADO el corte sin corte ENTONCES todas las luces normales están encendidas. DADO el corte
restaurado ENTONCES la iluminación es la misma que sin corte. Pasar de cortado a restaurado
enciende todas las luces normales de una vez.

### AC-AMB-029 — Anotar una pista suena enviado una vez *(verifica BR-AMB-023)*

DADO una pista nueva que agrega dos notas, la foto y el texto, CUANDO se anota ENTONCES suena el
mensaje enviado una vez, plano y por el bus de interfaz, y el mensaje recibido no suena. DADO dos
pistas nuevas anotadas una tras otra ENTONCES el mensaje enviado suena dos veces.

### AC-AMB-030 — Sin pista nueva no suena *(verifica BR-AMB-023)*

DADO una pista ya anotada CUANDO se la anota otra vez ENTONCES no suena. DADO una identidad que el
caso no conoce CUANDO se la anota ENTONCES no suena. DADO un expediente con pistas ya anotadas
CUANDO se retoma la partida ENTONCES no suena nada y las notas siguen en el chat.

### AC-AMB-031 — Los demás mensajes siguen sonando recibidos *(verifica BR-AMB-023)*

DADO un mensaje de Enrique o de Yasmín CUANDO llega al celular ENTONCES suena el mensaje recibido
una vez, y el enviado no suena. DADO la tabla del juego ENTONCES la fila de la nota anotada usa el
audio de mensaje enviado y la del mensaje del celular usa el de recibido.

## No objetivos

- Esta capacidad NO elige los archivos de audio ni fija su volumen de origen. Una fila sin sonido es un estado
  normal: el sonido todavía no está elegido.
- Esta capacidad NO decide cuándo pasa cada evento: escucha la señal de quien lo produce.

## Contratos

- **Entrada:** la tabla de filas, las señales que los otros sistemas emiten, la sonoridad de
  cada objeto y la rapidez de cada contacto de un objeto soltado.
- **Salida:** la fila de cada evento, cuáles faltan, cuáles son inválidas, qué voz toca, desde
  dónde suena, con qué volumen y filtro, qué emisores suenan y cuándo suena un paso.
- **Falla:** un evento sin fila contesta «no hay» en vez de una fila muda inventada; una ronda
  vacía contesta que no hay voz; una fila del espacio sin posición se rechaza con su motivo.

## Señales

- Ninguna propia: esta capacidad sólo escucha.

## Dependencias

- Todas las demás capacidades (consume): sus señales son las fuentes de las filas.
- [`anomalies`](../anomalies/anomalies.md) (consume): el estado del corte decide qué luces
  quedan encendidas.

## Preguntas abiertas

- **OQ-AMB-001 — ¿Qué suena en cada evento?**
  - Por qué sigue abierta: elegir y mezclar los archivos de audio es trabajo de sonido.
    La tabla existe para que hacerlo no toque código.
  - Decide: el dueño del repo.
  - Bloquea: nada de la máquina.
- **OQ-AMB-002 — ¿Qué tan rápido tiene que tocar algo un objeto para que cuente como golpe?**
  - Por qué sigue abierta: sale de medir en el local, con un objeto que vibra apoyado y uno que
    cae desde la mano. El juego arranca con un primer valor.
  - Decide: el dueño del repo.
  - Bloquea: nada de la máquina.
- **OQ-AMB-003 — ¿En qué frecuencias corta el filtro del 2.º y del 3.º golpe?**
  - Por qué sigue abierta: sale de escuchar los golpes en el local. El juego arranca con un
    primer valor.
  - Decide: el dueño del repo.
  - Bloquea: nada de la máquina.
- **OQ-AMB-004 — ¿Qué tan fuerte suena el ambiente de los tubos y la heladera?**
  - Por qué sigue abierta: tiene que ser sutil, y eso sale de escuchar en el local. El juego
    arranca con un primer valor.
  - Decide: el dueño del repo.
  - Bloquea: nada de la máquina.
- **OQ-AMB-005 — ¿Cuántos emisores del ambiente suenan a la vez?**
  - Por qué sigue abierta: sale de escuchar en el local. El juego arranca con un primer valor.
  - Decide: el dueño del repo.
  - Bloquea: nada de la máquina.
- **OQ-AMB-006 — ¿A qué distancia deja de oírse un emisor del ambiente?**
  - Por qué sigue abierta: sale de caminar el local escuchando. El juego arranca con un primer
    valor.
  - Decide: el dueño del repo.
  - Bloquea: nada de la máquina.
- **OQ-AMB-007 — ¿Cuántos metros hay entre un paso y el siguiente?**
  - Por qué sigue abierta: sale de medir la zancada contra la velocidad del jugador. El juego
    arranca con un primer valor.
  - Decide: el dueño del repo.
  - Bloquea: nada de la máquina.
- **OQ-AMB-008 — ¿Cuánto apaga cada obstáculo, cuántos cuentan y cuánto dura el cambio?**
  - Por qué sigue abierta: el volumen y el corte por obstáculo, el máximo de obstáculos y la
    duración de la transición salen de escuchar en el local. También si una góndola cuenta como
    pared. El juego arranca con primeros valores.
  - Decide: el dueño del repo.
  - Bloquea: nada de la máquina.
