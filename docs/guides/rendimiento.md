# Rendimiento

Cómo se mide y dónde queda el resultado. Los números no van en este doc: van al PR que los
usa, junto con el equipo y el commit. La excepción es la carga en la web, que registra su base
y su medición final.

## Dónde queda el resultado

Un escenario de `test/performance/` que corre en escritorio escribe su JSON en `reports/`, que
está en `.gitignore`. Una corrida reemplaza el archivo de la anterior: copiarlo antes de repetir.
El JSON registra el commit, el motor y el equipo de la corrida. El escenario que dibuja registra
también el renderizador.

En la web no existe `res://reports/`. Ahí el escenario imprime su informe, y lo guarda el script
de `.github/scripts/` que abre el export.

## Cómo se corre una medición de escritorio

Desde la raíz, con `GODOT_BIN` declarada:

```powershell
& $env:GODOT_BIN --path . --rendering-method gl_compatibility --resolution 1000x750 test/performance/medir_reposicion.tscn
& $env:GODOT_BIN --path . --rendering-method gl_compatibility --resolution 1536x760 test/performance/medir_luces.tscn
```

La escena termina sola. Los casos los declaran las constantes de su `.gd`. Las métricas son las
claves del JSON que escribe.

- No usar `--headless` ni `--fixed-fps`. No correr otros tests a la vez.
- Para comparar dos cambios, medir en el mismo equipo, con la misma resolución y sin otras
  aplicaciones que carguen la CPU o la GPU.
- Hacer tres corridas y comparar la mediana. La variación entre corridas tapa las diferencias
  chicas.
- El tiempo de GPU crece con los píxeles. Comparar siempre con la misma resolución.
- No convertir un resultado en una promesa de FPS del local completo o del navegador.

