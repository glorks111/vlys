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
const easeIO = x => x < .5 ? 2 * x * x : 1 - Math.pow(-2 * x + 2, 2) / 2;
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
// ======================================================================
// SON TESLİMAT — 30 sn (v4). Senaryonun kısa kesiti, yeni seslendirme (voices4).
// ======================================================================
const A = { THREE, renderer, scene, camera, W, H };
const POST = setupPost(A, { bloom: .55, threshold: 1.0 });
window.VOICE_DIR = 'voices4';
const ENV = await fetch('./voices4/env.json').then(r => r.json()).catch(() => ({}));
const SUB = {
  l01: ['ELA', 'Abi… geliyor musun? Mumları yakmadım daha. Sensiz üflemem.'],
  l04s: ['EFE', 'Söz.'],
  l31: ['CAN', 'Yirmi dalga dediler… Bunu söylemediler.'],
  l37s: ['ELA (TELSİZ)', 'Abi? Beni duyuyor musun?'],
  l40b: ['EFE', 'Önemi yok… Teslimat sürüyor.'],
};
const WHO = { EFE: '#ffb347', ELA: '#ff9ec7', 'ELA (TELSİZ)': '#ff9ec7', CAN: '#7fd4ff' };

// --- dünya ---
let W_ = {};
function rainObj(n = 7000, area = 46) {
  const g = new THREE.BufferGeometry(), p = new Float32Array(n * 6), R = rng(3);
  for (let i = 0; i < n; i++) { const x = (R() - .5) * area, y = R() * 24, z = (R() - .5) * area; p.set([x, y, z, x + .02, y - .5, z], i * 6); }
  g.setAttribute('position', new THREE.BufferAttribute(p, 3));
  const l = new THREE.LineSegments(g, new THREE.LineBasicMaterial({ color: 0x9fb4d0, transparent: true, opacity: .32, depthWrite: false }));
  l.frustumCulled = false; scene.add(l); return l;
}
function skyDome() {
  const m = new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, fog: false,
    uniforms: { top: { value: new THREE.Color(0x02040a) }, hor: { value: new THREE.Color(0x131c2e) }, sun: { value: new THREE.Color(0) }, sunDir: { value: V(0, .1, -1).normalize() } },
    vertexShader: 'varying vec3 vP; void main(){ vP = normalize(position); gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.); }',
    fragmentShader: `uniform vec3 top, hor, sun, sunDir; varying vec3 vP;
      void main(){ float h = clamp(vP.y, 0., 1.); vec3 c = mix(hor, top, pow(h, .55)); float s = max(dot(vP, sunDir), 0.); c += sun * (pow(s, 8.) * .8 + pow(s, 60.) * 2.); gl_FragColor = vec4(c, 1.); }` });
  const s = new THREE.Mesh(new THREE.SphereGeometry(400, 32, 16), m); s.renderOrder = -1; scene.add(s); return s;
}
function cakeBox() {
  const g = new THREE.Group();
  const b = new THREE.Mesh(rbox(.3, .2, .3, .015), M(0xf4ede2, { r: .6 })); g.add(b);
  const r1 = new THREE.Mesh(new THREE.BoxGeometry(.305, .205, .03), M(0xd02a4a, { r: .4 })); g.add(r1);
  const r2 = r1.clone(); r2.rotation.y = PI / 2; g.add(r2);
  const bow = new THREE.Mesh(new THREE.TorusGeometry(.04, .012, 6, 12), M(0xd02a4a)); bow.position.y = .11; bow.rotation.y = .5; g.add(bow);
  prep(g); return g;
}
function cleaver() {
  const g = new THREE.Group();
  const h = new THREE.Mesh(new THREE.CylinderGeometry(.018, .02, .14, 8), M(0x3a2414, { r: .8 })); g.add(h);
  const bl = new THREE.Mesh(new THREE.BoxGeometry(.012, .1, .24), M(0xc8ccd2, { r: .25, m: .9 })); bl.position.set(0, .1, .05); g.add(bl);
  prep(g); return g;
}
function pistol() {
  const g = new THREE.Group();
  const s = new THREE.Mesh(new THREE.BoxGeometry(.035, .04, .2), M(0x1a1c20, { r: .4, m: .7 })); s.position.z = .06; g.add(s);
  const gr = new THREE.Mesh(new THREE.BoxGeometry(.03, .1, .04), M(0x2a2420, { r: .7 })); gr.position.set(0, -.06, -.02); gr.rotation.x = .25; g.add(gr);
  const fl = new THREE.Mesh(new THREE.SphereGeometry(.06, 8, 6), new THREE.MeshBasicMaterial({ color: new THREE.Color(6, 4, 1.5) })); fl.position.z = .2; fl.scale.set(.7, .7, 1.6); fl.visible = false; g.add(fl);
  g.userData.flash = fl; prep(g); return g;
}
function glasses() {
  const g = new THREE.Group(); const mt = M(0x111111, { r: .3, m: .5 });
  for (const s of [-1, 1]) { const r = new THREE.Mesh(new THREE.TorusGeometry(.022, .003, 6, 16), mt); r.position.set(s * .032, 0, 0); g.add(r); }
  const br = new THREE.Mesh(new THREE.BoxGeometry(.02, .004, .004), mt); g.add(br); return g;
}
// hareketli eşyayı dinlenme pozundaki kemik konumuna göre tak (karakter uzayı: +z ileri, sağ el -x)
function handPos(ch, side) { ch.root.updateMatrixWorld(true); const b = ch.bones['hand_' + side]; const p = b.getWorldPosition(V()); return ch.root.worldToLocal(p); }

