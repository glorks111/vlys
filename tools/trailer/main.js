// Deadwave: Zombie Arena — 60 sn oyun içi sinematik (3D, Three.js).
// Tamamen deterministik: window.renderFrame(t) verilen saniyenin karesini çizer, JPEG dataURL döndürür.
// window.getCues() ses efektlerinin zaman çizelgesini verir (render.js ffmpeg ile miksler).
import * as THREE from 'three';

const P = new URLSearchParams(location.search);
const W = +(P.get('w') || 1920), H = +(P.get('h') || 1080);
const VERT = H > W, ASPECT = W / H, U = Math.min(W, H) / 1080;

// ------------------------------------------------------------------ yardımcılar
const clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x));
const lerp = (a, b, t) => a + (b - a) * t;
const smooth = (e0, e1, x) => { const t = clamp((x - e0) / (e1 - e0)); return t * t * (3 - 2 * t); };
const easeOut = t => 1 - Math.pow(1 - clamp(t), 3);
const easeIn = t => Math.pow(clamp(t), 3);
const easeInOut = t => { t = clamp(t); return t < .5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2; };
const hash = n => { const s = Math.sin(n * 127.1 + 311.7) * 43758.5453; return s - Math.floor(s); };
function rng(seed) { let a = (seed * 2654435761) >>> 0 || 1; return () => { a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }
const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z);
const PI = Math.PI;

// ------------------------------------------------------------------ renderer
const out = document.getElementById('out');
out.width = W; out.height = H;
const ctx = out.getContext('2d');
const glCanvas = document.createElement('canvas');
const renderer = new THREE.WebGLRenderer({ canvas: glCanvas, antialias: true, preserveDrawingBuffer: true });
renderer.setPixelRatio(1);
renderer.setSize(W, H, false);
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.15;
renderer.outputColorSpace = THREE.SRGBColorSpace;

const scene = new THREE.Scene();
const FOG_COLOR = new THREE.Color(0x2c0f0c);
scene.fog = new THREE.FogExp2(FOG_COLOR, 0.02);
scene.background = FOG_COLOR;
const camera = new THREE.PerspectiveCamera(45, ASPECT, 0.1, 900);

function setCam(pos, look, hfovLand, vertMul = 0.72) {
  camera.position.copy(pos);
  camera.lookAt(look);
  const hf = (VERT ? hfovLand * vertMul : hfovLand) * PI / 180;
  camera.fov = 2 * Math.atan(Math.tan(hf / 2) / ASPECT) * 180 / PI;
  camera.updateProjectionMatrix();
}

// ------------------------------------------------------------------ geometri / malzeme önbelleği
const GC = {};
const geo = (k, f) => GC[k] || (GC[k] = f());
const gBox = (w, h, d) => geo(`b${w},${h},${d}`, () => new THREE.BoxGeometry(w, h, d));
const gCap = (r, l, rs = 8) => geo(`c${r},${l},${rs}`, () => new THREE.CapsuleGeometry(r, l, 3, rs));
const gSph = (r, ws = 12, hs = 9) => geo(`s${r},${ws},${hs}`, () => new THREE.SphereGeometry(r, ws, hs));
const gHemi = r => geo(`h${r}`, () => new THREE.SphereGeometry(r, 14, 7, 0, PI * 2, 0, PI / 2));
const gCyl = (rt, rb, h, s = 10) => geo(`y${rt},${rb},${h},${s}`, () => new THREE.CylinderGeometry(rt, rb, h, s));
const gTor = (r, t) => geo(`t${r},${t}`, () => new THREE.TorusGeometry(r, t, 6, 12));
const MC = {};
function M(color, o = {}) {
  if (color && color.isMaterial) return color;
  const key = color + JSON.stringify(o);
  if (!MC[key]) {
    MC[key] = new THREE.MeshStandardMaterial({
      color, roughness: o.r ?? 0.82, metalness: o.m ?? 0, emissive: o.e ?? 0, emissiveIntensity: o.ei ?? 1,
      flatShading: !!o.flat, transparent: !!o.tr, opacity: o.op ?? 1, side: o.ds ? THREE.DoubleSide : THREE.FrontSide,
    });
  }
  return MC[key];
}
const BASIC = {};
function MB(color, add = true) {
  const k = color + '' + add;
  if (!BASIC[k]) BASIC[k] = new THREE.MeshBasicMaterial({ color, transparent: true, blending: add ? THREE.AdditiveBlending : THREE.NormalBlending, depthWrite: false, fog: false, toneMapped: false });
  return BASIC[k];
}
function mk(g, mat, x = 0, y = 0, z = 0, parent = null, shadow = true) {
  const m = new THREE.Mesh(g, M(mat));
  m.position.set(x, y, z);
  m.castShadow = shadow; m.receiveShadow = shadow;
  if (parent) parent.add(m);
  return m;
}

// ------------------------------------------------------------------ dokular
function canvasTex(w, h, draw, repeat = 1) {
  const c = document.createElement('canvas'); c.width = w; c.height = h;
  draw(c.getContext('2d'), w, h);
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  t.repeat.set(repeat, repeat);
  t.anisotropy = 8;
  return t;
}
const TEX = {};
TEX.asphalt = canvasTex(2048, 2048, (g, w, h) => {
  const R = rng(11);
  g.fillStyle = '#232529'; g.fillRect(0, 0, w, h);
  for (let i = 0; i < 260; i++) { // büyük ton lekeleri
    const x = R() * w, y = R() * h, r = 40 + R() * 220;
    const gr = g.createRadialGradient(x, y, 0, x, y, r);
    const c = R() < .5 ? '30,32,36' : '42,45,50';
    gr.addColorStop(0, `rgba(${c},0.35)`); gr.addColorStop(1, `rgba(${c},0)`);
    g.fillStyle = gr; g.fillRect(x - r, y - r, r * 2, r * 2);
  }
  for (let i = 0; i < 90000; i++) { // agrega
    const v = 22 + R() * 34 | 0; g.fillStyle = `rgb(${v},${v + 1},${v + 4})`;
    const s = 1 + R() * 2.5; g.fillRect(R() * w, R() * h, s, s);
  }
  // şerit çizgileri
  g.fillStyle = 'rgba(160,140,60,0.55)';
  for (let y = 0; y < h; y += 220) g.fillRect(w / 2 - 14, y, 10, 130);
  g.fillStyle = 'rgba(180,180,170,0.35)';
  g.fillRect(90, 0, 16, h); g.fillRect(w - 106, 0, 16, h);
  // çatlaklar
  g.strokeStyle = 'rgba(8,9,11,0.9)'; g.lineCap = 'round';
  for (let i = 0; i < 70; i++) {
    let x = R() * w, y = R() * h, a = R() * PI * 2;
    g.lineWidth = 1 + R() * 3; g.beginPath(); g.moveTo(x, y);
    const n = 8 + R() * 30 | 0;
    for (let k = 0; k < n; k++) { a += (R() - .5) * 1.2; x += Math.cos(a) * 14; y += Math.sin(a) * 14; g.lineTo(x, y); if (R() < .12) { g.moveTo(x, y); } }
    g.stroke();
  }
  // yağ ve kan lekeleri
  for (let i = 0; i < 30; i++) {
    const x = R() * w, y = R() * h, r = 30 + R() * 120, blood = R() < .45;
    for (let k = 0; k < 7; k++) {
      const ox = x + (R() - .5) * r, oy = y + (R() - .5) * r, rr = r * (.3 + R() * .5);
      const gr = g.createRadialGradient(ox, oy, 0, ox, oy, rr);
      gr.addColorStop(0, blood ? 'rgba(70,8,6,0.55)' : 'rgba(6,6,8,0.5)'); gr.addColorStop(1, 'rgba(0,0,0,0)');
      g.fillStyle = gr; g.fillRect(ox - rr, oy - rr, rr * 2, rr * 2);
    }
  }
  // rögar kapakları
  for (let i = 0; i < 3; i++) {
    const x = 300 + R() * 1400, y = 300 + R() * 1400;
    g.fillStyle = '#17181b'; g.beginPath(); g.arc(x, y, 46, 0, PI * 2); g.fill();
    g.strokeStyle = '#2f3134'; g.lineWidth = 3;
    for (let k = -36; k <= 36; k += 12) { g.beginPath(); g.moveTo(x - 40, y + k); g.lineTo(x + 40, y + k); g.stroke(); }
  }
}, 5);
TEX.plaid = canvasTex(128, 128, (g, w) => {
  g.fillStyle = '#8c1f1a'; g.fillRect(0, 0, w, w);
  g.fillStyle = 'rgba(15,10,10,0.75)';
  for (let i = 0; i < w; i += 32) { g.fillRect(i, 0, 12, w); g.fillRect(0, i, w, 12); }
  g.fillStyle = 'rgba(230,200,160,0.25)';
  for (let i = 16; i < w; i += 32) { g.fillRect(i, 0, 2, w); g.fillRect(0, i, w, 2); }
}, 3);
TEX.camo = canvasTex(256, 256, (g, w) => {
  const R = rng(5); g.fillStyle = '#4d5a36'; g.fillRect(0, 0, w, w);
  const cs = ['#36401f', '#6b6a44', '#2a2a1c', '#5a4a30'];
  for (let i = 0; i < 70; i++) {
    g.fillStyle = cs[i % 4]; g.beginPath();
    const x = R() * w, y = R() * w;
    for (let k = 0; k < 7; k++) { const a = k / 7 * PI * 2, r = 8 + R() * 18; g.lineTo(x + Math.cos(a) * r, y + Math.sin(a) * r); }
    g.fill();
  }
}, 2);
TEX.splat = canvasTex(256, 256, (g, w) => {
  const R = rng(9);
  for (let i = 0; i < 26; i++) {
    const a = R() * PI * 2, d = R() * R() * 95, r = 10 + R() * 34;
    const x = w / 2 + Math.cos(a) * d, y = w / 2 + Math.sin(a) * d;
    g.fillStyle = `rgba(${90 + R() * 40 | 0},6,4,${0.7 + R() * .3})`; g.beginPath(); g.arc(x, y, r * (1 - d / 140), 0, PI * 2); g.fill();
  }
  for (let i = 0; i < 40; i++) { const a = R() * PI * 2, d = 60 + R() * 60; g.fillStyle = 'rgba(110,8,6,0.9)'; g.beginPath(); g.arc(w / 2 + Math.cos(a) * d, w / 2 + Math.sin(a) * d, 2 + R() * 6, 0, PI * 2); g.fill(); }
});
TEX.splat.wrapS = TEX.splat.wrapT = THREE.ClampToEdgeWrapping; TEX.splat.repeat.set(1, 1);
function windowTex(seed, cols, rows) {
  return canvasTex(256, 512, (g, w, h) => {
    const R = rng(seed);
    g.fillStyle = '#060608'; g.fillRect(0, 0, w, h);
    const cw = w / cols, ch = h / rows;
    for (let i = 0; i < cols; i++) for (let j = 0; j < rows; j++) {
      const r = R();
      g.fillStyle = r < .07 ? `rgb(${200 + R() * 55 | 0},${110 + R() * 60 | 0},40)` : r < .1 ? '#5a1a10' : '#101216';
      g.fillRect(i * cw + cw * .2, j * ch + ch * .2, cw * .6, ch * .55);
    }
  });
}
TEX.win = [windowTex(1, 6, 14), windowTex(2, 4, 10), windowTex(3, 8, 18)];
TEX.win.forEach(t => { t.wrapS = t.wrapT = THREE.ClampToEdgeWrapping; t.repeat.set(1, 1); });
TEX.moon = canvasTex(512, 512, (g, w) => {
  const c = w / 2;
  let gr = g.createRadialGradient(c, c, 60, c, c, c);
  gr.addColorStop(0, 'rgba(255,70,40,0.55)'); gr.addColorStop(0.35, 'rgba(190,30,20,0.22)'); gr.addColorStop(1, 'rgba(120,10,10,0)');
  g.fillStyle = gr; g.fillRect(0, 0, w, w);
  gr = g.createRadialGradient(c - 20, c - 20, 10, c, c, 110);
  gr.addColorStop(0, '#ff8a5a'); gr.addColorStop(.7, '#d0301c'); gr.addColorStop(1, '#8a140c');
  g.fillStyle = gr; g.beginPath(); g.arc(c, c, 110, 0, PI * 2); g.fill();
  const R = rng(3);
  for (let i = 0; i < 14; i++) { g.fillStyle = 'rgba(110,14,8,0.18)'; g.beginPath(); g.arc(c + (R() - .5) * 150, c + (R() - .5) * 150, 6 + R() * 22, 0, PI * 2); g.fill(); }
  g.globalCompositeOperation = 'destination-in';
  g.fillStyle = '#000'; g.beginPath(); g.arc(c, c, c, 0, PI * 2); g.fill();
});
TEX.moon.wrapS = TEX.moon.wrapT = THREE.ClampToEdgeWrapping; TEX.moon.repeat.set(1, 1);
TEX.glow = canvasTex(128, 128, (g, w) => {
  const gr = g.createRadialGradient(w / 2, w / 2, 0, w / 2, w / 2, w / 2);
  gr.addColorStop(0, 'rgba(255,255,255,1)'); gr.addColorStop(.25, 'rgba(255,255,255,0.5)'); gr.addColorStop(1, 'rgba(255,255,255,0)');
  g.fillStyle = gr; g.fillRect(0, 0, w, w);
});
TEX.glow.wrapS = TEX.glow.wrapT = THREE.ClampToEdgeWrapping; TEX.glow.repeat.set(1, 1);

// ------------------------------------------------------------------ ışıklar
const hemi = new THREE.HemisphereLight(0x8a6a78, 0x2a1612, 1.35);
scene.add(hemi);
const key = new THREE.DirectionalLight(0xffd6bc, 2.7);
key.castShadow = true;
key.shadow.mapSize.set(2048, 2048);
key.shadow.camera.left = -16; key.shadow.camera.right = 16; key.shadow.camera.top = 16; key.shadow.camera.bottom = -16;
key.shadow.camera.near = 1; key.shadow.camera.far = 80; key.shadow.bias = -0.0006; key.shadow.normalBias = 0.03;
scene.add(key); scene.add(key.target);
const rim = new THREE.DirectionalLight(0xff4a28, 2.6);
scene.add(rim); scene.add(rim.target);
const fill = new THREE.DirectionalLight(0x6f86c8, 0.55);
scene.add(fill); scene.add(fill.target);
function setFocus(f, keyDir = V(7, 13, 9)) {
  key.position.copy(f).add(keyDir); key.target.position.copy(f);
  rim.position.copy(f).add(V(-3, 5, -12)); rim.target.position.copy(f);
  fill.position.copy(f).add(V(-8, 4, 10)); fill.target.position.copy(f);
}
const LP = [];
for (let i = 0; i < 8; i++) { const l = new THREE.PointLight(0xffffff, 0, 22, 1.7); scene.add(l); LP.push(l); }
let LREQ = [];
function light(pos, color, int, dist = 22) { LREQ.push({ pos, color, int, dist }); }
function flushLights() {
  const c = camera.position;
  LREQ.forEach(r => { r.w = r.int / (1 + r.pos.distanceToSquared(c) / 300); });
  LREQ.sort((a, b) => b.w - a.w);
  LP.forEach((l, i) => {
    const r = LREQ[i];
    if (r) { l.position.copy(r.pos); l.color.set(r.color); l.intensity = r.int; l.distance = r.dist; } else l.intensity = 0;
  });
  LREQ = [];
}

// ------------------------------------------------------------------ dünya: gökyüzü, ay, zemin, arena, şehir
const sky = new THREE.Mesh(new THREE.SphereGeometry(500, 32, 16), new THREE.ShaderMaterial({
  side: THREE.BackSide, depthWrite: false, fog: false,
  uniforms: { top: { value: new THREE.Color(0x060509) }, hor: { value: new THREE.Color(0x5a1610) }, glow: { value: new THREE.Color(0.35, 0.05, 0.02) }, glow2: { value: new THREE.Color(0, 0, 0) } },
  vertexShader: 'varying vec3 vP; void main(){ vP = normalize(position); gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.); }',
  fragmentShader: 'uniform vec3 top; uniform vec3 hor; uniform vec3 glow; uniform vec3 glow2; varying vec3 vP; void main(){ float h = clamp(vP.y*2.2,0.,1.); vec3 c = mix(hor, top, pow(h,.6)); float m = pow(max(dot(vP, normalize(vec3(0.,.2,-1.))),0.),18.); c += glow*m + glow2*pow(max(dot(vP, normalize(vec3(0.,.05,-1.))),0.),5.)*(1.-h); gl_FragColor = vec4(c,1.); }',
}));
sky.renderOrder = -10;
scene.add(sky);
const moon = new THREE.Sprite(new THREE.SpriteMaterial({ map: TEX.moon, fog: false, depthWrite: false, toneMapped: false, transparent: true }));
moon.scale.set(120, 120, 1);
moon.renderOrder = -9;
scene.add(moon);
const MOON_DIR = V(0, 0.22, -1).normalize();

const world = new THREE.Group(); scene.add(world);
const ground = new THREE.Mesh(new THREE.PlaneGeometry(420, 420), new THREE.MeshStandardMaterial({ map: TEX.asphalt, roughness: 0.95, color: 0xffffff }));
ground.rotation.x = -PI / 2; ground.receiveShadow = true;
TEX.asphalt.repeat.set(26, 26);
world.add(ground);

