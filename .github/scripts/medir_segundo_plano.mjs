// Mide qué avanza y qué retoma al volver cuando la pestaña del juego queda oculta durante
// «CARGANDO» (30 s) y durante la noche (60 s).
//
//     npm install --no-save playwright
//     python .github/scripts/servir_export.py export/web 8060     (en otra terminal)
//     node .github/scripts/medir_segundo_plano.mjs http://localhost:8060 reports/segundo-plano.json
//     node .github/scripts/medir_segundo_plano.mjs http://localhost:8060 reports/edge.json --canal=msedge
//     node .github/scripts/medir_segundo_plano.mjs http://localhost:8060 reports/firefox.json --navegador=firefox
//     node .github/scripts/medir_segundo_plano.mjs http://localhost:8060 reports/safari.json --navegador=webkit
//
// Abre una ventana real y NO pasa `--disable-backgrounding-occluded-windows`,
// `--disable-renderer-backgrounding` ni `--disable-background-timer-throttling`: el objetivo es
// observar lo que hace un navegador de jugador al cambiar de pestaña con `context.newPage()`.
//
// Opciones:
//   --navegador=chromium|firefox|webkit   (por defecto: chromium)
//   --canal=chrome|msedge                 (sólo para chromium; por defecto: chrome)
//   --espera-carga=SEG                    (por defecto: 30)
//   --espera-noche=SEG                    (por defecto: 60)

import { writeFileSync } from 'node:fs';
import { chromium, firefox, webkit } from 'playwright';

const ESPERA_TOPE = 300_000;
const AVISO_DEL_MENU = '[carga] menú visible';
const AVISO_DEL_ALMACEN = '[carga] almacén en pantalla';
const ALTURA_DE_NUEVO_JUEGO = 0.56;

const argumentos = process.argv.slice(2).filter((argumento) => !argumento.startsWith('--'));
const url = argumentos[0];
if (!url) {
  console.error('uso: node .github/scripts/medir_segundo_plano.mjs <URL> [salida.json]');
  process.exit(2);
}
const salida = argumentos[1];

function opcion(nombre, defecto) {
  const encontrada = process.argv.find((arg) => arg.startsWith(`--${nombre}=`));
  return encontrada ? encontrada.split('=')[1] : defecto;
}

const nombreNavegador = opcion('navegador', 'chromium');
const canal = opcion('canal', nombreNavegador === 'chromium' ? 'chrome' : undefined);
const esperaCargaSeg = Number(opcion('espera-carga', '30'));
const esperaNocheSeg = Number(opcion('espera-noche', '60'));

if (!Number.isFinite(esperaCargaSeg) || esperaCargaSeg < 0) {
  console.error(`--espera-carga inválido: ${esperaCargaSeg}`);
  process.exit(2);
}
if (!Number.isFinite(esperaNocheSeg) || esperaNocheSeg < 0) {
  console.error(`--espera-noche inválido: ${esperaNocheSeg}`);
  process.exit(2);
}

const motores = { chromium, firefox, webkit };
const motor = motores[nombreNavegador];
if (!motor) {
  console.error(`--navegador inválido: ${nombreNavegador}`);
  process.exit(2);
}

const opcionesDeLanzamiento = {
  headless: false,
  ...(nombreNavegador === 'chromium' && canal ? { channel: canal } : {}),
  ...(nombreNavegador === 'chromium' ? { args: ['--window-size=1600,900'] } : {}),
};

const esperar = (ms) => new Promise((listo) => setTimeout(listo, ms));

async function leerSinGesto(pagina, expresion, cdp) {
  if (cdp) {
    const { result } = await cdp.send('Runtime.evaluate', {
      expression: expresion,
      returnByValue: true,
      userGesture: false,
    });
    return result?.value;
  }
  return pagina.evaluate(expresion);
}

const navegador = await motor.launch(opcionesDeLanzamiento);
const contexto = await navegador.newContext({ viewport: { width: 1536, height: 760 } });
const pagina = await contexto.newPage();
const cdp = nombreNavegador === 'chromium' ? await contexto.newCDPSession(pagina) : null;

const registrosCarga = [];
const errores = [];
let avisosAlmacen = 0;
let menuListo;
let almacenListo;
const promesaMenu = new Promise((listo) => { menuListo = listo; });
const promesaAlmacen = new Promise((listo) => { almacenListo = listo; });

