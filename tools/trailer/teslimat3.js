// "SON TESLİMAT" v3 — hikâyeli 3D kısa film (~4 dk) ve 30 sn kısa sürümü.
// Yeni karakter modeli (toon.js: ifadeli yüz, dudak senkronu), kadro/aksesuarlar (cast.js), sinematik son işleme (post.js),
// duygulu seslendirme (voices3/: gen.py ile üretilir). Kullanım: trailer.html?film=teslimat3 (&cut=short, &lang=en)
import { toonKit } from './toon.js';
import { castKit } from './cast.js';
import { setupPost } from './post.js';
export default async function (A) {
  const { THREE, W, H, VERT, U, clamp, lerp, smooth, easeOut, easeIn, easeInOut, hash, rng, V, PI, scene, camera, setCam,
    gBox, gCap, gSph, gHemi, gCyl, gTor, geo, M, MB, mk, canvasTex, TEX, hemi, key, rim, fill, setFocus, light, sky, moon,
    world, market, GORE, FIRES, burst, blood, decal, flash, shake, boom, proj, tracer, pool, cue, pAdd, PADD, PNRM, stage,
    resetPose, walk, stance, zombiePose, zAt, updZombie, txt, slam, ctx, makeChest } = A;
  const LANG = A.P.get('lang') || 'tr';
  const SHORT = A.P.get('cut') === 'short';
  const L = (tr, en) => (LANG === 'en' ? en : tr);
  // ---------------------------------------------------------------- genel ayar: arena gizli, yeşil zombi sıvısı
  world.visible = false; market.visible = false;
  A.renderer.toneMappingExposure = 1.4;
  FIRES.forEach(f => { f.t0 = 1e12; }); // arenanın yangınları bu filmde yok
  GORE.c1 = [.22, .62, .06]; GORE.c2 = [.12, .36, .04];
  GORE.tex = canvasTex(256, 256, (g, w) => {
    const R = rng(19);
    for (let i = 0; i < 26; i++) { const a = R() * PI * 2, d = R() * R() * 95, r = 10 + R() * 34; g.fillStyle = `rgba(${40 + R() * 30 | 0},${120 + R() * 50 | 0},20,${.6 + R() * .3})`; g.beginPath(); g.arc(w / 2 + Math.cos(a) * d, w / 2 + Math.sin(a) * d, r * (1 - d / 140), 0, PI * 2); g.fill(); }
    for (let i = 0; i < 40; i++) { const a = R() * PI * 2, d = 60 + R() * 60; g.fillStyle = 'rgba(70,160,20,0.85)'; g.beginPath(); g.arc(w / 2 + Math.cos(a) * d, w / 2 + Math.sin(a) * d, 2 + R() * 6, 0, PI * 2); g.fill(); }
  });
  GORE.tex.wrapS = GORE.tex.wrapT = THREE.ClampToEdgeWrapping; GORE.tex.repeat.set(1, 1);
  const moonPale = canvasTex(512, 512, (g, w) => {
    const c = w / 2;
    let gr = g.createRadialGradient(c, c, 60, c, c, c); gr.addColorStop(0, 'rgba(160,190,255,0.35)'); gr.addColorStop(1, 'rgba(80,110,200,0)');
    g.fillStyle = gr; g.fillRect(0, 0, w, w);
    gr = g.createRadialGradient(c - 20, c - 20, 10, c, c, 100); gr.addColorStop(0, '#f4f6ff'); gr.addColorStop(1, '#a8b4d8');
    g.fillStyle = gr; g.beginPath(); g.arc(c, c, 100, 0, PI * 2); g.fill();
  });
  moonPale.wrapS = moonPale.wrapT = THREE.ClampToEdgeWrapping; moonPale.repeat.set(1, 1);
  const moonRed = moon.material.map;

  const C = c => new THREE.Color(c);
  const PAL = {
    night: { hemi: [0x6a7aa8, 0x1a1e2a, 1.6], key: [0x9ab4ff, 2.0], rim: [0x6a8aff, 1.6], fill: [0xffa060, .35], fog: 0x0b111c, top: 0x02040a, hor: 0x16243a, glow: [.06, .09, .16], glow2: [0, 0, 0], moon: 'pale', dens: .022 },
    dark: { hemi: [0x4a5a88, 0x0c0e16, .85], key: [0x8aa4ff, .8], rim: [0x5a7aff, .9], fill: [0x000000, 0], fog: 0x05080e, top: 0x010205, hor: 0x0a1220, glow: [.03, .05, .1], glow2: [0, 0, 0], moon: 'pale', dens: .03 },
    street: { hemi: [0x6a7aa4, 0x1c1814, 1.5], key: [0x9ab0ff, 2.0], rim: [0x6a8aff, 1.4], fill: [0xff9050, .4], fog: 0x0a0f18, top: 0x02040a, hor: 0x141e30, glow: [.06, .09, .16], glow2: [0, 0, 0], moon: 'pale', dens: .02 },
    interior: { hemi: [0x6a5040, 0x140c08, .6], key: [0xffb070, .5], rim: [0x6a8aff, .7], fill: [0x000000, 0], fog: 0x0e0a08, top: 0x050302, hor: 0x0e0a08, glow: [0, 0, 0], glow2: [0, 0, 0], moon: 'none', dens: .01 },
    dawn: { hemi: [0x6a6a88, 0x181410, 1.0], key: [0xffb080, 1.2], rim: [0xffa060, 2.2], fill: [0x6a8aff, .4], fog: 0x1a1418, top: 0x04050c, hor: 0x5a3020, glow: [.6, .3, .08], glow2: [.55, .25, .06], moon: 'none', dens: .012 },
    titan: { hemi: [0x5a5a78, 0x141010, .95], key: [0xffa070, 1.1], rim: [0xff7a40, 2.6], fill: [0x6a8aff, .4], fog: 0x140e12, top: 0x04040a, hor: 0x3a1a14, glow: [.5, .2, .05], glow2: [.35, .12, .03], moon: 'none', dens: .01 },
    red: { hemi: [0x8a5a6a, 0x200c0a, 1.2], key: [0xffb090, 1.8], rim: [0xff4a28, 2.6], fill: [0x6f86c8, .4], fog: 0x2c0f0c, top: 0x080406, hor: 0x6a160e, glow: [.4, .06, .02], glow2: [.25, .03, .01], moon: 'red', dens: .016 },
  };
  function pal(name, k = 1, from = null) { // k ile iki palet arası geçiş
    const a = PAL[name], b = from ? PAL[from] : null;
    const mix = (x, y) => (b ? C(y).lerp(C(x), k) : C(x));
    const num = (x, y) => (b ? lerp(y, x, k) : x);
    hemi.color.copy(mix(a.hemi[0], b && b.hemi[0])); hemi.groundColor.copy(mix(a.hemi[1], b && b.hemi[1])); hemi.intensity = num(a.hemi[2], b && b.hemi[2]);
    key.color.copy(mix(a.key[0], b && b.key[0])); key.intensity = num(a.key[1], b && b.key[1]);
    rim.color.copy(mix(a.rim[0], b && b.rim[0])); rim.intensity = num(a.rim[1], b && b.rim[1]);
    fill.color.copy(mix(a.fill[0], b && b.fill[0])); fill.intensity = num(a.fill[1], b && b.fill[1]);
    scene.fog.color.copy(mix(a.fog, b && b.fog)); scene.background = scene.fog.color;
    sky.material.uniforms.top.value.copy(mix(a.top, b && b.top)); sky.material.uniforms.hor.value.copy(mix(a.hor, b && b.hor));
    const gl = b ? a.glow.map((v, i) => lerp(b.glow[i], v, k)) : a.glow; sky.material.uniforms.glow.value.setRGB(...gl);
    const g2 = b ? a.glow2.map((v, i) => lerp(b.glow2[i], v, k)) : a.glow2; sky.material.uniforms.glow2.value.setRGB(...g2);
    moon.visible = (k > .5 ? a.moon : (b ? b.moon : a.moon)) !== 'none';
    const mm = k > .5 || !b ? a.moon : b.moon;
    moon.material.map = mm === 'red' ? moonRed : moonPale;
    moon.scale.setScalar(mm === 'red' ? 120 : 60);
    return num(a.dens, b && b.dens);
  }

  // ---------------------------------------------------------------- şehir seti
  const city = new THREE.Group(); scene.add(city);
  const wetTex = TEX.asphalt.clone(); wetTex.needsUpdate = true; wetTex.repeat.set(40, 40);
  const road = new THREE.Mesh(new THREE.PlaneGeometry(600, 600), new THREE.MeshStandardMaterial({ map: wetTex, color: 0x8c94a4, roughness: .32, metalness: .25 }));
  road.rotation.x = -PI / 2; road.receiveShadow = true; city.add(road);
  for (const s of [-1, 1]) { const sw = mk(gBox(3, .16, 360), M(0x3a3c42, { r: .6, m: .1 }), s * 7.5, .08, -60, city); sw.castShadow = false; }
  // su birikintileri
  { const R = rng(5); for (let i = 0; i < 60; i++) { const p = mk(gCyl(1, 1, .01, 20), M(0x05070c, { r: .04, m: .85 }), (R() - .5) * 11, .012, 60 - R() * 260, city, false); p.scale.set(.6 + R() * 1.8, 1, .4 + R() * 1.2); p.receiveShadow = true; } }

  const LIT = []; // {mat, z, base}: elektrik kesintisinde sönen her şey
  const BO = { t0: 10.3, z0: -230, speed: 120 }; // hikâye zamanı (sn): ışık dalgası -z'den +z'ye
  const offAt = z => BO.t0 + (z - BO.z0) / BO.speed;
  function litMat(color, emissive, ei, z) { const m = new THREE.MeshStandardMaterial({ color, emissive, emissiveIntensity: ei, roughness: .6 }); LIT.push({ mat: m, z, base: ei }); return m; }
  const BUILD = [];
  {
    const R = rng(77);
    const winTex = TEX.win;
    for (let z = 96; z > -232; z -= 13) {
      for (const s of [-1, 1]) {
        if (z < -32 && z > -46) continue; // ara sokak
        const d = 10 + R() * 8, h = 12 + R() * 34, w = 12.2;
        const mat = new THREE.MeshStandardMaterial({ color: 0x1a1c24, roughness: .9, map: winTex[(R() * 3) | 0], emissiveMap: null, emissive: 0xffc890, emissiveIntensity: 0 });
        mat.emissiveMap = mat.map;
        LIT.push({ mat, z, base: .85 });
        const b = new THREE.Mesh(gBox(1, 1, 1), mat); b.scale.set(d, h, w); b.position.set(s * (9 + d / 2), h / 2, z); city.add(b);
        BUILD.push({ x: s * (9 + d / 2), z, h, d, s });
        // dükkân tabelası
        if (R() < .6 && !(s < 0 && Math.abs(z + 14) < 7) && !(s > 0 && Math.abs(z + 14) < 7)) {
          const sc = [0xff9a40, 0x40c0ff, 0xff4a8a, 0xffe070][(R() * 4) | 0];
          const sg = new THREE.Mesh(gBox(.15, .7, 5 + R() * 3), litMat(0x111111, sc, 2.2, z)); sg.position.set(s * 9.02, 3.6, z + (R() - .5) * 3); city.add(sg);
        }
      }
    }
  }
  // sokak lambaları
  const LAMPS = [];
  for (let z = 90; z > -230; z -= 16) for (const s of [-1, 1]) {
    if (z < -30 && z > -48) continue;
    const zz = z + (s > 0 ? 8 : 0);
    const g = new THREE.Group(); g.position.set(s * 6.6, 0, zz); city.add(g);
    mk(gCyl(.07, .1, 6, 8), M(0x23262c, { m: .7, r: .5 }), 0, 3, 0, g);
    mk(gBox(1.4, .08, .08), M(0x23262c, { m: .7, r: .5 }), -s * .65, 5.95, 0, g);
    const head = new THREE.Mesh(gBox(.5, .12, .3), litMat(0x332010, 0xffa040, 3.5, zz)); head.position.set(-s * 1.3, 5.88, 0); g.add(head);
    LAMPS.push({ pos: V(s * 6.6 - s * 1.3, 5.7, zz), z: zz });
  }
  // saat kulesi (caddenin +z ucunda)
  const clockTex = (m) => canvasTex(256, 256, (g, w) => {
    const c = w / 2;
    g.fillStyle = '#f2ead0'; g.beginPath(); g.arc(c, c, 120, 0, PI * 2); g.fill();
    g.strokeStyle = '#2a2018'; g.lineWidth = 8; g.stroke();
    for (let i = 0; i < 12; i++) { const a = i / 12 * PI * 2; g.fillStyle = '#2a2018'; g.fillRect(c + Math.sin(a) * 100 - 4, c - Math.cos(a) * 100 - 10, 8, 20); }
    const hand = (a, len, wd) => { g.save(); g.translate(c, c); g.rotate(a); g.fillStyle = '#1a1410'; g.fillRect(-wd / 2, -len, wd, len + 12); g.restore(); };
    hand((3 + m / 60) / 12 * PI * 2, 58, 12); hand(m / 60 * PI * 2, 92, 7);
    g.fillStyle = '#1a1410'; g.beginPath(); g.arc(c, c, 10, 0, PI * 2); g.fill();
  });
  const CLK = [clockTex(16), clockTex(17)];
  CLK.forEach(t => { t.wrapS = t.wrapT = THREE.ClampToEdgeWrapping; t.repeat.set(1, 1); });
  const clockMat = new THREE.MeshStandardMaterial({ map: CLK[0], emissiveMap: CLK[0], emissive: 0xfff0c0, emissiveIntensity: .8, roughness: .5 });
  LIT.push({ mat: clockMat, z: 110, base: .8 });
  {
    const g = new THREE.Group(); g.position.set(0, 0, 112); city.add(g);
    mk(gBox(9, 34, 9), M(0x2a2622, { r: .9 }), 0, 17, 0, g);
    mk(gBox(10, 1, 10), M(0x3a342e, { r: .8 }), 0, 34.5, 0, g);
    mk(gCyl(0, 6.5, 8, 4), M(0x22201e, { r: .8 }), 0, 39, 0, g).rotation.y = PI / 4;
    const face = new THREE.Mesh(new THREE.CircleGeometry(3.4, 40), clockMat); face.position.set(0, 28, -4.56); face.rotation.y = PI; g.add(face);
  }
  // apartman kapısı (sağ, z=20)
  {
    const g = new THREE.Group(); g.position.set(9, 0, 20); city.add(g);
    mk(gBox(.2, 2.6, 1.6), M(0x4a2e1e, { r: .6 }), -.1, 1.3, 0, g);
    mk(gBox(.3, .2, 2.0), M(0x2a2a2e), -.12, 2.7, 0, g);
    mk(gBox(.06, .08, .06), M(0xddddcc, { e: 0xffeeaa, ei: .6 }), -.22, 1.35, -1.0, g, false); // zil
    const pl = new THREE.Mesh(gBox(.2, .25, .2), litMat(0x332211, 0xffc070, 3, 20)); pl.position.set(-.25, 3.0, 0); g.add(pl);
    mk(gBox(1.2, .18, 2.2), M(0x4a4a50, { r: .8 }), -.6, .09, 0, g);
  }
  // kasap dükkânı (sol, z=-14): kepenk + tabela + içerisi
  const SHOP = { x: -9, z: -14 };
  const shutterTex = canvasTex(64, 256, (g, w, h) => { g.fillStyle = '#7a7f86'; g.fillRect(0, 0, w, h); for (let y = 0; y < h; y += 10) { g.fillStyle = '#4a4e54'; g.fillRect(0, y, w, 3); g.fillStyle = '#9aa0a8'; g.fillRect(0, y + 3, w, 1); } g.fillStyle = 'rgba(30,60,20,0.5)'; g.fillRect(10, 150, 40, 60); });
  shutterTex.repeat.set(1, 1);
  const shutter = new THREE.Mesh(gBox(.08, 2.8, 3.4), new THREE.MeshStandardMaterial({ map: shutterTex, roughness: .5, metalness: .6 }));
  shutter.position.set(SHOP.x + .05, 1.4, SHOP.z); shutter.castShadow = true; city.add(shutter);
  const setShutter = open => { shutter.position.y = 1.4 + open * 2.6; shutter.scale.y = 1; };
  {
    const signTex = canvasTex(512, 128, (g, w, h) => { g.fillStyle = '#e8e0d0'; g.fillRect(0, 0, w, h); g.fillStyle = '#a01818'; g.font = 'bold 92px Anton'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(L('KASAP', 'BUTCHER'), w / 2, h / 2 + 4); });
    signTex.repeat.set(1, 1);
    const sm = new THREE.MeshStandardMaterial({ map: signTex, emissiveMap: signTex, emissive: 0xffffff, emissiveIntensity: .35, roughness: .6 });
    LIT.push({ mat: sm, z: SHOP.z, base: .35 });
    const sg = new THREE.Mesh(gBox(.1, 1, 4), sm); sg.position.set(SHOP.x + .08, 3.4, SHOP.z); sg.rotation.y = 0; city.add(sg);
    sg.geometry = geo('signbox', () => { const b = new THREE.BoxGeometry(.1, 1, 4); return b; });
    // iç oda (kepenk açılınca görünür)
    const room = new THREE.Group(); room.position.set(SHOP.x - 3, 0, SHOP.z); city.add(room);
    mk(gBox(6, .1, 5), M(0x3a2a20), 0, .05, 0, room);
    mk(gBox(.2, 3.2, 5), M(0x5a4a3a), -3, 1.6, 0, room);
    mk(gBox(6, 3.2, .2), M(0x5a4a3a), 0, 1.6, -2.5, room); mk(gBox(6, 3.2, .2), M(0x5a4a3a), 0, 1.6, 2.5, room);
    mk(gBox(1.2, 1, 3), M(0xd8d0c0, { r: .4 }), -1.8, .5, 0, room);
    for (let i = 0; i < 4; i++) mk(gSph(.18, 8, 6), M(0x9a3a2a, { r: .5 }), -2.6, 2.2, -1.2 + i * .8, room).scale.y = 1.6;
  }
  // grafiti duvarı (sağ, z=-14, -x'e bakar)
  const GRAF = {};
  for (const n of [1, 7, 13, 18, 20]) {
    GRAF[n] = canvasTex(1024, 512, (g, w, h) => {
      g.clearRect(0, 0, w, h);
      const R = rng(n);
      g.font = '230px BlackOps'; g.textAlign = 'center'; g.textBaseline = 'middle';
      g.save(); g.translate(w / 2, h / 2); g.rotate(-.06);
      g.lineWidth = 26; g.strokeStyle = 'rgba(10,10,10,.85)'; g.strokeText(`${L('DALGA', 'WAVE')} ${n}`, 0, 0);
      g.fillStyle = n === 20 ? '#ff2a1a' : n >= 13 ? '#ff6a1a' : '#f0d020'; g.fillText(`${L('DALGA', 'WAVE')} ${n}`, 0, 0);
      g.restore();
      for (let i = 0; i < 26; i++) { const x = 90 + R() * 840, y = 300 + R() * 40, len = 20 + R() * 120; g.fillStyle = n === 20 ? '#c01a10' : n >= 13 ? '#d0501a' : '#c0a018'; g.fillRect(x, y, 6, len); }
    });
    GRAF[n].wrapS = GRAF[n].wrapT = THREE.ClampToEdgeWrapping; GRAF[n].repeat.set(1, 1);
  }
  const grafMat = new THREE.MeshStandardMaterial({ map: GRAF[1], transparent: true, roughness: .8, emissive: 0xffffff, emissiveMap: GRAF[1], emissiveIntensity: .12 });
  const graf = new THREE.Mesh(new THREE.PlaneGeometry(8.5, 4.25), grafMat); graf.position.set(8.97, 3, -14); graf.rotation.y = -PI / 2; city.add(graf);
  const setGraf = n => { grafMat.map = GRAF[n]; grafMat.emissiveMap = GRAF[n]; };
  // rögar
  const manhole = mk(gCyl(.45, .45, .05, 18), M(0x26282c, { m: .7, r: .5 }), 1.5, .03, 2, city);
  // park etmiş arabalar
  function car(x, z, rot, color, parent = city) {
    const g = new THREE.Group(); g.position.set(x, 0, z); g.rotation.y = rot; parent.add(g);
    const body = M(color, { r: .35, m: .5 });
    mk(gBox(1.9, .75, 4.3), body, 0, .72, 0, g); mk(gBox(1.7, .6, 2.2), body, 0, 1.38, -.2, g);
    mk(gBox(1.6, .45, 2.0), M(0x0a0c12, { r: .1, m: .6 }), 0, 1.38, -.2, g, false).scale.set(1.07, 1, 1.02);
    for (const [wx, wz] of [[-.95, 1.4], [.95, 1.4], [-.95, -1.4], [.95, -1.4]]) { const w = mk(gCyl(.36, .36, .26, 12), M(0x0b0b0b), wx, .36, wz, g); w.rotation.z = PI / 2; }
    return g;
  }
  [[-4.8, 34, .02, 0x6a1a18], [4.8, 52, 3.1, 0x1a3a5a], [-4.8, -4, .03, 0x2a2a30], [4.8, -26, 3.15, 0x5a5a20], [-4.8, -58, 0, 0x203a2a], [4.8, -72, 3.1, 0x4a1a3a]].forEach(([x, z, r, c]) => car(x, z, r, c));
  const burning = car(4.6, 9, 3.0, 0x2a2420);
  FIRES.push({ pos: V(4.6, 1.1, 7.8), s: 1, t0: 1e9, story: true }, { pos: V(4.4, 1.7, 9.4), s: .7, t0: 1e9, story: true });
  // moloz ve barikatlar (ara sokak çevresi)
  { const R = rng(31); for (let i = 0; i < 60; i++) { const x = (R() - .5) * 12, z = -40 - R() * 60; mk(gBox(.3 + R() * .7, .2 + R() * .4, .3 + R() * .7), M(0x4a4844, { r: 1, flat: true }), x, .15, z, city).rotation.y = R() * 3; } }

  // iç mekânlar (uzak setler)
  const IN_SHOP = V(-400, 0, 0), IN_GUN = V(400, 0, 0);
  const inShop = new THREE.Group(); inShop.position.copy(IN_SHOP); scene.add(inShop);
  {
    const wall = M(0x5a4636, { r: .9 }), tile = M(0xb8b0a0, { r: .5 });
    mk(gBox(10, .1, 8), M(0x2a2018, { r: .7 }), 0, -.05, 0, inShop);
    mk(gBox(10, 3.4, .2), wall, 0, 1.7, -4, inShop); mk(gBox(.2, 3.4, 8), wall, -5, 1.7, 0, inShop); mk(gBox(.2, 3.4, 8), wall, 5, 1.7, 0, inShop);
    mk(gBox(9.6, 1.4, .05), tile, 0, 1.0, -3.88, inShop);
    mk(gBox(3.5, .95, 1.1), M(0xd0c8b8, { r: .4 }), -2.6, .48, -2.6, inShop); // tezgâh
    mk(gBox(1.4, .8, 1), M(0x6a4428, { r: .6 }), -.6, .4, .8, inShop); // kütük
    mk(gBox(1.6, .08, 1), M(0x5a3a22), 2.2, .85, -1.6, inShop); for (const x of [1.6, 2.8]) for (const z of [-2, -1.2]) mk(gBox(.08, .85, .08), M(0x3a2418), x, .42, z, inShop); // masa
    // telsiz
    const radio = new THREE.Group(); radio.position.set(2.2, .89, -1.6); inShop.add(radio);
    mk(gBox(.7, .38, .3), M(0x3a3e34, { r: .6 }), 0, .19, 0, radio);
    const dial = mk(gBox(.22, .12, .02), M(0x40ff80, { e: 0x40ff80, ei: 2 }), -.12, .22, .16, radio, false);
    mk(gCyl(.005, .005, .6, 4), M(0x888888, { m: .8 }), .28, .6, 0, radio);
    inShop.userData.dial = dial;
    // pencere + panjur
    const win = new THREE.Group(); win.position.set(4.88, 1.8, -.6); inShop.add(win);
    mk(gBox(.05, 1.6, 2.2), M(0x6a90d8, { e: 0x4a70c0, ei: 1.2 }), .06, 0, 0, win, false);
    for (let i = 0; i < 12; i++) mk(gBox(.06, .05, 2.2), M(0xb8b0a0, { r: .6 }), 0, -.75 + i * .135, 0, win).rotation.z = .5;
    // mumlar
    inShop.userData.candles = [V(2.5, 1.05, -1.4), V(-2.2, 1.12, -2.5), V(-.4, .96, .7)].map(p => { mk(gCyl(.035, .035, .16, 8), M(0xf0e8d0), p.x, p.y - .08, p.z, inShop); return p; });
    for (let i = 0; i < 4; i++) { mk(gCyl(.01, .01, .5, 4), M(0x777777, { m: .9 }), -3 + i * .6, 2.9, -3.4, inShop); mk(gSph(.16, 8, 6), M(0x8a3424, { r: .5 }), -3 + i * .6, 2.45, -3.4, inShop).scale.y = 1.7; }
    for (let i = 0; i < 3; i++) mk(gBox(.6, .5, .6), M(0x5a4228, { r: .9 }), -4 + i * .7, .25, 2.8, inShop);
  }
  const inGun = new THREE.Group(); inGun.position.copy(IN_GUN); scene.add(inGun);
  const PIS = [];
  {
    const wall = M(0x2e3038, { r: .9 });
    mk(gBox(10, .1, 8), M(0x1e2026, { r: .5 }), 0, -.05, 0, inGun);
    mk(gBox(10, 3.6, .2), wall, 0, 1.8, -4, inGun); mk(gBox(.2, 3.6, 8), wall, -5, 1.8, 0, inGun); mk(gBox(.2, 3.6, 8), wall, 5, 1.8, 0, inGun);
    mk(gBox(6, 1, 1.1), M(0x3a2a20, { r: .5 }), 0, .5, -1.4, inGun); // tezgâh
    mk(gBox(6.1, .06, 1.2), M(0x8aa0b0, { r: .1, m: .3, tr: true, op: .5 }), 0, 1.03, -1.4, inGun);
    for (let y = 0; y < 3; y++) mk(gBox(7, .06, .4), M(0x4a3a2a), 0, 1.4 + y * .7, -3.7, inGun);
    const pistol = (gold = false) => {
      const g = new THREE.Group();
      const m = gold ? M(0xffc840, { m: 1, r: .2, e: 0x805000, ei: .8 }) : M(0x2a2c30, { m: .7, r: .4 });
      mk(gBox(.06, .14, .32), m, 0, .05, 0, g); mk(gBox(.05, .2, .08), m, 0, -.08, -.1, g).rotation.x = -.3;
      mk(gCyl(.018, .018, .12, 6), m, 0, .07, .2, g).rotation.x = PI / 2;
      return g;
    };
    for (let i = 0; i < 9; i++) { const p = pistol(); p.scale.setScalar(1.8); p.position.set(-3 + (i % 5) * 1.4, 1.55 + Math.floor(i / 5) * 1.4, -3.6); p.rotation.set(0, PI / 2, 0); inGun.add(p); }
    for (let i = 0; i < 2; i++) { const p = pistol(); p.scale.setScalar(2); p.position.set(-.5 + i * 1, 2.25, -3.55); p.rotation.set(0, PI / 2, 0); inGun.add(p); PIS.push(p); }
    const gp = pistol(true); gp.position.set(0, 2.25, -3.2); gp.visible = false; gp.scale.setScalar(3); inGun.add(gp); PIS.push(gp);
    for (let i = 0; i < 6; i++) mk(gBox(.5 + hash(i) * .4, .4, .4), M(0x5a4a30), -4 + i * .8, .2, 3, inGun);
  }

  // ---------------------------------------------------------------- yağmur
  const RN = 2400;
  const rg = new THREE.BufferGeometry(); const rp = new Float32Array(RN * 6); rg.setAttribute('position', new THREE.BufferAttribute(rp, 3));
  const rain = new THREE.LineSegments(rg, new THREE.LineBasicMaterial({ color: 0xb4c8e8, transparent: true, opacity: .32, depthWrite: false }));
  rain.frustumCulled = false; scene.add(rain);
  function updRain(T, on, speed = 1) {
    rain.visible = on; if (!on) return;
    const c = camera.position, box = 26, fall = 18 * speed;
    for (let i = 0; i < RN; i++) {
      const x = c.x + hash(i * 1.37) * box - box / 2, z = c.z + hash(i * 2.71) * box - box / 2;
      const y = c.y + 10 - ((T * fall + hash(i * 5.13) * 20) % 20);
      const len = .45 * Math.max(.25, speed);
      rp[i * 6] = x; rp[i * 6 + 1] = y; rp[i * 6 + 2] = z; rp[i * 6 + 3] = x + .05; rp[i * 6 + 4] = y + len; rp[i * 6 + 5] = z;
    }
    rg.attributes.position.needsUpdate = true;
    for (let i = 0; i < 90; i++) { // sıçramalar
      const ph = (T * 3 * speed + hash(i * 7.7)) % 1;
      pAdd(PNRM, c.x + hash(i * 3.3) * 16 - 8, .04 + ph * .08, c.z + hash(i * 4.4) * 16 - 8, .7, .78, .9, (1 - ph) * .35, .05 + ph * .05);
    }
  }
  // şehir ışıkları (elektrik kesintisi)
  function updLights(ST) {
    for (const l of LIT) l.mat.emissiveIntensity = ST < offAt(l.z) ? l.base : 0;
    for (const l of LAMPS) if (ST < offAt(l.z) && l.pos.distanceTo(camera.position) < 45) light(l.pos, 0xffa050, 60, 20);
  }

  // ================================================================ v3: ek çevre detayları
  const ENVX = new THREE.Group(); city.add(ENVX);
  const NEON = []; // {objs, z}: elektrik kesintisinde sönen neon/ışık efektleri
  const gradTex = (w, h, fn) => { const t = canvasTex(w, h, fn); t.wrapS = t.wrapT = THREE.ClampToEdgeWrapping; t.repeat.set(1, 1); return t; };
  const coneTex = gradTex(64, 256, (g, w, h) => { const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, 'rgba(255,255,255,0.9)'); gr.addColorStop(.6, 'rgba(255,255,255,0.25)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, w, h); const g2 = g.createLinearGradient(0, 0, w, 0); });
  const poolTex = gradTex(256, 256, (g, w) => { const gr = g.createRadialGradient(w / 2, w / 2, 0, w / 2, w / 2, w / 2); gr.addColorStop(0, 'rgba(255,255,255,.9)'); gr.addColorStop(.5, 'rgba(255,255,255,.3)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, w, w); });
  const streakTex = gradTex(64, 512, (g, w, h) => { // ıslak zemin yansıması: dikey çizgili, uzadıkça sönen
    const R = rng(3);
    for (let y = 0; y < h; y++) { const a = Math.pow(1 - y / h, 1.6) * (.55 + .45 * R()); const wd = w * (.35 + .65 * (1 - y / h)); g.fillStyle = `rgba(255,255,255,${a})`; g.fillRect((w - wd) / 2 + (R() - .5) * 4, y, wd, 1); }
  });
  const addMat = (color, map, op = 1) => new THREE.MeshBasicMaterial({ color, map, transparent: true, opacity: op, blending: THREE.AdditiveBlending, depthWrite: false, fog: true, side: THREE.DoubleSide });
  function neonTex(text, col, font = 'Anton') {
    return gradTex(1024, 256, (g, w, h) => {
      g.clearRect(0, 0, w, h); g.font = `150px ${font}`; g.textAlign = 'center'; g.textBaseline = 'middle';
      g.shadowColor = col; g.shadowBlur = 40; g.fillStyle = col; g.fillText(text, w / 2, h / 2 + 8);
      g.shadowBlur = 12; g.fillStyle = '#ffffff'; g.globalAlpha = .85; g.fillText(text, w / 2, h / 2 + 8);
    });
  }
  function neon(side, z, y, text, col, wd = 5) { // cepheye dik değil, cepheye yapışık tabela + hale + zemin yansıması
    const x = side * 8.94, c = new THREE.Color(col);
    const tx = neonTex(text, col);
    const sign = new THREE.Mesh(new THREE.PlaneGeometry(wd, wd / 4), new THREE.MeshBasicMaterial({ map: tx, transparent: true, color: new THREE.Color(1.6, 1.6, 1.6), depthWrite: false }));
    sign.position.set(x, y, z); sign.rotation.y = side < 0 ? PI / 2 : -PI / 2; ENVX.add(sign);
    const halo = new THREE.Mesh(new THREE.PlaneGeometry(wd * 1.5, wd * .7), addMat(c.clone().multiplyScalar(.35), poolTex)); halo.position.set(x - side * .05, y, z); halo.rotation.y = sign.rotation.y; ENVX.add(halo);
    const refl = new THREE.Mesh(new THREE.PlaneGeometry(wd * .8, 9), addMat(c.clone().multiplyScalar(.45), streakTex)); refl.rotation.set(-PI / 2, 0, side < 0 ? PI / 2 : -PI / 2); refl.position.set(x - side * 4.6, .03, z); ENVX.add(refl);
    NEON.push({ objs: [sign, halo, refl], z, pos: V(x - side * .6, y, z), col });
  }
  const NEONS = [[-1, 44, 4.2, 'OTEL', '#ff4a8a'], [1, 33, 3.8, 'ECZANE', '#40ff8a'], [-1, 24, 4.4, 'BÜFE 24', '#ffb040'], [1, 6, 4.4, 'KUAFÖR', '#40c8ff'],
    [-1, 4, 3.9, 'LOKANTA', '#ff6a30'], [1, -24, 4.2, 'BAKKAL', '#ffd040'], [-1, -56, 4.6, 'SİNEMA', '#d050ff'], [1, -60, 4, 'GECE KULÜBÜ', '#ff3a6a'], [-1, 62, 4.5, 'TEKEL', '#40e0ff'], [1, 70, 4, 'PİDE', '#ffa040'], [-1, -80, 4.2, 'OTOPARK', '#4a90ff'], [1, -92, 4.4, 'NARGİLE', '#ff5aa0']];
  NEONS.forEach(n => neon(...n));
  // sokak lambası ışık konisi + zemin havuzu + yansıma
  LAMPS.forEach(l => {
    const cone = new THREE.Mesh(geo('lcone', () => new THREE.CylinderGeometry(.18, 2.4, 5.6, 20, 1, true)), addMat(new THREE.Color(0xffa050).multiplyScalar(.09), coneTex)); cone.position.set(l.pos.x, l.pos.y - 2.8, l.pos.z); ENVX.add(cone);
    const pool2 = new THREE.Mesh(new THREE.PlaneGeometry(6, 6), addMat(new THREE.Color(0xff9a50).multiplyScalar(.35), poolTex)); pool2.rotation.x = -PI / 2; pool2.position.set(l.pos.x, .025, l.pos.z); ENVX.add(pool2);
    const refl = new THREE.Mesh(new THREE.PlaneGeometry(1.2, 10), addMat(new THREE.Color(0xffa860).multiplyScalar(.4), streakTex)); refl.rotation.set(-PI / 2, 0, l.pos.x > 0 ? -PI / 2 : PI / 2); refl.position.set(l.pos.x - Math.sign(l.pos.x) * 5, .03, l.pos.z); ENVX.add(refl);
    NEON.push({ objs: [cone, pool2, refl], z: l.z });
  });
  // cephe detayları: balkon, klima, tente, yangın merdiveni
  {
    const R = rng(91);
    const bal = M(0x2a2c32, { r: .7, m: .3 }), ac = M(0x8a8e92, { r: .5, m: .3 }), awn = [0x8a1a1a, 0x1a4a7a, 0x2a6a3a, 0x7a5a1a];
    for (const b of BUILD) {
      if (b.z > 90 || b.z < -110) continue;
      const fx = b.s * 9, inw = -b.s;
      for (let y = 4.2; y < b.h - 1; y += 3.3) {
        if (R() < .35) { const z = b.z + (R() - .5) * 8; mk(gBox(.9, .12, 2.4), bal, fx + inw * .45, y, z, ENVX); for (let i = 0; i < 6; i++) mk(gBox(.04, .8, .04), bal, fx + inw * .88, y + .4, z - 1.1 + i * .44, ENVX); mk(gBox(.04, .04, 2.4), bal, fx + inw * .88, y + .8, z, ENVX); }
        if (R() < .4) mk(gBox(.5, .55, .8), ac, fx + inw * .25, y - 1, b.z + (R() - .5) * 9, ENVX);
      }
      if (R() < .55) { const a = mk(gBox(1.4, .08, 4.5), M(awn[(R() * 4) | 0], { r: .8 }), fx + inw * .7, 2.9, b.z + (R() - .5) * 4, ENVX); a.rotation.z = inw * .3; }
      if (R() < .35) for (let y = 3; y < Math.min(b.h, 16); y += 3) { mk(gBox(.9, .06, 2), bal, fx + inw * .45, y, b.z + 4, ENVX); const st = mk(gBox(.06, 3.4, .06), bal, fx + inw * .85, y + 1.5, b.z + 3.2, ENVX); st.rotation.x = .5; }
      // çatı: su deposu / anten
      if (R() < .5) { const tk = mk(gCyl(1.2, 1.2, 2, 12), M(0x4a3a2e, { r: .9 }), b.x, b.h + 1.6, b.z, ENVX); for (const [dx, dz] of [[-.8, -.8], [.8, .8], [-.8, .8], [.8, -.8]]) mk(gBox(.1, 1, .1), bal, b.x + dx, b.h + .5, b.z + dz, ENVX); }
      if (R() < .4) mk(gCyl(.04, .06, 5, 6), bal, b.x + (R() - .5) * 4, b.h + 2.5, b.z + (R() - .5) * 6, ENVX);
    }
  }
  // sokak eşyaları: çöp kutusu, poşetler, yangın musluğu, babalar, yaya geçidi, trafik ışığı, otobüs durağı
  {
    const R = rng(55);
    const cw = M(0xd8d8d0, { r: .6 });
    for (const zc of [0, -48, 70]) for (let i = -3; i <= 3; i++) mk(gBox(.9, .02, 3.2), cw, i * 1.6, .015, zc, ENVX, false);
    for (let i = 0; i < 26; i++) {
      const s = R() < .5 ? -1 : 1, z = 80 - R() * 170, x = s * (6.4 + R() * 1.6);
      const k = R();
      if (k < .3) { mk(gCyl(.32, .28, .9, 12), M(0x2a5a3a, { r: .5, m: .3 }), x, .45, z, ENVX); mk(gCyl(.34, .34, .06, 12), M(0x1a3a2a), x, .92, z, ENVX); }
      else if (k < .55) for (let j = 0; j < 3; j++) mk(gSph(.28 + R() * .1, 10, 8), M(0x111214, { r: .25, m: .1 }), x + (R() - .5) * .8, .22, z + (R() - .5) * .8, ENVX).scale.y = .8;
      else if (k < .7) { mk(gCyl(.12, .14, .6, 10), M(0xb8241c, { r: .4, m: .3 }), x, .3, z, ENVX); mk(gSph(.13, 10, 8), M(0xb8241c, { r: .4, m: .3 }), x, .62, z, ENVX); }
      else for (let j = 0; j < 3; j++) mk(gCyl(.07, .07, .8, 8), M(0x3a3a3e, { m: .6, r: .4 }), s * 6.2, .4, z + j * 1.4, ENVX);
    }
    const tl = new THREE.Group(); tl.position.set(6.8, 0, -30); ENVX.add(tl);
    mk(gCyl(.08, .1, 4.4, 8), M(0x23262c, { m: .7, r: .5 }), 0, 2.2, 0, tl); mk(gBox(.36, 1, .3), M(0x1a1a1a), 0, 4.4, 0, tl);
    const red = mk(gSph(.1, 10, 8), M(0xff2010, { e: 0xff2010, ei: 4 }), 0, 4.72, -.16, tl, false);
    NEON.push({ objs: [red], z: -30 });
    const bs = new THREE.Group(); bs.position.set(-7.4, 0, 52); ENVX.add(bs);
    mk(gBox(.08, 2.4, 3), M(0x8aa0b0, { r: .05, m: .4, tr: true, op: .35 }), -.6, 1.2, 0, bs); mk(gBox(1.4, .08, 3.2), M(0x2a2c32), 0, 2.45, 0, bs);
    const adv = new THREE.Mesh(gBox(.06, 1.6, 1.1), new THREE.MeshBasicMaterial({ color: new THREE.Color(1.3, 1.2, 1.1), map: gradTex(128, 192, (g, w, h) => { const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, '#2a6aff'); gr.addColorStop(1, '#ff4a8a'); g.fillStyle = gr; g.fillRect(0, 0, w, h); g.fillStyle = '#fff'; g.font = '40px Anton'; g.textAlign = 'center'; g.fillText('YENİ', w / 2, 60); g.fillText('SEZON', w / 2, 110); }) }));
    adv.position.set(-.55, 1.3, -1.6); bs.add(adv); NEON.push({ objs: [adv], z: 52 });
  }
  // yer sisi (yavaş akan)
  const mistTex = gradTex(256, 256, (g, w) => { const R = rng(12); for (let i = 0; i < 60; i++) { const x = R() * w, y = R() * w, r = 20 + R() * 60; const gr = g.createRadialGradient(x, y, 0, x, y, r); gr.addColorStop(0, 'rgba(255,255,255,0.12)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, w, w); } });
  const MIST = [];
  for (let i = 0; i < 14; i++) { const m = new THREE.Mesh(new THREE.PlaneGeometry(26, 26), new THREE.MeshBasicMaterial({ map: mistTex, color: 0x8a9ab8, transparent: true, opacity: .5, depthWrite: false, fog: true })); m.rotation.x = -PI / 2; m.position.set((hash(i) - .5) * 10, .35 + hash(i + 3) * .6, 70 - i * 13); ENVX.add(m); MIST.push(m); }
  // bulutlar (açılış inişi)
  const cloudTex = gradTex(256, 256, (g, w) => { const R = rng(21); for (let i = 0; i < 40; i++) { const x = w / 2 + (R() - .5) * w * .6, y = w / 2 + (R() - .5) * w * .35, r = 30 + R() * 60; const gr = g.createRadialGradient(x, y, 0, x, y, r); gr.addColorStop(0, 'rgba(255,255,255,0.35)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = gr; g.fillRect(0, 0, w, w); } });
  const CLOUDS = new THREE.Group(); scene.add(CLOUDS); CLOUDS.visible = false;
  for (let i = 0; i < 46; i++) { const m = new THREE.Mesh(new THREE.PlaneGeometry(40, 26), new THREE.MeshBasicMaterial({ map: cloudTex, color: 0x5a6a8a, transparent: true, opacity: .85, depthWrite: false, fog: false })); m.position.set((hash(i + 40) - .5) * 120, 48 + hash(i + 50) * 46, 40 + hash(i + 60) * 150); m.userData.r = hash(i + 70) * 6; CLOUDS.add(m); }
  // uzak siluet (caddenin uçlarında)
  for (let i = 0; i < 30; i++) { const h = 40 + hash(i) * 90; const m = mk(gBox(14 + hash(i + 1) * 10, h, 14), new THREE.MeshStandardMaterial({ color: 0x14161c, map: TEX.win[i % 3], emissive: 0xffc890, emissiveMap: TEX.win[i % 3], emissiveIntensity: .5, roughness: .9 }), (hash(i + 2) - .5) * 160, h / 2, -260 - hash(i + 3) * 80, ENVX, false); LIT.push({ mat: m.material, z: -240, base: .5 }); }

  const updLights0 = updLights;
  updLights = function (ST) {
    updLights0(ST);
    for (const n of NEON) { const on = ST < offAt(n.z); n.objs.forEach(o => { o.visible = on; }); if (on && n.pos && n.pos.distanceTo(camera.position) < 30) light(n.pos, new THREE.Color(n.col).getHex(), 10, 9); }
  };
  function updMist(T) { MIST.forEach((m, i) => { m.position.x = (hash(i) - .5) * 10 + Math.sin(T * .05 + i) * 3; m.rotation.z = T * .01 * (i % 2 ? 1 : -1); }); }

  // ================================================================ v3: karakterler, sesler, yardımcılar
  const ENV = await (await fetch('./voices3/env.json')).json();
  window.VOICE_DIR = 'voices3';
  const TK = toonKit(A), CK = castKit(A, TK);
  const { expr, applyFace, talkAt } = TK;
  const WPN = { efe: 'slingshot', hasan: 'cleaver', zeynep: 'syringegun', can: 'drill', riza: 'rifle', miner: 'dynamite', hunter: 'scoped', boxer: 'knuckles', chemist: 'sprayer' };
  function ch(id, w = WPN[id]) { const h = CK.hero(id); h.wpn = w ? CK.weapon(w) : new THREE.Group(); h.handR.add(h.wpn); h.wpnKind = w; return h; }
  function put(h, x, z, ry = 0, y = 0) { h.g.position.set(x, y, z); h.g.rotation.y = ry; stage.add(h.g); return h; }
  function idle(h, t, k = 1) {
    resetPose(h); stance(h, t, .35 * k);
    const br = Math.sin(t * 2.1 + (h.o.seed || 0)) * .03;
    h.armL.rotation.set(.08 + br, 0, .14); h.armR.rotation.set(.08 - br, 0, -.14); h.foreL.rotation.x = -.3; h.foreR.rotation.x = -.35;
    h.torso.rotation.x += br * .5; h.head.rotation.x = -br;
    const w = h.wpnKind;
    if (['rifle', 'scoped', 'gold'].includes(w)) { h.armR.rotation.set(-.5, 0, .25); h.foreR.rotation.x = -1.0; h.armL.rotation.set(-.8, 0, -.5); h.foreL.rotation.x = -.7; h.wpn.rotation.set(1.4, 0, 0); }
    else if (w === 'knuckles') { h.armR.rotation.set(-.7, 0, .2); h.foreR.rotation.x = -1.9; h.armL.rotation.set(-.8, 0, -.2); h.foreL.rotation.x = -2.0; }
    else if (w === 'drill' || w === 'syringegun' || w === 'sprayer') { h.armR.rotation.set(-.35, 0, -.1); h.foreR.rotation.x = -.9; }
  }
  function aim(h, rec = 0) { h.armR.rotation.set(-1.45 - rec * .25, 0, .12); h.foreR.rotation.x = -.15; h.armL.rotation.set(-1.3 - rec * .2, 0, -.55); h.foreL.rotation.x = -.4; h.torso.rotation.x = -rec * .08; h.wpn.rotation.set(PI / 2, 0, 0); }
  function run(h, t, sp = 11) { resetPose(h); walk(h, t * sp, 1.3, true); h.torso.rotation.x = .22; h.armL.rotation.x *= 1.6; h.armR.rotation.x *= 1.6; h.foreL.rotation.x = h.foreR.rotation.x = -1.3; h.root.position.y += .04; }
  function holdBox(h, k = 1) { h.armL.rotation.set(-.9 * k, 0, -.25 * k); h.armR.rotation.set(-.9 * k, 0, .25 * k); h.foreL.rotation.x = h.foreR.rotation.x = -.9 * k; }
  function headTo(h, p, k = 1) { // başı dünya noktasına çevir (yalnız yaw/pitch)
    h.g.updateMatrixWorld(true); const hp = h.head.getWorldPosition(V()); const d = p.clone().sub(hp);
    const yaw = Math.atan2(d.x, d.z) - h.g.rotation.y; const y2 = Math.atan2(Math.sin(yaw), Math.cos(yaw));
    h.head.rotation.y = clamp(y2, -1.1, 1.1) * k; h.head.rotation.x = clamp(-Math.atan2(d.y, Math.hypot(d.x, d.z)), -.6, .6) * k;
  }
  function faceCam(h, dist = 1, ang = .35, dy = 0, lookDy = -.03) { // karakterin yüzüne bakan kamera
    h.g.updateMatrixWorld(true); const hp = h.head.getWorldPosition(V());
    const q = h.head.getWorldQuaternion(new THREE.Quaternion()); const fwd = V(0, 0, 1).applyQuaternion(q); fwd.y = 0; fwd.normalize(); fwd.applyAxisAngle(V(0, 1, 0), ang);
    return [hp.clone().addScaledVector(fwd, dist).add(V(0, dy, 0)), hp.clone().add(V(0, lookDy, 0))];
  }
  function mkZ2(seed, x, z, o = {}) {
    const h = CK.zombie(seed, true, o.type || 'walker'); stage.add(h.g);
    return Object.assign({ h, start: V(x, 0, z), goal: o.goal || V(0, 0, 0), speed: .9, delay: 0, stop: 1.1, death: null }, o, { h });
  }
  const crowd = (n, seed, fx, o = {}) => Array.from({ length: n }, (_, i) => { const [x, z] = fx(i, hash(i + seed), hash(i * 3 + seed)); return mkZ2(seed + i, x, z, typeof o === 'function' ? o(i) : o); });

  // altyazı metinleri
  const SUB = {
    l01: ['ELA', 'Abi… geliyor musun? Mumları yakmadım daha. Sensiz üflemem.', "Are you coming? I haven't lit the candles. I won't blow them out without you."],
    l02: ['EFE', 'Ela, saat üç! Sen niye uyumadın kız?', "Ela, it's three a.m.! Why are you still awake?"],
    l03: ['ELA', 'Doğum günüm bitmesin diye.', "So my birthday doesn't end."],
    l04: ['EFE', 'Bitmez. Son bir teslimatım var, sonra eve. Söz.', "It won't. One last delivery, then home. Promise."],
    l04s: ['EFE', 'Söz.', 'Promise.'],
    l05a: ['ELA', 'Serçe parmak sözü mü?', 'Pinky promise?'], l05b: ['EFE', 'Serçe parmak sözü.', 'Pinky promise.'],
    l06: ['EFE', 'Tamam… sen de kendi evine teslim edersin, olur biter.', "Fine… I'll just deliver it home myself."],
    l07: ['EFE', '…Ela?', '…Ela?'],
    l08: ['EFE', 'Hayır hayır hayır, bu gece olmaz, bu gece OLMAZ!', 'No, no, no, not tonight, NOT TONIGHT!'],
    l09: ['HASAN USTA', 'Isırıldın mı?', 'Were you bitten?'], l10: ['EFE', 'Ha-hayır.', 'N-no.'],
    l11: ['HASAN USTA', 'İyi. Kapının önünden çekil evlat. Bu gece uzun sürecek.', "Good. Step away from the door, kid. It's going to be a long night."],
    l12: ['CAN', 'Elektrik değil bu, şebeke tamamen gitti, trafo merkezleri, uydu, hepsi aynı anda…', "It's not a power cut, the whole grid's gone, substations, satellites, all at once…"],
    l13a: ['ZEYNEP', 'Can. Nefes al.', 'Can. Breathe.'], l13b: ['CAN', '…Alıyorum. Hızlı alıyorum.', "…I am. I'm breathing fast."],
    l14: ['TELSİZ', '…acil durum… tüm hayatta kalanlar… şafağa kadar dayanın… yirmi dalga…', '…emergency… all survivors… hold out until dawn… twenty waves…'],
    l15: ['RIZA BABA', 'Yirmi dalga. Ben bu ülkede yirmi vergi zammı atlattım, evladım.', "Twenty waves. Son, I've survived twenty tax hikes in this country."],
    lx1: ['', '', ''], lx2: ['', '', ''],
    l16: ['HASAN USTA', 'Kimin için?', "Who's it for?"],
    l17: ['EFE', 'Kardeşim. Sekiz yaşına girdi. Mumları bensiz üflemem dedi.', "My sister. She turned eight. Said she won't blow out the candles without me."],
    l18: ['HASAN USTA', 'O zaman üflesin. Seni ben götürürüm o kapıya. Şafak olunca.', "Then she will. I'll get you to that door myself. When the sun comes up."],
    l19: ['ZEYNEP', 'Kahraman olmamız gerekmiyor. Sadece işimizi yapacağız.', "We don't have to be heroes. We just do our jobs."],
    l20: ['RIZA BABA', 'İşte en sevdiğim plan.', 'My favorite kind of plan.'],
    l21a: ['HASAN USTA', 'Arkamda kalın.', 'Stay behind me.'], l21b: ['CAN', 'Önünde kalsak?', 'What if we stay in front?'], l21c: ['HASAN USTA', 'Arkamda, dedim.', 'Behind me, I said.'],
    l22a: ['EFE', 'Bunlar… sıcak.', "They're… warm."], l22b: ['CAN', 'Bu enerji. Saf enerji. Topla, topla, hepsini topla!', "It's energy. Pure energy. Grab it, grab all of it!"],
    l23: ['RIZA BABA', 'Kırk yıldır bunu bekliyordum.', "I've waited forty years for this."],
    l24: ['AVCI', 'Aşağıdakiler sizin.', 'The ones down there are yours.'], l25: ['MADENCİ', 'Kulaklarınızı kapatın!', 'Cover your ears!'],
    l26: ['BOKSÖR', 'Sırada kim var?', "Who's next?"], l27: ['KİMYAGER', 'Kimya dersi başladı.', 'Class is in session.'],
    l28: ['RIZA BABA', 'Gençler. Biraz geri çekilin.', 'Kids. Step back a little.'],
    l29a: ['CAN', 'Bu… bu yasal mı?', 'Is… is that legal?'], l29b: ['RIZA BABA', 'Kıyamet bu evladım. Her şey yasal.', "It's the apocalypse, son. Everything's legal."],
    l30a: ['ZEYNEP', 'Altı dakika. Altı dakika sonra güneş doğuyor.', 'Six minutes. Sunrise in six minutes.'], l30b: ['EFE', 'Duydun mu Ela. Altı dakika.', 'Hear that, Ela? Six minutes.'],
    l31: ['CAN', '…Yirmi dalga dediler. Bunu söylemediler.', "…They said twenty waves. They didn't say THAT."],
    l32: ['HASAN USTA', 'Sen pastayı koru. Gerisi bizde.', "You protect the cake. We've got the rest."], l33: ['EFE', 'Usta!', 'Hasan!'],
    l34: ['HASAN USTA', 'Oğlum da senin yaşındaydı. Bu sefer kapıya ben götüreceğim. Söz verdim.', "My son was your age. This time I'm getting you to that door. I promised."],
    l35a: ['HASAN USTA', 'Ne bakıyorsun… pasta ezildi mi?', 'What are you staring at… is the cake squashed?'], l35b: ['EFE', 'Ezildi usta.', "It's squashed."], l35c: ['HASAN USTA', 'Ela affeder.', 'Ela will forgive you.'],
    l36: ['TELSİZ', '…sinyali alan herkes… dalgalar durmuyor. Tekrar ediyorum, durmuyor… Hayatta kalan her grup kaç dalga dayandığını bildirsin. Yalnız değilsiniz.', "…anyone receiving this… the waves aren't stopping. I repeat, they're not stopping… Every surviving group, report how many waves you've held. You are not alone."],
    l37: ['ELA', '…abi? Abi beni duyuyor musun? Sığınaktayız… iyiyim. Mumları yakmadım daha.', "…brother? Can you hear me? We're at the shelter… I'm okay. I haven't lit the candles yet."],
    l37s: ['ELA', '…abi? Beni duyuyor musun?', '…brother? Can you hear me?'],
    l38: ['EFE', 'Seni duyuyorum fıstık. Yakma daha. Geliyorum.', "I hear you, peanut. Don't light them yet. I'm coming."],
    l39a: ['ELA', 'Serçe parmak sözü mü?', 'Pinky promise?'], l39b: ['EFE', 'Serçe parmak sözü.', 'Pinky promise.'],
    l40a: ['RIZA BABA', 'Kaçıncı dalga oluyor bu?', 'What wave is this now?'], l40b: ['EFE', 'Önemi yok. Teslimat sürüyor.', "Doesn't matter. The delivery's still on."],
  };
  const WHO_COL = { EFE: '#ffd060', ELA: '#ff9ac0', 'HASAN USTA': '#ff9a7a', ZEYNEP: '#9ad8ff', CAN: '#ffb060', 'RIZA BABA': '#c8d890', 'TELSİZ': '#7aff9a', AVCI: '#e0c090', 'MADENCİ': '#ffe070', 'BOKSÖR': '#ff7070', 'KİMYAGER': '#90ff90' };
  const vdur = id => (ENV[id] ? ENV[id].d : 1);
  let subMute = false, lastInfo = {};
  function sub(lt, t0, id) {
    if (subMute) return;
    const s = SUB[id]; if (!s || !s[1]) return;
    const t1 = t0 + Math.max(1.3, vdur(id) + .35);
    const a = smooth(t0 - .05, t0 + .12, lt) * (1 - smooth(t1 - .18, t1, lt));
    if (a <= 0) return;
    const line = L(s[1], s[2]);
    const maxW = W * (VERT ? .86 : .72);
    const y = H * (VERT ? .8 : .855);
    ctx.save(); ctx.font = `${Math.round((VERT ? 46 : 44) * U)}px Oswald`;
    // uzun satırları iki satıra böl
    const words = line.split(' '); let l1 = line, l2 = '';
    if (ctx.measureText(line).width > maxW) { let best = 1; for (let i = 1; i < words.length; i++) { const a1 = words.slice(0, i).join(' '); if (ctx.measureText(a1).width < ctx.measureText(line).width / 2 + 40 * U) best = i; } l1 = words.slice(0, best).join(' '); l2 = words.slice(best).join(' '); }
    ctx.restore();
    const sz = (VERT ? 46 : 44) * U, gap = sz * 1.2;
    const yy = l2 ? y - gap / 2 : y;
    if (s[0]) txt(L(s[0], ({ 'HASAN USTA': 'HASAN', 'RIZA BABA': 'RIZA', 'TELSİZ': 'RADIO', 'AVCI': 'HUNTER', 'MADENCİ': 'MINER', 'BOKSÖR': 'BOXER', 'KİMYAGER': 'CHEMIST' })[s[0]] || s[0]), W / 2, yy - sz * 1.05, { size: 26 * U, font: 'Oswald', color: WHO_COL[s[0]] || '#ffd060', alpha: a, sp: 16 });
    txt(l1, W / 2, yy, { size: sz, font: 'Oswald', alpha: a, maxW, sp: 1 });
    if (l2) txt(l2, W / 2, yy + gap, { size: sz, font: 'Oswald', alpha: a, maxW, sp: 1 });
  }
  function title(lt, t0, t1, text, o = {}) {
    const a = smooth(t0, t0 + .3, lt) * (1 - smooth(t1 - .3, t1, lt)); if (a <= 0) return;
    txt(text, o.x ?? W / 2, (o.y ?? .14) * H, { size: (o.size || 40) * U, font: o.font || 'Oswald', color: o.color || '#f4efe6', alpha: a, sp: o.sp ?? 14, maxW: W * .9 });
  }
  const outdoor = (ST, palName, extra = {}) => { const d = extra.palDone ? null : pal(palName); return Object.assign({ focus: V(), ember: 0, fog: d ?? .02, rain: true, ST, grade: 'night' }, extra); };
  const fov = (land, vert) => (VERT ? vert : land);
  // kısa yardımcılar
  const scooterG = () => {
    const g = new THREE.Group(); const red = M(0xc8241c, { r: .3, m: .4 }), blk = M(0x18181a, { r: .5 }), chrome = M(0xd0d4d8, { m: 1, r: .2 });
    mk(gBox(.42, .35, 1.1), red, 0, .5, -.1, g); mk(gBox(.38, .12, .62), blk, 0, .76, -.25, g); // gövde + sele
    const sh = mk(gBox(.46, .7, .12), red, 0, .78, .45, g); sh.rotation.x = -.25; // ön kalkan
    mk(gBox(.5, .06, .5), blk, 0, .34, .2, g); // ayaklık
    const st = mk(gCyl(.03, .03, .55, 8), chrome, 0, 1.0, .58, g); st.rotation.x = -.3;
    mk(gCyl(.018, .018, .7, 8), blk, 0, 1.24, .66, g).rotation.z = PI / 2;
    for (const s of [-1, 1]) mk(gSph(.035, 8, 6), chrome, s * .36, 1.26, .62, g);
    for (const [z, r] of [[-.62, .25], [.66, .23]]) { const w = mk(gCyl(r, r, .13, 16), M(0x0c0c0c, { r: .7 }), 0, r, z, g); w.rotation.z = PI / 2; mk(gCyl(r * .55, r * .55, .14, 12), chrome, 0, r, z, g).rotation.z = PI / 2; }
    const hl = mk(gCyl(.09, .09, .05, 14), M(0xffffff, { e: 0xfff4d0, ei: 6 }), 0, 1.06, .74, g, false); hl.rotation.x = PI / 2;
    mk(gBox(.22, .06, .03), M(0xff2010, { e: 0xff2010, ei: 5 }), 0, .66, -.68, g, false);
    const box = mk(gBox(.5, .42, .45), M(0xf2a41e, { r: .55 }), 0, 1.02, -.62, g); // taşıma kutusu
    mk(gBox(.51, .05, .46), M(0xe8eef0, { e: 0xaabbcc, ei: .6 }), 0, 1.1, -.62, g, false);
    const cone = new THREE.Mesh(geo('hcone', () => { const c = new THREE.CylinderGeometry(.1, 2.2, 9, 20, 1, true); c.translate(0, -4.5, 0); return c; }), addMat(new THREE.Color(0xfff0d0).multiplyScalar(.12), coneTex)); cone.position.set(0, 1.06, .76); cone.rotation.x = -PI / 2 + .12; g.add(cone);
    // telefon tutucu (Ela arıyor)
    const ph = CK.weapon('phone'); ph.position.set(0, 1.32, .6); ph.rotation.x = -.6; g.add(ph); g.userData.phone = ph;
    return g;
  };
  const callTex = gradTex(128, 256, (g, w, h) => { const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, '#2a3a6a'); gr.addColorStop(1, '#5a2a5a'); g.fillStyle = gr; g.fillRect(0, 0, w, h); g.fillStyle = '#fff'; g.font = '30px Oswald'; g.textAlign = 'center'; g.fillText('ELA', w / 2, 90); g.font = '20px Oswald'; g.fillText('♥ 03:09', w / 2, 120); g.fillStyle = '#3ad06a'; g.beginPath(); g.arc(w / 2, 200, 22, 0, 7); g.fill(); });
  const cancelTex = gradTex(128, 256, (g, w, h) => { g.fillStyle = '#14161c'; g.fillRect(0, 0, w, h); g.fillStyle = '#f2a41e'; g.fillRect(0, 0, w, 40); g.fillStyle = '#111'; g.font = '20px Oswald'; g.textAlign = 'center'; g.fillText('KURYE', w / 2, 27); g.fillStyle = '#ff4a3a'; g.font = '26px Oswald'; g.fillText('TESLİMAT', w / 2, 120); g.fillText('İPTAL', w / 2, 152); g.fillText('EDİLDİ', w / 2, 184); g.fillStyle = '#aaa'; g.font = '16px Oswald'; g.fillText('03:16', w / 2, 230); });
  const setPhone = (ph, tex) => { const sc = ph.userData.screen; sc.material = new THREE.MeshBasicMaterial({ map: tex, color: new THREE.Color(1.4, 1.4, 1.4) }); };
  function trafficCars(z0, dir, n, seed) {
    return Array.from({ length: n }, (_, i) => {
      const col = [0x8a1a18, 0x1a3a6a, 0x2a2a30, 0xd8d8d0, 0x3a5a2a][(i + seed) % 5];
      const g = car(dir > 0 ? 2.6 : -2.6, 0, dir > 0 ? 0 : PI, col, stage);
      for (const s of [-1, 1]) { mk(gBox(.3, .14, .05), M(0xffffff, { e: 0xfff4d8, ei: 5 }), s * .65, .8, 2.16, g, false); mk(gBox(.3, .12, .05), M(0xff1a10, { e: 0xff1a10, ei: 4 }), s * .65, .85, -2.16, g, false); }
      const cone = new THREE.Mesh(geo('ccone', () => { const c = new THREE.CylinderGeometry(.3, 3, 12, 16, 1, true); c.translate(0, -6, 0); return c; }), addMat(new THREE.Color(0xfff0d0).multiplyScalar(.07), coneTex)); cone.position.set(0, .8, 2.2); cone.rotation.x = -PI / 2 + .06; g.add(cone);
      return { g, z0: z0 - i * 18 * dir + hash(i + seed) * 6, dir, sp: 9 + hash(i * 7 + seed) * 4 };
    });
  }
  function updTraffic(list, t) { for (const c of list) { const z = c.z0 + c.dir * c.sp * t; c.g.position.z = z; if (Math.abs(z - camera.position.z) < 40) light(V(c.g.position.x, 1, z + c.dir * 3), 0xfff0d8, 30, 14); } }

  // titan (Kıyamet Lordu)
  function makeTitan() {
    const h = TK.makeToon({ zombie: true, seed: 66, skin: 0x6a7a58, eyeGlow: 0xa0ff30, hair: 'none', top: 0x3a4030, topMap: TK.TX.torn, pants: 0x2e2e26, pantsMap: TK.TX.torn, bulk: 1.7, belly: true, headScale: 1.15, sole: 0x2a2a24, shoes: 0x2a2a24, longSleeve: false });
    h.st.browIn = 1; h.st.open = .5; h.st.smile = -.6; applyFace(h, 0);
    const bone = M(0xd8d0b8, { r: .55 }), vein = M(0x70ff30, { e: 0x50ff20, ei: 3 });
    for (const s of [-1, 1]) { const p = mk(TK.rbox(.36, .14, .36, .25), bone, s * .36, .58, 0, h.torso); p.rotation.z = s * -.35; for (let i = 0; i < 3; i++) mk(gCyl(0, .05, .16, 6), bone, s * (.3 + i * .07), .7, -.05 + i * .05, h.torso).rotation.z = s * -.4; }
    for (let i = 0; i < 4; i++) mk(TK.rbox(.4 - i * .04, .06, .06, .3), bone, 0, .5 - i * .1, .2, h.torso);
    mk(capP(.165), bone, 0, .2, -.01, h.H).scale.set(1.05, .7, 1.1);
    for (let i = 0; i < 5; i++) mk(gCyl(0, .035, .14, 6), bone, (i - 2) * .05, .32 - Math.abs(i - 2) * .02, -.02, h.H).rotation.x = -.3;
    const R = rng(4);
    for (let i = 0; i < 18; i++) { const v = mk(gCyl(.008, .008, .2 + R() * .2, 4), vein, (R() - .5) * .45, R() * .5, (R() < .5 ? .2 : -.2), h.torso, false); v.rotation.z = (R() - .5) * 1.5; }
    for (const a of [h.armL, h.armR, h.legL, h.legR, h.foreL, h.foreR]) for (let i = 0; i < 3; i++) { const v = mk(gCyl(.008, .008, .16, 4), vein, (R() - .5) * .1, -.05 - R() * .25, .065, a, false); v.rotation.z = (R() - .5); }
    h.g.scale.setScalar(13);
    return h;
  }
  const capP = r => geo('capP' + r, () => new THREE.SphereGeometry(r, 18, 9, 0, PI * 2, 0, PI / 2));
  function titanPose(ti, t, moving = 0) { resetPose(ti); zombiePose(ti, t, moving); }

  // çatı seti (uzak): şehir siluetine bakan çatı
  const RF = V(-600, 0, 0);
  const roof = new THREE.Group(); roof.position.copy(RF); scene.add(roof);
  {
    const con = M(0x3a3a3e, { r: .9 }), dk = M(0x24262a, { r: .8 });
    mk(gBox(16, .4, 16), con, 0, -.2, 0, roof);
    for (const [x, z, w, d] of [[0, -8, 16, .4], [0, 8, 16, .4], [-8, 0, .4, 16], [8, 0, .4, 16]]) mk(gBox(w, 1.1, d), dk, x, .55, z, roof);
    const tk = new THREE.Group(); tk.position.set(-4.5, 0, 3.5); roof.add(tk); mk(gCyl(1.4, 1.4, 2.4, 16), M(0x5a4636, { r: .9 }), 0, 3.4, 0, tk); mk(gCyl(1.5, 0, .7, 16), M(0x4a3a2c), 0, 4.95, 0, tk); for (const [x, z] of [[-1, -1], [1, 1], [-1, 1], [1, -1]]) mk(gBox(.12, 2.2, .12), dk, x, 1.1, z, tk);
    mk(gBox(2.4, 2.6, 2.2), M(0x4a4a50, { r: .9 }), 4.5, 1.3, 4.5, roof); mk(gBox(.9, 1.9, .06), M(0x2a2018), 4.5, .95, 3.37, roof);
    for (let i = 0; i < 4; i++) mk(gBox(1, .8, 1.2), M(0x8a8e92, { r: .5, m: .3 }), -5 + i * 1.6, .4, -5.5, roof);
    mk(gCyl(.05, .08, 8, 6), dk, 5.5, 4, -5, roof); const bl = mk(gSph(.12, 8, 6), M(0xff2010, { e: 0xff2010, ei: 6 }), 5.5, 8.1, -5, roof, false); roof.userData.blink = bl;
    // aşağıdaki şehir ve uzak gökdelenler
    const R = rng(44);
    for (let i = 0; i < 110; i++) {
      const a = -PI / 2 + (R() - .5) * 2.6, d = 14 + R() * 150, h = 8 + R() * (d > 90 ? 70 : 26);
      const x = Math.cos(a) * d, z = Math.sin(a) * d;
      const m = new THREE.MeshStandardMaterial({ color: 0x14161c, map: TEX.win[i % 3], emissive: 0xffb070, emissiveMap: TEX.win[i % 3], emissiveIntensity: R() < .3 ? .35 : 0, roughness: .9 });
      mk(gBox(8 + R() * 10, h, 8 + R() * 10), m, x, -30 + h / 2 + (d > 90 ? 10 : 0), z, roof, false);
    }
  }
  // dünya haritası (telsiz ekranı)
  const mapCanvas = document.createElement('canvas'); mapCanvas.width = 512; mapCanvas.height = 256;
  const mapTex = new THREE.CanvasTexture(mapCanvas); mapTex.colorSpace = THREE.SRGBColorSpace;
  const LAND = [[.18, .3, .12, .12], [.28, .62, .06, .16], [.5, .28, .06, .08], [.53, .55, .08, .16], [.68, .32, .16, .12], [.82, .72, .06, .06], [.62, .5, .05, .05]];
  const DOTS = []; { const R = rng(8); while (DOTS.length < 340) { const x = R(), y = R(); if (LAND.some(([cx, cy, rx, ry]) => ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < 1)) DOTS.push([x, y, R() * 6, R()]); } }
  function drawMap(lt, t0 = 0, t1 = 3) {
    const g = mapCanvas.getContext('2d'), w = 512, h = 256;
    g.fillStyle = '#04140e'; g.fillRect(0, 0, w, h);
    g.fillStyle = 'rgba(40,120,80,0.35)';
    for (let x = 0; x < w; x += 6) for (let y = 0; y < h; y += 6) { const u = x / w, v = y / h; if (LAND.some(([cx, cy, rx, ry]) => ((u - cx) / rx) ** 2 + ((v - cy) / ry) ** 2 < 1)) g.fillRect(x, y, 3, 3); }
    const k = smooth(t0, t1, lt);
    DOTS.forEach(([x, y, p, r], i) => { if (i === 0 ? k <= 0 : r > k * k * 1.05) return; const a = .4 + .6 * Math.abs(Math.sin(lt * 3 + p)); g.fillStyle = `rgba(255,${80 + (i % 3) * 50},60,${a})`; g.beginPath(); g.arc(x * w, y * h, i === 0 ? 4 : 2.6, 0, PI * 2); g.fill(); });
    g.fillStyle = 'rgba(120,255,160,0.12)'; for (let y = 0; y < h; y += 4) g.fillRect(0, y, w, 1);
    mapTex.needsUpdate = true;
  }
  function radioSet() {
    const r = new THREE.Group();
    mk(TK.rbox(.5, .32, .16, .15), M(0x3a3e34, { r: .6 }), 0, 0, 0, r);
    const scr = new THREE.Mesh(new THREE.PlaneGeometry(.34, .17), new THREE.MeshBasicMaterial({ map: mapTex, toneMapped: false })); scr.position.set(-.04, .03, .081); r.add(scr);
    for (let i = 0; i < 2; i++) mk(gCyl(.03, .03, .03, 12), M(0x1a1a1a), .19, .07 - i * .1, .08, r).rotation.x = PI / 2;
    mk(gCyl(.006, .006, .5, 4), M(0x888888, { m: .8 }), .2, .4, 0, r);
    const led = mk(gSph(.012, 6, 5), M(0x40ff80, { e: 0x40ff80, ei: 4 }), .19, -.11, .08, r, false); r.userData.led = led;
    return r;
  }

  // ================================================================ ÇEKİMLER
  // Her çekim: d (süre), lines [[t0, sesId, konuşanAnahtarı]], enter(), update(lt, ST) -> info, overlay(lt)
  const SHOT = {};
  const SEQ = [];
  const def = (key, d, lines, o) => { SHOT[key] = Object.assign({ key, d, lines }, o); SEQ.push(key); };

  // 1 — bulutlardan iniş: neon şehir, scooter, Ela telefonda
  def('aerial', 8.6, [[1.0, 'l01', 'ela'], [6.0, 'l02', 'efe']], {
    enter() {
      const sc = this.sc = scooterG(); stage.add(sc); setPhone(sc.userData.phone, callTex);
      const h = this.h = ch('efe', null); h.g.position.set(0, -.14, -.25); sc.add(h.g); this.R = { efe: h };
      this.tr = [...trafficCars(120, -1, 4, 1), ...trafficCars(-10, 1, 4, 5)];
      cue(0, 'gen:traffic', .4); cue(3.5, 'gen:scooter', .35);
    },
    update(lt, ST) {
      CLOUDS.visible = true; CLOUDS.children.forEach(c => c.lookAt(camera.position));
      const z = 90 - lt * 7.5; this.sc.position.set(-2.4 + Math.sin(lt * .8) * .6, 0, z); this.sc.rotation.set(0, PI + Math.cos(lt * .8) * .08, Math.sin(lt * .8) * -.06);
      const h = this.h; ridePose(h, lt); expr(h, lt < 5.8 ? 'soft' : 'grin');
      updTraffic(this.tr, lt);
      light(this.sc.position.clone().add(V(0, 1.2, -3)), 0xfff0d0, 60, 14);
      const k = easeInOut(clamp(lt / 6.4));
      const cam = V(lerp(8, -.6, k), lerp(110, 2.2, easeInOut(clamp(lt / 6.6))), lerp(190, z - 4.5, k));
      const look = V(lerp(0, -2.4, k), lerp(0, 1.4, k), lerp(20, z + 1, k));
      setCam(cam, look, fov(58, 68), .85);
      updLights(ST); updMist(ST); setFocus(V(0, 0, z));
      return outdoor(ST, 'street', { focus: V(0, 0, z), fog: lerp(.006, .018, k), bloom: .85 });
    },
    overlay(lt) { title(lt, 1.2, 4.6, '03:09', { y: VERT ? .2 : .17, size: 60, font: 'Anton', sp: 20, color: '#ffd8a0' }); },
    exit() { CLOUDS.visible = false; },
  });
  function ridePose(h, t) {
    resetPose(h);
    h.legL.rotation.x = h.legR.rotation.x = -1.45; h.shinL.rotation.x = h.shinR.rotation.x = 1.35; h.legL.rotation.z = .15; h.legR.rotation.z = -.15;
    h.armL.rotation.set(-1.15, 0, -.25); h.armR.rotation.set(-1.15, 0, .25); h.foreL.rotation.x = h.foreR.rotation.x = -.35; h.torso.rotation.x = .2;
    h.head.rotation.x = -.1 + Math.sin(t * 1.3) * .03;
  }
  // 2 — sürüş, yakın plan: söz
  def('ride', 9.9, [[.3, 'l03', 'ela'], [2.4, 'l04', 'efe'], [6.5, 'l05a', 'ela'], [8.3, 'l05b', 'efe']], {
    enter() {
      const sc = this.sc = scooterG(); stage.add(sc); setPhone(sc.userData.phone, callTex);
      const h = this.h = ch('efe', null); h.g.position.set(0, -.14, -.25); sc.add(h.g); this.R = { efe: h };
      this.tr = trafficCars(70, -1, 3, 3);
      cue(0, 'gen:scooter', .45); cue(0, 'gen:traffic', .3);
    },
    update(lt, ST) {
      const z = 52 - lt * 6.5; this.sc.position.set(-2.4, 0, z); this.sc.rotation.set(0, PI, Math.sin(lt * 1.1) * .03);
      const h = this.h; ridePose(h, lt);
      if (lt < 2.3) expr(h, 'soft'); else if (lt < 6.4) expr(h, 'happy'); else expr(h, 'grin');
      h.st.gx = lt > 2.4 && lt < 6.2 ? .25 : 0; h.st.gy = -.1;
      if (lt > 8.2) { const p = smooth(8.2, 8.6, lt); h.armL.rotation.set(-1.15 - .9 * p, 0, -.25 - .3 * p); h.foreL.rotation.x = -.35 - 1.2 * p; } // serçe parmak
      updTraffic(this.tr, lt + 3);
      light(this.sc.position.clone().add(V(0, 2.5, 2.5)), 0xffa860, 4, 6); // telefon/neon yüz ışığı
      light(this.sc.position.clone().add(V(-.3, 1.5, -1.0)), 0x9ab8ff, 3, 4);
      const k = lt / 9.9;
      this.sc.updateMatrixWorld(true); let [cam, lk] = faceCam(h, lerp(2.6, 1.5, k), lerp(.55, .3, k), .05, -.12);
      setCam(cam, lk, fov(44, 56), .9);
      updLights(ST); updMist(ST); setFocus(V(-2.4, 1, z));
      return outdoor(ST, 'street', { focus: V(-2.4, 0, z), dof: { focus: cam.distanceTo(V(-2.4, 1.6, z)), ap: .004, max: .012 } });
    },
    overlay() {},
  });
  // 3 — kapıda: zil, pasta, iptal, saat kulesi 03:16
  def('door', 9.5, [[4.7, 'l06', 'efe']], {
    enter() {
      const h = this.h = put(ch('efe', null), 8.05, 20.4, PI / 2); this.R = { efe: h };
      this.cake = CK.weapon('cake'); stage.add(this.cake);
      this.ph = CK.weapon('phone'); h.handL.add(this.ph); this.ph.position.set(0, -.06, .05); this.ph.rotation.set(PI / 2 - .3, 0, 0); setPhone(this.ph, cancelTex);
      cue(.55, 'gen:doorbell', .7); cue(1.55, 'gen:doorbell', .7); cue(4.4, 'deny', .35);
    },
    update(lt, ST) {
      const h = this.h; resetPose(h); stance(h, lt, .15);
      h.armR.rotation.set(.05, 0, -.1); h.foreR.rotation.x = -.3; h.armL.rotation.set(.05, 0, .1); h.foreL.rotation.x = -.3;
      for (const [a, b2] of [[.4, 1.0], [1.4, 2.0]]) if (lt > a && lt < b2) { const p = Math.sin(clamp((lt - a) / (b2 - a)) * PI); h.armR.rotation.set(-1.35 * p, 0, -.25 * p); h.foreR.rotation.x = -.4; }
      const hold = smooth(2.2, 2.6, lt);
      this.cake.visible = hold > 0;
      if (hold > 0) { holdBox(h, hold); h.armL.rotation.x = -.7 * hold; }
      const ph = smooth(4.0, 4.3, lt);
      this.ph.visible = ph > 0;
      if (ph > 0) { h.armL.rotation.set(-.9 * ph, 0, -.45 * ph); h.foreL.rotation.x = -1.45 * ph; light(h.g.position.clone().add(V(.25, 1.55, .2)), 0x9ab8ff, 4 * ph, 3); }
      h.g.updateMatrixWorld(true);
      if (hold > 0) { const p = h.handR.getWorldPosition(V()).add(h.handL.getWorldPosition(V())).multiplyScalar(.5); this.cake.position.copy(p).add(V(.08, .02, 0)); this.cake.rotation.y = PI / 2; }
      const sigh = smooth(4.7, 5.4, lt) * (1 - smooth(6.6, 7.4, lt));
      h.torso.rotation.x += .14 * sigh; h.head.rotation.x = .25 * sigh + (lt > 2.4 && lt < 4.2 ? .45 : 0) + ph * .35 * (1 - sigh);
      expr(h, lt < 2.2 ? 'neutral' : lt < 4.3 ? 'soft' : lt < 5.5 ? 'sad' : 'smirk', 1);
      if (lt > 7.4) { h.head.rotation.y = -.5 * smooth(7.4, 8, lt); expr(h, 'soft'); }
      clockMat.map = clockMat.emissiveMap = CLK[0];
      let cam, look, f;
      if (lt < 2.2) { [cam, look] = faceCam(h, 2.8 - lt * .25, 1.35, -.2, -.3); f = fov(46, 60); }
      else if (lt < 4.2) { cam = V(7.6, 1.85, 21.6); look = this.cake.position.clone(); f = fov(34, 44); }
      else { const k = (lt - 4.2) / 5.3; [cam, look] = faceCam(h, 1.5 + k * .5, 1.2); f = fov(44, 56); }
      setCam(cam, look, f, VERT ? .95 : 1);
      updLights(ST); light(V(8.7, 2.9, 20), 0xffc070, 16, 6); updMist(ST);
      setFocus(V(7, 0, 20));
      return outdoor(ST, 'street', { focus: V(7, 0, 20), dof: lt > 2.2 && lt < 4.2 ? { focus: .4, ap: .02, max: .015 } : null });
    },
    overlay(lt) { title(lt, 4.3, 5.9, L('“TESLİMAT İPTAL EDİLDİ”', '“DELIVERY CANCELLED”'), { y: VERT ? .3 : .22, size: 34, color: '#ff7a6a' }); title(lt, 7.6, 9.4, '03:16', { y: VERT ? .2 : .16, size: 56, font: 'Anton', color: '#ffd8a0', sp: 20 }); },
  });
  // 4 — 03:17: saat, ışıkların dalga hâlinde sönmesi, telefon kararır
  def('blackout', 6.0, [[5.3, 'l07', 'efe']], {
    enter() {
      const h = this.h = put(ch('efe', null), 7.6, 21.2, PI * .9); this.R = { efe: h };
      this.ph = CK.weapon('phone'); h.handL.add(this.ph); this.ph.position.set(0, -.06, .05); this.ph.rotation.set(PI / 2 - .3, 0, 0); setPhone(this.ph, callTex);
      this.cake = CK.weapon('cake'); h.handR.add(this.cake); this.cake.position.set(-.06, -.1, .12);
      cue(.55, 'gen:tick', .9); cue(1.4, 'gen:thunks', .9); cue(3.9, 'gen:thunks', .5); cue(4.75, 'deny', .25);
    },
    update(lt, ST) {
      const h = this.h; resetPose(h); stance(h, lt, .1);
      h.armL.rotation.set(-.85, 0, -.4); h.foreL.rotation.x = -1.45; h.armR.rotation.set(-.6, 0, .3); h.foreR.rotation.x = -1.2;
      const phOn = lt < 4.75;
      this.ph.userData.screen.visible = phOn;
      if (phOn && lt > 3.6) light(h.g.position.clone().add(V(.2, 1.6, .4)), 0x9ab8ff, 5, 3);
      expr(h, lt < 4.8 ? 'worried' : 'scared'); h.head.rotation.x = lt < 4.2 ? -.25 : .1; h.head.rotation.y = lt < 4.2 ? .3 : 0;
      updLights(ST);
      clockMat.map = clockMat.emissiveMap = lt > .55 ? CLK[1] : CLK[0]; clockMat.needsUpdate = true;
      let cam, look, f, dof = null;
      if (lt < 1.3) { cam = V(1.2 + lt * .2, 27, 94 + lt * .5); look = V(0, 28, 108); f = fov(34, 44); }
      else if (lt < 4.2) { const k = (lt - 1.3) / 2.9; cam = V(5.5, 2.0 + k * .3, 25.5 + k * .4); look = V(1, 3.5, -60); f = fov(60, 76); }
      else { [cam, look] = faceCam(h, 1.25, .35); f = fov(34, 44); dof = { focus: 1.25, ap: .006, max: .01 }; }
      setCam(cam, look, f, VERT ? .95 : 1);
      setFocus(V(5, 0, 18));
      const dark = smooth(2.6, 3.9, lt);
      const d = pal('dark', dark, 'street'); updMist(ST);
      return outdoor(ST, 'dark', { palDone: true, fog: d, focus: V(5, 0, 18), dof, grade: dark > .5 ? 'dark' : 'night' });
    },
    overlay(lt) { title(lt, .15, 1.3, '03:17', { y: VERT ? .2 : .16, size: 56, font: 'Anton', color: '#ffd8a0', sp: 20 }); },
  });
  // 5 — karanlıkta gözler
  def('eyes', 5.5, [], {
    enter() {
      const h = this.h = put(ch('efe', null), 1.0, 8.0, PI * 1.0); this.R = { efe: h };
      this.cake = CK.weapon('cake'); h.handR.add(this.cake); this.cake.position.set(-.06, -.1, .12);
      this.eyes = [];
      const eg = gSph(.05, 8, 6), em = new THREE.MeshBasicMaterial({ color: new THREE.Color(7, 5, .8) });
      for (let i = 0; i < 260; i++) {
        const R = rng(i + 9); const d = i < 2 ? 0 : i < 10 ? 1 : 2;
        const x = i < 2 ? 1.5 + (i - .5) * 1.2 : (R() - .5) * 15, z = i < 2 ? -3 : -6 - R() * (d === 1 ? 14 : 60), y = 1.4 + R() * .4 - (i < 2 ? .9 : 0);
        const g = new THREE.Group(); g.position.set(x, y, z); stage.add(g);
        for (const s of [-1, 1]) { const e = new THREE.Mesh(eg, em); e.position.x = s * .07; g.add(e); }
        g.userData = { t0: i < 2 ? 1.6 + i * .15 : i < 10 ? 2.4 + R() * .5 : 3.2 + R() * 1.1 }; this.eyes.push(g);
      }
      this.zs = crowd(14, 400, (i, a, b) => [(a - .5) * 12, -8 - b * 20], i => ({ goal: V(0, 0, 10), speed: .4, stop: 6 }));
      cue(.2, 'hit_metal', .5); cue(.6, 'hit_metal', .4); cue(1.0, 'hit_metal', .55); cue(1.6, 'gen:growl', .9); cue(3.2, 'zombie_die_2', .5); cue(4.0, 'zombie_die_1', .4);
    },
    update(lt, ST) {
      const h = this.h; resetPose(h); const back = smooth(2.2, 5.5, lt);
      walk(h, lt * 3, .35 * (lt > 2.2 ? 1 : 0), false); h.g.position.z = 8 + back * 1.6; holdBox(h); h.armL.rotation.x = -1.1; h.foreL.rotation.x = -1.3; h.armR.rotation.x = -1.0;
      expr(h, lt < 2.4 ? 'worried' : 'scared'); h.st.gy = .05;
      this.eyes.forEach(e => { const a = smooth(e.userData.t0, e.userData.t0 + .25, lt); e.visible = a > 0; e.scale.setScalar(a); e.children.forEach(c => { c.scale.y = .4 + .6 * a; }); });
      this.zs.forEach(z => updZombie(z, lt));
      const mh = Math.max(0, Math.sin(lt * 26)) * (lt < 1.4 ? 1 : 0); manhole.position.y = .03 + mh * .04; manhole.rotation.z = mh * .05;
      updLights(ST);
      let cam, look, f;
      if (lt < 3.8) { cam = V(2.6, 1.0 + lt * .08, 11.0 + back); look = V(.4, 1.0, -6); f = fov(56, 72); }
      else { [cam, look] = faceCam(h, 1.3, .3); f = fov(36, 46); }
      setCam(cam, look, f, VERT ? .95 : 1); setFocus(V(1, 0, 0));
      light(V(1, 3, 12), 0x6a8aff, 6, 10);
      return outdoor(ST, 'dark', { focus: V(1, 0, 0), fog: .028, grade: 'dark', bloom: 1.1 });
    },
    overlay() {},
  });
  // 6 — kovalamaca: sapan, domino
  def('chase', 4.8, [[.6, 'l08', 'efe']], {
    enter() {
      const h = this.h = put(ch('efe'), -1, 0, 0); this.R = { efe: h };
      this.cake = CK.weapon('cake'); h.handL.add(this.cake); this.cake.position.set(.06, -.1, .1);
      this.zs = crowd(26, 500, (i, a, b) => [(a - .5) * 6, -9 - i * .9 - b * 2], i => ({ goal: V((hash(i) - .5) * 6, 0, 30), speed: 6.4, stop: 0, type: i % 5 === 0 ? 'runner' : 'walker' }));
      const lead = this.zs[0]; lead.start.set(-.6, 0, -7.2); lead.goal.set(-.6, 0, 30); lead.death = { t: 2.35, kind: 'fallfwd' };
      for (let i = 1; i < 6; i++) { const z = this.zs[i]; z.start.set(-1.2 + i * .45, 0, -8.4 - i * .8); z.goal.set(z.start.x, 0, 30); z.death = { t: 2.5 + i * .13, kind: 'fallfwd' }; }
      const stone = new THREE.Mesh(gSph(.05, 8, 6), M(0x8a8a88)); proj(2.0, 2.33, V(-1, 1.5, 0), V(-.6, 1.6, -4.0), .2, stone, {});
      cue(.0, 'gen:growl', .8); cue(1.9, 'gen:twang', .9); cue(2.35, 'hit_flesh', .8); for (let i = 1; i < 6; i++) cue(2.5 + i * .13, 'splat', .35); cue(3.2, 'zombie_die_3', .5);
    },
    update(lt, ST) {
      const h = this.h; const z = lt * 6.6 - 2; h.g.position.set(-1, 0, z);
      if (lt > 1.6 && lt < 2.5) { resetPose(h); walk(h, lt * 11, .9); h.g.rotation.y = PI * .9; h.armR.rotation.set(-1.5, 0, .1); h.foreR.rotation.x = -.1; h.armL.rotation.set(-1.4, 0, -.3); h.foreL.rotation.x = -.8; h.wpn.rotation.set(PI / 2, 0, 0); }
      else { run(h, lt); h.g.rotation.y = 0; h.armL.rotation.x = -1.1; h.foreL.rotation.x = -1.3; }
      expr(h, lt < 1.5 ? 'scared' : lt < 2.6 ? 'focus' : 'scared');
      this.zs.forEach((zz, i) => { zz.start.z += 0; updZombie(zz, lt); zz.h.g.position.z += lt * 0; });
      updLights(ST);
      const cam = V(1.6, 1.2, z + 4.2), look = V(-.8, 1.4, z - 2);
      setCam(cam, look, fov(66, 80), VERT ? .9 : 1); setFocus(V(0, 0, z));
      return outdoor(ST, 'dark', { focus: V(0, 0, z), fog: .022, grade: 'dark', fxT: lt });
    },
    overlay() {},
  });
  // 7 — kasap dükkânı: kepenk, Hasan Usta
  def('shop', 9.9, [[3.3, 'l09', 'hasan'], [4.4, 'l10', 'efe'], [5.9, 'l11', 'hasan']], {
    enter() {
      const efe = this.efe = put(ch('efe', null), -6.8, -12.6, -PI / 2); const ha = this.ha = put(ch('hasan'), -9.6, -14, PI / 2); this.R = { efe, hasan: ha };
      this.cake = CK.weapon('cake'); efe.handL.add(this.cake); this.cake.position.set(.06, -.1, .1);
      this.zs = crowd(12, 600, (i, a, b) => [-2 + a * 4, -2 - b * 6], i => ({ goal: V(-8.6, 0, -14 + (hash(i) - .5) * 3), speed: 3.5, stop: .4 }));
      cue(.9, 'hit_metal', .8); cue(1.2, 'swing', .6); cue(1.55, 'hit_metal', 1); cue(1.6, 'car_crash', .4); for (let i = 0; i < 6; i++) cue(1.9 + i * .33, 'hit_metal', .45 + hash(i) * .3); cue(2.2, 'gen:growl', .6); cue(6.0, 'gen:candle', .4);
    },
    update(lt, ST) {
      const efe = this.efe, ha = this.ha;
      // 0-1.0: koşup kepenge çarpar; 1.0-1.5: içeri çekilir; kepenk iner
      const shutOpen = lt < 1.25 ? .45 : lt < 1.55 ? .45 * (1 - (lt - 1.25) / .3) : 0;
      setShutter(shutOpen);
      if (lt < 1.0) { run(efe, lt); efe.g.position.set(-6.8 + lt * .4, 0, -4 - lt * 8.6); efe.g.rotation.y = PI; efe.armL.rotation.x = -1.1; }
      else { const k = easeInOut((lt - 1.0) / .45); efe.g.position.set(lerp(-6.4, -10.6, k), 0, -12.6 - k * 1.2); efe.g.rotation.y = lerp(PI, PI / 2, k); resetPose(efe); stance(efe, lt, .3); holdBox(efe); efe.torso.rotation.x = -.15; }
      if (lt > 1.6) efe.g.position.set(-10.6, 0, -13.8);
      if (lt > 1.6) { efe.g.rotation.y = -PI / 2; efe.head.rotation.x = .05; }
      expr(efe, lt < 4.3 ? 'scared' : lt < 5.8 ? 'worried' : 'soft');
      idle(ha, lt); ha.g.position.set(lt < 1.0 ? -9.3 : -11.6, 0, -14.4); ha.g.rotation.y = PI / 2;
      if (lt > .95 && lt < 1.5) { const p = Math.sin(clamp((lt - .95) / .55) * PI); ha.armL.rotation.set(-1.3 * p, 0, -.2); }
      const raise = smooth(1.6, 2.0, lt) * (1 - smooth(5.9, 6.4, lt));
      ha.armR.rotation.set(-2.6 * raise + .1, 0, -.2 * raise); ha.foreR.rotation.x = -.5 - .5 * raise;
      expr(ha, lt < 5.9 ? 'angry' : 'tired'); ha.st.browIn = lt < 5.9 ? .8 : .1;
      if (lt > 1.6) { ha.g.rotation.y = PI / 2; headTo(ha, efe.head.getWorldPosition(V()), .6); headTo(efe, ha.head.getWorldPosition(V()), .7); }
      ha.torso.rotation.x += Math.sin(lt * 5) * .03 * raise;
      this.zs.forEach(z => updZombie(z, lt + 1.2));
      updLights(ST);
      let cam, look, f, inside = lt > 1.55;
      if (lt < 1.55) { cam = V(-3.2, 1.5, -6.5); look = V(-8.4, 1.3, -14); f = fov(56, 70); }
      else if (lt < 4.3) { cam = V(-9.6, 1.7, -12.2); look = V(-11.1, 1.55, -14.1); f = fov(54, 66); }
      else if (lt < 5.8) { [cam, look] = faceCam(efe, 1.3, .45); f = fov(40, 50); }
      else { [cam, look] = faceCam(ha, 1.45, -.45); f = fov(40, 50); }
      setCam(cam, look, f, VERT ? .95 : 1); setFocus(V(-9, 0, -14));
      if (inside) { light(V(-12.6, 2.4, -12.4), 0xffb060, 6 + Math.sin(lt * 13) * 1, 7); light(V(-9.5, 2.6, -15.5), 0x9ab0ff, 4, 6); }
      if (lt > 1.6 && lt < 4) shutter.position.x = SHOP.x + .05 + Math.sin(lt * 40) * .02 * (1 - smooth(3, 4, lt));
      return outdoor(ST, inside ? 'interior' : 'dark', { focus: V(-9, 0, -14), fog: inside ? .01 : .024, rain: !inside, grade: inside ? 'warm' : 'dark', fxT: lt, dof: inside && lt > 4.3 ? { focus: 1.6, ap: .004, max: .01 } : null });
    },
    overlay() {},
  });
  // iç mekân yardımcısı (dükkân içi seti IN_SHOP)
  const IS = (x, z) => V(IN_SHOP.x + x, 0, IN_SHOP.z + z);
  function candleLights(lt) { inShop.userData.candles.forEach((c, i) => { const p = c.clone().add(IN_SHOP); light(p.clone().add(V(0, .1, 0)), 0xffa040, 3.2 + Math.sin(lt * 11 + i * 2) * .7 + Math.sin(lt * 23 + i) * .4, 7); pAdd(PADD, p.x, p.y + .06 + Math.sin(lt * 20 + i) * .004, p.z, 1, .7, .3, .95, .05); pAdd(PADD, p.x, p.y + .06, p.z, 1, .5, .15, .25, .22); }); }
  function shopCast(lt) {
    const can = put(ch('can'), IS(1.6, -1.3).x, IS(1.6, -1.3).z, PI * .85);
    const ze = put(ch('zeynep'), IS(-1.6, .3).x, IS(-1.6, .3).z, PI * .35);
    const ri = put(ch('riza'), IS(4.4, -.4).x, IS(4.4, -.4).z, -PI / 2);
    const ha = put(ch('hasan'), IS(-2.6, -1.4).x, IS(-2.6, -1.4).z, PI * .1);
    const efe = put(ch('efe', null), IS(-.4, 1.6).x, IS(-.4, 1.6).z, PI * .85);
    const hurt = put(CK.hero('miner'), IS(-.8, .9).x, IS(-.8, .9).z, -PI * .3); hurt.wpn = new THREE.Group();
    return { can, zeynep: ze, riza: ri, hasan: ha, efe, hurt };
  }
  function shopIdle(R, lt) {
    for (const k of ['can', 'zeynep', 'riza', 'hasan', 'efe']) idle(R[k], lt + k.length);
    // Can: telsizi söker (eğilmiş)
    const c = R.can; c.torso.rotation.x = .35; c.armL.rotation.set(-1.0, 0, -.2); c.armR.rotation.set(-1.0, 0, .2); c.foreL.rotation.x = c.foreR.rotation.x = -.6 + Math.sin(lt * 6) * .1; c.wpn.visible = false;
    // Zeynep: kol sarar
    const z = R.zeynep; z.torso.rotation.x = .25; z.armL.rotation.set(-1.1, 0, -.3); z.armR.rotation.set(-1.1 + Math.sin(lt * 4) * .2, 0, .3); z.foreL.rotation.x = -.8; z.foreR.rotation.x = -.8; z.wpn.visible = false;
    const hu = R.hurt; resetPose(hu); hu.legL.rotation.x = hu.legR.rotation.x = -1.5; hu.shinL.rotation.x = hu.shinR.rotation.x = 1.5; hu.root.position.y = -.45; hu.armL.rotation.set(-1.2, 0, .3); expr(hu, 'pain');
    // Rıza: kepenk aralığından bakar, sigara
    R.riza.st.cigLit = 0;
    R.hasan.wpn.visible = false;
  }
  // 8 — mum ışığı: Can konuşur, Zeynep sakinleştirir
  def('candle', 9.8, [[.4, 'l12', 'can'], [6.5, 'l13a', 'zeynep'], [8.0, 'l13b', 'can']], {
    enter() { this.R = shopCast(); cue(0, 'gen:candle', .5); cue(0, 'gen:rain', .15); cue(.6, 'pickup', .2); cue(2.4, 'pickup', .2); },
    update(lt) {
      const R = this.R; shopIdle(R, lt);
      expr(R.can, 'worried'); R.can.st.browUp = .5; expr(R.zeynep, lt < 6.3 ? 'focus' : 'soft'); expr(R.riza, 'tired'); expr(R.efe, 'worried'); expr(R.hasan, 'tired');
      if (lt > 6.3) { headTo(R.zeynep, R.can.head.getWorldPosition(V())); headTo(R.can, R.zeynep.head.getWorldPosition(V()), .8); }
      candleLights(lt); light(IS(4.9, -.6).add(V(0, 1.8, 0)), 0x6a8aff, 6, 6);
      inShop.userData.dial.material.emissiveIntensity = 1;
      let cam, look, f;
      const cp = R.can.head.getWorldPosition(V()), zp = R.zeynep.head.getWorldPosition(V());
      if (lt < 3.2) { const k = lt / 3.2; cam = IS(3.6 - k * .4, 2.4 - k * .3).setY(2.0 - k * .2); look = IS(1.0, -1.0).setY(1.0); f = fov(60, 74); }
      else if (lt < 6.3) { [cam, look] = faceCam(R.can, 1.1, .4); f = fov(38, 48); }
      else { [cam, look] = faceCam(R.zeynep, 1.3, .3); f = fov(40, 52); }
      setCam(cam, look, f, VERT ? .95 : 1); setFocus(IS(0, 0));
      return { rain: false, fog: .012, grade: 'warm', focus: IS(0, 0), dof: lt > 3.2 && lt < 6.3 ? { focus: 1.1, ap: .006, max: .012 } : null, palName: 'interior' };
    },
    overlay() {},
  });
  // 9 — telsiz cızırdar, herkes donar; Rıza'nın vergi şakası
  def('radio', 12.6, [[.8, 'l14', 'radio'], [8.0, 'l15', 'riza']], {
    enter() { this.R = shopCast(); cue(.1, 'gen:static', .8); cue(0, 'gen:candle', .5); cue(5, 'gen:static', .35); },
    update(lt) {
      const R = this.R; shopIdle(R, lt);
      const fr = smooth(.1, .5, lt);
      ['can', 'zeynep', 'efe', 'hasan', 'riza'].forEach(k => { expr(R[k], lt < 7.8 ? 'surprised' : 'tired', .5 + .5 * fr); headTo(R[k], IS(2.2, -1.6).setY(1.1), fr); });
      R.can.torso.rotation.x = .1;
      inShop.userData.dial.material.emissiveIntensity = .6 + Math.abs(Math.sin(lt * 17)) * .6;
      if (lt > 7.6) { const r = R.riza; headTo(r, R.can.head.getWorldPosition(V()), .5); expr(r, 'smirk'); r.st.cigLit = 0; }
      candleLights(lt); light(IS(2.2, -1.4).setY(1.2), 0x40ff80, .5 + Math.abs(Math.sin(lt * 17)) * .6, 3);
      let cam, look, f;
      if (lt < 3.4) { cam = IS(1.4, 1.4).setY(1.6); look = IS(2.2, -1.6).setY(1.05); f = fov(30, 40); }
      else if (lt < 7.8) { const k = (lt - 3.4) / 4.4; cam = IS(-1.4 + k * .6, 3.2).setY(1.75); look = IS(1, -1).setY(1.3); f = fov(62, 76); }
      else { [cam, look] = faceCam(R.riza, 1.2, .4); f = fov(40, 50); }
      setCam(cam, look, f, VERT ? .95 : 1); setFocus(IS(0, 0));
      return { rain: false, fog: .012, grade: 'warm', focus: IS(0, 0), palName: 'interior', dof: null };
    },
    overlay() {},
  });
  // 10 — gülme: gerginlik kırılır
  def('laugh', 2.6, [[.3, 'lx1', 'efe'], [1.1, 'lx2', 'zeynep']], {
    enter() { this.R = shopCast(); cue(0, 'gen:candle', .5); },
    update(lt) {
      const R = this.R; shopIdle(R, lt);
      expr(R.efe, 'grin', smooth(.2, .5, lt)); expr(R.zeynep, 'grin', smooth(1.0, 1.3, lt)); expr(R.riza, 'smirk'); expr(R.hasan, 'soft', smooth(1.5, 2.2, lt)); expr(R.can, 'worried', 1 - smooth(1.4, 2.2, lt), 'happy');
      R.efe.torso.rotation.x = Math.abs(Math.sin(lt * 14)) * .08 * smooth(.3, .5, lt);
      candleLights(lt);
      const k = lt / 2.6; setCam(IS(1.9 - k * .2, 2.9).setY(1.65), IS(-1, 0).setY(1.4), fov(58, 72), VERT ? .95 : 1); setFocus(IS(0, 0));
      return { rain: false, fog: .012, grade: 'warm', focus: IS(0, 0), palName: 'interior' };
    },
    overlay() {},
  });
  // 11 — köşede ezik pasta, Hasan Usta'nın sözü
  def('cake', 12.8, [[1.0, 'l16', 'hasan'], [2.2, 'l17', 'efe'], [7.8, 'l18', 'hasan']], {
    enter() {
      const efe = this.efe = put(ch('efe', null), IS(-3.9, 2.5).x, IS(-3.9, 2.5).z, PI * .8); const ha = this.ha = put(ch('hasan'), IS(-3.1, 2.1).x, IS(-3.1, 2.1).z, -PI * .6); this.R = { efe, hasan: ha };
      this.cake = CK.weapon('cakeopen'); this.cake.position.copy(IS(-3.55, 1.85).setY(.28)); this.cake.rotation.y = PI * .85; stage.add(this.cake); this.cake.scale.setScalar(1.15);
      cue(0, 'gen:candle', .5); cue(7.5, 'swing', .15);
    },
    update(lt) {
      const efe = this.efe, ha = this.ha;
      for (const h of [efe, ha]) { resetPose(h); h.legL.rotation.x = h.legR.rotation.x = -1.5; h.shinL.rotation.x = h.shinR.rotation.x = 1.6; h.root.position.y = -.5; h.legL.rotation.z = .2; h.legR.rotation.z = -.2; }
      efe.armL.rotation.set(-.8, 0, -.1); efe.armR.rotation.set(-.8, 0, .1); efe.foreL.rotation.x = efe.foreR.rotation.x = -.6; efe.torso.rotation.x = .3; efe.head.rotation.x = .35;
      ha.armR.rotation.set(-.6, 0, .1); ha.foreR.rotation.x = -1.0; ha.armL.rotation.set(-.2, 0, -.1); ha.torso.rotation.x = .2;
      if (lt > 2.0) headTo(efe, ha.head.getWorldPosition(V()), smooth(2.0, 2.6, lt) * (1 - smooth(4.2, 5.0, lt)));
      if (lt > 5.0) { efe.head.rotation.x = .3; }
      headTo(ha, lt < 7.4 ? this.cake.position : efe.head.getWorldPosition(V()), .8);
      const hand = smooth(9.6, 10.4, lt); if (hand > 0) { ha.armL.rotation.set(-1.25 * hand, 0, -.55 * hand); ha.foreL.rotation.x = -.35 * hand; }
      expr(efe, lt < 2.2 ? 'sad' : lt < 6.4 ? 'crying' : lt < 10.2 ? 'sad' : 'soft'); efe.st.tears = lt > 4.0 && lt < 11 ? smooth(4, 5.5, lt) * .9 : 0;
      expr(ha, lt < 7.6 ? 'soft' : 'determined', 1); if (lt > 10.6) expr(ha, 'soft');
      ha.wpn.position.set(0, 0, 0); ha.wpn.visible = true;
      candleLights(lt);
      let cam, look, f, dof;
      const ep = efe.head.getWorldPosition(V()), hp = ha.head.getWorldPosition(V());
      if (lt < 2.0) { cam = this.cake.position.clone().add(V(.5, .55, .5)); look = this.cake.position.clone(); f = fov(30, 40); dof = { focus: .85, ap: .02, max: .012 }; }
      else if (lt < 7.4) { const k = (lt - 2) / 5.4; [cam, look] = faceCam(efe, 1.05 - k * .2, .5); f = fov(34, 44); dof = { focus: 1.0 - k * .2, ap: .008, max: .012 }; }
      else { const k = (lt - 7.4) / 5.4; [cam] = faceCam(efe, 1.9 - k * .4, .9); look = hp.clone().lerp(ep, .5).add(V(0, -.05, 0)); f = fov(44, 58); dof = null; }
      setCam(cam, look, f, VERT ? .95 : 1); setFocus(IS(-3.5, 2));
      return { rain: false, fog: .012, grade: 'warm', focus: IS(-3.5, 2), palName: 'interior', dof };
    },
    overlay() {},
  });
  // 12 — hazırlık: hızlı yakın planlar
  def('prep', 8.8, [[.9, 'l19', 'zeynep'], [6.9, 'l20', 'riza']], {
    enter() {
      this.R = shopCast(); const R = this.R; { const e = R.efe; e.handR.remove(e.wpn); e.wpn = CK.weapon('slingshot'); e.handR.add(e.wpn); }
      this.cuts = [0, 1.4, 2.6, 3.8, 5.0, 6.4];
      cue(0, 'swing', .4); cue(.3, 'hit_metal', .5); cue(.7, 'hit_metal', .5); cue(1.45, 'chainsaw', .35); cue(2.65, 'pickup', .7); cue(2.8, 'shield', .5); cue(3.85, 'hit_metal', .8); cue(5.05, 'gen:twang', .7); cue(0, 'gen:candle', .4);
      burst(.25, IS(-2.6, -.9).setY(1.2), { n: 40, color: [1, .7, .3], spd: 3, grav: 6, life: .5, size: .03 }); burst(.65, IS(-2.6, -.9).setY(1.2), { n: 40, color: [1, .7, .3], spd: 3, grav: 6, life: .5, size: .03 });
    },
    update(lt) {
      const R = this.R; shopIdle(R, lt);
      for (const k of ['hasan', 'can', 'zeynep', 'riza', 'efe']) { R[k].wpn.visible = true; expr(R[k], 'determined'); }
      const c = this.cuts.findLastIndex(x => lt >= x);
      const lc = lt - this.cuts[c];
      candleLights(lt);
      let cam, look, f = fov(26, 34), dof = { focus: .5, ap: .02, max: .015 };
      const wp = k => { R[k].g.updateMatrixWorld(true); return R[k].wpn.getWorldPosition(V()); };
      if (c === 0) { const h = R.hasan; h.armR.rotation.set(-1.0, 0, .3); h.foreR.rotation.x = -.8 + Math.sin(lt * 12) * .3; const p = wp('hasan'); cam = p.clone().add(V(.35, .12, .35)); look = p; }
      else if (c === 1) { const h = R.can; h.torso.rotation.x = 0; h.armR.rotation.set(-1.4, 0, 0); h.foreR.rotation.x = -.3; h.wpn.userData.bit.rotation.y = lt * 60; const p = wp('can'); cam = p.clone().add(V(.3, .1, .45)); look = p; }
      else if (c === 2) { const h = R.zeynep; h.torso.rotation.x = 0; h.armR.rotation.set(-1.2, 0, .2); h.foreR.rotation.x = -.8; const v = h.wpn.userData.vial; v.position.y = .085 + (1 - smooth(0, .3, lc)) * .12; const p = wp('zeynep'); cam = p.clone().add(V(.35, .15, .3)); look = p; }
      else if (c === 3) { const h = R.riza; h.armR.rotation.set(-1.1, 0, .2); h.foreR.rotation.x = -.9; h.wpn.userData.bolt.position.z = .06 - Math.sin(clamp(lc / .4) * PI) * .05; const p = wp('riza'); cam = p.clone().add(V(.35, .12, -.3)); look = p; }
      else if (c === 4) { const h = R.efe; h.wpn.visible = true; h.armR.rotation.set(-1.6, 0, .1); h.foreR.rotation.x = -1.4; h.head.rotation.x = .1; expr(h, 'focus'); const b = h.wpn.userData.band; if (b) b.position.z = -lerp(0, .18, smooth(0, .6, lc)); [cam, look] = faceCam(h, .85, .25); f = fov(36, 46); dof = { focus: .85, ap: .008, max: .01 }; }
      else { cam = IS(1.2, 3.5).setY(1.6); look = IS(-.5, -.5).setY(1.3); f = fov(56, 70); dof = null; for (const k of ['hasan', 'can', 'zeynep', 'riza']) R[k].g.lookAt(IS(1.2, 3.5)); expr(R.riza, 'smirk'); R.riza.st.cigLit = 0; }
      setCam(cam, look, f, VERT ? .95 : 1); setFocus(IS(0, 0));
      return { rain: false, fog: .012, grade: 'warm', focus: IS(0, 0), palName: 'interior', dof, flashCuts: this.cuts.slice(1) };
    },
    overlay() {},
  });
  // takım yardımcıları (dış mekân)
  const TEAM5 = ['hasan', 'efe', 'zeynep', 'can', 'riza'];
  function team(ids, x0, z0, ry, gap = 1.1) { const R = {}; ids.forEach((id, i) => { R[id] = put(ch(id), x0 + (i - (ids.length - 1) / 2) * gap, z0 + Math.abs(i - (ids.length - 1) / 2) * .4, ry); }); return R; }
  // 13 — kepenk kalkar, DALGA 1
  def('out', 7.4, [[3.2, 'l21a', 'hasan'], [4.4, 'l21b', 'can'], [5.6, 'l21c', 'hasan']], {
    enter() {
      const R = this.R = team(TEAM5, -7.6, -14, PI / 2, .9);
      Object.values(R).forEach((h, i) => { h.g.position.set(-10 - i * .35, 0, -14 + (i - 2) * .75); });
      setGraf(1);
      this.zs = crowd(10, 700, (i, a, b) => [3 + a * 4, -34 - b * 5], i => ({ goal: V(-5, 0, -16), speed: .9, delay: 4.6 + hash(i) * .6, stop: 2 }));
      cue(.1, 'hit_metal', .6); cue(.2, 'gen:thunks', .4); cue(1.6, 'wave_start', .8); cue(4.8, 'gen:growl', .5);
    },
    update(lt, ST) {
      const R = this.R; setShutter(smooth(0, 1.2, lt));
      const out = smooth(.9, 3.2, lt);
      TEAM5.forEach((k, i) => { const h = R[k]; const m = out < 1 && lt > .9 ? 1 : 0; if (m) { resetPose(h); walk(h, lt * 7 + i, .8); } else idle(h, lt + i); h.g.position.set(lerp(-10 - i * .35, -6.6 + (i === 0 ? 1.2 : 0), out), 0, -14 + (i - 2) * .75); h.g.rotation.y = PI / 2 + (lt > 4 ? -.6 : 0); expr(h, 'determined'); });
      if (lt > 4.2) headTo(R.can, R.hasan.head.getWorldPosition(V()), .6);
      if (lt > 5.5) { headTo(R.hasan, R.can.head.getWorldPosition(V()), .5); expr(R.hasan, 'angry'); }
      if (lt > 4.4 && lt < 5.5) expr(R.can, 'worried');
      this.zs.forEach(z => updZombie(z, lt));
      updLights(ST);
      let cam, look, f;
      if (lt < 3.0) { cam = V(-4.2, .35, -13.2); look = V(-8.6, 1.7, -14.2); f = fov(60, 74); }
      else { const k = (lt - 3) / 4.4; cam = V(-3.4 + k * .6, 1.3, -10.6 + k); look = V(-5.6, 1.6, -15); f = fov(54, 68); }
      setCam(cam, look, f, VERT ? .92 : 1); setFocus(V(-6, 0, -14));
      light(V(-9.5, 2.2, -14), 0xffb060, 10, 6);
      return outdoor(ST, 'dark', { focus: V(-6, 0, -14), fog: .024, grade: 'night' });
    },
    overlay(lt) { if (lt > 1.4) title(lt, 1.4, 3.2, L('DALGA 1', 'WAVE 1'), { y: VERT ? .16 : .14, size: 64, font: 'Anton', color: '#f0d020', sp: 10 }); },
  });
  // 14 — kavşak savaşı: yeşil kristaller
  const gemGeo = new THREE.OctahedronGeometry(.07, 0);
  const gemMat = new THREE.MeshStandardMaterial({ color: 0x8aff7a, emissive: 0x40ff50, emissiveIntensity: 2.2, roughness: .1, flatShading: true });
  function crystals(list, t0, pos, n, collect = null, target = null) {
    for (let i = 0; i < n; i++) { const m = new THREE.Mesh(gemGeo, gemMat); m.visible = false; stage.add(m); list.push({ m, t0: t0 + i * .03, p: pos.clone(), off: V((hash(i + t0 * 9) - .5) * 1.4, 0, (hash(i * 3 + t0) - .5) * 1.4), tc: collect, target, ph: hash(i) * 6 }); }
  }
  function updCrystals(list, t) {
    for (const c of list) {
      if (t < c.t0) { c.m.visible = false; continue; }
      const u = clamp((t - c.t0) / .45);
      let p = V(c.p.x + c.off.x * u, Math.max(.1, c.p.y * (1 - u) + 1.1 * 4 * u * (1 - u)) + .04 * Math.sin(t * 4 + c.ph), c.p.z + c.off.z * u);
      let s = 1;
      if (c.tc !== null && t > c.tc) { const k = clamp((t - c.tc) / .3); p = p.lerp(c.target(t), easeIn(k)); s = 1 - k * .6; if (k >= 1) { c.m.visible = false; continue; } }
      c.m.visible = true; c.m.position.copy(p); c.m.rotation.set(t * 3 + c.ph, t * 4, 0); c.m.scale.setScalar(s);
      pAdd(PADD, p.x, p.y, p.z, .3, 1, .35, .35, .28);
    }
  }
  def('battle', 6.0, [], {
    enter() {
      const R = this.R = team(['zeynep', 'riza', 'hasan', 'can', 'efe'], 0, -36, PI, 1.6);
      R.hasan.g.position.z = -37.5;
      this.zs = crowd(16, 800, (i, a, b) => [(a - .5) * 9, -46 - b * 8], i => ({ goal: V((hash(i) - .5) * 4, 0, -36), speed: 1.3, stop: 1.6 }));
      this.gems = [];
      const kinds = ['launch', 'fall', 'fly', 'electro', 'melt'];
      this.zs.forEach((z, i) => { if (i < 11) { const t = .6 + i * .42; z.death = { t, kind: ['fly', 'fall', 'fallfwd', 'melt', 'fly'][i % 5], power: 2.5, up: 2.5 }; crystals(this.gems, t + .3, zAt(z, t, .6), 2 + (i % 3)); } });
      for (let i = 0; i < 11; i++) { const t = .6 + i * .42; cue(t - .05, ['swing_heavy', 'shot_smg', 'shot_dart', 'chainsaw', 'swing'][i % 5], .7); cue(t, 'hit_flesh', .5); cue(t + .35, 'pickup', .3); }
      for (let i = 0; i < 6; i++) { const t = 1.1 + i * .8; tracer(t, V(-1.6, 1.5, -36), V((hash(i) - .5) * 6, 1.3, -44)); flash(t, V(-1.6, 1.6, -36.5), 0xffc070, 30, .08); }
      for (let i = 0; i < 4; i++) { const t = .9 + i * 1.2; const dart = new THREE.Mesh(gSph(.05, 6, 5), M(0x6aff40, { e: 0x40ff20, ei: 3 })); proj(t, t + .25, V(-3.2, 1.5, -36), V((hash(i + 5) - .5) * 5, 1.3, -43), .1, dart, { trail: { c: [.4, 1, .3], a: .6, s: .1, add: true } }); burst(t + .25, V((hash(i + 5) - .5) * 5, 1.3, -43), { n: 30, color: [.4, 1, .3], spd: 1, grav: -1, life: 1.2, size: .4, add: false, alpha: .4, grow: 1 }); }
      for (let i = 0; i < 11; i++) { const z = this.zs[i]; burst(z.death.t, zAt(z, z.death.t, 1.2), { n: 30, color: [.3, .9, .2], spd: 4, grav: 9, life: .7, size: .06, add: false }); decal(z.death.t + .1, zAt(z, z.death.t, 0), .7); }
    },
    update(lt, ST) {
      const R = this.R; Object.values(R).forEach((h, i) => { idle(h, lt + i); expr(h, 'focus'); });
      const h = R.hasan, sw = (lt * 1.2) % 1; h.armR.rotation.set(-1.6 - Math.sin(sw * PI * 2) * .8, 0, -.6 + Math.cos(sw * PI * 2) * .8); h.torso.rotation.y = Math.sin(sw * PI * 2) * .6; expr(h, 'angry');
      aim(R.riza, Math.max(0, Math.sin(lt * 30)) * .4); R.riza.st.cigLit = 0;
      aim(R.zeynep, 0);
      const c = R.can; c.armR.rotation.set(-1.4, 0, 0); c.foreR.rotation.x = -.2; c.wpn.userData.bit.rotation.y = lt * 60; c.wpn.rotation.set(0, 0, 0);
      this.zs.forEach(z => updZombie(z, lt)); updCrystals(this.gems, lt);
      updLights(ST);
      const k = lt / 6; const cam = V(lerp(5, 2, k), lerp(1.0, 2.4, k), lerp(-31, -33, k)); setCam(cam, V(-.5, 1.2, -40), fov(64, 80), VERT ? .9 : 1); setFocus(V(0, 0, -38));
      return outdoor(ST, 'street', { focus: V(0, 0, -38), fog: .02, fxT: lt, grade: 'night' });
    },
    overlay() {},
  });
  // 15 — kristal: sıcak
  def('crystal', 6.2, [[.5, 'l22a', 'efe'], [2.6, 'l22b', 'can']], {
    enter() {
      const efe = this.efe = put(ch('efe'), 0, -38, PI); const can = this.can = put(ch('can'), .9, -37.2, PI * 1.1); this.R = { efe, can };
      this.gem = new THREE.Mesh(gemGeo, gemMat); this.gem.scale.setScalar(1.3); stage.add(this.gem);
      this.gems = []; crystals(this.gems, -1, V(-.5, .1, -39.5), 14); crystals(this.gems, -1, V(.8, .1, -40), 10);
      cue(.3, 'pickup', .6); cue(.5, 'heal', .4);
    },
    update(lt, ST) {
      const efe = this.efe, can = this.can; idle(efe, lt); idle(can, lt);
      efe.wpn.visible = false; efe.torso.rotation.x = .35; efe.head.rotation.x = .35;
      efe.armL.rotation.set(-1.25, 0, -.35); efe.foreL.rotation.x = -1.4;
      efe.g.updateMatrixWorld(true); const hp = efe.handL.getWorldPosition(V()); this.gem.position.copy(hp).add(V(0, .06, 0)); this.gem.rotation.y = lt;
      light(hp.clone().add(V(0, .1, .1)), 0x40ff60, 4, 2.5); pAdd(PADD, hp.x, hp.y + .06, hp.z, .4, 1, .5, .8, .25);
      expr(efe, 'awe'); efe.st.gy = -.4;
      const gog = smooth(2.3, 2.7, lt); can.armL.rotation.set(-2.6 * gog * (1 - smooth(2.7, 3.1, lt)), 0, -.3); can.foreL.rotation.x = -1.6 * gog;
      expr(can, lt < 2.6 ? 'awe' : 'grin'); if (lt > 3.4) { can.g.rotation.y = PI * 1.1 + Math.sin(lt * 7) * .3; }
      updCrystals(this.gems, lt + 2);
      updLights(ST);
      let cam, look, f, dof;
      const ep = efe.head.getWorldPosition(V());
      if (lt < 2.5) { cam = hp.clone().add(V(.35, .2, -.45)); look = hp.clone().lerp(ep, .35); f = fov(34, 44); dof = { focus: .55, ap: .012, max: .012 }; }
      else { [cam, look] = faceCam(can, 1.3, .35); f = fov(42, 54); dof = { focus: 1.3, ap: .006, max: .01 }; }
      setCam(cam, look, f, VERT ? .95 : 1); setFocus(V(0, 0, -38));
      return outdoor(ST, 'street', { focus: V(0, 0, -38), fog: .02, grade: 'night', dof, bloom: 1.0 });
    },
    overlay() {},
  });
  // 16 — silah dükkânı: birleştirme, altın silah
  def('gunshop', 7.0, [[5.2, 'l23', 'riza']], {
    enter() {
      const IG = IN_GUN;
      const efe = this.efe = put(ch('efe'), IG.x - .4, IG.z - .3, PI); const ri = this.ri = put(ch('riza'), IG.x + 1.3, IG.z - .1, PI * 1.15); this.R = { efe, riza: ri };
      this.gems = []; for (let k = 0; k < 2; k++) crystals(this.gems, .3 + k * .5, IG.clone().add(V(-.4, 1.4, -.9)), 12, 2.0, t => IG.clone().add(V(0, 2.25, -3.3)));
      this.gold = CK.weapon('gold'); this.gold.scale.setScalar(1.2); this.gold.visible = false; stage.add(this.gold);
      cue(.3, 'pickup', .5); cue(.8, 'pickup', .5); cue(2.0, 'shield', .7); cue(2.5, 'level_up', .9); cue(2.9, 'combo', .8); cue(4.6, 'buy', .6);
      burst(2.8, IG.clone().add(V(0, 2.25, -3.3)), { n: 120, color: [1, .85, .4], spd: 4, grav: 2, life: 1.2, size: .05 });
    },
    update(lt) {
      const IG = IN_GUN, efe = this.efe, ri = this.ri; idle(efe, lt); idle(ri, lt);
      efe.wpn.visible = false;
      if (lt < 1.4) { efe.armL.rotation.set(-1.3, 0, -.2); efe.armR.rotation.set(-1.3, 0, .2); efe.foreL.rotation.x = efe.foreR.rotation.x = -.4 - Math.sin(lt * 8) * .2; }
      expr(efe, lt < 2.2 ? 'focus' : 'awe'); headTo(efe, IG.clone().add(V(0, 2.25, -3.3)), .8);
      const sh = smooth(2.0, 2.8, lt);
      PIS[0].visible = PIS[1].visible = lt < 2.8; PIS[2].visible = false;
      PIS[0].position.x = -.5 + sh * .5 + Math.sin(lt * 60) * .015 * sh; PIS[1].position.x = .5 - sh * .5 + Math.cos(lt * 60) * .015 * sh;
      const g = this.gold; g.visible = lt > 2.8;
      if (lt < 4.5) { g.position.copy(IG.clone().add(V(0, 2.25 + Math.sin(lt * 3) * .03, -3.3))); g.rotation.set(0, PI / 2 + lt * .8, 0); }
      else { ri.g.updateMatrixWorld(true); g.position.copy(ri.handR.getWorldPosition(V())); g.quaternion.copy(ri.handR.getWorldQuaternion(new THREE.Quaternion())); g.rotateX(PI / 2); }
      const grab = smooth(4.0, 4.5, lt);
      ri.armR.rotation.set(-1.3 * grab - .1, 0, .1); ri.foreR.rotation.x = -.6 * grab; ri.wpn.visible = false;
      if (lt > 4.5) { ri.armR.rotation.set(-1.1 + Math.sin(lt * 3) * .08, 0, .3); ri.foreR.rotation.x = -1.0; headTo(ri, g.position, .8); }
      expr(ri, lt < 4.4 ? 'awe' : 'smirk'); ri.st.cigLit = 0;
      if (lt > 2.8) light(g.position.clone().add(V(0, .2, .6)), 0xffc050, 4.5, 5);
      light(IG.clone().add(V(-.4, 1.4, -.9)), 0x40ff60, 6, 4);
      light(IG.clone().add(V(0, 3, 1)), 0x8aa0c0, 4, 8);
      updCrystals(this.gems, lt);
      let cam, look, f;
      if (lt < 4.3) { const k = lt / 4.3; cam = IG.clone().add(V(.9 - k * .4, 1.9, -.6 - k * 1.2)); look = IG.clone().add(V(0, 2.1, -3.3)); f = fov(48, 60); }
      else { [cam, look] = faceCam(ri, 1.3, .45, -.1, -.15); f = fov(42, 54); }
      setCam(cam, look, f, VERT ? .95 : 1); setFocus(IG);
      return { rain: false, fog: .01, grade: lt > 2.8 ? 'gold' : 'warm', focus: IG, palName: 'interior', bloom: .6 };
    },
    overlay() {},
  });
  // 17 — montaj 1: dalga 7 → 13, avcı çatıdan
  def('hunter', 5.4, [[3.4, 'l24', 'avci']], {
    enter() {
      const hu = this.hu = put(ch('hunter'), -6.3, -22, PI * .75, 9.6); this.R = { hunter: hu };
      this.zs = crowd(18, 900, (i, a, b) => [(a - .5) * 8, -18 - b * 16], i => ({ goal: V(0, 0, 0), speed: 1.2, stop: 0 }));
      const t = 2.35; [0, 1, 2].forEach(i => { this.zs[i].start.set(-.5 + i * .3, 0, -26 - i * 1.4); this.zs[i].goal.set(-.5 + i * .3, 0, 0); this.zs[i].death = { t: t + i * .03, kind: 'fall' }; burst(t + i * .03, V(-.5 + i * .3, 1.5, -26 - i * 1.4 + t * 1.2), { n: 30, color: [.3, .9, .2], spd: 3, grav: 9, life: .6, size: .06, add: false }); });
      tracer(t, V(-5.6, 11.4, -22.4), V(.4, .2, -31));
      setGraf(7);
      cue(.1, 'wave_start', .6); cue(2.3, 'shot_sniper', 1); cue(2.4, 'hit_flesh', .6);
    },
    update(lt, ST) {
      const hu = this.hu; idle(hu, lt);
      if (lt > 1.4 && lt < 3.0) { aim(hu); hu.wpn.rotation.set(PI / 2, 0, 0); expr(hu, 'focus'); } else expr(hu, 'smirk');
      setGraf(lt < 1.2 ? 7 : 13);
      this.zs.forEach(z => updZombie(z, lt));
      updLights(ST);
      let cam, look, f;
      if (lt < 1.2) { cam = V(4.4, 2.8, -12); look = V(8.9, 3, -14); f = fov(56, 70); }
      else if (lt < 3.1) { cam = V(-6.0, 12.3, -21.2); look = V(-1, 1, -30); f = fov(46, 60); }
      else { [cam, look] = faceCam(hu, 1.5, .5, -.2); f = fov(42, 54); }
      setCam(cam, look, f, VERT ? .95 : 1); setFocus(V(-2, 0, -24));
      return outdoor(ST, 'street', { focus: V(-2, 0, -24), fog: .02, fxT: lt, grade: 'night' });
    },
    overlay(lt) { if (lt < 1.2) title(lt, .05, 1.2, L('DALGA 7', 'WAVE 7'), { y: .14, size: 60, font: 'Anton', color: '#f0d020' }); else if (lt < 2.2) title(lt, 1.2, 2.2, L('DALGA 13', 'WAVE 13'), { y: .14, size: 60, font: 'Anton', color: '#ff6a1a' }); },
  });
  // 18 — montaj 2: madenci, boksör, kimyager (dalga 18)
  def('montage', 8.2, [[.3, 'l25', 'miner'], [4.0, 'l26', 'boxer'], [6.2, 'l27', 'chemist']], {
    enter() {
      const mi = this.mi = put(ch('miner'), 2, -50, PI); const bo = this.bo = put(ch('boxer'), -1.5, -62, PI); const chm = this.chm = put(ch('chemist'), 1.5, -74, PI); this.R = { miner: mi, boxer: bo, chemist: chm };
      this.zs1 = crowd(14, 1000, (i, a, b) => [(a - .5) * 6, -57 - b * 6], i => ({ goal: V(2, 0, -50), speed: .8, stop: 2 }));
      this.zs1.forEach((z, i) => { z.death = { t: 2.7, kind: 'fly', power: 4 + hash(i) * 3, up: 4 + hash(i + 2) * 3, dir: V((hash(i) - .5), 0, -1) }; });
      const dyn = CK.weapon('dynamite'); dyn.scale.setScalar(1.6); proj(1.3, 2.6, V(2.2, 1.6, -50.5), V(1.6, .2, -60), 1.2, dyn, { spin: 5 });
      boom(2.65, V(1.6, .6, -60), 2.6, {});
      this.zb = mkZ2(1100, -1.5, -63.6, { goal: V(-1.5, 0, -62), speed: .1, stop: 2 }); this.zb.death = { t: 4.4, kind: 'launch', power: 2, up: 9, dir: V(0, 0, -1) };
      this.zs3 = crowd(8, 1200, (i, a, b) => [1.5 + (a - .5) * 4, -77 - b * 4], i => ({ goal: V(1.5, 0, -74), speed: .6, stop: 1.6 }));
      this.zs3.forEach((z, i) => { z.death = { t: 6.9 + i * .08, kind: 'melt' }; });
      for (let i = 0; i < 4; i++) burst(6.3 + i * .15, V(1.5, 1.3, -75), { n: 50, color: [.4, 1, .25], spd: 5, grav: 1, life: 1.2, size: .35, add: false, alpha: .45, grow: 1.2, dir: V(0, .1, -1), spread: .5 });
      setGraf(18);
      cue(.0, 'wave_start', .6); cue(1.3, 'throw', .8); cue(4.35, 'swing_heavy', 1); cue(4.4, 'crit', .9); cue(6.3, 'flame', .7); cue(6.9, 'splat', .6);
    },
    update(lt, ST) {
      const mi = this.mi, bo = this.bo, chm = this.chm;
      idle(mi, lt); idle(bo, lt); idle(chm, lt);
      mi.wpn.visible = lt < 1.25; if (lt > .8 && lt < 1.6) { const p = clamp((lt - .9) / .4); mi.armR.rotation.set(lerp(.5, -2.4, easeIn(p)), 0, -.2); }
      expr(mi, lt < 2 ? 'grin' : 'smirk'); mi.g.userData.lampLens && (mi.g.userData.lampLens.material.emissiveIntensity = 6);
      light(mi.head.getWorldPosition(V()).add(V(0, .2, -.6)), 0xfff0c0, 18, 10);
      if (lt > 4.1 && lt < 4.7) { const p = clamp((lt - 4.1) / .3); bo.armR.rotation.set(lerp(-.7, -3.0, easeOut(p)), 0, .2); bo.foreR.rotation.x = lerp(-1.9, -.4, p); }
      expr(bo, lt < 4.6 ? 'focus' : 'smirk', 1); if (lt > 4.8 && lt < 5.2) bo.st.forceClose = 1; else bo.st.forceClose = undefined;
      if (lt > 4.8 && lt < 5.25) { bo.st.lid = 0; bo.lidsU[1].rotation.x = 1.35; }
      if (lt > 6.1 && lt < 7.6) { aim(chm); chm.wpn.rotation.set(PI / 2, 0, 0); }
      this.zs1.forEach(z => updZombie(z, lt)); updZombie(this.zb, lt); this.zs3.forEach(z => updZombie(z, lt));
      updLights(ST);
      let cam, look, f;
      if (lt < 3.6) { const k = lt / 3.6; cam = V(3.6, 1.6, -47 - k); look = V(1.5, 1.3, -56); f = fov(56, 72); }
      else if (lt < 5.9) { [cam, look] = faceCam(bo, 2.2, .6, -.3); look.y -= .3; f = fov(52, 66); }
      else { cam = V(3.4, 1.5, -71); look = V(1, 1.4, -76); f = fov(56, 70); }
      setCam(cam, look, f, VERT ? .95 : 1); setFocus(V(1, 0, -60));
      return outdoor(ST, 'street', { focus: V(1, 0, -60), fog: .02, fxT: lt, ember: lt > 2.6 && lt < 4 ? 80 : 0 });
    },
    overlay(lt) { title(lt, .05, 1.6, L('DALGA 18', 'WAVE 18'), { y: .14, size: 60, font: 'Anton', color: '#ff6a1a' }); },
  });
  // 19 — Rıza Baba'nın anı
  def('riza', 11.8, [[1.4, 'l28', 'riza'], [7.2, 'l29a', 'can'], [9.2, 'l29b', 'riza']], {
    enter() {
      const ri = this.ri = put(ch('riza', 'gold'), 0, -90, PI); const can = this.can = put(ch('can'), 3.2, -86.5, PI * .8); const efe = put(ch('efe'), 4.2, -86, PI * .85); this.R = { riza: ri, can, efe };
      this.zs = crowd(30, 1300, (i, a, b) => { const an = (i / 30) * PI * 2; const r = 5 + b * 4; return [Math.cos(an) * r, -90 + Math.sin(an) * r]; }, i => ({ goal: V(0, 0, -90), speed: .7, stop: 1.6 }));
      // ağır çekim 4.0–7.0 arası 0.25x
      const tw = this.tw = lt => (lt < 4 ? lt : lt < 7 ? 4 + (lt - 4) * .25 : 4.75 + (lt - 7));
      this.zs.forEach((z, i) => { const t = 4.05 + (i / 30) * .65; z.death = { t, kind: 'fly', power: 3 + hash(i) * 2, up: 2 + hash(i + 1) * 2 }; });
      this.cas = []; for (let i = 0; i < 60; i++) { const m = mk(gCyl(.012, .012, .05, 6), M(0xffc840, { m: 1, r: .2, e: 0x806020, ei: .5 }), 0, 0, 0, stage, false); m.visible = false; this.cas.push(m); }
      for (let i = 0; i < 26; i++) { const t = 4.0 + i * .028; const a = (i / 26) * PI * 2; tracer(t, V(0, 1.4, -90), V(Math.cos(a) * 7, 1.2, -90 + Math.sin(a) * 7), [1, .5, .3]); }
      for (let i = 0; i < 30; i++) { const z = this.zs[i]; burst(z.death.t, zAt(z, z.death.t, 1.2), { n: 14, color: [.3, .9, .2], spd: 3, grav: 9, life: .6, size: .05, add: false }); }
      cue(.3, 'gen:growl', .6); cue(1.0, 'gen:heart', .8); cue(3.3, 'ulti', 1); cue(3.4, 'pickup', .3);
      cue(4.0, 'shot_smg', 1); cue(4.15, 'shot_smg', .9); cue(4.3, 'shot_smg', .8); cue(4.45, 'shot_smg', .6); cue(4.6, 'shot_smg', .5); cue(4.7, 'zombie_die_1', .5);
    },
    update(lt, ST) {
      const tw = this.tw(lt), ri = this.ri;
      idle(ri, lt);
      if (lt > 3.6 && tw < 4.75) { aim(ri, Math.max(0, Math.sin(lt * 40)) * .35); ri.g.rotation.y = PI + (tw - 4) * 8; ri.wpn.rotation.set(PI / 2, 0, 0); }
      if (lt > 2.6 && lt < 3.4) { ri.armL.rotation.set(-1.6, 0, -.4); ri.foreL.rotation.x = -1.6; }
      ri.st.cigLit = lt > 3.0 ? 1 : 0;
      expr(ri, lt < 1.3 ? 'tired' : lt < 4 ? 'focus' : lt < 9 ? 'smirk' : 'smirk');
      // kırmızı gözler (öfke)
      const rage = smooth(.6, 1.4, lt) * (1 - smooth(7.2, 8.0, lt));
      ri.eyes.forEach(e => { e.children[0].material = rage > .3 ? M(0xff2a10, { e: 0xff2a10, ei: 4 }) : ri._irisM || (ri._irisM = e.children[0].material); });
      if (rage > .3) light(ri.head.getWorldPosition(V()).add(V(0, 0, -.3)), 0xff3010, 6 * rage, 3);
      this.zs.forEach(z => updZombie(z, tw));
      ['can', 'efe'].forEach(k => { const h = this.R[k]; idle(h, lt); expr(h, lt < 7 ? 'scared' : 'surprised'); });
      this.R.can.st.open = lt > 6.8 && lt < 7.2 ? .6 : this.R.can.st.open;
      // kovanlar
      this.cas.forEach((c, i) => { const t0 = 4.0 + i * .012; const tt = tw - t0; c.visible = tt > 0 && tt < 1.4; if (!c.visible) return; c.position.set(.25 + tt * (1 + hash(i)), 1.4 + tt * 2.2 - tt * tt * 4.9 * .5, -90 + (hash(i + 3) - .5) * tt); c.rotation.set(tt * 14, tt * 9, 0); });
      if (tw > 4 && tw < 4.75) { flash(0, V(0, 1.4, -89.5), 0xffa040, 0, 0); light(V(0, 1.5, -89.6), 0xffa040, 12 + Math.sin(lt * 80) * 5, 10); }
      updLights(ST);
      let cam, look, f;
      if (lt < 3.6) { const k = lt / 3.6; [cam, look] = faceCam(ri, 1.4 - k * .35, .3); f = fov(38, 48); }
      else if (lt < 7) { const k = (lt - 3.6) / 3.4; cam = V(Math.cos(k * 2 + 1) * 3.2, 1.2, -90 + Math.sin(k * 2 + 1) * 3.2); look = V(0, 1.4, -90); f = fov(58, 72); }
      else if (lt < 9.1) { [cam, look] = faceCam(this.R.can, 1.2, .3); f = fov(38, 48); }
      else { [cam, look] = faceCam(ri, 1.4, -.4); f = fov(40, 50); }
      setCam(cam, look, f, VERT ? .95 : 1); setFocus(V(0, 0, -90));
      return outdoor(ST, 'street', { focus: V(0, 0, -90), fog: .02, fxT: tw, rainSpeed: lt > 4 && lt < 7 ? .25 : 1, grade: rage > .5 ? 'red' : 'night', ember: 40, sat: rage > .5 ? 1.15 : undefined });
    },
    overlay(lt) { if (lt > 3.3 && lt < 4.4) title(lt, 3.3, 4.4, L('ÖFKE MODU', 'RAGE MODE'), { y: .16, size: 64, font: 'Anton', color: '#ff3a2a', sp: 8 }); },
  });
  // 20 — çatı: dalga 20, şafak yerine titan
  def('roof', 12.2, [[.6, 'l30a', 'zeynep'], [3.9, 'l30b', 'efe'], [9.2, 'l31', 'can']], {
    enter() {
      const R = this.R = {};
      [['zeynep', -1.4, 3.0], ['efe', -.2, 3.6], ['can', 1.1, 3.2], ['hasan', 2.4, 3.8], ['riza', -2.7, 3.7]].forEach(([id, x, z]) => { R[id] = put(ch(id), RF.x + x, RF.z + z - 9, PI); });
      this.cake = CK.weapon('cake'); R.efe.handL.add(this.cake); this.cake.position.set(.06, -.1, .1);
      this.ti = makeTitan(); this.ti.g.position.copy(RF).add(V(6, -60, -170)); stage.add(this.ti.g);
      this.cars = [0, 1, 2].map(i => { const g = car(RF.x - 20 + i * 18, RF.z - 110 - i * 10, i, [0x5a1a18, 0x1a3a5a, 0x3a3a30][i], stage); g.position.y = -26; return { g, i }; });
      cue(.0, 'gen:rumble', .3); cue(5.8, 'gen:rumble', 1); cue(7.3, 'boss_roar', 1); cue(7.35, 'scream', .6); cue(7.8, 'car_crash', 1); cue(7.9, 'glass', 1); cue(8.0, 'explosion', .6); shake(7.4, .25, 1.6);
    },
    update(lt) {
      const R = this.R; Object.entries(R).forEach(([k, h], i) => { idle(h, lt + i); h.torso.rotation.x += .1; expr(h, 'tired'); });
      R.efe.wpn.visible = false; holdBox(R.efe, .7);
      if (lt > .5 && lt < 3.6) { expr(R.zeynep, 'soft'); R.zeynep.armL.rotation.set(-1.2, 0, -.4); R.zeynep.foreL.rotation.x = -1.5; R.zeynep.head.rotation.x = .3; }
      if (lt > 3.8 && lt < 6) { expr(R.efe, 'soft'); R.efe.head.rotation.x = .3; }
      const ti = this.ti; titanPose(ti, lt * .4, 0);
      const rise = easeOut((lt - 5.6) / 2.0); ti.g.position.y = lerp(-60, -26, clamp(rise));
      if (lt > 7.0) { const p = Math.sin(clamp((lt - 7.0) / 1.8) * PI); ti.head.rotation.x = -.6 * p; ti.armL.rotation.set(-.6 * p, 0, 1.0 * p); ti.armR.rotation.set(-.6 * p, 0, -1.0 * p); ti.st.open = .5 + .5 * p; applyFace(ti, lt); }
      for (const c of this.cars) { const t = lt - 7.8; if (t > 0) { c.g.position.y = -26 + Math.max(0, 22 * t - 4.9 * t * t); c.g.position.x += (c.i - 1) * .3; c.g.rotation.set(t * 3, 0, t * 2); } }
      if (lt > 7.5) Object.values(R).forEach(h => { expr(h, 'scared'); h.head.rotation.x = -.2; });
      if (lt > 9.0) expr(R.can, 'scared');
      roof.userData.blink.visible = Math.sin(lt * 5) > 0;
      const dawn = smooth(0, 3, lt) * (1 - smooth(5.6, 7.6, lt) * .8);
      const dens = pal('titan', 1 - dawn, 'dawn');
      if (lt > 7.2) light(RF.clone().add(V(6, 20, -160)), 0x80ff30, 300, 80);
      let cam, look, f;
      if (lt < 3.6) { [cam, look] = faceCam(R.zeynep, 1.3, .4); f = fov(40, 52); }
      else if (lt < 5.6) { [cam, look] = faceCam(R.efe, 1.1, -.35); f = fov(38, 48); }
      else if (lt < 9.0) { const k = (lt - 5.6) / 3.4; cam = RF.clone().add(V(0, 1.4 + k * .4, -1.2 + k)); look = RF.clone().add(V(4, lerp(2, 14, smooth(5.6, 8, lt)), -160)); f = fov(62, 76); }
      else { [cam, look] = faceCam(R.can, 1.05, .2); f = fov(38, 48); }
      setCam(cam, look, f, VERT ? .95 : 1); setFocus(RF.clone().add(V(0, 0, -6)));
      return { rain: true, fog: dens * .6, palName: null, focus: RF, fxT: lt, grade: lt < 6 ? 'warm' : 'red', ember: 30, rainSpeed: .8 };
    },
    overlay(lt) { title(lt, .1, 2.6, L('DALGA 20', 'WAVE 20'), { y: .14, size: 66, font: 'Anton', color: '#ff2a1a', sp: 10 }); if (lt > 7.4) title(lt, 7.4, 9.2, L('KIYAMET LORDU', 'THE DOOM LORD'), { y: VERT ? .2 : .16, size: 80, font: 'Anton', color: '#e8f4d0', sp: 8 }); },
  });
  // 21 — Hasan Usta Efe'yi korur
  def('protect', 10.2, [[.6, 'l32', 'hasan'], [3.1, 'l33', 'efe'], [4.4, 'l34', 'hasan']], {
    enter() {
      const efe = this.efe = put(ch('efe', null), -2.6, -60, PI * .5); const ha = this.ha = put(ch('hasan'), -1.6, -60.4, -PI * .5); this.R = { efe, hasan: ha };
      this.cake = CK.weapon('cake'); efe.handL.add(this.cake); this.cake.position.set(.06, -.1, .1);
      car(-3.4, -60, PI / 2, 0x2a2a30, stage);
      this.ti = makeTitan(); this.ti.g.position.set(4, 0, -140); stage.add(this.ti.g);
      cue(0, 'gen:rumble', .6); cue(.2, 'hit_metal', .5); cue(6.0, 'boss_roar', .4);
    },
    update(lt, ST) {
      const efe = this.efe, ha = this.ha;
      resetPose(efe); efe.legL.rotation.x = efe.legR.rotation.x = -1.3; efe.shinL.rotation.x = efe.shinR.rotation.x = 1.7; efe.root.position.y = -.45; holdBox(efe); efe.armL.rotation.x = -1.1;
      const push = smooth(.0, .5, lt); efe.g.position.x = -2.6 - push * .3;
      idle(ha, lt); ha.g.position.set(-1.6 + smooth(3.6, 6, lt) * 1.2, 0, -60.4); ha.g.rotation.y = lt < 3.6 ? -PI * .5 : -PI * .5 + PI * smooth(3.6, 4.2, lt);
      if (lt < .8) { ha.armL.rotation.set(-1.2 * Math.sin(clamp(lt / .8) * PI), 0, -.2); }
      ha.armR.rotation.set(-.4, 0, -.2); ha.foreR.rotation.x = -1.0;
      expr(ha, lt < 3.6 ? 'determined' : 'sad'); if (lt > 7.6) expr(ha, 'determined');
      expr(efe, lt < 3.0 ? 'worried' : lt < 4.4 ? 'scared' : 'crying'); efe.st.tears = lt > 6 ? smooth(6, 8, lt) * .7 : 0;
      if (lt < 3.6) headTo(efe, ha.head.getWorldPosition(V()), .8); else headTo(efe, ha.head.getWorldPosition(V()), .6);
      if (lt > 2.9 && lt < 3.6) { efe.armR.rotation.set(-1.4, 0, .3); efe.foreR.rotation.x = -.2; }
      titanPose(this.ti, lt * .4, .2);
      updLights(ST);
      let cam, look, f, dof;
      const hp = ha.head.getWorldPosition(V()), ep = efe.head.getWorldPosition(V());
      if (lt < 3.0) { cam = V(-.2, 1.5, -58.2); look = hp.clone().lerp(ep, .5); f = fov(48, 62); }
      else if (lt < 4.4) { [cam, look] = faceCam(efe, 1.0, .5); f = fov(38, 48); dof = { focus: 1.0, ap: .008, max: .012 }; }
      else if (lt < 7.6) { [cam, look] = faceCam(ha, 1.2, .3); f = fov(38, 48); dof = { focus: 1.2, ap: .006, max: .012 }; }
      else { [cam, look] = faceCam(efe, 1.0, -.4); f = fov(36, 46); dof = { focus: 1.0, ap: .008, max: .012 }; }
      setCam(cam, look, f, VERT ? .95 : 1); setFocus(V(-2, 0, -60));
      return outdoor(ST, 'titan', { focus: V(-2, 0, -60), fog: .012, grade: 'red', dof, ember: 50 });
    },
    overlay() {},
  });
  // 22 — ağır çekim takım saldırısı
  def('charge', 6.5, [], {
    enter() {
      this.team = ['miner', 'hunter', 'hasan', 'riza', 'zeynep', 'can'].map((id, i) => put(ch(id, id === 'riza' ? 'launcher' : WPN[id]), (i - 2.5) * 1.6, -54, PI));
      this.ti = makeTitan(); this.ti.g.position.set(0, 0, -86); stage.add(this.ti.g);
      const tw = this.tw = lt => (lt < .8 ? lt : lt < 5.2 ? .8 + (lt - .8) * .3 : 2.12 + (lt - 5.2));
      const dyn = CK.weapon('dynamite'); dyn.scale.setScalar(2.5);
      proj(1.0, 1.6, V(-4, 2.4, -58), V(-1.5, 9, -82), 2.5, dyn, { trail: { c: [1, .7, .3], a: .9, s: .12, add: true }, spin: 6 });
      boom(1.62, V(-1.5, 9, -82), 3, { sfx: false });
      tracer(1.3, V(-2.4, 1.6, -59), V(-.6, 25.6, -84));
      burst(1.32, V(-.6, 25.6, -84), { n: 80, color: [.6, 1, .2], spd: 8, grav: 6, life: 1, size: .25, add: false });
      const gr = new THREE.Mesh(gSph(.12, 8, 6), M(0x3a4030)); proj(1.4, 1.9, V(.8, 1.6, -58), V(2.5, 6, -84), 2, gr, { trail: { c: [.8, .8, .8], a: .5, s: .2, add: false } }); boom(1.9, V(2.5, 6, -84), 3, { sfx: false });
      burst(1.95, V(-.5, 3, -82), { n: 140, color: [.3, .9, .15], spd: 7, grav: 9, life: 1.2, size: .2, add: false });
      cue(.6, 'gen:heart', 1); cue(1.2, 'throw', .8); cue(1.45, 'shot_sniper', .9); cue(2.3, 'shot_rocket', .7); cue(2.85, 'explosion', .9); cue(3.2, 'explosion', .7); cue(4.1, 'swing_heavy', 1); cue(4.15, 'hit_flesh', 1); cue(5.0, 'boss_roar', .8);
    },
    update(lt, ST) {
      const tw = this.tw(lt);
      const ti = this.ti; titanPose(ti, tw * .4, .3);
      const kneel = easeIn(clamp((tw - 1.85) / .4)); ti.legR.rotation.x = -1.4 * kneel; ti.shinR.rotation.x = 2.2 * kneel; ti.legL.rotation.x = -.3 * kneel; ti.shinL.rotation.x = 1.4 * kneel; ti.root.position.y = -.35 * kneel; ti.torso.rotation.x = .5 * kneel; ti.st.open = .5 + kneel * .5; applyFace(ti, lt);
      this.team.forEach((h, i) => {
        const id = h.id;
        run(h, tw * .9 + i); h.g.position.z = -54 - Math.min(tw, 2) * 6;
        expr(h, 'angry');
        if (id === 'miner' && tw > .8 && tw < 1.1) { const p = clamp((tw - .85) / .2); h.armR.rotation.set(lerp(.4, -3.4, easeIn(p)), 0, -.2); h.wpn.visible = tw < .95; }
        if (id === 'hunter' && tw > 1.0 && tw < 1.5) { resetPose(h); stance(h, tw); aim(h); h.armR.rotation.x -= .5; h.armL.rotation.x -= .5; expr(h, 'focus'); }
        if (id === 'riza' && tw > 1.0 && tw < 1.6) { resetPose(h); stance(h, tw); aim(h); h.armR.rotation.x -= .4; h.armL.rotation.x -= .4; h.st.cigLit = 1; }
        if (id === 'can') { const f = smooth(1.1, 1.3, tw) * (1 - smooth(1.6, 1.8, tw)); h.root.rotation.x = -f * 1.3; h.root.position.y = f * .2; }
        if (id === 'zeynep' && tw > 1.45) { h.g.position.x = (4 - 2.5) * 1.6 + smooth(1.45, 1.6, tw) * 1.4; h.armL.rotation.set(-1.6, 0, .4); expr(h, 'determined'); }
        if (id === 'hasan' && tw > 1.6) { h.g.rotation.y = PI + (tw - 1.6) * 16; h.armR.rotation.set(-1.5, 0, -1.3); h.g.position.x = (2 - 2.5) * 1.6 + smooth(1.5, 1.8, tw) * 3.4; }
      });
      updLights(ST);
      const k = lt / 6.5;
      setCam(V(lerp(6, 3.5, k), lerp(1.0, 2.2, k), lerp(-50, -57, k)), V(-.5, lerp(5, 10, k), -82), fov(70, 84), VERT ? .9 : 1); setFocus(V(0, 0, -62));
      return outdoor(ST, 'titan', { focus: V(0, 0, -62), fxT: tw, rainSpeed: lt > .8 && lt < 5.2 ? .3 : 1, grade: 'red', ember: 60 });
    },
    overlay() {},
  });
  // 23 — son atış: Efe'nin sapanı, dinamit, titan yıkılır
  def('final', 4.6, [], {
    enter() {
      const efe = this.efe = put(ch('efe'), 1.0, -66, PI); this.R = { efe };
      this.ti = makeTitan(); this.ti.g.position.set(0, 0, -86); stage.add(this.ti.g);
      const dyn = this.dyn = CK.weapon('dynamite'); dyn.scale.setScalar(4); dyn.position.set(-1, .4, -80); dyn.rotation.z = 1.2; stage.add(dyn);
      const stone = new THREE.Mesh(gSph(.05, 8, 6), M(0x8a8a88)); proj(1.55, 1.9, V(1.0, 1.55, -66.4), V(-1, .6, -80), .4, stone, { trail: { c: [1, .9, .6], a: .7, s: .06, add: true } });
      boom(1.9, V(-1, 1, -80), 6, { sfx: false }); boom(2.05, V(1, 4, -82), 4, { sfx: false }); shake(1.9, .5, 1.6);
      burst(2.0, V(0, 6, -84), { n: 160, color: [.3, .9, .15], spd: 9, grav: 9, life: 1.4, size: .25, add: false });
      cue(.2, 'gen:heart', .9); cue(1.0, 'swing', .4); cue(1.5, 'gen:twang', 1); cue(1.9, 'explosion', 1); cue(2.0, 'explosion', .8); cue(2.6, 'boss_roar', .7); cue(3.4, 'car_crash', .9); cue(3.5, 'explosion', .6);
    },
    update(lt, ST) {
      const efe = this.efe; resetPose(efe); stance(efe, lt, .8); efe.wpn.rotation.set(PI / 2, 0, 0);
      const pull = smooth(.3, 1.4, lt) * (1 - smooth(1.5, 1.56, lt));
      aim(efe); efe.armL.rotation.set(-1.45, 0, -.3); efe.foreL.rotation.x = -.6 - pull * 1.2;
      efe.wpn.userData.band.position.z = -pull * .25;
      expr(efe, lt < 1.6 ? 'focus' : 'determined');
      this.dyn.visible = lt < 1.92; this.dyn.userData.spark && (this.dyn.userData.spark.visible = Math.sin(lt * 40) > 0);
      const ti = this.ti; titanPose(ti, lt * .2, 0);
      ti.legR.rotation.x = -1.4; ti.shinR.rotation.x = 2.2; ti.legL.rotation.x = -.3; ti.shinL.rotation.x = 1.4; ti.root.position.y = -.35; ti.torso.rotation.x = .5;
      const fall = easeIn(clamp((lt - 2.2) / 1.2)); ti.root.rotation.x = fall * 1.35; ti.armL.rotation.x = -2.5 * fall; ti.armR.rotation.x = -2.2 * fall;
      updLights(ST);
      let cam, look, f;
      if (lt < 1.6) { const k = lt / 1.6; [cam, look] = faceCam(efe, 1.2 - k * .2, .55, -.1); f = fov(42, 54); }
      else { const k = (lt - 1.6) / 3; cam = V(4.5, .4 + k * .3, -63.5 + k); look = V(-.5, lerp(5, 2, k), -84); f = fov(72, 86); }
      setCam(cam, look, f, VERT ? .9 : 1); setFocus(V(0, 0, -74));
      return outdoor(ST, 'titan', { focus: V(0, 0, -74), fxT: lt, grade: 'red', ember: 80, flashCuts: [1.9] });
    },
    overlay() {},
  });
  // 24 — toz dağılır: Hasan Usta yaşıyor; altın sandık
  def('after', 11.5, [[1.0, 'l35a', 'hasan'], [4.0, 'l35b', 'efe'], [5.4, 'l35c', 'hasan']], {
    enter() {
      const ha = this.ha = put(ch('hasan'), 0, -70, PI * .5); const efe = this.efe = put(ch('efe', null), .2, -69.2, PI); this.R = { hasan: ha, efe };
      this.team = ['zeynep', 'can', 'riza', 'miner', 'hunter', 'boxer', 'chemist'].map((id, i) => put(ch(id), -2.5 + i * .9, -66.6 - (i % 2) * .6, PI));
      this.chest = makeChest(); this.chest.position.set(1.6, 0, -73.5); this.chest.rotation.y = -.3; stage.add(this.chest);
      burst(0, V(0, 1, -72), { n: 60, color: [.2, .19, .17], spd: 2, grav: -.4, life: 4, size: 2.2, add: false, drag: 1.5, grow: .5, alpha: .4 });
      cue(.0, 'gen:rumble', .3); cue(7.6, 'buy', .8); cue(7.65, 'victory', 1); cue(7.8, 'level_up', .7);
      burst(7.7, V(1.6, 1, -73.5), { n: 90, color: [1, .8, .3], spd: 5, grav: 5, life: 1.4, size: .08, dir: V(0, 1, 0), spread: .6 });
    },
    update(lt, ST) {
      const ha = this.ha, efe = this.efe;
      resetPose(ha); ha.root.rotation.x = -PI / 2 + .35; ha.root.position.y = .22; ha.armL.rotation.set(-.3, 0, -.6); ha.armR.rotation.set(-.2, 0, .5); ha.head.rotation.x = -.35; ha.wpn.visible = false;
      expr(ha, lt < 5.4 ? 'soft' : 'happy'); ha.st.lid = .3;
      resetPose(efe);
      if (lt < 1.0) { run(efe, lt); efe.g.position.set(.2, 0, -66.5 - lt * 2.6); }
      else { efe.g.position.set(.2, 0, -69.2); efe.legL.rotation.x = -.2; efe.legR.rotation.x = -1.6; efe.shinR.rotation.x = 1.9; efe.shinL.rotation.x = 1.4; efe.root.position.y = -.42; efe.torso.rotation.x = .45; efe.armL.rotation.set(-.9, 0, -.2); efe.foreL.rotation.x = -.6; }
      if (lt < 7.4) headTo(efe, ha.head.getWorldPosition(V()), .9);
      expr(efe, lt < 3.8 ? 'crying' : lt < 7.4 ? 'laughcry' in TK.EXPR ? 'grin' : 'grin' : 'awe'); efe.st.tears = lt < 7.4 ? .9 : .5;
      if (lt > 3.9 && lt < 5.2) efe.torso.rotation.x += Math.abs(Math.sin(lt * 12)) * .05;
      const op = easeOut((lt - 7.6) / .4);
      this.chest.userData.lid.rotation.x = lt > 7.6 ? -1.9 * op : 0; this.chest.userData.glow.visible = lt > 7.6;
      if (lt > 7.4) { efe.g.rotation.y = PI + .9 * smooth(7.0, 7.4, lt); efe.armL.rotation.set(-1.2, 0, -.2); efe.armR.rotation.set(-1.2, 0, .2); }
      this.team.forEach((h, i) => { idle(h, lt + i); expr(h, lt > 7.8 ? 'happy' : 'soft'); headTo(h, lt > 7.6 ? this.chest.position.clone().setY(1) : ha.head.getWorldPosition(V()), .6); if (lt > 8.4) { h.armL.rotation.set(-1.2, 0, -.9); h.armR.rotation.set(-1.2, 0, .9); h.root.position.y += Math.abs(Math.sin(lt * 9 + i)) * .04; } });
      if (lt > 7.6) { light(V(1.6, 1.6, -73.1), 0xffc050, 80 + 20 * Math.sin(lt * 20), 10); for (let i = 0; i < 50; i++) { const ph = (lt * 1.2 + hash(i)) % 1; const a = hash(i + 4) * PI * 2, r = hash(i + 8) * .6; pAdd(PADD, 1.6 + Math.cos(a) * r, .8 + ph * 3.5, -73.5 + Math.sin(a) * r * .7, 1, .78, .35, (1 - ph) * .35 * op, .4 + ph * .6); } }
      updLights(ST);
      let cam, look, f, dof;
      const hp = ha.head.getWorldPosition(V()), ep = efe.head.getWorldPosition(V());
      if (lt < 3.8) { cam = hp.clone().add(V(-.75, .55, .45)); look = hp; f = fov(40, 52); dof = { focus: 1.0, ap: .006, max: .012 }; }
      else if (lt < 7.2) { [cam, look] = faceCam(efe, 1.05, .45); f = fov(38, 48); dof = { focus: 1.05, ap: .007, max: .012 }; }
      else { const ep2 = ep.clone(); cam = V(2.8, 1.5, -76.5); look = ep2.lerp(V(1.6, .8, -73.5), .5); f = fov(48, 62); }
      setCam(cam, look, f, VERT ? .95 : 1); setFocus(V(0, 0, -70));
      return outdoor(ST, 'titan', { focus: V(0, 0, -70), fxT: lt, grade: lt > 7.6 ? 'gold' : 'warm', dof, ember: 30, rain: false, bloom: lt > 7.6 ? 1.0 : .7 });
    },
    overlay(lt) { if (lt > 7.6) title(lt, 7.7, 11.2, L('BOSS SANDIĞI', 'BOSS CHEST'), { y: .16, size: 70, font: 'Anton', color: '#ffd060', sp: 6 }); },
  });
  // 25 — "şafak": gökyüzü kırmızı kalır, telsiz, dünya haritası
  def('redsky', 12.6, [[1.2, 'l36', 'radio']], {
    enter() {
      const R = this.R = {};
      [['efe', -1.2, -60], ['zeynep', -.2, -60.6], ['can', .9, -60.2], ['hasan', 2.0, -60.8], ['riza', -2.3, -60.6]].forEach(([id, x, z]) => { R[id] = put(ch(id), x, z, 0); });
      const radio = this.radio = radioSet(); stage.add(radio);
      cue(.0, 'gen:drone', .5); cue(.8, 'gen:static', .7); cue(6, 'gen:growl', .4); cue(9.5, 'gen:static', .4);
    },
    update(lt, ST) {
      const R = this.R; Object.values(R).forEach((h, i) => { idle(h, lt + i); expr(h, lt < 1.2 ? 'worried' : 'sad'); h.head.rotation.x = -.35 + smooth(5, 6.5, lt) * .5; });
      const zp = R.zeynep; zp.armL.rotation.set(-1.0, 0, -.4); zp.foreL.rotation.x = -1.5; if (lt < 2) zp.head.rotation.x = .4;
      const c = R.can; c.armL.rotation.set(-1.0, 0, -.3); c.armR.rotation.set(-1.0, 0, .3); c.foreL.rotation.x = c.foreR.rotation.x = -.7; c.wpn.visible = false;
      c.g.updateMatrixWorld(true); const hp = c.handL.getWorldPosition(V()).add(c.handR.getWorldPosition(V())).multiplyScalar(.5);
      this.radio.position.copy(hp).add(V(0, .05, .12)); this.radio.rotation.y = lt > 6.5 ? lerp(0, PI, smooth(6.5, 7.2, lt)) : 0;
      drawMap(lt, 7.4, 11.5); this.radio.userData.led.visible = Math.sin(lt * 9) > 0;
      light(this.radio.position.clone().add(V(0, .1, -.3)), 0x40ff80, 1, 3);
      updLights(ST);
      let cam, look, f;
      if (lt < 5) { const k = lt / 5; cam = V(.3, .4 + k * .4, -56 - k); look = V(0, 3.5 + k * 3, -70); f = fov(64, 80); }
      else if (lt < 7.2) { cam = V(.5, 1.6, -63.2); look = V(0, 1.6, -60.4); f = fov(52, 66); }
      else { const rp = this.radio.position; cam = rp.clone().add(V(.25, .35, -1.0)); look = rp.clone(); f = fov(46, 60); }
      setCam(cam, look, f, VERT ? .95 : 1); setFocus(V(0, 0, -62));
      return outdoor(ST, 'red', { focus: V(0, 0, -62), fog: .014, grade: 'red', ember: 120, rain: false });
    },
    overlay() {},
  });
  // 26 — Ela'nın sesi; Efe'nin yüzü
  def('ela', 15.2, [[.8, 'l37', 'radio'], [7.6, 'l38', 'efe'], [11.5, 'l39a', 'radio'], [13.4, 'l39b', 'efe']], {
    enter() {
      const efe = this.efe = put(ch('efe', null), 0, -60, 0); const can = this.can = put(ch('can'), .8, -59.6, -PI * .3); this.R = { efe };
      const radio = this.radio = radioSet(); stage.add(radio);
      cue(.2, 'gen:static', .6); cue(7.3, 'pickup', .3); cue(0, 'gen:drone', .25);
    },
    update(lt, ST) {
      const efe = this.efe; idle(efe, lt);
      const can = this.can; idle(can, lt); can.armL.rotation.set(-1.0, 0, -.3); can.foreL.rotation.x = -.7; can.wpn.visible = false; expr(can, lt > 2 ? 'soft' : 'surprised');
      can.g.updateMatrixWorld(true); const hp = can.handL.getWorldPosition(V()); this.radio.position.copy(hp).add(V(0, .05, .1)); this.radio.rotation.y = -PI * .3;
      drawMap(lt + 4, 0, 1);
      headTo(efe, this.radio.position, .7);
      // yüz: şok → gözler dolar → gülümser → düğmeye basar
      if (lt < 1.6) expr(efe, 'surprised', smooth(.6, 1.0, lt));
      else if (lt < 5.5) expr(efe, 'crying');
      else if (lt < 7.4) expr(efe, 'happy', smooth(5.5, 6.5, lt), 'crying');
      else expr(efe, 'soft');
      if (lt > 11.6 && lt < 13.2) expr(efe, 'grin');
      efe.st.tears = lt > 2.5 ? smooth(2.5, 4.5, lt) : 0;
      const press = smooth(7.0, 7.4, lt);
      efe.armL.rotation.set(-1.1 * press, 0, -.5 * press); efe.foreL.rotation.x = -1.6 * press;
      light(efe.head.getWorldPosition(V()).add(V(.6, .3, 1.2)), 0xffb090, 1.2, 4);
      light(this.radio.position.clone().add(V(0, .1, 0)), 0x40ff80, .8, 2);
      updLights(ST);
      const ep = efe.head.getWorldPosition(V());
      const k = clamp(lt / 7);
      let [cam, look] = faceCam(efe, lerp(1.7, 1.15, easeInOut(k)), .12), f = fov(34, 44);
      if (lt > 9.5 && lt < 11.4) { cam = ep.clone().add(V(-1.3, .1, 1.4)); look = ep.clone().lerp(this.radio.position, .4); f = fov(46, 60); }
      setCam(cam, look, f, VERT ? .95 : 1); setFocus(V(0, 0, -60));
      return outdoor(ST, 'red', { focus: V(0, 0, -60), fog: .016, grade: 'red', ember: 60, rain: false, dof: { focus: cam.distanceTo(ep), ap: .01, max: .014 } });
    },
    overlay() {},
  });
  // 27 — final: teslimat sürüyor
  def('end', 8.8, [[2.8, 'l40a', 'riza'], [4.8, 'l40b', 'efe']], {
    enter() {
      const R = this.R = {};
      [['efe', 0, -60], ['hasan', -1.3, -58.8], ['riza', 1.3, -58.9], ['zeynep', -2.4, -58.3], ['can', 2.4, -58.2], ['miner', -3.4, -57.6], ['hunter', 3.4, -57.5]].forEach(([id, x, z]) => { R[id] = put(ch(id), x, z, PI); });
      this.cake = CK.weapon('cake'); stage.add(this.cake);
      this.zs = crowd(40, 1500, (i, a, b) => [(a - .5) * 12, -84 - b * 20], i => ({ goal: V((hash(i) - .5) * 6, 0, -62), speed: .8, stop: 0 }));
      cue(0, 'gen:growl', .6); cue(1.2, 'pickup', .3); cue(6.6, 'gen:twang', .9); cue(8.2, 'gen:twang', 1); cue(6.0, 'wave_start', .5);
    },
    update(lt, ST) {
      const R = this.R;
      Object.entries(R).forEach(([k, h], i) => {
        idle(h, lt + i); expr(h, 'determined');
        const up = smooth(1.0 + i * .2, 2.0 + i * .2, lt);
        if (k !== 'efe') { h.root.position.y += (1 - up) * -.4; h.legL.rotation.x += (1 - up) * -1; h.shinL.rotation.x += (1 - up) * 1.4; }
      });
      R.riza.st.cigLit = 1; R.hasan.armR.rotation.set(-.3, 0, -.2); R.hasan.torso.rotation.z = .05;
      R.zeynep.armL.rotation.set(-1.5, 0, -.8 * smooth(1.8, 2.4, lt)); // Can'ın gözlüğünü düzeltir
      const efe = R.efe;
      const pack = smooth(.3, 1.3, lt);
      this.cake.visible = lt < 1.3;
      if (lt < 1.3) { holdBox(efe, 1 - pack * .3); efe.g.updateMatrixWorld(true); this.cake.position.copy(efe.handR.getWorldPosition(V()).lerp(efe.handL.getWorldPosition(V()), .5)).add(V(0, .02 + pack * .3, -pack * .4)); }
      if (lt > 5.8) { aim(efe); efe.armL.rotation.set(-1.45, 0, -.3); efe.foreL.rotation.x = -.6 - smooth(5.8, 6.5, lt) * 1.2; efe.wpn.userData.band.position.z = -smooth(5.8, 6.5, lt) * .25; efe.wpn.rotation.set(PI / 2, 0, 0); }
      expr(efe, lt < 4.6 ? 'determined' : 'smirk'); efe.st.gx = lt > 6.4 ? -.5 : 0;
      if (lt > 2.6 && lt < 4.6) headTo(R.riza, efe.head.getWorldPosition(V()), .5);
      this.zs.forEach(z => updZombie(z, lt));
      updLights(ST);
      let cam, look, f;
      if (lt < 4.6) { const k = lt / 4.6; cam = V(0, .5 + k * .3, -53.5 - k * 1.5); look = V(0, 1.6, -60); f = fov(70, 84); }
      else { [cam, look] = faceCam(efe, 1.2, .75); f = fov(42, 54); if (lt > 6.4) [cam, look] = faceCam(efe, 1.1, .15); }
      setCam(cam, look, f, VERT ? .92 : 1); setFocus(V(0, 0, -60));
      return outdoor(ST, 'red', { focus: V(0, 0, -60), fog: .014, grade: 'red', ember: 100, fade: smooth(7.4, 7.6, lt) });
    },
    overlay() {},
  });
  // 28 — logo
  def('logo', 6.5, [], {
    enter() { cue(.1, 'boss_warning', .4); },
    update(lt, ST) { setCam(V(0, 30, -20 - lt), V(0, 30, -200), 60); return outdoor(ST, 'red', { focus: V(0, 0, -100), ember: 160, rain: false, grade: 'red', fade: .55 }); },
    overlay(lt) {
      const p = easeOut((lt - .2) / .5), cy = H * (VERT ? .34 : .3);
      if (p > 0) txt('DEADWAVE', W / 2, cy, { size: (VERT ? 190 : 220) * U, font: 'BlackOps', color: '#d8141c', alpha: p, scale: 1 + (1 - p) * .4, maxW: W * .92, shadow: 'rgba(255,40,20,0.55)', blur: 50, sp: 2 });
      const p2 = easeOut((lt - .6) / .4);
      if (p2 > 0) txt('Z O M B I E   A R E N A', W / 2, cy + (VERT ? 135 : 150) * U, { size: (VERT ? 50 : 56) * U, font: 'Oswald', alpha: p2, sp: 6, maxW: W * .9 });
      const p3 = easeOut((lt - 1.1) / .4);
      if (p3 > 0) txt(L('NE KADAR DAYANABİLİRSİN?', 'HOW LONG CAN YOU LAST?'), W / 2, H * (VERT ? .55 : .57), { size: (VERT ? 84 : 86) * U, alpha: p3, sp: 3, color: '#ffd060', maxW: W * .9, scale: 1 + (1 - p3) * .2 });
      const items = [L('13 HAYATTA KALAN', '13 SURVIVORS'), L('40 SİLAH', '40 WEAPONS'), L('BİTMEYEN DALGALAR', 'ENDLESS WAVES'), L('DÜNYA SIRALAMASI', 'WORLD LEADERBOARD')];
      items.forEach((s, i) => { const a = easeOut((lt - 1.6 - i * .15) / .3); if (a <= 0) return; if (VERT) txt(s, W / 2, H * (.64 + i * .045), { size: 44 * U, font: 'Oswald', alpha: a, sp: 8 }); else txt(s, W * (.2 + i * .2), H * .7, { size: 36 * U, font: 'Oswald', alpha: a, sp: 8 }); });
      const p4 = easeOut((lt - 2.4) / .4);
      if (p4 > 0) txt(L("YAKINDA GOOGLE PLAY'DE", 'COMING SOON TO GOOGLE PLAY'), W / 2, H * .86, { size: (VERT ? 50 : 46) * U, font: 'Oswald', alpha: p4, sp: 10, color: '#7aff9a', maxW: W * .9 });
      const fo = smooth(6.0, 6.5, lt); if (fo > 0) { ctx.save(); ctx.globalAlpha = fo; ctx.fillStyle = '#000'; ctx.fillRect(0, 0, W, H); ctx.restore(); }
    },
  });

  // ================================================================ kurgu: tam film ve 30 sn kısa sürüm
  const START = {}; { let a = 0; for (const k of SEQ) { START[k] = a; a += SHOT[k].d; } }
  BO.t0 = START.blackout + 1.3; BO.speed = (21 + 230) / 2.5;
  const FIRE_T0 = START.chase + .5;
  const FULL = SEQ.map(k => ({ k, from: 0, d: SHOT[k].d }));
  const SHORTCUT = [['aerial', 2.0, 2.4], ['blackout', 1.2, 2.6], ['chase', .3, 2.0], ['shop', .8, 2.2], ['battle', 1.0, 2.0], ['gunshop', 2.4, 1.8], ['montage', 2.2, 1.8], ['riza', 3.8, 1.8], ['roof', 6.6, 2.8], ['final', 1.6, 1.8], ['redsky', 7.5, 1.6], ['ela', 2.6, 2.6], ['end', 3.8, 3.4], ['logo', .2, 2.8]].map(([k, from, d]) => ({ k, from, d }));
  const CUT = SHORT ? SHORTCUT : FULL;
  let acc = 0; CUT.forEach(c => { c.at = acc; acc += c.d; });
  const DUR = acc;
  const cAt = k => CUT.find(c => c.k === k).at;
  const SV = SHORT ? [[.2, 'l01', 'ela'], [4.9, 'l04s', 'efe'], [cAt('roof') + .3, 'l31', 'can'], [cAt('ela') + .1, 'l37s', 'radio'], [cAt('end') + 1.0, 'l40b', 'efe']] : [];
  const ACTIVE = [];
  const ch0 = ch; ch = (id, w) => { const h = ch0(id, w); h.id = id; ACTIVE.push(h); return h; };
  function linesFor(sh, c) {
    if (!SHORT) return sh.lines;
    return SV.filter(v => v[0] >= c.at - 4 && v[0] < c.at + c.d).map(v => [c.from + v[0] - c.at, v[1], v[2]]);
  }
  function resolve(t) {
    let c = CUT[0]; for (const x of CUT) if (t >= x.at) c = x;
    const lt = c.from + (t - c.at);
    const sh = SHOT[c.k];
    return { key: 'shot' + c.k + c.at, lt, seg: { k: c.k }, mk: () => wrap(sh, c), c };
  }
  function wrap(sh, c) {
    const lines = linesFor(sh, c);
    return {
      enter() { ACTIVE.length = 0; CLOUDS.visible = false; setShutter(0); sh.enter(); },
      update(lt) {
        const ST = START[sh.key] + lt;
        const info = sh.update(lt, ST) || {};
        if (info.palName) { const d = pal(info.palName); if (info.fog == null) info.fog = d; }
        const rs = info.rainSpeed ?? 1;
        updRain(ST * (rs < 1 ? .3 : 1), info.rain !== false, rs);
        FIRES.forEach(f => { if (f.story) f.t0 = ST > FIRE_T0 && ST < START.out ? -1 : 1e9; });
        info.fxT = info.fxT ?? lt;
        // dudak senkronu + yüz
        const talk = new Map();
        for (const [t0, id, who] of lines) { const h = sh.R && sh.R[who]; if (!h) continue; talk.set(h, Math.max(talk.get(h) || 0, talkAt(ENV, id, lt - t0))); }
        for (const h of ACTIVE) applyFace(h, lt, talk.get(h) || 0);
        lastInfo = info;
        return info;
      },
      overlay(lt) {
        if (!subMute) for (const [t0, id] of lines) sub(lt, t0, id);
        sh.overlay(lt);
      },
    };
  }
  function overlay(t, r) {
    let fl = 0;
    for (const ct of (lastInfo.flashCuts || [])) { const d = r.lt - ct; if (d >= 0 && d < .12) fl = Math.max(fl, (1 - d / .12) * .5); }
    if (t < .8) { ctx.fillStyle = `rgba(0,0,0,${1 - t / .8})`; ctx.fillRect(0, 0, W, H); }
    if (fl > 0) { ctx.fillStyle = `rgba(255,245,235,${fl})`; ctx.fillRect(0, 0, W, H); }
    if (!VERT) { ctx.fillStyle = '#000'; const bh = H * .06; ctx.fillRect(0, 0, W, bh); ctx.fillRect(0, H - bh, W, bh); }
  }
  function getCues() {
    const all = [];
    for (const c of CUT) {
      A.clearStage(); ACTIVE.length = 0; SHOT[c.k].enter();
      for (const [lt, n, v] of A.cues()) { if (lt < c.from - .05 || lt >= c.from + c.d) continue; all.push([c.at + Math.max(0, lt - c.from), n, v]); }
      if (!SHORT) for (const [t0, id] of SHOT[c.k].lines) all.push([c.at + t0, 'voice:' + id, 1]);
    }
    for (const [t, id] of SV) all.push([t, 'voice:' + id, 1]);
    return all.sort((a, b) => a[0] - b[0]);
  }
  const S = k => START[k];
  const MUSIC = SHORT ? [
    { gen: 'rain', at: 0, dur: DUR, vol: .22 },
    { file: 'music/menu.ogg', at: 0, from: 0, dur: cAt('chase'), vol: .45, fin: .8, fout: .4 },
    { file: 'music/game.ogg', at: cAt('chase'), from: 3, dur: cAt('roof') - cAt('chase'), vol: .6, fin: .2, fout: .3, loop: true },
    { file: 'music/boss.ogg', at: cAt('roof'), from: 0, dur: cAt('redsky') - cAt('roof'), vol: .7, fin: .1, fout: .5 },
    { file: 'music/menu.ogg', at: cAt('redsky'), from: 20, dur: DUR - cAt('redsky'), vol: .5, fin: .6, fout: 1.5 },
  ] : [
    { gen: 'rain', at: 0, dur: S('shop') + 1.6, vol: .32, fin: 1, fout: .3 },
    { gen: 'rain', at: S('shop') + 1.6, dur: S('out') - S('shop') - 1.6, vol: .1 },
    { gen: 'rain', at: S('out'), dur: S('after') - S('out'), vol: .26, fin: .3, fout: 1 },
    { file: 'music/menu.ogg', at: 0, from: 0, dur: S('blackout') + 1.4, vol: .42, fin: 2, fout: .6 },
    { gen: 'drone', at: S('blackout') + 1.3, dur: S('chase') - S('blackout') - 1.3, vol: .5, fin: .8, fout: .2 },
    { file: 'music/game.ogg', at: S('chase'), from: 0, dur: S('shop') + 1.7 - S('chase'), vol: .6, fin: .05, fout: .5 },
    { gen: 'drone', at: S('radio'), dur: S('radio') + 7 - S('radio'), vol: .22, fin: 1, fout: 1 },
    { file: 'music/menu.ogg', at: S('cake') + .5, from: 24, dur: S('prep') - S('cake') - .5, vol: .32, fin: 2, fout: .8 },
    { file: 'music/game.ogg', at: S('prep'), from: 0, dur: S('roof') - S('prep'), vol: .55, fin: .5, fout: 1, loop: true },
    { gen: 'drone', at: S('roof'), dur: 7.2, vol: .3, fin: 1, fout: .5 },
    { file: 'music/boss.ogg', at: S('roof') + 7.2, from: 0, dur: S('after') - S('roof') - 7.2, vol: .7, fin: .05, fout: 1, loop: true },
    { file: 'music/menu.ogg', at: S('after') + .5, from: 10, dur: S('redsky') - S('after'), vol: .42, fin: 2, fout: 1.5 },
    { gen: 'drone', at: S('redsky'), dur: S('ela') - S('redsky') + 2, vol: .45, fin: 1, fout: 2 },
    { file: 'music/menu.ogg', at: S('ela') + 4, from: 30, dur: S('end') - S('ela') - 4 + 7.4, vol: .45, fin: 3, fout: .3 },
    { file: 'music/boss.ogg', at: S('logo'), from: 8, dur: SHOT.logo.d, vol: .55, fin: .2, fout: 1.5 },
  ];
  window.MUSIC = MUSIC;
  window.FILM_NAME = SHORT ? 'son_teslimat_v3_30sn' : 'son_teslimat_v3';
  window.SHOTS = CUT.map(c => [c.k, +c.at.toFixed(2), c.d]);
  A.POST.fn = setupPost(A, { bloom: .6, threshold: 1.25 });
  return { dur: DUR, resolve, fog: () => .02, overlay, getCues, noPostFx: true };
}
