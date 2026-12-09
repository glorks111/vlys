// Deadwave fragman render'ı: headless Chromium + Three.js -> ffmpeg (MP4, H.264 + AAC).
// Kullanım:
//   node tools/trailer/render.js                       # iki format (16:9 ve 9:16), 30 fps
//   node tools/trailer/render.js --format landscape     # yalnızca 1920x1080
//   node tools/trailer/render.js --stills 3,9,13.7      # kontrol için tek kareler (PNG yerine JPG)
//   node tools/trailer/render.js --from 12 --to 15      # kısmi önizleme (sessiz)
// Çıktı: build/trailer/  (deadwave_trailer_16x9.mp4, deadwave_trailer_9x16.mp4)
const { chromium } = require('playwright');
const http = require('http');
const fs = require('fs');
const path = require('path');
const { spawn } = require('child_process');

const ROOT = path.resolve(__dirname, '..', '..');
const OUT = path.join(ROOT, 'build', 'trailer');
const AUDIO = path.join(ROOT, 'assets', 'audio');
const args = Object.fromEntries(process.argv.slice(2).reduce((a, v, i, arr) => (v.startsWith('--') ? a.concat([[v.slice(2), arr[i + 1] && !arr[i + 1].startsWith('--') ? arr[i + 1] : true]]) : a), []));
const FPS = +(args.fps || 30);
const DUR = 60;
const FORMATS = { landscape: [1920, 1080, '16x9'], portrait: [1080, 1920, '9x16'] };
const formats = args.format ? [args.format] : ['landscape', 'portrait'];
fs.mkdirSync(OUT, { recursive: true });

const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.ttf': 'font/ttf', '.png': 'image/png' };
const server = http.createServer((req, res) => {
  const p = path.join(ROOT, decodeURIComponent(req.url.split('?')[0]));
  if (!p.startsWith(ROOT) || !fs.existsSync(p) || fs.statSync(p).isDirectory()) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'Content-Type': MIME[path.extname(p)] || 'application/octet-stream' });
  fs.createReadStream(p).pipe(res);
});

function run(cmd, a) {
  return new Promise((ok, bad) => { const p = spawn(cmd, a, { stdio: ['ignore', 'inherit', 'inherit'] }); p.on('close', c => c === 0 ? ok() : bad(new Error(cmd + ' exit ' + c))); });
}

