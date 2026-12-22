# Despliegue

**Cada push a `main` deja una web jugable.** El juego se exporta a Web con Godot headless en
GitHub Actions, y se publica en Vercel. Después se verifica que se juegue, que es la mitad que
no es obvia.

| Qué | Dónde |
|---|---|
| El workflow | [`.github/workflows/desplegar.yml`](../../.github/workflows/desplegar.yml) |
| El preset | `export_presets.cfg`, el preset de plataforma Web: nombre y destino están ahí |
| Los headers | `vercel.json` |
| La versión del motor | `.godot-version` |
| La preparación de la plantilla web | [`.github/scripts/preparar_plantilla_web.py`](../../.github/scripts/preparar_plantilla_web.py) |
| La precompresión Brotli del export | [`.github/scripts/comprimir_export_web.py`](../../.github/scripts/comprimir_export_web.py) |
| El parche y la receta de compilación | [`.github/patches/godot-web-compilacion.json`](../../.github/patches/godot-web-compilacion.json) |
| El veredicto del export | `.claude/scripts/verificar_export.py` |
| El veredicto de la URL | `.claude/scripts/verificar_despliegue.py` |
| El humo en un navegador | `.github/scripts/humo_en_navegador.mjs` |
| Las capturas en teléfono y tablet | [`.github/scripts/capturar_pantallas.mjs`](../../.github/scripts/capturar_pantallas.mjs) |

## Qué lo dispara

**Un push a `main`, y nada más.** `staging` recibe cada PR de spec, así que desplegar desde ahí
publicaría trabajo a medio integrar sobre la URL que mira la cátedra — ver
[ramas](./ramas.md). Para rehacer una entrega sin inventar un commit está el
`workflow_dispatch`: Actions → *desplegar* → *Run workflow*.

## Los secretos

Van en **Settings → Secrets and variables → Actions**. Sin cualquiera de ellos el workflow
**falla en el primer paso nombrándolo**, antes de preparar la plantilla. La alternativa es
enterarse tarde, por un error de la CLI que no lo nombra.

| Secreto | De dónde sale |
|---|---|
| `VERCEL_TOKEN` | Vercel → Account Settings → Tokens → *Create* |
| `VERCEL_ORG_ID` | `vercel link` en local, y sale en `.vercel/project.json` como `orgId` |
| `VERCEL_PROJECT_ID` | el mismo archivo, `projectId` |

`.vercel/` está en el `.gitignore`: es donde la CLI escribe ese vínculo, y adentro va el `orgId`
de la cuenta.

## Y apagarle la Deployment Protection al proyecto

**Un proyecto de Vercel nace con la protección encendida.** Con eso, los archivos del juego
contestan `302` a `vercel.com/sso-api` en vez de servirse. Los dos verificadores de abajo salen
rojos aunque el export esté perfecto: no llegan a mirar el juego, miran una pantalla de login.

Se apaga en **Project → Settings → Deployment Protection**. Si la producción tiene que quedar
protegida, hay que darle a la CI un `VERCEL_AUTOMATION_BYPASS_SECRET` y mandarlo en cada
petición. Pero entonces *nadie de afuera puede jugar*. Con la protección puesta,
`verificar_despliegue.py` nombra cada `302` y su destino.

## Los tres veredictos, y por qué no alcanza con uno

**El código de salida del export no dice nada.** `--export-release "Web"` puede terminar con
`Program crashed with signal 11` y **devolver 0**. Un paso de CI que mire el `$?` sale verde con
un directorio a medio escribir. Por eso el export corre con `|| true`, y quien decide es
`verificar_export.py`. Qué archivos pide y qué tamaños acepta lo declara `lib/despliegue.py`.

**Contestar 200 no es servir un juego.** `verificar_despliegue.py <URL>` le pide los archivos
del juego a la URL publicada. Falla si alguno da 404, si falta un header de aislamiento, si el
`Cache-Control` no revalida o si el `.wasm` no viene con su tipo.

**Y cargar no es arrancar.** `humo_en_navegador.mjs` abre la URL en un Chromium de verdad.
Falla si `crossOriginIsolated` es `false`, si el overlay de carga sigue en la página o si hubo
un error de consola. Es el único paso que mira lo que ve una persona: los dos de arriba
pueden estar en verde con la pantalla en negro.

## Las pantallas en teléfono y tablet

`capturar_pantallas.mjs <URL> <carpeta>` abre una build web en un Chromium que emula un teléfono
(390×844 y 844×390) y una tablet (820×1180 y 1180×820), con toque. Guarda una captura por
pantalla y orientación, y sale con 1 ante un error de consola o una pantalla a la que no llega.

