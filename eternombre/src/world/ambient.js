// Vie du marché : poussière dans la lumière, guirlandes de fanions, avis de recherche, flaques,
// paille et feuilles, chat, poules, corbeaux et rats. Tout ce qui est statique est fusionné par matériau.
import * as THREE from 'three';
import { Builder } from '../engine/geom.js';
import { rng } from '../engine/noise.js';
import { signTexture, glowTexture } from '../engine/textures.js';
import { crate } from '../engine/props.js';
import { RUNE_TREE } from '../config.js';

// Un petit poulet : corps rond, tête qui picore
function makeHen(color) {
  const g = new THREE.Group();
  const body = new THREE.Mesh(new THREE.SphereGeometry(0.13, 10, 8), new THREE.MeshStandardMaterial({ color, roughness: 0.95 }));
  body.scale.set(1, 0.8, 1.3);
  body.position.y = 0.2;
  g.add(body);
  const head = new THREE.Group();
  head.position.set(0, 0.34, 0.14);
  g.add(head);
  const hm = new THREE.Mesh(new THREE.SphereGeometry(0.07, 8, 6), body.material);
  head.add(hm);
  const beak = new THREE.Mesh(new THREE.ConeGeometry(0.02, 0.05, 4), new THREE.MeshStandardMaterial({ color: '#d9a03a', roughness: 0.6 }));
  beak.rotation.x = Math.PI / 2;
  beak.position.set(0, -0.01, 0.07);
  head.add(beak);
  const comb = new THREE.Mesh(new THREE.SphereGeometry(0.03, 6, 4), new THREE.MeshStandardMaterial({ color: '#a8201c', roughness: 0.7 }));
  comb.position.set(0, 0.07, 0);
  head.add(comb);
  const legM = new THREE.MeshStandardMaterial({ color: '#c08a4a', roughness: 0.8 });
  for (const x of [-0.04, 0.04]) {
    const leg = new THREE.Mesh(new THREE.CylinderGeometry(0.008, 0.008, 0.12, 4), legM);
    leg.position.set(x, 0.06, 0);
    g.add(leg);
  }
  return { g, head };
}

