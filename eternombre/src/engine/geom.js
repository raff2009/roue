// Constructeur de géométrie statique : toutes les pièces d'une zone sont fusionnées par matériau
// (un seul Mesh par matériau et par zone = peu d'appels de dessin, donc 60 FPS).
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { getMat, tileOf } from './materials.js';

const ID = new THREE.Matrix4();

// Matrice de transformation (translation, rotation Y/X/Z, échelle)
export function xf(x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0, sx = 1, sy = 1, sz = 1) {
  const m = new THREE.Matrix4();
  if (!rx && !ry && !rz) return m.makeScale(sx, sy, sz).setPosition(x, y, z);
  const q = new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry, rz));
  return m.compose(new THREE.Vector3(x, y, z), q, new THREE.Vector3(sx, sy, sz));
}

// UV planaires en coordonnées monde : chaque face est texturée à l'échelle réelle
function planarUV(g, tile) {
  const pos = g.attributes.position, nor = g.attributes.normal, uv = g.attributes.uv;
  const inv = 1 / tile;
  for (let i = 0; i < pos.count; i++) {
    const x = pos.getX(i), y = pos.getY(i), z = pos.getZ(i);
    const ax = Math.abs(nor.getX(i)), ay = Math.abs(nor.getY(i)), az = Math.abs(nor.getZ(i));
    let u, v;
    if (ax >= ay && ax >= az) { u = z; v = y; }
    else if (ay >= az) { u = x; v = z; }
    else { u = x; v = y; }
    uv.setXY(i, u * inv, v * inv);
  }
  uv.needsUpdate = true;
}

export class Builder {
  constructor(name = 'zone', bins = null, m = null) {
    this.name = name;
    this.bins = bins ?? new Map();
    this.m = m;
  }

  // Sous-constructeur dans un repère local (même bins)
  with(x = 0, y = 0, z = 0, ry = 0) {
    const t = xf(x, y, z, 0, ry, 0);
    return new Builder(this.name, this.bins, this.m ? this.m.clone().multiply(t) : t);
  }

