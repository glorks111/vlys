// "Son Teslimat v3" oyuncu kadrosu ve detaylı aksesuarlar (silahlar, pasta kutusu, telefon)
export function castKit(A, T) {
  const { THREE, M, mk, gBox, gCap, gSph, gCyl, geo, canvasTex, PI, rng } = A;
  const { makeToon, SM, rbox, TX } = T;
  const CAST = {
    efe: { seed: 3, skin: 0xd6a07c, hair: 'short', hairColor: 0x24170f, hat: 'capBack', hatColor: 0xc8241c, top: 0x2a5cc0, topRough: .32, longSleeve: true, cuffs: 0x1a2a50,
      outfit: ['collar', 'hood', 'zipper', 'stripes'], pants: 0x2c3242, shoes: 0x3a3a44, backpack: 0xf2a41e, earbuds: true, iris: 0x5a3a1e, bulk: .95, headScale: 1.04 },
    hasan: { seed: 5, skin: 0xd49a76, bulk: 1.28, belly: true, hair: 'sides', hairColor: 0x8c8a86, mustache: 0x7a7874, bushyBrows: true, browColor: 0x7a7874, top: 0xe6e2da, rolled: true,
      outfit: ['apron'], pants: 0x2e2b2a, shoes: 0x2a2018, boots: true, sole: 0x1a1410, iris: 0x3a2818, noseW: 1.25, noseL: 1.2 },
    zeynep: { seed: 8, skin: 0xe8b898, hair: 'bun', hairColor: 0x3a2214, glasses: true, top: 0x8cc4e4, outfit: ['coat'], pants: 0x8cc4e4, shoes: 0xf0f0f0, sole: 0xd8d8d8, iris: 0x2a5a3a, bulk: .9, noseW: .85 },
    can: { seed: 11, skin: 0xc89a72, hair: 'curly', hairColor: 0x1e140c, goggles: true, top: 0xe2781c, longSleeve: true, gloves: 0x3a3028, outfit: ['collar', 'zipper', 'toolbelt'], pants: 0x3a4250, shoes: 0x4a3a2a, boots: true, iris: 0x3a2412, bulk: .92 },
    riza: { seed: 13, skin: 0xc89070, hair: 'buzz', hairColor: 0x9a9a96, hat: 'helmet', stubble: true, cigarette: true, bushyBrows: true, browColor: 0xa8a8a4, topMap: TX.camo, top: 0xffffff, longSleeve: true, gloves: 0x2a2a22,
      outfit: ['vest', 'belt', 'collar'], vestColor: 0x46502e, pants: 0x4a5236, shoes: 0x2a2620, boots: true, sole: 0x1a1814, backGun: true, iris: 0x4a5a6a, noseL: 1.25 },
    miner: { seed: 17, skin: 0xc98d68, hat: 'hardhat', lampOn: true, hair: 'none', beard: 0x2a1a10, top: 0x56687a, longSleeve: true, gloves: 0x6a5a40, outfit: ['coverall', 'belt'], pants: 0x56687a, shoes: 0x2a2620, boots: true, bulk: 1.12 },
    hunter: { seed: 19, skin: 0xd4a582, hat: 'trapper', hair: 'none', beard: 0x6a4a2a, topMap: TX.plaid, top: 0xffffff, longSleeve: true, outfit: ['vest'], vestColor: 0x6a5a30, pants: 0x5a5040, shoes: 0x3a2a1a, boots: true },
    boxer: { seed: 23, skin: 0x8d5a3c, hat: 'headband', hair: 'buzz', hairColor: 0x0e0a08, top: 0xc01c1c, sleeve: false, shorts: true, pants: 0x1a1a1a, wraps: 0xf0ece0, shoes: 0xc01c1c, bulk: 1.12 },
    chemist: { seed: 29, skin: 0xe0b090, hair: 'short', hairColor: 0x3a3a3a, gasmask: true, top: 0x34383e, outfit: ['coat'], longSleeve: true, gloves: 0x2a8a3a, pants: 0x30343a, shoes: 0x2a2a2a, tank: true },
  };
  const ZSKIN = [0x8a9e78, 0x9aa886, 0x7e8e72, 0xa4ac88, 0x889278];
  const ZTOP = [0x55656e, 0x7a4e44, 0x6a6a52, 0x4a5466, 0x8a765e, 0x5e4448, 0x787e82, 0x9a8a6a];
  function zombie(seed, lod = true, type = 'walker') {
    const R = rng(seed + 300);
    const o = { seed, zombie: true, lod, skin: ZSKIN[(R() * 5) | 0], eyeGlow: 0xffc020, hair: R() < .5 ? 'none' : (R() < .5 ? 'short' : 'buzz'), hairColor: [0x1a1410, 0x3a2a1a, 0x555048][(R() * 3) | 0],
      top: ZTOP[(R() * 8) | 0], topMap: TX.torn, pants: [0x2a2c30, 0x3a3428, 0x242a36, 0x4a3a2a][(R() * 4) | 0], pantsMap: TX.torn, shoes: 0x1e1a16, sole: 0x3a3630, longSleeve: R() < .5,
      bulk: type === 'fat' ? 1.5 : .92 + R() * .12, belly: type === 'fat', headScale: 1 + R() * .1, sleeve: R() < .8 };
    const z = makeToon(o);
    z.type = type; z.zph = R() * 10;
    z.st.browIn = .6 + R() * .4; z.st.lid = .15; z.st.open = .25 + R() * .3; z.st.smile = -.3;
    T.applyFace(z, 0);
    // yırtık kumaş parçaları
    if (!lod) for (let i = 0; i < 3; i++) { const p = mk(gBox(.06 + R() * .05, .1 + R() * .08, .01), SM(o.top, { r: 1, map: TX.torn, ds: true }), (R() - .5) * .3, .05 + R() * .1, .14, z.torso); p.rotation.z = (R() - .5); }
    z.g.scale.setScalar(.95 + R() * .1);
    return z;
  }

  // --- aksesuarlar
  const wood = () => SM(0x7a4a28, { r: .6 }), dark = () => SM(0x1d1f22, { r: .45, m: .6 }), metal = () => SM(0xc0c4ca, { r: .25, m: .9 });
  function weapon(kind) {
    const g = new THREE.Group();
    switch (kind) {
      case 'slingshot': {
        mk(gCyl(.017, .02, .13, 10), wood(), 0, -.04, 0, g);
        for (const s of [-1, 1]) { const p = mk(gCyl(.013, .015, .12, 8), wood(), s * .035, -.15, 0, g); p.rotation.z = s * .45; mk(gSph(.016, 8, 6), wood(), s * .06, -.2, 0, g); }
        const band = new THREE.Group(); band.position.set(0, -.2, 0); g.add(band);
        for (const s of [-1, 1]) { const b = mk(gBox(.008, .008, .12), SM(0xc8301e, { r: .5 }), s * .055, 0, -.06, band, false); b.rotation.y = -s * .4; }
        mk(rbox(.04, .03, .025, .3), SM(0x5a3a1e, { r: .8 }), 0, 0, -.12, band);
        g.userData.band = band; break;
      }
      case 'cleaver': {
        mk(gCyl(.022, .026, .15, 10), wood(), 0, -.06, 0, g);
        for (const y of [-.03, -.09]) mk(gCyl(.006, .006, .055, 6), metal(), 0, y, 0, g).rotation.z = PI / 2;
        const bl = mk(rbox(.012, .3, .19, .05), metal(), 0, -.28, .075, g);
        mk(gCyl(.02, .02, .014, 12), dark(), 0, -.18, .13, g).rotation.z = PI / 2;
        mk(gBox(.013, .3, .012), SM(0xf4f6f8, { r: .1, m: 1 }), 0, -.28, .17, g);
        break;
      }
      case 'drill': {
        const w = new THREE.Group(); g.add(w); w.rotation.x = -PI / 2;
        mk(rbox(.075, .09, .22, .3), SM(0xe2781c, { r: .45 }), 0, -.02, .06, w);
        mk(rbox(.065, .15, .07, .3), dark(), 0, .06, -.01, w);
        mk(rbox(.09, .05, .1, .3), dark(), 0, .14, -.01, w);
        const ch = mk(gCyl(.028, .02, .05, 10), metal(), 0, -.02, .19, w); ch.rotation.x = PI / 2;
        const bit = mk(gCyl(.008, .003, .16, 6), metal(), 0, -.02, .29, w); bit.rotation.x = PI / 2; g.userData.bit = bit;
        break;
      }
      case 'syringegun': {
        mk(rbox(.05, .14, .06, .3), dark(), 0, -.04, 0, g);
        const b = mk(gCyl(.03, .03, .26, 14), SM(0xd8dce0, { r: .2, m: .5 }), 0, .04, .12, g); b.rotation.x = PI / 2;
        const v = mk(gCyl(.024, .024, .12, 12), new THREE.MeshStandardMaterial({ color: 0x7aff40, emissive: 0x40ff20, emissiveIntensity: 1.5, transparent: true, opacity: .85 }), 0, .085, .08, g, false); v.rotation.x = PI / 2; g.userData.vial = v;
        const n = mk(gCyl(.004, .004, .08, 6), metal(), 0, .04, .29, g); n.rotation.x = PI / 2;
        break;
      }
      case 'rifle': case 'gold': {
        const m = kind === 'gold' ? SM(0xffc840, { m: 1, r: .2, e: 0x805000, ei: .6 }) : dark();
        mk(rbox(.05, .09, .42, .2), m, 0, .02, .12, g);
        mk(rbox(.04, .14, .06, .3), m, 0, -.08, 0, g).rotation.x = -.25;
        mk(rbox(.035, .14, .05, .2), SM(0x2a2a2a, { r: .5 }), 0, -.06, .16, g).rotation.x = .2;
        mk(rbox(.045, .08, .2, .3), m, 0, 0, -.14, g);
        const br = mk(gCyl(.012, .012, .26, 8), m, 0, .04, .44, g); br.rotation.x = PI / 2;
        mk(rbox(.03, .04, .1, .3), m, 0, .085, .12, g);
        const bolt = mk(gBox(.015, .02, .04), metal(), .03, .04, .06, g); g.userData.bolt = bolt;
        break;
      }
      case 'launcher': {
        const t = mk(gCyl(.06, .06, .42, 16), SM(0x3e4a2e, { r: .5, m: .3 }), 0, .03, .14, g); t.rotation.x = PI / 2;
        const d = mk(gCyl(.08, .08, .12, 12), dark(), 0, -.01, 0, g); d.rotation.x = PI / 2;
        mk(rbox(.04, .14, .05, .3), dark(), 0, -.08, -.08, g).rotation.x = -.25;
        break;
      }
      case 'dynamite': {
        for (let i = 0; i < 3; i++) { const s = mk(gCyl(.025, .025, .2, 10), SM(0xc8241c, { r: .6 }), (i - 1) * .05, -.08, 0, g); }
        for (const y of [-.03, -.13]) mk(gBox(.16, .02, .055), SM(0x3a3a3a, { r: .8 }), 0, y, 0, g);
        const f = mk(gCyl(.004, .004, .1, 4), SM(0xe0d0a0), 0, .06, 0, g); f.rotation.z = .4;
        const sp = mk(gSph(.012, 6, 5), M(0xffc040, { e: 0xffa020, ei: 6 }), .02, .1, 0, g, false); g.userData.spark = sp;
        break;
      }
      case 'scoped': {
        mk(rbox(.04, .07, .5, .2), SM(0x6a4226, { r: .5 }), 0, 0, .1, g);
        mk(rbox(.04, .12, .05, .3), SM(0x6a4226, { r: .5 }), 0, -.07, 0, g).rotation.x = -.3;
        const br = mk(gCyl(.012, .012, .4, 8), dark(), 0, .03, .5, g); br.rotation.x = PI / 2;
        const sc = mk(gCyl(.022, .022, .22, 12), dark(), 0, .09, .12, g); sc.rotation.x = PI / 2;
        mk(gCyl(.02, .02, .004, 12), M(0x80c0ff, { e: 0x4080c0, ei: 1 }), 0, .09, .231, g, false).rotation.x = PI / 2;
        break;
      }
      case 'knuckles': {
        for (let i = 0; i < 4; i++) { const r = mk(geo('kn', () => new THREE.TorusGeometry(.017, .007, 6, 12)), SM(0xd8b040, { m: 1, r: .25 }), (i - 1.5) * .022, -.06, .03, g); }
        mk(gBox(.1, .02, .02), SM(0xd8b040, { m: 1, r: .25 }), 0, -.08, .01, g);
        break;
      }
      case 'sprayer': {
        mk(rbox(.05, .12, .06, .3), dark(), 0, -.04, 0, g);
        const n = mk(gCyl(.018, .014, .3, 10), SM(0x8a9a8a, { m: .6, r: .3 }), 0, .03, .14, g); n.rotation.x = PI / 2;
        mk(gCyl(.024, .02, .04, 10), M(0x6aff40, { e: 0x40ff20, ei: 1.5 }), 0, .03, .3, g, false).rotation.x = PI / 2;
        break;
      }
      case 'phone': {
        mk(rbox(.075, .15, .01, .3), dark(), 0, 0, 0, g);
        const sc = mk(gBox(.066, .138, .002), new THREE.MeshBasicMaterial({ color: 0xb8d0ff }), 0, 0, .0065, g, false); g.userData.screen = sc;
        break;
      }
      case 'cake': {
        const box = SM(0xf6f0ea, { r: .7 });
        mk(rbox(.26, .14, .26, .1), box, 0, 0, 0, g);
        mk(gBox(.27, .02, .03), SM(0xf06a9a, { r: .5 }), 0, .061, 0, g); mk(gBox(.03, .02, .27), SM(0xf06a9a, { r: .5 }), 0, .061, 0, g);
        const bw = mk(gSph(.03, 8, 6), SM(0xf06a9a, { r: .5 }), 0, .08, 0, g); bw.scale.set(1.6, .6, 1);
        const card = mk(gBox(.1, .002, .07), new THREE.MeshStandardMaterial({ map: CARD, roughness: .8 }), .06, .072, .07, g, false); card.rotation.y = -.3;
        g.userData.lid = null; break;
      }
      case 'cakeopen': { // ezilmiş pasta (kutu açık)
        const box = SM(0xf6f0ea, { r: .7 });
        mk(gBox(.26, .01, .26), box, 0, -.065, 0, g);
        for (const [x, z, ry] of [[0, -.13, 0], [0, .13, 0], [-.13, 0, PI / 2], [.13, 0, PI / 2]]) mk(gBox(.26, .13, .006), box, x, 0, z, g).rotation.y = ry;
        const lid = mk(gBox(.26, .006, .26), box, 0, .07, -.13, g); lid.geometry = geo('cakelid', () => { const b = new THREE.BoxGeometry(.26, .006, .26); b.translate(0, 0, -.13); return b; }); lid.position.set(0, .065, -.13); lid.rotation.x = -1.6; g.userData.lid = lid;
        const cake = mk(gCyl(.1, .105, .08, 20), SM(0xfff0f4, { r: .6 }), 0, -.02, 0, g); cake.scale.set(1.05, .7, .9); cake.rotation.z = .12;
        mk(gCyl(.102, .1, .015, 20), SM(0xf06a9a, { r: .5 }), 0, .012, 0, g).rotation.z = .12;
        for (let i = 0; i < 8; i++) { const a = i / 8 * PI * 2; mk(gCyl(.004, .004, .045, 5), SM([0xf0c040, 0x40a0f0, 0xf06090][i % 3], { r: .5 }), Math.cos(a) * .06, .04, Math.sin(a) * .06, g).rotation.z = .15 + (i % 3) * .1; }
        const card = mk(gBox(.1, .002, .07), new THREE.MeshStandardMaterial({ map: CARD, roughness: .8 }), .14, -.06, .1, g, false); card.rotation.y = -.5;
        break;
      }
    }
    return g;
  }
  const CARD = canvasTex(256, 180, (g, w, h) => {
    g.fillStyle = '#fffaf0'; g.fillRect(0, 0, w, h);
    g.strokeStyle = '#f06a9a'; g.lineWidth = 8; g.strokeRect(8, 8, w - 16, h - 16);
    g.fillStyle = '#e03a7a'; g.font = 'bold 86px Oswald'; g.textAlign = 'center'; g.textBaseline = 'middle';
    g.save(); g.translate(w / 2, h / 2 + 6); g.rotate(-.06); g.fillText('ELA 8', 0, 0); g.restore();
    g.fillStyle = '#f0c040'; for (let i = 0; i < 5; i++) { g.beginPath(); g.arc(30 + i * 48, 30 + (i % 2) * 120, 7, 0, 7); g.fill(); }
  });
  CARD.wrapS = CARD.wrapT = THREE.ClampToEdgeWrapping; CARD.repeat.set(1, 1);
  function hero(id) { const c = makeToon(CAST[id]); c.id = id; return c; }
  return { CAST, hero, zombie, weapon };
}
