// Sinematik son işleme: HDR bloom + (isteğe bağlı) alan derinliği + renk düzeltme (teal/turuncu, lift/gamma/gain),
// hafif kromatik sapma, vinyet ve film greni. Film modülü kurar: POST.fn = setupPost(A, ...)
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { ShaderPass } from 'three/addons/postprocessing/ShaderPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { BokehPass } from 'three/addons/postprocessing/BokehPass.js';

export function setupPost(A, o = {}) {
  const { THREE, renderer, scene, camera, W, H } = A;
  const composer = new EffectComposer(renderer, new THREE.WebGLRenderTarget(W, H, { type: THREE.HalfFloatType, samples: 4 }));
  composer.setPixelRatio(1); composer.setSize(W, H);
  composer.addPass(new RenderPass(scene, camera));
  const bokeh = new BokehPass(scene, camera, { focus: 5, aperture: 0.002, maxblur: 0.008 });
  bokeh.enabled = false; composer.addPass(bokeh);
  const bloom = new UnrealBloomPass(new THREE.Vector2(W / 2, H / 2), o.bloom ?? .7, .55, o.threshold ?? .9);
  composer.addPass(bloom);
  composer.addPass(new OutputPass());
  const grade = new ShaderPass({
    uniforms: {
      tDiffuse: { value: null }, time: { value: 0 },
      lift: { value: new THREE.Vector3(.0, .012, .03) }, gamma: { value: new THREE.Vector3(1, 1, 1) }, gain: { value: new THREE.Vector3(1.04, 1.0, .96) },
      shadowTint: { value: new THREE.Vector3(.0, .035, .07) }, hiTint: { value: new THREE.Vector3(.06, .025, -.02) },
      sat: { value: 1.08 }, contrast: { value: 1.06 }, vig: { value: .55 }, ca: { value: .0018 }, grain: { value: .05 }, aspect: { value: W / H },
      fade: { value: 0 },
    },
    vertexShader: 'varying vec2 vUv; void main(){ vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.0); }',
    fragmentShader: `
      uniform sampler2D tDiffuse; uniform float time, sat, contrast, vig, ca, grain, aspect, fade;
      uniform vec3 lift, gamma, gain, shadowTint, hiTint; varying vec2 vUv;
      float h(vec2 p){ return fract(sin(dot(p, vec2(12.9898,78.233))) * 43758.5453); }
      void main(){
        vec2 d = vUv - .5; float r2 = dot(d * vec2(aspect, 1.), d * vec2(aspect, 1.));
        vec2 off = d * ca * (1. + r2 * 2.);
        vec3 c = vec3(texture2D(tDiffuse, vUv + off).r, texture2D(tDiffuse, vUv).g, texture2D(tDiffuse, vUv - off).b);
        float l = dot(c, vec3(.2126,.7152,.0722));
        c += shadowTint * (1. - smoothstep(.0, .45, l)) + hiTint * smoothstep(.35, 1., l);
        c = c * gain + lift * (1. - c);
        c = pow(max(c, 0.), 1. / gamma);
        c = (c - .5) * contrast + .5;
        l = dot(c, vec3(.2126,.7152,.0722)); c = mix(vec3(l), c, sat);
        c *= 1. - vig * smoothstep(.15, 1.1, r2);
        c += (h(vUv * 1000. + time) - .5) * grain;
        c *= 1. - fade;
        gl_FragColor = vec4(clamp(c, 0., 1.), 1.);
      }`,
  });
  composer.addPass(grade);
  const U = grade.uniforms;
  const GR = {
    night: { lift: [0, .012, .035], gain: [1.03, 1.0, .97], st: [0, .03, .07], ht: [.07, .03, -.02], sat: 1.08 },
    warm: { lift: [.02, .01, 0], gain: [1.06, 1.0, .9], st: [.02, .01, .02], ht: [.08, .04, -.03], sat: 1.05 },
    red: { lift: [.03, 0, 0], gain: [1.08, .95, .9], st: [.04, 0, .02], ht: [.08, .02, -.03], sat: 1.1 },
    dark: { lift: [0, .008, .03], gain: [.98, 1, 1.04], st: [0, .02, .06], ht: [.03, .02, 0], sat: .95 },
    gold: { lift: [.02, .015, 0], gain: [1.08, 1.02, .88], st: [.01, .01, .03], ht: [.1, .06, -.04], sat: 1.12 },
  };
  let frame = 0;
  return (info) => {
    const g = GR[info.grade || 'night'];
    U.lift.value.set(...g.lift); U.gain.value.set(...g.gain); U.shadowTint.value.set(...g.st); U.hiTint.value.set(...g.ht);
    U.sat.value = info.sat ?? g.sat; U.time.value = (frame++ % 97) * .731; U.fade.value = info.fade || 0;
    U.vig.value = info.vig ?? .55;
    bloom.strength = info.bloom ?? (o.bloom ?? .7);
    bloom.threshold = info.bloomTh ?? (o.threshold ?? .9);
    if (info.dof) { bokeh.enabled = true; bokeh.uniforms.focus.value = info.dof.focus; bokeh.uniforms.aperture.value = info.dof.ap ?? .0025; bokeh.uniforms.maxblur.value = info.dof.max ?? .01; }
    else bokeh.enabled = false;
    composer.render();
  };
}