  add(geo, key) {
    if (!geo) return this;
    if (this.m) geo.applyMatrix4(this.m);
    const g = geo.index ? geo.toNonIndexed() : geo;
    if (g !== geo) geo.dispose();
    for (const name of Object.keys(g.attributes)) {
      if (name !== 'position' && name !== 'normal' && name !== 'uv') g.deleteAttribute(name);
    }
    if (!g.attributes.normal) g.computeVertexNormals();
    if (!g.attributes.uv) g.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array(g.attributes.position.count * 2), 2));
    const tile = tileOf(key);
    if (tile) planarUV(g, tile);
    if (!this.bins.has(key)) this.bins.set(key, []);
    this.bins.get(key).push(g);
    return this;
  }

  box(w, h, d, x, y, z, key, rx = 0, ry = 0, rz = 0) {
    return this.add(new THREE.BoxGeometry(w, h, d).applyMatrix4(xf(x, y, z, rx, ry, rz)), key);
  }

  cyl(rt, rb, h, seg, x, y, z, key, rx = 0, ry = 0, rz = 0, open = false) {
    return this.add(new THREE.CylinderGeometry(rt, rb, h, seg, 1, open).applyMatrix4(xf(x, y, z, rx, ry, rz)), key);
  }

  cone(r, h, seg, x, y, z, key, rx = 0, ry = 0, rz = 0) {
    return this.cyl(0, r, h, seg, x, y, z, key, rx, ry, rz);
  }

  sph(r, x, y, z, key, sx = 1, sy = 1, sz = 1, ws = 12, hs = 8) {
    return this.add(new THREE.SphereGeometry(r, ws, hs).applyMatrix4(xf(x, y, z, 0, 0, 0, sx, sy, sz)), key);
  }

  // Instanciation : une même forme répétée (fioles, pièces, épées, flèches) devient un seul
  // InstancedMesh par matériau, pour toute la zone. makeGeo est appelée une seule fois par forme.
  inst(name, makeGeo, key, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0, s = 1, color = null) {
    const bk = `#i:${name}|${key}`;
    if (!this.bins.has(bk)) this.bins.set(bk, { geo: makeGeo(), key, items: [] });
    const M = xf(x, y, z, rx, ry, rz, s, s, s);
    if (this.m) M.premultiply(this.m);
    this.bins.get(bk).items.push({ m: M, c: color });
    return this;
  }

  // Révolution : profil [[rayon, hauteur], ...]
  lathe(profile, seg, x, y, z, key, rx = 0, ry = 0, rz = 0) {
    const pts = profile.map(([r, h]) => new THREE.Vector2(r, h));
    return this.add(new THREE.LatheGeometry(pts, seg).applyMatrix4(xf(x, y, z, rx, ry, rz)), key);
  }

  // Polygone 2D (x, y) extrudé de `depth` selon z, centré sur z = 0
  extrude(points, depth, key, { holes = [], bevel = false } = {}) {
    const shape = new THREE.Shape(points.map(([x, y]) => new THREE.Vector2(x, y)));
    for (const hole of holes) shape.holes.push(new THREE.Path(hole.map(([x, y]) => new THREE.Vector2(x, y))));
    const g = new THREE.ExtrudeGeometry(shape, { depth, bevelEnabled: bevel, steps: 1, curveSegments: 12 });
    g.translate(0, 0, -depth / 2);
    return this.add(g, key);
  }

  // Polygone dans le plan (z, y), extrudé selon x : pignons et toits de côté
  extrudeZY(points, depth, key) {
    const shape = new THREE.Shape(points.map(([u, v]) => new THREE.Vector2(u, v)));
    const g = new THREE.ExtrudeGeometry(shape, { depth, bevelEnabled: false, steps: 1, curveSegments: 8 });
    g.translate(0, 0, -depth / 2);
    g.applyMatrix4(new THREE.Matrix4().set(0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1));
    return this.add(g, key);
  }

  // Ruban/bande entre deux points (poutres, murs)
  bar(x0, y0, z0, x1, y1, z1, thick, key, height = thick) {
    const dx = x1 - x0, dy = y1 - y0, dz = z1 - z0;
    const len = Math.hypot(dx, dy, dz);
    const mx = (x0 + x1) / 2, my = (y0 + y1) / 2, mz = (z0 + z1) / 2;
    const ry = Math.atan2(dx, dz);
    const rx = -Math.atan2(dy, Math.hypot(dx, dz));
    return this.box(thick, height, len, mx, my, mz, key, rx, ry, 0);
  }

  // Fusionne par matériau et ajoute les Mesh au parent
  build(parent, { cast = true, receive = true } = {}) {
    const group = new THREE.Group();
    group.name = this.name;
    for (const [key, list] of this.bins) {
      if (key.startsWith('#i:')) {
        const { geo, key: mkey, items } = list;
        if (!items.length) continue;
        const im = new THREE.InstancedMesh(geo, getMat(mkey), items.length);
        items.forEach((it, i) => {
          im.setMatrixAt(i, it.m);
          if (it.c) im.setColorAt(i, new THREE.Color(it.c));
        });
        im.instanceMatrix.needsUpdate = true;
        if (im.instanceColor) im.instanceColor.needsUpdate = true;
        im.computeBoundingSphere();
        im.castShadow = cast;
        im.receiveShadow = receive;
        im.name = `${this.name}:${key}`;
        group.add(im);
        continue;
      }
      if (!list.length) continue;
      const merged = mergeGeometries(list, false);
      for (const g of list) g.dispose();
      merged.computeBoundingSphere();
      merged.computeBoundingBox();
      const mesh = new THREE.Mesh(merged, getMat(key));
      mesh.name = `${this.name}:${key}`;
      mesh.castShadow = cast;
      mesh.receiveShadow = receive;
      group.add(mesh);
    }
    this.bins.clear();
    parent.add(group);
    return group;
  }
}

// Balayage d'un tube irrégulier le long d'une courbe (grottes, galeries)
// radius(t, i) renvoie le rayon à l'échantillon i (t = 0..1)
export function sweepTube(points, radius, seg = 10, rnd = Math.random) {
  const curve = new THREE.CatmullRomCurve3(points.map((p) => new THREE.Vector3(...p)));
  const steps = Math.max(8, points.length * 10);
  const frames = curve.computeFrenetFrames(steps, false);
  const pos = [], idx = [];
  for (let i = 0; i <= steps; i++) {
    const t = i / steps;
    const p = curve.getPointAt(t);
    const N = frames.normals[i], B = frames.binormals[i];
    const r = radius(t, i);
    for (let j = 0; j < seg; j++) {
      const a = (j / seg) * Math.PI * 2;
      const wob = 1 + 0.12 * Math.sin(a * 3 + i * 0.7) + 0.06 * (rnd() - 0.5);
      const c = Math.cos(a) * r * wob, s = Math.sin(a) * r * wob;
      pos.push(p.x + N.x * c + B.x * s, p.y + N.y * c + B.y * s, p.z + N.z * c + B.z * s);
    }
  }
  for (let i = 0; i < steps; i++) {
    for (let j = 0; j < seg; j++) {
      const a = i * seg + j, b = i * seg + ((j + 1) % seg);
      const c = (i + 1) * seg + j, d = (i + 1) * seg + ((j + 1) % seg);
      idx.push(a, b, c, b, d, c);
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setIndex(idx);
  g.computeVertexNormals();
  g.userData.curve = curve;
  return g;
}

export { ID };