const FIRES = []; // {pos, s}
function jersey(x, z, rot) {
  const g = new THREE.Group(); g.position.set(x, 0, z); g.rotation.y = rot; world.add(g);
  const sh = new THREE.Shape(); sh.moveTo(-0.32, 0); sh.lineTo(0.32, 0); sh.lineTo(0.2, 0.3); sh.lineTo(0.12, 0.82); sh.lineTo(-0.12, 0.82); sh.lineTo(-0.2, 0.3); sh.closePath();
  const eg = geo('jersey', () => { const e = new THREE.ExtrudeGeometry(sh, { depth: 2.4, bevelEnabled: false }); e.translate(0, 0, -1.2); e.rotateY(PI / 2); return e; });
  mk(eg, M(0x77736b, { r: .95 }), 0, 0, 0, g);
  mk(gBox(2.42, 0.08, 0.5), M(0xa8501e, { r: .8 }), 0, 0.55, 0, g, false).scale.set(1, 1, 0.7);
  return g;
}
function barricade(x, z, rot) {
  const g = new THREE.Group(); g.position.set(x, 0, z); g.rotation.y = rot; world.add(g);
  const rust = M(0x6b3b22, { r: .75, m: .45 });
  mk(gBox(2.3, 1.25, 0.08), rust, 0, 0.85, 0, g).rotation.z = 0.04;
  mk(gBox(2.3, 0.1, 0.12), M(0x4a2a18, { m: .5, r: .7 }), 0, 1.4, 0, g);
  for (const sx of [-1, 1]) { const l = mk(gBox(0.1, 1.6, 0.1), M(0x3a2c24, { m: .6, r: .6 }), sx * 1.0, 0.75, 0.25, g); l.rotation.x = -0.3; }
  // dikenli tel
  const curve = new THREE.CatmullRomCurve3(Array.from({ length: 60 }, (_, i) => { const a = i * 0.9; return V(-1.15 + i * 2.3 / 59, 1.65 + Math.sin(a) * 0.17, Math.cos(a) * 0.17); }));
  const wire = new THREE.Mesh(geo('wire', () => new THREE.TubeGeometry(curve, 240, 0.012, 4)), M(0x8a8680, { m: .8, r: .4 }));
  g.add(wire);
  return g;
}
function car(x, z, rot, burning = true, color = 0x1d1b19) {
  const g = new THREE.Group(); g.position.set(x, 0, z); g.rotation.y = rot; world.add(g);
  const body = M(color, { r: .9, m: .3 });
  mk(gBox(1.9, 0.75, 4.3), body, 0, 0.72, 0, g);
  mk(gBox(1.7, 0.6, 2.2), body, 0, 1.38, -0.2, g);
  mk(gBox(1.6, 0.45, 2.0), M(0x0a0a0c, { r: .2, m: .5 }), 0, 1.38, -0.2, g, false).scale.set(1.07, 1, 1.02);
  for (const [wx, wz] of [[-0.95, 1.4], [0.95, 1.4], [-0.95, -1.4], [0.95, -1.4]]) { const w = mk(gCyl(0.36, 0.36, 0.26, 12), M(0x0b0b0b), wx, 0.36, wz, g); w.rotation.z = PI / 2; }
  if (burning) FIRES.push({ pos: g.localToWorld(V(0, 1.1, 1.3)), s: 1.0 }, { pos: g.localToWorld(V(0.2, 1.7, -0.4)), s: 0.7 });
  return g;
}
function lamp(x, z, rot) {
  const g = new THREE.Group(); g.position.set(x, 0, z); g.rotation.y = rot; world.add(g);
  const m = M(0x2a2c30, { m: .7, r: .5 });
  mk(gCyl(0.07, 0.1, 6, 8), m, 0, 3, 0, g);
  mk(gBox(0.08, 0.08, 1.4), m, 0, 5.95, 0.65, g);
  mk(gBox(0.3, 0.12, 0.5), M(0xffd9a0, { e: 0xffb060, ei: 1.5 }), 0, 5.88, 1.3, g, false);
}
// arena sınırı (yarıçap 17, -z yönünde sokak girişi)
{
  const n = 46;
  for (let i = 0; i < n; i++) {
    const a = i / n * PI * 2;
    const ang = ((a - PI * 1.5) % (PI * 2) + PI * 2) % (PI * 2);
    const gate = Math.min(ang, PI * 2 - ang) < 0.2; // -z kapısı (a = 3π/2 => z = -17)
    if (gate) continue;
    const x = Math.cos(a) * 17, z = Math.sin(a) * 17;
    const rot = -a + PI / 2;
    if (i % 3 === 0) barricade(x, z, rot); else jersey(x, z, rot);
  }
}
car(-4.2, -19.5, 0.5); car(4.6, -21.5, -0.3, true, 0x3a1612); car(-13, 6, 1.2, false, 0x252a30); car(12.5, -6, -2.1, true, 0x2a2420);
car(-6.5, -38, 0.1, true); car(5.5, -52, 2.9, false, 0x302018); car(-3, -70, 1.7, true);
for (let i = 0; i < 8; i++) { lamp(-9, -24 - i * 16, PI / 2); lamp(9, -32 - i * 16, -PI / 2); }
// yol kenarı molozu
{
  const R = rng(21);
  for (let i = 0; i < 90; i++) {
    const a = R() * PI * 2, d = 4 + R() * 40;
    const x = Math.cos(a) * d, z = Math.sin(a) * d;
    if (Math.abs(x) < 2.5 && d < 14) continue;
    const t = R();
    if (t < .45) mk(gBox(0.2 + R() * .5, 0.1 + R() * .2, 0.2 + R() * .5), M(0x4a4844, { r: 1, flat: true }), x, 0.08, z, world).rotation.y = R() * 3;
    else if (t < .6) { const ti = mk(gTor(0.32, 0.12), M(0x101010), x, 0.12, z, world); ti.rotation.x = PI / 2; }
    else if (t < .72) mk(gCyl(0.05, 0.22, 0.6, 10), M(0xd4561c, { r: .6 }), x, 0.3, z, world);
    else if (t < .85) mk(gSph(0.32, 8, 6), M(0x0e0e10, { r: .5 }), x, 0.22, z, world).scale.set(1, .7, 1.2);
    else mk(gBox(0.9, 0.7, 0.9), M(0x5a4228, { r: .9 }), x, 0.35, z, world).rotation.y = R() * 3;
  }
}
// şehir siluetleri
{
  const R = rng(33);
  const bmat = TEX.win.map(t => new THREE.MeshStandardMaterial({ color: 0x1b1a20, roughness: .9, emissiveMap: t, emissive: 0xffffff, emissiveIntensity: 0.9, map: t }));
  const add = (x, z, w, d, h) => { const m = new THREE.Mesh(gBox(1, 1, 1), bmat[(R() * 3) | 0]); m.scale.set(w, h, d); m.position.set(x, h / 2, z); world.add(m); };
  for (let i = 0; i < 70; i++) { // ring
    const a = R() * PI * 2; const ang = ((a - PI * 1.5) % (PI * 2) + PI * 2) % (PI * 2);
    if (Math.min(ang, PI * 2 - ang) < 0.35) continue;
    const d = 40 + R() * 70; add(Math.cos(a) * d, Math.sin(a) * d, 8 + R() * 14, 8 + R() * 14, 10 + R() * 45);
  }
  for (let i = 0; i < 16; i++) { // sokak boyunca
    for (const s of [-1, 1]) add(s * (17 + R() * 6), -30 - i * 13 - R() * 4, 9 + R() * 5, 10 + R() * 3, 12 + R() * 34);
  }
}

// ------------------------------------------------------------------ parçacıklar
const PVS = `attribute float size; attribute vec4 col; uniform float uScale; varying vec4 vC;
void main(){ vC = col; vec4 mv = modelViewMatrix*vec4(position,1.); gl_PointSize = clamp(size*uScale/max(-mv.z,0.1), 0., 900.); gl_Position = projectionMatrix*mv; }`;
const PFS = `varying vec4 vC; void main(){ float d = length(gl_PointCoord-.5); if(d>.5) discard; float a = smoothstep(.5,.05,d); gl_FragColor = vec4(vC.rgb, vC.a*a); }`;
function makePoints(n, blending) {
  const g = new THREE.BufferGeometry();
  const pos = new Float32Array(n * 3), col = new Float32Array(n * 4), size = new Float32Array(n);
  g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  g.setAttribute('col', new THREE.BufferAttribute(col, 4));
  g.setAttribute('size', new THREE.BufferAttribute(size, 1));
  const mat = new THREE.ShaderMaterial({ uniforms: { uScale: { value: 1 } }, vertexShader: PVS, fragmentShader: PFS, transparent: true, depthWrite: false, blending });
  const pts = new THREE.Points(g, mat); pts.frustumCulled = false;
  scene.add(pts);
  return { pts, n, i: 0, pos, col, size, g, mat };
}
const PADD = makePoints(14000, THREE.AdditiveBlending);
const PNRM = makePoints(9000, THREE.NormalBlending);
PADD.pts.renderOrder = 5; PNRM.pts.renderOrder = 4;
function pAdd(S, x, y, z, r, g, b, a, s) {
  if (S.i >= S.n || a <= 0.003) return;
  const i = S.i++;
  S.pos[i * 3] = x; S.pos[i * 3 + 1] = y; S.pos[i * 3 + 2] = z;
  S.col[i * 4] = r; S.col[i * 4 + 1] = g; S.col[i * 4 + 2] = b; S.col[i * 4 + 3] = a;
  S.size[i] = s;
}
function pFlush(S) {
  S.g.setDrawRange(0, S.i);
  S.g.attributes.position.needsUpdate = true; S.g.attributes.col.needsUpdate = true; S.g.attributes.size.needsUpdate = true;
  S.mat.uniforms.uScale.value = H / (2 * Math.tan(camera.fov * PI / 360));
  S.i = 0;
}

// ------------------------------------------------------------------ efekt sistemi (sahneye yerel zamanla, analitik)
let FX, CUES_LOCAL;
const stage = new THREE.Group(); scene.add(stage);
const fxGroup = new THREE.Group(); scene.add(fxGroup);
function fxReset() {
  FX = { bursts: [], booms: [], flashes: [], decals: [], arcs: [], projs: [], pools: [], shakes: [], tracers: [], beams: [] };
  CUES_LOCAL = [];
  fxGroup.clear();
}
fxReset();
const cue = (t, name, vol = 1) => CUES_LOCAL.push([t, name, vol]);
let SEED = 1;
function burst(t0, pos, o) { FX.bursts.push(Object.assign({ t0, pos: pos.clone(), n: 30, color: [1, .6, .2], spd: 4, grav: 9.8, life: 1, size: .07, add: true, drag: 1, seed: SEED++, dir: null, spread: 1, grow: 0, floor: 0.03, alpha: 1 }, o)); }
const GORE = { c1: [.42, .015, .01], c2: [.25, .01, .01], tex: null };
function blood(t0, pos, dir = null, k = 1) {
  burst(t0, pos, { n: 46 * k | 0, color: GORE.c1, spd: 4.5 * Math.sqrt(k), grav: 11, life: 1.4, size: .09, add: false, drag: 1.2, dir, spread: .8 });
  burst(t0, pos, { n: 14 * k | 0, color: GORE.c2, spd: 2, grav: 4, life: .9, size: .28, add: false, drag: 3, dir, spread: 1, grow: 1.5, alpha: .55 });
  decal(t0 + .25, V(pos.x + (dir ? dir.x * .8 : 0), 0, pos.z + (dir ? dir.z * .8 : 0)), 0.7 + k * .5);
}
function decal(t0, pos, r, color = 0xffffff) { FX.decals.push({ t0, pos: pos.clone(), r, color, rot: hash(SEED++) * 6, map: GORE.tex || TEX.splat }); }
function flash(t0, pos, color, int, dur = .25, dist = 24) { FX.flashes.push({ t0, pos: pos.clone(), color, int, dur, dist }); }
function shake(t0, amp, dur = .5) { FX.shakes.push({ t0, amp, dur }); }
function boom(t0, pos, s = 1, o = {}) {
  FX.booms.push({ t0, pos: pos.clone(), s, color: o.color ?? 0xff7a20 });
  const green = !!o.green;
  burst(t0, pos, { n: 120 * s | 0, color: green ? [.5, 1, .3] : [1, .55, .15], spd: 11 * s, grav: 9.8, life: 1.1, size: .09, drag: 1.4 });
  burst(t0, pos, { n: 46 * s | 0, color: green ? [.4, 1, .2] : [1, .42, .08], spd: 4.5 * s, grav: -2, life: .7, size: .75 * s, drag: 2.5, grow: 1.2, alpha: .55 });
  burst(t0, pos, { n: 40 * s | 0, color: [.07, .065, .06], spd: 6 * s, grav: 9.8, life: 1.4, size: .14, add: false, drag: .8 });
  burst(t0 + .05, V(pos.x, pos.y + .3, pos.z), { n: 34 * s | 0, color: green ? [.12, .2, .08] : [.11, .1, .095], spd: 3 * s, grav: -1.3, life: 3, size: 1.3 * s, add: false, drag: 2, grow: 1.2, alpha: .6 });
  flash(t0, pos.clone().add(V(0, 1, 0)), green ? 0x60ff40 : 0xff8a30, 380 * s, .6, 30);
  shake(t0, .22 * s, .6);
  decal(t0 + .1, V(pos.x, 0, pos.z), 1.8 * s, 0x222222);
  if (o.sfx !== false) cue(t0, 'explosion', Math.min(1, .7 + .2 * s));
}
function proj(t0, t1, from, to, h, obj, o = {}) { obj.visible = false; fxGroup.add(obj); FX.projs.push(Object.assign({ t0, t1, from: from.clone(), to: to.clone(), h, obj, spin: 12, trail: null }, o)); }
function arc(t0, t1, a, b, color = [.55, .8, 1]) { FX.arcs.push({ t0, t1, a, b, color, seed: SEED++ }); }
function tracer(t0, from, to, color = [1, .8, .4]) { FX.tracers.push({ t0, from: from.clone(), to: to.clone(), color }); }
function pool(t0, pos, r, color = 0x4dff3a) {
  const m = new THREE.Mesh(gCyl(1, 1, 0.02, 24), new THREE.MeshStandardMaterial({ color: 0x1a5a10, emissive: color, emissiveIntensity: 1.6, transparent: true, opacity: .85, roughness: .2 }));
  m.position.copy(pos); m.position.y = 0.02; m.visible = false; fxGroup.add(m);
  FX.pools.push({ t0, pos: pos.clone(), r, m });
}
function projPos(p, t) {
  const u = clamp((t - p.t0) / (p.t1 - p.t0));
  return V(lerp(p.from.x, p.to.x, u), lerp(p.from.y, p.to.y, u) + 4 * p.h * u * (1 - u), lerp(p.from.z, p.to.z, u));
}
const decalMeshes = [];
const boomMeshes = [];
function fxEval(t) {
  // patlamalar
  let bi = 0;
  for (const b of FX.booms) {
    const tau = t - b.t0; if (tau < 0 || tau > .9) continue;
    while (boomMeshes.length <= bi) {
      const outer = new THREE.Mesh(gSph(1, 18, 12), new THREE.MeshBasicMaterial({ color: 0xff7a20, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, fog: false, toneMapped: false }));
      const inner = new THREE.Mesh(gSph(1, 14, 10), new THREE.MeshBasicMaterial({ color: 0xfff0b0, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, fog: false, toneMapped: false }));
      scene.add(outer); scene.add(inner); boomMeshes.push([outer, inner]);
    }
    const [o, i] = boomMeshes[bi++];
    const g = easeOut(tau / .28);
    o.visible = i.visible = true;
    o.position.copy(b.pos); i.position.copy(b.pos);
    o.scale.setScalar(b.s * (.3 + 1.5 * g + tau * .6)); o.scale.y *= .75;
    i.scale.setScalar(b.s * (.2 + .7 * g) * (1 - tau / .9));
    o.material.color.set(b.color); o.material.opacity = Math.pow(1 - tau / .9, 2) * .45;
    i.material.opacity = Math.pow(1 - tau / .5, 2) * (tau < .5 ? .7 : 0);
  }
  for (; bi < boomMeshes.length; bi++) boomMeshes[bi][0].visible = boomMeshes[bi][1].visible = false;
  // izler (decal)
  let di = 0;
  for (const d of FX.decals) {
    if (t < d.t0) continue;
    while (decalMeshes.length <= di) {
      const m = new THREE.Mesh(geo('dec', () => new THREE.PlaneGeometry(1, 1)), new THREE.MeshStandardMaterial({ map: TEX.splat, transparent: true, depthWrite: false, roughness: .3, polygonOffset: true, polygonOffsetFactor: -2 }));
      m.rotation.x = -PI / 2; m.receiveShadow = true; scene.add(m); decalMeshes.push(m);
    }
    const m = decalMeshes[di++]; m.visible = true;
    m.position.set(d.pos.x, 0.015 + di * 0.0005, d.pos.z); m.rotation.z = d.rot;
    m.scale.setScalar(d.r * 2 * easeOut((t - d.t0) / .3));
    m.material.color.set(d.color);
    if (m.material.map !== d.map) { m.material.map = d.map; m.material.needsUpdate = true; }
  }
  for (; di < decalMeshes.length; di++) decalMeshes[di].visible = false;
  // ışık parlamaları
  for (const f of FX.flashes) { const tau = t - f.t0; if (tau < 0 || tau > f.dur) continue; light(f.pos, f.color, f.int * Math.pow(1 - tau / f.dur, 2), f.dist); }
  // parçacık patlamaları
  for (const b of FX.bursts) {
    const tau = t - b.t0; if (tau < 0 || tau > b.life * 1.2) continue;
    const R = rng(b.seed);
    const S = b.add ? PADD : PNRM;
    for (let i = 0; i < b.n; i++) {
      const r1 = R(), r2 = R(), r3 = R(), r4 = R(), r5 = R();
      let dx, dy, dz;
      const th = r1 * PI * 2, ph = Math.acos(2 * r2 - 1);
      dx = Math.sin(ph) * Math.cos(th); dy = Math.abs(Math.cos(ph)) * .9 + .1; dz = Math.sin(ph) * Math.sin(th);
      if (b.dir) { dx = b.dir.x + dx * b.spread; dy = b.dir.y + dy * b.spread * .7 + .25; dz = b.dir.z + dz * b.spread; }
      const v = b.spd * (.25 + .75 * r3);
      const disp = (1 - Math.exp(-b.drag * tau)) / b.drag;
      let x = b.pos.x + dx * v * disp, y = b.pos.y + dy * v * disp - .5 * b.grav * tau * tau, z = b.pos.z + dz * v * disp;
      if (y < b.floor) y = b.floor;
      const life = b.life * (.45 + .55 * r4);
      const a = (1 - tau / life) * b.alpha; if (a <= 0) continue;
      const s = b.size * (.5 + r5) * (1 + tau * b.grow);
      const k = .75 + .5 * r5;
      pAdd(S, x, y, z, b.color[0] * k, b.color[1] * k, b.color[2] * k, Math.min(1, a), s);
    }
  }
  // mermiler / atılan nesneler
  for (const p of FX.projs) {
    const vis = t >= p.t0 && t <= p.t1;
    p.obj.visible = vis; if (!vis) continue;
    const pos = projPos(p, t);
    p.obj.position.copy(pos);
    p.obj.rotation.set((t - p.t0) * p.spin, (t - p.t0) * p.spin * .4, 0);
    if (p.trail) for (let k = 0; k < 10; k++) { const q = projPos(p, Math.max(p.t0, t - k * 0.02)); pAdd(p.trail.add ? PADD : PNRM, q.x, q.y, q.z, ...p.trail.c, (1 - k / 10) * p.trail.a, p.trail.s * (1 + k * .15)); }
    if (p.light) light(pos, p.light, 30);
  }
  // izli mermiler
  for (const tr of FX.tracers) {
    const tau = t - tr.t0; if (tau < 0 || tau > .09) continue;
    const a = 1 - tau / .09;
    for (let k = 0; k < 24; k++) { const u = clamp(tau / .06 + k / 60 - .2); const p = tr.from.clone().lerp(tr.to, u); pAdd(PADD, p.x, p.y, p.z, ...tr.color, a * (1 - k / 24), .05); }
  }
  // elektrik arkları
  for (const ar of FX.arcs) {
    if (t < ar.t0 || t > ar.t1) continue;
    const a = ar.a(t), b = ar.b(t);
    const R = rng(ar.seed + Math.floor(t * 30) * 7);
    for (let strand = 0; strand < 2; strand++) {
      let prev = a.clone();
      const n = 9;
      for (let i = 1; i <= n; i++) {
        const u = i / n;
        const p = a.clone().lerp(b, u);
        if (i < n) p.add(V((R() - .5) * .5, (R() - .5) * .5, (R() - .5) * .5));
        for (let k = 0; k < 8; k++) { const q = prev.clone().lerp(p, k / 8); pAdd(PADD, q.x, q.y, q.z, ar.color[0], ar.color[1], ar.color[2], .9, .05 + strand * .03); if (k % 2 === 0) pAdd(PADD, q.x, q.y, q.z, .25, .35, 1, .18, .4); }
        prev = p;
      }
    }
    const mid = a.clone().lerp(b, .5);
    light(mid, 0x8ab8ff, 45 + 35 * hash(Math.floor(t * 30)), 12);
  }
  // asit havuzları
  for (const p of FX.pools) {
    const tau = t - p.t0; p.m.visible = tau >= 0; if (tau < 0) continue;
    const r = p.r * easeOut(tau / .35);
    p.m.scale.set(r, 1, r);
    const R = rng(p.t0 * 1000 | 0);
    for (let i = 0; i < 40; i++) {
      const ph = (tau * (.6 + R()) + R()) % 1, a = R() * PI * 2, d = Math.sqrt(R()) * r;
      pAdd(PADD, p.pos.x + Math.cos(a) * d, .05 + ph * 1.2, p.pos.z + Math.sin(a) * d, .35, 1, .25, (1 - ph) * .6, .08 + ph * .1);
      if (i % 3 === 0) pAdd(PNRM, p.pos.x + Math.cos(a) * d, .2 + ph * 2.2, p.pos.z + Math.sin(a) * d, .15, .3, .1, (1 - ph) * .3, .6 + ph * 1.2);
    }
    light(V(p.pos.x, .8, p.pos.z), 0x50ff40, 60 * Math.min(1, tau * 4), 10);
  }
}
function shakeAt(t) {
  let a = 0; for (const s of FX.shakes) { const tau = t - s.t0; if (tau >= 0 && tau < s.dur) a += s.amp * Math.pow(1 - tau / s.dur, 2); }
  return a;
}
// sürekli: yangınlar ve közler (küresel zaman)
function ambientFx(T, focus, emberCount = 160) {
  for (const f of FIRES) {
    if (f.t0 !== undefined && T < f.t0) continue;
    if (f.pos.distanceTo(camera.position) > 70) continue;
    for (let i = 0; i < 46; i++) {
      const ph = (T * (1.1 + hash(i) * .8) + hash(i + 7)) % 1;
      const ox = (hash(i + 13) - .5) * .9 * f.s * (1 - ph * .6), oz = (hash(i + 29) - .5) * .9 * f.s * (1 - ph * .6);
      const y = ph * 2.2 * f.s;
      const c = ph < .3 ? [1, .75, .3] : ph < .7 ? [1, .35, .08] : [.6, .1, .03];
      pAdd(PADD, f.pos.x + ox + Math.sin(T * 3 + i) * .1 * ph, f.pos.y + y, f.pos.z + oz, c[0], c[1], c[2], (1 - ph) * .9, (.55 - ph * .25) * f.s);
    }
    for (let i = 0; i < 10; i++) {
      const ph = (T * .25 + hash(i + 50)) % 1;
      pAdd(PNRM, f.pos.x + (hash(i + 3) - .5) + ph * 1.5, f.pos.y + 1.5 + ph * 6 * f.s, f.pos.z + (hash(i + 9) - .5), .06, .05, .05, (1 - ph) * .45 * Math.min(1, ph * 5), (1.2 + ph * 3) * f.s);
    }
    light(f.pos.clone().add(V(0, .8, 0)), 0xff7a30, (60 + 25 * Math.sin(T * 17 + f.pos.x) + 15 * Math.sin(T * 29)) * f.s, 18);
  }
  for (let i = 0; i < emberCount; i++) {
    const sp = .5 + hash(i * 3) * .8;
    const y = ((T * sp + hash(i) * 9) % 9);
    const x = focus.x + (hash(i + 1) - .5) * 30 + Math.sin(T * .7 + i) * .6;
    const z = focus.z + (hash(i + 2) - .5) * 30 + Math.cos(T * .5 + i) * .6;
    pAdd(PADD, x, y, z, 1, .45, .12, (1 - y / 9) * .9, .035 + hash(i + 5) * .04);
  }
}