El despliegue lo corre antes de publicar, sobre el export recién hecho y por software. Las
capturas quedan en el artefacto `pantallas` de la corrida. Para correrlo a mano:

```bash
npm install --no-save playwright && npx playwright install chromium
python .github/scripts/servir_export.py export/web 8060     # en otra terminal
node .github/scripts/capturar_pantallas.mjs http://localhost:8060 reports/pantallas
```

`--dispositivo=telefono-vertical` corre uno solo. `--parametros=…` suma parámetros a la búsqueda
de la URL. Cada pantalla nueva se declara en `RECORRIDOS`, adentro del script.

## El par preset↔headers

**Es un par, y las dos mitades viven en archivos distintos.** El preset exporta con hilos
(`variant/thread_support=true`), y el `index.js` que genera Godot usa `SharedArrayBuffer`. Sin
los headers de aislamiento que manda `vercel.json`, el deploy contesta 200, el HTML carga y
**el juego aborta antes de dibujar un pixel**.

Apagar los hilos sin sacar los headers, o al revés, es un cambio de una línea que nadie nota.
Por eso lo ata un gate: `.claude/scripts/tests/test_despliegue.py` cruza los dos archivos y
pone rojo el nodo `harness` en las dos direcciones.

Y el `Cache-Control` va con `must-revalidate` porque **ningún archivo que Godot exporta lleva
hash en el nombre**: siempre `index.wasm`, `index.pck`, `index.js`. Un caché largo le serviría
la build anterior a quien ya entró una vez — que en una cátedra es el docente que vuelve a
mirar.

## Por qué exporta Actions y no Vercel

Los runners de Vercel no tienen Godot, y las export templates no entran en su build cache: se
bajarían enteras en *cada* deploy. El caché de Actions sí las aguanta. Vercel recibe un
directorio ya construido. Los límites de cada caché están en la documentación de cada
servicio.

### Y por eso `vercel.json` apaga el deploy automático de Git

El proyecto **está vinculado al repo**. Sin apagarlo, la integración de Vercel construye **la
raíz** en cada push: sin Godot, sin export, sin juego. No falla: publica un sitio que
contesta **404**.

Y con `desplegar.yml` en `main` serían **dos caminos publicando sobre el mismo proyecto en el
mismo push**. El alias de producción queda para el que termine último: el juego o el 404.

```json
"git": { "deploymentEnabled": false }
```

