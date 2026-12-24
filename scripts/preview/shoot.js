// node shoot.js <folder> <out.png> <height in pixels> <columns> name... : lays the drawings side by side.
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
(async () => {
  const [folder, out, height, columns, ...names] = process.argv.slice(2), fonts = path.resolve(__dirname, '../../RetroPlayer/Fonts');
  const face = (name, file) => `@font-face{font-family:${name};src:url(file://${fonts}/${file}.ttf)}`;
  const cover = `<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 100 100'><defs><linearGradient id='a' x2='1' y2='1'><stop stop-color='#2b2150'/><stop offset='.5' stop-color='#c2446b'/><stop offset='1' stop-color='#f4b54a'/></linearGradient></defs><rect width='100' height='100' fill='url(#a)'/><circle cx='62' cy='42' r='22' fill='#ffe9b8'/><path d='M0 78L30 56 52 74 74 58 100 76V100H0z' fill='#1c1533'/><text x='7' y='15' font-size='9' font-family='Liberation Sans' font-weight='700' fill='#fff'>PAPER SATELLITES</text></svg>`;
  fs.writeFileSync(path.join(folder, 'cover.svg'), cover);
  const items = names.map(n => fs.readFileSync(path.join(folder, n.replace('/', '_').replace(/:/g, '-') + '.svg'), 'utf8').replace(/i(\d+)(?=['")])/g, (m, d) => 'i' + names.indexOf(n) + '_' + d)
    .replace("<svg ", `<svg style="height:${height}px" `));
  const html = `<style>${face('ClickSans', 'ClickSans-Semibold')}${face('ClickRound', 'ClickRound-Regular')}${face('ClickRoundLight', 'ClickRound-Light')}${face('ClickRoundBold', 'ClickRound-Semibold')}
    body{margin:0;background:#b98d5f;display:inline-grid;grid-template-columns:repeat(${columns},auto);align-items:center;justify-items:center}</style>${items.join('')}`;
  const page_path = path.join(folder, 'page.html'); fs.writeFileSync(page_path, html);
  const browser = await chromium.launch(), page = await browser.newPage({ viewport: { width: 2000, height: 1200 }, deviceScaleFactor: 1 });
  await page.goto('file://' + page_path); await page.evaluate(() => document.fonts.ready);
  const box = await page.evaluate(() => { const r = document.body.getBoundingClientRect(); return { x: 0, y: 0, width: Math.ceil(r.width), height: Math.ceil(r.height) }; });
  await page.setViewportSize({ width: box.width, height: box.height });
  await page.screenshot({ path: out, clip: box }); await browser.close(); console.log(box.width + 'x' + box.height);
})();