// ------------------------------------------------------------------ insan / zombi modeli
function makeHuman(o) {
  const b = o.bulk || 1;
  const sk = M(o.skin, { r: .7 }), sh = M(o.shirtMat || o.shirt, { r: .85 }), pa = M(o.pants, { r: .9 }), so = M(o.shoes || 0x17130f, { r: .7 });
  const g = new THREE.Group(); const root = new THREE.Group(); g.add(root);
  const hips = new THREE.Group(); hips.position.y = 0.92; root.add(hips);
  mk(gCap(0.17, 0.12), pa, 0, 0.02, 0, hips).scale.set(1.35 * b, 1, 0.85 * b);
  const torso = new THREE.Group(); torso.position.y = 0.08; hips.add(torso);
  const chest = mk(gCap(0.2, 0.3), sh, 0, 0.3, 0, torso); chest.scale.set(1.3 * b, 1, 0.82 * b);
  mk(gCyl(0.065, 0.075, 0.14, 8), sk, 0, 0.62, 0, torso);
  const head = new THREE.Group(); head.position.y = 0.66; torso.add(head);
  const skull = mk(gSph(0.17, 16, 12), sk, 0, 0.15, 0, head); skull.scale.set(0.95, 1.1, 1.0);
  mk(gSph(0.05, 6, 5), sk, 0, 0.12, 0.17, head).scale.set(.8, 1, .8); // burun
  const eyeM = o.eyeGlow ? M(o.eyeGlow, { e: o.eyeGlow, ei: 4 }) : M(0x111111, { r: .3 });
  mk(gSph(0.026, 6, 5), eyeM, -0.065, 0.18, 0.148, head, false); mk(gSph(0.026, 6, 5), eyeM, 0.065, 0.18, 0.148, head, false);
  if (o.hair) { const hh = mk(gHemi(0.18), o.hair, 0, 0.17, -0.012, head); hh.scale.set(1.02, 1.05, 1.06); hh.rotation.x = -0.35; }
  function arm(side) {
    const a = new THREE.Group(); a.position.set(side * 0.3 * b, 0.5, 0); torso.add(a);
    mk(gCap(0.072 * b, 0.2), o.sleeve === false ? sk : sh, 0, -0.15, 0, a);
    const fore = new THREE.Group(); fore.position.y = -0.34; a.add(fore);
    mk(gCap(0.062 * b, 0.2), o.longSleeve ? sh : sk, 0, -0.14, 0, fore);
    const hand = new THREE.Group(); hand.position.y = -0.33; fore.add(hand);
    mk(gSph(0.075, 8, 6), o.gloves ? M(o.gloves, { r: .6 }) : sk, 0, 0, 0, hand);
    return { a, fore, hand };
  }
  const R = arm(-1), L = arm(1);
  function leg(side) {
    const l = new THREE.Group(); l.position.set(side * 0.12 * b, -0.02, 0); hips.add(l);
    mk(gCap(0.085 * b, 0.26), pa, 0, -0.2, 0, l);
    const shin = new THREE.Group(); shin.position.y = -0.44; l.add(shin);
    mk(gCap(0.07 * b, 0.26), o.shorts ? sk : pa, 0, -0.19, 0, shin);
    mk(gBox(0.13, 0.09, 0.27), so, 0, -0.42, 0.05, shin);
    return { l, shin };
  }
  const LL = leg(1), LR = leg(-1);
  return { g, root, hips, torso, chest, head, armL: L.a, foreL: L.fore, handL: L.hand, armR: R.a, foreR: R.fore, handR: R.hand, legL: LL.l, shinL: LL.shin, legR: LR.l, shinR: LR.shin, o };
}
function resetPose(h) {
  for (const k of ['root', 'hips', 'torso', 'head', 'armL', 'foreL', 'armR', 'foreR', 'legL', 'shinL', 'legR', 'shinR']) h[k].rotation.set(0, 0, 0);
  h.root.position.set(0, 0, 0);
}
function walk(h, ph, amp = 1, arms = true) {
  const s = Math.sin(ph);
  h.legL.rotation.x = -s * .55 * amp; h.legR.rotation.x = s * .55 * amp;
  h.shinL.rotation.x = (.15 + .6 * Math.max(0, Math.sin(ph + 1.7))) * amp;
  h.shinR.rotation.x = (.15 + .6 * Math.max(0, Math.sin(ph + 1.7 + PI))) * amp;
  h.root.position.y = -Math.abs(Math.cos(ph)) * .05 * amp;
  if (arms) { h.armL.rotation.x = s * .45 * amp; h.armR.rotation.x = -s * .45 * amp; h.foreL.rotation.x = h.foreR.rotation.x = -.3 * amp; }
}
function stance(h, t, k = 1) { // savaş duruşu
  h.legL.rotation.x = -.25 * k; h.legR.rotation.x = .3 * k; h.shinL.rotation.x = .35 * k; h.shinR.rotation.x = .3 * k;
  h.legL.rotation.z = .08 * k; h.legR.rotation.z = -.08 * k;
  h.root.position.y = -.06 * k + Math.sin(t * 4) * .012;
  h.torso.rotation.x = .08 * k + Math.sin(t * 4) * .02;
}

const ZSKIN = [0x8fa274, 0x9caa80, 0x7f9070, 0xa8ad84, 0x8a8c70];
const ZSHIRT = [0x55656e, 0x7a4e44, 0x6a6a52, 0x4a5466, 0x8a765e, 0x5e4448, 0x787e82];
function makeZombie(type = 'walker', seed = 1, lod = false) {
  const R = rng(seed + 100);
  const o = { skin: ZSKIN[(R() * 5) | 0], shirt: ZSHIRT[(R() * 7) | 0], pants: [0x2a2c30, 0x3a3428, 0x242a36][(R() * 3) | 0], eyeGlow: R() < .7 ? 0xffb020 : 0xff3020, bulk: 1 };
  if (R() < .6) o.hair = [0x1a1410, 0x3a2a1a, 0x555048][(R() * 3) | 0];
  if (type === 'fat') o.bulk = 1.55;
  if (type === 'runner') o.bulk = .88;
  const h = makeHuman(o);
  h.type = type;
  if (!lod) {
    for (let i = 0; i < 3; i++) { const w = mk(gSph(.06, 6, 5), M(0x4a0606, { r: .4 }), (R() - .5) * .35, .15 + R() * .35, .15, h.torso, false); w.scale.set(1, 1, .4); }
    mk(gBox(.09, .03, .02), M(0x200404), 0, .06, .16, h.head, false); // ağız
  }
  if (type === 'armored') {
    mk(gHemi(.2), M(0x5a5e62, { m: .7, r: .4 }), 0, .18, 0, h.head).scale.set(1.05, .9, 1.1);
    mk(gBox(.5, .5, .4), M(0x4a4e52, { m: .7, r: .45 }), 0, .3, 0, h.torso);
  }
  if (type === 'fat') { mk(gSph(.34, 12, 9), M(o.skin, { r: .6 }), 0, .18, .12, h.torso).scale.set(1.1, 1, 1); }
  if (type === 'spitter') for (let i = 0; i < 5; i++) mk(gSph(.06 + R() * .05, 8, 6), M(0x9aff30, { e: 0x60ff20, ei: 1.4 }), (R() - .5) * .4, .2 + R() * .4, -.15, h.torso, false);
  const s = type === 'fat' ? 1.08 : type === 'runner' ? .95 : .94 + R() * .12;
  h.g.scale.setScalar(s);
  h.zph = R() * 10;
  return h;
}
function zombiePose(h, t, moving = 1) {
  const ph = t * (h.type === 'runner' ? 9 : 4.5) + h.zph;
  walk(h, ph, .75 * moving, false);
  h.torso.rotation.x = .25 + Math.sin(ph * .5) * .05;
  h.torso.rotation.z = Math.sin(ph * .5 + 1) * .08;
  h.head.rotation.z = .25 * Math.sin(h.zph) + Math.sin(ph * .7) * .08;
  h.head.rotation.x = -.15;
  h.armL.rotation.x = -1.3 + Math.sin(ph) * .15; h.armR.rotation.x = -1.2 - Math.sin(ph) * .15;
  h.armL.rotation.z = -.1; h.armR.rotation.z = .1;
  h.foreL.rotation.x = -.15; h.foreR.rotation.x = -.25;
}