const R0 = rng(21);
const lamps = [], spots = [];
let efe, hasan, zeynep, can, riza, titan, zs = [], rainL, sky, moon, hemi, cars = [];
const CAST = [];
async function setupWorld() {
  const hdr = await new RGBELoader().loadAsync(AS + 'hdri/night.hdr'); hdr.mapping = THREE.EquirectangularReflectionMapping;
  const pm = new THREE.PMREMGenerator(renderer); scene.environment = pm.fromEquirectangular(hdr).texture; scene.environmentIntensity = .18;
  sky = skyDome(); scene.fog = new THREE.FogExp2(0x0a0f1a, .03);
  hemi = new THREE.HemisphereLight(0x40506e, 0x0e0c0a, .22); scene.add(hemi);
  moon = new THREE.DirectionalLight(0x8aa6ff, .5); moon.position.set(-20, 40, -30); moon.castShadow = true;
  moon.shadow.mapSize.set(2048, 2048); Object.assign(moon.shadow.camera, { left: -25, right: 25, top: 25, bottom: -25, near: 1, far: 140 }); moon.shadow.bias = -.0005; scene.add(moon, moon.target);
  W_.S = await buildStreet({ len: 200, seed: 5 });
  W_.S.G.traverse(m => { if (m.isMesh && /asphalt|street|road/i.test(m.material.name || '')) { m.material = m.material.clone(); m.material.roughness = .4; m.material.color.multiplyScalar(.45); m.material.envMapIntensity = 1.7; } });
  W_.S.G.traverse(m => { if (m.isMesh && /FakeInterior/i.test(m.material.name || '')) { m.material = m.material.clone(); m.material.emissive = new THREE.Color(1, .85, .6); m.material.emissiveMap = m.material.map; m.material.emissiveIntensity = .9; W_.win = W_.win || []; W_.win.push(m.material); } });
  for (let z = -96; z <= 96; z += 16) for (const s of [-1, 1]) { const l = streetLamp(); l.position.set(s * (W_.S.width / 2 - .6), 0, z + (s > 0 ? 8 : 0)); l.rotation.y = s > 0 ? 0 : PI; scene.add(l); lamps.push(l); }
  for (let i = 0; i < 5; i++) { const sp = new THREE.SpotLight(0xffb468, 90, 24, .95, .55, 1.6); sp.castShadow = i < 3; sp.shadow.mapSize.set(1024, 1024); sp.shadow.bias = -.0004; scene.add(sp, sp.target); spots.push(sp); }
  const fbx = new FBXLoader(); const carNames = ['NormalCar1', 'SUV', 'Taxi', 'SportsCar', 'Cop'];
  for (let i = 0; i < 8; i++) {
    const c = await fbx.loadAsync(AS + `cars/${carNames[i % carNames.length]}.fbx`); prep(c);
    const b = bbox(c), s = b.getSize(V()); c.scale.setScalar(4.4 / Math.max(s.x, s.z));
    c.traverse(m => { if (m.isMesh) (Array.isArray(m.material) ? m.material : [m.material]).forEach(mm => { mm.roughness = .35; mm.metalness = .3; if (mm.emissive) mm.emissive.setScalar(0); }); });
    const side = i % 2 ? 1 : -1; c.rotation.y = (s.x > s.z ? PI / 2 : 0) + (side > 0 ? PI : 0);
    c.position.set(side * (W_.S.width / 2 - 3.1), 0, -70 + i * 17 + (side > 0 ? 6 : 0)); scene.add(c); cars.push(c);
  }
  rainL = rainObj();
  // karakterler
  efe = await makeChar({ top: 0x1d3b8a, pants: 0x24262c, shoes: 0x3a3f48, accent: 0xe8eef2, hair: ['Hair_SimpleParted', 'Eyebrows_Regular'], hairColor: 0x2a1a10, seed: 1 });
  { const bag = courierBag(); bag.scale.setScalar(.85); attach(efe, 'spine_03', bag, [0, 1.13, -.21]); }
  attach(efe, 'Head', cap(), [0, 1.765, -.005], [-.08, 0, 0]);
  { const hl = handPos(efe, 'l'); const cb = cakeBox(); efe.cake = attach(efe, 'hand_l', cb, [hl.x + .02, hl.y - .14, hl.z + .02]); }
  hasan = await makeChar({ top: 0xd8d4c8, pants: 0x2c2a28, shoes: 0x221e1a, accent: 0x8a2a20, hair: ['Hair_Buzzed', 'Hair_Beard', 'Eyebrows_Regular'], hairColor: 0x3a3230, skinTint: 0xf0d8c0, seed: 2, sleeve: .45 });
  hasan.root.scale.set(1.12, 1.04, 1.12);
  { const hr = handPos(hasan, 'r'); attach(hasan, 'hand_r', cleaver(), [hr.x - .02, hr.y, hr.z + .02], [PI / 2, 0, 0]); }
  zeynep = await makeChar({ female: true, top: 0x2a8a8a, pants: 0x2a4a5a, shoes: 0xe0e0e0, accent: 0xf2f2f2, hair: ['Hair_Buns', 'Eyebrows_Female'], hairColor: 0x1a1210, seed: 3 });
  can = await makeChar({ top: 0x3a5a2a, pants: 0x3a3a30, shoes: 0x5a3a20, accent: 0xf0a020, hair: ['Hair_Long', 'Eyebrows_Regular'], hairColor: 0x4a3020, seed: 4 });
  attach(can, 'Head', glasses(), [0, 1.705, .1]);
  riza = await makeChar({ top: 0x4a5236, pants: 0x3a3a2c, shoes: 0x1e1a16, accent: 0x2a2e20, hair: ['Hair_Buzzed', 'Hair_Beard', 'Eyebrows_Regular'], hairColor: 0xb8b4ac, browColor: 0xb8b4ac, skinTint: 0xe8d0c0, seed: 5, sleeve: .62 });
  { const hr = handPos(riza, 'r'); riza.gun = attach(riza, 'hand_r', pistol(), [hr.x - .04, hr.y + .03, hr.z + .02], [0, 0, 0]); }
  for (const c of [efe, hasan, zeynep, can, riza]) { scene.add(c.root); CAST.push(c); }
  for (let i = 0; i < 22; i++) {
    const fem = R0() < .35;
    const z = await makeChar({ female: fem, zombie: true, top: [0x4a3a2a, 0x2a3a4a, 0x5a2a2a, 0x3a3a3a, 0x6a6a5a, 0x2a4a3a][i % 6], pants: [0x2a2a30, 0x3a3020, 0x22303a][i % 3], shoes: 0x1a1a1a, seed: i * 3.7,
      hair: fem ? ['Hair_Long'] : (R0() < .5 ? ['Hair_Buzzed'] : []), hairColor: 0x2a2420 });
    { const em = new THREE.MeshBasicMaterial({ color: new THREE.Color(9, 7, 1.2) }); for (const sx of [-1, 1]) { const e = new THREE.Mesh(new THREE.SphereGeometry(.011, 8, 6), em); attach(z, 'Head', e, [sx * .032, fem ? 1.645 : 1.70, fem ? .085 : .088]); } }
    z.root.scale.multiplyScalar(.94 + R0() * .12); z.ph = R0() * 6; z.sp = .8 + R0() * .4; z.dx = (R0() - .5) * 2; z.dz = R0(); scene.add(z.root); zs.push(z); CAST.push(z);
  }
  titan = await makeChar({ zombie: true, top: 0x3a2a2a, pants: 0x2a2420, shoes: 0x1a1a1a, seed: 77, hair: [] });
  titan.root.scale.setScalar(16); titan.root.traverse(m => { if (m.isMesh) m.frustumCulled = false; }); scene.add(titan.root); CAST.push(titan);
}