export function buildAmbient(scene, ctx) {
  const r = rng(4242);
  const B = new Builder('ambient');

  // 1. Poussière et brume dans les rayons des lanternes
  const N = 260;
  const pos = new Float32Array(N * 3);
  const base = [];
  for (let i = 0; i < N; i++) {
    const x = (r() - 0.5) * 12, y = 0.4 + r() * 4.2, z = -48 + r() * 92;
    pos.set([x, y, z], i * 3);
    base.push([x, y, z, r() * 6.28]);
  }
  const motesGeo = new THREE.BufferGeometry();
  motesGeo.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  const motes = new THREE.Points(motesGeo, new THREE.PointsMaterial({
    map: glowTexture(), color: '#ffd9a0', size: 0.13, transparent: true, opacity: 0.45,
    depthWrite: false, blending: THREE.AdditiveBlending, sizeAttenuation: true,
  }));
  scene.add(motes);
  ctx.animate((t) => {
    const p = motesGeo.attributes.position;
    for (let i = 0; i < N; i++) {
      const [x, y, z, ph] = base[i];
      p.setXYZ(i, x + Math.sin(t * 0.3 + ph) * 0.4, y + Math.sin(t * 0.5 + ph * 2) * 0.25, z + Math.cos(t * 0.2 + ph) * 0.4);
    }
    p.needsUpdate = true;
  });

  // 2. Flaques, paille, feuilles et débris sur les pavés (fusionnés)
  for (let i = 0; i < 9; i++) {
    const x = (r() - 0.5) * 7, z = -44 + r() * 80;
    B.cyl(0.5 + r() * 0.7, 0.5 + r() * 0.7, 0.01, 14, x, 0.012, z, 'water');
  }
  for (let i = 0; i < 240; i++) {
    const x = (r() - 0.5) * 16, z = -48 + r() * 92;
    if (Math.abs(x) < 1.5 && r() < 0.6) continue;             // laisse le centre de l'allée dégagé
    const k = r();
    const key = k < 0.5 ? 'hay' : (k < 0.8 ? 'dirt' : 'herb');
    B.box(0.12 + r() * 0.1, 0.012, 0.05 + r() * 0.06, x, 0.02, z, key, 0, r() * 6.28, 0);
  }
  for (let i = 0; i < 80; i++) {
    const x = (r() - 0.5) * 17, z = -48 + r() * 92;
    B.sph(0.05 + r() * 0.04, x, 0.03, z, r() < 0.5 ? 'hay' : 'mushroomCap', 1, 0.3, 1, 5, 3);
  }
  crate(B, -8.6, 0, -6.0, 0.9, Math.PI / 2, 'woodDark');     // caisse sous le chat
  B.build(scene);

  // 3. Guirlandes de fanions entre les lampadaires (au-dessus de l'allée)
  const flagMat = new THREE.MeshStandardMaterial({ color: '#7a1c1c', roughness: 0.95, side: THREE.DoubleSide });
  const flagGeo = new THREE.PlaneGeometry(0.34, 0.46, 1, 2);
  flagGeo.translate(0, -0.23, 0);
  for (const z of [24.0, -2.0]) {
    const ropeB = new Builder('rope');
    ropeB.bar(-9.6, 3.1, z, 9.6, 3.1, z, 0.03, 'rope');
    ropeB.build(scene);
    const flags = [];
    for (let k = 0; k < 13; k++) {
      const u = (k + 0.5) / 13;
      const x = -9.6 + 19.2 * u;
      const m = new THREE.Mesh(flagGeo, flagMat);
      m.position.set(x, 3.07, z);                           // le haut du fanion est accroché au fil
      scene.add(m);
      flags.push(m);
    }
    ctx.animate((t) => flags.forEach((m, k) => { m.rotation.y = Math.sin(t * 1.6 + k * 0.7) * 0.35; m.rotation.z = Math.sin(t * 2.2 + k) * 0.05; }));
  }

  // 4. Avis de recherche cloués sur les poteaux des lampadaires
  const posterTex = (lines) => signTexture(lines, { title: 'Avis de recherche', bg: '#e8d6a8', fg: '#2a1a0e', w: 256, h: 320, border: '#6a4a22' });
  const posters = [
    [['', 'Un voleur de cartes', 'Gobelin, cape grise'], 9.5, 6.0, -Math.PI / 2],
    [['', 'Disparue', 'Vue près du feu'], -9.5, -18.5, Math.PI / 2],
    [['', 'Récompense', '50 pièces d’or'], -9.5, 30.6, Math.PI / 2],
  ];
  for (const [lines, x, z, ry] of posters) {
    const m = new THREE.Mesh(new THREE.PlaneGeometry(0.5, 0.62), new THREE.MeshStandardMaterial({ map: posterTex(lines), roughness: 0.9 }));
    m.position.set(x, 1.6, z);
    m.rotation.y = ry;
    scene.add(m);
  }

  // 5. Chat noir assis sur une caisse, près des tonneaux
  const catGroup = new THREE.Group();
  catGroup.position.set(-8.6, 0.9, -6.0);
  catGroup.rotation.y = Math.PI / 2;
  scene.add(catGroup);
  const catMat = new THREE.MeshStandardMaterial({ color: '#0e0c0c', roughness: 0.6 });
  const body = new THREE.Mesh(new THREE.SphereGeometry(0.18, 12, 10), catMat);
  body.scale.set(0.9, 1.1, 1.1);
  body.position.y = 0.18;
  catGroup.add(body);
  const cHead = new THREE.Mesh(new THREE.SphereGeometry(0.11, 12, 10), catMat);
  cHead.position.set(0, 0.42, 0.1);
  catGroup.add(cHead);
  for (const s of [-1, 1]) {
    const ear = new THREE.Mesh(new THREE.ConeGeometry(0.045, 0.1, 4), catMat);
    ear.position.set(s * 0.06, 0.54, 0.1);
    catGroup.add(ear);
  }
  const eyeM = new THREE.MeshStandardMaterial({ color: '#c9e84a', emissive: '#c9e84a', emissiveIntensity: 1.2 });
  for (const s of [-1, 1]) {
    const eye = new THREE.Mesh(new THREE.SphereGeometry(0.018, 6, 4), eyeM);
    eye.position.set(s * 0.04, 0.44, 0.19);
    catGroup.add(eye);
  }
  const tail = new THREE.Mesh(new THREE.TorusGeometry(0.22, 0.03, 4, 12, Math.PI * 0.8), catMat);
  tail.position.set(0.18, 0.05, -0.12);
  tail.rotation.set(0, Math.PI * 0.2, 0);
  catGroup.add(tail);
  ctx.animate((t) => {
    cHead.rotation.y = Math.sin(t * 0.5) * 0.5;
    eyeM.emissiveIntensity = 1.0 + 0.2 * Math.sin(t * 3);
    tail.rotation.z = Math.sin(t * 1.1) * 0.3;
  });

  // 6. Poules qui picorent près des étals
  const hens = [];
  for (let i = 0; i < 3; i++) {
    const { g, head } = makeHen(['#e8e0d0', '#8a5a32', '#d0c0a0'][i]);
    const x = -2.3 + i * 0.4, z = 8.4 + i * 0.9;
    g.position.set(x, 0, z);
    g.rotation.y = r() * 6.28;
    scene.add(g);
    hens.push({ g, head, x, z, ph: r() * 6.28, dir: r() * 6.28 });
  }
  ctx.animate((t, dt) => {
    for (const h of hens) {
      const peck = Math.max(0, Math.sin(t * 2.6 + h.ph));
      h.head.rotation.x = peck * 0.9;
      h.dir += Math.sin(t * 0.2 + h.ph) * dt * 0.2;
      h.g.rotation.y = h.dir;
      const wob = Math.sin(t * 0.8 + h.ph) * 0.02;
      h.g.position.x = h.x + wob;
    }
  });

  // 7. Corbeaux perchés dans l'arbre à runes, qui s'envolent de temps en temps
  const crows = [];
  for (let i = 0; i < 3; i++) {
    const g = new THREE.Group();
    const cm = new THREE.MeshStandardMaterial({ color: '#0a0a0c', roughness: 0.7 });
    const b = new THREE.Mesh(new THREE.SphereGeometry(0.16, 8, 6), cm);
    b.scale.set(0.8, 0.9, 1.4);
    g.add(b);
    const hd = new THREE.Mesh(new THREE.SphereGeometry(0.08, 8, 6), cm);
    hd.position.set(0, 0.14, 0.14);
    g.add(hd);
    // Perchés sur le bas du feuillage de l'arbre à runes (rayon ~3.6 autour de son centre, y ~12.4)
    g.position.set(RUNE_TREE.x + [-2.6, 2.2, 0.5][i], [8.9, 9.2, 9.4][i], RUNE_TREE.z + [0.5, -1.2, 2.2][i]);
    g.rotation.y = i;
    scene.add(g);
    crows.push({ g, base: g.position.y, ph: i * 2.1 });
  }
  ctx.animate((t) => {
    for (const c of crows) {
      c.g.position.y = c.base + Math.max(0, Math.sin(t * 0.3 + c.ph) - 0.98) * 6;
      c.g.rotation.z = Math.sin(t * 6 + c.ph) * 0.02;
    }
  });

  // 8. Rats qui filent le long des caisses
  const rats = [];
  const ratMat = new THREE.MeshStandardMaterial({ color: '#4a4540', roughness: 1 });
  for (let i = 0; i < 2; i++) {
    const m = new THREE.Mesh(new THREE.SphereGeometry(0.1, 8, 6), ratMat);
    m.scale.set(0.6, 0.6, 1.8);
    m.position.y = 0.08;
    scene.add(m);
    rats.push({ m, x: i ? 9.0 : -9.2, z0: -30 + i * 14, z1: -14 + i * 14, ph: i * 3.1 });
  }
  ctx.animate((t) => {
    for (const k of rats) {
      const u = (t * 0.25 + k.ph) % 1;
      const z = u < 0.5 ? k.z0 + (k.z1 - k.z0) * (u * 2) : k.z1 - (k.z1 - k.z0) * ((u - 0.5) * 2);
      k.m.position.set(k.x, 0.08, z);
      k.m.rotation.y = u < 0.5 ? 0 : Math.PI;
    }
  });

  return { motes };
}