pagina.on('console', (mensaje) => {
  const texto = mensaje.text();
  if (texto.includes('[carga]')) {
    registrosCarga.push({ t_ms: Date.now() - inicio, texto });
  }
  if (texto.includes(AVISO_DEL_MENU)) menuListo(Date.now());
  if (texto.includes(AVISO_DEL_ALMACEN)) {
    avisosAlmacen++;
    almacenListo(Date.now());
  }
  if (mensaje.type() === 'error') {
    errores.push({ t_ms: Date.now() - inicio, tipo: 'console.error', texto });
  }
});
pagina.on('pageerror', (error) => {
  errores.push({ t_ms: Date.now() - inicio, tipo: 'pageerror', texto: String(error) });
});

function conPlazo(promesa, que) {
  let temporizador;
  const plazo = new Promise((_, falla) => {
    temporizador = setTimeout(
      () => falla(new Error(`no llegó ${que} en ${ESPERA_TOPE / 1000} s`)),
      ESPERA_TOPE
    );
  });
  return Promise.race([promesa, plazo]).finally(() => clearTimeout(temporizador));
}

const inicio = Date.now();
const resultado = {
  url,
  fecha: new Date().toISOString(),
  navegador: nombreNavegador,
  canal: canal ?? null,
  version: navegador.version(),
  espera_carga_s: esperaCargaSeg,
  espera_noche_s: esperaNocheSeg,
  carga: {},
  noche: {},
  errores,
};

try {
  await pagina.goto(url, { waitUntil: 'load', timeout: ESPERA_TOPE });
  await pagina.waitForSelector('#status', { state: 'detached', timeout: ESPERA_TOPE });
  await conPlazo(promesaMenu, 'el aviso del menú');
  await esperar(500);
  const lienzo = await pagina.locator('canvas').boundingBox();
  const clic = Date.now();
  await pagina.mouse.click(
    lienzo.x + lienzo.width / 2,
    lienzo.y + lienzo.height * ALTURA_DE_NUEVO_JUEGO
  );
  await esperar(1000);

  const antesDeOcultar = {
    t_ms: Date.now() - clic,
    cola: await leerSinGesto(pagina, 'window.godot_programas_en_cola ?? null', cdp),
    hidden: await leerSinGesto(pagina, 'document.hidden', cdp),
    registros_carga: registrosCarga.length,
  };

  const otra = await contexto.newPage();
  await otra.goto('about:blank');
  await otra.bringToFront();
  await esperar(500);
  const ocultaConfirmada = await leerSinGesto(pagina, 'document.hidden', cdp);

  await esperar(esperaCargaSeg * 1000);

  const antesDeVolver = {
    t_ms: Date.now() - clic,
    cola: await leerSinGesto(pagina, 'window.godot_programas_en_cola ?? null', cdp),
    hidden: await leerSinGesto(pagina, 'document.hidden', cdp),
    registros_carga: registrosCarga.length,
  };

  await pagina.bringToFront();
  const volvioCarga = Date.now();
  await conPlazo(promesaAlmacen, 'el aviso del almacén');
  const finCarga = Date.now();
  await otra.close();

  resultado.carga = {
    oculta_confirmada: ocultaConfirmada,
    antes_de_ocultar: antesDeOcultar,
    antes_de_volver: antesDeVolver,
    cola_bajo_oculta:
      typeof antesDeOcultar.cola === 'number' && typeof antesDeVolver.cola === 'number'
        ? antesDeVolver.cola < antesDeOcultar.cola
        : null,
    tardo_tras_volver_ms: finCarga - volvioCarga,
    avisos_almacen: avisosAlmacen,
    registros: registrosCarga,
  };

  if (esperaNocheSeg > 0) {
    const segunda = await contexto.newPage();
    await segunda.goto('about:blank');
    await segunda.bringToFront();
    await esperar(500);
    const nocheOculta = await leerSinGesto(pagina, 'document.hidden', cdp);
    await esperar(esperaNocheSeg * 1000);
    await pagina.bringToFront();
    await esperar(2000);
    const sigueViva = await leerSinGesto(pagina, 'document.visibilityState', cdp);
    await segunda.close();
    resultado.noche = {
      oculta_confirmada: nocheOculta,
      visibility_al_volver: sigueViva,
      avisos_almacen: avisosAlmacen,
    };
  }
} finally {
  await contexto.close();
  await navegador.close();
}

console.log(JSON.stringify(resultado, null, 2));
if (salida) {
  writeFileSync(salida, JSON.stringify(resultado, null, 2));
  console.log(`guardado en ${salida}`);
}
