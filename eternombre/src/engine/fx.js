// Post-traitement de l'écran : flou d'arrière-plan autour du marchand (mise au point), flou des bords
// et flou général, image double, tremblement, saturation, teinte chaude, fondu au noir et vignette.
import * as THREE from 'three';
import { ShaderPass } from 'three/examples/jsm/postprocessing/ShaderPass.js';

const SHADER = {
  uniforms: {
    tDiffuse: { value: null },
    uTime: { value: 0 },
    uFocus: { value: 0 },      // 0..1 : flou de l'arrière-plan (dialogue)
    uFocusR: { value: 0.24 },  // rayon net autour du centre de l'écran
    uEdge: { value: 0 },       // 0..1 : flou des bords (éméché)
    uBlur: { value: 0 },       // 0..1 : flou général (ivre)
    uWobble: { value: 0 },     // 0..1 : tremblement (pompette)
    uDouble: { value: 0 },     // décalage de l'image double (bourré)
    uSat: { value: 1 },        // saturation
    uWarm: { value: 0 },       // teinte chaude (joyeux)
    uFade: { value: 0 },       // 0..1 : fondu au noir
    uVign: { value: 0.35 },    // vignette
  },
  vertexShader: /* glsl */`
    varying vec2 vUv;
    void main() {
      vUv = uv;
      gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
    }`,
  fragmentShader: /* glsl */`
    uniform sampler2D tDiffuse;
    uniform float uTime, uFocus, uFocusR, uEdge, uBlur, uWobble, uDouble, uSat, uWarm, uFade, uVign;
    varying vec2 vUv;

    // Flou radial : 8 prises le long du rayon vers le centre
    vec3 radialBlur(vec2 uv, float amt) {
      vec2 dir = uv - vec2(0.5);
      vec3 acc = vec3(0.0);
      for (int i = 0; i < 8; i++) {
        float k = float(i) / 7.0;
        acc += texture2D(tDiffuse, uv - dir * amt * k * 0.16).rgb;
      }
      return acc / 8.0;
    }

    void main() {
      vec2 uv = vUv;
      // Tremblement de l'écran et légère ondulation
      uv.x += sin(uv.y * 9.0 + uTime * 1.7) * uWobble * 0.0045;
      uv.y += cos(uv.x * 7.0 + uTime * 1.3) * uWobble * 0.0035;

      vec3 col = texture2D(tDiffuse, uv).rgb;

      // Image double : une copie décalée et plus claire
      if (uDouble > 0.0) {
        vec3 ghost = texture2D(tDiffuse, uv + vec2(uDouble, uDouble * 0.35)).rgb;
        col = mix(col, max(col, ghost), 0.55);
      }

      // Mise au point : l'arrière-plan se floute, le marchand au centre reste net
      float r = distance(vUv, vec2(0.5));
      float mask = max(uFocus * smoothstep(uFocusR, uFocusR + 0.32, r),
                       uEdge * smoothstep(0.22, 0.68, r));
      mask = max(mask, uBlur);
      if (mask > 0.001) {
        vec3 blurred = radialBlur(uv, 0.55 + 0.45 * mask);
        col = mix(col, blurred, clamp(mask, 0.0, 1.0));
      }

      // Couleurs : saturation et teinte chaude
      float l = dot(col, vec3(0.299, 0.587, 0.114));
      col = mix(vec3(l), col, uSat);
      col = mix(col, col * vec3(1.10, 1.0, 0.84), uWarm);

      // Vignette et fondu au noir
      col *= 1.0 - uVign * smoothstep(0.35, 0.95, r * 1.2);
      col *= 1.0 - uFade;
      gl_FragColor = vec4(col, 1.0);
    }`,
};

// Passe prête à l'emploi : on règle les uniformes à chaque image
export function createFxPass() {
  const pass = new ShaderPass(new THREE.ShaderMaterial({
    uniforms: THREE.UniformsUtils.clone(SHADER.uniforms),
    vertexShader: SHADER.vertexShader,
    fragmentShader: SHADER.fragmentShader,
  }));
  pass.needsSwap = true;
  return pass;
}

// Valeurs courantes : { focus, edge, blur, wobble, double, sat, warm, fade, time }
export function applyFx(pass, v) {
  const u = pass.uniforms;
  u.uTime.value = v.time ?? 0;
  u.uFocus.value = v.focus ?? 0;
  u.uEdge.value = v.edge ?? 0;
  u.uBlur.value = v.blur ?? 0;
  u.uWobble.value = v.wobble ?? 0;
  u.uDouble.value = v.double ?? 0;
  u.uSat.value = v.sat ?? 1;
  u.uWarm.value = v.warm ?? 0;
  u.uFade.value = v.fade ?? 0;
}