// --- yardımcılar ---
function only(list) { CAST.forEach(c => c.root.visible = list.includes(c)); }
function place(c, x, z, ry) { c.root.position.set(x, 0, z); c.root.rotation.y = ry; }
const ZARMS = (z, t, k = 1) => { const b = z.bones; const sw = Math.sin(t * 2 + z.ph) * .12;
  b.upperarm_l.rotation.x += (-1.0 + sw) * k; b.upperarm_r.rotation.x += (-1.1 - sw) * k; b.Head.rotation.z += Math.sin(t * 1.3 + z.ph) * .2 * k; b.Head.rotation.x += .25 * k; b.spine_02.rotation.x += .15 * k; };
function headW(c) { c.root.updateMatrixWorld(true); return c.bones.Head.getWorldPosition(V()).add(V(0, .06 * c.root.scale.y, 0)); }
function faceCam(c, dist, ang = .3, dy = 0, ldy = -.02) { const hp = headW(c); const f = V(Math.sin(c.root.rotation.y + ang), 0, Math.cos(c.root.rotation.y + ang)); return [hp.clone().addScaledVector(f, dist).add(V(0, dy, 0)), hp.clone().add(V(0, ldy, 0))]; }
let LAMPS_ON = z => 1;
function lights(focusZ, focusX = 0) {
  lamps.forEach(l => { const on = LAMPS_ON(l.position.z); l.userData.bulb.material.emissiveIntensity = 6 * on; l.userData.on = on; });
  const near = lamps.filter(l => l.userData.on > .02).sort((a, b) => Math.abs(a.position.z - focusZ) - Math.abs(b.position.z - focusZ)).slice(0, spots.length);
  spots.forEach((sp, i) => { const l = near[i]; if (!l) { sp.visible = false; return; } sp.visible = true; const p = l.userData.lightPos.clone().applyMatrix4(l.matrixWorld); sp.position.copy(p); sp.target.position.set(p.x, 0, p.z); sp.intensity = 90 * l.userData.on; });
}
const MOOD = {
  night: { top: 0x02040a, hor: 0x131c2e, fog: 0x0a0f1a, fd: .03, env: .18, hemi: .22, moon: .5, moonC: 0x8aa6ff, sun: 0, win: .9 },
  dark: { top: 0x010205, hor: 0x070b14, fog: 0x04060c, fd: .045, env: .06, hemi: .08, moon: .18, moonC: 0x6a86ff, sun: 0, win: 0 },
  red: { top: 0x0a0204, hor: 0x6a180c, fog: 0x3a120c, fd: .006, env: .12, hemi: .25, moon: .9, moonC: 0xff5a30, sun: 0, win: 0 },
  dawn: { top: 0x1a2440, hor: 0xb8704a, fog: 0x4a3638, fd: .014, env: .32, hemi: .45, moon: 1.1, moonC: 0xffb070, sun: .35, win: 0 },
};
function mood(n, k = 1, n2 = null) {
  const a = MOOD[n], b = n2 ? MOOD[n2] : a, mix = (x, y) => lerp(x, y, n2 ? k : 0), mc = (x, y) => new THREE.Color(x).lerp(new THREE.Color(y), n2 ? k : 0);
  sky.material.uniforms.top.value.copy(mc(a.top, b.top)); sky.material.uniforms.hor.value.copy(mc(a.hor, b.hor));
  sky.material.uniforms.sun.value.setScalar(mix(a.sun, b.sun)).multiply(new THREE.Color(1, .6, .3));
  scene.fog.color.copy(mc(a.fog, b.fog)); scene.fog.density = mix(a.fd, b.fd); scene.environmentIntensity = mix(a.env, b.env);
  hemi.intensity = mix(a.hemi, b.hemi); moon.intensity = mix(a.moon, b.moon); moon.position.set(...(n === 'red' ? [-30, 50, 60] : n === 'dawn' ? [-25, 18, -60] : [-20, 40, -30])); moon.color.copy(mc(a.moonC, b.moonC));
  (W_.win || []).forEach(m => m.emissiveIntensity = mix(a.win, b.win));
}
function cam(pos, look, fov) { camera.position.copy(pos); camera.fov = VERT ? Math.min(80, fov * 1.55) : fov; camera.aspect = W / H; camera.updateProjectionMatrix(); camera.lookAt(look); }
const fx = { flash: 0 };

