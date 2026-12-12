// Prova della partita online: chi ospita (posto 1 online, gli altri al computer) e un secondo schermo che entra
// con il link della stanza e risponde da solo. Rete «locale» (BroadcastChannel), senza Firebase.
// node tests/casa.mjs [cartella build] [cartella foto] [secondi]
import http from 'http'; import fs from 'fs'; import path from 'path'; import { createRequire } from 'module';
const require = createRequire(import.meta.url);
const { chromium } = require(process.env.PW || 'playwright');
const dir = path.resolve(process.argv[2] || 'build/web');
const out = process.argv[3] || '/tmp/casa';
const DURATA = Number(process.argv[4] || 120) * 1000;
fs.mkdirSync(out, { recursive: true });
const tipi = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.webp': 'image/webp', '.png': 'image/png', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.json': 'application/json', '.ttf': 'font/ttf' };
const srv = http.createServer((q, r) => { let p = decodeURIComponent(q.url.split('?')[0]); if (p.endsWith('/')) p += 'index.html'; const f = path.join(dir, p); if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; } r.writeHead(200, { 'Content-Type': tipi[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(r); }).listen(8768);
const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const ctx = await browser.newContext();
const errori = [];
const segui = (p, nome) => {
  p.on('pageerror', (e) => errori.push(nome + ': ' + e.message));
  p.on('console', (m) => { const t = m.text(); if (m.type() === 'error' || /SCRIPT ERROR/.test(t)) errori.push(nome + ': ' + t); });
};
const tv = await ctx.newPage();
await tv.setViewportSize({ width: 1440, height: 900 });
segui(tv, 'host');
await tv.goto(`http://localhost:8768/index.html?rete=locale&subito&noschermo&sala_prova=1&rw=1&giocatori=3&lento=0.3`);
let codice = '';
for (let i = 0; i < 240 && !codice; i++) { await tv.waitForTimeout(1000); codice = await tv.evaluate(() => window.FR?.codice?.() || ''); }
console.log('codice', codice);
await tv.screenshot({ path: `${out}/host_sala.png` });
const casa = await ctx.newPage();
await casa.setViewportSize({ width: 1024, height: 768 });
segui(casa, 'ospite');
await casa.goto(`http://localhost:8768/index.html?s=${codice}&rete=locale&subito&noschermo&nome=Ospite&entra_subito&autotu=0.8`);
const t0 = Date.now(); let n = 0;
while (Date.now() - t0 < DURATA) {
  await casa.waitForTimeout(DURATA / 5);
  await casa.screenshot({ path: `${out}/ospite_${n}.png` });
  await tv.screenshot({ path: `${out}/host_${n}.png` });
  n++;
}
console.log('errori:', errori.length ? errori.slice(0, 20).join('\n') : 'nessuno');
await browser.close(); srv.close(); process.exit(0);
