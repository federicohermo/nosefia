// Abrir la build web en un Chromium que emula un teléfono y una tablet, en vertical y en apaisado,
// y guardar una captura por pantalla y orientación.
//
//     npm install --no-save playwright
//     python .github/scripts/servir_export.py export/web 8060     (en otra terminal)
//     node .github/scripts/capturar_pantallas.mjs http://localhost:8060 reports/capturas
//     node .github/scripts/capturar_pantallas.mjs http://localhost:8060 reports/capturas --software
//     node .github/scripts/capturar_pantallas.mjs http://localhost:8060 reports/capturas --dispositivo=telefono-vertical
//
// Sale con 1 ante un error de consola, una excepción o una pantalla a la que no se llega.
//
// --software fuerza SwiftShader, para una máquina sin GPU como la CI. Dibuja un punto por píxel:
// con la densidad de un teléfono, cada cuadro por software tarda segundos. --parametros=a=1&b=2
// se suma a la búsqueda de cada recorrido.
//
// ## Cómo se suma una pantalla
//
// Un recorrido es una carga de la página con su búsqueda, y sus pantallas van en orden: cada una
// parte de donde quedó la anterior. Se maneja con el teclado, que no depende de dónde queda cada
// botón en cada orientación.

import { mkdirSync } from 'node:fs';
import { join } from 'node:path';
import { chromium } from 'playwright';

const ESPERA = 300_000;
const AVISO_DEL_MENU = '[carga] menú visible';
const AVISO_DEL_ALMACEN = '[carga] almacén en pantalla';
// Lo que tarda en asentarse una pantalla después de abrirse: fundidos y animaciones.
const ASENTADO = 4_000;

// Más que los pasos que trae cualquier jornada.
const PASOS_DE_INSTRUCCIONES = 8;
// La carga se captura mientras todavía está en pantalla.
const ASENTADO_DE_LA_CARGA = 1_000;

const DISPOSITIVOS = [
  { nombre: 'telefono-vertical', viewport: { width: 390, height: 844 }, densidad: 3 },
  { nombre: 'telefono-apaisado', viewport: { width: 844, height: 390 }, densidad: 3 },
  { nombre: 'tablet-vertical', viewport: { width: 820, height: 1180 }, densidad: 2 },
  { nombre: 'tablet-apaisada', viewport: { width: 1180, height: 820 }, densidad: 2 },
];

const RECORRIDOS = [
  {
    busqueda: 'jornada=2',
    pantallas: [
      { nombre: 'menu', llegar: (juego) => juego.esperar(AVISO_DEL_MENU) },
      {
        // El menú arranca con «Continuar» elegido. «Logros» es el tercer botón.
        nombre: 'logros',
        llegar: (juego) => juego.apretarTodas(['ArrowDown', 'ArrowDown', 'Enter']),
      },
      {
        // Esc devuelve el foco a «Logros». Debajo están la cuenta y «Configuraciones».
        nombre: 'configuraciones',
        llegar: (juego) => juego.apretarTodas(['Escape', 'ArrowDown', 'ArrowDown', 'Enter']),
      },
      {
        // La jornada arranca con las instrucciones del jefe.
        nombre: 'instrucciones',
        async llegar(juego) {
          await juego.apretarTodas(
            ['Escape', 'ArrowUp', 'ArrowUp', 'ArrowUp', 'ArrowUp', 'Enter']
          );
          await juego.esperar(AVISO_DEL_ALMACEN);
        },
      },
      {
        // «Siguiente» queda elegido en cada paso: con Enter de más, el local ya no hace nada.
        nombre: 'local',
        async llegar(juego) {
          for (let paso = 0; paso < PASOS_DE_INSTRUCCIONES; paso++) {
            await juego.apretar('Enter');
            await juego.pagina.waitForTimeout(1_000);
          }
        },
      },
      { nombre: 'pausa', llegar: (juego) => juego.apretar('Escape') },
    ],
  },
  {
    // Sin parámetros la nube está activa y la cuenta pide el email. Sin partida, el menú arranca
    // en «Nuevo juego».
    busqueda: '',
    pantallas: [
      {
        nombre: 'cuenta',
        async llegar(juego) {
          await juego.esperar(AVISO_DEL_MENU);
          await juego.apretarTodas(['ArrowDown', 'ArrowDown', 'Enter']);
        },
      },
    ],
  },
  {
    // La carga se ve al empezar: sin partida, `Enter` es «Nuevo juego».
    busqueda: '',
    pantallas: [
      {
        nombre: 'carga',
        asentado: ASENTADO_DE_LA_CARGA,
        async llegar(juego) {
          await juego.esperar(AVISO_DEL_MENU);
          await juego.apretar('Enter');
        },
      },
    ],
  },
];

