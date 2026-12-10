// Deadwave sinematik motoru (v4): hazır CC0 3D varlıklarla (Quaternius şehir/karakter/animasyon, Poly Haven HDRI)
// gerçek iskeletli karakterler, modüler şehir, PBR ışık. render.js --page cine ile çalışır.
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { RGBELoader } from 'three/addons/loaders/RGBELoader.js';
import { FBXLoader } from 'three/addons/loaders/FBXLoader.js';
import * as SkeletonUtils from 'three/addons/utils/SkeletonUtils.js';
import { setupPost } from './post.js';

const Q = new URLSearchParams(location.search);
const W = +(Q.get('w') || 1920), H = +(Q.get('h') || 1080), VERT = H > W;
const out = document.getElementById('out'); out.width = W; out.height = H; const octx = out.getContext('2d');
const renderer = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, powerPreference: 'high-performance' });
renderer.setSize(W, H); renderer.setPixelRatio(1);
renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.0;
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(40, W / H, .05, 600);
const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z);
const PI = Math.PI, lerp = (a, b, k) => a + (b - a) * k, clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
const smooth = (a, b, x) => { const t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t); };
const rng = s => () => (s = (s * 16807) % 2147483647) / 2147483647;

// ---------- varlık yükleme ----------
const gl = new GLTFLoader(), AS = './assets3d/';
const cache = {};
const loadG = f => cache[f] || (cache[f] = new Promise((res, rej) => gl.load(AS + f, res, undefined, rej)));
async function city(name) { const g = await loadG(`city/${name}.gltf`); return g.scene; }
function prep(o, { cast = true, recv = true } = {}) { o.traverse(m => { if (m.isMesh) { m.castShadow = cast; m.receiveShadow = recv; } }); return o; }
function bbox(o) { return new THREE.Box3().setFromObject(o); }

// ---------- karakter: çıplak taban gövdeye kıyafet boyayan gölgelendirici ----------
const CLOTH_GLSL = `
  float hh(vec3 p){ return fract(sin(dot(p, vec3(12.9898,78.233,37.719))) * 43758.5453); }
  float vn(vec3 p){ vec3 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
    return mix(mix(mix(hh(i),hh(i+vec3(1,0,0)),f.x),mix(hh(i+vec3(0,1,0)),hh(i+vec3(1,1,0)),f.x),f.y),
               mix(mix(hh(i+vec3(0,0,1)),hh(i+vec3(1,0,1)),f.x),mix(hh(i+vec3(0,1,1)),hh(i+vec3(1,1,1)),f.x),f.y),f.z); }
  float fbm(vec3 p){ return vn(p)*.55 + vn(p*2.1)*.3 + vn(p*4.3)*.15; }`;
