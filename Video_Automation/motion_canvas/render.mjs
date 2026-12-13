// رندر Motion Canvas من غير شاشة: vite بيشتغل، وبعدها بنختار مصدّر FFmpeg
// من لوحة الإعدادات ونضغط Render، ونستنى لحد ما يخلص.
// التشغيل:  npx vite --port 3000 &  ثم  node render.mjs
import puppeteer from 'puppeteer-core';
import fs from 'fs';

const OUT_DIR = './output';
const CHROME = process.env.CHROME_PATH ||
  ['/usr/bin/google-chrome', '/usr/bin/chromium', '/usr/bin/chromium-browser']
    .find((p) => fs.existsSync(p));

if (!CHROME) {
  console.error('محتاج جوجل كروم أو كروميوم، أو حط المسار في CHROME_PATH');
  process.exit(1);
}

const b = await puppeteer.launch({
  executablePath: CHROME,
  headless: 'new',
  args: ['--no-sandbox', '--disable-dev-shm-usage', '--disable-gpu',
         '--use-gl=swiftshader', '--window-size=1400,900'],
});
const p = await b.newPage();
p.on('pageerror', (e) => console.log('PAGEERR', e.message.slice(0, 200)));
await p.goto('http://127.0.0.1:3000/', {waitUntil: 'networkidle2', timeout: 60000});
await new Promise((r) => setTimeout(r, 7000));

// اختيار مصدّر FFmpeg
const picked = await p.evaluate(() => {
  const sel = [...document.querySelectorAll('select')]
    .find((s) => [...s.options].some((o) => o.text.includes('FFmpeg')));
  if (!sel) return 'no-select';
  const idx = [...sel.options].findIndex((o) => o.text.includes('FFmpeg'));
  sel.selectedIndex = idx;
  sel.dispatchEvent(new Event('change', {bubbles: true}));
  return sel.options[idx].text;
});
console.log('المصدّر:', picked);

await p.evaluate(() => {
  const btn = [...document.querySelectorAll('button')].find((b) => b.textContent.trim() === 'Render');
  btn && btn.click();
});

const t0 = Date.now();
let done = false;
for (let i = 0; i < 100; i++) {
  await new Promise((r) => setTimeout(r, 1500));
  const state = await p.evaluate(() => ({
    abort: [...document.querySelectorAll('button')].some((b) => b.textContent.trim() === 'Abort'),
    render: [...document.querySelectorAll('button')].some((b) => b.textContent.trim() === 'Render'),
  }));
  if (i % 4 === 0) console.log('t+' + Math.round((Date.now() - t0) / 1000) + 's', JSON.stringify(state));
  if (!state.abort && state.render) { done = true; break; }
}
console.log('خلص الرندر:', done, 'في', Math.round((Date.now() - t0) / 1000), 'ثانية');
console.log('الملفات:', fs.existsSync(OUT_DIR) ? fs.readdirSync(OUT_DIR).join(', ') : '(مفيش مجلد output)');
await b.close();