const argumentos = process.argv.slice(2).filter((argumento) => !argumento.startsWith('--'));
const [url, carpeta] = argumentos;
if (!url || !carpeta) {
  console.error('uso: node .github/scripts/capturar_pantallas.mjs <URL> <carpeta> [--software]');
  process.exit(2);
}

function opcion(nombre) {
  const prefijo = `--${nombre}=`;
  return process.argv.find((argumento) => argumento.startsWith(prefijo))?.slice(prefijo.length);
}

const software = process.argv.includes('--software');
const parametros = opcion('parametros');
const elegido = opcion('dispositivo');
const dispositivos = DISPOSITIVOS.filter((uno) => !elegido || uno.nombre === elegido);
if (dispositivos.length === 0) {
  console.error(`no hay un dispositivo «${elegido}»`);
  process.exit(2);
}

// La consola se escucha desde antes de cargar: un aviso puede llegar antes de que se lo pida.
function manejar(pagina) {
  const vistos = [];
  const esperando = [];
  pagina.on('console', (mensaje) => {
    vistos.push(mensaje.text());
    for (const uno of esperando) uno();
  });
  const apretar = (tecla) => pagina.keyboard.press(tecla, { delay: 100 });
  return {
    pagina,
    apretar,
    // Entre una tecla y la otra la pantalla tiene que alcanzar a abrirse o cerrarse.
    async apretarTodas(teclas) {
      for (const tecla of teclas) {
        await apretar(tecla);
        await pagina.waitForTimeout(700);
      }
    },
    esperar(aviso) {
      return new Promise((listo, falla) => {
        const plazo = setTimeout(
          () => falla(new Error(`no llegó «${aviso}» en ${ESPERA / 1000} s`)), ESPERA
        );
        const mirar = () => {
          if (!vistos.some((texto) => texto.includes(aviso))) return;
          clearTimeout(plazo);
          listo();
        };
        esperando.push(mirar);
        mirar();
      });
    },
  };
}

mkdirSync(carpeta, { recursive: true });
// Cada recorrido arranca su propio Chromium y evita /dev/shm en software:
// bajo SwiftShader, compartir un único proceso entre doce cargas WebGL de Godot
// acumula memoria en el proceso GPU y hace caer la pestaña a mitad de la corrida.
const opcionesDeLanzamiento = {
  args: software
    ? ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--disable-dev-shm-usage']
    : process.platform === 'win32' ? ['--use-angle=d3d11'] : [],
};
const problemas = [];
for (const dispositivo of dispositivos) {
  for (const recorrido of RECORRIDOS) {
    const navegador = await chromium.launch(opcionesDeLanzamiento);
    let pantalla = 'la carga';
    try {
      const contexto = await navegador.newContext({
        viewport: dispositivo.viewport,
        deviceScaleFactor: software ? 1 : dispositivo.densidad,
        hasTouch: true,
        isMobile: true,
      });
      const pagina = await contexto.newPage();
      pagina.on('pageerror', (error) => problemas.push(`${dispositivo.nombre}: ${error.message}`));
      pagina.on('console', (mensaje) => {
        if (mensaje.type() === 'error') problemas.push(`${dispositivo.nombre}: ${mensaje.text()}`);
      });
      const juego = manejar(pagina);
      const busqueda = [recorrido.busqueda, parametros].filter(Boolean).join('&');
      await pagina.goto(`${url.replace(/\/$/, '')}/?${busqueda}`, { timeout: ESPERA });
      for (const paso of recorrido.pantallas) {
        pantalla = paso.nombre;
        await paso.llegar(juego);
        await pagina.waitForTimeout(paso.asentado ?? ASENTADO);
        const archivo = join(carpeta, `${paso.nombre}-${dispositivo.nombre}.png`);
        await pagina.screenshot({ path: archivo, scale: 'css', timeout: ESPERA });
        console.log(archivo);
      }
    } catch (error) {
      problemas.push(`${dispositivo.nombre}, ${pantalla}: ${error.message}`);
    } finally {
      await navegador.close();
    }
  }
}

if (problemas.length > 0) {
  console.error('\nLa build falló en el navegador:\n');
  for (const problema of problemas) console.error(`  - ${problema}`);
  process.exit(1);
}
console.log('Todas las capturas, sin errores de consola.');
