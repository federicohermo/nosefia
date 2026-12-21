// Mide qué avanza y qué retoma al volver cuando la pestaña del juego queda oculta durante
// «CARGANDO» (inicial y entre noches) y durante la noche (con reloj corriendo y pedido enviado).
//
//     npm install --no-save playwright
//     python .github/scripts/servir_export.py export/web 8060     (en otra terminal)
//     node .github/scripts/medir_segundo_plano.mjs http://localhost:8060 reports/chrome.json
//     node .github/scripts/medir_segundo_plano.mjs http://localhost:8060 reports/edge.json --canal=msedge
//     node .github/scripts/medir_segundo_plano.mjs http://localhost:8060 reports/chromium-movil.json --canal=chromium --movil
//     node .github/scripts/medir_segundo_plano.mjs http://localhost:8060 reports/firefox.json --navegador=firefox
//
// En Chrome/Edge/Chromium excluye los tres parámetros de Playwright que alteran segundo plano:
// `--disable-background-timer-throttling`, `--disable-backgrounding-occluded-windows` y
// `--disable-renderer-backgrounding`. Además lanza el binario directo y desconecta CDP mientras
// la pestaña queda en segundo plano: Playwright mantiene `Emulation.setFocusEmulationEnabled(true)`
// mientras está adjunto, lo que impide que Chromium ponga `document.hidden = true` y pare `rAF`.
//
// Opciones:
//   --navegador=chromium|firefox|webkit   (por defecto: chromium)
//   --canal=chrome|msedge|chromium        (sólo para chromium; por defecto: chrome)
//   --movil                               (perfil de viewport y tacto móvil)
//   --espera-carga=SEG                    (por defecto: 30)
//   --espera-entre-noches=SEG             (por defecto: 10; 0 omite entre noches)
//   --espera-noche=SEG                    (por defecto: 60; 0 omite noche)
//   --solo=carga|entre-noches|noche       (opcional; por defecto corre las tres)
//   --sin-pedido                          (omite los clics del celular para enviar pedido)

