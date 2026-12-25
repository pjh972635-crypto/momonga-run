import * as THREE from 'three';
export const B = 80, S0 = -2400, S1 = 4400, X0 = -2400, X1 = 1440;
export const AVE = [40, 1080, 2200, 3320]; // 건물 없는 대로 (통로 네 면의 한가운데)
export const HILL = { x: -640, s: -620, r: 340, h: 195 }, LOTTE = { x: 600, s: -600 };
const hash = (a, b = 0, c = 0) => { let n = Math.imul(a | 0, 374761393) + Math.imul(b | 0, 668265263) + Math.imul(c | 0, 2147483647 ^ 0x5bd1e995) | 0;
  n = Math.imul(n ^ (n >>> 13), 1274126177); n ^= n >>> 16; return (n >>> 0) / 4294967296; };
const lerp = (a, b, t) => a + (b - a) * t;
const vn = (x, y, k) => { const i = Math.floor(x), j = Math.floor(y); let f = x - i, g = y - j; f *= f * (3 - 2 * f); g *= g * (3 - 2 * g);
  return lerp(lerp(hash(i, j, k), hash(i + 1, j, k), f), lerp(hash(i, j + 1, k), hash(i + 1, j + 1, k), f), g); };

// 블록마다 지반 1개와 건물 여러 채. blocked(x,s,hw,hd,h)는 비행 경로와 겹치는 건물을 뺀다.
export function makeCity({ x0, x1, s0, s1, dense = false, blocked = () => false }) {
  const iB = [], iD = [], iS = []; let count = 0;
  const add = (bx, bs, lx, ls, w, d, h, type, seed, base = 0, lit = .5, col = 0) => {
    if (type < 8 && blocked(bx + lx, bs + ls, w / 2, d / 2, base + h)) return false;
    iB.push(bx, bs, lx, ls); iD.push(w, d, h, type); iS.push(seed, base, lit, col); if (type < 8) count++; return true; };
  for (let bx = x0 + B / 2; bx < x1; bx += B) for (let bs = s0 + B / 2; bs < s1; bs += B) {
    const i = Math.round(bx / B * 2), j = Math.round(bs / B * 2), r = k => hash(i, j, k + (dense ? 50 : 0));
    if (!dense && Math.abs(bx) < 160) continue;
    const ave = !dense && bs > 0 && AVE.includes(bs);
    add(bx, bs, 0, 0, B, B, 26 + 8 * r(90), 10, r(1), 0, 0, ave ? 1 : 0); if (ave) continue;
    if (!dense) {
      if (Math.hypot(bx - HILL.x, bs - HILL.s) < HILL.r + 20) continue;
      if (Math.hypot(bx - LOTTE.x, bs - LOTTE.s) < 70) continue;
    }
    const a = dense ? 999 : Math.abs(bx) - 160;
    const down = dense ? .75 : vn(bx / 520 + 7, bs / 520 + 3, 5) * .8 + r(2) * .35;
    const di = Math.floor(bx / 320 + (bx < 0 ? .5 : 0)), dj = Math.floor(bs / 400);
    const view = !dense && bx < -150 && bx > -700 && bs > -1560 && bs < -HILL.r + HILL.s + 260; // 강에서 남산이 보이는 자리
    const park = !dense && a > 240 && r(3) < .035;
    if (park) { add(bx, bs, 18, 18, 14, 14, 8, 2, r(4)); continue; }
    if (a < 240 && (a < 160 || hash(di, dj, 9) < .6)) { // 강변 아파트 단지
      const h = 2.9 * (view ? 10 : 17 + Math.floor(hash(di, dj, 11) * 9)), col = hash(di, dj, 12);
      if (a > 80 && hash(di, dj, 13) < .5) for (const k of [-1, 1]) add(bx, bs, 0, k * 19, 54, 13, h, 0, r(5 + k), 0, .46, col);
      else for (const k of [-1, 1]) add(bx, bs, k * 17, 0, 13, 54, h, 0, r(5 + k), 0, .46, col);
      add(bx, bs, 0, 0, 9, 14, 7, 2, r(8), 0, .5, col);
    } else if (down > .5 && !view) { // 유리 고층 빌딩: 블록 한가운데 하나
      const w = 25 + 15 * r(10), d = 25 + 15 * r(11), h = Math.min(236, 62 + 150 * Math.pow(r(12), 1.3) * (down + .25) + 30 * r(13)), sd = r(14), lit = .20 + .36 * r(15);
      const pod = r(16) < .6;
      if (pod) add(bx, bs, 0, 0, 52, 50, 9 + 9 * r(17), 2, r(18), 0, .7, r(19));
      if (r(20) < .45) { const t = .72 + .14 * r(21); if (add(bx, bs, 0, 0, w, d, h * t, 1, sd, 0, lit)) add(bx, bs, 0, 0, w * .72, d * .72, h * (1 - t), 1, sd + .01, h * t, lit); }
      else if (add(bx, bs, 0, 0, w, d, h, 1, sd, 0, lit)) add(bx, bs, w * .1, d * .1, w * .45, d * .4, 5, 2, sd, h, .1, .7);
      if (!pod || dense) for (const [k, l] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) if (r(30 + k * 3 + l) < .8)
        add(bx, bs, k * 24.5, l * 24.5, 11 + 3 * r(40 + k + l * 3), 11 + 3 * r(44 + k + l * 3), 14 + 34 * r(48 + k + l * 3), r(52 + k + l * 3) < .3 ? 1 : 2, r(56 + k + l * 3), 0, .5, r(60 + k + l * 3));
    } else { // 저층 주거지와 상가
      for (let u = 0; u < 4; u++) for (let v = 0; v < 4; v++) { const k = 100 + (u * 4 + v) * 101; if (r(k) < .1) continue;
        add(bx, bs, (u - 1.5) * 15.6 + r(k + 10), (v - 1.5) * 15.6, 10 + 4 * r(k + 20), 10 + 4 * r(k + 30), 9 + 24 * r(k + 40) ** 1.7 + (r(k + 50) < .06 ? 22 : 0), 2, r(k + 60), 0, .24 + .25 * r(k + 70), r(k + 80)); }
    }
  }
  const g = new THREE.InstancedBufferGeometry(), box = new THREE.BoxGeometry(1, 1, 1).translate(0, .5, 0);
  g.index = box.index; g.setAttribute('position', box.attributes.position); g.setAttribute('normal', box.attributes.normal);
  for (const [n, a] of [['iB', iB], ['iD', iD], ['iS', iS]]) g.setAttribute(n, new THREE.InstancedBufferAttribute(new Float32Array(a), 4));
  g.instanceCount = iB.length / 4; g.userData.count = count; return g;
}