// ------------------------------------------------------------------ karakterler ve silahlar
const CH = {
  butcher: { name: 'BUTCHER', tr: 'KASAP', weapon: 'CLEAVER', skin: 0xd9a07c, shirt: 0xcfc6b4, pants: 0x2e2b2a, wpn: 'cleaver' },
  engineer: { name: 'ENGINEER', weapon: 'WRENCH', skin: 0xc4906a, shirt: 0x2f5c8a, pants: 0x2f5c8a, longSleeve: true, gloves: 0x3a3028, wpn: 'wrench', hair: 0x2a1a10 },
  veteran: { name: 'VETERAN', weapon: 'GRENADE LAUNCHER', skin: 0xc89878, shirtMat: 'camo', shirt: 0x4d5a36, pants: 0x3e4a2e, longSleeve: true, gloves: 0x2a2a22, wpn: 'launcher' },
  courier: { name: 'COURIER', weapon: 'BASEBALL BAT', skin: 0xa8704c, shirt: 0xb83224, pants: 0x2a2d35, longSleeve: true, wpn: 'bat' },
  medic: { name: 'FIELD MEDIC', weapon: 'SYRINGE', skin: 0xe2b494, shirt: 0x3a8a7a, pants: 0x3a8a7a, wpn: 'syringe', hair: 0x6a4020 },
  police: { name: 'POLICE OFFICER', weapon: 'TASER', skin: 0xb98262, shirt: 0x22305a, pants: 0x18203a, wpn: 'taser', hair: 0x1a1410 },
  chemist: { name: 'CHEMIST', weapon: 'ACID', skin: 0xe0b090, shirt: 0xe8ecea, pants: 0x30343a, longSleeve: true, gloves: 0x2a8a3a, wpn: 'flask', hair: 0x3a3a3a },
  cultist: { name: 'CULTIST', weapon: 'RITUAL DAGGER', skin: 0xb8a898, shirt: 0x2a1a2e, pants: 0x2a1a2e, longSleeve: true, wpn: 'dagger', eyeGlow: 0xff2a1a },
  farmer: { name: 'FARMER', weapon: 'PITCHFORK', skin: 0xd09a70, shirtMat: 'plaid', shirt: 0xa04030, pants: 0x3a5a8a, wpn: 'pitchfork' },
  skater: { name: 'SKATER', weapon: 'SKATEBOARD', skin: 0xe0b896, shirt: 0x6a3aa0, pants: 0x3a4a6a, longSleeve: true, wpn: 'skateboard' },
  miner: { name: 'MINER', tr: 'MADENCİ', weapon: 'DYNAMITE', skin: 0xc98d68, shirt: 0x3f5266, pants: 0x2a3038, gloves: 0x5a4a3a, wpn: 'dynamite' },
  hunter: { name: 'HUNTER', tr: 'AVCI', weapon: 'SHOTGUN', skin: 0xd4a582, shirtMat: 'plaid', shirt: 0x8a2a22, pants: 0x6a5d44, longSleeve: true, wpn: 'shotgun' },
  boxer: { name: 'BOXER', tr: 'BOKSÖR', weapon: 'BRASS KNUCKLES', skin: 0x8d5a3c, shirt: 0xb81c1c, pants: 0xe8e2d6, sleeve: false, shorts: true, gloves: 0xe8e0d0, wpn: 'knuckles' },
};
function texMat(name) { return new THREE.MeshStandardMaterial({ map: TEX[name], roughness: .9 }); }
function weapon(kind) {
  const g = new THREE.Group();
  const metal = M(0xb8bcc2, { m: .85, r: .3 }), dark = M(0x1d1f22, { m: .6, r: .45 }), wood = M(0x6b4226, { r: .7 });
  switch (kind) {
    case 'cleaver':
      mk(gCyl(.026, .03, .16, 8), wood, 0, -.06, 0, g);
      mk(gBox(.022, .28, .18), metal, 0, -.28, .07, g);
      mk(gBox(.024, .1, .181), M(0x6a0808, { r: .35 }), 0, -.36, .07, g);
      break;
    case 'dynamite':
      for (let i = 0; i < 3; i++) mk(gCyl(.032, .032, .24, 8), M(0xb3201a, { r: .6 }), (i - 1) * .065, -.05, 0, g);
      mk(gBox(.21, .04, .07), M(0x111111), 0, -.05, 0, g);
      mk(gCyl(.006, .006, .1, 4), M(0x2a2a2a), 0, .12, 0, g);
      g.userData.tip = V(0, .17, 0);
      break;
    case 'shotgun':
      mk(gCyl(.024, .024, .82, 8), dark, 0, -.44, .035, g);
      mk(gCyl(.024, .024, .7, 8), dark, 0, -.38, -.015, g);
      mk(gCyl(.038, .038, .2, 8), wood, 0, -.3, -.02, g);
      mk(gBox(.05, .22, .08), dark, 0, -.02, .0, g);
      { const s = mk(gBox(.05, .34, .1), wood, 0, .24, -.04, g); s.rotation.x = .18; }
      g.userData.muzzle = V(0, -.86, .03);
      break;
    case 'knuckles':
      for (let i = 0; i < 4; i++) { const r = mk(gTor(.026, .011), M(0xe0b040, { m: .95, r: .25 }), (i - 1.5) * .045, -.03, .06, g); }
      mk(gBox(.18, .025, .02), M(0xe0b040, { m: .95, r: .25 }), 0, -.0, .04, g);
      break;
    case 'launcher':
      mk(gCyl(.06, .06, .52, 12), dark, 0, -.38, .02, g);
      { const d = mk(gCyl(.12, .12, .15, 12), M(0x3d4432, { m: .5, r: .5 }), 0, -.08, 0, g); d.rotation.z = PI / 2; }
      { const s = mk(gBox(.05, .32, .09), dark, 0, .2, -.04, g); s.rotation.x = .15; }
      mk(gBox(.04, .06, .14), dark, 0, -.25, .1, g);
      g.userData.muzzle = V(0, -.66, .02);
      break;
    case 'flask':
      mk(gSph(.08, 12, 10), M(0x50ff50, { e: 0x30ff30, ei: 1.4, tr: true, op: .9, r: .1 }), 0, -.09, 0, g);
      mk(gCyl(.022, .028, .09, 8), M(0xb8d8c8, { r: .1, m: .2 }), 0, .0, 0, g);
      break;
    case 'taser':
      mk(gBox(.055, .17, .075), M(0xe6c21a, { r: .45 }), 0, -.09, .03, g);
      mk(gBox(.045, .05, .12), dark, 0, .0, -.02, g);
      mk(gBox(.05, .03, .06), dark, 0, -.18, .03, g);
      g.userData.muzzle = V(0, -.2, .03);
      break;
    case 'wrench':
      mk(gBox(.05, .45, .025), metal, 0, -.2, 0, g); mk(gBox(.13, .07, .03), metal, 0, -.43, 0, g);
      break;
    case 'bat':
      mk(gCyl(.05, .022, .8, 10), wood, 0, -.32, 0, g);
      for (let i = 0; i < 4; i++) { const n = mk(gCyl(.006, .006, .14, 4), metal, 0, -.55 - i * .04, 0, g); n.rotation.z = PI / 2 + i; }
      break;
    case 'syringe':
      mk(gCyl(.03, .03, .2, 8), M(0xbfeaff, { tr: true, op: .75, r: .1 }), 0, -.1, 0, g);
      mk(gCyl(.024, .024, .15, 8), M(0x4dd0ff, { e: 0x2090ff, ei: .8 }), 0, -.1, 0, g);
      mk(gCyl(.004, .004, .12, 4), metal, 0, -.26, 0, g);
      break;
    case 'dagger':
      mk(gCyl(.022, .022, .12, 6), M(0x2a1a10), 0, -.04, 0, g);
      { const b = mk(gBox(.012, .3, .05), M(0xc8c0b0, { m: .9, r: .25 }), 0, -.25, 0, g); }
      break;
    case 'pitchfork':
      mk(gCyl(.022, .022, 1.7, 6), wood, 0, -.4, 0, g);
      mk(gBox(.24, .03, .03), metal, 0, -1.24, 0, g);
      for (let i = 0; i < 3; i++) mk(gCyl(.01, .006, .32, 4), metal, (i - 1) * .1, -1.4, 0, g);
      break;
    case 'skateboard':
      mk(gBox(.22, .82, .025), M(0xe8402a, { r: .6 }), 0, -.38, .05, g);
      for (const [x, y] of [[-.08, -.12], [.08, -.12], [-.08, -.64], [.08, -.64]]) { const w = mk(gCyl(.03, .03, .03, 8), M(0xf0e8d0), x, y, .09, g); w.rotation.z = PI / 2; }
      break;
  }
  return g;
}
function buildChar(id) {
  const c = CH[id];
  const o = Object.assign({}, c);
  if (c.shirtMat) o.shirtMat = texMat(c.shirtMat);
  const h = makeHuman(o);
  h.id = id;
  const t = h.torso, hd = h.head, hp = h.hips;
  switch (id) {
    case 'butcher':
      mk(gBox(.46, .6, .04), 0xe4ddcc, 0, .3, .17, t); mk(gBox(.44, .42, .04), 0xe4ddcc, 0, -.15, .17, hp);
      for (let i = 0; i < 6; i++) mk(gSph(.035 + hash(i) * .03, 6, 5), M(0x7a0a08, { r: .4 }), (hash(i + 3) - .5) * .35, -.2 + hash(i + 9) * .7, .19, i < 3 ? t : hp, false).scale.z = .3;
      mk(gBox(.13, .03, .03), 0x3a2418, 0, .09, .165, hd);
      break;
    case 'miner':
      mk(gCap(.21, .28), 0xe0702a, 0, .32, 0, t).scale.set(1.38, 1, .9);
      mk(gBox(.56, .04, .34), M(0xdedede, { e: 0x777777 }), 0, .2, 0, t, false);
      mk(gHemi(.2), M(0xe8c020, { r: .4 }), 0, .2, 0, hd);
      mk(gCyl(.25, .25, .02, 16), M(0xe8c020, { r: .4 }), 0, .2, 0, hd);
      { const l = mk(gCyl(.045, .05, .06, 10), M(0xfff4c0, { e: 0xfff0b0, ei: 3 }), 0, .3, .19, hd, false); l.rotation.x = PI / 2; }
      for (let i = 0; i < 4; i++) mk(gSph(.03, 5, 4), M(0x1a1612), (hash(i) - .5) * .2, .1 + hash(i + 2) * .1, .15, hd, false);
      break;
    case 'hunter':
      mk(gCap(.21, .26), 0xd8641e, 0, .32, 0, t).scale.set(1.38, 1, .9);
      mk(gHemi(.185), M(0xd8641e, { r: .7 }), 0, .19, 0, hd);
      mk(gBox(.2, .025, .14), M(0xd8641e), 0, .2, .2, hd);
      mk(gSph(.12, 10, 8), 0x5a3a20, 0, .05, .08, hd).scale.set(1.1, .9, .9);
      mk(gBox(.04, .5, .03), 0x3a2818, .0, .3, .19, t).rotation.z = .6;
      break;
    case 'boxer':
      mk(gCyl(.18, .18, .04, 14), 0xf0f0f0, 0, .24, 0, hd);
      mk(gHemi(.175), 0x140e0a, 0, .17, -.01, hd).scale.set(1, .7, 1);
      mk(gCyl(.2, .2, .08, 14), 0xf0d020, 0, .08, 0, hp);
      break;
    case 'veteran':
      mk(gCap(.21, .26), 0x2e3324, 0, .32, 0, t).scale.set(1.38, 1, .9);
      mk(gHemi(.22), M(0x3c4630, { r: .7 }), 0, .17, 0, hd).scale.set(1, .85, 1.05);
      mk(gCyl(.235, .235, .03, 16), M(0x3c4630), 0, .18, 0, hd);
      mk(gSph(.12, 10, 8), 0x8a8680, 0, .05, .08, hd).scale.set(1.1, .9, .9);
      for (let i = 0; i < 3; i++) mk(gBox(.07, .1, .06), 0x2a2e20, -.15 + i * .15, .22, .2, t);
      break;
    case 'chemist':
      mk(gCap(.215, .3), 0xf0f2f0, 0, .3, 0, t).scale.set(1.38, 1, .9);
      mk(gCyl(.27, .33, .62, 12), M(0xf0f2f0, { ds: true }), 0, -.22, 0, hp);
      mk(gSph(.1, 10, 8), 0x1e2224, 0, .09, .14, hd).scale.set(1.15, 1, .8);
      for (const s of [-1, 1]) { const f = mk(gCyl(.05, .05, .07, 10), M(0x3aff3a, { e: 0x30ff30, ei: 1.5 }), s * .1, .05, .2, hd, false); f.rotation.x = PI / 2; f.rotation.z = s * .5; }
      for (const s of [-1, 1]) { const gg = mk(gCyl(.045, .045, .04, 10), M(0x9ad8ff, { m: .4, r: .1, e: 0x205060 }), s * .065, .19, .15, hd, false); gg.rotation.x = PI / 2; }
      break;
    case 'police':
      mk(gCap(.21, .26), 0x15171c, 0, .32, 0, t).scale.set(1.38, 1, .9);
      mk(gBox(.08, .08, .02), M(0xe0b840, { m: .9, r: .3 }), -.12, .42, .2, t, false);
      mk(gCyl(.185, .175, .12, 16), 0x141c34, 0, .27, 0, hd);
      mk(gCyl(.215, .215, .04, 16), 0x141c34, 0, .34, 0, hd);
      mk(gBox(.22, .02, .12), M(0x080808, { r: .2 }), 0, .23, .19, hd);
      mk(gBox(.05, .05, .02), M(0xe0b840, { m: .9, r: .3 }), 0, .3, .19, hd, false);
      break;
    case 'engineer':
      mk(gBox(.4, .4, .04), 0x2f5c8a, 0, .1, .17, t);
      mk(gHemi(.2), M(0xf0f0f0, { r: .4 }), 0, .2, 0, hd); mk(gCyl(.24, .24, .02, 14), M(0xf0f0f0), 0, .2, 0, hd);
      for (const s of [-1, 1]) { const gg = mk(gCyl(.045, .045, .04, 10), M(0xff9a30, { e: 0x803000 }), s * .065, .26, .15, hd, false); gg.rotation.x = PI / 2; }
      break;
    case 'courier':
      mk(gBox(.5, .55, .32), 0xe8a020, 0, .35, -.3, t);
      mk(gHemi(.185), 0x202020, 0, .19, 0, hd); mk(gBox(.2, .025, .14), 0x202020, 0, .2, -.2, hd);
      break;
    case 'medic':
      mk(gBox(.12, .07, .02), 0xf2f2f2, 0, .1, .17, hd);
      mk(gCyl(.08, .08, .07, 10), 0xf2f2f2, -.3, .4, 0, t);
      mk(gBox(.05, .05, .02), M(0xd01818, { e: 0x600000 }), -.3, .4, .08, t, false);
      break;
    case 'cultist':
      mk(gCyl(.25, .44, .9, 14), M(0x2a1a2e, { ds: true }), 0, -.45, 0, hp);
      { const hood = mk(gSph(.235, 14, 10), 0x22142a, 0, .17, -.04, hd); hood.scale.set(1, 1.08, 1.02); }
      mk(gBox(.22, .25, .05), M(0x050305), 0, .16, .15, hd, false);
      break;
    case 'farmer':
      mk(gBox(.4, .36, .04), 0x3a5a8a, 0, .15, .17, t);
      mk(gCyl(.4, .4, .02, 18), M(0xd8b860, { r: .9 }), 0, .27, 0, hd); mk(gCyl(.15, .18, .15, 14), M(0xd8b860), 0, .35, 0, hd);
      mk(gSph(.12, 10, 8), 0x9a6a40, 0, .05, .08, hd).scale.set(1.1, .8, .9);
      break;
    case 'skater':
      { const b = mk(gHemi(.19), 0x20a080, 0, .17, 0, hd); b.scale.set(1.02, 1.2, 1.04); }
      mk(gSph(.25, 10, 8), 0x6a3aa0, 0, .5, -.14, t).scale.set(1, .6, .6);
      break;
  }
  h.wpn = weapon(c.wpn);
  h.handR.add(h.wpn);
  if (c.wpn === 'knuckles') h.handL.add(weapon('knuckles'));
  if (c.wpn === 'dynamite') { const d2 = weapon('dynamite'); d2.scale.setScalar(.8); d2.position.set(.1, .1, .23); d2.rotation.x = .3; h.hips.add(d2); }
  h.g.scale.setScalar(.95);
  return h;
}
function heroIdle(h, t, k = 1) {
  resetPose(h); stance(h, t, .6 * k);
  const id = h.id;
  const br = Math.sin(t * 2.2) * .03;
  h.armL.rotation.set(.1 + br, 0, .12); h.armR.rotation.set(.1 - br, 0, -.12);
  h.foreL.rotation.x = -.35; h.foreR.rotation.x = -.35;
  if (['shotgun', 'launcher'].includes(CH[id].wpn)) { h.armR.rotation.set(-.55, 0, .2); h.foreR.rotation.x = -.9; h.armL.rotation.set(-.85, 0, -.45); h.foreL.rotation.x = -.6; }
  if (CH[id].wpn === 'knuckles') { h.armR.rotation.set(-.75, 0, .2); h.foreR.rotation.x = -1.8; h.armL.rotation.set(-.85, 0, -.2); h.foreL.rotation.x = -1.9; }
  if (CH[id].wpn === 'pitchfork') { h.armR.rotation.set(-.3, 0, 0); h.foreR.rotation.x = -.6; }
}

// ------------------------------------------------------------------ sahne çerçevesi
function addToStage(h, x, z, ry) { h.g.position.set(x, 0, z); h.g.rotation.y = ry; stage.add(h.g); return h; }
function faceY(dx, dz) { return Math.atan2(dx, dz); } // +z'ye bakan modelin (dx,dz) yönüne dönmesi için
function clearStage() { stage.clear(); }

// zombi: düz çizgide hedefe yürür, ölüm anında düşer/uçar/erir
function zState(z, t) {
  const tm = z.death ? Math.min(t, z.death.t) : t;
  const dir = z.goal.clone().sub(z.start); const dist = dir.length(); dir.normalize();
  const trav = Math.max(0, Math.min(z.speed * Math.max(0, tm - (z.delay || 0)), dist - (z.stop ?? 1.1)));
  return { pos: z.start.clone().addScaledVector(dir, trav), dir, trav };
}
function zAt(z, t, y = 1.2) { const s = zState(z, t); return s.pos.add(V(0, y, 0)); }
function updZombie(z, t) {
  const h = z.h; const s = zState(z, t);
  resetPose(h);
  const moving = z.death && t > z.death.t ? 0 : (s.trav < s.dir.length() * 0 + (z.start.distanceTo(z.goal) - (z.stop ?? 1.1)) - .01 ? 1 : .2);
  zombiePose(h, t, moving);
  if (moving < 1 && !(z.death && t > z.death.t)) { // vardı: saldırı pozu
    h.armL.rotation.x = -1.6 + Math.sin(t * 6 + h.zph) * .35; h.armR.rotation.x = -1.5 - Math.sin(t * 6 + h.zph) * .35;
  }
  h.g.position.copy(s.pos);
  h.g.rotation.set(0, faceY(s.dir.x, s.dir.z), 0);
  if (z.death && t > z.death.t) {
    const d = z.death, td = t - d.t;
    const away = d.dir ? d.dir.clone() : s.dir.clone().negate();
    away.y = 0; away.normalize();
    if (d.kind === 'fly' || d.kind === 'launch') {
      const k = 1 - Math.exp(-3.5 * td);
      const vy = d.up ?? 2.5;
      const air = Math.max(0, vy * td - 4.9 * td * td);
      h.g.position.addScaledVector(away, d.power * k / 3.5 * 3);
      h.g.position.y = air;
      h.g.rotation.y = faceY(-away.x, -away.z);
      h.root.rotation.x = -Math.min(PI / 2, td * (d.kind === 'launch' ? 7 : 5));
      if (d.kind === 'launch') h.root.rotation.x = -td * 9;
      if (air <= 0 && td > .1) h.root.rotation.x = -PI / 2;
      h.root.position.y = air <= 0 && td > .1 ? .18 : 0;
      h.armL.rotation.x = -2.6 + Math.sin(td * 20) * .5; h.armR.rotation.x = -2.4; h.legL.rotation.x = -.6; h.legR.rotation.x = .2;
    } else if (d.kind === 'fall') {
      h.root.rotation.x = -easeIn(td / .5) * PI / 2; h.root.position.y = .18 * smooth(.4, .5, td);
      h.armL.rotation.x = -2.2; h.armR.rotation.x = -.5;
    } else if (d.kind === 'fallfwd') {
      h.root.rotation.x = easeIn(td / .55) * PI / 2; h.root.position.y = .18 * smooth(.45, .55, td);
    } else if (d.kind === 'melt') {
      const k = smooth(0, 1.3, td);
      h.g.position.y = -k * 1.6;
      h.root.rotation.x = .3 * k; h.torso.rotation.x = .4 + .4 * k;
      h.armL.rotation.x = -2.8 + Math.sin(td * 12) * .4; h.armR.rotation.x = -2.6 + Math.cos(td * 13) * .4;
      h.g.scale.y = h.g.scale.x * (1 - .45 * k);
    } else if (d.kind === 'electro') {
      const j = td < (d.hold ?? .7);
      if (j) {
        const R = rng(Math.floor(t * 30) + z.h.zph * 99);
        h.root.rotation.set((R() - .5) * .3, (R() - .5) * .3, (R() - .5) * .3);
        h.armL.rotation.set(-2.6 + R(), 0, -.8); h.armR.rotation.set(-2.6 + R(), 0, .8); h.head.rotation.x = -.6;
        h.legL.rotation.z = .3; h.legR.rotation.z = -.3;
      } else {
        const td2 = td - (d.hold ?? .7);
        h.root.rotation.x = easeIn(td2 / .45) * PI / 2; h.root.position.y = .18 * smooth(.35, .45, td2);
      }
    }
  }
}
function mkZ(type, seed, x, z, o = {}) {
  const h = makeZombie(type, seed, o.lod);
  stage.add(h.g);
  const zz = Object.assign({ h, start: V(x, 0, z), goal: o.goal || V(0, 0, 0), speed: type === 'runner' ? 2.4 : .9, delay: 0, stop: 1.1, death: null }, o);
  zz.h = h;
  return zz;
}