import { spawn } from 'node:child_process';
import { existsSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import http from 'node:http';
import { createRequire } from 'node:module';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const require = createRequire(import.meta.url);
const { chromium, firefox, webkit } = require('playwright');

const ESPERA_TOPE = 300_000;
const AVISO_DEL_MENU = '[carga] menú visible';
const AVISO_DEL_ALMACEN = '[carga] almacén en pantalla';
const ALTURA_DE_NUEVO_JUEGO = 0.56;
const ARGS_EXCLUIDOS_SEGUNDO_PLANO = [
  '--disable-background-timer-throttling',
  '--disable-backgrounding-occluded-windows',
  '--disable-renderer-backgrounding',
];

const argumentos = process.argv.slice(2).filter((argumento) => !argumento.startsWith('--'));
const urlBase = argumentos[0];
if (!urlBase) {
  console.error('uso: node .github/scripts/medir_segundo_plano.mjs <URL> [salida.json]');
  process.exit(2);
}
const salida = argumentos[1];

function opcion(nombre, defecto) {
  const encontrada = process.argv.find((arg) => arg.startsWith(`--${nombre}=`));
  return encontrada ? encontrada.slice(nombre.length + 3) : defecto;
}

const nombreNavegador = opcion('navegador', 'chromium');
const canalRaw = opcion('canal', nombreNavegador === 'chromium' ? 'chrome' : undefined);
const canal = nombreNavegador === 'chromium' && canalRaw && canalRaw !== 'chromium' ? canalRaw : undefined;
const esMovil = process.argv.includes('--movil');
const sinPedido = process.argv.includes('--sin-pedido');
const esperaCargaSeg = Number(opcion('espera-carga', '30'));
const esperaEntreNochesSeg = Number(opcion('espera-entre-noches', '10'));
const esperaNocheSeg = Number(opcion('espera-noche', '60'));
const solo = opcion('solo', '');

for (const [nombre, valor] of [
  ['--espera-carga', esperaCargaSeg],
  ['--espera-entre-noches', esperaEntreNochesSeg],
  ['--espera-noche', esperaNocheSeg],
]) {
  if (!Number.isFinite(valor) || valor < 0) {
    console.error(`${nombre} inválido: ${valor}`);
    process.exit(2);
  }
}

const motores = { chromium, firefox, webkit };
if (!motores[nombreNavegador]) {
  console.error(`--navegador inválido: ${nombreNavegador}`);
  process.exit(2);
}

const esperar = (ms) => new Promise((listo) => setTimeout(listo, ms));

function construirUrl(consulta) {
  const u = new URL(urlBase);
  for (const [clave, valor] of Object.entries(consulta)) {
    u.searchParams.set(clave, String(valor));
  }
  return u.toString();
}

function httpJson(url, metodo = 'GET') {
  return new Promise((resolve, reject) => {
    const req = http.request(url, { method: metodo }, (res) => {
      let body = '';
      res.on('data', (chunk) => {
        body += chunk;
      });
      res.on('end', () => {
        try {
          resolve(body ? JSON.parse(body) : null);
        } catch {
          resolve(body);
        }
      });
    });
    req.on('error', reject);
    req.end();
  });
}

function ejecutableChromium() {
  if (canal === 'chrome') {
    const rutas = [
      'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe',
      'C:\\Program Files (x86)\\Google\\Chrome\\Application\\chrome.exe',
      '/usr/bin/google-chrome',
      '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    ];
    return rutas.find((r) => existsSync(r));
  }
  if (canal === 'msedge') {
    const rutas = [
      'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe',
      'C:\\Program Files\\Microsoft\\Edge\\Application\\msedge.exe',
      '/usr/bin/microsoft-edge',
      '/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge',
    ];
    return rutas.find((r) => existsSync(r));
  }
  return chromium.executablePath();
}

function scriptDeSonda() {
  return () => {
    if (window.__sondaInstalada) return;
    window.__sondaInstalada = true;
    const CLAVE = '__nosefia_sonda';
    const estado = {
      menu: 0,
      almacen: 0,
      almacen_ts: [],
      ultimo_barra: null,
      max_barra: null,
      retrocedio: false,
      raf: 0,
      traza: [],
      errores: [],
    };
    window.__sondaEstado = estado;
    const leerSnapshot = (evento) => ({
      ev: evento,
      t: Date.now(),
      hidden: document.hidden,
      visibility: document.visibilityState,
      en_carga: Boolean(document.body && document.body.classList.contains('cargando')),
      lectura: typeof window.__cargaLectura === 'number' ? window.__cargaLectura : null,
      barra: estado.ultimo_barra,
      barra_max: estado.max_barra,
      barra_retrocedio: estado.retrocedio,
      cola: typeof window.godot_programas_en_cola === 'number' ? window.godot_programas_en_cola : null,
      raf: estado.raf,
      avisos_menu: estado.menu,
      avisos_almacen: estado.almacen,
      almacen_ts: estado.almacen_ts.slice(-5),
      estado_noche: window.__estadoNoche ?? null,
    });
    const guardar = (evento) => {
      const snap = leerSnapshot(evento);
      estado.traza.push(snap);
      if (estado.traza.length > 180) estado.traza.shift();
      try {
        localStorage.setItem(CLAVE, JSON.stringify({ ...snap, traza: estado.traza, errores: estado.errores }));
      } catch {
        // Sin almacenamiento no hay traza persistida.
      }
      return snap;
    };
    window.__sondaReiniciar = (evento = 'inicio') => {
      estado.traza = [];
      return guardar(evento);
    };
    window.__sondaSnapshot = leerSnapshot;
    window.__sondaGuardar = guardar;

    const tickRaf = () => {
      estado.raf += 1;
      requestAnimationFrame(tickRaf);
    };
    requestAnimationFrame(tickRaf);

    const origLog = console.log.bind(console);
    console.log = (...args) => {
      const texto = args.map((a) => String(a)).join(' ');
      if (texto.includes('[carga] menú visible')) {
        estado.menu += 1;
        guardar('menu');
      }
      if (texto.includes('[carga] almacén en pantalla')) {
        estado.almacen += 1;
        estado.almacen_ts.push(Date.now());
        guardar('almacen');
      }
      return origLog(...args);
    };
    const origError = console.error.bind(console);
    console.error = (...args) => {
      estado.errores.push({ t: Date.now(), tipo: 'console.error', texto: args.map(String).join(' ') });
      guardar('error');
      return origError(...args);
    };
    window.addEventListener('error', (e) => {
      estado.errores.push({ t: Date.now(), tipo: 'pageerror', texto: String(e.message || e.error || e) });
      guardar('pageerror');
    });

    let origPintar = undefined;
    Object.defineProperty(window, 'pintarBarraCarga', {
      configurable: true,
      enumerable: true,
      get() {
        return origPintar;
      },
      set(fn) {
        if (typeof fn !== 'function') {
          origPintar = fn;
          return;
        }
        origPintar = function (p, ya) {
          const n = Number(p);
          if (ya) {
            estado.ultimo_barra = n;
            estado.max_barra = n;
          } else {
            if (estado.max_barra !== null && n + 0.0001 < estado.max_barra) {
              estado.retrocedio = true;
            }
            estado.ultimo_barra = n;
            if (estado.max_barra === null || n > estado.max_barra) {
              estado.max_barra = n;
            }
          }
          return fn.apply(this, arguments);
        };
      },
    });

    document.addEventListener('visibilitychange', () => guardar('vischange'));
    setInterval(() => guardar('tick'), 1000);
  };
}

async function esperarCondicion(pagina, expresion, descripcion, topeMs = ESPERA_TOPE) {
  const inicio = Date.now();
  while (Date.now() - inicio < topeMs) {
    try {
      const valor = await pagina.evaluate(expresion);
      if (valor) return valor;
    } catch {
      // Puede ocurrir mientras recarga el contexto.
    }
    await esperar(250);
  }
  throw new Error(`no se cumplió ${descripcion} en ${Math.round(topeMs / 1000)} s`);
}

async function iniciarDesdeMenu(pagina, usarEnter = false) {
  if (usarEnter) {
    await pagina.keyboard.press('Enter');
    return;
  }
  const lienzo = await pagina.locator('canvas').boundingBox();
  await pagina.mouse.click(
    lienzo.x + lienzo.width / 2,
    lienzo.y + lienzo.height * ALTURA_DE_NUEVO_JUEGO
  );
}

async function avanzarInstrucciones(pagina, expresionMeta, topeMs = 120_000) {
  const inicio = Date.now();
  while (Date.now() - inicio < topeMs) {
    const listo = await pagina.evaluate(expresionMeta);
    if (listo) return;
    await pagina.keyboard.press('Enter');
    await esperar(250);
    if (await pagina.evaluate(expresionMeta)) return;
    await pagina.keyboard.press('Space');
    await esperar(400);
  }
  throw new Error(`no se alcanzó ${expresionMeta} en ${Math.round(topeMs / 1000)} s`);
}

async function intentarEnviarPedido(pagina) {
  if (sinPedido || esMovil) return false;
  const box = await pagina.locator('canvas').boundingBox();
  await pagina.keyboard.press('q');
  await esperar(1200);
  // Chat de Hernán (proveedor) -> Hacer pedido -> marcar Fernet God -> Enviar
  await pagina.mouse.click(box.x + box.width * 0.49, box.y + box.height * 0.45);
  await esperar(700);
  await pagina.mouse.click(box.x + box.width * 0.49, box.y + box.height * 0.86);
  await esperar(700);
  await pagina.mouse.click(box.x + box.width * 0.57, box.y + box.height * 0.32);
  await esperar(400);
  await pagina.mouse.click(box.x + box.width * 0.49, box.y + box.height * 0.86);
  await esperar(300);
  return true;
}

function analizarTraza(traza, tOcultar, tReactivar) {
  const mientrasOculta = traza.filter((s) => s.t >= tOcultar && s.t <= tReactivar + 1000);
  const vioHidden = traza.some((s) => s.t >= tOcultar - 200 && s.hidden === true);
  const ocultaSnaps = mientrasOculta.filter((s) => s.hidden === true);
  const antesDeVolver = ocultaSnaps.length > 0 ? ocultaSnaps[ocultaSnaps.length - 1] : null;
  const rafInicio = traza.find((s) => s.t >= tOcultar)?.raf ?? null;
  const rafOcultoFin = antesDeVolver?.raf ?? null;
  return { vioHidden, ocultaSnapsCount: ocultaSnaps.length, antesDeVolver, rafInicio, rafOcultoFin };
}

async function correrEtapaChromium(etapa, url, esperaSeg, preparar, verificarDespues) {
  const exe = ejecutableChromium();
  if (!exe) {
    throw new Error(`No se encontró el ejecutable para canal=${canal ?? 'chromium'}`);
  }
  const perfil = mkdtempSync(join(tmpdir(), 'nosefia-bg-'));
  const puertoCdp = 9222 + Math.floor(Math.random() * 500);
  const ancho = esMovil ? 412 : 1536;
  const alto = esMovil ? 915 : 760;
  const proc = spawn(
    exe,
    [
      `--remote-debugging-port=${puertoCdp}`,
      `--user-data-dir=${perfil}`,
      '--no-first-run',
      '--no-default-browser-check',
      `--window-size=${esMovil ? '460,980' : '1600,900'}`,
      'about:blank',
    ],
    { stdio: 'ignore' }
  );

  let version = null;
  let erroresEtapa = [];
  try {
    let listo = false;
    for (let i = 0; i < 40; i += 1) {
      try {
        const ver = await httpJson(`http://127.0.0.1:${puertoCdp}/json/version`);
        version = ver?.Browser ?? null;
        listo = true;
        break;
      } catch {
        await esperar(250);
      }
    }
    if (!listo) throw new Error(`No respondió el puerto CDP ${puertoCdp}`);

    const b1 = await chromium.connectOverCDP(`http://127.0.0.1:${puertoCdp}`);
    const ctx1 = b1.contexts()[0];
    const p1 = ctx1.pages()[0];
    if (esMovil) {
      const cdp = await ctx1.newCDPSession(p1);
      await cdp.send('Emulation.setDeviceMetricsOverride', {
        width: ancho,
        height: alto,
        deviceScaleFactor: 2,
        mobile: true,
      });
      await cdp.send('Emulation.setTouchEmulationEnabled', { enabled: true });
    } else {
      await p1.setViewportSize({ width: ancho, height: alto });
    }
    await p1.addInitScript(scriptDeSonda());
    await p1.goto(url, { waitUntil: 'load', timeout: ESPERA_TOPE });
    await p1.waitForSelector('#status', { state: 'detached', timeout: ESPERA_TOPE });
    await esperarCondicion(p1, 'window.__sondaEstado && window.__sondaEstado.menu >= 1', 'el aviso del menú');
    await esperar(600);

    const antesDeOcultar = await preparar(p1);
    const tOcultar = Date.now();
    await b1.close(); // Desconecta Playwright: el navegador sigue abierto sin emulación de foco.

    // Abre una pestaña nueva en el mismo navegador: sin CDP adjunto, Chromium oculta p1 realmente.
    const nueva = await httpJson(`http://127.0.0.1:${puertoCdp}/json/new?about:blank`, 'PUT');
    await esperar(esperaSeg * 1000);

    const lista = await httpJson(`http://127.0.0.1:${puertoCdp}/json/list`);
    const targetJuego = lista.find((t) => t.type === 'page' && t.url.startsWith(urlBase));
    if (!targetJuego) throw new Error(`No se encontró la pestaña del juego (${etapa})`);

    const tReactivar = Date.now();
    await httpJson(`http://127.0.0.1:${puertoCdp}/json/activate/${targetJuego.id}`);
    if (nueva?.id) {
      try {
        await httpJson(`http://127.0.0.1:${puertoCdp}/json/close/${nueva.id}`);
      } catch {
        // No bloquea la medición.
      }
    }

    const b2 = await chromium.connectOverCDP(`http://127.0.0.1:${puertoCdp}`);
    const p1b = b2.contexts()[0].pages().find((p) => p.url().startsWith(urlBase));
    if (!p1b) throw new Error(`No se pudo reconectar a la pestaña del juego (${etapa})`);
    const despues = await verificarDespues(p1b, tOcultar, tReactivar, antesDeOcultar);
    const guardado = await p1b.evaluate(() => {
      try {
        return JSON.parse(localStorage.getItem('__nosefia_sonda') || '{}');
      } catch {
        return {};
      }
    });
    erroresEtapa = (guardado.errores ?? []).map((e) => ({ etapa, ...e }));
    await b2.close();
    return { version, resultado: despues, errores: erroresEtapa };
  } finally {
    proc.kill();
    await esperar(500);
    try {
      rmSync(perfil, { recursive: true, force: true });
    } catch {
      // Algunos archivos temporales de Windows tardan en liberarse.
    }
  }
}

async function correrChromiumCompleto() {
  const errores = [];
  let version = null;
  const resultado = {
    carga: null,
    carga_entre_noches: null,
    noche: null,
  };

  if ((!solo || solo === 'carga') && esperaCargaSeg > 0) {
    const r = await correrEtapaChromium(
      'carga',
      urlBase,
      esperaCargaSeg,
      async (p1) => {
        await iniciarDesdeMenu(p1, esMovil);
        await esperarCondicion(
          p1,
          'Boolean(document.body && document.body.classList.contains("cargando"))',
          'la pantalla de carga inicial',
          30_000
        );
        await esperar(400);
        return p1.evaluate(() => window.__sondaReiniciar('antes_de_ocultar'));
      },
      async (p1, tOcultar, tReactivar, antes) => {
        await esperarCondicion(
          p1,
          'window.__sondaEstado && window.__sondaEstado.almacen >= 1',
          'el aviso del almacén'
        );
        const finAlmacen = await p1.evaluate(() => window.__sondaEstado.almacen_ts[0] ?? Date.now());
        await esperar(600);
        const final = await p1.evaluate(() => window.__sondaGuardar('final'));
        const guardado = await p1.evaluate(() => JSON.parse(localStorage.getItem('__nosefia_sonda') || '{}'));
        const analisis = analizarTraza(guardado.traza ?? [], tOcultar, tReactivar);
        const antesVolver = analisis.antesDeVolver ?? final;
        const motivos = [];
        if (!analisis.vioHidden) motivos.push('la página no quedó oculta (document.hidden !== true)');
        if (!antes.en_carga) motivos.push('la pantalla de carga no estaba activa antes de ocultar');
        if (antes.avisos_almacen > 0) motivos.push('la carga ya había terminado antes de ocultar');
        if (final.avisos_almacen !== 1) motivos.push(`el aviso del almacén salió ${final.avisos_almacen} veces (esperado: 1)`);
        if (final.barra_retrocedio) motivos.push('la barra de carga retrocedió');
        return {
          valida: motivos.length === 0,
          motivos_invalidez: motivos,
          oculta_confirmada: analisis.vioHidden,
          muestras_ocultas: analisis.ocultaSnapsCount,
          raf_al_ocultar: analisis.rafInicio,
          raf_ultimo_oculto: analisis.rafOcultoFin,
          antes_de_ocultar: antes,
          antes_de_volver: antesVolver,
          lectura_avanzo_oculta:
            typeof antes.lectura === 'number' && typeof antesVolver.lectura === 'number'
              ? antesVolver.lectura > antes.lectura
              : null,
          barra_avanzo_oculta:
            typeof antes.barra === 'number' && typeof antesVolver.barra === 'number'
              ? antesVolver.barra > antes.barra
              : null,
          cola_bajo_oculta:
            typeof antes.cola === 'number' && typeof antesVolver.cola === 'number'
              ? antesVolver.cola < antes.cola
              : null,
          termino_oculta: antesVolver.avisos_almacen > 0 && antesVolver.hidden === true,
          barra_retrocedio: final.barra_retrocedio,
          tardo_tras_volver_ms: Math.max(0, finAlmacen - tReactivar),
          avisos_almacen: final.avisos_almacen,
        };
      }
    );
    version = version ?? r.version;
    resultado.carga = r.resultado;
    errores.push(...r.errores);
  }

  if ((!solo || solo === 'entre-noches') && esperaEntreNochesSeg > 0) {
    const r = await correrEtapaChromium(
      'entre-noches',
      construirUrl({ jornada: 1, cierre: 1 }),
      esperaEntreNochesSeg,
      async (p1) => {
        await iniciarDesdeMenu(p1, true);
        await esperarCondicion(
          p1,
          'window.__sondaEstado && window.__sondaEstado.almacen >= 1',
          'el almacén (entre noches)'
        );
        await esperar(500);
        await avanzarInstrucciones(
          p1,
          'Boolean(window.__estadoNoche && window.__estadoNoche.carga_entre_noches === true)',
          120_000
        );
        return p1.evaluate(() => window.__sondaReiniciar('antes_de_ocultar'));
      },
      async (p1, tOcultar, tReactivar, antes) => {
        await esperarCondicion(
          p1,
          'Boolean(window.__estadoNoche && window.__estadoNoche.carga_entre_noches === false && window.__estadoNoche.jornada === 2)',
          'fin de la carga entre noches (jornada 2)',
          120_000
        );
        const fin = Date.now();
        await esperar(400);
        const final = await p1.evaluate(() => window.__sondaGuardar('final'));
        const guardado = await p1.evaluate(() => JSON.parse(localStorage.getItem('__nosefia_sonda') || '{}'));
        const analisis = analizarTraza(guardado.traza ?? [], tOcultar, tReactivar);
        const antesVolver = analisis.antesDeVolver ?? final;
        const motivos = [];
        if (!analisis.vioHidden) motivos.push('la página no quedó oculta durante la carga entre noches');
        if (antes.estado_noche?.carga_entre_noches !== true) {
          motivos.push('la carga entre noches no estaba activa antes de ocultar');
        }
        if (final.barra_retrocedio) motivos.push('la barra entre noches retrocedió');
        return {
          valida: motivos.length === 0,
          motivos_invalidez: motivos,
          oculta_confirmada: analisis.vioHidden,
          muestras_ocultas: analisis.ocultaSnapsCount,
          raf_al_ocultar: analisis.rafInicio,
          raf_ultimo_oculto: analisis.rafOcultoFin,
          antes_de_ocultar: antes,
          antes_de_volver: antesVolver,
          barra_avanzo_oculta:
            typeof antes.barra === 'number' && typeof antesVolver.barra === 'number'
              ? antesVolver.barra > antes.barra
              : null,
          cola_bajo_oculta:
            typeof antes.cola === 'number' && typeof antesVolver.cola === 'number'
              ? antesVolver.cola < antes.cola
              : null,
          barra_retrocedio: final.barra_retrocedio,
          tardo_tras_volver_ms: Math.max(0, fin - tReactivar),
          avisos_almacen: final.avisos_almacen,
        };
      }
    );
    version = version ?? r.version;
    resultado.carga_entre_noches = r.resultado;
    errores.push(...r.errores);
  }

  if ((!solo || solo === 'noche') && esperaNocheSeg > 0) {
    const r = await correrEtapaChromium(
      'noche',
      construirUrl({ jornada: 6 }),
      esperaNocheSeg,
      async (p1) => {
        await iniciarDesdeMenu(p1, true);
        await esperarCondicion(
          p1,
          'window.__sondaEstado && window.__sondaEstado.almacen >= 1',
          'el almacén (noche)'
        );
        await esperar(500);
        await avanzarInstrucciones(
          p1,
          'Boolean(window.__estadoNoche && window.__estadoNoche.en_curso === true)',
          120_000
        );
        await esperar(400);
        const pedidoIntentado = await intentarEnviarPedido(p1);
        const snap = await p1.evaluate(() => window.__sondaReiniciar('antes_de_ocultar'));
        return { ...snap, pedido_intentado: pedidoIntentado };
      },
      async (p1, tOcultar, tReactivar, antes) => {
        await esperar(2500);
        const despues = await p1.evaluate(() => window.__sondaGuardar('despues_de_volver'));
        const guardado = await p1.evaluate(() => JSON.parse(localStorage.getItem('__nosefia_sonda') || '{}'));
        const analisis = analizarTraza(guardado.traza ?? [], tOcultar, tReactivar);
        const antesVolver = analisis.antesDeVolver ?? null;
        const estAntes = antes.estado_noche;
        const estDespues = despues.estado_noche;
        const motivos = [];
        if (!analisis.vioHidden) motivos.push('la página no quedó oculta durante la noche');
        if (!estAntes || !estAntes.en_curso) motivos.push('el turno no estaba corriendo antes de ocultar');
        if (estAntes && estDespues && estDespues.restante >= estAntes.restante && estDespues.corriendo) {
          motivos.push('el reloj no avanzó tras volver');
        }
        return {
          valida: motivos.length === 0,
          motivos_invalidez: motivos,
          oculta_confirmada: analisis.vioHidden,
          muestras_ocultas: analisis.ocultaSnapsCount,
          pedido_intentado: Boolean(antes.pedido_intentado),
          raf_al_ocultar: analisis.rafInicio,
          raf_ultimo_oculto: analisis.rafOcultoFin,
          antes_de_ocultar: antes,
          antes_de_volver: antesVolver,
          despues_de_volver: despues,
          reloj_avanzo_s:
            estAntes && estDespues ? estAntes.restante - estDespues.restante : null,
          hora_cambio: estAntes && estDespues ? estAntes.hora !== estDespues.hora : null,
          respuestas_antes: estAntes?.respuestas ?? null,
          respuestas_despues: estDespues?.respuestas ?? null,
          respuestas_llegaron:
            estAntes && estDespues ? estDespues.respuestas - estAntes.respuestas : null,
          avisos_almacen: despues.avisos_almacen,
        };
      }
    );
    version = version ?? r.version;
    resultado.noche = r.resultado;
    errores.push(...r.errores);
  }

  return { version, ...resultado, errores };
}

async function correrConPlaywrightDirecto() {
  const motor = motores[nombreNavegador];
  const navegador = await motor.launch({
    headless: false,
    ...(nombreNavegador === 'chromium'
      ? {
          ignoreDefaultArgs: ARGS_EXCLUIDOS_SEGUNDO_PLANO,
          args: ['--window-size=1600,900'],
          ...(canal ? { channel: canal } : {}),
        }
      : {}),
  });
  const errores = [];
  const opcionesDeContexto = esMovil
    ? { viewport: { width: 412, height: 915 }, isMobile: nombreNavegador !== 'firefox', hasTouch: true }
    : { viewport: { width: 1536, height: 760 } };

  try {
    const version = navegador.version();
    const ctx = await navegador.newContext(opcionesDeContexto);
    await ctx.addInitScript(scriptDeSonda());
    const p = await ctx.newPage();
    p.on('pageerror', (e) => errores.push({ tipo: 'pageerror', texto: String(e) }));
    await p.goto(urlBase, { waitUntil: 'load', timeout: ESPERA_TOPE });
    await p.waitForSelector('#status', { state: 'detached', timeout: ESPERA_TOPE });
    await esperarCondicion(p, 'window.__sondaEstado && window.__sondaEstado.menu >= 1', 'el aviso del menú');
    await esperar(600);
    await iniciarDesdeMenu(p, esMovil);
    await esperarCondicion(
      p,
      'Boolean(document.body && document.body.classList.contains("cargando"))',
      'la pantalla de carga inicial',
      30_000
    );
    await esperar(400);
    const antes = await p.evaluate(() => window.__sondaReiniciar('antes_de_ocultar'));
    const otra = await ctx.newPage();
    await otra.goto('about:blank');
    await otra.bringToFront();
    await esperar(500);
    const oculta = await p.evaluate(() => document.hidden);
    await esperar(esperaCargaSeg * 1000);
    const antesVolver = await p.evaluate(() => window.__sondaSnapshot('antes_de_volver'));
    await p.bringToFront();
    const tVolvio = Date.now();
    await esperarCondicion(p, 'window.__sondaEstado && window.__sondaEstado.almacen >= 1', 'el aviso del almacén');
    const tFin = Date.now();
    await otra.close();
    const motivos = [];
    if (!oculta) motivos.push('la página no quedó oculta (document.hidden !== true)');
    if (!antes.en_carga) motivos.push('la pantalla de carga no estaba activa antes de ocultar');
    if (antes.avisos_almacen > 0) motivos.push('la carga ya había terminado antes de ocultar');
    if (antesVolver.avisos_almacen > 1) motivos.push(`avisos duplicados (${antesVolver.avisos_almacen})`);
    await ctx.close();
    return {
      version,
      carga: {
        valida: motivos.length === 0,
        motivos_invalidez: motivos,
        oculta_confirmada: oculta,
        antes_de_ocultar: antes,
        antes_de_volver: antesVolver,
        lectura_avanzo_oculta:
          typeof antes.lectura === 'number' && typeof antesVolver.lectura === 'number'
            ? antesVolver.lectura > antes.lectura
            : null,
        barra_avanzo_oculta:
          typeof antes.barra === 'number' && typeof antesVolver.barra === 'number'
            ? antesVolver.barra > antes.barra
            : null,
        cola_bajo_oculta:
          typeof antes.cola === 'number' && typeof antesVolver.cola === 'number'
            ? antesVolver.cola < antes.cola
            : null,
        tardo_tras_volver_ms: tFin - tVolvio,
        avisos_almacen: antesVolver.avisos_almacen,
      },
      carga_entre_noches: null,
      noche: null,
      errores,
    };
  } finally {
    await navegador.close();
  }
}

const datos =
  nombreNavegador === 'chromium'
    ? await correrChromiumCompleto()
    : await correrConPlaywrightDirecto();

const resultado = {
  url: urlBase,
  fecha: new Date().toISOString(),
  navegador: nombreNavegador,
  canal: canal ?? null,
  movil: esMovil,
  version: datos.version,
  args_excluidos: nombreNavegador === 'chromium' ? ARGS_EXCLUIDOS_SEGUNDO_PLANO : [],
  espera_carga_s: esperaCargaSeg,
  espera_entre_noches_s: esperaEntreNochesSeg,
  espera_noche_s: esperaNocheSeg,
  carga: datos.carga,
  carga_entre_noches: datos.carga_entre_noches,
  noche: datos.noche,
  errores: datos.errores,
};

console.log(JSON.stringify(resultado, null, 2));
if (salida) {
  writeFileSync(salida, JSON.stringify(resultado, null, 2));
  console.log(`guardado en ${salida}`);
}

const invalida =
  (resultado.carga && !resultado.carga.valida) ||
  (resultado.carga_entre_noches && !resultado.carga_entre_noches.valida) ||
  (resultado.noche && !resultado.noche.valida);
if (invalida) {
  process.exitCode = 1;
}