export function makeRiver() {
  const g = new THREE.PlaneGeometry(330, S1 - S0, 6, 850).rotateX(-Math.PI / 2).translate(0, 0, (S0 + S1) / 2); return g;
}

class Mesh3 { // 정적 조형물용 작은 메시 조립기
  constructor() { this.p = []; this.n = []; this.c = []; this.m = []; this.k = []; }
  tri(a, b, c, na, nb, nc, C, ma, mb, mc, k) { for (const [v, n, m] of [[a, na, ma], [b, nb, mb], [c, nc, mc]]) { this.p.push(...v); this.n.push(...n); this.c.push(...C); this.m.push(...m); this.k.push(...(m[4] || k)); } }
  quad(a, b, c, d, n, C, m, k) { this.tri(a, b, c, n, n, n, C, m[0], m[1], m[2], k); this.tri(a, c, d, n, n, n, C, m[0], m[2], m[3], k); }
  beam(C, p0, p1, w, h, ty, k, em = 0) {
    const P = new THREE.Vector3(...p0), Q = new THREE.Vector3(...p1), t = Q.clone().sub(P).normalize();
    const s = new THREE.Vector3().crossVectors(Math.abs(t.y) > .95 ? new THREE.Vector3(0, 0, 1) : new THREE.Vector3(0, 1, 0), t).normalize(), u = new THREE.Vector3().crossVectors(t, s);
    const v = (e, a, b) => (e ? Q : P).clone().addScaledVector(s, a * w / 2).addScaledVector(u, b * h / 2).toArray(), M = Array(4).fill([ty, em, 0, 0]);
    const f = (a, b, c, d, n) => this.quad(a, b, c, d, n.toArray(), C, M, k);
    f(v(0, 1, -1), v(0, 1, 1), v(1, 1, 1), v(1, 1, -1), s); f(v(0, -1, 1), v(0, -1, -1), v(1, -1, -1), v(1, -1, 1), s.clone().negate());
    f(v(0, 1, 1), v(0, -1, 1), v(1, -1, 1), v(1, 1, 1), u); f(v(0, -1, -1), v(0, 1, -1), v(1, 1, -1), v(1, -1, -1), u.clone().negate());
    f(v(0, -1, -1), v(0, -1, 1), v(0, 1, 1), v(0, 1, -1), t.clone().negate()); f(v(1, -1, 1), v(1, -1, -1), v(1, 1, -1), v(1, 1, 1), t);
  }
  loft(C, prof, seg, shape, ty, k, em, kf) { // prof: [h,r]
    const pt = (i, j) => { const [h, r] = prof[i], a = j / seg * Math.PI * 2, q = shape(a, h); return [Math.cos(a) * r * q, h, Math.sin(a) * r * q]; };
    for (let i = 0; i < prof.length - 1; i++) for (let j = 0; j < seg; j++) {
      const a = pt(i, j), b = pt(i, j + 1), c = pt(i + 1, j + 1), d = pt(i + 1, j);
      const nn = (jj) => { const e = .02, A = jj / seg * Math.PI * 2; const f = x => { const q = shape(x, prof[i][0]); return [Math.cos(x) * q, Math.sin(x) * q]; }; const [x1, z1] = f(A - e), [x2, z2] = f(A + e); const n = new THREE.Vector3(z2 - z1, 0, x1 - x2).normalize(); n.y = Math.abs(prof[i][1] - prof[i + 1][1]) / Math.max(.01, Math.hypot(prof[i + 1][0] - prof[i][0], prof[i][1] - prof[i + 1][1])) * (prof[i + 1][1] < prof[i][1] ? 1 : -1); return n.normalize().toArray(); };
      const n0 = nn(j), n1 = nn(j + 1), R = prof[0][1], per = Math.PI * 2 * R / seg;
      const m = (jj, h) => [ty, em, jj * per, h, kf ? kf(jj, h) : null];
      const ma = m(j, prof[i][0]), mb = m(j + 1, prof[i][0]), mc = m(j + 1, prof[i + 1][0]), md = m(j, prof[i + 1][0]);
      const cl = x => x[4] ? x : x.slice(0, 4);
      this.tri4(a, c, b, n0, n1, n1, C, ma, mc, mb, k); this.tri4(a, d, c, n0, n0, n1, C, ma, md, mc, k);
    }
  }
  tri4(a, b, c, na, nb, nc, C, ma, mb, mc, k) { for (const [v, n, m] of [[a, na, ma], [b, nb, mb], [c, nc, mc]]) { this.p.push(...v); this.n.push(...n); this.c.push(...C); this.m.push(m[0], m[1], m[2], m[3]); this.k.push(...(m[4] || k)); } }
  deck(C, along, a0, a1, off, y, w, th, id) { // 상판: along 'x'|'s'
    const P = (a, v, h) => along === 'x' ? [a, h, off + v] : [off + v, h, a], N = (v, h) => along === 'x' ? [0, h, v] : [v, h, 0], hw = w / 2;
    const n = Math.max(1, Math.ceil(Math.abs(a1 - a0) / 40)), sg = along === 'x' ? 1 : -1; const k = [w, id, along === 'x' ? 0 : 1];
    for (let i = 0; i < n; i++) { const p = a0 + (a1 - a0) * i / n, q = a0 + (a1 - a0) * (i + 1) / n;
      const M = (u, v) => [2, y - .6, u, v];
      const f = (A, B2, C2, D, nr, ms) => sg > 0 ? this.quad(A, B2, C2, D, nr, C, ms, k) : this.quad(D, C2, B2, A, nr, C, [...ms].reverse(), k);
      f(P(p, hw, y), P(q, hw, y), P(q, -hw, y), P(p, -hw, y), [0, 1, 0], [M(p, hw), M(q, hw), M(q, -hw), M(p, -hw)]);
      f(P(p, -hw, y - th), P(q, -hw, y - th), P(q, hw, y - th), P(p, hw, y - th), [0, -1, 0], [M(p, -hw), M(q, -hw), M(q, hw), M(p, hw)]);
      f(P(p, hw, y - th), P(q, hw, y - th), P(q, hw, y), P(p, hw, y), N(1, 0), [M(p, hw), M(q, hw), M(q, hw), M(p, hw)]);
      f(P(q, -hw, y - th), P(p, -hw, y - th), P(p, -hw, y), P(q, -hw, y), N(-1, 0), [M(q, -hw), M(p, -hw), M(p, -hw), M(q, -hw)]);
    }
  }
  geo() { const g = new THREE.BufferGeometry(); for (const [n, a, s] of [['position', this.p, 3], ['normal', this.n, 3], ['aC', this.c, 3], ['aM', this.m, 4], ['aK', this.k, 3]]) g.setAttribute(n, new THREE.BufferAttribute(new Float32Array(a), s)); return g; }
}