async function mixAudio(cues, videoPath, finalPath) {
  // müzik: 0-12 menü (atmosfer), 12-46 oyun (döngü), 46-60 boss
  const inputs = ['-i', videoPath,
    '-i', path.join(AUDIO, 'music', 'menu.ogg'),
    '-stream_loop', '2', '-i', path.join(AUDIO, 'music', 'game.ogg'),
    '-i', path.join(AUDIO, 'music', 'boss.ogg')];
  const f = [
    '[1:a]aformat=sample_rates=44100:channel_layouts=stereo,atrim=0:12.6,afade=t=in:d=1.5,afade=t=out:st=11.6:d=1,volume=0.75[m1]',
    '[2:a]aformat=sample_rates=44100:channel_layouts=stereo,atrim=0:34.6,afade=t=in:d=0.3,afade=t=out:st=33.8:d=0.8,volume=0.6,adelay=12000:all=1[m2]',
    '[3:a]aformat=sample_rates=44100:channel_layouts=stereo,atrim=0:14,afade=t=in:d=0.2,volume=0.7,adelay=46000:all=1[m3]',
  ];
  const labels = ['[m1]', '[m2]', '[m3]'];
  let idx = 4;
  for (const [t, name, vol] of cues) {
    const file = path.join(AUDIO, 'sfx', name + '.wav');
    if (!fs.existsSync(file)) { console.warn('eksik ses:', name); continue; }
    inputs.push('-i', file);
    f.push(`[${idx}:a]aformat=sample_rates=44100:channel_layouts=stereo,volume=${(vol * 0.9).toFixed(2)},adelay=${Math.round(t * 1000)}:all=1[s${idx}]`);
    labels.push(`[s${idx}]`);
    idx++;
  }
  f.push(`${labels.join('')}amix=inputs=${labels.length}:normalize=0:duration=longest,alimiter=limit=0.9,atrim=0:${DUR},afade=t=out:st=${DUR - 1}:d=1[a]`);
  const script = path.join(OUT, 'mix.txt');
  fs.writeFileSync(script, f.join(';\n'));
  await run('ffmpeg', ['-y', '-loglevel', 'error', ...inputs, '-filter_complex_script', script, '-map', '0:v', '-map', '[a]', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart', '-shortest', finalPath]);
}

(async () => {
  await new Promise(r => server.listen(0, '127.0.0.1', r));
  const port = server.address().port;
  const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  for (const fmt of formats) {
    const [w, h, tag] = FORMATS[fmt];
    const page = await browser.newPage({ viewport: { width: w, height: h } });
    page.on('console', m => { if (m.type() === 'error' || m.type() === 'warning') console.log('[page]', m.text()); });
    page.on('pageerror', e => console.log('[pageerror]', e.message));
    await page.goto(`http://127.0.0.1:${port}/tools/trailer/trailer.html?w=${w}&h=${h}`);
    await page.waitForFunction(() => window.READY && window.renderFrame);
    await page.evaluate(() => window.READY);
    if (args.stills) {
      for (const t of String(args.stills).split(',').map(Number)) {
        // sahne durumu sıralı kurulduğu için kareden biraz önce başla
        const data = await page.evaluate(t => window.renderFrame(t), t);
        const file = path.join(OUT, `still_${tag}_${t.toFixed(2)}.jpg`);
        fs.writeFileSync(file, Buffer.from(data.split(',')[1], 'base64'));
        console.log(file);
      }
      await page.close();
      continue;
    }
    if (args['mix-only']) { // mevcut sessiz videoya yalnızca sesi ekle
      const cues = await page.evaluate(() => window.getCues());
      await mixAudio(cues, path.join(OUT, `video_${tag}.mp4`), path.join(OUT, `deadwave_trailer_${tag}.mp4`));
      console.log('HAZIR:', tag); await page.close(); continue;
    }
    const from = +(args.from || 0), to = +(args.to || DUR);
    const n = Math.round((to - from) * FPS);
    const video = path.join(OUT, `video_${tag}.mp4`);
    const ff = spawn('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'image2pipe', '-framerate', String(FPS), '-c:v', 'mjpeg', '-i', '-', '-c:v', 'libx264', '-preset', 'slow', '-crf', '20', '-pix_fmt', 'yuv420p', '-r', String(FPS), video], { stdio: ['pipe', 'inherit', 'inherit'] });
    const done = new Promise(r => ff.on('close', r));
    const t0 = Date.now();
    for (let i = 0; i < n; i++) {
      const t = from + i / FPS;
      const data = await page.evaluate(t => window.renderFrame(t), t);
      const buf = Buffer.from(data.split(',')[1], 'base64');
      if (!ff.stdin.write(buf)) await new Promise(r => ff.stdin.once('drain', r));
      if (i % 60 === 0) console.log(`${tag} kare ${i}/${n}  ${((Date.now() - t0) / 1000 / (i + 1)).toFixed(2)} sn/kare`);
    }
    ff.stdin.end(); await done;
    if (from === 0 && to === DUR) {
      const cues = await page.evaluate(() => window.getCues());
      fs.writeFileSync(path.join(OUT, 'cues.json'), JSON.stringify(cues));
      const final = path.join(OUT, `deadwave_trailer_${tag}.mp4`);
      await mixAudio(cues, video, final);
      console.log('HAZIR:', final);
    } else console.log('önizleme:', video);
    await page.close();
  }
  await browser.close();
  server.close();
})().catch(e => { console.error(e); process.exit(1); });