// ------------------------------------------------------------------ 2B kaplama (yazılar)
function font(size, f = 'Anton') { return `${Math.round(size)}px ${f}`; }
function fitSize(s, size, f, maxW, sp = 0) { ctx.font = font(size, f); ctx.letterSpacing = sp + 'px'; const w = ctx.measureText(s).width; return w > maxW ? size * maxW / w : size; }
function txt(s, x, y, o = {}) {
  ctx.save();
  const f = o.font || 'Anton';
  let size = o.size || 80 * U;
  if (o.maxW) size = fitSize(s, size, f, o.maxW, (o.sp || 0) * size / 100);
  ctx.font = font(size, f);
  ctx.letterSpacing = ((o.sp || 0) * size / 100) + 'px';
  ctx.textAlign = o.align || 'center'; ctx.textBaseline = 'middle';
  ctx.globalAlpha = clamp(o.alpha ?? 1);
  if (o.scale && o.scale !== 1) { ctx.translate(x, y); ctx.scale(o.scale, o.scale); ctx.translate(-x, -y); }
  ctx.shadowColor = o.shadow || 'rgba(0,0,0,0.85)'; ctx.shadowBlur = (o.blur ?? 24) * U; ctx.shadowOffsetY = 4 * U;
  ctx.fillStyle = o.color || '#f4efe6';
  ctx.fillText(s, x, y);
  ctx.restore();
  return size;
}
function slam(lines, lt, t0, t1, o = {}) { // ortalanmış vurgulu başlık
  const p = clamp((lt - t0) / .22);
  if (p <= 0) return;
  const outA = 1 - smooth(t1 - .3, t1, lt);
  const sc = 1 + (1 - easeOut(p)) * .5 + (lt - t0) * .015;
  const size = o.size || (VERT ? 120 : 130) * U;
  const gap = size * 1.05;
  const y0 = (o.y ?? .5) * H - (lines.length - 1) * gap / 2;
  lines.forEach((ln, i) => {
    const s = typeof ln === 'string' ? ln : ln.s;
    const col = typeof ln === 'string' ? (o.color || '#f4efe6') : ln.c;
    txt(s, W / 2, y0 + i * gap, { size: (ln.size || 1) * size, maxW: W * (VERT ? .88 : .8), alpha: p * outA, scale: sc, color: col, sp: o.sp ?? 2, font: o.font });
  });
  if (o.bar !== false) {
    const bw = W * (VERT ? .5 : .28) * easeOut((lt - t0 - .1) / .35);
    ctx.save(); ctx.globalAlpha = outA * p; ctx.fillStyle = '#c4161c';
    ctx.fillRect(W / 2 - bw / 2, y0 + (lines.length - .45) * gap, bw, 7 * U); ctx.restore();
  }
}
function lowerThird(c, idx, lt) {
  const p = easeOut((lt - .15) / .35), outA = 1 - smooth(2.7, 3, lt);
  if (p <= 0) return;
  ctx.save(); ctx.globalAlpha = outA;
  const x0 = VERT ? W * .08 : W * .06, y0 = VERT ? H * .73 : H * .72;
  const sz = (VERT ? 120 : 118) * U;
  ctx.fillStyle = 'rgba(160,14,18,0.92)';
  ctx.beginPath(); const bw = (VERT ? W * .84 : W * .42) * p;
  ctx.moveTo(x0 - 20 * U, y0 + sz * .62); ctx.lineTo(x0 - 20 * U + bw, y0 + sz * .62); ctx.lineTo(x0 - 20 * U + bw - 30 * U, y0 + sz * 1.22); ctx.lineTo(x0 - 20 * U, y0 + sz * 1.22); ctx.fill();
  ctx.restore();
  txt(`SURVIVOR ${String(idx + 1).padStart(2, '0')} / 07`, x0, y0 - sz * .82, { size: 30 * U, font: 'Oswald', align: 'left', color: '#ff5a4a', alpha: p * outA, sp: 18 });
  txt(c.name, x0 + (1 - p) * -60 * U, y0, { size: sz, align: 'left', alpha: p * outA, sp: 3, maxW: W * .84 });
  txt(c.weapon, x0, y0 + sz * .92, { size: 50 * U, font: 'Oswald', align: 'left', alpha: p * outA, sp: 10, color: '#fff' });
}
const grain = [];
for (let k = 0; k < 4; k++) {
  const c = document.createElement('canvas'); c.width = c.height = 256; const g = c.getContext('2d'); const im = g.createImageData(256, 256); const R = rng(k + 77);
  for (let i = 0; i < im.data.length; i += 4) { const v = R() * 255; im.data[i] = im.data[i + 1] = im.data[i + 2] = v; im.data[i + 3] = 255; }
  g.putImageData(im, 0, 0); grain.push(c);
}
function postFx(t, frame) {
  // vinyet
  const gr = ctx.createRadialGradient(W / 2, H / 2, Math.min(W, H) * .35, W / 2, H / 2, Math.hypot(W, H) * .6);
  gr.addColorStop(0, 'rgba(0,0,0,0)'); gr.addColorStop(1, 'rgba(0,0,0,0.62)');
  ctx.fillStyle = gr; ctx.fillRect(0, 0, W, H);
  // film greni
  ctx.save(); ctx.globalAlpha = .045; ctx.globalCompositeOperation = 'overlay';
  const pat = ctx.createPattern(grain[frame % 4], 'repeat');
  ctx.translate((frame * 37) % 256, (frame * 91) % 256);
  ctx.fillStyle = pat; ctx.fillRect(-256, -256, W + 512, H + 512);
  ctx.restore();
}

// ------------------------------------------------------------------ SAHNELER
// Her sahne: enter() -> nesneleri kurar, FX/CUE kaydeder; update(lt) -> kamera + pozlar; overlay(lt)
const SC = {};

// 0) Açılış: şehir bir gecede düştü
SC.intro = () => ({
  enter() {
    this.zs = [];
    for (let i = 0; i < 26; i++) {
      const x = (hash(i) - .5) * 14, z = -24 - hash(i + 40) * 26;
      const zz = mkZ(i % 7 === 0 ? 'fat' : 'walker', i + 1, x, z, { goal: V(x * .6, 0, 10), speed: .75 + hash(i + 3) * .35, stop: 0, lod: true });
      this.zs.push(zz);
    }
    boom(3.25, V(-4.2, 1.2, -19.5), 1.8);
    cue(.2, 'boss_warning', .5); cue(1.9, 'scream', .55); cue(4.6, 'zombie_die_2', .4);
  },
  update(lt) {
    const k = easeInOut(lt / 6);
    const pos = V(lerp(-6, 1.2, k), lerp(26, 1.75, easeInOut(clamp(lt / 5))), lerp(30, 6, k));
    const look = V(lerp(0, 0, k), lerp(14, 2.2, easeInOut(clamp(lt / 5))), lerp(-60, -20, k));
    setCam(pos, look, VERT ? 70 : 60, .85);
    this.zs.forEach(z => updZombie(z, lt + 3));
    setFocus(V(0, 0, -14));
    return { fxT: lt, focus: V(0, 0, -10) };
  },
  overlay(lt) {
    slam(['THE CITY FELL', { s: 'IN ONE NIGHT.', c: '#e0262c' }], lt, .6, 5.8, { size: (VERT ? 128 : 140) * U, y: VERT ? .3 : .42 });
  },
});

// 1) Karakter seçimi (13)
const ROSTER = ['engineer', 'courier', 'medic', 'police', 'chemist', 'cultist', 'butcher', 'farmer', 'skater', 'veteran', 'miner', 'hunter', 'boxer'];
SC.select = () => ({
  enter() {
    this.hs = [];
    mk(gBox(18, .5, 2.6), M(0x2a2a2e, { r: .8, m: .3 }), 0, .25, -1.6, stage);
    mk(gBox(18, .04, .1), M(0xc4161c, { e: 0xc4161c, ei: 2 }), 0, .51, -.32, stage, false);
    const ring = new THREE.Mesh(new THREE.RingGeometry(.55, .72, 40), new THREE.MeshBasicMaterial({ color: 0xff2a20, transparent: true, opacity: .95, toneMapped: false, fog: false, side: THREE.DoubleSide }));
    ring.rotation.x = -PI / 2; stage.add(ring); this.ring = ring;
    ROSTER.forEach((id, i) => {
      const back = i % 2 === 0;
      const col = back ? i / 2 : (i - 1) / 2;
      const x = back ? -6.6 + col * 2.2 : -5.5 + col * 2.2;
      const h = buildChar(id);
      addToStage(h, x, back ? -1.6 : .9, 0);
      h.g.position.y = back ? .5 : 0;
      this.hs.push(h);
    });
    for (let i = 0; i < 10; i++) cue(i * .38, 'pickup', .35);
    cue(4.15, 'level_up', .8); cue(4.15, 'swing_heavy', .7);
  },
  sel(lt) { return lt < 3.8 ? Math.floor(lt / .38) % 13 : 6; },
  update(lt) {
    const s = this.sel(lt);
    this.hs.forEach((h, i) => {
      heroIdle(h, lt + i * .7);
      h.g.rotation.y = Math.sin(lt * .6 + i) * .12;
      if (i === s) {
        h.g.rotation.y = 0;
        const p = lt >= 4.15 ? easeOut((lt - 4.15) / .3) : .4;
        h.armR.rotation.set(-2.6 * p - .2, 0, -.2); h.foreR.rotation.x = -.6 * p; h.torso.rotation.y = .2 * p;
      }
    });
    const sh = this.hs[s];
    this.ring.position.set(sh.g.position.x, sh.g.position.y + .03, sh.g.position.z);
    this.ring.scale.setScalar(1 + Math.sin(lt * 10) * .04 + (lt > 4.15 ? .2 * (1 - easeOut((lt - 4.15) / .4)) : 0));
    light(V(sh.g.position.x, 3, sh.g.position.z + 1.6), 0xff4a3a, lt > 4.15 ? 260 : 120, 10);
    if (VERT) {
      const tx = lerp(-5.5, 5.5, smooth(0, 3.6, lt));
      const fx = lt > 3.8 ? lerp(tx, sh.g.position.x, easeOut((lt - 3.8) / .6)) : tx;
      setCam(V(fx, 2.2, 8.2 - smooth(3.8, 6, lt) * 1.5), V(fx, 1.3, -.2), 52, 1);
    } else {
      const d = 13.6 - easeInOut(lt / 6) * 2.4;
      const fx = lt > 4 ? sh.g.position.x * .35 * easeOut((lt - 4) / 1) : 0;
      setCam(V(fx, 2.6, d), V(fx * .8, 1.3, 0), 62);
    }
    setFocus(V(0, 0, 0));
    return { fxT: lt, focus: V(0, 0, -4), ember: 90 };
  },
  overlay(lt) {
    const a = smooth(0, .3, lt);
    txt('CHOOSE YOUR SURVIVOR', W / 2, H * (VERT ? .13 : .1), { size: (VERT ? 84 : 96) * U, alpha: a, sp: 4, maxW: W * .9 });
    txt('13 SURVIVORS  ·  13 PLAYSTYLES', W / 2, H * (VERT ? .175 : .175), { size: 36 * U, font: 'Oswald', color: '#ff5a4a', alpha: a, sp: 14, maxW: W * .9 });
    // alt kart şeridi
    const s = this.sel(lt);
    const n = 13, cw = Math.min(W * .9 / n, 110 * U), y = H * (VERT ? .86 : .87);
    for (let i = 0; i < n; i++) {
      const x = W / 2 + (i - 6) * cw;
      ctx.save(); ctx.globalAlpha = a;
      ctx.fillStyle = i === s ? '#c4161c' : 'rgba(20,18,20,0.75)';
      ctx.strokeStyle = i === s ? '#ffd0c0' : 'rgba(255,255,255,0.25)'; ctx.lineWidth = 2 * U;
      const ww = cw * .84, hh = cw * 1.05 * (i === s ? 1.15 : 1);
      ctx.fillRect(x - ww / 2, y - hh / 2, ww, hh); ctx.strokeRect(x - ww / 2, y - hh / 2, ww, hh);
      ctx.restore();
      txt(CH[ROSTER[i]].name.split(' ')[0].slice(0, 3), x, y, { size: cw * .3, font: 'Oswald', alpha: a, sp: 2, blur: 0 });
    }
    const nm = CH[ROSTER[s]].name;
    txt(nm, W / 2, y - cw * (VERT ? 1.35 : 1.25), { size: (lt > 4.15 ? 92 : 64) * U, alpha: a, color: lt > 4.15 ? '#fff' : '#e8dcd0', sp: 4 });
    if (lt > 4.15) txt('SELECTED', W / 2, y - cw * (VERT ? 2.05 : 1.95), { size: 30 * U, font: 'Oswald', color: '#ff5a4a', alpha: smooth(4.15, 4.4, lt), sp: 20 });
  },
});

