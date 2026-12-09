// "SON TESLİMAT" — hikâyeli 3D tanıtım filmi (~94 sn) ve 30 sn kısa sürümü.
// main.js motorunu kullanır: trailer.html?film=story   (kısa sürüm: &cut=short, İngilizce yazılar: &lang=en)
export default function (A) {
  const { THREE, W, H, VERT, U, clamp, lerp, smooth, easeOut, easeIn, easeInOut, hash, rng, V, PI, scene, camera, setCam,
    gBox, gCap, gSph, gHemi, gCyl, gTor, geo, M, MB, mk, canvasTex, TEX, hemi, key, rim, fill, setFocus, light, sky, moon,
    world, market, GORE, FIRES, burst, blood, decal, flash, shake, boom, proj, tracer, pool, cue, pAdd, PADD, PNRM, stage,
    makeHuman, resetPose, walk, stance, makeZombie, zombiePose, weapon, CH, addToStage, faceY, zAt, updZombie, mkZ,
    txt, slam, ctx, makeChest } = A;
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
  const FIRE_T0 = 14.5; // hikâye zamanı: zombiler kalkınca araba yanar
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

  // ---------------------------------------------------------------- karakterler
  const add = (o, g) => g; // okunabilirlik
  function face(h, mouth = true) { if (mouth) h.mouth = mk(gBox(.07, .018, .02), M(0x3a1a14), .0, .06, .165, h.head, false); }
  const SC = {
    courier: { skin: 0xd8a07a, shirt: 0x2458a8, pants: 0x22252c, longSleeve: true, wpn: 'slingshot' },
    butcher: { skin: 0xd9a07c, shirt: 0xcfc6b4, pants: 0x2e2b2a, wpn: 'cleaver' },
    engineer: { skin: 0xc4906a, shirt: 0xe0701e, pants: 0x2a3038, longSleeve: true, gloves: 0x3a3028, wpn: 'drill', hair: 0x2a1a10 },
    medic: { skin: 0xe2b494, shirt: 0x8ac0e0, pants: 0x8ac0e0, wpn: 'syringegun', hair: 0x6a4020 },
    veteran: { skin: 0xc89878, shirt: 0x55603e, pants: 0x3e4a2e, longSleeve: true, gloves: 0x2a2a22, wpn: 'rifle' },
    miner: { skin: 0xc98d68, shirt: 0x6a6a68, pants: 0x34383e, longSleeve: true, gloves: 0x5a4a3a, wpn: 'pickaxe' },
    hunter: { skin: 0xd4a582, shirt: 0x5a6438, pants: 0x4a4434, longSleeve: true, wpn: 'scoped' },
    boxer: { skin: 0x8d5a3c, shirt: 0xb81c1c, pants: 0xe8e2d6, sleeve: false, shorts: true, gloves: 0xe8e0d0, wpn: 'knuckles' },
    chemist: { skin: 0xe0b090, shirt: 0xe8ecea, pants: 0x30343a, longSleeve: true, gloves: 0x2a8a3a, wpn: 'sprayer' },
  };
  for (const k in SC) CH['s_' + k] = { name: k, weapon: '', wpn: ['scoped', 'rifle'].includes(SC[k].wpn) ? 'shotgun' : SC[k].wpn };
  function sWeapon(kind) {
    const g = new THREE.Group();
    const dark = M(0x1d1f22, { m: .6, r: .45 }), wood = M(0x6b4226, { r: .7 }), metal = M(0xb8bcc2, { m: .85, r: .3 });
    switch (kind) {
      case 'slingshot': {
        mk(gCyl(.02, .024, .16, 8), wood, 0, -.04, 0, g);
        for (const s of [-1, 1]) { const p = mk(gCyl(.015, .015, .14, 6), wood, s * .04, -.17, 0, g); p.rotation.z = s * .4; }
        const band = mk(gBox(.12, .012, .012), M(0xc03020), 0, -.24, -.02, g, false); g.userData.band = band;
        break;
      }
      case 'drill': {
        mk(gBox(.08, .1, .22), M(0xe07a1a, { r: .5 }), 0, -.02, .06, g);
        mk(gBox(.07, .16, .07), dark, 0, .06, -.02, g);
        const bit = mk(gCyl(.012, .004, .2, 6), metal, 0, -.02, .26, g); bit.rotation.x = PI / 2; g.userData.bit = bit;
        g.rotation.x = -PI / 2;
        const w = new THREE.Group(); w.add(g); return w;
      }
      case 'syringegun': {
        mk(gBox(.06, .18, .08), M(0xe8e8e8, { r: .4 }), 0, -.1, .03, g);
        const v = mk(gCyl(.035, .035, .16, 10), M(0x6ad8ff, { e: 0x2a90ff, ei: 1.4, tr: true, op: .85 }), 0, -.12, .09, g); g.userData.vial = v;
        mk(gCyl(.006, .006, .1, 4), metal, 0, -.24, .03, g);
        g.userData.muzzle = V(0, -.28, .03);
        break;
      }
      case 'rifle': {
        mk(gBox(.05, .5, .08), dark, 0, -.2, .02, g);
        mk(gCyl(.018, .018, .3, 6), dark, 0, -.55, .03, g);
        mk(gBox(.04, .06, .16), dark, 0, -.18, -.08, g).rotation.x = .2;
        mk(gBox(.045, .26, .08), M(0x3a3a30, { r: .7 }), 0, .16, -.02, g);
        const bolt = mk(gBox(.02, .06, .03), metal, .035, -.05, .05, g, false); g.userData.bolt = bolt;
        g.userData.muzzle = V(0, -.72, .03);
        break;
      }
      case 'pickaxe': {
        mk(gCyl(.022, .022, .9, 6), wood, 0, -.3, 0, g);
        const hd = mk(gBox(.04, .06, .5), metal, 0, -.74, 0, g); hd.rotation.x = .12;
        break;
      }
      case 'scoped': {
        mk(gCyl(.02, .02, .9, 8), dark, 0, -.5, .03, g);
        mk(gBox(.05, .26, .08), dark, 0, -.06, .0, g);
        mk(gCyl(.03, .03, .26, 10), M(0x121212, { m: .6 }), 0, -.15, .1, g);
        { const s = mk(gBox(.05, .36, .1), wood, 0, .22, -.04, g); s.rotation.x = .18; }
        g.userData.muzzle = V(0, -.96, .03);
        break;
      }
      case 'sprayer': {
        mk(gCyl(.022, .022, .5, 8), dark, 0, -.25, 0, g);
        mk(gCyl(.03, .02, .08, 8), M(0x50ff50, { e: 0x30ff30, ei: 1.5 }), 0, -.52, 0, g);
        g.userData.muzzle = V(0, -.56, 0);
        break;
      }
      case 'pizza': {
        mk(gBox(.42, .06, .42), M(0xe0c8a0, { r: .8 }), 0, 0, 0, g);
        mk(gBox(.2, .061, .08), M(0xc03020), 0, 0, .1, g, false);
        break;
      }
      case 'phone': mk(gBox(.07, .02, .14), M(0x101010), 0, 0, 0, g); mk(gBox(.06, .021, .12), M(0x9ad0ff, { e: 0x80c0ff, ei: 2 }), 0, .002, 0, g, false); break;
      default: return weapon(kind);
    }
    return g;
  }
  function sChar(id) {
    const o = Object.assign({}, SC[id]);
    const h = makeHuman(o);
    h.id = 's_' + id;
    const t = h.torso, hd = h.head, hp = h.hips;
    face(h);
    switch (id) {
      case 'courier': {
        mk(gHemi(.185), M(0xd02a20, { r: .6 }), 0, .19, 0, hd); mk(gBox(.2, .025, .14), M(0xd02a20), 0, .2, -.2, hd);
        const bp = mk(gBox(.56, .56, .42), M(0xf0a018, { r: .6 }), 0, .34, -.36, t); h.backpack = bp;
        mk(gBox(.4, .2, .02), M(0x1a1a1a), 0, .4, -.15, bp, false).position.set(0, .05, -.22);
        for (const s of [-1, 1]) mk(gSph(.022, 6, 5), M(0xf0f0f0), s * .165, .15, 0, hd, false);
        mk(gHemi(.18), M(0x2a1a10), 0, .15, -.03, hd).scale.set(1, .5, 1);
        break;
      }
      case 'butcher':
        mk(gBox(.46, .6, .04), 0xe4ddcc, 0, .3, .17, t); mk(gBox(.44, .42, .04), 0xe4ddcc, 0, -.15, .17, hp);
        for (let i = 0; i < 6; i++) mk(gSph(.035 + hash(i) * .03, 6, 5), M(0x4a8a1e, { r: .4 }), (hash(i + 3) - .5) * .35, -.2 + hash(i + 9) * .7, .19, i < 3 ? t : hp, false).scale.z = .3;
        mk(gBox(.15, .035, .03), 0x3a2418, 0, .09, .165, hd);
        break;
      case 'engineer':
        for (const s of [-1, 1]) { const gg = mk(gCyl(.045, .045, .04, 10), M(0xff8a20, { e: 0x803000, ei: .6 }), s * .065, .27, .14, hd, false); gg.rotation.x = PI / 2 - .5; }
        mk(gTor(.21, .03), M(0x4a3020), 0, -.05, 0, hp).rotation.x = PI / 2;
        for (const s of [-1, 1]) mk(gBox(.08, .1, .06), M(0x5a3a20), s * .2, -.08, .15, hp);
        break;
      case 'medic':
        mk(gCap(.215, .3), 0xf4f4f2, 0, .3, 0, t).scale.set(1.38, 1, .9);
        mk(gCyl(.27, .33, .55, 12), M(0xf4f4f2, { ds: true }), 0, -.2, 0, hp);
        for (const s of [-1, 1]) { const r = mk(gTor(.035, .008), M(0x202020, { m: .6 }), s * .065, .18, .16, hd, false); }
        break;
      case 'veteran':
        mk(gHemi(.22), M(0x55603e, { r: .7 }), 0, .17, 0, hd).scale.set(1, .85, 1.05);
        mk(gCyl(.235, .235, .03, 16), M(0x55603e), 0, .18, 0, hd);
        mk(gSph(.115, 10, 8), 0x9a9690, 0, .05, .085, hd).scale.set(1.1, .8, .85);
        { const l = weapon('launcher'); l.position.set(.1, .35, -.26); l.rotation.set(0, 0, .5); t.add(l); }
        { const w = new THREE.Group(); w.position.set(0, -.18, 0); h.foreL.add(w); h.watch = mk(gBox(.1, .05, .1), M(0x220000, { e: 0xff2010, ei: 0 }), 0, 0, 0, w, false); h.watch.material = h.watch.material.clone(); }
        break;
      case 'miner':
        mk(gHemi(.2), M(0xe8c020, { r: .4 }), 0, .2, 0, hd); mk(gCyl(.25, .25, .02, 16), M(0xe8c020, { r: .4 }), 0, .2, 0, hd);
        { const l = mk(gCyl(.045, .05, .06, 10), M(0xfff4c0, { e: 0xfff0b0, ei: 3 }), 0, .3, .19, hd, false); l.rotation.x = PI / 2; }
        { const d = weapon('dynamite'); d.scale.setScalar(.8); d.position.set(.12, .1, .23); d.rotation.x = .3; hp.add(d); }
        break;
      case 'hunter':
        mk(gHemi(.2), M(0x6a4a2a, { r: 1 }), 0, .17, 0, hd).scale.set(1.05, 1.1, 1.05);
        for (const s of [-1, 1]) mk(gBox(.05, .16, .14), M(0x7a5a3a, { r: 1 }), s * .17, .08, 0, hd);
        mk(gBox(.18, .5, .03), M(0xa82418), 0, .32, .17, t);
        break;
      case 'boxer':
        mk(gCyl(.18, .18, .04, 14), 0xd82020, 0, .24, 0, hd);
        mk(gHemi(.175), 0x140e0a, 0, .17, -.01, hd).scale.set(1, .7, 1);
        h.handL.add(weapon('knuckles'));
        break;
      case 'chemist':
        mk(gCap(.215, .3), 0xf0f2f0, 0, .3, 0, t).scale.set(1.38, 1, .9);
        mk(gCyl(.27, .33, .62, 12), M(0xf0f2f0, { ds: true }), 0, -.22, 0, hp);
        mk(gSph(.1, 10, 8), 0x1e2224, 0, .09, .14, hd).scale.set(1.15, 1, .8);
        for (const s of [-1, 1]) { const f = mk(gCyl(.05, .05, .07, 10), M(0x3aff3a, { e: 0x30ff30, ei: 1.5 }), s * .1, .05, .2, hd, false); f.rotation.x = PI / 2; f.rotation.z = s * .5; }
        mk(gCyl(.14, .14, .55, 12), M(0x40d040, { e: 0x20a020, ei: .6, m: .3, r: .3 }), 0, .32, -.3, t);
        break;
    }
    h.wpn = sWeapon(SC[id].wpn);
    if (SC[id].wpn !== 'knuckles' || true) h.handR.add(h.wpn);
    h.g.scale.setScalar(.95);
    return h;
  }
  function idle(h, t, k = 1) {
    resetPose(h); stance(h, t, .5 * k);
    const br = Math.sin(t * 2.2) * .03;
    h.armL.rotation.set(.1 + br, 0, .12); h.armR.rotation.set(.1 - br, 0, -.12); h.foreL.rotation.x = -.35; h.foreR.rotation.x = -.35;
    const w = SC[h.id.slice(2)].wpn;
    if (['scoped', 'rifle'].includes(w)) { h.armR.rotation.set(-.55, 0, .2); h.foreR.rotation.x = -.9; h.armL.rotation.set(-.85, 0, -.45); h.foreL.rotation.x = -.6; }
    if (w === 'knuckles') { h.armR.rotation.set(-.75, 0, .2); h.foreR.rotation.x = -1.8; h.armL.rotation.set(-.85, 0, -.2); h.foreL.rotation.x = -1.9; }
  }
  function aim(h, rec = 0) { h.armR.rotation.set(-1.5 - rec * .3, 0, .15); h.foreR.rotation.x = -.12; h.armL.rotation.set(-1.3 - rec * .25, 0, -.6); h.foreL.rotation.x = -.35; h.torso.rotation.x = -rec * .1; }
  function run(h, t, sp = 11) { resetPose(h); walk(h, t * sp, 1.35, true); h.torso.rotation.x = .25; h.armL.rotation.x *= 1.6; h.armR.rotation.x *= 1.6; h.foreL.rotation.x = h.foreR.rotation.x = -1.3; h.root.position.y += .04; }
  function eyes(h) { // zombi gözleri: ayrı malzeme (açılış efekti için)
    const out = [];
    h.head.children.forEach(m => { if (m.material && m.material.emissiveIntensity >= 3) { m.material = m.material.clone(); out.push(m); } });
    return out;
  }

  // ---------------------------------------------------------------- kristaller
  const gemGeo = new THREE.OctahedronGeometry(.09, 0);
  const gemMat = new THREE.MeshStandardMaterial({ color: 0x6aff6a, emissive: 0x30ff40, emissiveIntensity: 1.6, roughness: .15, flatShading: true });
  function crystals(list, t0, pos, n, collect, target) { // collect: toplama zamanı, target(t) -> Vector3
    for (let i = 0; i < n; i++) {
      const m = new THREE.Mesh(gemGeo, gemMat); m.visible = false; stage.add(m);
      list.push({ m, t0: t0 + i * .03, p: pos.clone(), off: V((hash(i + t0 * 9) - .5) * 1.6, 0, (hash(i * 3 + t0) - .5) * 1.6), tc: collect + i * .05, target, ph: hash(i) * 6 });
    }
  }
  function updCrystals(list, t) {
    for (const c of list) {
      if (t < c.t0) { c.m.visible = false; continue; }
      const u = clamp((t - c.t0) / .45);
      let p = V(c.p.x + c.off.x * u, Math.max(.12, c.p.y * (1 - u) + 1.2 * 4 * u * (1 - u)) + .05 * Math.sin(t * 4 + c.ph), c.p.z + c.off.z * u);
      let s = 1;
      if (c.tc !== null && t > c.tc) { const k = clamp((t - c.tc) / .3); p = p.lerp(c.target(t), easeIn(k)); s = 1 - k * .6; if (k >= 1) { c.m.visible = false; continue; } }
      c.m.visible = true; c.m.position.copy(p); c.m.rotation.set(t * 3 + c.ph, t * 4, 0); c.m.scale.setScalar(s);
      pAdd(PADD, p.x, p.y, p.z, .3, 1, .35, .35, .35);
    }
  }

  // ---------------------------------------------------------------- yazı katmanları
  function sub(lt, t0, t1, who, line, color = '#ffd060') { // altyazı
    if (subMute) return;
    const a = smooth(t0, t0 + .15, lt) * (1 - smooth(t1 - .2, t1, lt));
    if (a <= 0) return;
    const y = H * (VERT ? .78 : .86);
    txt(who, W / 2, y - 46 * U, { size: 30 * U, font: 'Oswald', color, alpha: a, sp: 16 });
    txt(line, W / 2, y, { size: (VERT ? 52 : 50) * U, font: 'Oswald', alpha: a, maxW: W * .9, sp: 2 });
  }
  function waveBanner(lt, t0, t1, text, sub2 = null) {
    const a = smooth(t0, t0 + .2, lt) * (1 - smooth(t1 - .25, t1, lt));
    if (a <= 0) return;
    const sc = 1 + (1 - easeOut((lt - t0) / .25)) * .4;
    const y = H * (VERT ? .16 : .15);
    txt(text, W / 2, y, { size: (VERT ? 110 : 104) * U, alpha: a, scale: sc, sp: 6, color: '#f4efe6', maxW: W * .9 });
    if (sub2) txt(sub2, W / 2, y + 86 * U, { size: 44 * U, font: 'Oswald', color: '#ff4a3a', alpha: a, sp: 18, maxW: W * .9 });
    ctx.save(); ctx.globalAlpha = a; ctx.fillStyle = '#c4161c'; const bw = W * (VERT ? .5 : .24) * easeOut((lt - t0) / .4); ctx.fillRect(W / 2 - bw / 2, y + (sub2 ? 124 : 66) * U, bw, 6 * U); ctx.restore();
  }
  const T = {
    sub_kurye1: L('Son teslimat… sonra eve.', 'Last delivery… then home.'),
    sub_kasap: L('Kapıyı kapat, evlat.', 'Shut the door, kid.'),
    sub_telsiz1: L('…acil durum… şafağa kadar dayanın… yirmi dalga…', '…emergency… hold out until dawn… twenty waves…'),
    sub_asker1: L('Yirmi mi? Kolay.', 'Twenty? Easy.'),
    sub_muh: L('Bunlar enerji. Ne kadar çok, o kadar güçlü.', "It's energy. The more we get, the stronger we are."),
    sub_asker2: L('Benim sıram.', 'My turn.'),
    sub_telsiz2: L('Sinyali alan herkes… kaç dalga dayandığınızı bildirin.', 'Anyone receiving this… report how many waves you survived.'),
    sub_kurye2: L('Teslimat sürüyor.', "Delivery's still on."),
    KURYE: L('KURYE', 'COURIER'), KASAP: L('KASAP', 'BUTCHER'), TELSIZ: L('TELSİZ', 'RADIO'), ASKER: L('ESKİ ASKER', 'VETERAN'), MUH: L('MÜHENDİS', 'ENGINEER'),
    late: L('SİPARİŞ GECİKTİ', 'ORDER DELAYED'),
  };

  // ---------------------------------------------------------------- çekimler
  // Her çekim: enter(), update(lt) -> {fog, rain, ...}, overlay(lt). ST = hikâye zamanı (tam filmdeki başlangıç + lt)
  const SHOT = {};
  let subMute = false, lastInfo = {};
  const outdoor = (ST, palName, extra = {}) => { const d = extra.palDone ? null : pal(palName); return Object.assign({ focus: V(), ember: 0, fog: d ?? .02, rain: true, ST }, extra); };

  // 1 — yağmurlu şehir, tepeden iniş, scooter
  SHOT[1] = {
    s: 0, d: 4,
    enter() {
      const sc = this.sc = new THREE.Group(); stage.add(sc);
      mk(gBox(.5, .5, 1.5), M(0xc02a20, { r: .4, m: .3 }), 0, .55, 0, sc); mk(gBox(.4, .5, .4), M(0x202020), 0, .9, -.5, sc);
      mk(gBox(.08, .7, .08), M(0x202020), 0, .9, .7, sc).rotation.x = -.3; mk(gBox(.6, .05, .05), M(0x202020), 0, 1.24, .82, sc);
      for (const z of [-.62, .62]) { const w = mk(gCyl(.25, .25, .12, 12), M(0x0a0a0a), 0, .25, z, sc); w.rotation.z = PI / 2; }
      mk(gBox(.5, .45, .45), M(0xf0a018), 0, 1.4, -.7, sc);
      mk(gCyl(.08, .08, .05, 10), M(0xffffff, { e: 0xfff4d0, ei: 4 }), 0, 1.05, .9, sc, false).rotation.x = PI / 2;
      mk(gBox(.2, .06, .03), M(0xff2010, { e: 0xff2010, ei: 3 }), 0, .85, -.78, sc, false);
      const h = this.h = sChar('courier'); h.g.position.set(0, .35, -.1); sc.add(h.g);
      cue(0, 'gen:siren', .25);
    },
    update(lt, ST) {
      const z = 66 - lt * 7.5; this.sc.position.set(-1.6, 0, z); this.sc.rotation.y = PI;
      const h = this.h; resetPose(h);
      h.legL.rotation.x = h.legR.rotation.x = -1.4; h.shinL.rotation.x = h.shinR.rotation.x = 1.3; h.legL.rotation.z = .2; h.legR.rotation.z = -.2;
      h.armL.rotation.set(-1.2, 0, -.2); h.armR.rotation.set(-1.2, 0, .2); h.torso.rotation.x = .25; h.wpn.visible = false;
      light(this.sc.position.clone().add(V(0, 1.1, -2.5)), 0xfff0d0, 120, 18);
      const k = easeInOut(lt / 4);
      setCam(V(lerp(4, 2.5, k), lerp(40, 5.5, k), lerp(100, z + 8, k)), V(lerp(-1, -1.6, k), lerp(0, 1, k), lerp(50, z - 3, k)), VERT ? 70 : 60, .85);
      updLights(ST);
      setFocus(V(0, 0, z));
      return outdoor(ST, 'night', { focus: V(0, 0, z) });
    },
    overlay() {},
  };
  // 2 — kapıda zil, telefon, iç çekiş (arkada saat kulesi 03:16)
  SHOT[2] = {
    s: 4, d: 5,
    enter() {
      const h = this.h = addToStage(sChar('courier'), 8.0, 20, PI / 2);
      this.pz = sWeapon('pizza'); stage.add(this.pz);
      this.ph = sWeapon('phone'); h.handL.add(this.ph); this.ph.position.set(0, -.05, .06); this.ph.rotation.x = PI / 2;
      cue(.75, 'pickup', .5); cue(1.0, 'pickup', .4); cue(1.9, 'deny', .4); cue(2.4, 'voice:kurye_1', 1);
    },
    update(lt, ST) {
      const h = this.h; resetPose(h); stance(h, lt, .2); h.wpn.visible = false;
      h.armR.rotation.set(-1.0, 0, .35); h.foreR.rotation.x = -1.1; // pizzayı tutar
      h.armL.rotation.set(-.2, 0, .15); h.foreL.rotation.x = -.4;
      if (lt > .5 && lt < 1.25) { const p = Math.sin(clamp((lt - .5) / .75) * PI); h.armL.rotation.set(-1.4 * p, 0, -.3 * p); h.foreL.rotation.x = -.3 - .3 * p; }
      const ph = smooth(1.6, 1.9, lt) * (1 - smooth(3.4, 3.7, lt));
      this.ph.visible = ph > 0;
      if (ph > 0) { h.armL.rotation.set(-.8 * ph, 0, -.35 * ph); h.foreL.rotation.x = -1.5 * ph; h.head.rotation.x = .35 * ph; light(h.g.position.clone().add(V(.3, 1.4, -.25)), 0x80c0ff, 6 * ph, 3); }
      const sigh = smooth(3.6, 4.1, lt) * (1 - smooth(4.4, 4.9, lt));
      h.torso.rotation.x = .18 * sigh; h.head.rotation.x += .25 * sigh; h.root.position.y -= .03 * sigh;
      h.head.rotation.y = lt > 4.3 ? -.4 * smooth(4.3, 4.8, lt) : 0;
      h.g.updateMatrixWorld(true);
      this.pz.position.copy(h.handR.getWorldPosition(V()).add(V(.05, .06, -.08))); this.pz.rotation.y = .2;
      clockMat.map = clockMat.emissiveMap = CLK[0];
      const k = lt / 5;
      setCam(V(5.6 + k * .3, 1.4, 15.0 + k * .6), V(15.1, 8.4, 64), VERT ? 64 : 56, VERT ? .95 : 1);
      updLights(ST); light(V(8.7, 2.9, 20), 0xffc070, 14, 6);
      setFocus(V(7, 0, 20));
      return outdoor(ST, 'night', { focus: V(7, 0, 20) });
    },
    overlay(lt) {
      if (lt > 1.9 && lt < 3.5) { const a = smooth(1.9, 2.1, lt) * (1 - smooth(3.3, 3.5, lt)); const x = W * (VERT ? .5 : .62), y = H * (VERT ? .5 : .42); ctx.save(); ctx.globalAlpha = a; ctx.fillStyle = 'rgba(20,24,32,.88)'; ctx.strokeStyle = '#ff5a4a'; ctx.lineWidth = 2 * U; const bw = 330 * U, bh = 64 * U; ctx.fillRect(x - bw / 2, y - bh / 2, bw, bh); ctx.strokeRect(x - bw / 2, y - bh / 2, bw, bh); ctx.restore(); txt('⚠  ' + T.late, x, y, { size: 30 * U, font: 'Oswald', color: '#ff7a6a', alpha: a, sp: 6, blur: 0 }); }
      sub(lt, 2.4, 4.9, T.KURYE, T.sub_kurye1);
    },
  };
  // 3 — 03:17: saat, ışıkların dalga hâlinde sönmesi
  SHOT[3] = {
    s: 9, d: 4,
    enter() { this.h = addToStage(sChar('courier'), 7.9, 20.6, PI * .92); cue(.55, 'hit_metal', .5); cue(1.3, 'gen:thunks', .9); },
    update(lt, ST) {
      const h = this.h; idle(h, lt, .3); h.wpn.visible = false; h.head.rotation.y = .25;
      updLights(ST);
      clockMat.map = clockMat.emissiveMap = lt > .55 ? CLK[1] : CLK[0]; clockMat.needsUpdate = true;
      if (lt < 1.3) {
        setCam(V(1.5 + lt * .3, 26, 90 + lt * .8), V(0, 28, 108), VERT ? 36 : 30, 1);
        return outdoor(ST, 'night', { focus: V(0, 0, 100) });
      }
      const k = (lt - 1.3) / 2.7;
      setCam(V(6.5, 1.8, 23.8 + k * .3), V(5.0, 3.0, -40), VERT ? 66 : 60, VERT ? .85 : 1);
      if (ST < offAt(20)) light(V(8.7, 2.9, 20), 0xffc070, 18, 6);
      const dark = smooth(offAt(20) - .1, offAt(20) + .4, ST);
      setFocus(V(5, 0, 10));
      return outdoor(ST, 'night', { focus: V(5, 0, 10), fog: pal('dark', dark, 'night'), palDone: true });
    },
    overlay(lt) {
      if (lt < 1.3) { const a = smooth(0, .2, lt) * (1 - smooth(1.1, 1.3, lt)); txt(lt > .55 ? '03:17' : '03:16', W / 2, H * (VERT ? .75 : .82), { size: 92 * U, font: 'Oswald', color: lt > .55 ? '#ff4a3a' : '#f4efe6', alpha: a, sp: 10 }); }
    },
  };
  // 4 — karanlık sokak, rögar titrer, sarı gözler açılır
  SHOT[4] = {
    s: 13, d: 5,
    enter() {
      this.zs = []; this.eyes = [];
      for (let i = 0; i < 26; i++) {
        const x = (hash(i * 3) - .5) * 12, z = 6 + hash(i * 7) * 22;
        const zz = mkZ(i % 6 === 0 ? 'fat' : 'walker', 300 + i, x, z, { goal: V(x, 0, -10), speed: .25, stop: 0, lod: true });
        this.zs.push(zz); this.eyes.push({ ms: eyes(zz.h), t: 1.6 + hash(i * 11) * 2.8 });
      }
      this.hand = new THREE.Group(); stage.add(this.hand);
      mk(gCap(.06, .4), M(0x8fa274), 0, .2, 0, this.hand); for (let i = 0; i < 4; i++) mk(gCap(.015, .09), M(0x8fa274), -.04 + i * .027, .5, 0, this.hand, false);
      [.4, .9, 1.25, 1.7, 2.2].forEach((t, i) => cue(t, 'hit_metal', .45 + i * .08));
      cue(1.8, 'zombie_die_2', .35); cue(2.8, 'zombie_die_1', .4); cue(3.6, 'zombie_die_3', .45); cue(4.2, 'scream', .35);
    },
    update(lt, ST) {
      const j = lt > .35 && lt < 2.5 ? Math.sin(lt * 60) * .5 + .5 : 0;
      const lift = smooth(3.9, 4.3, lt);
      manhole.position.set(1.5 + lift * .5, .03 + j * .04 + lift * .15, 2); manhole.rotation.set(j * .06, 0, j * .05 + lift * .5);
      this.hand.position.set(1.4, -.6 + lift * .7, 2); this.hand.rotation.z = Math.sin(lt * 7) * .15;
      this.zs.forEach((z, i) => { updZombie(z, lt * .3); });
      this.eyes.forEach(e => e.ms.forEach(m => { const k = smooth(e.t, e.t + .15, lt); m.scale.set(1, k, 1); m.material.emissiveIntensity = 4 * k; }));
      updLights(ST + 5);
      const k = lt / 5;
      setCam(V(1.4 + k * .3, .35 + k * .5, -1.5 - k * .8), V(1.0, .4 + k * .8, 12), VERT ? 70 : 60, VERT ? .9 : 1);
      setFocus(V(0, 0, 8));
      return outdoor(ST, 'dark', { focus: V(0, 0, 8) });
    },
    overlay() {},
  };
  // 5 — kovalamaca: pizza kutusu düşer, sapan, öndeki zombi tökezler
  SHOT[5] = {
    s: 18, d: 5,
    enter() {
      this.h = addToStage(sChar('courier'), -2, 14, PI);
      this.pz = sWeapon('pizza'); stage.add(this.pz);
      this.zs = [];
      for (let i = 0; i < 24; i++) { const x = -2 + (hash(i) - .5) * 8, z = 22 + hash(i + 5) * 14; this.zs.push(mkZ('runner', 400 + i, x, z, { goal: V(x * .6, 0, -20), speed: 4.6 + hash(i + 2) * .8, stop: 0, lod: i > 6 })); }
      this.lead = mkZ('walker', 499, -1.2, 18.5, { goal: V(-1.6, 0, -20), speed: 5.0, stop: 0 }); this.lead.h.type = 'runner';
      this.lead.death = { t: 2.75, kind: 'fallfwd' };
      const pebble = new THREE.Mesh(gSph(.05, 6, 5), M(0x888888));
      proj(2.35, 2.72, V(-2, 1.5, 5.6), V(-1.3, 1.6, 6.4), .1, pebble, { trail: { c: [1, 1, 1], a: .5, s: .04, add: true } });
      cue(.35, 'throw', .5); cue(.6, 'hit_flesh', .25); cue(2.3, 'shot_bow', .9); cue(2.75, 'hit_flesh', .7); cue(2.85, 'combo', .45); cue(3.1, 'zombie_die_2', .5);
    },
    update(lt, ST) {
      const h = this.h; const cz = 14 - lt * 5.2;
      run(h, lt); h.g.position.set(-2, 0, cz);
      h.wpn.visible = lt > 1.6;
      if (lt > 1.6 && lt < 3.2) { h.torso.rotation.y = -1.6 * smooth(1.6, 1.9, lt) * (1 - smooth(2.9, 3.2, lt)); const a = smooth(1.7, 2.0, lt) * (1 - smooth(2.4, 2.5, lt)); h.armR.rotation.set(-1.5, 0, .1); h.armL.rotation.set(-1.4 * a, 0, -.3); h.foreR.rotation.x = 0; }
      // pizza kutusu düşer
      if (lt < .35) { h.armR.rotation.set(-1.0, 0, .3); h.foreR.rotation.x = -1.1; h.g.updateMatrixWorld(true); this.pz.position.copy(h.handR.getWorldPosition(V())); this.pz.rotation.set(0, 0, 0); }
      else { const t = lt - .35; this.pz.position.set(-2.1 + t * .3, Math.max(.04, 1.0 - 4.9 * t * t + t * 1.2), 14 - .35 * 5.2 + t * .8); this.pz.rotation.set(t * 6 * (1 - smooth(.4, .6, t)), 0, Math.min(t * 5, 1.4)); }
      this.zs.forEach(z => updZombie(z, lt)); updZombie(this.lead, lt);
      if (lt > 2.75) { const s = Math.min(lt - 2.75, .5); this.lead.h.g.position.z -= s * 2; }
      const camZ = cz - 4.6, sh = Math.sin(lt * 22) * .03;
      setCam(V(-1.2, 1.45 + sh, camZ), V(-2.2, 1.2, cz + 6), VERT ? 70 : 62, VERT ? .9 : 1);
      setFocus(V(-2, 0, cz + 4));
      return outdoor(ST, 'dark', { focus: V(-2, 0, cz), fog: .022 });
    },
    overlay() {},
  };
  // 6 — kasap dükkânının kepengi
  SHOT[6] = {
    s: 23, d: 5,
    enter() {
      this.c = addToStage(sChar('courier'), -7.6, -2, PI);
      this.b = addToStage(sChar('butcher'), -11.2, -14, PI / 2);
      this.zs = [];
      for (let i = 0; i < 9; i++) this.zs.push(mkZ('runner', 600 + i, -7 + (hash(i) - .5) * 3, 3 + i * 1.6, { goal: V(-8.6, 0, -14), speed: 4.3, stop: .6 + i * .5, lod: true }));
      cue(1.0, 'hit_metal', .9); cue(1.4, 'car_crash', .35); cue(2.65, 'car_crash', .7); cue(2.95, 'hit_metal', 1); cue(3.25, 'hit_metal', .8); cue(3.5, 'hit_metal', .7); cue(3.8, 'zombie_die_3', .5);
      cue(1.95, 'voice:kasap_1', 1);
    },
    update(lt, ST) {
      const c = this.c, b = this.b;
      // kurye koşar, kepenge çarpar, içeri çekilir
      if (lt < 1.0) { run(c, lt); c.g.position.set(-7.6 - lt * .5, 0, -2 - lt * 11.5); c.g.rotation.y = PI; }
      else if (lt < 2.2) { idle(c, lt); c.g.position.set(-8.2, 0, -13.4); c.g.rotation.y = -PI / 2; c.torso.rotation.x = -.3 * (1 - smooth(1, 1.4, lt)); c.armL.rotation.set(-2.2, 0, 0); c.armR.rotation.set(-2.0, 0, 0); }
      else { const k = smooth(2.2, 2.6, lt); idle(c, lt); c.g.position.set(lerp(-8.2, -10.4, k), 0, -13.6); c.g.rotation.y = -PI / 2; c.torso.rotation.x = -.4 * k; }
      c.wpn.visible = false;
      const open = lt < 1.35 ? .43 + (lt > 1 ? Math.sin(lt * 50) * .015 : 0) : lt < 1.75 ? lerp(.43, 1, easeOut((lt - 1.35) / .4)) : lt < 2.75 ? 1 : Math.max(0, 1 - easeIn((lt - 2.75) / .3));
      const bang = lt > 3.0 ? Math.max(0, Math.sin((lt - 3.0) * 30)) * Math.exp(-(lt - 3.0) * 3) * .04 : 0;
      setShutter(open); shutter.position.x = SHOP.x + .05 - bang;
      idle(b, lt); b.g.position.set(-11.2, 0, -14);
      if (lt > 1.3 && lt < 2.2) { b.armR.rotation.set(-2.7, 0, -.2); b.foreR.rotation.x = -.4; }
      if (lt > 2.1 && lt < 2.7) { b.armL.rotation.set(-1.4, 0, -.2); b.armR.rotation.set(-2.3, 0, -.2); }
      if (lt > 2.6) { b.armR.rotation.set(-2.8 + smooth(2.7, 3.0, lt) * 1.6, 0, 0); b.armL.rotation.set(-2.8 + smooth(2.7, 3.0, lt) * 1.6, 0, 0); }
      this.zs.forEach(z => updZombie(z, lt + .2));
      light(V(-11.5, 2.4, -14), 0xffa050, 140 * (open + .15), 12); light(V(-3, 4, -9), 0x8aa8ff, 30, 16);
      const k = lt / 5;
      setCam(V(-1.8 + k * .5, 1.5, -18.2 + k * .6), V(-8.6, 1.5, -11.6), VERT ? 64 : 58, VERT ? .9 : 1);
      setFocus(V(-8, 0, -12));
      return outdoor(ST, 'street', { focus: V(-8, 0, -10) });
    },
    overlay(lt) { sub(lt, 1.95, 3.1, T.KASAP, T.sub_kasap); },
  };
  // 7 — dükkânın içi: telsiz
  const IS = p => IN_SHOP.clone().add(p);
  SHOT[7] = {
    s: 28, d: 5,
    enter() {
      this.eng = addToStage(sChar('engineer'), IN_SHOP.x + 2.2, IN_SHOP.z - .7, PI);
      this.med = addToStage(sChar('medic'), IN_SHOP.x - .2, IN_SHOP.z + .1, PI / 2.4);
      this.cou = addToStage(sChar('courier'), IN_SHOP.x + .7, IN_SHOP.z + .45, -PI / 2.2);
      this.vet = addToStage(sChar('veteran'), IN_SHOP.x + 4.3, IN_SHOP.z - .4, PI / 2);
      this.but = addToStage(sChar('butcher'), IN_SHOP.x - 2.6, IN_SHOP.z - 1.7, PI * .1);
      cue(.3, 'gen:static', .7); cue(1.0, 'voice:telsiz_1', 1); cue(3.55, 'voice:asker_1', 1);
    },
    update(lt, ST) {
      const { eng, med, cou, vet, but } = this;
      idle(eng, lt); eng.wpn.visible = false; eng.torso.rotation.x = .45; eng.armR.rotation.set(-1.2 + Math.sin(lt * 9) * .12, 0, .2); eng.armL.rotation.set(-1.1, 0, -.3); eng.head.rotation.x = .3;
      if (lt > .9) { eng.torso.rotation.x = .2; eng.head.rotation.x = 0; eng.armR.rotation.x = -.7; }
      resetPose(cou); cou.wpn.visible = false; cou.legL.rotation.x = cou.legR.rotation.x = -1.5; cou.shinL.rotation.x = cou.shinR.rotation.x = 1.5; cou.root.position.y = -.42; cou.armL.rotation.set(-.9, 0, .5); cou.head.rotation.y = -.4;
      idle(med, lt); med.wpn.visible = false; med.torso.rotation.x = .3; med.armR.rotation.set(-1.1 + Math.sin(lt * 5) * .2, 0, .5); med.armL.rotation.set(-1.0 - Math.cos(lt * 5) * .2, 0, -.5);
      idle(vet, lt); vet.armL.rotation.set(-2.0, 0, -.3); vet.foreL.rotation.x = -.5; vet.head.rotation.y = lt > 3.4 ? -1.2 * smooth(3.4, 3.7, lt) : 0;
      idle(but, lt); but.torso.rotation.x = .1;
      const dl = inShop.userData.dial; dl.material.emissiveIntensity = 1 + Math.abs(Math.sin(lt * 23)) * 2 * (lt > .3 && lt < 3.3 ? 1 : .3);
      inShop.userData.candles.forEach((p, i) => { const q = IS(p); light(q.clone().add(V(0, .15, 0)), 0xffa050, 9 + 3 * Math.sin(lt * 13 + i * 2) + 2 * Math.sin(lt * 31 + i), 7); pAdd(PADD, q.x, q.y + .06 + Math.sin(lt * 20 + i) * .005, q.z, 1, .7, .3, .9, .07); });
      light(IS(V(4.2, 1.8, -.6)), 0x5a80ff, 10, 6);
      const k = easeInOut(lt / 5);
      setCam(IS(V(lerp(-1.2, .4, k), 1.75, lerp(4.2, 3.6, k))), IS(V(lerp(1.2, 2.2, k), 1.15, -1.0)), VERT ? 76 : 68, VERT ? .85 : 1);
      setFocus(IN_SHOP.clone(), V(2, 8, 4));
      return { fog: pal('interior'), focus: IN_SHOP.clone(), rain: false, noFire: true, ST };
    },
    overlay(lt) { sub(lt, 1.0, 3.35, T.TELSIZ, T.sub_telsiz1, '#7aff9a'); sub(lt, 3.55, 4.95, T.ASKER, T.sub_asker1); },
  };
  // 8 — hızlı yakın planlar: satır, matkap, şırınga tabancası, tüfek
  SHOT[8] = {
    s: 33, d: 4,
    enter() {
      this.but = addToStage(sChar('butcher'), IN_SHOP.x - .6, IN_SHOP.z + .1, PI);
      this.eng = addToStage(sChar('engineer'), IN_SHOP.x + 1.6, IN_SHOP.z + .6, -PI / 2);
      this.med = addToStage(sChar('medic'), IN_SHOP.x - 2.2, IN_SHOP.z + 1.4, PI / 2);
      this.vet = addToStage(sChar('veteran'), IN_SHOP.x + 3.4, IN_SHOP.z + 1.2, -PI / 2);
      cue(0, 'swing_heavy', .8); cue(.15, 'hit_metal', .5); cue(1.02, 'chainsaw', .7); cue(2.02, 'shield', .8); cue(2.3, 'shot_nail', .5); cue(3.02, 'hit_metal', .9); cue(3.3, 'shot_nail', .7);
    },
    update(lt, ST) {
      const { but, eng, med, vet } = this;
      [but, eng, med, vet].forEach((h, i) => idle(h, lt + i));
      but.armR.rotation.set(-1.1, 0, .2); but.foreR.rotation.x = -.9;
      const k = Math.floor(lt), f = lt - k;
      inShop.userData.candles.forEach((p, i) => light(IS(p).add(V(0, .15, 0)), 0xffa050, 9 + 3 * Math.sin(lt * 13 + i * 2), 7));
      const wp = h => { h.g.updateMatrixWorld(true); return h.handR.getWorldPosition(V()); };
      let tgt, cam;
      if (k === 0) { but.armR.rotation.set(-1.4 + f * .2, 0, .1); but.foreR.rotation.x = -.3; tgt = wp(but); cam = tgt.clone().add(V(-.9 + f * .2, .35, 1.2)); }
      else if (k === 1) { eng.armR.rotation.set(-1.45, 0, .1); eng.foreR.rotation.x = -.1; const bit = eng.wpn.children[0].userData.bit; if (bit) bit.rotation.y = lt * 80; tgt = wp(eng); cam = tgt.clone().add(V(-1.2, .35, .9 - f * .2)); if (f > .2) burst(lt, tgt.clone().add(V(-.3, 0, 0)), { n: 6, color: [1, .8, .4], spd: 3, grav: 6, life: .3, size: .025 }); light(tgt, 0xffb060, 8, 3); }
      else if (k === 2) { med.armR.rotation.set(-1.45, 0, .1); med.foreR.rotation.x = -.1; const v = med.wpn.userData.vial; v.position.y = -.12 + (1 - easeOut(f / .35)) * .25; v.material.emissiveIntensity = 1.4 + 2 * smooth(.3, .5, f); tgt = wp(med); cam = tgt.clone().add(V(1.1, .3, .95)); light(tgt, 0x40a0ff, 14 * smooth(.3, .5, f), 3); }
      else { vet.armR.rotation.set(-1.0, 0, .1); vet.foreR.rotation.x = -.9; vet.armL.rotation.set(-1.2, 0, -.6); const bl = vet.wpn.userData.bolt; bl.position.y = -.05 + (f > .02 && f < .35 ? .1 * Math.sin((f - .02) / .33 * PI) : 0); tgt = wp(vet); cam = tgt.clone().add(V(-1.1, .35, .7)); }
      setCam(cam, tgt, VERT ? 52 : 46, VERT ? .9 : 1);
      setFocus(IN_SHOP.clone(), V(2, 8, 4));
      return { fog: pal('interior'), focus: IN_SHOP.clone(), rain: false, noFire: true, ST, fxT: lt, flashCuts: [1, 2, 3] };
    },
    overlay() {},
  };
  // 9 — dalga 1: kepenk açılır, ekip sokağa çıkar
  SHOT[9] = {
    s: 37, d: 5,
    enter() {
      this.team = ['butcher', 'engineer', 'medic', 'veteran', 'courier'].map((id, i) => addToStage(sChar(id), -10, -14, PI / 2));
      this.zs = []; for (let i = 0; i < 12; i++) this.zs.push(mkZ(i % 5 ? 'walker' : 'fat', 700 + i, -4 + (hash(i) - .5) * 14, -46 - hash(i + 3) * 8, { goal: V((hash(i) - .5) * 4, 0, -12), speed: 1.4, stop: 0, delay: 2.4 + hash(i + 7) * .6, lod: true }));
      cue(0, 'car_crash', .5); cue(.1, 'hit_metal', .5); cue(2.0, 'wave_start', 1); cue(3.0, 'zombie_die_1', .5); cue(3.6, 'scream', .4);
      setGraf(1);
    },
    update(lt, ST) {
      setShutter(Math.min(1, lt / .7));
      this.team.forEach((h, i) => {
        const t0 = .5 + i * .3; const k = clamp((lt - t0) / 1.2);
        const tx = -6.5 + (i % 3) * 1.4 - (i > 2 ? 1 : 0), tz = -16 + i * 1.2 - (i > 2 ? .2 : 0);
        if (k < 1 && lt > t0) { resetPose(h); walk(h, lt * 7, .9, true); } else idle(h, lt + i);
        h.g.position.set(lerp(-10.2, tx, easeInOut(k)), 0, lerp(-14, tz, easeInOut(k)));
        h.g.rotation.y = lt > 2.6 ? lerp(PI / 2, PI, smooth(2.6, 3.0, lt)) : PI / 2;
        h.wpn.visible = true;
        if (lt > 3.0) { if (h.id === 's_veteran') aim(h); if (h.id === 's_butcher') { h.armR.rotation.set(-2.4, 0, -.2); } }
      });
      this.zs.forEach(z => updZombie(z, lt));
      const k = lt / 5;
      setCam(V(1.0 - k * .6, 1.8, -1.5 - k * 1.5), V(.5 + k * 1.5, 2.2, -22), VERT ? 80 : 76, VERT ? .9 : 1);
      setFocus(V(0, 0, -16));
      return outdoor(ST, 'street', { focus: V(0, 0, -16) });
    },
    overlay(lt) { waveBanner(lt, 2.0, 4.9, `${L('DALGA', 'WAVE')} 1`, L('HAYATTA KAL!', 'SURVIVE!')); },
  };
  // 10 — aksiyon + kristaller
  SHOT[10] = {
    s: 42, d: 6,
    enter() {
      const B = this.but = addToStage(sChar('butcher'), -2.2, -22, PI);
      const E = this.eng = addToStage(sChar('engineer'), .9, -21.4, PI);
      const VT = this.vet = addToStage(sChar('veteran'), 3.2, -19.6, PI * .95);
      const C = this.cou = addToStage(sChar('courier'), -.5, -17, PI);
      this.cry = [];
      this.zs = [];
      const Z = (type, x, z, o = {}) => { const zz = mkZ(type, 800 + this.zs.length, x, z, Object.assign({ goal: V(x * .5, 0, -20), speed: 1.3, stop: 1.2 }, o)); this.zs.push(zz); return zz; };
      const die = (zz, t, kind, o, from) => { zz.death = Object.assign({ t, kind }, o); const p = zAt(zz, t); blood(t, p, o.dir ? o.dir.clone().normalize() : null, .9); crystals(this.cry, t, p, 3 + (hash(t) * 3 | 0), 3.0 + this.cry.length * .02, tt => this.cou.handR.getWorldPosition(V())); };
      const a = Z('walker', -2.6, -24.6), b = Z('runner', -1.2, -25.6, { speed: 2 }), c = Z('walker', 1.0, -24.4, { speed: .9 }), d = Z('fat', -3.6, -27, { speed: 1.2 });
      const vs = [Z('walker', 3.5, -27), Z('runner', 5.2, -29, { speed: 2.2 }), Z('walker', 2.2, -30), Z('walker', 6, -31), Z('fat', 4.2, -33, { speed: 1.5 })];
      die(a, .62, 'fly', { power: 2.4, up: 2.5, dir: V(-.6, 0, -1) }); die(b, .7, 'fly', { power: 2.6, up: 2.5, dir: V(.3, 0, -1) }); cue(.5, 'swing_heavy'); cue(.65, 'hit_flesh'); cue(.7, 'splat', .7);
      die(c, 1.35, 'fall', { dir: V(0, 0, -1) }); cue(1.05, 'chainsaw', .8); burst(1.1, zAt(c, 1.1), { n: 60, color: [.3, .8, .1], spd: 4, grav: 8, life: .5, size: .06, add: false });
      die(d, 2.7, 'fly', { power: 3, up: 3, dir: V(-.3, 0, -1) }); cue(2.55, 'swing_heavy'); cue(2.7, 'hit_flesh');
      vs.forEach((zz, i) => { const t = 1.85 + i * .32; const tp = zAt(zz, t); tracer(t, V(3.4, 1.45, -20.4), tp); die(zz, t, 'fly', { power: 2, up: 1.5, dir: V(.2, 0, -1) }); });
      for (let t = 1.75; t < 3.5; t += .09) { cue(t, 'shot_smg', .45); flash(t, V(3.4, 1.45, -20.5), 0xffc070, 120, .06); burst(t, V(3.7, 1.5, -20.2), { n: 1, color: [.9, .7, .2], spd: 2.5, grav: 9.8, life: .6, size: .03, dir: V(1, 1, 0), spread: .3 }); }
      for (let i = 0; i < 8; i++) cue(3.1 + i * .3, 'pickup', .55);
    },
    update(lt, ST) {
      const { but, eng, vet, cou } = this;
      idle(but, lt); if (lt > .35 && lt < 1.0) { const p = clamp((lt - .45) / .25); but.armR.rotation.set(lerp(-2.6, -1.0, easeIn(p)), 0, lerp(.9, -.6, p)); but.torso.rotation.y = lerp(.7, -.7, easeIn(p)); }
      if (lt > 2.3 && lt < 3.0) { const p = clamp((lt - 2.45) / .25); but.armR.rotation.set(lerp(-3.1, -.7, easeIn(p)), 0, 0); but.torso.rotation.x = lerp(-.2, .45, easeIn(p)); }
      idle(eng, lt); if (lt > .9 && lt < 1.6) { eng.armR.rotation.set(-1.5, 0, .1); eng.foreR.rotation.x = -.1; eng.g.position.z = -21.4 - smooth(.9, 1.1, lt) * .6; const bit = eng.wpn.children[0].userData.bit; if (bit) bit.rotation.y = lt * 80; }
      idle(vet, lt); if (lt > 1.6 && lt < 3.6) { aim(vet, Math.abs(Math.sin(lt * 35)) * .3); vet.g.rotation.y = PI * .95 + Math.sin(lt * 2) * .15; }
      // kurye kristalleri toplar
      if (lt < 2.9) { idle(cou, lt); cou.g.position.set(-.5, 0, -17); }
      else { run(cou, lt); const k = (lt - 2.9) / 3.1; cou.g.position.set(-.5 + Math.sin(k * 5) * 2.5, 0, -17 - k * 11); cou.g.rotation.y = PI + Math.cos(k * 5) * .6; cou.armR.rotation.set(-1.2, 0, .2); }
      cou.wpn.visible = false;
      this.zs.forEach(z => updZombie(z, lt));
      [but, eng, vet, cou].forEach(h => h.g.updateMatrixWorld(true));
      updCrystals(this.cry, lt);
      const k = lt / 6;
      setCam(V(-6.5 + k * 2.5, 1.2 + k * .6, -16.5 - k * 3.5), V(.5, 1.0, -25 - k * 2), VERT ? 76 : 66, VERT ? .9 : 1);
      setFocus(V(0, 0, -23));
      return outdoor(ST, 'street', { focus: V(0, 0, -23) });
    },
    overlay() {},
  };
  // 11 — silah dükkânı: kristaller, iki tabanca birleşir
  const IG = p => IN_GUN.clone().add(p);
  SHOT[11] = {
    s: 48, d: 5,
    enter() {
      this.cou = addToStage(sChar('courier'), IN_GUN.x + .2, IN_GUN.z - .4, PI);
      this.eng = addToStage(sChar('engineer'), IN_GUN.x + 1.6, IN_GUN.z - .1, PI * 1.15);
      this.cry = [];
      for (let i = 0; i < 26; i++) { const m = new THREE.Mesh(gemGeo, gemMat); stage.add(m); this.cry.push({ m, t0: .3 + i * .035, x: (hash(i) - .5) * .9, z: (hash(i + 9) - .5) * .5 }); }
      cue(.3, 'pickup', .6); cue(.6, 'pickup', .6); cue(.9, 'pickup', .6); cue(1.4, 'shield', .7); cue(2.6, 'level_up', 1); cue(2.65, 'buy', .8); cue(2.3, 'voice:muhendis_1', 1);
    },
    update(lt, ST) {
      const { cou, eng } = this;
      idle(cou, lt); cou.wpn.visible = false; cou.torso.rotation.x = .25; cou.armR.rotation.set(-1.2, 0, .3); cou.armL.rotation.set(-1.2, 0, -.3); cou.foreL.rotation.x = cou.foreR.rotation.x = -.6;
      idle(eng, lt); eng.wpn.visible = false; eng.head.rotation.y = -.3; if (lt > 2.3) { eng.armR.rotation.set(-1.0 + Math.sin(lt * 4) * .2, 0, .3); eng.foreR.rotation.x = -1; }
      this.cry.forEach((c, i) => {
        const u = clamp((lt - c.t0) / .4);
        c.m.visible = lt > c.t0;
        const y = lerp(1.55, 1.12, easeIn(u)) + (u >= 1 ? Math.floor(i / 8) * .06 : 0);
        c.m.position.copy(IG(V(c.x * (.3 + .7 * u), y, -1.35 + c.z))); c.m.rotation.set(i, lt * (u < 1 ? 6 : 0) + i, 0);
      });
      const glow = smooth(1.3, 2.0, lt), merge = smooth(2.0, 2.6, lt);
      PIS[0].position.copy(V(lerp(-.5, 0, merge), 2.25 + glow * .35, -3.55 + glow * .4)).add(V(0, 0, 0)); PIS[1].position.copy(V(lerp(.5, 0, merge), 2.25 + glow * .35, -3.55 + glow * .4));
      PIS[0].visible = PIS[1].visible = lt < 2.62; PIS[2].visible = lt >= 2.62;
      PIS[0].rotation.y = PIS[1].rotation.y = PI / 2 + lt * 3 * glow;
      PIS[2].position.set(0, 2.6 + Math.sin(lt * 3) * .05, -3.15); PIS[2].rotation.y = lt * 2;
      for (const p of PIS) if (p.visible) { const w = IG(p.position); light(w, p === PIS[2] ? 0xffd060 : 0x60ff80, p === PIS[2] ? 20 : 6 * glow, 4); for (let i = 0; i < 12; i++) { const a = i / 12 * PI * 2 + lt * 2; pAdd(PADD, w.x + Math.cos(a) * .3, w.y + Math.sin(a * 2) * .1, w.z + Math.sin(a) * .3, p === PIS[2] ? 1 : .3, p === PIS[2] ? .8 : 1, .3, .6, .1); } }
      if (lt > 2.6 && lt < 3.0) burst(2.62, IG(V(0, 2.6, -3.15)), { n: 80, color: [1, .85, .3], spd: 4, grav: 0, life: .7, size: .06, drag: 2 });
      const cryC = IG(V(0, 1.2, -1.35)); light(cryC, 0x40ff60, 6, 4); light(IG(V(1.5, 3.2, 1)), 0xffe0c0, 25, 12);
      light(IG(V(-2, 3, 2)), 0xff3020, 12, 10);
      const k = easeInOut(lt / 5);
      setCam(IG(V(lerp(-2.6, -1.4, k), lerp(2.2, 2.3, k), lerp(2.6, 1.2, k))), IG(V(0, lerp(1.3, 2.2, smooth(1.2, 2.4, lt)), lerp(-1.4, -3.0, smooth(1.2, 2.4, lt)))), VERT ? 70 : 60, VERT ? .9 : 1);
      setFocus(IN_GUN.clone(), V(2, 8, 4));
      return { fog: pal('interior'), focus: IN_GUN.clone(), rain: false, noFire: true, ST, fxT: lt };
    },
    overlay(lt) { sub(lt, 2.3, 4.9, T.MUH, T.sub_muh); },
  };
  // 12 — montaj: dalga 7 / 13 / 18 ve yeni dostlar
  SHOT[12] = {
    s: 53, d: 6,
    enter() {
      const M_ = this.mi = addToStage(sChar('miner'), -1, -12, PI);
      const HU = this.hu = addToStage(sChar('hunter'), -12, -22, PI / 2); HU.g.position.y = 12.5;
      mk(gBox(3, .3, 3), M(0x2a2c30), -12, 12.35, -22, stage);
      const BX = this.bx = addToStage(sChar('boxer'), 1, -16, PI);
      const CM = this.cm = addToStage(sChar('chemist'), -1, -14, PI);
      this.zs = [];
      const Z = (x, z, t, kind, o = {}, sub = 0) => { const zz = mkZ(o.type || 'walker', 900 + this.zs.length, x, z, { goal: V(x, 0, z + 20), speed: .8, stop: 0, lod: false }); zz.death = Object.assign({ t, kind }, o); zz.sub = sub; this.zs.push(zz); return zz; };
      // a) madenci dinamit (0-1.5)
      const dyn = weapon('dynamite'); proj(.3, .85, V(-.8, 2, -12.4), V(-.5, .3, -18), 1.2, dyn, { trail: { c: [1, .7, .3], a: .9, s: .07, add: true } });
      boom(.88, V(-.5, .4, -18), 1.4);
      for (let i = 0; i < 5; i++) { const zz = Z(-.5 + (hash(i) - .5) * 4, -19.5 - hash(i + 4) * 2, .88, 'fly', { power: 4, up: 6, dir: V(hash(i) - .5, 0, -1) }, 0); blood(.89, zAt(zz, .88), V(0, 1, -1), .7); }
      cue(.25, 'throw');
      // b) avcı çatıdan (1.5-3.0)
      const tz = Z(-2, -30, 2.25, 'fall', {}, 1); tracer(2.25, V(-11.3, 13.8, -22), zAt(tz, 2.25, 1.7)); blood(2.27, zAt(tz, 2.25, 1.7), V(0, .3, -1), 1.2); cue(2.25, 'shot_sniper', 1); flash(2.25, V(-11.3, 13.8, -22), 0xffc070, 220, .1);
      for (let i = 0; i < 4; i++) Z(-4 + i * 2.2, -33 - hash(i) * 3, 99, 'fall', {}, 1);
      // c) boksör (3.0-4.5)
      const bz = Z(1, -17.4, 3.55, 'launch', { power: 1.2, up: 9, dir: V(0, 0, -1), type: 'walker' }, 2); bz.goal = V(1, 0, -17.4); bz.start = V(1, 0, -17.4);
      blood(3.55, V(1, 1.6, -17.3), V(0, 1, -.3), .8); burst(3.55, V(1, 1.6, -17.2), { n: 40, color: [1, .8, .3], spd: 6, grav: 4, life: .3, size: .05 }); cue(3.4, 'swing_heavy'); cue(3.55, 'crit', 1); cue(3.55, 'hit_flesh'); shake(3.55, .14, .3);
      // d) kimyager asit (4.5-6)
      for (let i = 0; i < 3; i++) Z(-2 + i * 1.6, -18.5 - hash(i) * .8, 5.0 + i * .15, 'melt', {}, 3);
      pool(4.9, V(-.5, 0, -18.6), 2.1); cue(4.6, 'flame', .8); cue(5.0, 'scream', .4);
    },
    update(lt, ST) {
      const s = Math.min(3, Math.floor(lt / 1.5));
      setGraf([7, 13, 13, 18][s]);
      [this.mi, this.hu, this.bx, this.cm].forEach((h, i) => { h.g.visible = i === s; idle(h, lt); });
      this.zs.forEach(z => { z.h.g.visible = z.sub === s; updZombie(z, lt); });
      const ph = lt - s * 1.5;
      if (s === 0) { const h = this.mi; h.wpn.visible = true; if (lt > .1 && lt < .6) { const p = clamp((lt - .1) / .25); h.armL.rotation.set(lerp(.4, -3.4, easeIn(p)), 0, .2); if (p >= 1) h.armL.rotation.x = lerp(-3.4, -1.6, clamp((lt - .35) / .2)); h.torso.rotation.x = lerp(-.25, .35, p); } setCam(V(1.8, 1.4, -8.6), V(-.6, 1.5, -17), VERT ? 70 : 62, VERT ? .9 : 1); }
      if (s === 1) { const h = this.hu; aim(h, lt > 2.25 && lt < 2.5 ? Math.exp(-(lt - 2.25) * 10) : 0); h.armR.rotation.x -= -.5; h.armL.rotation.x -= -.5; h.torso.rotation.x = .3; setCam(V(-13.4, 13.9, -21.0 + ph * .1), V(-3, 1, -30), VERT ? 56 : 48, VERT ? .9 : 1); }
      if (s === 2) { const h = this.bx; h.g.position.z = -16 - smooth(0, .4, ph) * .3; if (lt > 3.35 && lt < 3.8) { const p = Math.sin(clamp((lt - 3.38) / .3) * PI); h.armR.rotation.set(lerp(-.6, -2.7, p), 0, .2); h.foreR.rotation.x = lerp(-1.8, -1.0, p); h.root.position.y += p * .12; } setCam(V(3.6, .7, -13.6), V(.6, 2.2, -17.5), VERT ? 70 : 60, VERT ? .9 : 1); }
      if (s === 3) {
        const h = this.cm; h.armR.rotation.set(-1.45, 0, .1); h.foreR.rotation.x = -.05; h.g.updateMatrixWorld(true);
        const mz = h.wpn.localToWorld(V(0, -.56, 0));
        if (lt > 4.6) for (let i = 0; i < 60; i++) { const u = ((lt * 2.2 + i / 60) % 1); const p = mz.clone().lerp(V(-.5 + Math.sin(i) * .3, .2, -18.4), u); p.y += Math.sin(u * PI) * .5; pAdd(PADD, p.x, p.y, p.z, .35, 1, .25, .8, .07 + u * .1); }
        light(mz, 0x50ff40, 30, 8);
        setCam(V(-3.8, 1.5, -11.8), V(-.4, 1.0, -17.5), VERT ? 70 : 62, VERT ? .9 : 1);
      }
      setFocus(V(0, 0, -17));
      return outdoor(ST, 'street', { focus: V(0, 0, -17), fxT: lt, flashCuts: [1.5, 3, 4.5] });
    },
    overlay(lt) {
      const s = Math.min(3, Math.floor(lt / 1.5));
      const n = [7, 13, 13, 18][s];
      waveBanner(lt, s === 2 ? 3.0 : s * 1.5, s === 1 ? 4.5 : (s + 1) * 1.5, `${L('DALGA', 'WAVE')} ${n}`, [L('MADENCİ · DİNAMİT', 'MINER · DYNAMITE'), L('AVCI · AV TÜFEĞİ', 'HUNTER · RIFLE'), L('BOKSÖR · MUŞTA', 'BOXER · BRASS KNUCKLES'), L('KİMYAGER · ASİT', 'CHEMIST · ACID')][s]);
    },
  };
  // 13 — Eski Asker'in ULTİ'si
  SHOT[13] = {
    s: 59, d: 4,
    enter() {
      const h = this.h = addToStage(sChar('veteran'), 0, -20, PI);
      this.zs = [];
      for (let i = 0; i < 18; i++) { const x = (hash(i) - .5) * 10, z = -26 - hash(i + 3) * 10; const zz = mkZ(i % 4 ? 'walker' : 'runner', 1000 + i, x, z, { goal: V(0, 0, -20), speed: 1.4, stop: 2, lod: true }); const t = 1.9 + i * .1; zz.death = { t, kind: 'fly', power: 3, up: 2, dir: V(x * .1, 0, -1) }; blood(t, zAt(zz, t), V(0, .3, -1), .7); tracer(t, V(.3, 1.5, -20.8), zAt(zz, t)); this.zs.push(zz); }
      for (let t = 1.75; t < 3.9; t += .07) { cue(t, 'shot_smg', .5); flash(t, V(.3, 1.5, -21), 0xffb060, 140, .05); }
      [2.2, 2.8, 3.4].forEach((t, i) => { boom(t + .3, V((i - 1) * 3, .4, -30), 1.2, { sfx: true }); cue(t, 'shot_rocket', .8); });
      cue(.1, 'ulti', 1); cue(.85, 'voice:asker_2', 1); cue(1.6, 'crit', .9);
      this.eyeM = new THREE.MeshStandardMaterial({ color: 0x111111, emissive: 0xff2010, emissiveIntensity: 0 });
      h.head.children.forEach(m => { if (m.geometry === gSph(0.026, 6, 5)) m.material = this.eyeM; });
    },
    update(lt, ST) {
      const h = this.h;
      idle(h, lt); h.wpn.visible = true;
      const rage = smooth(.5, 1.2, lt);
      h.watch.material.emissiveIntensity = (Math.sin(lt * 18) > 0 ? 4 : .5) * (1 - rage * .2);
      this.eyeM.emissiveIntensity = 6 * rage;
      if (lt < 1.4) { h.armL.rotation.set(-1.6, 0, -.6); h.foreL.rotation.x = -1.2; h.head.rotation.x = .15 * (1 - rage); if (h.mouth) h.mouth.scale.x = 1 + rage * .8; }
      else { const rec = Math.abs(Math.sin(lt * 45)); aim(h, rec * .25); h.g.rotation.y = PI + Math.sin(lt * 1.6) * .3; }
      this.zs.forEach(z => updZombie(z, lt));
      if (lt > 1.7) for (let i = 0; i < 4; i++) burst(lt, V(.5, 1.5, -20.2), { n: 1, color: [.95, .75, .25], spd: 2, grav: 2, life: 1.6, size: .035, dir: V(1, 1, .3), spread: .4, drag: .5 });
      light(h.g.position.clone().add(V(0, 1.8, .4)), 0xff2010, 30 * rage, 4);
      let cam, look;
      if (lt < 1.5) { cam = V(.25, 1.82, -21.05 + lt * .05); look = V(0, 1.78, -20); }
      else { const k = easeOut((lt - 1.5) / 1.2); cam = V(lerp(.25, 1.9, k), lerp(1.82, 2.0, k), lerp(-21.05, -16.8, k)); look = V(-.5, 1.2, -27); light(V(.4, 2, -21), 0xffb060, 60 * Math.abs(Math.sin(lt * 40)), 8); }
      setCam(cam, look, lt < 1.5 ? (VERT ? 44 : 38) : (VERT ? 70 : 62), VERT ? .9 : 1);
      setFocus(V(0, 0, -22));
      return outdoor(ST, 'street', { focus: V(0, 0, -22), fxT: lt });
    },
    overlay(lt) {
      sub(lt, .85, 1.9, T.ASKER, T.sub_asker2);
      // öfke barı
      const a = smooth(0, .2, lt) * (1 - smooth(3.6, 4, lt)); const f = smooth(.1, 1.3, lt) * (1 - smooth(1.8, 3.8, lt) * .9);
      const bw = W * (VERT ? .6 : .3), bx = W / 2 - bw / 2, by = H * (VERT ? .1 : .08);
      ctx.save(); ctx.globalAlpha = a; ctx.fillStyle = 'rgba(0,0,0,.6)'; ctx.fillRect(bx, by, bw, 22 * U); ctx.fillStyle = lt > 1.3 && Math.sin(lt * 20) > 0 ? '#ff6a4a' : '#d01a1c'; ctx.fillRect(bx + 3 * U, by + 3 * U, (bw - 6 * U) * f, 16 * U); ctx.restore();
      if (lt > 1.3) txt(L('ULTİ!', 'ULTI!'), W / 2, by + 70 * U, { size: 70 * U, color: '#ff3a2a', alpha: a, scale: 1 + (1 - easeOut((lt - 1.3) / .2)) * .5, sp: 6 });
    },
  };
  // 14 — dalga 20: şafak yerine Kıyamet Lordu
  function makeTitan() {
    const h = makeHuman({ skin: 0x6a7a58, shirt: 0x4a5040, pants: 0x3a3a30, eyeGlow: 0x80ff30, bulk: 1.6 });
    h.type = 'boss'; h.zph = 0;
    const bone = M(0xd8d0b8, { r: .6 }), vein = M(0x60ff30, { e: 0x40ff20, ei: 2.5 });
    mk(gBox(.5, .2, .4), bone, -.36, .58, 0, h.torso).rotation.z = .3; mk(gBox(.5, .2, .4), bone, .36, .58, 0, h.torso).rotation.z = -.3;
    for (let i = 0; i < 4; i++) mk(gBox(.42 - i * .04, .07, .06), bone, 0, .5 - i * .11, .17, h.torso);
    mk(gHemi(.2), bone, 0, .2, 0, h.head).scale.set(1.05, .7, 1.1);
    const R = rng(4);
    for (let i = 0; i < 16; i++) { const v = mk(gCyl(.008, .008, .2 + R() * .2, 4), vein, (R() - .5) * .45, R() * .5, (R() < .5 ? .17 : -.17), h.torso, false); v.rotation.z = (R() - .5) * 1.5; }
    for (const a of [h.armL, h.armR, h.legL, h.legR]) for (let i = 0; i < 3; i++) { const v = mk(gCyl(.008, .008, .18, 4), vein, (R() - .5) * .1, -.1 - R() * .3, .07, a, false); v.rotation.z = (R() - .5); }
    h.mouth = mk(gBox(.16, .05, .03), M(0x80ff30, { e: 0x60ff20, ei: 3 }), 0, .05, .16, h.head, false);
    h.eye = h.head.children.find(m => m.material && m.material.emissiveIntensity >= 3);
    h.g.scale.setScalar(13);
    return h;
  }
  SHOT[14] = {
    s: 63, d: 5,
    enter() {
      this.team = ['miner', 'hunter', 'butcher', 'courier', 'veteran', 'engineer', 'boxer', 'chemist', 'medic'].map((id, i) => addToStage(sChar(id), (i - 4) * 1.25, -40 - Math.abs(i - 4) * .3, PI));
      this.ti = makeTitan(); this.ti.g.position.set(0, -30, -150); stage.add(this.ti.g);
      this.cars = [[-4, -102, 0x5a1a18], [3, -96, 0x1a3a5a], [-1, -112, 0x3a3a30], [5, -108, 0x2a2a20]].map(([x, z, c], i) => ({ g: car(x, z, hash(i) * 3, c, stage), x, z, i }));
      cue(2.95, 'boss_roar', 1); cue(3.0, 'scream', .9); cue(3.3, 'car_crash', 1); cue(3.4, 'explosion', .7); cue(.2, 'wave_start', .8); shake(3.0, .3, 1.6);
      for (const c of this.cars) burst(3.3, V(c.x, .5, c.z), { n: 30, color: [.2, .18, .16], spd: 5, grav: 2, life: 1.5, size: 1.2, add: false, grow: 1, alpha: .5 });
    },
    update(lt, ST) {
      this.team.forEach((h, i) => { idle(h, lt + i); h.head.rotation.x = -.15 - smooth(2, 3, lt) * .25; if (lt > 3.2) h.g.position.z = -40 - Math.abs(i - 4) * .3 + smooth(3.2, 3.6, lt) * .5; });
      const ti = this.ti; resetPose(ti);
      const rise = easeOut((lt - 1.5) / 1.6); ti.g.position.y = lerp(-30, 0, clamp(rise));
      zombiePose(ti, lt * .4, 0);
      if (lt > 2.8) { const p = Math.sin(clamp((lt - 2.8) / 1.6) * PI); ti.head.rotation.x = -.6 * p; ti.armL.rotation.set(-.6 * p, 0, 1.0 * p); ti.armR.rotation.set(-.6 * p, 0, -1.0 * p); ti.mouth.scale.y = 1 + 4 * p; }
      for (const c of this.cars) { const t = lt - 3.3; if (t > 0) { const vx = (c.x > 0 ? 1 : -1) * (3 + c.i); c.g.position.set(c.x + vx * t, Math.max(0, 14 * t - 4.9 * t * t), c.z + 6 * t); c.g.rotation.set(t * 3, 0, t * 2 * (c.i % 2 ? 1 : -1)); } }
      // şafak ışığı -> titan gölgesi
      const dawn = smooth(0, 1.4, lt) * (1 - smooth(1.6, 3.0, lt) * .6);
      const dens = pal('titan', 1 - dawn, 'dawn');
      if (lt > 3.0) light(V(0, 30, -140), 0x60ff30, 400, 80);
      const k = lt / 5;
      setCam(V(.8, .9 + k * .4, -34 + k * 1), V(0, lerp(4, 16, smooth(1.4, 3.2, lt)), -120), VERT ? 70 : 58, VERT ? .9 : 1);
      setFocus(V(0, 0, -45));
      return outdoor(ST, 'titan', { focus: V(0, 0, -45), fog: dens, palDone: true, fxT: lt, ember: 40 });
    },
    overlay(lt) { waveBanner(lt, .2, 2.6, `${L('DALGA', 'WAVE')} 20`, L('SON DALGA', 'FINAL WAVE')); waveBanner(lt, 3.15, 5.0, L('KIYAMET LORDU', 'THE DOOM LORD'), `${L('DALGA', 'WAVE')} 20 · BOSS`); },
  };
  // 15 — hep birlikte saldırı (ağır çekim), titan yıkılır
  SHOT[15] = {
    s: 68, d: 6,
    enter() {
      this.team = ['miner', 'hunter', 'butcher', 'courier', 'veteran', 'boxer'].map((id, i) => addToStage(sChar(id), (i - 2.5) * 1.6, -50, PI));
      this.ti = makeTitan(); this.ti.g.position.set(0, 0, -84); stage.add(this.ti.g);
      // ağır çekim zamanı: 1.2-4.6 arası 0.3x
      const tw = this.tw = lt => (lt < 1.2 ? lt : lt < 4.6 ? 1.2 + (lt - 1.2) * .3 : 2.22 + (lt - 4.6));
      const dyn = weapon('dynamite'); dyn.scale.setScalar(2.5);
      proj(1.25, 1.9, V(-4, 2.4, -56), V(-1.5, 9, -80), 2.5, dyn, { trail: { c: [1, .7, .3], a: .9, s: .12, add: true }, spin: 6 });
      boom(1.92, V(-1.5, 9, -80), 3, { sfx: false });
      tracer(1.7, V(-2.2, 1.6, -57), V(.3, 22.6, -82)); burst(1.72, V(.3, 22.6, -82), { n: 80, color: [.4, 1, .2], spd: 8, grav: 6, life: 1, size: .25, add: false }); flash(1.7, V(-2.2, 1.6, -57), 0xffc070, 200, .1);
      burst(2.0, V(2, 4, -82), { n: 120, color: [.3, .9, .15], spd: 7, grav: 9, life: 1.2, size: .2, add: false });
      boom(2.3, V(0, 8, -84), 6, { green: true, color: 0x9aff40, sfx: false });
      cue(1.15, 'gen:heart', 1); cue(1.3, 'throw', .8); cue(2.87, 'shot_sniper', .9); cue(3.27, 'explosion', .8); cue(3.53, 'swing_heavy', .9); cue(3.53, 'hit_flesh', .9); cue(4.45, 'boss_roar', .7); cue(4.68, 'explosion', 1); cue(4.75, 'car_crash', .8);
    },
    update(lt, ST) {
      const tw = this.tw(lt);
      const ti = this.ti; resetPose(ti); zombiePose(ti, tw * .4, .3);
      const fall = easeIn(clamp((tw - 2.15) / .9));
      ti.root.rotation.x = -fall * 1.45; ti.armL.rotation.x = -2.5 * fall; ti.armR.rotation.x = -2.2 * fall;
      if (tw > 1.98 && tw < 2.2) ti.legR.rotation.x = .5;
      this.team.forEach((h, i) => {
        const id = h.id.slice(2);
        run(h, tw * .9 + i); h.g.position.z = -50 - Math.min(tw, 2) * 5.5;
        if (id === 'miner' && tw > 1.0 && tw < 1.4) { const p = clamp((tw - 1.05) / .2); h.armR.rotation.set(lerp(.4, -3.6, easeIn(p)), 0, -.2); h.wpn.visible = false; }
        if (id === 'hunter' && tw > 1.4 && tw < 1.9) { resetPose(h); stance(h, tw); aim(h); h.armR.rotation.x -= .5; h.armL.rotation.x -= .5; }
        if (id === 'butcher' && tw > 1.75) { h.g.rotation.y = PI + (tw - 1.75) * 18; h.armR.rotation.set(-1.5, 0, -1.3); h.g.position.x = (2 - 2.5) * 1.6 + smooth(1.6, 1.9, tw) * 3.5; }
      });
      const k = lt / 6;
      setCam(V(lerp(5.5, 3.5, k), lerp(1.2, 2.2, k), lerp(-46, -54, k)), V(-.5, lerp(5, 9, k), -80), VERT ? 76 : 66, VERT ? .9 : 1);
      setFocus(V(0, 0, -60));
      return outdoor(ST, 'titan', { focus: V(0, 0, -60), fxT: tw, rainSpeed: lt > 1.2 && lt < 4.6 ? .3 : 1, ember: 60 });
    },
    overlay() {},
  };
  // 16 — Boss Sandığı
  SHOT[16] = {
    s: 74, d: 4,
    enter() {
      this.chest = makeChest(); this.chest.position.set(0, 0, -62); this.chest.rotation.y = 0; stage.add(this.chest);
      this.cou = addToStage(sChar('courier'), 0, -60.2, PI);
      this.team = ['butcher', 'miner', 'hunter', 'boxer', 'veteran'].map((id, i) => addToStage(sChar(id), (i - 2) * 1.5 + (i >= 2 ? 1.2 : -1.2) * .6, -58.2 + Math.abs(i - 2) * .3, PI));
      burst(0, V(0, 1, -64), { n: 60, color: [.2, .19, .17], spd: 2, grav: -.4, life: 4, size: 2.2, add: false, drag: 1.5, grow: .5, alpha: .45 });
      cue(1.0, 'buy', .8); cue(1.05, 'victory', 1); cue(1.2, 'level_up', .7);
      burst(1.15, V(0, 1, -62), { n: 90, color: [1, .8, .3], spd: 5, grav: 5, life: 1.4, size: .08, dir: V(0, 1, 0), spread: .6 });
    },
    update(lt, ST) {
      const op = easeOut((lt - 1.0) / .35);
      this.chest.userData.lid.rotation.x = lt > 1.0 ? -1.9 * op : 0; this.chest.userData.glow.visible = lt > 1.0;
      const c = this.cou; idle(c, lt); c.wpn.visible = false; c.torso.rotation.x = .35 - op * .25; c.armL.rotation.set(-1.3 + op * .3, 0, -.3); c.armR.rotation.set(-1.3 + op * .3, 0, .3);
      this.team.forEach((h, i) => { idle(h, lt + i); const laugh = lt > 1.6 ? Math.abs(Math.sin(lt * 9 + i)) * .05 : 0; h.root.position.y += laugh; h.torso.rotation.x = .2 + laugh * 2; h.head.rotation.x = -.2; });
      if (lt > 1.0) { light(V(0, 1.6, -61.6), 0xffc050, 70 + 20 * Math.sin(lt * 20), 10); for (let i = 0; i < 60; i++) { const ph = (lt * 1.2 + hash(i)) % 1; const a = hash(i + 4) * PI * 2, r = hash(i + 8) * .6; pAdd(PADD, Math.cos(a) * r, .8 + ph * 3.5, -62 + Math.sin(a) * r * .7, 1, .78, .35, (1 - ph) * .35 * op, .4 + ph * .6); } }
      let cam, look;
      if (lt < 1.5) { cam = V(2.6, 1.6, -58.5); look = V(0, .8, -62); }
      else { const k = easeOut((lt - 1.5) / 1.5); cam = V(lerp(1.6, 1.0, k), lerp(1.4, 1.6, k), lerp(-63.4, -62.8, k)); look = V(0, 1.4, -60.4); }
      setCam(cam, look, lt < 1.5 ? (VERT ? 70 : 60) : (VERT ? 56 : 50), VERT ? .9 : 1);
      setFocus(V(0, 0, -61));
      return outdoor(ST, 'titan', { focus: V(0, 0, -61), fxT: lt, ember: 40 });
    },
    overlay(lt) { if (lt > 1.0) slam([{ s: L('BOSS SANDIĞI', 'BOSS CHEST'), c: '#ffd060' }], lt, 1.05, 4.2, { size: (VERT ? 110 : 115) * U, y: VERT ? .2 : .18 }); },
  };
  // 17 — gökyüzü kırmızı kalır, telsizde dünya haritası
  const mapCanvas = document.createElement('canvas'); mapCanvas.width = 512; mapCanvas.height = 256;
  const mapTex = new THREE.CanvasTexture(mapCanvas); mapTex.colorSpace = THREE.SRGBColorSpace;
  const LAND = [[.18, .3, .12, .12], [.28, .62, .06, .16], [.5, .28, .06, .08], [.53, .55, .08, .16], [.68, .32, .16, .12], [.82, .72, .06, .06], [.62, .5, .05, .05]];
  const DOTS = []; { const R = rng(8); while (DOTS.length < 320) { const x = R(), y = R(); if (LAND.some(([cx, cy, rx, ry]) => ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < 1)) DOTS.push([x, y, R() * 6, R()]); } }
  function drawMap(lt) {
    const g = mapCanvas.getContext('2d'), w = 512, h = 256;
    g.fillStyle = '#04140e'; g.fillRect(0, 0, w, h);
    g.fillStyle = 'rgba(40,120,80,0.35)';
    for (let x = 0; x < w; x += 6) for (let y = 0; y < h; y += 6) { const u = x / w, v = y / h; if (LAND.some(([cx, cy, rx, ry]) => ((u - cx) / rx) ** 2 + ((v - cy) / ry) ** 2 < 1)) g.fillRect(x, y, 3, 3); }
    DOTS.forEach(([x, y, p, r], i) => { if (r > smooth(.2, 2.5, lt) * 1.05) return; const a = .4 + .6 * Math.abs(Math.sin(lt * 3 + p)); g.fillStyle = `rgba(255,${80 + (i % 3) * 50},60,${a})`; g.beginPath(); g.arc(x * w, y * h, 2.6, 0, PI * 2); g.fill(); });
    g.fillStyle = 'rgba(120,255,160,0.12)'; for (let y = 0; y < h; y += 4) g.fillRect(0, y, w, 1);
    mapTex.needsUpdate = true;
  }
  SHOT[17] = {
    s: 78, d: 5,
    enter() {
      this.eng = addToStage(sChar('engineer'), .6, -60, PI * 1.0);
      this.team = ['courier', 'butcher', 'veteran', 'miner', 'hunter'].map((id, i) => addToStage(sChar(id), -2.4 + i * 1.3, -58 + (i % 2) * .6, PI));
      const radio = this.radio = new THREE.Group(); stage.add(radio);
      mk(gBox(.5, .34, .14), M(0x3a3e34, { r: .6 }), 0, 0, 0, radio);
      const scr = new THREE.Mesh(new THREE.PlaneGeometry(.4, .2), new THREE.MeshBasicMaterial({ map: mapTex, toneMapped: false })); scr.position.set(0, .02, .071); radio.add(scr);
      cue(.5, 'gen:static', .7); cue(1.6, 'voice:telsiz_2', 1); cue(.2, 'gen:rumble', .9); cue(3.8, 'scream', .35); cue(4.4, 'zombie_die_2', .4);
    },
    update(lt, ST) {
      const e = this.eng; idle(e, lt); e.wpn.visible = false;
      const turn = smooth(.8, 1.6, lt);
      e.armL.rotation.set(-1.2, 0, -.5); e.armR.rotation.set(-1.2, 0, .5); e.foreL.rotation.x = e.foreR.rotation.x = -.5;
      e.g.updateMatrixWorld(true);
      const hp = e.handL.getWorldPosition(V()).lerp(e.handR.getWorldPosition(V()), .5);
      this.radio.position.copy(hp.add(V(0, .12, -.05))); this.radio.rotation.y = lerp(PI, 0, turn) + PI;
      this.team.forEach((h, i) => { idle(h, lt + i); h.head.rotation.x = -.35; });
      drawMap(lt - 1.6);
      const dens = pal('red');
      let cam, look;
      if (lt < 2.0) { const k = lt / 2; cam = V(5 - k, 1.4, -52 + k); look = V(0, 3.5, -64); }
      else { const k = easeOut((lt - 2) / 3); cam = this.radio.position.clone().add(V(0, .06, lerp(-1.1, -.6, k))); look = this.radio.position.clone(); }
      setCam(cam, look, lt < 2 ? (VERT ? 76 : 66) : (VERT ? 50 : 42), VERT ? .9 : 1);
      setFocus(V(0, 0, -60));
      return outdoor(ST, 'red', { focus: V(0, 0, -60), fog: dens, palDone: true, ember: 160, fxT: lt });
    },
    overlay(lt) { sub(lt, 1.6, 4.8, T.TELSIZ, T.sub_telsiz2, '#7aff9a'); },
  };
  // 18 — "Teslimat sürüyor."
  SHOT[18] = {
    s: 83, d: 5,
    enter() {
      this.c = addToStage(sChar('courier'), 0, -62, 0);
      this.team = ['butcher', 'veteran', 'miner', 'hunter', 'boxer', 'chemist', 'engineer', 'medic'].map((id, i) => addToStage(sChar(id), (i - 3.5) * 1.3, -65 - Math.abs(i - 3.5) * .3, 0));
      cue(.2, 'swing', .5); cue(1.3, 'shot_bow', .4); cue(2.3, 'voice:kurye_2', 1); cue(2.9, 'swing_heavy', .7); cue(3.0, 'combo', .8); cue(4.55, 'explosion', .6);
    },
    update(lt, ST) {
      const c = this.c; idle(c, lt);
      const sl = smooth(0, .8, lt);
      c.backpack.position.set(0, .34 + (1 - sl) * .3, -.36); c.backpack.rotation.z = (1 - sl) * .6;
      c.armL.rotation.set(-2.4 * (1 - sl), 0, .3); c.foreL.rotation.x = -1 * (1 - sl);
      const pull = smooth(1.3, 2.0, lt);
      c.wpn.visible = lt > 1.1;
      c.armR.rotation.set(-1.5 * pull - .1, 0, .2); c.foreR.rotation.x = -.1; if (lt > 1.1) { c.armL.rotation.set(-1.4 * pull, 0, -.3 * pull); c.foreL.rotation.x = -1.4 * pull; }
      c.head.rotation.y = .5 * smooth(2.0, 2.4, lt); if (c.mouth) { c.mouth.rotation.z = .35 * smooth(2.1, 2.4, lt); c.mouth.position.x = .015 * smooth(2.1, 2.4, lt); }
      this.team.forEach((h, i) => { idle(h, lt + i); if (lt > 2.6) { const p = smooth(2.6 + i * .04, 3.0 + i * .04, lt); h.armR.rotation.set(lerp(h.armR.rotation.x, -2.9, p), 0, -.2); h.foreR.rotation.x = lerp(h.foreR.rotation.x, -.2, p); } });
      const k = lt / 5;
      setCam(V(-1.4 + k * .5, 1.65, -58.6 + k * .4), V(.1, 1.45, -63), VERT ? 60 : 52, VERT ? .9 : 1);
      setFocus(V(0, 0, -63));
      return outdoor(ST, 'red', { focus: V(0, 0, -63), ember: 160, fxT: lt });
    },
    overlay(lt) { sub(lt, 2.3, 3.9, T.KURYE, T.sub_kurye2); const b = smooth(4.5, 4.6, lt); if (b > 0) { ctx.fillStyle = `rgba(0,0,0,${b})`; ctx.fillRect(0, 0, W, H); } },
  };
  // 19 — logo kartı
  SHOT[19] = {
    s: 88, d: 6,
    enter() { cue(.05, 'boss_roar', .5); cue(.3, 'wave_end', 1); },
    update(lt, ST) {
      setCam(V(0, 1.3, -60 + lt * .2), V(0, 10, -200), VERT ? 66 : 62, VERT ? .9 : 1);
      return outdoor(ST, 'red', { focus: V(0, 0, -70), ember: 200, rain: false, fxT: lt });
    },
    overlay(lt) {
      ctx.save(); ctx.globalAlpha = .55; ctx.fillStyle = '#000'; ctx.fillRect(0, 0, W, H); ctx.restore();
      const p = easeOut((lt - .2) / .45), cy = H * (VERT ? .36 : .33);
      if (p > 0) txt('DEADWAVE', W / 2, cy, { size: (VERT ? 190 : 220) * U, font: 'BlackOps', color: '#d8141c', alpha: p, scale: 1 + (1 - p) * .4, maxW: W * .92, shadow: 'rgba(255,40,20,0.55)', blur: 50, sp: 2 });
      const p2 = easeOut((lt - .6) / .4);
      if (p2 > 0) txt('Z O M B I E   A R E N A', W / 2, cy + (VERT ? 135 : 150) * U, { size: (VERT ? 50 : 56) * U, font: 'Oswald', alpha: p2, sp: 6, maxW: W * .9 });
      const p3 = easeOut((lt - 1.0) / .4);
      if (p3 > 0) txt(L('NE KADAR DAYANABİLİRSİN?', 'HOW LONG CAN YOU LAST?'), W / 2, H * (VERT ? .57 : .6), { size: (VERT ? 84 : 86) * U, alpha: p3, sp: 3, color: '#ffd060', maxW: W * .9, scale: 1 + (1 - p3) * .2 });
      const items = [L('13 HAYATTA KALAN', '13 SURVIVORS'), L('40 SİLAH', '40 WEAPONS'), L('SONSUZ MOD', 'ENDLESS MODE'), L('DÜNYA SIRALAMASI', 'WORLD LEADERBOARD')];
      items.forEach((s, i) => {
        const a = easeOut((lt - 1.5 - i * .15) / .3); if (a <= 0) return;
        if (VERT) txt(s, W / 2, H * (.65 + i * .042), { size: 42 * U, font: 'Oswald', alpha: a, sp: 8 });
        else txt(s, W * (.2 + i * .2), H * .72, { size: 36 * U, font: 'Oswald', alpha: a, sp: 8 });
      });
      const p4 = easeOut((lt - 2.3) / .4);
      if (p4 > 0) txt(L("YAKINDA GOOGLE PLAY'DE", 'COMING SOON TO GOOGLE PLAY'), W / 2, H * (VERT ? .86 : .86), { size: (VERT ? 50 : 46) * U, font: 'Oswald', alpha: p4, sp: 10, color: '#7aff9a', maxW: W * .9 });
      const fo = smooth(5.5, 6, lt); if (fo > 0) { ctx.save(); ctx.globalAlpha = fo; ctx.fillStyle = '#000'; ctx.fillRect(0, 0, W, H); ctx.restore(); }
    },
  };

  // ---------------------------------------------------------------- kurgu: tam film ve 30 sn kısa sürüm
  const FULL = Object.keys(SHOT).map(Number).map(n => ({ n, from: 0, d: SHOT[n].d }));
  const SHORTCUT = [[3, 1.3, 2.6], [5, 1.5, 2.5], [6, .9, 2.4], [10, .4, 2.8], [12, .1, 2.6], [13, .6, 2.6], [14, 1.4, 3.0], [15, 1.2, 3.0], [17, 1.4, 2.6], [18, 1.6, 3.0], [19, .6, 3.3]].map(([n, from, d]) => ({ n, from, d }));
  const CUT = SHORT ? SHORTCUT : FULL;
  let acc = 0; CUT.forEach(c => { c.at = acc; acc += c.d; });
  const DUR = acc;
  const KEEP_SHORT = new Set(['voice:kurye_2']);
  function resolve(t) {
    let c = CUT[0]; for (const x of CUT) if (t >= x.at) c = x;
    const lt = c.from + (t - c.at);
    const sh = SHOT[c.n];
    return { key: 'shot' + c.n, lt, seg: { k: 'shot' + c.n, n: c.n }, mk: () => wrap(sh), c };
  }
  function wrap(sh) {
    return {
      enter() { sh.enter(); },
      update(lt) {
        const ST = sh.s + lt;
        const info = sh.update(lt, ST) || {};
        const rs = info.rainSpeed ?? 1;
        updRain(ST * (rs < 1 ? .3 : 1) + (rs < 1 ? sh.s : 0), info.rain !== false, rs);
        if (info.rain === false) { /* iç mekân */ }
        FIRES.forEach(f => { if (f.story) f.t0 = ST > FIRE_T0 ? -1 : 1e9; });
        info.fxT = info.fxT ?? lt;
        lastInfo = info;
        return info;
      },
      overlay(lt) { subMute = SHORT && sh !== SHOT[18]; sh.overlay(lt); subMute = false; },
    };
  }
  function overlay(t, r) {
    // kesme flaşı ve kararma
    let fl = 0;
    for (const c of CUT) { const d = t - c.at; if (c.at > 0 && d >= 0 && d < .1) fl = Math.max(fl, (1 - d / .1) * .35); }
    for (const ct of (lastInfo.flashCuts || [])) { const d = r.lt - ct; if (d >= 0 && d < .1) fl = Math.max(fl, (1 - d / .1) * .5); }
    if (t < .6) { ctx.fillStyle = `rgba(0,0,0,${1 - t / .6})`; ctx.fillRect(0, 0, W, H); }
    if (fl > 0) { ctx.fillStyle = `rgba(255,245,235,${fl})`; ctx.fillRect(0, 0, W, H); }
    // sinema bantları (yalnızca yatayda)
    if (!VERT) { ctx.fillStyle = '#000'; const bh = H * .06; ctx.fillRect(0, 0, W, bh); ctx.fillRect(0, H - bh, W, bh); }
  }
  function getCues() {
    const all = [];
    for (const c of CUT) {
      A.clearStage(); SHOT[c.n].enter();
      for (const [lt, n, v] of A.cues()) {
        if (lt < c.from - .05 || lt >= c.from + c.d) continue;
        if (SHORT && n.startsWith('voice:') && !KEEP_SHORT.has(n)) continue;
        all.push([c.at + Math.max(0, lt - c.from), n, v]);
      }
    }
    return all.sort((a, b) => a[0] - b[0]);
  }
  // müzik planı (render.js okur): dosya, başlangıç (film zamanı), parça içi başlangıç, süre, ses, giriş/çıkış
  const at = n => (CUT.find(c => c.n === n) || {}).at;
  const MUSIC = SHORT ? [
    { gen: 'rain', at: 0, dur: DUR, vol: .25 },
    { file: 'music/game.ogg', at: at(5), from: 3, dur: at(14) - at(5), vol: .6, fin: .3, fout: .4, loop: true },
    { file: 'music/boss.ogg', at: at(14) + 1.6, from: 0, dur: DUR - at(14) - 1.6, vol: .7, fin: .1, fout: 1 },
  ] : [
    { gen: 'rain', at: 0, dur: 28, vol: .38, fout: 1 },
    { gen: 'rain', at: 37, dur: 26, vol: .2, fin: .5 },
    { gen: 'rain', at: 63, dur: 25, vol: .18 },
    { file: 'music/menu.ogg', at: 0, from: 0, dur: 10.5, vol: .55, fin: 1.5, fout: .4 },
    { gen: 'drone', at: 13, dur: 5.2, vol: .5, fin: 1, fout: .3 },
    { file: 'music/game.ogg', at: 18.1, from: 0, dur: 10.2, vol: .62, fin: .1, fout: .6 },
    { gen: 'drone', at: 28, dur: 7.5, vol: .45, fin: .5, fout: 1 },
    { file: 'music/game.ogg', at: 34.5, from: 0, dur: 28.5, vol: .6, fin: .6, fout: .25, loop: true },
    { file: 'music/boss.ogg', at: 66.2, from: 0, dur: 3.0, vol: .7, fin: .05, fout: .5 },
    { file: 'music/boss.ogg', at: 70.5, from: 6, dur: 7.5, vol: .55, fin: 1, fout: 1 },
    { file: 'music/menu.ogg', at: 78, from: 20, dur: 16, vol: .55, fin: 1, fout: 2 },
  ];
  window.MUSIC = MUSIC;
  window.FILM_NAME = SHORT ? 'son_teslimat_30sn' : 'son_teslimat';

  return {
    dur: DUR,
    resolve,
    fog: () => .02,
    overlay,
    getCues,
  };
}
