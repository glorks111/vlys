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
const { spawn, execFileSync } = require('child_process');

const ROOT = path.resolve(__dirname, '..', '..');
const OUT = path.join(ROOT, 'build', 'trailer');
const AUDIO = path.join(ROOT, 'assets', 'audio');
const args = Object.fromEntries(process.argv.slice(2).reduce((a, v, i, arr) => (v.startsWith('--') ? a.concat([[v.slice(2), arr[i + 1] && !arr[i + 1].startsWith('--') ? arr[i + 1] : true]]) : a), []));
const FPS = +(args.fps || 30);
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

// Sentez sesler (yağmur, drone, kalp atışı, telsiz cızırtısı...) — ffmpeg ile bir kez üretilir
const GEN = {
  rain: 'anoisesrc=d=100:c=pink:a=0.55:r=44100,highpass=f=400,lowpass=f=6000',
  drone: "aevalsrc='0.35*sin(2*PI*55*t)*(0.7+0.3*sin(2*PI*0.25*t))+0.18*sin(2*PI*82.4*t)+0.1*sin(2*PI*110.5*t)':s=44100:d=14",
  heart: "aevalsrc='0.9*sin(2*PI*48*t)*exp(-18*mod(t,0.9))+0.6*sin(2*PI*44*t)*exp(-18*mod(t-0.24,0.9))*gte(mod(t,0.9),0.24)':s=44100:d=4.2",
  static: 'anoisesrc=d=5:c=white:a=0.35:r=44100,bandpass=f=2200:w=1800,tremolo=f=11:d=0.7',
  rumble: 'anoisesrc=d=5:c=brown:a=0.9:r=44100,lowpass=f=160,afade=t=in:d=1.5',
  siren: "aevalsrc='0.12*sin(2*PI*680*t+380*sin(2*PI*0.35*t))':s=44100:d=4,lowpass=f=1800,aecho=0.8:0.7:300:0.4",
  thunks: "aevalsrc='0.9*sin(2*PI*58*t)*exp(-22*mod(t,0.17))*lt(t,2.1)':s=44100:d=2.4",
  doorbell: "aevalsrc='0.35*sin(2*PI*660*t)*exp(-4*t)*lt(t,0.55)+0.35*sin(2*PI*523*t)*exp(-4*(t-0.55))*gte(t,0.55)':s=44100:d=1.8",
  scooter: "aevalsrc='0.22*sin(2*PI*(70+8*sin(2*PI*0.3*t))*t)*(0.55+0.45*sin(2*PI*35*t))+0.05*sin(2*PI*140*t)':s=44100:d=20,lowpass=f=900",
  growl: 'anoisesrc=d=8:c=brown:a=0.8:r=44100,lowpass=f=280,tremolo=f=6:d=0.8,afade=t=in:d=2',
  twang: "aevalsrc='0.6*sin(2*PI*(210-90*t)*t)*exp(-10*t)':s=44100:d=0.5",
  tick: "aevalsrc='0.9*sin(2*PI*1700*t)*exp(-70*t)+0.5*sin(2*PI*420*t)*exp(-30*t)':s=44100:d=0.4",
  traffic: 'anoisesrc=d=20:c=brown:a=0.35:r=44100,lowpass=f=420',
  candle: 'anoisesrc=d=14:c=pink:a=0.05:r=44100,lowpass=f=900',
};
async function genSound(name) {
  const dir = path.join(OUT, 'gen'); fs.mkdirSync(dir, { recursive: true });
  const file = path.join(dir, name + '.wav');
  if (!fs.existsSync(file)) await run('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'lavfi', '-i', GEN[name], '-ac', '2', file]);
  return file;
}
let VOICE_DIR = 'voices';
function findVoice(id) {
  for (const ext of ['wav', 'mp3', 'm4a', 'ogg']) { const f = path.join(__dirname, VOICE_DIR, `${id}.${ext}`); if (fs.existsSync(f)) return f; }
  return null;
}
// Varsayılan (tanıtım) müzik planı
const PROMO_MUSIC = [
  { file: 'music/menu.ogg', at: 0, from: 0, dur: 12.6, vol: .75, fin: 1.5, fout: 1 },
  { file: 'music/game.ogg', at: 12, from: 0, dur: 34.6, vol: .6, fin: .3, fout: .8, loop: true },
  { file: 'music/boss.ogg', at: 46, from: 0, dur: 14, vol: .7, fin: .2 },
];
async function mixAudio(cues, music, dur, videoPath, finalPath) {
  const inputs = ['-i', videoPath];
  const f = [], labels = [];
  let idx = 1;
  const A = 'aformat=sample_rates=44100:channel_layouts=stereo';
  // Seslendirme sırasında müziği kıs (ducking)
  const duck = [];
  for (const [t, name] of cues) {
    if (!name.startsWith('voice:')) continue;
    const vf = findVoice(name.slice(6)); if (!vf) continue;
    const d = parseFloat(execFileSync('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', vf]).toString());
    duck.push(`between(t,${(t - 0.15).toFixed(2)},${(t + d + 0.2).toFixed(2)})`);
  }
  const DUCK = duck.length ? `,volume='if(${duck.join('+')},0.4,1)':eval=frame` : '';
  for (const m of music) {
    const file = m.gen ? await genSound(m.gen) : path.join(AUDIO, m.file);
    if (m.loop || m.gen) inputs.push('-stream_loop', '-1');
    inputs.push('-i', file);
    const fin = m.fin ? `,afade=t=in:d=${m.fin}` : '', fout = m.fout ? `,afade=t=out:st=${(m.dur - m.fout).toFixed(3)}:d=${m.fout}` : '';
    f.push(`[${idx}:a]${A},atrim=${m.from || 0}:${((m.from || 0) + m.dur).toFixed(3)},asetpts=PTS-STARTPTS${fin}${fout},volume=${m.vol},adelay=${Math.round(m.at * 1000)}:all=1${DUCK}[m${idx}]`);
    labels.push(`[m${idx}]`); idx++;
  }
  for (const [t, name, vol] of cues) {
    let file, extra = '';
    if (name.startsWith('gen:')) file = await genSound(name.slice(4));
    else if (name.startsWith('voice:')) {
      const id = name.slice(6); file = findVoice(id);
      if (!file) { console.log('seslendirme yok (atlandı):', id); continue; }
      if (id.startsWith('telsiz')) extra = ',highpass=f=350,lowpass=f=3200,volume=1.6';
      else extra = ',volume=1.3';
    } else file = path.join(AUDIO, 'sfx', name + '.wav');
    if (!fs.existsSync(file)) { console.warn('eksik ses:', name); continue; }
    inputs.push('-i', file);
    f.push(`[${idx}:a]${A}${extra},volume=${(vol * 0.9).toFixed(2)},adelay=${Math.round(t * 1000)}:all=1[s${idx}]`);
    labels.push(`[s${idx}]`); idx++;
  }
  f.push(`${labels.join('')}amix=inputs=${labels.length}:normalize=0:duration=longest,alimiter=limit=0.9,atrim=0:${dur},afade=t=out:st=${dur - 1}:d=1[a]`);
  const script = path.join(OUT, 'mix.txt');
  fs.writeFileSync(script, f.join(';\n'));
  await run('ffmpeg', ['-y', '-loglevel', 'error', ...inputs, '-filter_complex_script', script, '-map', '0:v', '-map', '[a]', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart', '-t', String(dur), finalPath]);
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
    const q = ['film', 'cut', 'lang'].filter(k => args[k]).map(k => `&${k}=${args[k]}`).join('');
    await page.goto(`http://127.0.0.1:${port}/tools/trailer/${args.page || 'trailer'}.html?w=${w}&h=${h}${q}`);
    await page.waitForFunction(() => window.READY && window.renderFrame);
    await page.evaluate(() => window.READY);
    const DUR = await page.evaluate(() => window.DURATION);
    const NAME = (await page.evaluate(() => window.FILM_NAME)) || 'deadwave_trailer';
    const MUSIC = (await page.evaluate(() => window.MUSIC)) || PROMO_MUSIC;
    VOICE_DIR = (await page.evaluate(() => window.VOICE_DIR)) || 'voices';
    if (args.stills) {
      for (const t of String(args.stills).split(',').map(Number)) {
        // sahne durumu sıralı kurulduğu için kareden biraz önce başla
        const data = await page.evaluate(t => window.renderFrame(t), t);
        const file = path.join(OUT, `still_${NAME}_${tag}_${t.toFixed(2)}.jpg`);
        fs.writeFileSync(file, Buffer.from(data.split(',')[1], 'base64'));
        console.log(file);
      }
      await page.close();
      continue;
    }
    if (args['mix-only']) { // mevcut sessiz videoya yalnızca sesi ekle
      const cues = await page.evaluate(() => window.getCues());
      await mixAudio(cues, MUSIC, DUR, path.join(OUT, `video_${NAME}_${tag}.mp4`), path.join(OUT, `${NAME}_${tag}.mp4`));
      console.log('HAZIR:', tag); await page.close(); continue;
    }
    if (!args.from && !args.to && !args['no-chunks']) { // parça parça render: kesilirse kaldığı yerden devam eder
      const N = Math.round(DUR * FPS), CH = FPS * 10, segs = [];
      const t0 = Date.now(); let done = 0;
      for (let k = 0; k * CH < N; k++) {
        const seg = path.join(OUT, 'seg', `${NAME}_${tag}_${FPS}_${String(k).padStart(3, '0')}.mp4`); segs.push(seg);
        if (fs.existsSync(seg)) continue;
        fs.mkdirSync(path.dirname(seg), { recursive: true });
        const tmp = seg + '.part.mp4';
        const ff = spawn('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'image2pipe', '-framerate', String(FPS), '-c:v', 'mjpeg', '-i', '-', '-c:v', 'libx264', '-preset', 'slow', '-crf', '20', '-pix_fmt', 'yuv420p', '-r', String(FPS), tmp], { stdio: ['pipe', 'inherit', 'inherit'] });
        const fin = new Promise(r => ff.on('close', r));
        for (let i = k * CH; i < Math.min(N, (k + 1) * CH); i++) {
          const data = await page.evaluate(t => window.renderFrame(t), i / FPS);
          const buf = Buffer.from(data.split(',')[1], 'base64');
          if (!ff.stdin.write(buf)) await new Promise(r => ff.stdin.once('drain', r));
          done++;
        }
        ff.stdin.end(); await fin; fs.renameSync(tmp, seg);
        console.log(`${tag} parça ${k + 1}/${Math.ceil(N / CH)}  ${((Date.now() - t0) / 1000 / done).toFixed(2)} sn/kare`);
      }
      const video = path.join(OUT, `video_${NAME}_${tag}.mp4`), list = path.join(OUT, 'seg', `${NAME}_${tag}.txt`);
      fs.writeFileSync(list, segs.map(f => `file '${f}'`).join('\n'));
      await run('ffmpeg', ['-y', '-loglevel', 'error', '-f', 'concat', '-safe', '0', '-i', list, '-c', 'copy', video]);
      const cues = await page.evaluate(() => window.getCues());
      fs.writeFileSync(path.join(OUT, `cues_${NAME}.json`), JSON.stringify(cues));
      const final = path.join(OUT, `${NAME}_${tag}.mp4`);
      await mixAudio(cues, MUSIC, DUR, video, final);
      console.log('HAZIR:', final); await page.close(); continue;
    }
    const from = +(args.from || 0), to = +(args.to || DUR);
    const n = Math.round((to - from) * FPS);
    const video = path.join(OUT, `video_${NAME}_${tag}.mp4`);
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
      fs.writeFileSync(path.join(OUT, `cues_${NAME}.json`), JSON.stringify(cues));
      const final = path.join(OUT, `${NAME}_${tag}.mp4`);
      await mixAudio(cues, MUSIC, DUR, video, final);
      console.log('HAZIR:', final);
    } else console.log('önizleme:', video);
    await page.close();
  }
  await browser.close();
  server.close();
})().catch(e => { console.error(e); process.exit(1); });