Lo ata `test_despliegue.py`, porque es una línea que se borra sin querer. El síntoma, un 404 en
producción con Actions en verde, no la nombra. La opción es de
[Git configuration](https://vercel.com/docs/project-configuration/git-configuration), y sólo
gobierna los deploys **automáticos**: el `vercel deploy` explícito del workflow sigue andando.

## La plantilla web

El preset usa `res://build/templates/web_release.zip` como `custom_template/release`. La plantilla
incluye el parche de compilación de shaders medido en [rendimiento](../guides/rendimiento.md).
El editor usa Godot oficial. El export de debug usa la plantilla oficial. El motor nativo
conserva su código.

La preparación corrige también la copia del framebuffer de Emscripten: consulta si el recorte
está habilitado con `isEnabled`, conservando su estado al terminar de copiar. La consulta con
`getParameter` sincronizaba con la GPU en cada cuadro y produjo bloqueos medidos en la partida.
Se corrige el JavaScript generado del ZIP, sin modificar el WASM. El preparador rechaza una
plantilla que conserve esa consulta o cambie el código esperado de la copia. La CI prueba que
el export conserva tanto el recorte habilitado como el deshabilitado y el framebuffer anterior.

El parche hace estas cosas, todas bajo `WEB_ENABLED`:

- **No compila las variantes predeterminadas** de un shader. Compila sólo la que pide un dibujo.
- **Enlaza los shaders de escena en paralelo**, con `KHR_parallel_shader_compile`. Publica la
  cola de programas en `window.godot_programas_en_cola`, y el calentamiento la espera. Sin la
  extensión, compila al primer uso.
- **Consulta el estado de la copia de pantalla sólo al crearla.** El motor lo consultaba en cada
  cuadro en que un material 3D lee la pantalla o la profundidad. En el navegador, esa consulta
  espera a la GPU: medido el 2026-10-14, entre 1 y 2,4 ms del hilo principal por cuadro.
- **No separa variantes por luces omni y focos.** Un bucle de luces vacío dibuja igual que uno
  apagado, y cada variante es un enlace más.
- **Aproxima la luz de área con un punto representativo.** El código LTC exacto era la mayor
  parte del tiempo de enlace de cada variante iluminada. Firefox no tiene enlace en paralelo y
  compila uno por uno: medido el 2026-10-18 sobre los shaders del juego, de 56 s a 24,5 s.
- **Puede apagar las luces de área sin enlace en paralelo**, con la opción de proyecto
  `rendering/web/area_lights_need_parallel_link`. El juego la prende: hoy sólo Firefox cae en
  ese caso. Medido el 2026-10-19, la carga baja de 36 s a 25 s, y la imagen cambia menos de 1
  sobre 255.
- **No separa variantes por sondas de reflejo.** Una sonda sin caja no aporta nada: la variante
  de dos sondas dibuja igual que la de una o la de ninguna. Cada material enlaza una variante y
  no tres. Medido el 2026-10-19, Firefox enlaza 94 programas en vez de 133, y la preparación
  baja de 21 s a 14 s.
- **Un material sin luz no separa variantes por luces ni por lightmaps.** Su código no los usa.

La receta también apaga los módulos del motor que el juego no usa. Son red, navegación 2D y 3D,
física 2D, XR, CSG, glTF y video, y los cargadores de imágenes que sólo usa el importador. Brotli
queda: la fuente por defecto del motor viene en WOFF2. Usa el servidor de texto simple, sin ICU.
El motor compila menos y el WASM pesa menos. Si el juego empieza a usar uno de esos módulos, hay
que sacarlo de `OPCIONES` en el preparador.

`test_plantilla_web.py` falla si el parche agrega una línea fuera de `WEB_ENABLED`.

`preparar_plantilla_web.py` lee la receta del repo. Comprueba la versión del motor y las
huellas de la fuente y del parche. La receta trae la huella de cada archivo que el parche toca,
sin tocar y modificado. El preparador las comprueba antes y después de aplicarlo. Un archivo
del parche sin huella en la receta frena la preparación. Sin argumentos, valida la plantilla
guardada en `build/templates` y compila cuando falta o quedó desactualizada. La receta fija el
SDK y las opciones de compilación. Los ZIP generados quedan fuera de Git.

La primera compilación local medida tarda unos 30 minutos. Las siguientes preparaciones
reutilizan la plantilla validada.

**El despliegue no compila la plantilla: la baja.** La receta declara en `plantilla_publicada`
la URL del ZIP en una release del repo, y su `receta_sha256`, `zip_sha256` y `wasm_sha256`. El
paso de `desplegar.yml` corre `preparar_plantilla_web.py --descargar`. Comprueba la receta, baja
el ZIP, comprueba `zip_sha256` antes de abrirlo y lo importa. Sale con 1 en cuatro casos: falta
`plantilla_publicada`, su receta no coincide con la actual, la descarga falla o una huella no
coincide. El mensaje nombra `construir-plantilla-web.yml`. Un PR que cambia el parche sin
publicar una plantilla nueva deja el despliegue rojo, y no compila.

### Publicar una plantilla nueva

Cuando cambian el parche, las opciones o `.godot-version`:

1. Correr `construir-plantilla-web.yml` desde la pestaña Actions (`workflow_dispatch`), en la
   rama con la receta nueva. Tarda unos 20 minutos y deja el artefacto `plantilla-web`: el ZIP
   y `plantilla.json` con las tres huellas.
2. Crear una release del repo, por ejemplo `godot-web-2`, y subirle `web_release.zip`.
3. Abrir un PR que pone la URL de esa release y las huellas de `plantilla.json` en
   `plantilla_publicada`, en `.github/patches/godot-web-compilacion.json`.

El workflow se corre desde una rama sólo si su archivo ya está en la rama por defecto.

Para importar una plantilla local ya compilada, correr el comando de abajo. El ZIP tiene que
ser el que la receta declara en `plantilla_publicada`:

```bash
python .github/scripts/preparar_plantilla_web.py --desde tmp/godot-web/web-enlace-en-paralelo.zip
```

Para bajar la plantilla publicada, como lo hace el despliegue:

```bash
python .github/scripts/preparar_plantilla_web.py --descargar
```

Para comprobar la plantilla guardada sin compilar, correr:

```bash
python .github/scripts/preparar_plantilla_web.py --comprobar
```

## Una partida de prueba por la URL

Toda build web, también la publicada desde `main`, lee la búsqueda de la URL y arranca una partida
de prueba. **Sin parámetros se juega igual que siempre.** Fuera de la web no hace nada. Ejemplo:

```text
…/?jornada=6&cierre=60&camino=6C&completas=1
```

| Parámetro | Valor | Qué hace |
|---|---|---|
| `jornada` | entero de una jornada de la partida | El guardado queda en esa jornada, y «Continuar» entra directo. Pisa el guardado del jugador. Con otro valor se ignoran todos los parámetros. |
| `camino` | la hipótesis en que termina el camino | Elige las hipótesis de las jornadas anteriores a `jornada` y deja en el expediente las pistas que exigen. Sin `jornada` o con una identidad que el caso no tiene, se ignora. |
| `cierre` | segundos reales | Al arrancar el turno de esa jornada, el reloj avanza hasta que faltan esos segundos para el cierre. Una sola vez por carga de la página. |
| `completas` | `1` o `0` | Con `1`, las obligatorias de esa jornada arrancan cumplidas y siguen cumplidas hasta el cierre. |
| `logros` | `1` | La pantalla de logros, la del menú y la de la pausa, muestra todos los logros, finales y pistas como ganados. Otro valor se ignora. |
| `joystick` | `1`, `xbox`, `ps` o `nintendo` | La pestaña JOYSTICK de Controles se ve como con un joystick conectado. Con un nombre, además fija la familia de los glifos. Otro valor se ignora. |
| `tactil` | `1` | El juego queda en modo táctil hasta recargar, también con mouse. Otro valor se ignora. |
| `debug_entrada` | `1` | Habilita las flechas de la fila ENTRADA en Configuraciones y la pestaña TÁCTIL en Controles aunque el navegador no soporte toques. Otro valor se ignora. |

El guardado se escribe una sola vez por carga de la página: «Volver al menú» no lo repite. `cierre`
y `completas` valen sólo en la jornada configurada.

`logros`, `joystick`, `tactil` y `debug_entrada` valen sólo en esa sesión. **No escriben el archivo de logros ni las
preferencias guardadas.** Al recargar sin el parámetro, el jugador conserva sus logros, controles y
modo de entrada. La fila ENTRADA y la pestaña TÁCTIL vuelven a quedar bloqueadas. No necesitan `jornada`. Con cualquiera de estos parámetros la cuenta no
sincroniza: para probar el campo del email en un teléfono, abrir sin parámetros y tocar la pantalla.

El camino se nombra por su última hipótesis. Las anteriores salen de los datos del caso. La
anterior es la de la jornada previa cuyo camino contiene las pistas que la siguiente exige. Una
hipótesis nueva entra sola. Estos son los caminos que el caso tiene hoy:

| `camino` | Cadena de hipótesis |
|---|---|
| `2A` | `2A` |
| `2B` | `2B` |
| `2P` | `2P` |
| `5A` | `2A` → `5A` |
| `5B` | `2A` → `5B` |
| `5P` | `5P` |
| `6A` | `2A` → `5A` → `6A` |
| `6B` | `2A` → `5A` → `6B` |
| `6C` | `2A` → `5B` → `6C` |
| `6L` | `6L` |
| `6P` | `6P` |

## Rehacerlo a mano

Para publicar sin pasar por Actions, o para reproducir un fallo del workflow, es esto. Va desde
la raíz del repo, con `GODOT_BIN` apuntando a la versión de `.godot-version`:

```bash
python .github/scripts/preparar_plantilla_web.py
mkdir -p export/web
"$GODOT_BIN" --headless --path . --export-release "Web" export/web/index.html || true
python .claude/scripts/verificar_export.py export/web   # el veredicto NO es el $? de arriba
python .github/scripts/preparar_plantilla_web.py --verificar-export export/web

python .github/scripts/comprimir_export_web.py export/web vercel.json
vercel deploy export/web --prod --yes --archive=tgz --token "$VERCEL_TOKEN"

python .claude/scripts/verificar_despliegue.py https://<proyecto>.vercel.app
node .github/scripts/humo_en_navegador.mjs https://<proyecto>.vercel.app
```

`--verificar-export` comprueba que `index.wasm` corresponde a la plantilla preparada.
`verificar_export.py` comprueba que el directorio contiene un export completo. Ambos deben pasar.

Las plantillas oficiales de debug se instalan desde **Editor → Manage Export Templates** o en
`~/.local/share/godot/export_templates/<version>.stable/`. El directorio lleva punto, no guion.
La preparación anterior produce la plantilla de release que usa este preset.