// 2) Karakter vitrinleri: her biri 3 sn
const SHOW = ['butcher', 'miner', 'hunter', 'boxer', 'veteran', 'chemist', 'police'];
function camShow(lt, alt = 0, wide = 1) {
  if (alt) {
    const variants = [
      [V(-2.6, .5, 2.4), V(3, 1.6, -.2), 58], // alçak açı
      [V(4.8, 1.3, 4.4), V(1.2, 1.2, 0), 44], // önden
      [V(-1.8, 2.6, -3.6), V(3.2, .8, .6), 58], // arka çapraz
      [V(1.4, 6.5, 5.5), V(2.4, .3, 0), 60], // tepe
    ];
    const [p, l, f] = variants[(alt - 1) % 4];
    const dl = lt * .25;
    return setCam(p.clone().add(V(dl, 0, -dl * .5)), l, f * wide, .75);
  }
  const k = easeInOut(clamp((lt - .15) / 1.0));
  if (VERT) {
    const p = V(lerp(2.3, -2.3, k), lerp(1.55, 2.1, k), lerp(3.4, 2.8, k));
    const l = V(lerp(.2, 3.6 * wide, k), lerp(1.35, .9, k), lerp(0, -.2, k));
    setCam(p.add(V(lt * .12, 0, 0)), l, lerp(44, 58, k), 1);
  } else {
    const p = V(lerp(2.2, 2.8 + 1.2 * (wide - 1), k), lerp(1.5, 1.7, k), lerp(4.0, 7.4 * wide, k));
    const l = V(lerp(.3, 3.0 * wide, k), lerp(1.3, 1.0, k), 0);
    setCam(p.add(V(lt * .18, 0, 0)), l, lerp(46, 56, k));
  }
}
SC.show = (id, alt = 0) => ({
  enter() {
    const h = this.h = addToStage(buildChar(id), 0, 0, PI / 2);
    this.zs = [];
    const Z = (type, x, z, o = {}) => { const zz = mkZ(type, this.zs.length + 7 + SHOW.indexOf(id) * 20, x, z, o); this.zs.push(zz); return zz; };
    const die = (zz, t, kind, o = {}) => { zz.death = Object.assign({ t, kind }, o); };
    const zp = (zz, t) => zAt(zz, t);
    const X = V(1, 0, 0);
    switch (id) {
      case 'butcher': {
        const a = Z('walker', 2.6, .5), b = Z('runner', 3.6, -1.2, { speed: 1.6 }), c = Z('fat', 4.2, 1.2, { speed: .9 }), d = Z('walker', 4.8, -.4, { speed: 1.2 }), e = Z('walker', 6.2, .9, { speed: 1.4 }), f = Z('armored', 7.5, -1.4, { speed: 1 });
        die(a, .72, 'fly', { power: 2.2, up: 2, dir: V(1, 0, -.6) }); blood(.72, zp(a, .72), V(1, .3, -.6), 1.2); cue(.6, 'swing_heavy'); cue(.72, 'hit_flesh'); cue(.75, 'splat');
        die(b, .76, 'fly', { power: 2.6, up: 2.5, dir: V(1, 0, -.3) }); blood(.76, zp(b, .76), V(1, .3, -.3), 1);
        die(c, 1.55, 'fall'); blood(1.55, zp(c, 1.55, 1.5), V(0, 1, 0), 1.6); shake(1.55, .08, .3); cue(1.42, 'swing_heavy'); cue(1.55, 'hit_flesh'); cue(1.57, 'splat', .9);
        die(d, 2.32, 'fly', { power: 3, up: 3, dir: V(1, 0, .5) }); blood(2.32, zp(d, 2.32), V(.8, .4, .6), 1.2);
        die(e, 2.42, 'fly', { power: 3.4, up: 3.5, dir: V(1, 0, -.5) }); blood(2.42, zp(e, 2.42), V(.8, .4, -.6), 1.2);
        die(f, 2.5, 'fly', { power: 2, up: 2, dir: V(1, 0, -1) }); blood(2.5, zp(f, 2.5), V(1, .4, -1), 1); cue(2.15, 'ulti', .8); cue(2.3, 'swing_heavy'); cue(2.4, 'hit_flesh'); cue(2.5, 'splat');
        this.pose = (t) => {
          heroIdle(h, t);
          const sw = (t0, dur) => clamp((t - t0) / dur);
          h.g.position.x = smooth(.4, .7, t) * .5 + smooth(1.2, 1.5, t) * .8 + smooth(2.0, 2.3, t) * .9;
          if (t > .4 && t < 1.1) { const p = sw(.45, .3); h.armR.rotation.set(lerp(-2.6, -1.0, easeIn(p)), 0, lerp(.9, -.6, p)); h.torso.rotation.y = lerp(.7, -.7, easeIn(p)); h.foreR.rotation.x = -.3; }
          if (t >= 1.1 && t < 1.9) { const p = sw(1.32, .25); h.armR.rotation.set(lerp(-3.1, -.7, easeIn(p)), 0, 0); h.torso.rotation.x = lerp(-.2, .45, easeIn(p)); h.foreR.rotation.x = lerp(-.8, 0, p); }
          if (t >= 1.95) { const p = sw(2.05, .5); h.g.rotation.y = PI / 2 + easeInOut(p) * PI * 2; h.armR.rotation.set(-1.5, 0, -1.3); h.armL.rotation.set(-1.4, 0, 1.2); h.foreR.rotation.x = 0; }
        };
        break;
      }
      case 'miner': {
        const grp = [[5.2, .6], [5.9, -.4], [6.4, .9], [5.6, 1.6], [6.8, -1.1], [7.4, .3]];
        const zs = grp.map(([x, z], i) => Z(i === 3 ? 'fat' : 'walker', x, z, { speed: .5 }));
        const late = [Z('runner', 8.5, -2.6, { speed: 2.2 }), Z('walker', 6.5, -2.8, { speed: 1.1 })];
        const dyn = weapon('dynamite');
        proj(.72, 1.32, V(.5, 2.1, .3), V(5.4, .25, .4), 1.5, dyn, { trail: { c: [1, .7, .3], a: .9, s: .07, add: true }, spin: 10 });
        const bp = V(5.4, .4, .4);
        boom(1.35, bp, 1.6); cue(.15, 'flame', .5); cue(.65, 'throw');
        zs.forEach((zz, i) => { const p0 = zAt(zz, 1.35, 0); const d = p0.clone().sub(bp); d.y = 0; die(zz, 1.35, 'fly', { power: 4 + hash(i) * 2, up: 5 + hash(i + 4) * 3, dir: d }); blood(1.36, zAt(zz, 1.35), d.clone().normalize(), .8); });
        const dyn2 = weapon('dynamite');
        proj(1.95, 2.5, V(.5, 2.1, .3), V(4.2, .25, -2.0), 1.3, dyn2, { trail: { c: [1, .7, .3], a: .9, s: .07, add: true }, spin: 10 });
        const bp2 = V(4.2, .4, -2.0); boom(2.52, bp2, 1.3); cue(1.9, 'throw');
        late.forEach((zz, i) => { const d = zAt(zz, 2.52, 0).sub(bp2); d.y = 0; die(zz, 2.52, 'fly', { power: 4, up: 6, dir: d }); blood(2.53, zAt(zz, 2.52), d.clone().normalize(), .8); });
        for (let i = 0; i < 12; i++) burst(.05 + i * .05, V(.25, 1.45, .45), { n: 4, color: [1, .8, .3], spd: 1.5, grav: 3, life: .25, size: .04 });
        this.pose = (t) => {
          heroIdle(h, t);
          h.wpn.visible = !(t > .72 && t < 1.7) && t < 1.95;
          h.armR.rotation.set(-1.1, 0, -.3); h.foreR.rotation.x = -1.2;
          for (const [t0] of [[.45], [1.7]]) if (t > t0 && t < t0 + .55) { const p = clamp((t - t0) / .3); h.armR.rotation.set(lerp(.4, -3.4, easeIn(p)) + (p >= 1 ? 0 : 0), 0, -.2); if (p >= 1) h.armR.rotation.x = lerp(-3.4, -1.6, clamp((t - t0 - .3) / .2)); h.torso.rotation.x = lerp(-.25, .35, p); h.foreR.rotation.x = -.2; }
          h.armL.rotation.set(-.6, 0, .3); h.foreL.rotation.x = -.6;
        };
        break;
      }
      case 'hunter': {
        const a = Z('runner', 3.2, -.4, { speed: 1.8 }), b = Z('walker', 3.6, .8, { speed: 1 }), c = Z('fat', 5.2, -.6, { speed: 1 }), d = Z('walker', 6.0, 1.2, { speed: 1.5 }), e = Z('runner', 7.5, -1.5, { speed: 2.4 }), f = Z('walker', 8, .5, { speed: 1.7 });
        const mz = V(1.05, 1.42, .32);
        const shot = (t, targets, pw = 3.5) => {
          flash(t, mz, 0xffc070, 380, .12); burst(t, mz, { n: 40, color: [1, .8, .35], spd: 9, grav: 0, life: .09, size: .09, dir: X, spread: .3, drag: 6 });
          burst(t, mz, { n: 12, color: [.2, .19, .18], spd: 2, grav: -.5, life: 1, size: .4, add: false, drag: 2, dir: X, spread: .4, grow: 1.5, alpha: .35 });
          burst(t + .25, V(.35, 1.5, .4), { n: 1, color: [.85, .2, .1], spd: 2.5, grav: 9.8, life: .8, size: .06, add: false, dir: V(0, 1, 1), spread: .2 });
          shake(t, .07, .2); cue(t, 'shot_shotgun'); cue(t + .3, 'hit_metal', .25);
          targets.forEach((zz, i) => {
            const tp = zAt(zz, t);
            for (let k = 0; k < 4; k++) tracer(t, mz, tp.clone().add(V(0, (hash(k + i) - .5) * .5, (hash(k * 3 + i) - .5) * .5)));
            const d = tp.clone().sub(mz); d.y = 0;
            die(zz, t + .02, 'fly', { power: pw, up: 2.5, dir: d }); blood(t + .02, tp, d.clone().normalize(), 1.1);
          });
          cue(t + .05, 'splat', .7);
        };
        shot(.55, [a, b]); shot(1.25, [c], 3); shot(1.95, [d, e], 4); shot(2.6, [f], 4.5);
        this.shots = [.55, 1.25, 1.95, 2.6];
        this.pose = (t) => {
          heroIdle(h, t);
          let rec = 0; for (const s of this.shots) if (t >= s && t < s + .4) rec = Math.exp(-(t - s) * 9);
          h.armR.rotation.set(-1.45 - rec * .35, 0, .15); h.foreR.rotation.x = -.15;
          h.armL.rotation.set(-1.25 - rec * .3, 0, -.6); h.foreL.rotation.x = -.35;
          h.torso.rotation.x = -rec * .12; h.g.position.x = -rec * .08;
          h.head.rotation.x = .1;
          for (const s of this.shots) if (t > s + .2 && t < s + .45) { h.armL.rotation.x += Math.sin((t - s - .2) / .25 * PI) * .25; }
        };
        break;
      }
      case 'boxer': {
        const a = Z('walker', 2.0, .15, { speed: .7, stop: .95 }), b = Z('runner', 3.0, -.9, { speed: 1.6, stop: 1 }), c = Z('walker', 3.2, 1.1, { speed: 1.3, stop: 1 }), d = Z('fat', 4.6, -.2, { speed: 1.3, stop: 1.1 }), e = Z('walker', 6.5, .9, { speed: 1 });
        const hit = (t, zz, kind, o, crit = false) => {
          const p = zAt(zz, t, 1.5);
          die(zz, t, kind, o);
          blood(t, p, o.dir ? o.dir.clone().normalize() : X, .9);
          burst(t, p, { n: 30, color: [1, .8, .3], spd: 6, grav: 4, life: .3, size: .05, dir: X, spread: 1 });
          flash(t, p, 0xffd080, crit ? 200 : 90, .15); shake(t, crit ? .14 : .06, .25);
          cue(t, 'hit_flesh'); if (crit) cue(t, 'crit');
        };
        cue(.42, 'swing', .7); burst(.5, zAt(a, .5, 1.5), { n: 12, color: [1, .8, .3], spd: 5, grav: 4, life: .25, size: .05 }); cue(.5, 'hit_flesh', .6);
        cue(.72, 'swing'); hit(.8, a, 'fly', { power: 2.5, up: 2, dir: V(1, 0, .1) });
        cue(1.1, 'swing_heavy'); hit(1.22, b, 'launch', { power: 1.2, up: 7.5, dir: V(1, 0, -.3) }, true);
        cue(1.65, 'swing'); hit(1.75, c, 'fly', { power: 3, up: 1.5, dir: V(.6, 0, 1) });
        cue(2.15, 'swing_heavy'); hit(2.3, d, 'fly', { power: 6, up: 3, dir: V(1, 0, -.2) }, true);
        die(e, 2.32, 'fly', { power: 3.5, up: 2, dir: V(1, 0, .4) });
        this.pose = (t) => {
          heroIdle(h, t);
          h.g.position.x = smooth(.2, .45, t) * .45 + smooth(1.0, 1.15, t) * .7 + smooth(1.5, 1.7, t) * .5 + smooth(2.1, 2.25, t) * .8;
          const bob = Math.sin(t * 9) * .04; h.root.position.y += bob;
          const punch = (arm, fore, t0, dur = .12) => { const p = Math.sin(clamp((t - t0) / (dur * 2)) * PI); arm.rotation.x = lerp(-.75, -1.6, p); fore.rotation.x = lerp(-1.8, -.05, p); return p; };
          let pL = punch(h.armL, h.foreL, .4) + punch(h.armL, h.foreL, 1.62);
          let pR = punch(h.armR, h.foreR, .7);
          if (t > .7 && t < .96 && pR < .01) { h.armR.rotation.x = -.75; h.foreR.rotation.x = -1.8; }
          if (t > 1.05 && t < 1.45) { const p = Math.sin(clamp((t - 1.08) / .3) * PI); h.armR.rotation.set(lerp(-.6, -2.7, p), 0, .2); h.foreR.rotation.x = lerp(-1.8, -1.0, p); h.root.position.y += p * .12; pR = p; }
          if (t > 2.1 && t < 2.6) { const p = Math.sin(clamp((t - 2.15) / .3) * PI); h.armR.rotation.x = lerp(-.75, -1.62, p); h.foreR.rotation.x = lerp(-1.8, 0, p); h.torso.rotation.y = -.5 * p; pR = p; }
          h.torso.rotation.y += (pL - pR) * .35;
        };
        break;
      }
      case 'veteran': {
        const pts = [[7.5, -1.2], [8.6, 1.6], [10, -.2], [9.2, -2.8], [11.5, 1], [12, -1.8], [7, 2.6], [10.8, 2.8], [13, .2]];
        const zs = pts.map(([x, z], i) => Z(i % 4 === 2 ? 'fat' : i % 3 === 1 ? 'runner' : 'walker', x, z, { speed: i % 3 === 1 ? 1.4 : .7 }));
        const mz = V(1.0, 1.45, .32);
        const tg = [V(7.4, .3, -.6), V(9.4, .3, 1.8), V(10.8, .3, -1.6), V(11.4, .3, 1.4)];
        [.45, .9, 1.35, 1.8].forEach((t, i) => {
          const g = new THREE.Mesh(gSph(.09, 8, 6), M(0x3a4030, { m: .6, r: .4 }));
          proj(t, t + .42, mz, tg[i], .9, g, { trail: { c: [.55, .52, .5], a: .45, s: .22, add: false } });
          flash(t, mz, 0xffb060, 200, .1); burst(t, mz, { n: 20, color: [1, .7, .3], spd: 6, grav: 0, life: .1, size: .1, dir: X, spread: .35, drag: 5 });
          cue(t, 'shot_rocket', .8);
          boom(t + .42, tg[i], 1.25);
          zs.forEach((zz, j) => { if (zz.death) return; const p = zAt(zz, t + .42, 0); const d = p.clone().sub(tg[i]); d.y = 0; if (d.length() < 2.3) { die(zz, t + .42, 'fly', { power: 4 + hash(j) * 2, up: 5 + hash(j + 1) * 3, dir: d }); blood(t + .43, zAt(zz, t + .42), d.clone().normalize(), .7); } });
        });
        this.shots = [.45, .9, 1.35, 1.8];
        this.pose = (t) => {
          heroIdle(h, t);
          let rec = 0; for (const s of this.shots) if (t >= s && t < s + .4) rec = Math.exp(-(t - s) * 8);
          h.armR.rotation.set(-1.5 - rec * .5, 0, .15); h.foreR.rotation.x = -.1;
          h.armL.rotation.set(-1.3 - rec * .4, 0, -.6); h.foreL.rotation.x = -.35;
          h.torso.rotation.x = -rec * .15; h.g.position.x = -rec * .1;
          if (t > 2.2) { const p = smooth(2.2, 2.6, t); h.armR.rotation.x = lerp(-1.5, -.6, p); h.armL.rotation.x = lerp(-1.3, -.85, p); }
        };
        break;
      }
      case 'chemist': {
        const zs = [Z('walker', 6.0, .1, { speed: .8 }), Z('fat', 6.8, 1.1, { speed: .9 }), Z('runner', 7.4, -.6, { speed: 1.6 }), Z('walker', 5.2, -2.6, { speed: .5 }), Z('spitter', 6.2, -3.0, { speed: .7 }), Z('walker', 8.8, .8, { speed: 1.6 })];
        const fl = weapon('flask'), fl2 = weapon('flask');
        const p1 = V(4.6, 0, .2), p2 = V(4.2, 0, -2.0);
        proj(.62, 1.05, V(.4, 2.1, .3), V(4.6, .1, .2), 1.4, fl, { spin: 14, light: 0x50ff40 });
        proj(1.72, 2.08, V(.4, 2.1, .3), V(4.2, .1, -2.0), 1.1, fl2, { spin: 14, light: 0x50ff40 });
        for (const [t, p] of [[1.05, p1], [2.08, p2]]) {
          burst(t, p.clone().add(V(0, .15, 0)), { n: 70, color: [.4, 1, .25], spd: 5, grav: 9.8, life: .8, size: .07, drag: 1 });
          burst(t, p.clone().add(V(0, .15, 0)), { n: 20, color: [.8, 1, .9], spd: 4, grav: 9.8, life: .5, size: .04 });
          flash(t, p.clone().add(V(0, 1, 0)), 0x60ff40, 300, .4);
          pool(t, p, 1.75);
          cue(t, 'glass'); cue(t + .05, 'flame', .55);
        }
        cue(.55, 'throw'); cue(1.65, 'throw');
        die(zs[0], 1.25, 'melt'); die(zs[1], 1.45, 'melt'); die(zs[2], 1.6, 'melt');
        die(zs[3], 2.25, 'melt'); die(zs[4], 2.4, 'melt');
        cue(1.3, 'scream', .5); cue(2.3, 'zombie_die_1', .7);
        zs[5].stop = 3.3;
        this.pose = (t) => {
          heroIdle(h, t);
          h.wpn.visible = !(t > .62 && t < 1.35) && !(t > 1.72 && t < 2.3);
          h.armR.rotation.set(-.4, 0, -.2); h.foreR.rotation.x = -1.3;
          for (const t0 of [.38, 1.48]) if (t > t0 && t < t0 + .5) { const p = clamp((t - t0) / .25); h.armR.rotation.set(lerp(.5, -3.3, easeIn(p)), 0, -.2); if (p >= 1) h.armR.rotation.x = lerp(-3.3, -1.6, clamp((t - t0 - .25) / .2)); h.torso.rotation.x = lerp(-.2, .3, p); h.foreR.rotation.x = -.15; }
          h.armL.rotation.set(-.3, 0, .2);
        };
        break;
      }
      case 'police': {
        const zs = [Z('walker', 3.6, .3, { speed: .9 }), Z('runner', 4.6, -1.0, { speed: 1.2 }), Z('walker', 5.4, 1.0, { speed: .9 }), Z('armored', 4.2, 2.2, { speed: 1 }), Z('fat', 6.6, -.4, { speed: .8 }), Z('walker', 7.4, 1.6, { speed: 1 })];
        const tip = () => this.h.wpn.localToWorld(V(0, -.2, .03));
        const chain = (t0, t1, list) => {
          arc(t0, t1, tip, t => zAt(list[0], t0, 1.3));
          for (let i = 1; i < list.length; i++) arc(t0 + i * .08, t1, t => zAt(list[i - 1], t0, 1.3), t => zAt(list[i], t0, 1.3));
          list.forEach((zz, i) => { die(zz, t0 + i * .08, 'electro', { hold: t1 - t0 - i * .08 }); burst(t0 + i * .08, zAt(zz, t0, 1.3), { n: 40, color: [.6, .8, 1], spd: 5, grav: 6, life: .4, size: .05 }); });
          list.forEach((zz, i) => burst(t1, zAt(zz, t0, 1.2), { n: 18, color: [.12, .12, .12], spd: 1.5, grav: -1, life: 1.4, size: .5, add: false, drag: 2, grow: 1.2, alpha: .5 }));
          cue(t0, 'shot_dart'); cue(t0 + .02, 'shield', .9); cue(t0 + .2, 'chainsaw', .35); cue(t1, 'zombie_die_3', .6);
        };
        chain(.6, 1.4, [zs[0], zs[1], zs[2]]);
        chain(1.85, 2.65, [zs[3], zs[4], zs[5]]);
        this.pose = (t) => {
          heroIdle(h, t);
          h.armR.rotation.set(-1.55, 0, .1); h.foreR.rotation.x = -.05;
          h.armL.rotation.set(-1.35, 0, -.5); h.foreL.rotation.x = -.5;
          if (t < .45) { const p = smooth(.1, .45, t); h.armR.rotation.x = lerp(-.4, -1.55, p); h.armL.rotation.x = lerp(-.2, -1.35, p); }
          if ((t > .6 && t < 1.4) || (t > 1.85 && t < 2.65)) { h.armR.rotation.x += Math.sin(t * 60) * .03; h.torso.rotation.x = -.05; }
        };
        break;
      }
    }
  },
  update(lt) {
    this.pose(lt);
    this.zs.forEach(z => updZombie(z, lt));
    camShow(lt, alt, id === 'veteran' ? 1.35 : 1);
    setFocus(V(3, 0, 0));
    return { fxT: lt, focus: V(3, 0, 0) };
  },
  overlay(lt) { if (!alt) lowerThird(CH[id], SHOW.indexOf(id), lt); },
});

// 3) Montaj: hızlı kesmeler + "Every profession. Its own weapons."
const MONT_PEAK = { butcher: .62, miner: 1.22, hunter: 1.82, boxer: 1.0, veteran: 1.6, chemist: .92, police: .55 };
SC.lineup = () => ({
  enter() {
    this.hs = SHOW.map((id, i) => addToStage(buildChar(id), (i - 3) * 1.55, -Math.abs(i - 3) * .45, 0));
    cue(0, 'wave_start', .9);
  },
  update(lt) {
    this.hs.forEach((h, i) => {
      resetPose(h);
      walk(h, lt * 5.2 + i, .8, false);
      heroIdle; h.armL.rotation.x = Math.sin(lt * 5.2 + i) * .3; h.armR.rotation.set(-.5, 0, -.1); h.foreR.rotation.x = -.8;
      h.g.position.z = -Math.abs(i - 3) * .45 + lt * 1.1;
    });
    const p = V(0, VERT ? 1.1 : .9, VERT ? 8.4 : 7.2).add(V(0, 0, lt * .6));
    setCam(p, V(0, 1.45, 0), VERT ? 80 : 64, VERT ? .78 : 1);
    setFocus(V(0, 0, 0));
    return { fxT: lt, focus: V(0, 0, -4) };
  },
  overlay() {},
});

