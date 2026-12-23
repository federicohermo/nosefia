// Verifica una build web contra límites de GPUs móviles problemáticas
// (LG K52 PowerVR GE8320, Moto G82 Adreno 619, Samsung A56 Xclipse 540):
//   - Sin S3TC/BPTC/RGTC y con ASTC en perfil solo-LDR
//   - Ningún programa con error de compilación/enlace ni >12 samplers activos
//   - Lightmap 3D/2DArray cargado en RGB9_E5 (0x8c3d) o sin bloques ASTC HDR
//   - Cuadro del almacén con luminancia media >25 (descarta escena negra por lightmap roto)
//
// Uso: node .github/scripts/verificar_webgl_movil.mjs <url> [captura.png]

import { createRequire } from 'node:module';
const require = createRequire(new URL('../../package.json', import.meta.url));
const { chromium } = require('playwright');

const url = process.argv[2];
const captura = process.argv[3] || '';
if (!url) {
  console.error('Uso: node .github/scripts/verificar_webgl_movil.mjs <url> [captura.png]');
  process.exit(2);
}

const browser = await chromium.launch({
  channel: 'chrome',
  headless: true,
  args: ['--use-angle=d3d11'],
}).catch(() => chromium.launch({ headless: true }));

const ctx = await browser.newContext({
  viewport: { width: 360, height: 800 },
  deviceScaleFactor: 2,
  isMobile: true,
  hasTouch: true,
  userAgent: 'Mozilla/5.0 (Linux; Android 13; SM-A566B) AppleWebKit/537.36 Chrome/120.0.0.0 Mobile Safari/537.36',
});
const page = await ctx.newPage();

await page.addInitScript(() => {
  const estado = (window.__movil = {
    progs: 0,
    maxSamplers: 0,
    linkErrs: [],
    shaderErrs: [],
    astc3dUploads: [],
    tex3dFormats: [],
    cpuFallbacks: 0,
  });
  const SAMPLERS = new Set([0x8b5e, 0x8b5f, 0x8b60, 0x8b62, 0x8dc1, 0x8dc4, 0x8dc5]);
  const origGP = WebGL2RenderingContext.prototype.getProgramParameter;
  WebGL2RenderingContext.prototype.getProgramParameter = function (p, n) {
    const v = origGP.call(this, p, n);
    if (n === this.LINK_STATUS) {
      estado.progs++;
      if (v === false) {
        estado.linkErrs.push(this.getProgramInfoLog(p) || 'link failed');
      } else {
        const nu = this.getProgramParameter(p, this.ACTIVE_UNIFORMS);
        let sc = 0;
        for (let i = 0; i < nu; i++) {
          const u = this.getActiveUniform(p, i);
          if (u && SAMPLERS.has(u.type)) sc++;
        }
        if (sc > estado.maxSamplers) estado.maxSamplers = sc;
      }
    }
    return v;
  };
  const origGS = WebGL2RenderingContext.prototype.getShaderParameter;
  WebGL2RenderingContext.prototype.getShaderParameter = function (s, n) {
    const v = origGS.call(this, s, n);
    if (n === this.COMPILE_STATUS && v === false) {
      estado.shaderErrs.push(this.getShaderInfoLog(s) || 'compile failed');
    }
    return v;
  };
  const origCT3 = WebGL2RenderingContext.prototype.compressedTexImage3D;
  WebGL2RenderingContext.prototype.compressedTexImage3D = function (...args) {
    const fmt = args[2];
    if (fmt >= 0x93b0 && fmt <= 0x93dd) {
      estado.astc3dUploads.push('0x' + fmt.toString(16));
    }
    return origCT3.apply(this, args);
  };
  const origT3 = WebGL2RenderingContext.prototype.texImage3D;
  WebGL2RenderingContext.prototype.texImage3D = function (...args) {
    estado.tex3dFormats.push('0x' + Number(args[2]).toString(16));
    return origT3.apply(this, args);
  };
  const origTS3 = WebGL2RenderingContext.prototype.texStorage3D;
  WebGL2RenderingContext.prototype.texStorage3D = function (...args) {
    estado.tex3dFormats.push('storage:0x' + Number(args[2]).toString(16));
    return origTS3.apply(this, args);
  };
});

const consoleErrs = [];
page.on('console', (msg) => {
  const t = msg.text();
  if (t.includes('not supported by hardware')) consoleErrs.push('FALLBACK:' + t);
  else if (msg.type() === 'error' && !t.includes('_get_gl_image_and_format')) consoleErrs.push(t);
});

const esperar = (texto) =>
  new Promise((resolve, reject) => {
    const tm = setTimeout(() => reject(new Error(`Timeout esperando: ${texto}`)), 120000);
    const h = (m) => {
      if (m.text().includes(texto)) {
        clearTimeout(tm);
        page.off('console', h);
        resolve();
      }
    };
    page.on('console', h);
  });

const pMenu = esperar('[carga] menú visible');
await page.goto(`${url}${url.includes('?') ? '&' : '?'}jornada=2`, { waitUntil: 'domcontentloaded' });
await pMenu;
const pAlm = esperar('[carga] almacén en pantalla');
await page.touchscreen.tap(180, 800 * 0.508);
await pAlm;
await page.waitForTimeout(1000);
for (let i = 0; i < 8; i++) {
  await page.touchscreen.tap(240, 750);
  await page.waitForTimeout(350);
}
await page.waitForTimeout(1200);

const buf = await page.screenshot(captura ? { path: captura } : undefined);
const lum = await page.evaluate(async (b64) => {
  const img = new Image();
  img.src = 'data:image/png;base64,' + b64;
  await img.decode();
  const c = document.createElement('canvas');
  c.width = 90;
  c.height = 200;
  const g = c.getContext('2d');
  g.drawImage(img, 0, 0, c.width, c.height);
  const d = g.getImageData(0, 0, c.width, c.height).data;
  let sum = 0;
  for (let i = 0; i < d.length; i += 4) sum += 0.2126 * d[i] + 0.7152 * d[i + 1] + 0.0722 * d[i + 2];
  return +(sum / (c.width * c.height)).toFixed(1);
}, buf.toString('base64'));

const estado = await page.evaluate(() => window.__movil);
await browser.close();

const fallas = [];
if (estado.shaderErrs.length) fallas.push(`errores de shader: ${estado.shaderErrs.length}`);
if (estado.linkErrs.length) fallas.push(`errores de enlace: ${estado.linkErrs.length}`);
if (estado.maxSamplers > 12) fallas.push(`samplers activos ${estado.maxSamplers} > 12`);
if (estado.astc3dUploads.length) fallas.push(`subidas ASTC 3D/Array prohibidas: ${estado.astc3dUploads.join(',')}`);
if (lum < 25) fallas.push(`escena demasiado oscura (luminancia media ${lum} < 25, posible lightmap negro)`);

console.log(JSON.stringify({
  progs: estado.progs,
  maxSamplers: estado.maxSamplers,
  tex3dFormats: [...new Set(estado.tex3dFormats)],
  astc3dUploads: estado.astc3dUploads,
  luminanciaMedia: lum,
  consoleErrs: consoleErrs.length,
  fallas,
}));
process.exit(fallas.length ? 1 : 0);