// --- çekimler ---
const SH = [];
const sh = (k, d, f) => SH.push({ k, d, f });
const CUES = [];
const cue = (t, n, v = 1) => CUES.push([t, n, v]);
// 1 — şehir üstü, 03:09
sh('aerial', 4.6, lt => {
  only([efe]); mood('night'); LAMPS_ON = () => 1; rainL.visible = true;
  place(efe, -3.0, 22 - lt * 1.3, PI); efe.pose('Walk_Loop', lt * 1.1); efe.cake.visible = true;
  const k = easeIO(lt / 4.6); cam(V(lerp(1.5, -.5, k), lerp(42, 6, k), lerp(52, 30, k)), V(-2.5, lerp(0, 1.2, k), lerp(4, 14, k)), lerp(50, 40, k));
  lights(20); rainL.position.set(camera.position.x, -((lt * 26) % 24) + lerp(30, 8, k), camera.position.z - 10);
  return { grade: 'night', bloom: .7 };
});
// 2 — kapıda söz
sh('promise', 5.4, lt => {
  only([efe]); mood('night'); rainL.visible = true;
  place(efe, -6.4, 9, -PI / 2 - .25); efe.pose(lt > 4.4 && lt < 5.2 ? 'Idle_Talking_Loop' : 'Idle_Loop', lt + 2); efe.cake.visible = true;
  let c, l; if (lt < 2.6) { [c, l] = faceCam(efe, 3.2 - lt * .15, 1.0, -.4, -.45); } else [c, l] = faceCam(efe, 1.35 - (lt - 2.6) * .06, .45, -.02); cam(c, l, lt < 2.6 ? 44 : 36); lights(9);
  rainL.position.set(c.x, -((lt * 26) % 24), c.z);
  return { grade: 'night', dof: { focus: 1.3, ap: .002, max: .01 } };
});
// 3 — elektrik kesintisi: lambalar uzaktan yakına söner
sh('blackout', 2.2, lt => {
  only([efe]); rainL.visible = true;
  const front = lerp(-110, 40, lt / 1.6);
  LAMPS_ON = z => z < front ? 0 : 1; mood('night', smooth(.6, 2.0, lt), 'dark');
  place(efe, .5, 14, PI); efe.pose('Idle_Loop', lt + 3); efe.cake.visible = true;
  efe.bones.Head.rotation.x -= .25 * smooth(.2, 1, lt);
  cam(V(2.2, 1.0, 19.5), V(-.5, 4.5, -40), 50); lights(10);
  rainL.position.set(1, -((lt * 26) % 24), 12);
  return { grade: 'dark' };
});
// 4 — karanlıkta gözler
sh('eyes', 1.9, lt => {
  only([efe, ...zs.slice(0, 12)]); mood('dark'); LAMPS_ON = () => 0; rainL.visible = true;
  place(efe, .5, 14 + lt * .5, PI); efe.pose('Walk_Loop', -lt * .8); efe.cake.visible = true; efe.bones.Head.rotation.x += .1;
  zs.slice(0, 12).forEach((z, i) => { place(z, (i % 6 - 2.5) * 1.3 + z.dx * .5, 8.5 - Math.floor(i / 6) * 2.2 + lt * .9 * z.sp - z.dz, 0 + Math.sin(z.ph) * .2); z.pose('Walk_Loop', lt * z.sp + z.ph); ZARMS(z, lt); });
  cam(V(1.3, 1.55, 17.8 + lt * .3), V(0, 1.4, 4), 42); lights(0);
  rainL.position.set(1, -((lt * 26) % 24), 10);
  return { grade: 'dark', bloom: 1.1, bloomTh: .6 };
});
// 5 — kovalamaca
sh('chase', 2.6, lt => {
  const zz = zs.slice(0, 16); only([efe, ...zz]); mood('dark', .5, 'night'); rainL.visible = true;
  LAMPS_ON = z => z > 30 ? 1 : 0;
  const ez = 46 - lt * 6.4; place(efe, .4, ez, 0); efe.pose('Sprint_Loop', lt * 1.05); efe.cake.visible = true;
  zz.forEach((z, i) => { place(z, (i % 5 - 2) * 1.5 + z.dx, ez - 2.4 - Math.floor(i / 5) * 1.6 - z.dz * 1.2 + lt * .2, 0); z.pose('Jog_Fwd_Loop', lt * (.9 + z.sp * .2) + z.ph); ZARMS(z, lt, .8); });
  const k = lt / 2.6; cam(V(lerp(-1.6, -1.0, k), lerp(.7, .9, k), ez + lerp(4.2, 3.4, k)), V(.4, 1.25, ez - 3), 40); lights(ez);
  rainL.position.set(0, -((lt * 26) % 24), ez);

  return { grade: 'night', dof: { focus: camera.position.distanceTo(efe.root.position) , ap: .0012, max: .008 } };
});
// 6 — ekip ışığa çıkar
sh('team', 2.3, lt => {
  only([efe, hasan, zeynep, can, riza]); mood('night'); LAMPS_ON = z => Math.abs(z - 56) < 9 ? 1 : 0; rainL.visible = true;
  const st = smooth(0, 1.2, lt);
  place(hasan, -1.6, 56 - st * 1.2, PI); hasan.pose('Sword_Idle', lt + 1);
  place(riza, 1.6, 56.4 - st * 1.0, PI - .1); riza.pose('Pistol_Idle_Loop', lt);
  place(zeynep, -3.2, 57.2 - st * .8, PI + .15); zeynep.pose('Idle_Loop', lt + 2);
  place(can, 3.3, 57.4 - st * .8, PI - .2); can.pose('Idle_Loop', lt + 1);
  place(efe, .1, 58.8 + lt * .3, PI); efe.pose('Walk_Loop', lt); efe.cake.visible = true;
  const k = lt / 2.5; cam(V(lerp(.8, .2, k), lerp(.35, .5, k), lerp(51.5, 52.2, k)), V(0, 1.55, 57), 44); lights(56);
  rainL.position.set(0, -((lt * 26) % 24), 54);
  return { grade: 'night', bloom: .7 };
});
// 7 — çatışma (iki kesme)
sh('battle', 2.8, lt => {
  mood('night'); LAMPS_ON = z => Math.abs(z - 56) < 12 ? 1 : 0; rainL.visible = true;
  if (lt < 1.5) {
    const z1 = zs[0], z2 = zs[1]; only([hasan, z1, z2]);
    place(hasan, -1.6, 55, PI); hasan.pose('Sword_Attack', .1 + lt * .95);
    const hit = lt > .55; place(z1, -1.5, 53.7, 0);
    if (!hit) { z1.pose('Walk_Loop', lt); ZARMS(z1, lt); } else z1.pose(lt < .9 ? 'Hit_Chest' : 'Death01', lt < .9 ? lt - .55 : (lt - .9) * 1.2);
    place(z2, -.4, 51.8 + lt * .3, .2); z2.pose('Walk_Loop', lt * .9); ZARMS(z2, lt);
    cam(V(1.4, 1.2, 52.3), V(-1.5, 1.2, 54.5), 40); lights(54);
  } else {
    const l2 = lt - 1.5; const z3 = zs[2], z4 = zs[3], z5 = zs[4]; only([riza, z3, z4, z5]);
    place(riza, 1.6, 55.5, PI); riza.pose('Pistol_Shoot', (l2 % .5) * 2.0);
    const fl = (l2 % .5) < .07; riza.gun.userData.flash.visible = fl; fx.flash = fl ? 1 : 0;
    [[z3, 1.2, 50, .1], [z4, 3.0, 48.8, .2], [z5, -.4, 47.6, 0]].forEach(([z, x, zz, d], i) => { place(z, x, zz + l2 * .5, 0); const dead = l2 > .25 + i * .45;
      if (dead) z.pose('Death01', (l2 - .25 - i * .45) * 1.3); else { z.pose('Walk_Loop', l2 + z.ph); ZARMS(z, l2); } });
    const rp = headW(riza); cam(V(3.0, 1.75, 57.2), V(.5, 1.4, 50.5), 46); lights(54);
    if (fl) { spots[4].visible = true; spots[4].position.copy(rp.clone().add(V(-.3, -.2, -1))); spots[4].target.position.copy(rp.clone().add(V(0, 0, -6))); spots[4].color.set(0xffb060); spots[4].intensity = 120; }
  }
  rainL.position.set(0, -((lt * 26) % 24), 54);
  return { grade: 'night' };
});
[0, .5].forEach(t => cue(t, 'swing_heavy', .8)); cue(.6, 'hit_flesh', .8); cue(1.0, 'zombie_die_1', .6);
// 8 — Can: "Yirmi dalga..." ve dev zombi
sh('titan', 4.9, lt => {
  mood('red'); LAMPS_ON = () => 0; rainL.visible = false;
  place(titan, 2, -14 + lt * .6, 0); titan.pose('Walk_Loop', lt * .45); ZARMS(titan, lt, .7);
  if (lt < 2.6) {
    only([can, titan]); place(can, 1, 20, PI); can.pose('Idle_Loop', lt * 1.6); can.bones.Head.rotation.x -= .35;
    const [c, l] = faceCam(can, 1.1, .35, -.05); cam(c, l, 38); lights(20);
    return { grade: 'red', dof: { focus: 1.1, ap: .002, max: .012 } };
  }
  only([can, hasan, riza, titan]); place(can, 1, 20, PI); can.pose('Idle_Loop', lt);
  place(hasan, -1.2, 19.4, PI); hasan.pose('Sword_Idle', lt); place(riza, 3, 19.6, PI); riza.pose('Pistol_Idle_Loop', lt); riza.gun.userData.flash.visible = false;
  const k = (lt - 2.6) / 2.3; cam(V(1.2, .5, 30 + k * 2), V(1.8, 19 + k * 2, -10), 64); lights(20);
  return { grade: 'red', bloom: .8 };
});
// 9 — hücum
sh('charge', 1.7, lt => {
  only([hasan, riza, can, zeynep, efe, titan]); mood('red'); rainL.visible = false;
  place(titan, 2, -10, 0); titan.pose('Walk_Loop', 2 + lt * .45); ZARMS(titan, lt, .7);
  [[hasan, -1.2], [riza, 1.4], [can, 3.2], [zeynep, -3], [efe, .2]].forEach(([c, x], i) => { place(c, x, 16 - lt * 6.5 - i * .4, PI); c.pose('Sprint_Loop', lt + i * .3); });
  efe.cake.visible = false;
  cam(V(.5, .45, 23 - lt * 4), V(1.5, 16, -10), 62); lights(0);
  fx.white = smooth(1.35, 1.7, lt);
  return { grade: 'red', bloom: .9 };
});
// 10 — şafak, telsiz
sh('dawn', 3.0, lt => {
  only([efe]); mood('dawn'); LAMPS_ON = () => 0; rainL.visible = false;
  place(efe, -7.2, 4, PI / 2); efe.pose('Sitting_Idle_Loop', lt); efe.cake.visible = true;
  efe.root.position.y = -.02;
  const [c, l] = faceCam(efe, lerp(1.5, 1.15, lt / 3.0), .5, -.05); cam(c, l, 36); lights(0);
  fx.white = 1 - smooth(0, .6, lt);
  return { grade: 'warm', dof: { focus: 1.3, ap: .002, max: .01 } };
});
// 11 — yürüyüp gider
sh('walk', 3.4, lt => {
  only([efe]); mood('dawn'); rainL.visible = false;
  place(efe, -1.8, 4 - lt * 1.4, PI); efe.pose('Walk_Loop', lt); efe.cake.visible = true;
  cam(V(-1.0, .7, 6.8 - lt * 1.1), V(-1.9, 1.6, -30), 42); lights(0);
  return { grade: 'warm', bloom: .4, bloomTh: 1.3 };
});
// 12 — logo
sh('logo', 2.8, lt => {
  only([]); mood('dawn'); rainL.visible = false; cam(V(0, 14, 30), V(0, 12, -60), 50); lights(0);
  return { grade: 'warm', fade: .35 };
});
let T0 = 0; SH.forEach(s => { s.at = T0; T0 += s.d; });
const DUR = T0;
const at = k => SH.find(s => s.k === k).at;
const LINES = [[.2, 'l01'], [at('promise') + 4.45, 'l04s'], [at('titan') + .15, 'l31'], [at('dawn') + .7, 'l37s'], [at('walk') + .35, 'l40b']];
const SFX = [[at('blackout') + .1, 'gen:thunks', .8], [at('eyes') + .2, 'gen:growl', .8], [at('chase'), 'zombie_die_2', .4], [at('team') + .3, 'shield', .6],
  [at('battle') + .5, 'swing_heavy', .9], [at('battle') + .62, 'hit_flesh', .9], [at('battle') + 1.0, 'zombie_die_1', .6],
  ...[0, .5, 1.0].map(d => [at('battle') + 1.5 + d, 'shot_pistol', .8]), [at('battle') + 2.3, 'zombie_die_3', .6],
  [at('titan') + 2.6, 'boss_roar', 1], [at('titan') + 2.7, 'gen:rumble', .8], [at('charge') + 1.5, 'explosion', 1], [at('dawn') + .5, 'gen:static', .25], [at('logo'), 'wave_start', .6]];