// 4) Sonsuz mod
SC.endless = () => ({
  enter() {
    const h = this.h = addToStage(buildChar('hunter'), 0, 0, 0);
    this.zs = [];
    const R = rng(404);
    this.kills = [];
    const N = VERT ? 120 : 130;
    for (let i = 0; i < N; i++) {
      const a = R() * PI * 2, r = 3.2 + Math.pow(R(), .8) * 15;
      const zz = mkZ(R() < .12 ? 'fat' : R() < .2 ? 'runner' : 'walker', 500 + i, Math.cos(a) * r, Math.sin(a) * r, { goal: V(0, 0, 0), speed: .9 + R() * .5, stop: 0, lod: true });
      zz.a = a;
      // ölüm: yarıçap ~2.4'e geldiğinde
      const tDie = (r - 2.3) / zz.speed;
      if (tDie < 8.2) { zz.death = { t: Math.max(.05, tDie), kind: 'fly', power: 3, up: 2.5, dir: V(Math.cos(a), 0, Math.sin(a)) }; this.kills.push({ t: zz.death.t, a, zz }); }
      this.zs.push(zz);
    }
    // varil patlamaları sürüyü biçer
    for (const [t, a, r] of [[2.2, 2.2, 6], [4.6, -0.6, 7], [6.4, 4.0, 6.5]]) {
      const bp = V(Math.cos(a) * r, .5, Math.sin(a) * r);
      const barrel = mk(gCyl(.35, .35, 1, 12), M(0xb8361a, { m: .5, r: .6 }), bp.x, .5, bp.z, stage);
      barrel.userData.t = t; (this.barrels ||= []).push(barrel);
      boom(t, bp, 2.0);
      this.zs.forEach((zz, j) => { const p = zAt(zz, t, 0); const d = p.clone().sub(bp); d.y = 0; if (d.length() < 3.6 && (!zz.death || zz.death.t > t)) { zz.death = { t, kind: 'fly', power: 4 + hash(j) * 3, up: 5 + hash(j + 2) * 4, dir: d }; this.kills.push({ t, a: zz.a, zz, boom: true }); if (j % 2) blood(t + .01, zAt(zz, t), d.clone().normalize(), .7); } });
    }
    this.kills.sort((a, b) => a.t - b.t);
    let last = -1;
    this.shots = [];
    for (const k of this.kills) {
      if (k.boom) continue;
      const mz = V(Math.cos(k.a) * .9, 1.4, Math.sin(k.a) * .9);
      const tp = zAt(k.zz, k.t);
      blood(k.t, tp, V(Math.cos(k.a), .3, Math.sin(k.a)), .7);
      if (k.t - last > .2) { this.shots.push(k); last = k.t; flash(k.t, mz, 0xffc070, 260, .1); burst(k.t, mz, { n: 24, color: [1, .8, .35], spd: 8, grav: 0, life: .08, size: .09, dir: V(Math.cos(k.a), 0, Math.sin(k.a)), spread: .3, drag: 6 }); tracer(k.t, mz, tp); cue(k.t, 'shot_shotgun', .7); }
    }
    cue(0, 'wave_start'); cue(.4, 'scream', .6); cue(3.8, 'combo', .7); cue(4.0, 'scream', .5);
  },
  update(lt) {
    const h = this.h;
    heroIdle(h, lt);
    let tgt = this.shots[0]; for (const s of this.shots) { if (s.t <= lt + .1) tgt = s; }
    const nxt = this.shots.find(s => s.t > lt) || tgt;
    const a = nxt.a;
    h.g.rotation.y = faceY(Math.cos(a), Math.sin(a));
    let rec = 0; for (const s of this.shots) if (lt >= s.t && lt < s.t + .3) rec = Math.exp(-(lt - s.t) * 10);
    h.armR.rotation.set(-1.45 - rec * .35, 0, .15); h.foreR.rotation.x = -.15; h.armL.rotation.set(-1.25 - rec * .3, 0, -.6); h.foreL.rotation.x = -.35;
    this.zs.forEach(z => updZombie(z, lt));
    (this.barrels || []).forEach(b => b.visible = lt < b.userData.t);
    const k = easeInOut(lt / 8);
    const ang = .6 + lt * .16;
    const r = lerp(5.5, VERT ? 9 : 13, k), y = lerp(1.4, VERT ? 20 : 17, k);
    setCam(V(Math.sin(ang) * r, y, Math.cos(ang) * r), V(0, lerp(1.2, 0, k), 0), lerp(60, 62, k), VERT ? .95 : 1);
    setFocus(V(0, 0, 0), V(5, 16, 7));
    return { fxT: lt, focus: V(0, 0, 0) };
  },
  overlay(lt) {
    slam(['ENDLESS MODE'], lt, .25, 3.7, { size: (VERT ? 140 : 150) * U, y: VERT ? .2 : .3 });
    slam(['HOW LONG', { s: 'CAN YOU LAST?', c: '#e0262c' }], lt, 4.0, 8.0, { size: (VERT ? 130 : 135) * U, y: VERT ? .22 : .42 });
    const wave = 20 + Math.floor(lt * 3.6);
    const kills = 1840 + Math.floor(lt * 211 + Math.sin(lt * 9) * 6);
    const a = smooth(.1, .4, lt);
    txt(`ENDLESS · WAVE ${wave}`, W / 2, H * (VERT ? .065 : .07), { size: 46 * U, font: 'Oswald', alpha: a, sp: 10, color: '#ffd0c0' });
    txt(`☠ ${kills.toLocaleString('en-US')}`, W - 40 * U, H * (VERT ? .065 : .07), { size: 40 * U, font: 'Oswald', alpha: a, align: 'right', color: '#ff5a4a', sp: 4 });
    // can barı
    ctx.save(); ctx.globalAlpha = a; ctx.fillStyle = 'rgba(0,0,0,.55)'; ctx.fillRect(40 * U, H * (VERT ? .05 : .05), 300 * U, 26 * U);
    ctx.fillStyle = '#c4161c'; ctx.fillRect(44 * U, H * (VERT ? .05 : .05) + 4 * U, (292 * U) * (.82 - .35 * smooth(0, 8, lt) + Math.sin(lt * 3) * .03), 18 * U); ctx.restore();
  },
});

// 5) Final boss: Sıfır Hasta -> ölüm -> Boss Sandığı
function makeBoss() {
  const h = makeHuman({ skin: 0x8a9a6a, shirt: 0x8aa0a0, pants: 0x5a6a6a, eyeGlow: 0xff2010, bulk: 1.45 });
  h.type = 'boss'; h.zph = 0;
  const R = rng(66);
  for (let i = 0; i < 14; i++) { const p = mk(gSph(.02 + R() * .03, 8, 6), M(0x9ae030, { e: 0x60c010, ei: 1.5 }), (R() - .5) * .55, R() * .55, (R() - .5) * .3 + (R() < .5 ? .2 : -.2), h.torso, false); }
  for (let i = 0; i < 4; i++) mk(gSph(.015 + R() * .015, 6, 5), M(0x9ae030, { e: 0x60c010, ei: 1.5 }), (R() - .5) * .25, .1 + R() * .2, .12, h.head, false);
  const mouth = mk(gBox(.14, .05, .03), M(0xff3010, { e: 0xff2000, ei: 3 }), 0, .05, .16, h.head, false); h.mouth = mouth;
  mk(gBox(.12, .3, .05), M(0xe0e4e0), -.25, .5, .2, h.torso).rotation.z = .4; // hasta bilekliği / etiket
  for (let i = 0; i < 2; i++) { const c = new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3([V(-.2 + i * .4, .4, -.15), V(-.4 + i * .8, .1, -.4), V(-.2 + i * .6, -.4, -.3)]), 20, .02, 5), M(0xc0d8d0, { tr: true, op: .7 })); h.torso.add(c); }
  h.g.scale.setScalar(3.1);
  return h;
}
function makeChest() {
  const g = new THREE.Group();
  const wood = M(0x4a2a18, { r: .7 }), gold = M(0xe0b040, { m: .95, r: .25, e: 0x302000 });
  mk(gBox(1.6, .8, 1), wood, 0, .4, 0, g);
  for (const x of [-.7, .7]) mk(gBox(.12, .84, 1.04), gold, x, .4, 0, g);
  mk(gBox(1.64, .1, 1.04), gold, 0, .78, 0, g);
  const lid = new THREE.Group(); lid.position.set(0, .8, -.5); g.add(lid);
  mk(gBox(1.6, .3, 1), wood, 0, .15, .5, lid);
  for (const x of [-.7, .7]) mk(gBox(.13, .33, 1.04), gold, x, .15, .5, lid);
  mk(gBox(.22, .26, .08), gold, 0, -.05, 1.02, lid);
  const glow = mk(gBox(1.4, .04, .85), MB(0xffd060), 0, .79, 0, g, false); glow.visible = false;
  g.userData = { lid, glow };
  return g;
}
SC.boss = () => ({
  enter() {
    const b = this.b = makeBoss();
    b.g.position.set(0, 0, -15); stage.add(b.g);
    const h = this.h = addToStage(buildChar('veteran'), 1.2, 3.2, PI);
    const chest = this.chest = makeChest(); chest.visible = false; stage.add(chest);
    this.guards = [];
    for (let i = 0; i < 6; i++) { const zz = mkZ('walker', 900 + i, (i - 2.5) * 2.4, -12 - hash(i) * 3, { goal: V((i - 2.5) * 2, 0, 2), speed: .8, stop: 0, lod: true }); zz.death = { t: 2.6 + i * .1, kind: 'fly', power: 3, up: 3, dir: V(0, 0, -1) }; this.guards.push(zz); }
    // adımlar
    [.25, .95, 1.65].forEach((t, i) => { shake(t, .12, .35); cue(t, 'car_crash', .5); burst(t, V(i % 2 ? .8 : -.8, .1, -15 + (i + 1) * 1.7), { n: 26, color: [.18, .16, .14], spd: 3, grav: 2, life: 1.2, size: .6, add: false, grow: 1, alpha: .5 }); });
    cue(.05, 'boss_warning'); cue(2.0, 'boss_roar'); cue(2.05, 'scream', .8); shake(2.0, .35, 1.1);
    // savaş: bombaatar atışları
    const mz = V(.95, 1.4, 2.4);
    this.shots = [2.75, 3.1, 3.45, 3.8];
    this.shots.forEach((t, i) => {
      const tg = V((i - 1.5) * .7, 3.5 + hash(i) * 2.5, -5.4);
      const g = new THREE.Mesh(gSph(.09, 8, 6), M(0x3a4030, { m: .6 }));
      proj(t, t + .22, mz, tg, .3, g, { trail: { c: [.55, .52, .5], a: .45, s: .22, add: false } });
      flash(t, mz, 0xffb060, 200, .1); cue(t, 'shot_rocket', .8);
      boom(t + .22, tg, 1.3);
      blood(t + .23, tg, V(0, .2, -1), 1.3);
    });
    this.deathT = 4.35;
    boom(this.deathT + .45, V(0, 1.2, -6.5), 3.2, { green: true, color: 0x9aff40 });
    blood(this.deathT + .45, V(0, 3, -6.5), null, 3);
    burst(this.deathT + .45, V(0, 2.5, -6.5), { n: 200, color: [.5, 1, .2], spd: 9, grav: 9.8, life: 1.6, size: .1, add: false, drag: .8 });
    cue(this.deathT, 'zombie_die_1'); cue(this.deathT + .45, 'victory', .9);
    // sandık
    this.chestT = 5.05;
    shake(this.chestT + .35, .2, .4); cue(this.chestT + .35, 'hit_metal');
    burst(this.chestT + .35, V(0, .1, -3.2), { n: 50, color: [.25, .22, .2], spd: 4, grav: 1, life: 1.4, size: .8, add: false, grow: 1, alpha: .5 });
    this.openT = 5.85; cue(this.openT, 'buy'); cue(this.openT + .05, 'level_up');
    burst(this.openT + .1, V(0, 1, -3.2), { n: 90, color: [1, .8, .3], spd: 6, grav: 6, life: 1.4, size: .08, dir: V(0, 1, 0), spread: .6 });
    burst(this.openT + .15, V(0, 1, -3.2), { n: 40, color: [.4, .8, 1], spd: 5, grav: 6, life: 1.4, size: .1, dir: V(0, 1, 0), spread: .5 });
    flash(this.openT, V(0, 2, -2.8), 0xffd070, 200, 1.4);
  },
  update(lt) {
    const b = this.b, h = this.h;
    resetPose(b);
    const walkK = clamp(1 - smooth(1.7, 2.0, lt));
    const bz = -15 + Math.min(lt, 1.9) * 4.3 + (lt > 2.4 ? Math.min(lt - 2.4, .6) * 1.2 : 0);
    b.g.position.set(0, 0, bz);
    zombiePose(b, lt * .55, walkK);
    b.mouth.scale.y = 1;
    if (lt > 1.8 && lt < 2.9) { const p = Math.sin(clamp((lt - 1.85) / 1.0) * PI); b.head.rotation.x = -.6 * p; b.torso.rotation.x = .25 - .3 * p; b.armL.rotation.set(-.8 * p, 0, .9 * p); b.armR.rotation.set(-.8 * p, 0, -.9 * p); b.mouth.scale.y = 1 + 4 * p; }
    for (const s of this.shots) if (lt > s + .22 && lt < s + .6) { const p = Math.exp(-(lt - s - .22) * 8); b.torso.rotation.x -= .25 * p; b.root.position.z -= .05 * p; }
    if (lt > 3.9) { const p = smooth(3.9, 4.3, lt); b.legL.rotation.x = -1.4 * p; b.legR.rotation.x = -1.4 * p; b.shinL.rotation.x = 2.2 * p; b.shinR.rotation.x = 2.2 * p; b.root.position.y = -.55 * p; b.torso.rotation.x = .2 + .3 * p; b.armL.rotation.x = -.6; b.armR.rotation.x = -.4; }
    if (lt > this.deathT) { const p = easeIn((lt - this.deathT) / .55); b.root.rotation.x = -p * 1.45; b.root.position.y = -.55 * (1 - p) - .1 * p; }
    if (lt > this.deathT + .5) b.g.visible = lt < this.deathT + .62 || true;
    // kahraman
    heroIdle(h, lt);
    let rec = 0; for (const s of this.shots) if (lt >= s && lt < s + .3) rec = Math.exp(-(lt - s) * 8);
    const aim = lt > 2.5 && lt < 4.6;
    if (aim) { h.armR.rotation.set(-1.75 - rec * .5, 0, .15); h.foreR.rotation.x = -.1; h.armL.rotation.set(-1.5 - rec * .4, 0, -.6); h.foreL.rotation.x = -.35; }
    if (lt > 1.9 && lt < 2.5) { h.g.position.z = 3.2 + smooth(1.9, 2.3, lt) * .3; }
    this.guards.forEach(z => updZombie(z, lt));
    // sandık
    const c = this.chest; c.visible = lt > this.chestT;
    if (c.visible) {
      const tf = lt - this.chestT;
      c.position.set(0, Math.max(0, 7 - 4.9 * 9 * tf * tf * .25), -3.2);
      if (c.position.y <= 0) c.position.y = 0;
      c.rotation.y = .35;
      const op = easeOut((lt - this.openT) / .35);
      c.userData.lid.rotation.x = lt > this.openT ? -1.9 * op : 0;
      c.userData.glow.visible = lt > this.openT;
      if (lt > this.openT) {
        light(V(0, 1.8, -3.2), 0xffc050, 80 + 25 * Math.sin(lt * 20), 14);
        for (let i = 0; i < 90; i++) { const ph = (lt * 1.2 + hash(i)) % 1; const a = hash(i + 4) * PI * 2, r = hash(i + 8) * .6; pAdd(PADD, Math.cos(a) * r, .8 + ph * 4.5, -3.2 + Math.sin(a) * r * .7, 1, .78, .35, (1 - ph) * .35 * op, .5 + ph * .8); }
      }
    }
    // kamera
    if (lt < 2.45) {
      const p = V(-1.6 - lt * .25, .55, 5.6 - lt * .2); setCam(p, V(0, lerp(4.5, 6, smooth(1.6, 2.2, lt)), bz), VERT ? 62 : 58, VERT ? 1.05 : 1);
    } else if (lt < this.chestT) {
      const k = (lt - 2.45) / (this.chestT - 2.45);
      setCam(V(lerp(8.5, 7.5, k), lerp(2.2, 3, k), lerp(4.5, 2.5, k)), V(-.5, 3, -2.5), VERT ? 76 : 66, VERT ? .95 : 1);
    } else {
      const k = easeOut((lt - this.chestT) / (7 - this.chestT));
      setCam(V(lerp(3.2, 1.7, k), lerp(2.4, 1.8, k), lerp(2.4, .3, k)), V(0, lerp(1.5, 1.0, k), -3.2), VERT ? 62 : 54, VERT ? 1 : 1);
    }
    setFocus(V(0, 0, -4), V(6, 14, 10));
    return { fxT: lt, focus: V(0, 0, -4) };
  },
  overlay(lt) {
    if (lt < 4) {
      const a = smooth(.3, .6, lt) * (1 - smooth(3.6, 4, lt));
      txt('FINAL BOSS', W / 2, H * (VERT ? .14 : .14), { size: 44 * U, font: 'Oswald', color: '#ff5a4a', alpha: a, sp: 30 });
      txt('PATIENT ZERO', W / 2, H * (VERT ? .2 : .23), { size: (VERT ? 120 : 130) * U, alpha: a, sp: 4, scale: 1 + (1 - easeOut((lt - .3) / .3)) * .3, maxW: W * .88 });
      // boss can barı
      const hp = 1 - smooth(2.9, 4.4, lt) * .9;
      ctx.save(); ctx.globalAlpha = a; const bw = W * (VERT ? .8 : .5), bx = W / 2 - bw / 2, by = H * (VERT ? .245 : .31);
      ctx.fillStyle = 'rgba(0,0,0,.6)'; ctx.fillRect(bx, by, bw, 18 * U); ctx.fillStyle = '#7aff30'; ctx.fillRect(bx + 3 * U, by + 3 * U, (bw - 6 * U) * hp, 12 * U); ctx.restore();
    }
    slam(['BOSS DEFEATED'], lt, this.deathT + .45, this.chestT + .4, { size: (VERT ? 120 : 130) * U, y: VERT ? .22 : .3, color: '#ffe8b0' });
    if (lt > this.openT - .1) {
      slam([{ s: 'BOSS CHEST', c: '#ffd060' }], lt, this.openT, 7.2, { size: (VERT ? 120 : 125) * U, y: VERT ? .2 : .2 });
    }
  },
});

