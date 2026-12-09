// Stilize 3D karakter (animasyon filmi görünümü): ifadeli yüz (göz, iris, göz kapağı, kaş, ağız, dudak senkronu,
// gözyaşı), saç/şapka/aksesuar, katmanlı kıyafet. Eski makeHuman ile aynı eklem adlarını taşır (walk/stance çalışır).
export function toonKit(A) {
  const { THREE, M, MB, mk, gBox, gCap, gSph, gCyl, gTor, geo, canvasTex, hash, rng, clamp, lerp, PI, V } = A;

  const mats = {};
  function SM(c, o = {}) { // ten / kumaş malzemesi
    const k = c + JSON.stringify(o);
    if (!mats[k]) mats[k] = new THREE.MeshStandardMaterial({ color: c, roughness: o.r ?? .62, metalness: o.m ?? 0, emissive: o.e ?? 0, emissiveIntensity: o.ei ?? 1, transparent: !!o.tr, opacity: o.op ?? 1, side: o.ds ? THREE.DoubleSide : THREE.FrontSide, map: o.map || null, depthWrite: o.dw ?? true });
    return mats[k];
  }
  const skinM = c => SM(c, { r: .55, e: new THREE.Color(c).multiplyScalar(.12).getHex(), ei: 1 });
  const S = (r, w = 20, h = 14) => gSph(r, w, h);
  const hemiTop = r => geo('ht' + r, () => new THREE.SphereGeometry(r, 18, 9, 0, PI * 2, 0, PI / 2));
  const capPart = (r, t0, t1) => geo(`cp${r},${t0},${t1}`, () => new THREE.SphereGeometry(r, 20, 12, 0, PI * 2, t0, t1));
  const ring = (r, t) => geo(`rg${r},${t}`, () => new THREE.TorusGeometry(r, t, 8, 24));
  const arcG = (r, t, a) => geo(`ar${r},${t},${a}`, () => new THREE.TorusGeometry(r, t, 6, 16, a));
  const rbox = (w, h, d, s = .2) => geo(`rb${w},${h},${d},${s}`, () => { // yuvarlatılmış kutu
    const g = new THREE.BoxGeometry(w, h, d, 6, 6, 6); const p = g.attributes.position; const v = new THREE.Vector3();
    const hx = w / 2, hy = h / 2, hz = d / 2, r = Math.min(hx, hy, hz) * s * 4;
    for (let i = 0; i < p.count; i++) {
      v.fromBufferAttribute(p, i);
      const cx = Math.max(-hx + r, Math.min(hx - r, v.x)), cy = Math.max(-hy + r, Math.min(hy - r, v.y)), cz = Math.max(-hz + r, Math.min(hz - r, v.z));
      const dx = v.x - cx, dy = v.y - cy, dz = v.z - cz, L = Math.hypot(dx, dy, dz) || 1;
      if (L > 1e-6 && (Math.abs(dx) > 1e-6 || Math.abs(dy) > 1e-6 || Math.abs(dz) > 1e-6)) p.setXYZ(i, cx + dx / L * r, cy + dy / L * r, cz + dz / L * r);
    }
    g.computeVertexNormals(); return g;
  });
  // kumaş dokuları
  const TX = {};
  TX.plaid = canvasTex(128, 128, (g, w) => { g.fillStyle = '#8a2a22'; g.fillRect(0, 0, w, w); g.globalAlpha = .5; g.fillStyle = '#2a1410'; for (let i = 0; i < w; i += 32) { g.fillRect(i, 0, 10, w); g.fillRect(0, i, w, 10); } g.globalAlpha = .25; g.fillStyle = '#e0c080'; for (let i = 16; i < w; i += 32) { g.fillRect(i, 0, 2, w); g.fillRect(0, i, w, 2); } });
  TX.plaid.repeat.set(2, 2);
  TX.apron = canvasTex(256, 256, (g, w) => {
    g.fillStyle = '#ece6da'; g.fillRect(0, 0, w, w); const R = rng(4);
    for (let i = 0; i < 9; i++) { g.fillStyle = `rgba(${60 + R() * 40 | 0},${120 + R() * 50 | 0},30,${.25 + R() * .35})`; g.beginPath(); g.ellipse(R() * w, 60 + R() * 190, 6 + R() * 22, 4 + R() * 14, R() * 3, 0, PI * 2); g.fill(); }
    g.fillStyle = 'rgba(0,0,0,.08)'; for (let y = 0; y < w; y += 3) g.fillRect(0, y, w, 1);
  }); TX.apron.repeat.set(1, 1);
  TX.camo = canvasTex(128, 128, (g, w) => { g.fillStyle = '#56603e'; g.fillRect(0, 0, w, w); const R = rng(9); const cs = ['#3e4a2e', '#6e6a48', '#2e3424']; for (let i = 0; i < 40; i++) { g.fillStyle = cs[i % 3]; g.beginPath(); g.ellipse(R() * w, R() * w, 6 + R() * 14, 4 + R() * 9, R() * 3, 0, PI * 2); g.fill(); } }); TX.camo.repeat.set(2, 2);
  TX.torn = canvasTex(128, 128, (g, w) => { g.fillStyle = '#fff'; g.fillRect(0, 0, w, w); const R = rng(13); for (let i = 0; i < 14; i++) { g.fillStyle = `rgba(30,25,20,${.3 + R() * .4})`; g.beginPath(); g.ellipse(R() * w, R() * w, 3 + R() * 12, 2 + R() * 6, R() * 3, 0, PI * 2); g.fill(); } for (let i = 0; i < 6; i++) { g.fillStyle = 'rgba(90,140,40,.45)'; g.beginPath(); g.arc(R() * w, R() * w, 2 + R() * 6, 0, PI * 2); g.fill(); } }); TX.torn.repeat.set(1, 1);
  TX.stubble = canvasTex(64, 64, (g, w) => { g.clearRect(0, 0, w, w); const R = rng(3); for (let i = 0; i < 900; i++) { g.fillStyle = `rgba(40,36,34,${.25 + R() * .4})`; g.fillRect(R() * w, R() * w, 1, 1); } }); TX.stubble.repeat.set(3, 3);
  TX.stubble.wrapS = TX.stubble.wrapT = THREE.RepeatWrapping;
  TX.reflect = null;

  const Z = new THREE.Vector3();
  // dudaklar: gülümseme (-1..1) ve açıklığa göre bükülen tüp eğrisi (önbellekli)
  function lipGeo(sm, op, up) {
    const q = Math.round(clamp(sm, -1, 1) * 4) / 4, o2 = Math.round(clamp(op) * 10) / 10;
    return geo(`lip${q},${up ? 0 : o2},${up}`, () => {
      const w = up ? .03 : .025, ey = q * .013 + (up ? 0 : -o2 * .006), my = up ? -q * .002 + o2 * .004 : -.007 - o2 * .028 - q * .002;
      const c = new THREE.QuadraticBezierCurve3(new THREE.Vector3(-w, ey, 0), new THREE.Vector3(0, my * 2 - ey, .006), new THREE.Vector3(w, ey, 0));
      return new THREE.TubeGeometry(c, 14, up ? .0052 : .0064, 6, false);
    });
  }

  function makeToon(o) {
    const lod = !!o.lod;
    const b = o.bulk || 1, hs = o.headScale || 1;
    const skin = skinM(o.skin || 0xd8a07a);
    const lip = SM(new THREE.Color(o.skin || 0xd8a07a).multiplyScalar(.8).lerp(new THREE.Color(0xa04040), .15).getHex(), { r: .45 });
    const hairM = SM(o.hairColor || 0x2a1a10, { r: .75 });
    const top = o.topMat || SM(o.top || 0x2458a8, { r: o.topRough ?? .8, map: o.topMap || null });
    const pants = SM(o.pants || 0x22252c, { r: .88, map: o.pantsMap || null });
    const shoe = SM(o.shoes || 0x1a1a1c, { r: .6 });
    const g = new THREE.Group(); const root = new THREE.Group(); g.add(root);
    const hips = new THREE.Group(); hips.position.y = .92; root.add(hips);
    mk(gCap(.165, .1, 12), pants, 0, .02, 0, hips).scale.set(1.3 * b, 1, .82 * b);
    const torso = new THREE.Group(); torso.position.y = .08; hips.add(torso);
    const chest = mk(gCap(.19, .28, 14), top, 0, .3, 0, torso); chest.scale.set(1.28 * b, 1, .8 * b);
    if (o.belly) mk(S(.2), top, 0, .16, .08, torso).scale.set(1.15 * b, 1, 1);
    // omuzlar
    for (const s of [-1, 1]) mk(S(.085, 12, 9), top, s * .25 * b, .5, 0, torso).scale.set(1.1, .9, 1);
    mk(gCyl(.06, .072, .14, 12), skin, 0, .62, 0, torso);
    const head = new THREE.Group(); head.position.y = .67; torso.add(head);
    const H = new THREE.Group(); H.scale.setScalar(hs); head.add(H);
    // kafa: kafatası + çene + yanaklar
    mk(S(.15, 24, 18), skin, 0, .15, 0, H).scale.set(.93, 1.04, .98);
    mk(S(.12, 20, 14), skin, 0, .075, .02, H).scale.set(.98, .82, 1.0);
    if (!lod) for (const s of [-1, 1]) mk(S(.032, 10, 8), skin, s * .066, .09, .084, H).scale.set(1, .75, .7); // yanaklar
    // burun + kulaklar
    const nose = mk(gCap(.019, .024, 8), skin, 0, .113, .142, H); nose.rotation.x = .5; nose.scale.set(o.noseW || 1, 1, o.noseL || 1);
    if (!lod) for (const s of [-1, 1]) { const e = mk(S(.034, 10, 8), skin, s * .142, .125, -.005, H); e.scale.set(.45, 1, .75); }
    // gözler
    const eyeY = .148, eyeX = .052, eyeZ = .116;
    const sclera = SM(o.zombie ? 0xcac8a0 : 0xf4f2ee, { r: .15 });
    const irisM = o.eyeGlow ? M(o.eyeGlow, { e: o.eyeGlow, ei: 3 }) : SM(o.iris || 0x4a3020, { r: .2 });
    const eyes = [], lidsU = [], lidsL = [], brows = [];
    for (const s of [-1, 1]) {
      const eg = new THREE.Group(); eg.position.set(s * eyeX, eyeY, eyeZ); H.add(eg);
      mk(S(.031, 18, 14), sclera, 0, 0, 0, eg, false);
      const ir = new THREE.Group(); eg.add(ir);
      const iris = mk(S(.0175, 14, 10), irisM, 0, 0, .022, ir, false); iris.scale.z = .5;
      if (!o.eyeGlow) mk(S(.0085, 10, 8), SM(0x050505, { r: .1 }), 0, 0, .029, ir, false);
      if (!lod) { const hl = mk(S(.0045, 6, 5), MB(0xffffff, false), s * .006 + .006, .009, .03, eg, false); hl.material = new THREE.MeshBasicMaterial({ color: 0xffffff }); eg.userData.hl = hl; }
      eyes.push(ir);
      const lu = new THREE.Group(); lu.position.set(s * eyeX, eyeY, eyeZ); H.add(lu);
      mk(hemiTop(.0345), skin, 0, 0, 0, lu, false).scale.set(1.05, 1, 1.05);
      if (!lod) { const lash = mk(arcG(.034, .0035, PI), SM(0x1a1210, { r: .6 }), 0, 0, 0, lu, false); lash.rotation.set(PI / 2, 0, 0); lash.userData.lash = 1; }
      lidsU.push(lu);
      const ll = new THREE.Group(); ll.position.set(s * eyeX, eyeY, eyeZ); H.add(ll);
      const lm = mk(hemiTop(.0335), skin, 0, 0, 0, ll, false); lm.rotation.x = PI; lm.scale.set(1.04, 1, 1.04);
      lidsL.push(ll);
      const br = new THREE.Group(); br.position.set(s * .056, .195, .128); H.add(br);
      const bm = mk(rbox(.062, .015, .02, .25), SM(o.browColor || o.hairColor || 0x2a1a10, { r: .8 }), 0, 0, 0, br, false); bm.rotation.y = s * .25;
      if (o.bushyBrows) bm.scale.set(1.15, 1.6, 1.2);
      brows.push(br);
    }
    // ağız
    const mouth = new THREE.Group(); mouth.position.set(0, .058, .128); H.add(mouth);
    const inner = mk(S(.03, 14, 10), SM(0x3a0c0c, { r: .5 }), 0, 0, -.004, mouth, false); inner.scale.set(1, .1, .45);
    const teeth = mk(gBox(.042, .012, .01), SM(0xf0ece0, { r: .3 }), 0, .008, .006, mouth, false);
    const upper = mk(lipGeo(0, 0, 1), lip, 0, 0, .009, mouth, false);
    const lower = mk(lipGeo(0, 0, 0), lip, 0, 0, .008, mouth, false);
    const corners = [];
    // gözyaşı
    const tears = [];
    if (!lod) for (const s of [-1, 1]) for (let k = 0; k < 2; k++) { const tm = mk(S(.008, 8, 6), new THREE.MeshStandardMaterial({ color: 0xbfe0ff, roughness: .02, metalness: .3, transparent: true, opacity: .85, emissive: 0x88aacc, emissiveIntensity: .5 }), s * (eyeX + .006), eyeY - .03, eyeZ + .02, H, false); tm.scale.set(.8, 1.3, .6); tm.visible = false; tm.userData = { s, k }; tears.push(tm); }

    // saç
    const hairStyle = o.hair || 'short';
    if (hairStyle !== 'none') {
      if (hairStyle === 'short' || hairStyle === 'bun' || hairStyle === 'long') {
        const hc = mk(capPart(.158, 0, PI * .48), hairM, 0, .16, -.008, H); hc.rotation.x = -.38; hc.scale.set(.96, 1.06, 1.04);
        mk(capPart(.156, PI * .3, PI * .4), hairM, 0, .15, -.03, H).rotation.x = .9; // ense
        // perçem
        if (!lod) for (let i = 0; i < 4; i++) { const f = mk(S(.04, 10, 8), hairM, -.06 + i * .04, .255, .085, H); f.scale.set(1, .55, .8); f.rotation.z = (i - 1.5) * .2; }
      }
      if (hairStyle === 'bun') { mk(S(.062, 14, 10), hairM, 0, .27, -.11, H); for (let i = 0; i < 3; i++) { const st = mk(gCap(.008, .09, 6), hairM, -.09 + i * .09 + (i === 1 ? .01 : 0), .1, .1 + (i === 1 ? -.2 : 0), H); st.rotation.z = (i - 1) * .3; st.visible = i !== 1; } }
      if (hairStyle === 'long') { mk(S(.15, 16, 12), hairM, 0, .06, -.06, H).scale.set(1.02, 1.3, .8); }
      if (hairStyle === 'curly') { const R = rng(o.seed || 7); for (let i = 0; i < 18; i++) { const a = R() * PI * 2, el = R() * .9; mk(S(.045 + R() * .015, 10, 8), hairM, Math.cos(a) * .12 * Math.cos(el), .2 + Math.sin(el) * .09, -.02 + Math.sin(a) * .11 * Math.cos(el), H); } }
      if (hairStyle === 'sides') { const sd = mk(geo('hsides', () => new THREE.SphereGeometry(.158, 20, 8, PI * .88, PI * 1.24, PI * .3, PI * .28)), hairM, 0, .15, -.01, H); sd.scale.set(1.0, 1.05, 1.02); mk(capPart(.156, 0, PI * .3), SM(o.skin, { r: .45 }), 0, .155, 0, H).scale.set(.95, 1.05, .99); }
      if (hairStyle === 'buzz') { const hc = mk(capPart(.153, 0, PI * .45), hairM, 0, .155, -.005, H); hc.rotation.x = -.3; hc.scale.set(.96, 1.04, 1.01); }
    }
    if (o.mustache) for (const s of [-1, 1]) { const m = mk(gCap(.017, .06, 8), SM(o.mustache, { r: .85 }), s * .036, .082, .143, H); m.rotation.z = s * (PI / 2 - .35); m.rotation.y = s * .25; }
    if (o.stubble) { const st = mk(capPart(.123, PI * .5, PI * .5), new THREE.MeshStandardMaterial({ map: TX.stubble, transparent: true, color: 0xffffff, roughness: 1, depthWrite: false }), 0, .078, .022, H, false); st.scale.set(1.0, .84, 1.03); }
    if (o.beard) { const bd = mk(capPart(.126, PI * .55, PI * .45), SM(o.beard, { r: .9 }), 0, .075, .02, H); bd.scale.set(1.01, .86, 1.04); }
    // şapkalar
    const hat = o.hat;
    if (hat === 'capBack') {
      const hm = SM(o.hatColor || 0xc0221a, { r: .7 });
      const c = mk(hemiTop(.162), hm, 0, .175, -.005, H); c.scale.set(.97, .85, 1.0); c.rotation.x = -.12;
      const br = mk(rbox(.17, .014, .12, .2), hm, 0, .2, -.17, H); br.rotation.x = .25;
      mk(S(.012), hm, 0, .315, 0, H);
      mk(gBox(.07, .03, .01), SM(0xffffff, { r: .5 }), 0, .19, -.155, H); // ayar bandı
    }
    if (hat === 'helmet') {
      const hm = SM(o.hatColor || 0x4e5a38, { r: .65, m: .1 });
      const c = mk(hemiTop(.185), hm, 0, .165, -.01, H); c.scale.set(.98, .82, 1.05);
      const rr = mk(ring(.18, .012), hm, 0, .165, -.01, H); rr.rotation.x = PI / 2; rr.scale.set(.98, 1.05, 1);
      for (const s of [-1, 1]) mk(gBox(.012, .13, .02), SM(0x2a2a22), s * .13, .09, .02, H);
    }
    if (hat === 'hardhat') {
      const hm = SM(0xf2c21a, { r: .35 });
      mk(hemiTop(.178), hm, 0, .18, -.005, H).scale.set(.98, .85, 1.04);
      const rr = mk(gCyl(.2, .21, .02, 24), hm, 0, .18, .01, H); rr.scale.set(1, 1, 1.12);
      mk(gBox(.03, .12, .02), hm, 0, .3, 0, H);
      const lamp = mk(gCyl(.03, .035, .03, 12), SM(0x2a2a2a), 0, .24, .17, H); lamp.rotation.x = PI / 2;
      const lens = mk(gCyl(.025, .025, .005, 12), M(0xfff6d0, { e: 0xfff6d0, ei: o.lampOn ? 6 : 0 }), 0, .24, .186, H, false); lens.rotation.x = PI / 2;
      g.userData.lampLens = lens;
    }
    if (hat === 'trapper') {
      const fur = SM(0x6a4a2a, { r: 1 }), cl = SM(0x3a2a1e, { r: .8 });
      mk(hemiTop(.175), cl, 0, .18, -.005, H).scale.set(.98, .9, 1.04);
      const fr = mk(ring(.165, .03), fur, 0, .2, 0, H); fr.rotation.x = PI / 2;
      for (const s of [-1, 1]) { const f = mk(rbox(.04, .12, .1, .3), fur, s * .16, .1, -.005, H); f.rotation.z = s * .08; }
    }
    if (hat === 'headband') { const hb = mk(ring(.153, .016), SM(0xd01a1a, { r: .7 }), 0, .21, 0, H); hb.rotation.x = PI / 2 - .15; }
    // aksesuarlar
    if (o.glasses) for (const s of [-1, 1]) { const gl = mk(ring(.033, .004), SM(0x2a2a2e, { r: .3, m: .6 }), s * eyeX, eyeY, eyeZ + .036, H, false); mk(gCyl(.03, .03, .002, 16), new THREE.MeshStandardMaterial({ color: 0xaaccff, transparent: true, opacity: .18, roughness: 0, metalness: .5 }), s * eyeX, eyeY, eyeZ + .036, H, false).rotation.x = PI / 2; if (s > 0) mk(gBox(.03, .004, .004), SM(0x2a2a2e), 0, eyeY + .004, eyeZ + .04, H, false); }
    if (o.goggles) {
      const gm = SM(0x2a2a2a, { r: .5 }), lm = M(0xff8a1a, { e: 0xff7a10, ei: .35, r: .1 });
      for (const s of [-1, 1]) { const c = mk(gCyl(.036, .04, .035, 14), gm, s * .052, .245, .12, H); c.rotation.x = PI / 2 - .5; const l = mk(gCyl(.03, .03, .004, 14), lm, s * .052, .254, .136, H, false); l.rotation.x = PI / 2 - .5; }
      const st = mk(ring(.157, .01), gm, 0, .235, -.005, H); st.rotation.x = PI / 2 - .4;
    }
    if (o.gasmask) {
      const gm = SM(0x2a2e2a, { r: .5 });
      mk(S(.1, 16, 12), gm, 0, .085, .07, H).scale.set(1.1, .9, .9);
      for (const s of [-1, 1]) { const f = mk(gCyl(.035, .04, .06, 12), SM(0x4a4e44, { r: .5 }), s * .07, .05, .14, H); f.rotation.x = PI / 2 - .3; f.rotation.z = s * .5; }
      for (const s of [-1, 1]) mk(gCyl(.04, .04, .01, 16), new THREE.MeshStandardMaterial({ color: 0x5aff6a, emissive: 0x30ff60, emissiveIntensity: .5, transparent: true, opacity: .55, roughness: 0 }), s * eyeX, eyeY, eyeZ + .03, H, false).rotation.x = PI / 2;
      const st = mk(ring(.152, .012), gm, 0, .15, -.01, H); st.rotation.x = PI / 2;
    }
    let cig = null;
    if (o.cigarette) { cig = new THREE.Group(); cig.position.set(.028, .052, .145); H.add(cig); const c = mk(gCyl(.0055, .0055, .07, 8), SM(0xf2eee6, { r: .7 }), 0, 0, .03, cig, false); c.rotation.x = PI / 2 - .25; const em = mk(S(.007, 8, 6), M(0xff5010, { e: 0xff4010, ei: 0 }), 0, -.008, .065, cig, false); cig.userData.ember = em; }
    if (o.earbuds) for (const s of [-1, 1]) mk(S(.014, 8, 6), SM(0xf4f4f4, { r: .3 }), s * .148, .12, .01, H, false);

    // kollar
    function arm(side) {
      const a = new THREE.Group(); a.position.set(side * .29 * b, .5, 0); torso.add(a);
      mk(gCap(.07 * b, .2, 10), o.sleeve === false ? skin : top, 0, -.15, 0, a);
      if (o.rolled) mk(ring(.075 * b, .02), top, 0, -.3, 0, a).rotation.x = PI / 2;
      const fore = new THREE.Group(); fore.position.y = -.34; a.add(fore);
      mk(gCap(.06 * b, .19, 10), o.longSleeve ? top : skin, 0, -.13, 0, fore);
      if (o.cuffs) { const cf = mk(ring(.062 * b, .015), SM(o.cuffs, { r: .6 }), 0, -.24, 0, fore); cf.rotation.x = PI / 2; }
      const hand = new THREE.Group(); hand.position.y = -.31; fore.add(hand);
      const hm = o.gloves ? SM(o.gloves, { r: .6 }) : skin;
      mk(rbox(.07, .08, .04, .35), hm, 0, -.01, 0, hand);
      if (!lod) {
        const fg = mk(rbox(.066, .05, .035, .35), hm, 0, -.065, .012, hand); fg.rotation.x = .9;
        const th = mk(gCap(.014, .03, 6), hm, -side * .038, -.015, .02, hand); th.rotation.z = side * .6; th.rotation.x = .4;
      }
      if (o.wraps) mk(gCyl(.04, .042, .05, 10), SM(o.wraps, { r: .8 }), 0, .01, 0, hand);
      return { a, fore, hand };
    }
    const R = arm(-1), L = arm(1);
    function leg(side) {
      const l = new THREE.Group(); l.position.set(side * .115 * b, -.02, 0); hips.add(l);
      mk(gCap(.082 * b, .26, 10), pants, 0, -.2, 0, l);
      const shin = new THREE.Group(); shin.position.y = -.44; l.add(shin);
      mk(gCap(.068 * b, .26, 10), o.shorts ? skin : pants, 0, -.19, 0, shin);
      if (o.boots) mk(gCyl(.075, .08, .14, 10), shoe, 0, -.34, .005, shin);
      mk(rbox(.12, .085, .27, .3), shoe, 0, -.415, .045, shin);
      if (o.sole !== false) mk(rbox(.125, .025, .275, .3), SM(o.sole || 0xe8e4dc, { r: .7 }), 0, -.455, .045, shin);
      return { l, shin };
    }
    const LL = leg(1), LR = leg(-1);

    // kıyafet katmanları
    const outfit = o.outfit || [];
    for (const it of outfit) {
      if (it === 'collar') { const c = mk(ring(.085, .025), top, 0, .6, 0, torso); c.rotation.x = PI / 2; c.scale.set(1.15, 1, 1); }
      if (it === 'hood') { const hd = mk(S(.11, 12, 10), top, 0, .58, -.12, torso); hd.scale.set(1.3, .7, .9); }
      if (it === 'zipper') mk(gBox(.012, .48, .01), SM(0x1a1a1a, { r: .4, m: .6 }), 0, .3, .158 * b, torso);
      if (it === 'stripes') { for (const arm of [R, L]) { const s = mk(ring(.074 * b, .012), M(0xd8e0e8, { e: 0x8899aa, ei: .5, r: .3 }), 0, -.22, 0, arm.a); s.rotation.x = PI / 2; } mk(gBox(.38 * b, .025, .01), M(0xd8e0e8, { e: 0x8899aa, ei: .5, r: .3 }), 0, .22, .155 * b, torso); }
      if (it === 'apron') {
        const am = SM(0xffffff, { r: .9, map: TX.apron });
        mk(rbox(.36 * b, .42, .02, .2), am, 0, .26, .165 * b, torso);
        const lo = mk(rbox(.42 * b, .55, .02, .2), am, 0, -.27, .17 * b, hips); lo.rotation.x = -.04;
        hips.userData.apron = lo;
        const st = mk(ring(.2 * b, .008), SM(0xe0dacc), 0, .62, 0, torso); st.rotation.x = PI / 2; st.scale.set(.5, 1, .3);
      }
      if (it === 'coat') {
        const cm = SM(0xf4f4f0, { r: .8, ds: true });
        const cs = mk(gCyl(.21 * b, .27 * b, .6, 18, ), cm, 0, -.22, 0, hips); cs.scale.set(1.25, 1, .9);
        cs.geometry = geo('coatskirt', () => new THREE.CylinderGeometry(.21, .27, .6, 20, 1, true, PI * .58, PI * 1.84));
        hips.userData.coat = cs;
        for (const s of [-1, 1]) { const p = mk(rbox(.15 * b, .5, .03, .2), cm, s * .14 * b, .28, .148 * b, torso); p.rotation.y = s * .25; }
        mk(gCap(.192, .28, 14), cm, 0, .3, -.01, torso).scale.set(1.3 * b * 1.02, 1.01, .8 * b * 1.03);
        for (const arm of [R, L]) { mk(gCap(.074 * b, .2, 10), cm, 0, -.15, 0, arm.a); mk(gCap(.064 * b, .19, 10), cm, 0, -.13, 0, arm.fore); }
        const lap = mk(gBox(.05, .1, .01), M(0x2a7aaa, { r: .5 }), -.1, .38, .17, torso); g.userData.badge = lap; // yaka kartı
      }
      if (it === 'toolbelt') {
        const bm = SM(0x5a3a22, { r: .6 });
        const tb = mk(ring(.2 * b, .028), bm, 0, .03, 0, hips); tb.rotation.x = PI / 2; tb.scale.set(1.25, .85, 1);
        for (const [x, z] of [[-.2, .1], [.22, .08], [-.12, .16]]) mk(rbox(.08, .1, .05, .3), bm, x * b, -.04, z * b, hips);
        const wr = mk(gBox(.02, .14, .02), M(0x9aa0a8, { m: .8, r: .3 }), .24 * b, -.1, .1, hips);
      }
      if (it === 'vest') { mk(gCap(.195, .24, 14), SM(o.vestColor || 0x3e4a2e, { r: .8 }), 0, .32, 0, torso).scale.set(1.32 * b, .95, .86 * b); for (const s of [-1, 1]) for (const y of [.22, .36]) mk(rbox(.08, .07, .03, .3), SM(o.vestColor || 0x3e4a2e, { r: .8 }), s * .1, y, .16 * b, torso); }
      if (it === 'belt') { const bl = mk(ring(.2 * b, .018), SM(0x2a1e14, { r: .5 }), 0, .04, 0, hips); bl.rotation.x = PI / 2; bl.scale.set(1.25, .85, 1); mk(gBox(.05, .035, .01), M(0xc8b070, { m: .9, r: .3 }), 0, .04, .17 * b, hips); }
      if (it === 'tank') { /* kolsuz üst: sleeve:false ile */ }
      if (it === 'coverall') { for (const s of [-1, 1]) mk(gBox(.03, .5, .012), M(0xe8f080, { e: 0x889030, ei: .6 }), s * .1, .3, .157 * b, torso); }
    }
    // sırt çantası
    let pack = null;
    if (o.backpack) {
      pack = new THREE.Group(); pack.position.set(0, .3, -.33 * b); torso.add(pack);
      const pm = SM(o.backpack, { r: .55 });
      mk(rbox(.46, .46, .32, .15), pm, 0, 0, 0, pack);
      mk(gBox(.47, .04, .33), M(0xe8eef0, { e: 0xaabbcc, ei: .6, r: .3 }), 0, .1, 0, pack); // reflektör
      mk(rbox(.3, .12, .05, .3), SM(new THREE.Color(o.backpack).multiplyScalar(.7).getHex(), { r: .6 }), 0, -.08, -.17, pack);
      for (const s of [-1, 1]) { const st = mk(gBox(.04, .5, .03), SM(0x1a1a1a, { r: .6 }), s * .12, 0, .18, pack); st.rotation.x = .1; }
    }
    if (o.tank) { // asit tankı (sırt)
      const tg = new THREE.Group(); tg.position.set(0, .3, -.28); torso.add(tg);
      for (const s of [-1, 1]) { mk(gCap(.08, .3, 12), SM(0x8a9a8a, { r: .3, m: .5 }), s * .09, 0, 0, tg); mk(gCyl(.06, .06, .28, 12), new THREE.MeshStandardMaterial({ color: 0x6aff40, emissive: 0x40ff20, emissiveIntensity: 1.2, transparent: true, opacity: .8 }), s * .09, -.02, .03, tg, false); }
    }
    if (o.backGun) { const bg = new THREE.Group(); bg.position.set(.05, .35, -.22); bg.rotation.z = .6; torso.add(bg); mk(gCyl(.05, .05, .5, 12), SM(0x3a4030, { r: .5, m: .4 }), 0, 0, 0, bg); mk(gBox(.08, .14, .1), SM(0x2a2a24), 0, -.22, .02, bg); }

    const rig = { g, root, hips, torso, chest, head, H, armL: L.a, foreL: L.fore, handL: L.hand, armR: R.a, foreR: R.fore, handR: R.hand, legL: LL.l, shinL: LL.shin, legR: LR.l, shinR: LR.shin, o,
      eyes, lidsU, lidsL, brows, mouth, inner, teeth, upper, lower, corners, tears, cig, pack,
      st: { smile: 0, open: 0, browIn: 0, browUp: 0, lid: 0, squint: 0, gx: 0, gy: 0, tears: 0, blinkSeed: o.seed || 1 } };
    applyFace(rig, 0);
    return rig;
  }

  // ifadeler: smile(-1..1), browIn(+ kızgın, - üzgün), browUp(şaşkın), lid(0 açık..1 kapalı), squint
  const EXPR = {
    neutral: {}, happy: { smile: .8, browUp: .2, squint: .25 }, grin: { smile: 1, browUp: .15, squint: .35, open: .25 },
    sad: { smile: -.6, browIn: -.8, lid: .3 }, crying: { smile: -.4, browIn: -1, lid: .4, squint: .3 },
    angry: { smile: -.3, browIn: 1, squint: .3 }, scared: { smile: -.5, browIn: -.6, browUp: .8, open: .25 },
    surprised: { browUp: 1, open: .45 }, determined: { smile: -.1, browIn: .6, squint: .2 }, tired: { lid: .45, browIn: -.2, smile: -.15 },
    smirk: { smile: .5, browUp: .1, asym: .6, squint: .15 }, worried: { browIn: -.7, browUp: .3, smile: -.3 }, soft: { smile: .35, browIn: -.3, lid: .15 },
    awe: { browUp: .7, open: .3, smile: .1 }, focus: { browIn: .45, squint: .45 }, pain: { browIn: -.4, squint: .6, smile: -.6, open: .15 },
  };
  function expr(rig, a, k = 1, b = null) { // a ile b arası karışım
    const A_ = EXPR[a] || {}, B_ = b ? EXPR[b] || {} : {};
    for (const key of ['smile', 'browIn', 'browUp', 'lid', 'squint', 'open', 'asym']) {
      const va = A_[key] || 0, vb = b ? B_[key] || 0 : 0;
      rig.st[key] = b ? lerp(vb, va, k) : va * k;
    }
  }
  function applyFace(rig, t, talk = 0) {
    const s = rig.st;
    // göz kırpma (deterministik)
    const seed = s.blinkSeed;
    const per = 3.1 + (seed % 5) * .37; const ph = ((t + seed * 1.37) % per) / per;
    const bl = ph > .965 ? Math.sin((ph - .965) / .035 * PI) : 0;
    const lid = clamp(Math.max(s.lid + s.squint * .4, bl) * (s.forceClose ?? 1));
    for (const lu of rig.lidsU) lu.rotation.x = lerp(-1.0 - (s.browUp || 0) * .25, 1.35, lid);
    for (const ll of rig.lidsL) ll.rotation.x = lerp(.75, .35, clamp(s.squint || 0));
    rig.eyes.forEach(e => { e.rotation.y = s.gx; e.rotation.x = -s.gy; });
    rig.brows.forEach((br, i) => {
      const side = i ? 1 : -1;
      br.rotation.z = side * -(s.browIn || 0) * .32;
      br.position.y = .195 + (s.browUp || 0) * .022 - (s.browIn > 0 ? s.browIn * .008 : 0) - (s.squint || 0) * .006;
    });
    const open = clamp((s.open || 0) + talk);
    rig.inner.scale.y = .1 + open * .85;
    rig.lower.position.y = -.006 - open * .03;
    rig.teeth.visible = open > .12;
    const sm = s.smile || 0, asym = s.asym || 0;
    rig.upper.geometry = lipGeo(sm, open, 1); rig.lower.geometry = lipGeo(sm, open, 0);
    rig.mouth.scale.x = 1 + Math.max(0, sm) * .12 - open * .1;
    rig.mouth.rotation.z = asym * sm * .12;
    // gözyaşları
    for (const tm of rig.tears) {
      if (s.tears <= 0) { tm.visible = false; continue; }
      const { k } = tm.userData; const tt = ((t * .35 + k * .5 + seed * .1) % 1);
      tm.visible = s.tears > .2 + k * .3;
      tm.position.y = .118 - tt * .07 * s.tears; tm.position.z = .14 + tt * .01;
      tm.scale.set(.8, 1.3 + tt, .6);
    }
    if (rig.cig) rig.cig.userData.ember.material.emissiveIntensity = s.cigLit ? 4 + Math.sin(t * 9) * 1.5 : 0;
  }
  // dudak senkronu: env.json zarfları
  function talkAt(env, id, dt) {
    const e = env && env[id]; if (!e || dt < 0 || dt > e.d) return 0;
    const f = dt * 30, i = Math.floor(f), a = e.e[i] || 0, b2 = e.e[i + 1] || 0;
    const v = lerp(a, b2, f - i);
    return clamp(Math.pow(v, .8) * .75);
  }
  return { makeToon, expr, applyFace, talkAt, SM, rbox, TX, EXPR };
}
