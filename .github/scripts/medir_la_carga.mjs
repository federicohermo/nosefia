// Medir cuánto tarda el juego en mostrar el menú y en entrar al almacén, en un Chrome de verdad.
//
//     npm install --no-save playwright
//     python .github/scripts/servir_export.py export/web 8060     (en otra terminal)
//     node .github/scripts/medir_la_carga.mjs http://localhost:8060
//     node .github/scripts/medir_la_carga.mjs http://localhost:8060 reports/carga.json
//     node .github/scripts/medir_la_carga.mjs http://localhost:8060 reports/carga.json --sin-ventana
//     node .github/scripts/medir_la_carga.mjs http://localhost:8060 carga.json --sin-ventana --software --corridas=1
//
// ## Qué mide
//
// Tres tiempos, todos desde la navegación:
//
// - **overlay:** el shell de Godot saca `#status` del DOM. Hasta ahí, el navegador bajó el
//   `.wasm` y el `.pck` enteros.
// - **menú:** el juego escribe `[carga] menú visible` en la consola.
// - **almacén:** el juego escribe `[carga] almacén en pantalla`. El script elige «Nuevo juego»
//   apenas ve el aviso del menú. El clic va a la altura del botón con la ventana de 1536×760
//   que abre el script: con otro tamaño, el botón queda en otro lado.
//
// Y dos conteos, entre el clic y el aviso del almacén:
//
// - **programas:** las llamadas a `linkProgram` de WebGL2.
// - **fuentes_distintas:** los pares distintos de fuentes de vértices y de fragmentos entre
//   esos programas.
//
// Hace tres corridas con contextos HTTP nuevos dentro del mismo Chrome. El navegador puede
// conservar su caché de shaders entre corridas: la primera y las siguientes se informan aparte.
// Usa la sincronización de cuadros habitual del navegador; quitarla para medir FPS puede
// aumentar la contención durante la lectura de recursos y falsear la espera de carga.
//
// `cuadro_mas_largo_ms` es el mayor intervalo sin un callback de `requestAnimationFrame`, desde
// el clic hasta el aviso del almacén. Incluye el tramo final que termina en ese aviso.
//
// --sin-enlace-en-paralelo le niega `KHR_parallel_shader_compile` a la página. La plantilla
// enlaza entonces cada programa al pedirlo, como en un navegador sin la extensión.
//
// **Abre una ventana y tiene que quedar a la vista**: un Chrome tapado casi no pide cuadros.
// --sin-ventana evita esa pausa para medir la carga mientras se usa otra aplicación. Registra
// el renderer real y falla si Chrome usa renderizado por software. No mide la presentación
// de una ventana ni reemplaza un benchmark de FPS durante la partida.
//
// --software fuerza SwiftShader en el Chromium de Playwright, sin ventana, y lo registra. Sirve
// para contar programas en una máquina sin GPU, como la CI: el conteo depende de los materiales
// del juego, no de la GPU. Los tiempos de esa medición no describen la carga de un jugador.
//
// --corridas=N cambia las 3 corridas por N.
//
// Cada corrida registra también si la página vio `KHR_parallel_shader_compile`.
//
// Los tiempos no tienen umbral: dependen de la máquina. Sirven para comparar un cambio contra
// el anterior en el mismo equipo. Los conteos sí lo tienen: `tope_de_carga.py` los controla.

import { writeFileSync } from 'node:fs';
import { chromium } from 'playwright';

const ESPERA = 300_000;
const AVISO_DEL_MENU = '[carga] menú visible';
const AVISO_DEL_ALMACEN = '[carga] almacén en pantalla';
const ALTURA_DE_NUEVO_JUEGO = 0.56;

const argumentos = process.argv.slice(2).filter((argumento) => !argumento.startsWith('--'));
const url = argumentos[0];
if (!url) {
  console.error('uso: node .github/scripts/medir_la_carga.mjs <URL> [salida.json]');
  process.exit(2);
}
const salida = argumentos[1];
const sinVentana = process.argv.includes('--sin-ventana');
const sinEnlaceEnParalelo = process.argv.includes('--sin-enlace-en-paralelo');
const software = process.argv.includes('--software');
const opcionDeCorridas = process.argv.find((argumento) => argumento.startsWith('--corridas='));
const CORRIDAS = opcionDeCorridas ? Number(opcionDeCorridas.split('=')[1]) : 3;
if (!Number.isInteger(CORRIDAS) || CORRIDAS < 1) {
  console.error(`--corridas necesita un entero positivo: ${opcionDeCorridas}`);
  process.exit(2);
}