// 6) Elmas marketi
const MKT = V(600, 0, 0);
const market = new THREE.Group(); market.position.copy(MKT); scene.add(market);
{
  const floor = mk(gBox(16, .1, 10), M(0x141418, { r: .35, m: .4 }), 0, -.05, 0, market);
  mk(gBox(16, 7, .3), M(0x1a1820, { r: .9 }), 0, 3.5, -3.5, market);
  mk(gBox(.3, 7, 10), M(0x1a1820, { r: .9 }), -8, 3.5, 1, market); mk(gBox(.3, 7, 10), M(0x1a1820, { r: .9 }), 8, 3.5, 1, market);
  mk(gBox(14, .08, .08), M(0x30e0ff, { e: 0x30e0ff, ei: 3 }), 0, 4.6, -3.3, market, false);
  mk(gBox(14, .08, .08), M(0xff3aa0, { e: 0xff3aa0, ei: 3 }), 0, .4, -3.3, market, false);
  mk(gBox(14, .6, 1.2), M(0x202028, { r: .5, m: .5 }), 0, .9, -2.7, market); // tezgah
  market.userData.gems = [];
  const gemM = new THREE.MeshStandardMaterial({ color: 0x6ae8ff, emissive: 0x1aa8ff, emissiveIntensity: 1.1, metalness: .3, roughness: .08, flatShading: true });
  const gemG = new THREE.OctahedronGeometry(.4, 0);
  for (let i = 0; i < 5; i++) {
    const x = -5 + i * 2.5;
    mk(gCyl(.45, .55, 1.2, 16), M(0x2a2a34, { m: .6, r: .3 }), x, .6, -.3, market);
    mk(gCyl(.47, .47, .04, 24), M(0x30e0ff, { e: 0x30e0ff, ei: 2 }), x, 1.21, -.3, market, false);
    const g = new THREE.Group(); g.position.set(x, 2.0, -.3); market.add(g);
    const cnt = [1, 3, 1, 6, 2][i];
    for (let k = 0; k < cnt; k++) { const m = new THREE.Mesh(gemG, gemM); m.castShadow = true; const s = cnt === 1 ? 1.1 : .55; m.scale.set(s, s * 1.35, s); if (cnt > 1) m.position.set(Math.cos(k / cnt * PI * 2) * .35, (k % 2) * .2 - .2, Math.sin(k / cnt * PI * 2) * .35); g.add(m); }
    if (i === 2) { const c = makeChest(); c.scale.setScalar(.6); c.position.set(0, -.65, 0); g.clear(); g.add(c); }
    market.userData.gems.push(g);
  }
  for (let i = 0; i < 8; i++) { const sh = mk(gBox(1.6, .06, .5), M(0x2a2a30, { m: .5 }), -6 + (i % 4) * 4, 2.4 + Math.floor(i / 4) * 1.4, -3.15, market); }
}
SC.market = () => ({
  enter() { cue(.1, 'buy', .9); cue(1.1, 'pickup', .7); cue(1.9, 'pickup', .7); cue(2.6, 'level_up', .6); },
  update(lt) {
    market.userData.gems.forEach((g, i) => { g.rotation.y = lt * 1.4 + i; g.position.y = 2.0 + Math.sin(lt * 2 + i) * .08; });
    const k = easeInOut(lt / 3.5);
    if (VERT) setCam(MKT.clone().add(V(lerp(-4.5, 4.5, k), 2.6, 5.2)), MKT.clone().add(V(lerp(-3.5, 3.5, k), 1.8, -.3)), 58, 1);
    else setCam(MKT.clone().add(V(lerp(-2.5, 2.5, k), 2.7, lerp(8, 6.8, k))), MKT.clone().add(V(lerp(-1, 1, k), 1.8, -.5)), 64);
    market.userData.gems.forEach((g, i) => { light(MKT.clone().add(V(-5 + i * 2.5, 3, .8)), i % 2 ? 0xff3aa0 : 0x30c0ff, 50, 8); });
    light(MKT.clone().add(V(0, 4, 3)), 0xffffff, 60, 14);
    setFocus(MKT.clone(), V(3, 10, 8));
    return { fxT: lt, focus: MKT.clone(), ember: 0, fog: .008, noFire: true };
  },
  overlay(lt) {
    slam([{ s: 'DIAMOND MARKET', c: '#7ae8ff' }], lt, .2, 3.6, { size: (VERT ? 120 : 130) * U, y: VERT ? .18 : .17, sp: 3 });
    const items = [['50', 'GEMS'], ['150', 'GEM PACK'], ['300', 'BOSS CHEST'], ['600', 'GEM CRATE'], ['120', 'REVIVE']];
    market.userData.gems.forEach((g, i) => {
      const p = g.getWorldPosition(V()).add(V(0, -1.05, .5)).project(camera);
      if (p.z > 1 || Math.abs(p.x) > 1.1) return;
      const x = (p.x + 1) / 2 * W, y = (1 - p.y) / 2 * H;
      const a = smooth(.4 + i * .15, .7 + i * .15, lt);
      ctx.save(); ctx.globalAlpha = a; ctx.fillStyle = 'rgba(8,14,20,.8)'; ctx.strokeStyle = '#30e0ff'; ctx.lineWidth = 2 * U;
      const bw = 150 * U, bh = 70 * U; ctx.fillRect(x - bw / 2, y, bw, bh); ctx.strokeRect(x - bw / 2, y, bw, bh);
      // elmas simgesi
      const gx = x - bw / 2 + 28 * U, gy = y + 24 * U, gs = 12 * U;
      ctx.fillStyle = '#7ae8ff'; ctx.beginPath(); ctx.moveTo(gx, gy - gs); ctx.lineTo(gx + gs, gy); ctx.lineTo(gx, gy + gs * 1.3); ctx.lineTo(gx - gs, gy); ctx.fill();
      ctx.restore();
      txt(items[i][0], x + 14 * U, y + 24 * U, { size: 34 * U, font: 'Oswald', alpha: a, blur: 0 });
      txt(items[i][1], x, y + 54 * U, { size: 20 * U, font: 'Oswald', alpha: a, color: '#9adfff', sp: 8, blur: 0 });
    });
  },
});

// 7) Logo kapanışı
SC.logo = () => ({
  enter() {
    this.hs = ['hunter', 'butcher', 'veteran'].map((id, i) => addToStage(buildChar(id), (i - 1) * 1.3, -8 + Math.abs(i - 1) * .4, PI));
    this.zs = [];
    for (let i = 0; i < 40; i++) { const x = (hash(i + 3) - .5) * 20, z = -18 - hash(i + 9) * 30; this.zs.push(mkZ(i % 6 ? 'walker' : 'fat', 700 + i, x, z, { goal: V(x * .5, 0, 0), speed: .7, stop: 0, lod: true })); }
    cue(0, 'boss_roar', .6); cue(.35, 'wave_end', .9);
  },
  update(lt) {
    this.hs.forEach((h, i) => { heroIdle(h, lt + i); });
    this.zs.forEach(z => updZombie(z, lt + 2));
    setCam(V(0, 1.3 + lt * .08, -2.5 + lt * .25), V(0, 4.5, -40), VERT ? 66 : 62, VERT ? .9 : 1);
    setFocus(V(0, 0, -10));
    return { fxT: lt, focus: V(0, 0, -12) };
  },
  overlay(lt) {
    ctx.save(); ctx.globalAlpha = .45 * smooth(0, .5, lt); ctx.fillStyle = '#000'; ctx.fillRect(0, 0, W, H); ctx.restore();
    const p = easeOut((lt - .2) / .45);
    const cy = H * (VERT ? .4 : .42);
    if (p > 0) {
      const sz = (VERT ? 190 : 230) * U;
      txt('DEADWAVE', W / 2, cy, { size: sz, font: 'BlackOps', color: '#d8141c', alpha: p, scale: 1 + (1 - p) * .4, maxW: W * .92, shadow: 'rgba(255,40,20,0.55)', blur: 50, sp: 2 });
      // kan damlaları
      ctx.save(); ctx.globalAlpha = p; ctx.fillStyle = '#a00c12';
      const lw = Math.min(W * .92, sz * 4.6);
      for (let i = 0; i < 9; i++) { const x = W / 2 - lw / 2 + lw * (.08 + .84 * hash(i + 21)); const len = sz * (.12 + .35 * hash(i + 4)) * easeOut((lt - .5 - hash(i) * .5) / 1.5); ctx.fillRect(x, cy + sz * .36, 6 * U, len); ctx.beginPath(); ctx.arc(x + 3 * U, cy + sz * .36 + len, 6 * U, 0, PI * 2); ctx.fill(); }
      ctx.restore();
    }
    const p2 = easeOut((lt - .6) / .4);
    if (p2 > 0) txt('Z O M B I E   A R E N A', W / 2, cy + (VERT ? 140 : 170) * U, { size: (VERT ? 54 : 62) * U, font: 'Oswald', alpha: p2, sp: 6, maxW: W * .9 });
    const p3 = easeOut((lt - 1.3) / .4);
    if (p3 > 0) {
      txt('WORLD LEADERBOARD', W / 2, H * (VERT ? .74 : .79), { size: (VERT ? 58 : 52) * U, alpha: p3, sp: 8, color: '#ffd060' });
      txt('COMING SOON TO ANDROID', W / 2, H * (VERT ? .79 : .865), { size: (VERT ? 44 : 40) * U, font: 'Oswald', alpha: p3, sp: 14, maxW: W * .9 });
    }
    const fo = smooth(3.15, 3.5, lt);
    if (fo > 0) { ctx.save(); ctx.globalAlpha = fo; ctx.fillStyle = '#000'; ctx.fillRect(0, 0, W, H); ctx.restore(); }
  },
});

// ------------------------------------------------------------------ zaman çizelgesi
const MONT_N = 7, MONT_CUT = .5;
const TL = [
  { s: 0, d: 6, k: 'intro' },
  { s: 6, d: 6, k: 'select' },
  ...SHOW.map((id, i) => ({ s: 12 + i * 3, d: 3, k: 'show', id })),
  { s: 33, d: 5, k: 'montage' },
  { s: 38, d: 8, k: 'endless' },
  { s: 46, d: 7, k: 'boss' },
  { s: 53, d: 3.5, k: 'market' },
  { s: 56.5, d: 3.5, k: 'logo' },
];
function resolve(t) {
  let seg = TL[0]; for (const s of TL) if (t >= s.s) seg = s;
  const lt = t - seg.s;
  if (seg.k === 'show') return { key: 'show:' + seg.id, mk: () => SC.show(seg.id), lt, seg };
  if (seg.k === 'montage') {
    const k = Math.floor(lt / MONT_CUT);
    if (k < MONT_N) { const id = SHOW[k]; return { key: 'mont:' + k, mk: () => SC.show(id, k + 1), lt: MONT_PEAK[id] - .2 + (lt - k * MONT_CUT) * .9, sub: lt - k * MONT_CUT, seg, mont: true }; }
    return { key: 'lineup', mk: () => SC.lineup(), lt: lt - MONT_N * MONT_CUT, seg, mont: true, mlt: lt };
  }
  return { key: seg.k, mk: () => SC[seg.k](), lt, seg };
}
function montOverlay(t) {
  const lt = t - 33;
  const sz = (VERT ? 130 : 140) * U;
  slam(['EVERY PROFESSION.'], lt, .05, 5, { size: sz, y: VERT ? .26 : .38, bar: false });
  slam([{ s: 'ITS OWN WEAPONS.', c: '#e0262c' }], lt, 1.8, 5, { size: sz, y: VERT ? .26 + sz * 1.1 / H : .38 + sz * 1.15 / H });
}

let curKey = null, cur = null, frame = 0;
const POST = { fn: null }; // film kendi son işlemesini (bloom, renk) kurabilir
function renderFrame(t) {
  const r = FILM.resolve(t);
  if (r.key !== curKey) {
    clearStage(); fxReset(); SEED = 1;
    cur = r.mk(); cur.enter();
    curKey = r.key;
  }
  const info = cur.update(r.lt) || {};
  stage.updateMatrixWorld(true);
  scene.fog.density = info.fog ?? FILM.fog(r);
  // gökyüzü ve ay kamerayı izler
  sky.position.copy(camera.position);
  moon.position.copy(camera.position).addScaledVector(MOON_DIR, 320);
  const fxT = info.fxT ?? r.lt;
  const sh = shakeAt(fxT);
  if (sh > 0) { camera.position.add(V((hash(t * 91) - .5) * sh, (hash(t * 57 + 3) - .5) * sh, (hash(t * 33 + 7) - .5) * sh)); }
  fxEval(fxT);
  if (!info.noFire) ambientFx(t, info.focus || V(), info.ember ?? 160);
  flushLights();
  pFlush(PADD); pFlush(PNRM);
  if (POST.fn) POST.fn(info, r); else renderer.render(scene, camera);
  ctx.clearRect(0, 0, W, H);
  ctx.drawImage(glCanvas, 0, 0);
  if (cur.overlay) cur.overlay(r.lt);
  FILM.overlay(t, r);
  if (!FILM.noPostFx) postFx(t, frame); frame++;
  return out.toDataURL('image/jpeg', 0.92);
}
const PROMO = {
  dur: 60,
  resolve,
  fog: r => (r.seg.k === 'intro' ? .012 : r.seg.k === 'logo' ? .014 : .02),
  overlay(t, r) {
    if (r.seg.k === 'montage') montOverlay(t);
    // kesme flaşları
    const cuts = [6, 12, 15, 18, 21, 24, 27, 30, 33, 38, 46, 53, 56.5];
    for (let k = 0; k < MONT_N + 1; k++) cuts.push(33 + k * MONT_CUT);
    let fl = 0; for (const c of cuts) { const d = t - c; if (d >= 0 && d < .14) fl = Math.max(fl, (1 - d / .14) * .55); }
    if (r.key === 'boss') { const d = r.lt - 4.8; if (d >= 0 && d < .5) fl = Math.max(fl, 1 - d / .5); }
    if (t < .5) { ctx.fillStyle = `rgba(0,0,0,${1 - t / .5})`; ctx.fillRect(0, 0, W, H); }
    if (fl > 0) { ctx.fillStyle = `rgba(255,240,230,${fl})`; ctx.fillRect(0, 0, W, H); }
  },
  getCues: promoCues,
};
let FILM = PROMO;
function getCues() { const c = FILM.getCues(); clearStage(); fxReset(); curKey = null; return c; }
function promoCues() {
  const all = [];
  for (const seg of TL) {
    if (seg.k === 'montage') {
      for (let k = 0; k < MONT_N; k++) {
        const id = SHOW[k]; clearStage(); fxReset(); SEED = 1; SC.show(id, k + 1).enter();
        const off = MONT_PEAK[id] - .2;
        for (const [lt, n, v] of CUES_LOCAL) { const sub = (lt - off) / .9; if (sub >= 0 && sub < MONT_CUT) all.push([seg.s + k * MONT_CUT + sub, n, v * .85]); }
      }
      clearStage(); fxReset(); SC.lineup().enter(); CUES_LOCAL.forEach(([lt, n, v]) => all.push([seg.s + MONT_N * MONT_CUT + lt, n, v]));
      all.push([seg.s + .05, 'swing_heavy', .8]); all.push([seg.s + 1.8, 'crit', .9]);
      continue;
    }
    clearStage(); fxReset(); SEED = 1;
    const def = seg.k === 'show' ? SC.show(seg.id) : SC[seg.k]();
    def.enter();
    for (const [lt, n, v] of CUES_LOCAL) if (lt < seg.d) all.push([seg.s + lt, n, v]);
  }
  clearStage(); fxReset(); curKey = null;
  return all.sort((a, b) => a[0] - b[0]);
}
window.renderFrame = renderFrame;
window.getCues = getCues;
// Başka bir film (?film=story): aynı motoru kullanan ayrı modül
const API = {
  THREE, P, W, H, VERT, ASPECT, U, clamp, lerp, smooth, easeOut, easeIn, easeInOut, hash, rng, V, PI,
  scene, camera, renderer, setCam, geo, gBox, gCap, gSph, gHemi, gCyl, gTor, M, MB, mk, canvasTex, TEX,
  hemi, key, rim, fill, setFocus, light, sky, moon, MOON_DIR, world, ground, market, FOG_COLOR, FIRES, GORE,
  burst, blood, decal, flash, shake, boom, proj, arc, tracer, pool, cue, pAdd, PADD, PNRM, stage, fxGroup,
  makeHuman, resetPose, walk, stance, makeZombie, zombiePose, weapon, buildChar, heroIdle, CH, addToStage, faceY,
  zState, zAt, updZombie, mkZ, txt, slam, fitSize, font, ctx, makeChest, makeBoss, car, lamp,
  clearStage: () => { clearStage(); fxReset(); SEED = 1; }, cues: () => CUES_LOCAL, POST, postFx, glCanvas, fxEval, shakeAt,
};
window.READY = (async () => {
  await Promise.all(['Anton', 'BlackOps', 'Oswald'].map(f => document.fonts.load(`40px ${f}`)));
  const film = P.get('film');
  if (film && film !== 'promo') { const m = await import(`./${film}.js`); FILM = await m.default(API); }
  window.DURATION = FILM.dur;
  return true;
})();