window.MUSIC = [
  { gen: 'rain', at: 0, dur: at('titan'), vol: .22, fout: .5 },
  { file: 'music/menu.ogg', at: 0, from: 0, dur: at('chase'), vol: .45, fin: .8, fout: .4 },
  { file: 'music/game.ogg', at: at('chase'), from: 3, dur: at('titan') - at('chase'), vol: .6, fin: .2, fout: .3, loop: true },
  { gen: 'drone', at: at('titan'), dur: 2.7, vol: .45 },
  { file: 'music/boss.ogg', at: at('titan') + 2.6, from: 0, dur: at('dawn') - at('titan') - 2.6, vol: .75, fin: .05, fout: .3 },
  { file: 'music/menu.ogg', at: at('dawn'), from: 20, dur: DUR - at('dawn'), vol: .5, fin: .8, fout: 1.5 },
];
window.getCues = () => [...LINES.map(([t, id]) => [t, 'voice:' + id, 1]), ...SFX].sort((a, b) => a[0] - b[0]);
window.DURATION = DUR; window.FILM_NAME = 'son_teslimat_v4_30sn';

// --- kaplama: altyazı, başlık, logo ---
function overlay(t, s, lt) {
  const c = octx, U = VERT ? W / 1080 : W / 1920;
  if (fx.white > 0) { c.fillStyle = `rgba(255,246,236,${fx.white})`; c.fillRect(0, 0, W, H); }
  if (!VERT) { c.fillStyle = '#000'; const bh = H * .07; c.fillRect(0, 0, W, bh); c.fillRect(0, H - bh, W, bh); }
  if (t < .6) { c.fillStyle = `rgba(0,0,0,${1 - t / .6})`; c.fillRect(0, 0, W, H); }
  if (s.k === 'aerial') { const a = smooth(.4, .9, lt) * (1 - smooth(2.7, 3.1, lt));
    c.globalAlpha = a; c.font = `${Math.round(84 * U)}px Anton`; c.textAlign = 'center'; c.fillStyle = '#ffd9a0'; c.shadowColor = 'rgba(255,140,40,.7)'; c.shadowBlur = 24 * U;
    c.fillText('03:09', W / 2, H * .2); c.shadowBlur = 0; c.globalAlpha = 1; }
  if (s.k === 'logo') {
    const a = smooth(0, .5, lt); c.globalAlpha = a; c.fillStyle = 'rgba(0,0,0,.55)'; c.fillRect(0, 0, W, H); c.textAlign = 'center';
    const cy = H * (VERT ? .4 : .36);
    c.font = `${Math.round(150 * U)}px BlackOps`; c.fillStyle = '#e8262b'; c.shadowColor = 'rgba(255,40,30,.6)'; c.shadowBlur = 30 * U; c.fillText('DEADWAVE', W / 2, cy); c.shadowBlur = 0;
    c.font = `${Math.round(44 * U)}px Oswald`; c.fillStyle = '#f2f2f2'; c.fillText('Z O M B I E   A R E N A', W / 2, cy + 70 * U);
    const a2 = smooth(.5, 1, lt); c.globalAlpha = a * a2; c.font = `${Math.round(64 * U)}px Anton`; c.fillStyle = '#ffcf3a'; c.fillText('NE KADAR DAYANABİLİRSİN?', W / 2, cy + 170 * U);
    c.font = `${Math.round(30 * U)}px Oswald`; c.fillStyle = '#e6e6e6';
    const items = ['13 HAYATTA KALAN', '40 SİLAH', 'BİTMEYEN DALGALAR', 'DÜNYA SIRALAMASI'];
    if (VERT) items.forEach((x, i) => c.fillText(x, W / 2, cy + 250 * U + i * 46 * U)); else c.fillText(items.join('   ·   '), W / 2, cy + 240 * U);
    const a3 = smooth(1.1, 1.6, lt); c.globalAlpha = a * a3; c.font = `${Math.round(40 * U)}px Anton`; c.fillStyle = '#7dff9a'; c.fillText("YAKINDA GOOGLE PLAY'DE", W / 2, VERT ? cy + 500 * U : cy + 330 * U);
    c.globalAlpha = 1;
  }
  // altyazı
  for (let li = 0; li < LINES.length; li++) { const [t0, id] = LINES[li];
    const d = Math.min((ENV[id] && ENV[id].d) || 2.5, (LINES[li + 1] ? LINES[li + 1][0] - t0 - .3 : 99)); if (t < t0 - .05 || t > t0 + d + .3) continue;
    const a = smooth(t0 - .05, t0 + .12, t) * (1 - smooth(t0 + d + .05, t0 + d + .3, t));
    const [who, txt] = SUB[id]; c.globalAlpha = a; c.textAlign = 'center';
    const fs = Math.round(40 * U), y = VERT ? H * .8 : H - H * .07 - 34 * U;
    c.font = `${Math.round(22 * U)}px Oswald`; c.fillStyle = WHO[who] || '#fff'; c.fillText(who, W / 2, y - fs * 1.05);
    c.font = `${fs}px Oswald`; c.lineWidth = 6 * U; c.strokeStyle = 'rgba(0,0,0,.85)';
    const words = txt.split(' '); const lines = []; let cur = '';
    for (const w of words) { const tt = cur ? cur + ' ' + w : w; if (c.measureText(tt).width > W * .82) { lines.push(cur); cur = w; } else cur = tt; } lines.push(cur);
    lines.forEach((ln, i) => { const yy = y + i * fs * 1.15; c.strokeText(ln, W / 2, yy); c.fillStyle = '#fff'; c.fillText(ln, W / 2, yy); });
    c.globalAlpha = 1;
  }
}
function renderFrame(t) {
  const s = SH.find(x => t >= x.at && t < x.at + x.d) || SH[SH.length - 1]; const lt = t - s.at;
  fx.flash = 0; fx.white = 0; spots[4] && (spots[4].color.set(0xffb468));
  riza.gun.userData.flash.visible = false;
  const info = s.f(lt);
  POST(info);
  octx.drawImage(renderer.domElement, 0, 0, W, H);
  overlay(t, s, lt);
  return out.toDataURL('image/jpeg', .9);
}
window.renderFrame = renderFrame;
await document.fonts.load('40px Anton'); await document.fonts.load('40px Oswald'); await document.fonts.load('40px BlackOps');
setupWorld().then(() => { window.READY = true; }).catch(e => { console.error('SETUP', e.stack || e); });