const navegador = await chromium.launch({
  ...(software ? {} : { channel: 'chrome' }),
  headless: sinVentana || software,
  args: [
    '--window-size=1600,900',
    '--disable-backgrounding-occluded-windows',
    '--disable-renderer-backgrounding',
    '--disable-background-timer-throttling',
    ...(sinVentana && process.platform === 'win32' && !software ? ['--use-angle=d3d11'] : []),
    // Desde Chrome 137, WebGL no cae solo en SwiftShader: hay que pedirlo.
    ...(software ? ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--disable-dev-shm-usage'] : []),
  ],
});

function rendererRechazado(gpu, { sinVentana, software }) {
  if (!sinVentana && !software) return false;
  if (!gpu) return true;
  return !software && /swiftshader|llvmpipe|software|basic render driver|warp/i.test(gpu);
}

function aviso(pagina, texto) {
  return new Promise((listo) => {
    pagina.on('console', (mensaje) => {
      if (mensaje.text().includes(texto)) listo(Date.now());
    });
  });
}

function dentroDe(promesa, que) {
  let temporizador;
  const plazo = new Promise((_, falla) =>
    temporizador = setTimeout(() => falla(new Error(`no llegó ${que} en ${ESPERA / 1000} s`)), ESPERA)
  );
  return Promise.race([promesa, plazo]).finally(() => clearTimeout(temporizador));
}

// Corre adentro de la página, antes que el juego.
function vigilarLaPagina({ avisoDelAlmacen, sinEnlaceEnParalelo }) {
  const cuadros = (window.__cuadros = { anterior: null, masLargo: 0, cerrado: false });
  const registrar = console.log;
  console.log = (...args) => {
    if (!cuadros.cerrado && String(args[0]).includes(avisoDelAlmacen)) {
      // El aviso puede llegar durante el bloqueo, antes del próximo callback de cuadro.
      if (cuadros.anterior !== null) {
        cuadros.masLargo = Math.max(cuadros.masLargo, performance.now() - cuadros.anterior);
      }
      cuadros.cerrado = true;
    }
    registrar.apply(console, args);
  };
  const cuadro = (ahora) => {
    if (cuadros.cerrado) return;
    if (cuadros.anterior !== null) {
      cuadros.masLargo = Math.max(cuadros.masLargo, ahora - cuadros.anterior);
    }
    cuadros.anterior = ahora;
    requestAnimationFrame(cuadro);
  };
  requestAnimationFrame(cuadro);
  if (sinEnlaceEnParalelo) {
    const extension = 'KHR_parallel_shader_compile';
    const webgl = WebGL2RenderingContext.prototype;
    const pedir = webgl.getExtension;
    const listar = webgl.getSupportedExtensions;
    webgl.getExtension = function (nombre) {
      return nombre === extension ? null : pedir.call(this, nombre);
    };
    webgl.getSupportedExtensions = function () {
      return listar.call(this)?.filter((nombre) => nombre !== extension) ?? null;
    };
  }
}

// Corre en la página, antes que el juego. Dos programas con el mismo par de fuentes cuestan
// una sola compilación: Chrome reutiliza la primera.
function contarEnlaces(avisoDelAlmacen) {
  const enlaces = (window.__enlaces = { programas: 0, fuentes: new Set() });
  let cerrado = false;
  const registrar = console.log;
  console.log = (...args) => {
    if (String(args[0]).includes(avisoDelAlmacen)) cerrado = true;
    registrar.apply(console, args);
  };
  const enlazar = WebGL2RenderingContext.prototype.linkProgram;
  WebGL2RenderingContext.prototype.linkProgram = function (programa) {
    // El juego puede enlazar otros programas antes de que Playwright lea el conteo.
    if (cerrado) return enlazar.call(this, programa);
    enlaces.programas++;
    const fuentes = this.getAttachedShaders(programa).map(
      (shader) => `${this.getShaderParameter(shader, this.SHADER_TYPE)}\n${this.getShaderSource(shader)}`
    );
    enlaces.fuentes.add(fuentes.sort().join('\0'));
    return enlazar.call(this, programa);
  };
}

// Si el plazo vence, lo que se midió hasta ahí es el único dato que deja la corrida. La página
// puede estar bloqueada compilando, así que la lectura no espera más de 10 s.
async function leerLoMedido(pagina) {
  const lectura = pagina
    .evaluate(() => ({
      programas: window.__enlaces.programas,
      fuentes_distintas: window.__enlaces.fuentes.size,
    }))
    .catch(() => ({}));
  const plazo = new Promise((listo) => setTimeout(() => listo({}), 10_000).unref());
  return Promise.race([lectura, plazo]);
}

async function corrida() {
  const contexto = await navegador.newContext({ viewport: { width: 1536, height: 760 } });
  const pagina = await contexto.newPage();
  const parcial = {};
  const desde = Date.now();
  await pagina.addInitScript(vigilarLaPagina, {
    avisoDelAlmacen: AVISO_DEL_ALMACEN, sinEnlaceEnParalelo,
  });
  await pagina.addInitScript(contarEnlaces, AVISO_DEL_ALMACEN);
  try {
    await pagina.mouse.move(768, 760 * ALTURA_DE_NUEVO_JUEGO);
    const menu = aviso(pagina, AVISO_DEL_MENU);
    const almacen = aviso(pagina, AVISO_DEL_ALMACEN);
    await pagina.goto(url, { waitUntil: 'load', timeout: ESPERA });
    await pagina.waitForSelector('#status', { state: 'detached', timeout: ESPERA });
    const overlay = Date.now() - desde;
    parcial.overlay = overlay;
    const { gpu, enlace_en_paralelo } = await pagina.evaluate(() => {
      const gl = document.createElement('canvas').getContext('webgl2');
      const info = gl?.getExtension('WEBGL_debug_renderer_info');
      return {
        gpu: info ? gl.getParameter(info.UNMASKED_RENDERER_WEBGL) : null,
        enlace_en_paralelo: Boolean(gl?.getExtension('KHR_parallel_shader_compile')),
      };
    });
    if (rendererRechazado(gpu, { sinVentana, software })) {
      throw new Error(`la medición sin ventana exige GPU real o --software; renderer: ${gpu}`);
    }
    const vioElMenu = (await dentroDe(menu, 'el aviso del menú')) - desde;
    parcial.menu = vioElMenu;
    // El aviso sale antes del primer cuadro del menú: se espera ese cuadro para que el botón
    // ya esté dibujado cuando llega el clic.
    await pagina.evaluate(
      () => new Promise((listo) => requestAnimationFrame(() => requestAnimationFrame(listo)))
    );
    const lienzo = await pagina.locator('canvas').boundingBox();
    await pagina.evaluate(() => {
      window.__cuadros.masLargo = 0;
      window.__cuadros.anterior = performance.now();
    });
    await pagina.evaluate(() => {
      window.__enlaces.programas = 0;
      window.__enlaces.fuentes.clear();
    });
    const clic = Date.now() - desde;
    parcial.clic = clic;
    await pagina.mouse.click(
      lienzo.x + lienzo.width / 2,
      lienzo.y + lienzo.height * ALTURA_DE_NUEVO_JUEGO
    );
    const entro = (await dentroDe(almacen, 'el aviso del almacén')) - desde;
    const cuadroMasLargo = await pagina.evaluate(() => Math.round(window.__cuadros.masLargo));
    const enlaces = await pagina.evaluate(() => ({
      programas: window.__enlaces.programas,
      fuentes_distintas: window.__enlaces.fuentes.size,
    }));
    return {
      overlay, menu: vioElMenu, clic, almacen: entro, desdeElClic: entro - clic,
      cuadro_mas_largo_ms: cuadroMasLargo, gpu, enlace_en_paralelo, ...enlaces,
    };
  } catch (error) {
    error.parcial = { ...parcial, transcurrido: Date.now() - desde, ...(await leerLoMedido(pagina)) };
    throw error;
  } finally {
    await contexto.close();
  }
}

function mediana(valores) {
  const orden = [...valores].sort((a, b) => a - b);
  return orden[Math.floor(orden.length / 2)];
}

const corridas = [];
function guardar(medianas, extra = {}) {
  if (!salida) return;
  writeFileSync(salida, JSON.stringify({ url, fecha: new Date().toISOString(), ...extra, corridas, medianas,
    condiciones: { navegador: navegador.version(), viewport: { ancho: 1536, alto: 760 },
      sincronizacionHabitual: true, cpuLimitada: false, contextosHTTPNuevos: true,
      sinVentana, sinEnlaceEnParalelo, software,
      cacheDeShadersCompartida: 'posible dentro del mismo navegador' } }, null, 1));
  console.log(`guardado en ${salida}`);
}

try {
  for (let i = 0; i < CORRIDAS; i++) {
    const medida = await corrida();
    corridas.push(medida);
    console.log(
      `corrida ${i + 1}: overlay ${medida.overlay} ms   menú ${medida.menu} ms   ` +
        `almacén ${medida.almacen} ms`
    );
  }
} catch (error) {
  if (error.parcial) {
    guardar({}, { incompleta: true, error: error.message, parcial: error.parcial });
  }
  throw error;
} finally {
  await navegador.close();
}

const medianas = Object.fromEntries(
  ['overlay', 'menu', 'almacen'].map((clave) => [clave, mediana(corridas.map((c) => c[clave]))])
);
console.log(
  `\nmediana: overlay ${medianas.overlay} ms   menú ${medianas.menu} ms   ` +
    `almacén ${medianas.almacen} ms`
);
console.log(
  `desde el clic: primera ${corridas[0].desdeElClic} ms; ` +
    `siguientes ${corridas.slice(1).map((c) => c.desdeElClic + ' ms').join(', ')}`
);
console.log(
  `programas y fuentes distintas: ${corridas.map((c) => `${c.programas} y ${c.fuentes_distintas}`).join('; ')}`
);

guardar(medianas);