export function makeLandmarks() {
  const M = new Mesh3(), conc = [.42, .42, .43], one = () => 1;
  // 다리: 아치교, 사장교, 트러스교가 550m마다 번갈아 놓인다
  for (let n = 0; n < 12; n++) { const s = -1900 + 550 * n, C = [0, s, 1], ty = [2, 0, 1][n % 3], lamp = [1, .72, .4];
    M.deck(C, 'x', -178, 178, 0, 22, 25, 3.2, n * 13);
    for (const x of [-120, -40, 40, 120]) { for (const z of [-7, 7]) M.beam(C, [x, -8, z], [x, 19, z], 4.5, 4.5, 0, conc, .04); M.beam(C, [x, 17.4, -12], [x, 17.4, 12], 5, 3, 0, conc, .18); M.beam(C, [x, -5, -11], [x, -5, 11], 9, 3, 0, conc, .06); }
    for (let x = -168; x <= 168; x += 16) for (const z of [-12.6, 12.6]) { M.beam(C, [x, 22, z], [x, 30, z], .3, .3, 0, conc); M.beam(C, [x, 30, z], [x, 30, z * .72], .5, .35, 1, lamp, 5); M.beam(C, [x - 8, 19.6, z * 1.02], [x + 8, 19.6, z * 1.02], .5, .4, 1, ty === 1 ? [.3, .6, 1] : ty === 2 ? [1, .35, .22] : [1, .7, .35], 2.2); }
    if (ty === 0) { const col = [.35, .5, .75]; // 아치교
      for (let a = -120; a < 120; a += 80) for (const z of [-13, 13]) { let q = null; for (let i = 0; i <= 12; i++) { const u = i / 12, x = a + 80 * u, y = 22 + 88 * u * (1 - u); const p = [x, y, z]; if (q) M.beam(C, q, p, 1.6, 1.8, 0, [.45, .55, .7], .9); if (i % 2 === 0 && i && i < 12) M.beam(C, [x, 22, z], p, .4, .4, 0, col, .7); q = p; } } }
    else if (ty === 1) { // 사장교
      for (const x of [-60, 60]) { for (const z of [-14, 14]) { M.beam(C, [x, 18, z], [x, 92, z * .28], 4, 4, 0, [.62, .68, .78], .85);
        for (let i = 1; i < 9; i++) for (const d of [-1, 1]) M.beam(C, [x, 88 - i * 3, z * .34], [x + d * i * 13.5, 22, z * .95], .35, .35, 0, [.7, .82, 1], .75); }
        M.beam(C, [x, 88, 0], [x, 99, 0], 3.5, 3.5, 0, [.7, .8, 1], 1.2); M.beam(C, [x, 99, 0], [x, 101, 0], 2, 2, 1, [1, .1, .05], 6); } }
    else { const col = [.75, .26, .16]; // 붉은 트러스교
      for (const z of [-13, 13]) for (let x = -176; x < 176; x += 22) { M.beam(C, [x, 36, z], [x + 22, 36, z], 1, 1.2, 0, col, .8); M.beam(C, [x, 22, z], [x + 11, 36, z], .8, .8, 0, col, .7); M.beam(C, [x + 11, 36, z], [x + 22, 22, z], .8, .8, 0, col, .7); }
      for (let x = -176; x <= 176; x += 22) M.beam(C, [x, 36, -13], [x, 36, 13], .7, .7, 0, col, .6); }
  }
  // 롯데월드타워: 둥근 사각 단면이 위로 갈수록 좁아진다
  { const C = [LOTTE.x, LOTTE.s, 1], prof = []; for (let i = 0; i <= 44; i++) { const u = i / 44; prof.push([520 * u, 39 * (1 - .10 * u - .66 * u ** 2.6)]); }
    const sq = (a, h) => { const p = 5 - 2.4 * h / 520, c = Math.abs(Math.cos(a)), s = Math.abs(Math.sin(a)); let q = 1 / Math.pow(c ** p + s ** p, 1 / p); const seam = Math.min(Math.abs(a - Math.PI / 4), Math.abs(a - Math.PI * 5 / 4)); return q * (1 - .10 * Math.exp(-seam * seam * 300)); };
    M.loft(C, prof, 64, sq, 3, [0, 0, 0], 0, (j) => { const a = j % 32; return [a === 8 ? 1 : 0, 0, 0]; });
    for (const d of [1, -1]) for (let i = 0; i < 5; i++) { const o = i * 1.7 + 2; M.beam(C, [d * o, 490, d * -o], [d * (o * .72), 528 - i * 3, -d * o * .72], 1.6, 1.2, 1, [.8, .92, 1], 1.3); }
    M.beam(C, [-34, 9, 0], [34, 9, 0], 92, 18, 0, [.4, .38, .36], .5); }
  // 남산
  { const { x, s, r, h } = HILL, n = 40, hh = (a, b) => { const q = Math.hypot(a, b) / r; if (q >= 1) return -2; const e = 1 - q * q; return h * e * e * (.86 + .28 * vn((a + 900) / 90, (b + 900) / 90, 3) * Math.min(1, q * 4)) + 5 * vn((a + 900) / 14, (b + 900) / 14, 4) * Math.min(1, (1 - q) * 6) + (q < .07 ? 0 : 0); };
    const P = (i, j) => { const a = (i / n * 2 - 1) * r, b = (j / n * 2 - 1) * r; return [a, hh(a, b), b]; }, N = p => { const e = 4; return new THREE.Vector3(hh(p[0] - e, p[2]) - hh(p[0] + e, p[2]), 2 * e, hh(p[0], p[2] - e) - hh(p[0], p[2] + e)).normalize().toArray(); };
    const m = [4, 0, 0, 0]; for (let i = 0; i < n; i++) for (let j = 0; j < n; j++) { const a = P(i, j), b = P(i + 1, j), c = P(i + 1, j + 1), d = P(i, j + 1); if (Math.max(a[1], b[1], c[1], d[1]) < 0) continue;
      M.tri(a, d, c, N(a), N(d), N(c), [x, s, 0], m, m, m, [1, 1, 1]); M.tri(a, c, b, N(a), N(c), N(b), [x, s, 0], m, m, m, [1, 1, 1]); }
    // N서울타워
    const C = [x, s, 1], b = h * .92, T = (p, k, e) => M.loft(C, p.map(([y, q]) => [b + y * 1.25, q * 1.25]), 20, one, 5, k, e);
    T([[-6, 24], [7, 24], [7, 0]], [.95, .72, .45], .7); T([[7, 5.4], [86, 4.1]], [.45, .72, 1], 1.25);
    T([[80, 4.4], [87, 12], [92, 13.5]], [.7, .85, 1], .8); T([[92, 13.6], [96, 13.6]], [1, .85, .6], 2.4); T([[96, 12.2], [100, 12.2]], [.5, .75, 1], 1.0); T([[100, 13.2], [104, 13.2]], [1, .85, .6], 2.2); T([[104, 11], [109, 9], [109, 0]], [.6, .8, 1], 1.0);
    T([[109, 3.2], [132, 2.4]], [.55, .78, 1], 1.5); T([[132, 1.5], [152, 1.1]], [1, .95, .9], 1.2); T([[152, .8], [172, .3]], [1, .25, .18], 2.2); }
  return M.geo();
}

