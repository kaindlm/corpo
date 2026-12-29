// Films the advisor saying each of its lines, one sheet of frames per line, in shades of grey.
// The game adds the corp's color. They are filmed at under half brightness, so that bright spots keep their shape.
// Run: node art/advisor/render.js [line ...]
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
const LINES = JSON.parse(fs.readFileSync(path.join(__dirname, 'lines.json')));
const TARGET = path.join(__dirname, '../../assets/advisor');
const WIDTH = 348, HEIGHT = 282, COLUMNS = 8, ROWS = 6, RATE = 15, STEPS = 4;

(async () => {
  fs.mkdirSync(TARGET, { recursive: true });
  const browser = await chromium.launch({ args: ['--use-gl=swiftshader', '--ignore-gpu-blocklist'] });
  const wanted = process.argv.slice(2);
  for (const [name, { words, mood }] of Object.entries(LINES)) {
    if (wanted.length && !wanted.includes(name)) continue;
    const page = await browser.newPage();
    await page.addScriptTag({ path: path.join(__dirname, 'holo.js') });
    const image = await page.evaluate(({ words, mood, w, h, columns, rows, rate, steps }) => {
      const face = document.createElement('canvas');
      face.width = w; face.height = h;
      const sheet = document.createElement('canvas');
      sheet.width = w * columns; sheet.height = h * rows;
      const pen = sheet.getContext('2d'), holo = new Holo(face, [0.45, 0.45, 0.45]);
      Object.assign(holo, { fit: 0.84, oy: 0.17, boost: 2.2, mood });
      const draw = holo.draw;
      const step = drawn => { holo.draw = drawn ? draw : () => {}; holo.step(1 / rate / steps); };
      for (let i = 0; i < 60; i++) step(false);
      holo.say(words, mood);
      for (let i = 0; i < columns * rows; i++) {
        for (let k = 0; k < steps; k++) step(k === steps - 1);
        pen.drawImage(face, (i % columns) * w, Math.floor(i / columns) * h);
      }
      return sheet.toDataURL('image/jpeg', 0.85);
    }, { words, mood, w: WIDTH, h: HEIGHT, columns: COLUMNS, rows: ROWS, rate: RATE, steps: STEPS });
    fs.writeFileSync(path.join(TARGET, name + '.jpg'), Buffer.from(image.split(',')[1], 'base64'));
    await page.close();
  }
  await browser.close();
})();