function dressMaterial(src, o) {
  const m = src.clone();
  m.roughness = .85; m.metalness = 0;
  m.onBeforeCompile = sh => {
    sh.uniforms.cTop = { value: new THREE.Color(o.top) }; sh.uniforms.cPants = { value: new THREE.Color(o.pants) };
    sh.uniforms.cShoe = { value: new THREE.Color(o.shoes) }; sh.uniforms.cSkin = { value: new THREE.Color(o.skinTint || 0xffffff) };
    sh.uniforms.cAccent = { value: new THREE.Color(o.accent || o.top) };
    sh.uniforms.zom = { value: o.zombie ? 1 : 0 }; sh.uniforms.sleeve = { value: o.sleeve ?? .62 }; sh.uniforms.seed = { value: o.seed || 0 };
    sh.uniforms.neck = { value: o.neck ?? 1.585 }; sh.uniforms.belt = { value: o.belt ?? .98 }; sh.uniforms.hood = { value: o.hood ? 1 : 0 };
    sh.vertexShader = sh.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vB; uniform float neck, belt;').replace('#include <begin_vertex>', `#include <begin_vertex>
      vB = position;
      { float ax = abs(position.x); float arm = smoothstep(.17, .2, ax) * step(1.25, position.y);
        float topm = step(belt, position.y) * (1. - smoothstep(neck - .03, neck, position.y)) * (1. - arm) + arm * (1. - smoothstep(.55, .6, ax));
        float pm = smoothstep(.13, .2, position.y) * (1. - step(belt, position.y));
        transformed += objectNormal * (topm * .022 + pm * .012); }`);
    sh.fragmentShader = sh.fragmentShader.replace('#include <common>', `#include <common>
      varying vec3 vB; uniform vec3 cTop, cPants, cShoe, cSkin, cAccent; uniform float zom, sleeve, seed, neck, belt, hood;` + CLOTH_GLSL)
      .replace('#include <map_fragment>', `#include <map_fragment>
      {
        vec3 b = vB; float ax = abs(b.x);
        float arm = smoothstep(.17, .2, ax) * step(1.25, b.y);           // T-poz: kollar yatay
        float top = step(belt, b.y) * (1. - step(neck, b.y)) * (1. - arm) + arm * (1. - smoothstep(sleeve - .02, sleeve, ax));
        float pants = step(.115, b.y) * (1. - step(belt, b.y));
        float shoe = 1. - step(.115, b.y);
        float n = fbm(b * 38. + seed), n2 = fbm(b * 7. + seed * 3.);
        vec3 tc = cTop * (.82 + .3 * n) * (1. - .25 * smoothstep(.55, .75, n2));
        // fermuar / dikiş / kemer
        tc = mix(tc, cAccent, (1. - arm) * step(abs(b.x), .008) * step(b.z, 0.) * 0. + (1. - arm) * smoothstep(.012, .0, abs(b.y - (belt + .02))) * .0);
        tc = mix(tc, cAccent, arm * smoothstep(.015, .0, abs(ax - (sleeve - .06))) );
        tc = mix(tc, cAccent, (1. - arm) * smoothstep(.02, .0, abs(b.y - 1.30)) * step(0.05, b.z));
        vec3 pc = cPants * (.8 + .3 * n) * (1. - .2 * smoothstep(.5, .8, n2));
        pc *= 1. - .35 * smoothstep(.012, .0, abs(b.y - belt - .005));
        vec3 sc = cShoe * (.85 + .2 * n); sc = mix(sc, vec3(.8), smoothstep(.022, .014, b.y));
        float cloth = clamp(top + pants + shoe, 0., 1.);
        vec3 skin = diffuseColor.rgb * cSkin;
        if (zom > .5) {
          float l = dot(skin, vec3(.3,.59,.11)); skin = mix(vec3(l), skin, .25) * vec3(.62,.78,.58) * 1.05;
          skin *= .75 + .4 * fbm(b * 22. + seed);
          float torn = smoothstep(.58, .66, fbm(b * 11. + seed * 7.));
          cloth *= 1. - torn * (1. - shoe);
          tc *= .55 + .3 * fbm(b * 5. + 2.); pc *= .55 + .3 * fbm(b * 5. + 5.);
          // kirli lekeler (kan yok: yeşilimsi sıvı)
          float stain = smoothstep(.62, .7, fbm(b * 9. + seed * 2.));
          tc = mix(tc, vec3(.14,.2,.08), stain * .7); pc = mix(pc, vec3(.12,.16,.07), stain * .6);
        }
        vec3 cc = tc * top + pc * pants + sc * shoe;
        diffuseColor.rgb = mix(skin, cc / max(cloth, 1e-3), cloth);
        clothMask = cloth;
      }`)
      .replace('#include <roughnessmap_fragment>', '#include <roughnessmap_fragment>\nroughnessFactor = mix(roughnessFactor, .92, clothMask);')
      .replace('void main() {', 'float clothMask = 0.;\nvoid main() {')
      .replace('#include <normal_fragment_maps>', '#include <normal_fragment_maps>');
  };
  m.customProgramCacheKey = () => 'dress' + JSON.stringify(o);
  return m;
}
let ANIMS = null;
async function loadAnims() { if (ANIMS) return ANIMS; const g = await loadG('anims/UAL1_Standard.glb'); ANIMS = {}; g.animations.forEach(a => ANIMS[a.name] = a); return ANIMS; }
async function makeChar(o) {
  const g = await loadG(`chars/${o.female ? 'Superhero_Female_FullBody' : 'Superhero_Male_FullBody'}.gltf`);
  const root = SkeletonUtils.clone(g.scene); prep(root);
  const bones = {}; let body = null;
  root.traverse(n => { if (n.isBone) bones[n.name] = n; if (n.isSkinnedMesh && /Superhero|Retopology|Sphere/i.test(n.name + (n.material && n.material.name))) body = body || (n.material.name.includes('Superhero') ? n : body); });
  root.traverse(n => {
    if (!n.isSkinnedMesh) return;
    if (n.material.name.includes('Superhero')) n.material = dressMaterial(n.material, o);
    if (n.material.name.includes('Eyes') && o.zombie) { n.material = n.material.clone(); n.material.color = new THREE.Color(.9, .85, .3); n.material.emissive = new THREE.Color(1, .85, .2); n.material.emissiveIntensity = 2.2; }
    if (n.material.name.includes('Hair') && o.browColor) { n.material = n.material.clone(); n.material.color = new THREE.Color(o.browColor); }
  });
  const skel = (() => { let s; root.traverse(n => { if (n.isSkinnedMesh && !s) s = n.skeleton; }); return s; })();
  for (const hn of o.hair || []) {
    const hg = await loadG(`chars/${hn}.gltf`); const hs = SkeletonUtils.clone(hg.scene);
    hs.traverse(n => {
      if (!n.isSkinnedMesh) return;
      const sk = new THREE.Skeleton(n.skeleton.bones.map(b => bones[b.name] || b), n.skeleton.boneInverses);
      const mm = n.clone(); mm.bind(sk, n.bindMatrix); mm.castShadow = true;
      mm.material = n.material.clone(); if (o.hairColor) mm.material.color = new THREE.Color(o.hairColor);
      let par = null; root.traverse(x => { if (x.isSkinnedMesh && !par) par = x.parent; }); par.add(mm);
    });
  }
  const mixer = new THREE.AnimationMixer(root); const A = await loadAnims();
  const acts = {};
  const play = (name, { speed = 1, offset = 0 } = {}) => { const a = acts[name] || (acts[name] = mixer.clipAction(A[name])); a.timeScale = speed; return a; };
  const ch = { root, bones, mixer, o, play, cur: null, props: {} };
  // pozu belirli zamana ayarla (deterministik): klip adı, klip zamanı
  ch.pose = (name, tt, blend = null) => {
    mixer.stopAllAction();
    const a = play(name); a.reset(); a.play(); a.time = tt % A[name].duration; a.weight = blend ? 1 - blend.w : 1;
    if (blend) { const b = play(blend.name); b.reset(); b.play(); b.time = blend.t % A[blend.name].duration; b.weight = blend.w; }
    mixer.update(0);
  };
  return ch;
}

// ---------- aksesuar ----------
const M = (c, o = {}) => new THREE.MeshStandardMaterial({ color: c, roughness: o.r ?? .7, metalness: o.m ?? 0, emissive: o.e ?? 0, emissiveIntensity: o.ei ?? 1 });
function rbox(w, h, d, r = .02) { const g = new THREE.BoxGeometry(w, h, d, 4, 4, 4); const p = g.attributes.position, v = V();
  for (let i = 0; i < p.count; i++) { v.fromBufferAttribute(p, i); const q = V(Math.sign(v.x) * Math.max(0, Math.abs(v.x) - (w / 2 - r)), Math.sign(v.y) * Math.max(0, Math.abs(v.y) - (h / 2 - r)), Math.sign(v.z) * Math.max(0, Math.abs(v.z) - (d / 2 - r)));
    const c = v.clone().sub(q); const n = q.length() > 1e-6 ? q.normalize().multiplyScalar(r) : q; v.copy(c.add(n)); p.setXYZ(i, v.x, v.y, v.z); }
  g.computeVertexNormals(); return g; }
function courierBag() {
  const g = new THREE.Group();
  const box = new THREE.Mesh(rbox(.42, .44, .3, .04), M(0xf08a1a, { r: .55 })); g.add(box);
  const lid = new THREE.Mesh(rbox(.43, .05, .31, .02), M(0xd8741a, { r: .5 })); lid.position.y = .2; g.add(lid);
  const strip = new THREE.Mesh(new THREE.BoxGeometry(.432, .04, .312), M(0xdfe6ea, { r: .3, e: 0xffffff, ei: .25 })); strip.position.y = -.05; g.add(strip);
  for (const s of [-1, 1]) { const st = new THREE.Mesh(new THREE.BoxGeometry(.05, .5, .02), M(0x1a1a1e)); st.position.set(s * .14, .02, .16); g.add(st); }
  prep(g); return g;
}
function cap(color = 0xc8202a) {
  const g = new THREE.Group();
  const dome = new THREE.Mesh(new THREE.SphereGeometry(.105, 24, 12, 0, PI * 2, 0, PI / 2), M(color, { r: .75 })); dome.scale.set(1, .8, 1.06); g.add(dome);
  const bill = new THREE.Mesh(new THREE.CylinderGeometry(.1, .1, .014, 24, 1, false, -PI / 2, PI), M(color, { r: .75 })); bill.scale.set(1, 1, 1.5); bill.position.set(0, .01, .06); bill.rotation.x = -.12; g.add(bill);
  const btn = new THREE.Mesh(new THREE.SphereGeometry(.012, 8, 6), M(color)); btn.position.y = .085; g.add(btn);
  prep(g); return g;
}
function attach(ch, boneName, obj, pos, rot = [0, 0, 0]) { // pos/rot: dinlenme pozunda karakter uzayında (y yukarı, +z ileri)
  const b = ch.bones[boneName]; ch.root.updateMatrixWorld(true);
  obj.position.set(...pos); obj.rotation.set(...rot); obj.updateMatrix();
  const m = ch.root.matrixWorld.clone().multiply(obj.matrix); const inv = b.matrixWorld.clone().invert(); m.premultiply(inv);
  m.decompose(obj.position, obj.quaternion, obj.scale); b.add(obj); return obj; }

// ---------- şehir ----------
const lampMat = M(0x2a2c30, { r: .5, m: .6 });
function streetLamp(on = true) {
  const g = new THREE.Group();
  const pole = new THREE.Mesh(new THREE.CylinderGeometry(.07, .1, 6.5, 10), lampMat); pole.position.y = 3.25; g.add(pole);
  const arm = new THREE.Mesh(new THREE.CylinderGeometry(.045, .045, 1.8, 8), lampMat); arm.rotation.z = PI / 2; arm.position.set(-.85, 6.4, 0); g.add(arm);
  const head = new THREE.Mesh(rbox(.7, .14, .32, .05), lampMat); head.position.set(-1.65, 6.32, 0); g.add(head);
  const bulb = new THREE.Mesh(new THREE.BoxGeometry(.56, .03, .22), M(0xffd08a, { e: 0xffb050, ei: on ? 6 : 0 })); bulb.position.set(-1.65, 6.24, 0); g.add(bulb);
  prep(g); g.userData.bulb = bulb; g.userData.lightPos = V(-1.65, 6.1, 0); return g;
}
async function buildStreet(o = {}) {
  const G = new THREE.Group(); scene.add(G);
  const names = ['Street_4Lane', 'Building_Large_2', 'Building_Medium_2_001', 'Building_Small_1', 'Prop_ACUnit', 'Prop_Bollard', 'Prop_ManholeCover', 'Prop_Drain', 'Prop_Planter_Single', 'Decal_Crosswalk_Wide', 'Street_4WayIntersection'];
  const P = {}; for (const n of names) P[n] = await city(n);
  const st = P.Street_4Lane, sb = bbox(st), ss = sb.getSize(V());
  const len = o.len || 120;
  // sokak X ekseni boyunca uzanıyorsa döndür: uzun kenar Z olsun
  const along = 'x', L = ss.x, Wd = ss.z; // Street_4Lane: 6 m'lik parça, 18 m genişlik (kaldırımlar dahil)
  for (let z = -len / 2; z < len / 2; z += L) {
    const s = prep(st.clone()); if (along === 'x') s.rotation.y = PI / 2;
    const c = bbox(s).getCenter(V()); s.position.set(-c.x, 0, z + L / 2 - c.z); G.add(s);
  }
  // binalar: sokağın iki yanına, cepheleri sokağa bakacak şekilde
  const bnames = ['Building_Large_2', 'Building_Medium_2_001', 'Building_Small_1'];
  const R = rng(o.seed || 7);
  const info = bnames.map(n => { const b = bbox(P[n]); return { n, size: b.getSize(V()), min: b.min.clone(), max: b.max.clone() }; });
  for (const side of [-1, 1]) {
    let z = -len / 2;
    while (z < len / 2) {
      const k = Math.floor(R() * 3), inf = info[k], b = prep(P[inf.n].clone());
      // cephe yönü bilinmiyor: binanın ön yüzü -Z varsayımı; sağ tarafa dönük çevir
      b.rotation.y = side > 0 ? -PI / 2 : PI / 2;
      const bb = bbox(b), bs = bb.getSize(V());
      b.position.set(side * (Wd / 2 + .2) - (side > 0 ? bb.min.x : bb.max.x), -bb.min.y, z - bb.min.z);
      G.add(b); z += bs.z + .05;
    }
  }
  return { G, width: Wd, P };
}

// ---------- yağmur ----------
function rain(n = 6000, area = 40) {
  const g = new THREE.BufferGeometry(), p = new Float32Array(n * 6), R = rng(3);
  for (let i = 0; i < n; i++) { const x = (R() - .5) * area, y = R() * 22, z = (R() - .5) * area; p.set([x, y, z, x + .02, y - .45, z], i * 6); }
  g.setAttribute('position', new THREE.BufferAttribute(p, 3));
  const m = new THREE.LineBasicMaterial({ color: 0x9fb4d0, transparent: true, opacity: .35, depthWrite: false });
  const l = new THREE.LineSegments(g, m); l.frustumCulled = false; scene.add(l);
  return (t, c) => { l.position.set(c.x, -((t * 24) % 22) + 0, c.z); l.children; };
}

// ---------- sahne ----------
const A = { THREE, renderer, scene, camera, W, H };
const POST = setupPost(A, { bloom: .55, threshold: 1.0 });
let SHOT = null;
async function setup() {
  const hdr = await new RGBELoader().loadAsync(AS + 'hdri/night.hdr'); hdr.mapping = THREE.EquirectangularReflectionMapping;
  const pm = new THREE.PMREMGenerator(renderer); const env = pm.fromEquirectangular(hdr).texture;
  scene.environment = env; scene.environmentIntensity = .18;
  scene.background = new THREE.Color(0x070a12); scene.fog = new THREE.FogExp2(0x0a0f1a, .035);
  const hemi = new THREE.HemisphereLight(0x40506e, 0x0e0c0a, .22); scene.add(hemi);
  const moon = new THREE.DirectionalLight(0x8aa6ff, .55); moon.position.set(-20, 40, -30); moon.castShadow = true;
  moon.shadow.mapSize.set(2048, 2048); Object.assign(moon.shadow.camera, { left: -25, right: 25, top: 25, bottom: -25, near: 1, far: 120 }); moon.shadow.bias = -.0005; scene.add(moon, moon.target);
  const S = await buildStreet({ len: 140 });
  // ıslak asfalt: sokak malzemelerinin pürüzünü düşür
  S.G.traverse(m => { if (m.isMesh && /asphalt|street|road/i.test(m.material.name || '')) { m.material = m.material.clone(); m.material.roughness = .28; m.material.color.multiplyScalar(.5); m.material.envMapIntensity = 1.6; } });
  { const names = new Set(); S.G.traverse(m => { if (m.isMesh) names.add(m.material.name); }); console.warn('MATS', [...names].join(',')); }
  // lambalar
  const lamps = []; for (let z = -60; z <= 60; z += 16) for (const s of [-1, 1]) { const l = streetLamp(); l.position.set(s * (S.width / 2 - .6), 0, z + (s > 0 ? 8 : 0)); l.rotation.y = s > 0 ? 0 : PI; scene.add(l); lamps.push(l); }
  const spots = [];
  for (let i = 0; i < 6; i++) { const sp = new THREE.SpotLight(0xffb468, 90, 22, .95, .55, 1.6); sp.castShadow = i < 3; sp.shadow.mapSize.set(1024, 1024); sp.shadow.bias = -.0004; scene.add(sp, sp.target); spots.push(sp); }
  const placeSpots = (focusZ) => { const near = lamps.slice().sort((a, b) => Math.abs(a.position.z - focusZ) - Math.abs(b.position.z - focusZ)).slice(0, spots.length);
    near.forEach((l, i) => { const p = l.userData.lightPos.clone().applyMatrix4(l.matrixWorld); spots[i].position.copy(p); spots[i].target.position.set(p.x, 0, p.z); }); };
  // arabalar
  const fbx = new FBXLoader(); const carNames = ['NormalCar1', 'SUV', 'Taxi', 'NormalCar2', 'Cop'];
  const cars = [];
  for (let i = 0; i < 7; i++) {
    const c = await fbx.loadAsync(AS + `cars/${carNames[i % carNames.length]}.fbx`); prep(c);
    const b = bbox(c), s = b.getSize(V()); const sc = 4.4 / Math.max(s.x, s.z); c.scale.setScalar(sc);
    c.traverse(m => { if (m.isMesh) { const mats = Array.isArray(m.material) ? m.material : [m.material]; mats.forEach(mm => { mm.roughness = .35; mm.metalness = .3; }); } });
    const side = i % 2 ? 1 : -1; c.rotation.y = (s.x > s.z ? PI / 2 : 0) + (side > 0 ? PI : 0) + (i === 3 ? .5 : 0);
    c.position.set(side * (S.width / 2 - 3.2) + (i === 3 ? -2 : 0), 0, -40 + i * 13); scene.add(c); cars.push(c);
  }
  // karakterler
  const efe = await makeChar({ top: 0x1d3b8a, pants: 0x24262c, shoes: 0x3a3f48, accent: 0xe8eef2, hair: ['Hair_SimpleParted', 'Eyebrows_Regular'], hairColor: 0x2a1a10, seed: 1 });
  scene.add(efe.root);
  { const bag = courierBag(); bag.scale.setScalar(.85); attach(efe, 'spine_03', bag, [0, 1.13, -.21]); }
  attach(efe, 'Head', cap(), [0, 1.765, -.005], [-.08, 0, 0]);
  const zs = [];
  const R = rng(11);
  for (let i = 0; i < 14; i++) {
    const fem = R() < .35;
    const z = await makeChar({ female: fem, zombie: true, top: [0x4a3a2a, 0x2a3a4a, 0x5a2a2a, 0x3a3a3a, 0x6a6a5a][i % 5], pants: [0x2a2a30, 0x3a3020, 0x22303a][i % 3], shoes: 0x1a1a1a, seed: i * 3.7,
      hair: fem ? ['Hair_Long'] : (R() < .5 ? ['Hair_Buzzed'] : []), hairColor: 0x2a2420 });
    z.root.scale.setScalar(.95 + R() * .1); scene.add(z.root); z.dz = 4 + i * 1.3 + R() * 2; z.dx = (R() - .5) * 7; z.ph = R() * 3; z.sp = .55 + R() * .3; zs.push(z);
  }
  const rainF = rain();
  SHOT = { efe, zs, placeSpots, rainF, S };
}

// ---------- kare ----------
const ZOMBIE_ARMS = (z, t) => {
  const b = z.bones; const sw = Math.sin(t * 2 + z.ph) * .12;
  if (b.upperarm_l) { b.upperarm_l.rotation.x += -1.0 + sw; b.upperarm_r.rotation.x += -1.1 - sw; }
  if (b.Head) { b.Head.rotation.z += Math.sin(t * 1.3 + z.ph) * .2; b.Head.rotation.x += .25; }
  if (b.spine_02) b.spine_02.rotation.x += .18;
};
function renderFrame(t) {
  const { efe, zs, placeSpots, rainF } = SHOT;
  const ez = 30 - t * 6.2;
  efe.root.position.set(.6, 0, ez); efe.root.rotation.y = PI; efe.pose('Sprint_Loop', t * 1.0);
  zs.forEach(z => { const zz = ez + z.dz - t * 0; z.root.position.set(z.dx, 0, zz + t * (z.sp * 3.2 - 6.2) + t * 6.2 - t * 6.2); z.root.position.z = ez + z.dz + t * (6.2 - z.sp * 4.0) * 0 ; z.root.position.z = 30 + z.dz - t * z.sp * 4.2;
    z.root.rotation.y = PI + Math.sin(z.ph) * .2; z.pose('Walk_Loop', t * z.sp * .9 + z.ph); ZOMBIE_ARMS(z, t); });
  placeSpots(ez);
  const k = t / 6;
  camera.position.set(lerp(2.2, 1.4, k), lerp(.55, .9, k), ez - lerp(4.2, 3.2, k));
  camera.fov = 38; camera.aspect = W / H; camera.updateProjectionMatrix();
  camera.lookAt(efe.root.position.clone().add(V(0, 1.25, 4)));
  rainF(t, camera.position);
  POST({ grade: 'night', bloom: .6, bloomTh: 1.0, dof: { focus: 3.8, ap: .0012, max: .008 } });
  octx.drawImage(renderer.domElement, 0, 0, W, H);
  return out.toDataURL('image/jpeg', .9);
}
window.renderFrame = renderFrame;
window.DURATION = 6; window.FILM_NAME = 'cine_test'; window.getCues = () => [];
setup().then(() => { window.READY = true; }).catch(e => { console.error('SETUP', e); window.SETUP_ERR = String(e.stack || e); });