Las métricas del motor se describen en la
[documentación de Performance](https://docs.godotengine.org/en/stable/classes/class_performance.html).

## Qué verifica la CI

Cada escena de medición tiene su `*_test.gd` al lado. Comprueba cantidades, uso de colisiones y
cálculo de percentiles. No corre la medición de GPU ni exige tiempos iguales en equipos
distintos.

## Comparar dos revisiones de un escenario en la web

`.github/scripts/exportar_escenario.py` exporta una revisión con un escenario como escena
principal, en una copia aislada. Cómo arma la copia está en su encabezado. La plantilla web
tiene que estar preparada.

```powershell
python .github/scripts/exportar_escenario.py <base> res://test/performance/<escenario>.tscn <carpeta>/base
python .github/scripts/exportar_escenario.py <propuesta> res://test/performance/<escenario>.tscn <carpeta>/propuesta
python .github/scripts/servir_export.py <carpeta>/base/web 8060
node .github/scripts/recoger_informe.mjs http://localhost:8060 reports/base-1.json
```

`recoger_informe.mjs` guarda el informe que el escenario imprime. El protocolo entre los dos
está en su encabezado. Un escenario con runner propio usa ese runner.

- **La copia lleva sólo lo commiteado.** Commitear primero el escenario y después el cambio: son
  las dos revisiones que se comparan.
- **Dos cargas del mismo export no miden igual.** Medir primero la base contra sí misma. Esa
  diferencia es el ruido entre cargas, y un cambio menor que ella no se demostró.
- **Un caso de control en la misma carga cancela ese ruido.** Dividir cada caso por el control
  de su carga, y comparar los cocientes.
- **Alternar el orden en cada ronda:** base y propuesta, después propuesta y base.
- **Medir el tiempo de GPU con `--sin-limite-de-cuadros`.** Con la sincronización puesta, el
  mismo export mide varias veces más en unas cargas que en otras.
- **Mirar que el puerto esté libre antes de servir.** Windows deja a dos servidores escuchar el
  mismo puerto, y el navegador cae en cualquiera de los dos.
- **Playwright se instala en el checkout principal, no en un worktree.** Node lo encuentra
  subiendo. Con `node_modules/` adentro de un árbol sin caché de importación, Godot se cayó al
  importar.
- **Correr `python .github/scripts/preparar_plantilla_web.py --comprobar` antes de medir en la
  web.** Una `web_release.zip` copiada de otro worktree puede ser de una receta anterior. La del 7
  de octubre no unifica las luces ni las sondas. Con ella, la carga de J1 a J2 enlazaba más del
  doble de programas. Además dejaba variantes tardías al jugar. Un informe de rendimiento web dice
  con qué plantilla se exportó.

## Medición en la web, con la CPU frenada

El escritorio no dice cómo corre el juego publicado. `.github/scripts/medir_en_navegador.mjs`
abre la URL en un Chrome de verdad y mide el tiempo entre cuadros con la CPU frenada. Cómo se
corre, qué simula y qué no, está en su encabezado. El último argumento es el JSON de salida:
ponerlo en `reports/`.

- **La ventana tiene que quedar a la vista.** Un navegador no dibuja una pestaña tapada.
- **No es un gate.** El número depende del equipo. Sirve para comparar un cambio contra el
  anterior en la misma máquina.
- **Con la CPU frenada el ruido es grande.** Hacer tres corridas y mirar la mediana.

## La carga en la web

`.github/scripts/medir_la_carga.mjs` mide tres tiempos desde la navegación: el overlay de
Godot fuera, el aviso `[carga] menú visible` y el aviso `[carga] almacén en pantalla`. Elige
«Nuevo juego» apenas ve el primer aviso. Hace tres corridas con contextos HTTP nuevos dentro
del mismo Chrome. El navegador puede conservar su caché de shaders entre corridas. No son tres
cargas frías. El JSON conserva cada corrida y la mediana, que mezcla la primera con las siguientes.
Mide con la sincronización habitual de cuadros y sin limitar la CPU. Usa un export local,
servido con los headers de `vercel.json`:

```powershell
python .github/scripts/preparar_plantilla_web.py
& $env:GODOT_BIN --headless --path . --export-release "Web" export/web/index.html
python .claude/scripts/verificar_export.py export/web
python .github/scripts/preparar_plantilla_web.py --verificar-export export/web
python .github/scripts/servir_export.py export/web 8060
node .github/scripts/medir_la_carga.mjs http://localhost:8060 reports/carga.json
```

- **El directorio del export tiene que existir antes.** Sin él, el export falla y devuelve 0.

Para medir sin dejar Chrome a la vista, agregar `--sin-ventana` después de la ruta del JSON:

```powershell
node .github/scripts/medir_la_carga.mjs http://localhost:8060 reports/carga.json --sin-ventana
```

El script registra el renderizador de GPU y rechaza la medición sin ventana si Chrome usa
renderizado por software o no identifica la GPU. Este modo mide la carga, no la presentación
de una ventana ni los FPS durante la partida. Comparar corridas con el mismo modo y renderizador.

**El aviso del almacén sale cuando el jugador lo ve**, al final del calentamiento de shaders.
Los tiempos de carga de `medir_en_navegador.mjs` usan cuadros sin límite para medir FPS.
No compararlos con las esperas de `medir_la_carga.mjs`.

### Los programas que enlaza la carga

Cada corrida informa también dos conteos, tomados entre el clic y el aviso del almacén:

- **`programas`:** las llamadas a `linkProgram` de WebGL2.
- **`fuentes_distintas`:** los pares distintos de fuentes de vértices y de fragmentos entre
  esos programas.

La resta de los dos campos cuenta enlaces con pares de fuentes ya registrados.
Los conteos describen qué solicita el juego. No miden cuánto tarda cada compilación.
El aviso del almacén cierra el contador antes de que Playwright lea los resultados.

El importador unifica caras y canal de rugosidad de los materiales con relieve y prefijo
`deposito_`. Conserva sus mapas de normales, escala, filtro y texturas.

El [PR de los materiales del depósito](https://github.com/federicohermo/nosefia/pull/335)
registra los conteos, los tiempos y las capturas comparadas. Alternar base y rama con perfiles
nuevos para comparar `corridas[0].desdeElClic`. Informar aparte las siguientes entradas del
mismo Chrome, que puede compartir su caché de shaders.

Los casos del contador se corren a mano:

```powershell
node --test .github/scripts/tests/enlaces_de_shaders_test.mjs
```

### El tope de la carga web

El paso "Los topes de la carga web" de `desplegar.yml` frena una publicación que suma programas
a la carga o agranda el motor. Protege lo que ganaron #514 y #523. Corre entre el export y la
publicación, así que no suma tiempo a los PR.

El runner no tiene GPU, así que mide una carga con `--sin-ventana --software --corridas=1`.
`--software` fuerza SwiftShader, que no tiene `KHR_parallel_shader_compile`. Por eso la carga
recorre el camino de Firefox, y `--sin-enlace-en-paralelo` lo deja explícito. Tarda alrededor de
1 minuto.

El conteo depende del renderizador. Medido el 2026-10-19, sobre la versión de #523: 87 programas
por software, 94 en Firefox y 100 en Chrome con GPU. Un tope sale siempre de una medición por
software.

`.github/scripts/tope_de_carga.py` compara la carga con `.github/performance/topes-de-carga.json`:

- **`programas`:** lo medido por software, más 2. Entre corridas, el conteo varía en 1. El valor
  vigente vive en el JSON.
- **`wasm_bytes`:** 30 MB. El motor de #514 pesa 29,1 MB.

Un PR que baja un conteo no baja el tope. Subir un tope es una decisión del PR. El PR la
justifica con una medición por software, como la que guarda el artefacto `carga-web`.

```powershell
node .github/scripts/medir_la_carga.mjs http://localhost:8060 reports/carga.json --sin-ventana --software --corridas=1 --sin-enlace-en-paralelo
python .github/scripts/tope_de_carga.py .github/performance/topes-de-carga.json reports/carga.json export/web/index.wasm
```

## La memoria de texturas en la web

`.github/scripts/medir_memoria_de_texturas.mjs` hace el inventario de las texturas de WebGL que
el juego tiene vivas en dos momentos: al aviso `[carga] menú visible` y al aviso
`[carga] almacén en pantalla`. Usa el mismo export local que la medición de carga:

```powershell
python .github/scripts/servir_export.py export/web 8060
node .github/scripts/medir_memoria_de_texturas.mjs http://localhost:8060 reports/memoria-texturas.json --sin-ventana
```

Cada fase del JSON lista sus texturas con dimensiones, formato, mips, capas y bytes estimados,
y da el total en bytes y en MiB. El PCK y el WASM van aparte, en `export_en_disco`, con sus
bytes y su SHA-256: son tamaño en disco, no memoria de texturas. El JSON registra también el
motor, el navegador, el renderizador y la resolución.

- **Es el almacenamiento lógico que el juego le declara a WebGL.** Suma cada nivel, capa y
  cara. Incluye las texturas que se usan como destino de renderizado.
- **Excluye** los renderbuffers, las copias en CPU y la memoria del driver.
- **Menos bytes lógicos no prueban menos VRAM física.** El driver puede guardar un formato en
  otro más grande: ANGLE con Direct3D 11 puede guardar RGB8 como RGBA8, según su
  [tabla de formatos](https://chromium.googlesource.com/angle/angle/+/d9c1710779d15239f3882b2bdbd5e65db369b04e/src/libANGLE/renderer/d3d/d3d11/texture_format_table_autogen.cpp).
- **Un formato que el script no conoce queda sin bytes**, y no se suma como cero. La fase sale
  con `cobertura_completa` en falso. Lo mismo pasa con un contexto WebGL perdido.
- **Rechaza la corrida** si falta un aviso, si el juego escribe un error o si Chrome dibuja por
  software. Sale con código distinto de cero y no escribe el JSON.
- **No es un gate.** Los totales cambian con el arte. Sirven para comparar un export con otro.

Lo que decide vive en `.github/scripts/lib/memoria_de_texturas.mjs`. Sus casos no corren en
`verificar.py` ni en la CI. Se corren a mano:

```powershell
node --test .github/scripts/tests/memoria_de_texturas_test.mjs
```

## Los shaders en la web

Compatibility compila programas GL al usar los shaders y sus variantes. En la web, esa
compilación puede frenar el navegador. Por eso el almacén se calienta detrás de la pantalla de
carga. El calentamiento dibuja los objetos que pueden aparecer en la partida, incluidos los
ocultos. Excluye las mallas de referencia que ya tienen un reemplazo en producción.

Godot 4.7.2 declara cuatro variantes predeterminadas: color y profundidad, cada una con y sin
instancing. Las de color incluyen todos los tipos de luces. Lo declara
[`scene.glsl` del motor](https://github.com/godotengine/godot/blob/4.7.2-stable/drivers/gles3/shaders/scene.glsl).
Compartir un shader evita duplicar sus programas predeterminados. No demuestra que todas las
variantes posibles ya se hayan compilado.

Medido el 2026-09-28 en la misma notebook, con Chrome. Es el tiempo desde el clic en «Nuevo
juego», con el almacén ya cargado, hasta el aviso del almacén:

| Visita | Sin calentar | Con el calentamiento |
|---|---|---|
| Primera, con el caché vacío | 27–29 s, con la barra llena y la imagen congelada | 33 s, con la barra avanzando |
| Segunda, con el caché de Chrome | 3,5 s | 3,9 s |

Estos tiempos y los siguientes conteos son históricos. No describen el motor ni la escena
actuales.

- En el recorrido medido el 2026-09-28 no se registraron compilaciones después de entrar con
  calentamiento. Sin calentamiento, el primer cuadro compilaba 88 programas y aparecían otros
  durante el juego. El resultado cubre ese recorrido, no todos los gestos posibles.
- En aquella corrida, los 20 programas más caros correspondían a variantes predeterminadas
  que no se usaban después. Cada una costaba alrededor de 1,1 s.
- La prueba de aquella fecha no registró una mejora al bajar `max_lights_per_object` a 2 y
  `max_renderable_lights` a 16. No demuestra que esos ajustes sean irrelevantes en otras
  versiones o escenas.
- El caché de Chrome puede reducir la espera, pero no reemplaza al calentamiento. Una
  actualización del navegador o del driver puede invalidarlo.

## El suavizado de bordes

El 3D del juego usa MSAA 2× (`anti_aliasing/quality/msaa_3d=1`). Compatibility admite MSAA 3D y
SSAA. No tiene FXAA, SMAA ni TAA. Los `SubViewport` del celular, del ticket y del agua del baño
no lo heredan: cada uno declara el suyo.

Un shader que lee la profundidad (`hint_depth_texture`) suma un blit de profundidad por cuadro
mientras MSAA esté prendido. Ningún shader de `src/` la lee. Para sacar ese costo hay que apagar
MSAA o quitar la lectura.

## Medición del 2026-10-05

Comparación del export anterior con el export que comparte shaders de contornos, agua y
manchas. El calentamiento excluye las referencias reemplazadas y el PCK excluye capturas y
exports anteriores. La comparación conserva la configuración de luces y las texturas.

Ambos exports usan Godot 4.7.2, Chrome 154 y una RTX 4050 mediante ANGLE D3D11, a 1536×760.
Se midió sin ventana, con la sincronización habitual de cuadros y sin limitar la CPU.
Se alternaron los dos exports en tres pares. Cada corrida abrió Chrome con un perfil nuevo.
No se limpió la caché del driver.

Los tiempos van desde el clic en «Nuevo juego» hasta `[carga] almacén en pantalla`:

| Par | Anterior | Final |
|---|---|---|
| 1 | 64,913 s | 58,054 s |
| 2 | 64,176 s | 55,706 s |
| 3 | 62,831 s | 55,202 s |
| Mediana | 64,176 s | 55,706 s |

La mediana baja 8,470 s, un 13,2 % en este equipo y estas condiciones. El PCK pasa de
49.631.148 a 43.589.692 bytes: 6.041.456 bytes menos, un 12,2 %.

Una prueba separada del export final conserva el mismo Chrome y abre contextos HTTP nuevos.
La primera entrada tarda 57,254 s desde el clic. Las siguientes tardan 6,506 y 6,337 s.
Esos tiempos con caché compartida se informan aparte de la comparación con perfiles nuevos.

La validación pasa 60 de 60 casos en 11 suites y los seis nodos restantes de verificación.
Las comparaciones de GPU cubren 23 poses de agua, manchas y contornos, con diferencia RGB cero.
Esas poses verifican la conservación de la imagen en los casos comparados. No cubren todas
las vistas posibles.

### Comparación de la plantilla web

El parche del repo evita compilar variantes predeterminadas que la partida no solicita.
Modifica `_initialize_version` sólo bajo `WEB_ENABLED`. Conserva la compilación síncrona al
primer uso. El camino nativo queda intacto. La referencia es
[`shader_gles3.cpp` del commit fijado](https://github.com/godotengine/godot/blob/ed1daf0bf001b61586d9930840f2f1394092c079/drivers/gles3/shader_gles3.cpp).

Ese parche no enlazaba en paralelo: lo que se mide en esta sección es anterior. Hoy la plantilla
enlaza los shaders de escena con `KHR_parallel_shader_compile`. El método está en
[el enlace en paralelo](#el-enlace-en-paralelo).

Se comparan la plantilla base y la modificada con el mismo PCK de 43.589.692 bytes.
Los exports conservan los recursos, la iluminación y las texturas. Se usa Chrome 154,
RTX 4050 mediante ANGLE D3D11, 1536×760, sincronización habitual de cuadros y CPU sin límite.
Las cuatro corridas alternan base/modificada y modificada/base. Cada una abre un perfil nuevo.
No se limpia la caché del driver. Estas mediciones preceden la corrección posterior del
calentamiento.

Los tiempos van desde el clic en «Nuevo juego» hasta el aviso del almacén:

| Par | Base | Modificada |
|---|---|---|
| 1 | 64,823 s | 29,305 s |
| 2 | 64,974 s | 26,955 s |
| Mediana | 64,8985 s | 28,130 s |

La mediana baja un 56,65 % en estas condiciones. El PCK idéntico permite comparar el cambio
de plantilla sin atribuir la mejora a un paquete más pequeño.

Una prueba del export actual conserva el mismo Chrome y abre contextos HTTP nuevos.
La primera entrada tarda 33,586 s desde el clic. Las siguientes tardan 5,761 y 5,882 s.
El navegador comparte caché entre esas entradas. Un perfil nuevo tampoco garantiza una GPU
sin caché del driver.

La validación del calentamiento pasa 14 de 14 casos de gdUnit4. La validación de GPU cubre
15 de 15 casos con jugador, útiles, productos y agua. El recorrido medido no registra llamadas
GL superiores a 50 ms después del calentamiento. Esa muestra no cubre todos los equipos ni
todas las variantes posibles de la partida.

El preset de release usa esta plantilla. La preparación y las comprobaciones antes de exportar
se describen en [despliegue](../infra/despliegue.md).

Después de integrar el preset, se repite la medición sin nuestros tests en ejecución.
El control conserva el mismo PCK y JavaScript del export nuevo. Sólo cambia el WASM y su
tamaño declarado en el HTML. Las dos mediciones son secuenciales, sin alternar el orden.
Conservan Chrome, GPU, resolución y sincronización. No se controlan los otros procesos de
la máquina ni se limpia la caché del driver.

La primera entrada tarda 141,381 s con la plantilla base y 77,699 s con la optimizada.
Las siguientes tardan 9,225 y 8,664 s con la base, y 17,501 y 6,488 s con la optimizada.
Cada grupo conserva su Chrome y puede compartir caché de shaders. Estos datos confirman
una carga menor en la primera entrada de esa comparación. No reproducen los tiempos absolutos
anteriores ni demuestran la causa de su variación. Tampoco prueban una ventaja en cada carga
con caché.

Los datos crudos quedan en `reports/plantilla-integrada-base-carga.json` y
`reports/plantilla-integrada-carga-sin-tests.json`. El resumen queda en
`reports/plantilla-integrada-resumen.json`.

## Lo que ya se sabe de las luces

- El límite web del atlas de `ReflectionProbe` en `project.godot` evita reservar memoria para
  sondas que el local no usa. Limita cuántas pueden coexistir, sin cambiar la resolución de
  sus reflejos. Al agregar sondas, revisar ese límite y repetir `medir_memoria_de_texturas.mjs`.
  Con más sondas que espacios, la que sobra no recibe lugar y la consola escribe un error por
  cuadro. Ninguna suite lo frena; revisar el límite al agregar sondas.
  Consultar [ProjectSettings](https://docs.godotengine.org/en/4.7/classes/class_projectsettings.html#class-projectsettings-property-rendering-reflections-reflection-atlas-reflection-count).
- Compatibility limita las luces de cada tipo por objeto y por vista. Los dos topes son
  ajustes del proyecto, y subirlos sube el costo.
- Reducir `rendering/limits/opengl/max_lights_per_object` puede cambiar la imagen del baño:
  los focos se superponen sobre útiles, agua y hojas móviles que no tienen lightmap. Una mejora
  de carga exige comparar también su iluminación desde distintas posiciones.
- Cada luz con sombra vuelve a dibujar todo lo que alumbra. La sombra se paga en llamadas de
  dibujo, y eso es CPU.
- Una luz de área no da sombra en Compatibility, y atraviesa las paredes.
- Ningún recurso agrupa luces como `MultiMesh` agrupa mallas. El agrupado de luces es de
  Forward+, que no corre en la web. Lo que saca el costo es hornear la luz:
  [iluminación](./iluminacion.md).

## El enlace en paralelo

La plantilla web enlaza los programas de los shaders de escena con la extensión
[`KHR_parallel_shader_compile`](https://registry.khronos.org/webgl/extensions/KHR_parallel_shader_compile/).
El motor pide el programa y no consulta su estado: esa consulta es la que frena el cuadro. Al
empezar cada cuadro pregunta qué programas terminaron. Una superficie con su programa en cola
no se dibuja ese cuadro.

- **Sólo cambian los shaders de escena.** El lienzo, el cielo, las copias y los efectos compilan
  al primer uso, como antes.
- **Sin la extensión, el motor compila el programa en el cuadro que lo pide.** En web, el
  calentamiento destapa hasta un programa nuevo por cuadro y la barra reparte por la cantidad de
  programas que faltan. La plantilla dibuja esa barra en el DOM, en el compositor, para que siga
  animándose mientras el hilo principal compila.
- **La plantilla publica la cola** en `window.godot_programas_en_cola`. Sin la extensión, queda
  sin definir.
- **Un programa que falla sale de la cola.** El motor lo compila otra vez en el momento, e
  informa el error con su fuente.

El calentamiento lee esa cola. Destapa hasta cuatro materiales nuevos por cuadro. El aviso del
almacén espera a que la cola quede vacía.

Entrar con la cola ocupada puede frenar el juego. Lo que compila al primer uso espera detrás de
la cola. Por eso el calentamiento espera también los programas pedidos en su última pasada.

`medir_la_carga.mjs` informa `cuadro_mas_largo_ms` en cada corrida. Es el mayor intervalo sin un
callback de `requestAnimationFrame`, desde el clic hasta el aviso del almacén. Con
`--sin-enlace-en-paralelo`, la página niega la extensión y la plantilla compila como antes:

```powershell
node .github/scripts/medir_la_carga.mjs http://localhost:8060 reports/carga.json --sin-ventana --sin-enlace-en-paralelo
```

La comparación y sus resultados quedan en el [PR #336](https://github.com/federicohermo/nosefia/pull/336).
Para repetirla, alternar base y rama, rama y base, base y rama.
Mantener el mismo equipo y las condiciones del navegador. Identificar cada export y revisión por su SHA en la evidencia.
Cada llamada abre Chrome con un perfil nuevo. Comparar `desdeElClic` y `cuadro_mas_largo_ms` de
la primera corrida. Informar por separado la segunda y la tercera, que pueden compartir caché.

El medidor incluye el tramo entre el último callback de cuadro y el aviso del almacén.
Así registra también un bloqueo que termina antes del callback siguiente, sin medir después del aviso.
Sus pruebas se corren con `node --test .github/scripts/tests/carga_de_cuadros_test.mjs`.

La comparación no prueba el primer dibujo de cada programa ni todas las variantes de la partida.
Un programa puede terminar con su objeto ya tapado. Una variante nueva aparece cuando termina su enlace.
El resultado depende de los hilos libres del equipo y de la caché del driver.

### El calentamiento al entrar

En la web, el calentamiento ocurre detrás de la pantalla de carga cuando el jugador elige «Nuevo
juego» o «Continuar». El menú ya no calienta una copia en segundo plano: ese calentamiento
trababa el menú hasta 1,5 a 1,7 s por cuadro.

La barra de carga reparte por tiempo estimado cuando la plantilla enlaza en paralelo. Usa el
tiempo que pasó, sobre el que pasó más el que falta. Lo que falta del destape sale de su ritmo.
Lo que falta de la cola sale del ritmo de enlace medido, y antes de medirlo, de
`SEGUNDOS_POR_PROGRAMA`. Sin enlace en paralelo, en web reparte por la cantidad de programas que
faltan.

## Segundo plano (pestaña oculta o minimizada)

Con la pestaña oculta o la ventana minimizada, los navegadores detienen `requestAnimationFrame`.
Por eso el motor web (`emscripten_set_main_loop(..., -1, false)`) deja de pedir cuadros.
Las esperas de juego usan reloj de pared y se ponen al día al volver.
Eso incluye `RelojDelTurno`, el proveedor en `PedidoAlProveedor` y la reflexión de cierre.
También cubre la espera del celular tras la persiana y el mínimo de `EsperaDeLaCarga`.
Ninguna depende del `delta` limitado del motor.
El calentamiento de shaders sí necesita cuadros visibles.
En la web, la pantalla de carga avisa que retoma al volver.

### Límites conocidos de los navegadores

- **`requestAnimationFrame`:** se detiene con la pestaña oculta o la ventana minimizada. Pasa en
  Chrome, Edge, Firefox y Safari.
- **Temporizadores JS (`setTimeout` / `setInterval`):** Chrome y Edge los frenan a 1 por segundo
  con la pestaña oculta. Tras 5 minutos oculta y 30 s en silencio, los callbacks encadenados bajan
  a 1 por minuto. Firefox los lleva a al menos 1 s. Safari los alinea a 1 s.
- **Suspensión / Page Lifecycle:** iOS y Android suspenden o descargan la pestaña oculta. En
  escritorio, el navegador puede congelarla o descartarla por ahorro de memoria. En ese caso el
  juego recarga desde el principio.
- **Ventana visible sin foco:** si la ventana sigue a la vista, el navegador puede seguir pidiendo
  cuadros.

### Resultado por navegador

Mediciones reales tomadas el 2026-12-21 en Windows sobre el export web `build/web-983` (ronda 3).
Cada navegador Chromium se abrió sin los tres `--disable-*` que alteran el segundo plano.
El script desconectó CDP mientras la pestaña estuvo oculta.
Validó los eventos `visibilitychange` de salida y regreso, la muestra final visible y la duración continua entre ambos eventos.
Comparó el progreso de la primera consulta visible tras el regreso contra `eventoOcultar.consulta_motor.progreso`.

| Navegador | Carga inicial (30 s oculta) | Carga entre noches (10 s oculta) | Noche (60 s oculta, `?jornada=6`) | Estado |
|---|---|---|---|---|
| Chrome `159.0.8154.112` (escritorio, `1536×760`) | Oculta `29979 ms` (`rAF 558 → 558`, `0` consultas ocultas). Última publicada `0.25 → 0.25`. Motor al ocultarse `0.25` → 1.ª consulta visible al reanudar `0.4773` (estado `1`, avanzó). Barra `0 → 0`, cola `0 → 0`, volvió en `6368 ms`, 1 aviso | Oculta `10015 ms` (`rAF 815 → 815`). Barra `0.2917 → 0.2917`, cola `2 → 4`, volvió en `1103 ms`, 1 aviso | Oculta `59821 ms` (`rAF 767 → 767`). Pedido con wifi confirmado. `20:03 → 21:06` (`3757 s`, esperado `3757 ± 376 s`), respuestas `0 → 2`, sin errores | Medido (válido) |
| Edge `159.0.4402.72` (escritorio, `1536×760`) | Oculta `29979 ms` (`rAF 106 → 106`, `0` consultas ocultas). Última publicada `0.25 → 0.25`. Motor al ocultarse `0.25` → 1.ª consulta visible al reanudar `0.4773` (estado `1`, avanzó). Barra `0 → 0`, cola `0 → 0`, volvió en `7426 ms`, 1 aviso | Oculta `9861 ms` (`rAF 781 → 781`). Barra `0.2917 → 0.3422`, cola `6 → 6`, volvió en `483 ms`, 1 aviso | Oculta `60021 ms` (`rAF 722 → 722`). Pedido con wifi confirmado. `20:03 → 21:06` (`3765 s`, esperado `3765 ± 377 s`), respuestas `0 → 2`, sin errores | Medido (válido) |
| Chrome `159.0.8154.112` (emulación móvil `412×915`, no es teléfono físico) | Oculta `29961 ms` (`rAF 127 → 127`, `0` consultas ocultas). Última publicada `0.5 → 0.5`. Motor al ocultarse `0.5` → 1.ª consulta visible al reanudar `0.5` (estado `1`, sin avance observado). Barra `0.0375 → 0.0375`, cola `0 → 0`, volvió en `5937 ms`, 1 aviso | Oculta `9553 ms` (`rAF 837 → 837`). Barra `0.2917 → 0.2917`, cola `6 → 6`, volvió en `400 ms`, 1 aviso | Oculta `60011 ms` (`rAF 530 → 530`). Sin pedido (`--movil`). `20:00 → 21:04` (`3822 s`, esperado `3822 ± 382 s`), sin errores | Medido (emulado) |
| Firefox `155.0` (escritorio, Playwright) | Bloqueado: WebGL2 deshabilitado incluso con `webgl.force-enabled=true` | Sin medir | Sin medir | Pendiente (manual) |
| Safari real (macOS / iOS) | Sin macOS ni iOS en esta máquina (WebKit de Playwright no equivale a Safari real) | Sin medir | Sin medir | Pendiente (manual) |
| Teléfono físico (iOS / Android) | Sin dispositivo conectado en esta máquina | Sin medir | Sin medir | Pendiente (manual) |

Mientras la pestaña está oculta, no corren cuadros (`rAF` detenido, `0` consultas del motor).
Por eso no se puede medir el avance intermedio durante la ausencia.
El progreso de `window.__cargaLectura` sólo refleja el último valor publicado antes de ocultar.
Al reanudar, antes de completar la carga, se tomó la primera consulta visible tras el evento `visibilitychange` de regreso.
En Chrome y Edge de escritorio pasó de `0.25` al ocultarse a `0.4773` al reanudar (estado `1`).
No permite saber en qué instante ocurrió ese avance mientras no hubo cuadros.
En Chrome móvil emulado pasó de `0.5` al ocultarse a `0.5` al reanudar (estado `1`), sin avance observado en ese cuadro.
La barra nunca retrocedió y `[carga] almacén en pantalla` salió exactamente una vez en carga inicial y entre noches.
En la noche, el reloj descontó exactamente el tiempo real multiplicado por el ritmo (`60`) y entregó las 2 respuestas al volver.
En Chrome móvil emulado ocurrió lo mismo sin errores, aunque falta probar un teléfono físico.
Nota sobre el entorno: Playwright buscó `chromium-1243` y el caché tenía `chromium-1234`.
Por eso el perfil móvil se corrió con `--canal=chrome --movil`.

### Cómo medirlo

Con el export web servido localmente (`python .github/scripts/servir_export.py export/web 8060`) y
Playwright instalado:

```powershell
node .github/scripts/medir_segundo_plano.mjs http://localhost:8060 reports/segundo-plano-chrome.json
node .github/scripts/medir_segundo_plano.mjs http://localhost:8060 reports/segundo-plano-edge.json --canal=msedge
node .github/scripts/medir_segundo_plano.mjs http://localhost:8060 reports/segundo-plano-chrome-movil.json --canal=chrome --movil
node .github/scripts/medir_segundo_plano.mjs http://localhost:8060 reports/segundo-plano-firefox.json --navegador=firefox
```

En Chrome y Edge, el script excluye los tres `--disable-*` que alteran el segundo plano.
También lanza el binario directo y desconecta CDP mientras la pestaña queda oculta.
Así evita que `Emulation.setFocusEmulationEnabled(true)` mantenga `document.hidden` en `false`.
Registra `visibilitychange`, la consulta real del motor (`ResourceLoader.load_threaded_get_status`), `window.__cargaLectura`, `pintarBarraCarga`, `window.godot_programas_en_cola` y `rAF`.
También cubre la carga entre noches (`?jornada=1&cierre=1`) y la noche con pedido confirmado con wifi (`?jornada=6`).
Invalida la muestra si falta el evento `visibilitychange` de salida o regreso.
También invalida si la muestra final no está visible, volvió antes de tiempo o terminó antes de ocultarse.
También invalida avisos distintos de 1, reloj fuera de tolerancia o respuestas faltantes en escritorio con pedido.

#### Procedimiento manual

Usar este procedimiento en Firefox, Safari real (macOS/iOS) y teléfonos físicos.

1. Abrir el export web con la consola de desarrollo abierta.
2. Pulsar «Nuevo juego».
   Al aparecer «CARGANDO», cambiar de pestaña o minimizar por 30 s.
3. Volver y anotar `window.__cargaLectura`, la barra y `window.godot_programas_en_cola`.
   Medir cuánto tarda `[carga] almacén en pantalla` tras volver.
   Confirmar que sale una sola vez y que la barra no retrocede.
4. Repetir con `?jornada=1&cierre=1` y ocultar 10 s durante la carga entre noches.
5. En `?jornada=6`, enviar un pedido real y ocultar la pestaña 60 segundos.
   Al volver, comprobar el salto del reloj y la llegada de la respuesta.
6. En un teléfono físico, cambiar de app entre 30 y 60 s en carga y noche.
   Confirmar que retoma o recarga limpio, sin congelarse ni mostrar errores.