// 추락 구간의 층마다 틈을 가로지르거나 따라가는 고가도로
export function makeOverpasses() {
  const M = new Mesh3(), conc = [.42, .42, .43];
  const run = (x, h, id) => { for (let s = -680; s < 680; s += 80) { const C = [x, s + 40, 1]; M.deck(C, 's', -40, 40, 0, h, 15, 2.4, id); M.beam(C, [0, 0, 0], [0, h - 2.4, 0], 3, 4, 0, conc, .12); for (const z of [-20, 20]) { M.beam(C, [-7, h, z], [-7, h + 7, z], .3, .3, 0, conc); M.beam(C, [-7, h + 7, z], [-4.5, h + 7, z], .6, .4, 1, [1, .7, .38], 5); } } };
  run(-6, 34, 3); run(6, 58, 5);
  for (const [s, h, id] of [[-160, 46, 8], [160, 26, 9], [320, 64, 11], [-320, 30, 12]]) for (const d of [-1, 1]) for (let k = 0; k < 8; k++) { const C = [d * (40 + 80 * k), s + 40, 1]; M.deck(C, 'x', -40, 40, -40, h, 15, 2.4, id); M.beam(C, [0, 0, -40], [0, h - 2.4, -40], 3, 4, 0, conc, .12); }
  return M.geo();
}
