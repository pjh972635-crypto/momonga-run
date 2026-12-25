// 접히는 서울: 15초 루프. 화면에는 아무 글자도 없다.
import * as THREE from 'three';
import * as S from './shaders.js';
import { makeCity, makeRiver, makeLandmarks, makeOverpasses, S0, S1, X0, X1 } from './city.js';

const Q = new URLSearchParams(location.search), CAP = Q.has('cap');
const LOOP = 15, PI = Math.PI, clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), lerp = (a, b, t) => a + (b - a) * t;
const ss = (a, b, x) => { x = clamp((x - a) / (b - a)); return x * x * (3 - 2 * x); };
const V = (x, y, z) => new THREE.Vector3(x, y, z);
// [t, v] 목록을 지나는 매끈한 곡선 (에르미트)
function curve(keys) { const n = keys.length, dim = keys[0][1].length ?? 0, val = k => dim ? keys[k][1] : [keys[k][1]], tan = keys.map((_, i) => { const a = Math.max(0, i - 1), b = Math.min(n - 1, i + 1); return val(b).map((v, c) => { if (i === 0 || i === n - 1) return (v - val(a)[c]) / (keys[b][0] - keys[a][0]);
    const h0 = keys[i][0] - keys[a][0], h1 = keys[b][0] - keys[i][0], d0 = (val(i)[c] - val(a)[c]) / h0, d1 = (v - val(i)[c]) / h1; return (d0 * h1 + d1 * h0) / (h0 + h1); }); });
  return t => { let i = 0; while (i < n - 2 && t > keys[i + 1][0]) i++; const h = keys[i + 1][0] - keys[i][0], u = clamp((t - keys[i][0]) / h), u2 = u * u, u3 = u2 * u; const a = val(i), b = val(i + 1);
    const r = a.map((v, c) => (2 * u3 - 3 * u2 + 1) * v + (u3 - 2 * u2 + u) * h * tan[i][c] + (3 * u2 - 2 * u3) * b[c] + (u3 - u2) * h * tan[i + 1][c]); return dim ? r : r[0]; }; }
const steps = keys => t => { let i = 0; while (i < keys.length - 2 && t > keys[i + 1][0]) i++; return lerp(keys[i][1], keys[i + 1][1], ss(keys[i][0], keys[i + 1][0], t)); };

// ───────── 접힘의 형태: θ(s) 를 적분해 단면 곡선을 만든다 ─────────
const LEN = S1, CRACK_Z = -480, CX = 440;
const Ra = steps([[0, 1008], [.75, 740], [2, 365], [4.5, 152], [5.4, 146], [15, 146]]);
const Aa = steps([[0, 250 * PI / 180], [.7, 198 * PI / 180], [1.9, PI], [15, PI]]);
const thA = (s, t) => s <= 0 ? 0 : Math.min(s / Ra(t), Aa(t));
const rectF = steps([[8.2, .86], [10.2, 1], [15, 1]]), ringM = steps([[0, 0], [11.9, 0], [13.35, 1], [15, 1]]), ringT = steps([[0, 2 * PI], [12.9, 2 * PI * .985], [14.6, 250 * PI / 180]]);
const HW = 610, corners = [HW, HW + 980, LEN - HW - 980, LEN - HW];
const thB = (s, t) => { if (s <= 0) return 0; let a = 0; for (const c of corners) a += ss(c - 95, c + 95, s) * PI / 2; return lerp(a * rectF(t), s / LEN * ringT(t), ringM(t)); };
const TWIST = .00062, tubeAt = t => 1 - ss(12.3, 13.5, t), NL = 851;
function makeLut() { const tex = new THREE.DataTexture(new Float32Array(NL * 4), NL, 1, THREE.RGBAFormat, THREE.FloatType); tex.needsUpdate = true; return tex; }
function fillLut(tex, th, t) { const d = tex.image.data, i0 = -S0 / 8; const T = new Float32Array(NL); for (let i = 0; i < NL; i++) T[i] = th(S0 + i * 8, t);
  d[i0 * 4] = 0; d[i0 * 4 + 1] = 0;
  for (let i = i0; i < NL - 1; i++) { const m = (T[i] + T[i + 1]) / 2; d[i * 4 + 4] = d[i * 4] + 8 * Math.cos(m); d[i * 4 + 5] = d[i * 4 + 1] + 8 * Math.sin(m); }
  for (let i = i0; i > 0; i--) { const m = (T[i] + T[i - 1]) / 2; d[i * 4 - 4] = d[i * 4] - 8 * Math.cos(m); d[i * 4 - 3] = d[i * 4 + 1] - 8 * Math.sin(m); }
  for (let i = 0; i < NL; i++) { d[i * 4 + 2] = T[i]; d[i * 4 + 3] = (T[Math.min(NL - 1, i + 4)] - T[Math.max(0, i - 4)]) / 64; } tex.needsUpdate = true; }

// ───────── 좌표계 B: 추락 방향(+Y)이 사각 통로의 축(x)이 된다 ─────────
const L1 = 830, L2 = 1330, BY = 1700, TC = 470; // 층 높이, 통로 입구 높이, 통로 중심
const TB = new THREE.Matrix4().makeBasis(V(0, 1, 0), V(-1, 0, 0), V(0, 0, 1)).setPosition(CX + TC, BY - X0, CRACK_Z);
const TBi = TB.clone().invert();

// ───────── 비행 경로: [시각, 위치, 시선, 위쪽] ─────────
const keysA = [
  [0, [6, 36, -1750], [.02, .36, 1], [0, 1, 0]],
  [.5, [4, 25, -1655], [.02, .40, 1], [.03, 1, 0]],
  [1.1, [0, 14, -1535], [0, .38, 1], [-.05, 1, 0]],
  [1.9, [-2, 10, -1395], [.02, .22, 1], [0, 1, 0]],
  [2.45, [6, 11, -1300], [.12, .14, 1], [.12, 1, 0]],
  [3.0, [50, 24, -1205], [.55, .10, 1], [.42, 1, 0]],
  [3.55, [150, 44, -1120], [.62, .10, 1], [.30, 1, 0]],
  [4.1, [225, 54, -1020], [.18, .16, 1], [-.22, 1, 0]],
  [4.7, [240, 62, -905], [.02, .15, 1], [0, 1, 0]],
  [5.3, [262, 82, -765], [.22, .30, 1], [.35, 1, 0]],
  [5.8, [330, 116, -635], [.55, .42, .85], [.95, .45, -.1]],
  [6.3, [412, 158, -535], [.22, .80, .45], [.75, -.35, .5]],
  [6.8, [438, 212, -487], [.03, 1, .10], [.2, -.1, 1]],
  [7.4, [440, 330, -480], [0, 1, .03], [0, 0, 1]],
  [8.1, [440, 585, -480], [.03, 1, -.03], [-.30, 0, 1]],
  [8.8, [440, 895, -480], [-.03, 1, .03], [-.75, 0, .8]],
  [9.4, [440, 1210, -480], [0, 1, 0], [-1, 0, .25]],
  [9.9, [440, 1510, -480], [0, 1, .02], [-1, 0, 0]],
];
const keysB = [ // B 좌표계 (x 가 통로 축)
  [10.35, [-2280, 480, 10], [1, -.04, .02], [0, 1, .15]],
  [10.8, [-1800, 330, 90], [1, .03, -.10], [0, .8, -.75]],
  [11.25, [-1240, 480, 190], [1, .02, -.12], [0, -.1, -1]],
  [11.7, [-680, 640, 20], [1, -.08, -.10], [0, -1, -.2]],
  [12.1, [-160, 540, -190], [1, -.05, .10], [0, -.4, 1]],
  [12.45, [320, 520, -120], [.80, .06, .85], [0, .7, .8]],
  [12.75, [780, 580, -30], [-.15, .0, 1.15], [0, 1, .25]],
  [13.05, [1240, 640, -40], [-1, .02, .55], [0, 1, 0]],
  [13.4, [1830, 690, -230], [-1, .0, .14], [0, 1, 0]],
  [13.8, [2220, 600, -900], [-1, .02, .44], [0, 1, 0]],
  [14.2, [1830, 370, -1720], [-.86, .14, .86], [.06, 1, 0]],
  [14.55, [900, 300, -2160], [-.40, .20, 1.05], [.10, 1, 0]],
  [14.8, [200, 125, -2000], [-.08, .30, 1.02], [.04, 1, 0]],
];
const toW = ([t, p, f, u], dt = 0) => [t + dt, V(...p).applyMatrix4(TB), V(...f).normalize().transformDirection(TB), V(...u).transformDirection(TB)];
const toA = ([t, p, f, u], dt = 0) => [t + dt, V(...p).applyMatrix4(TBi), V(...f).normalize().transformDirection(TBi), V(...u).transformDirection(TBi)];
const idA = ([t, p, f, u]) => [t, V(...p), V(...f).normalize(), V(...u).normalize()];
const fromB = k => [k[0] - LOOP, V(...k[1]), V(...k[2]).normalize(), V(...k[3]).normalize()];
const K = [fromB(keysB.at(-2)), fromB(keysB.at(-1)), ...keysA.map(idA), ...keysB.map(k => toW(k)), toW(keysA[0], LOOP), toW(keysA[1], LOOP), toW(keysA[2], LOOP)];
const cPos = curve(K.map(k => [k[0], k[1].toArray()])), cFwd = curve(K.map(k => [k[0], k[2].toArray()])), cUp = curve(K.map(k => [k[0], k[3].toArray()]));
const fov = steps([[0, 74], [2, 78], [5, 76], [7.2, 82], [10, 84], [12, 88], [13.6, 72], [14.4, 70], [15, 74]]);

// 비행 경로와 부딪히는 건물은 처음부터 짓지 않는다
const HT = .8, flatPath = [], T_ = Math.PI;
for (let t = 0; t <= 7.6; t += .02) { const [x, y, z] = cPos(t), R = Ra(t); if (t < 6.6) flatPath.push([x, z, y]); if (t > 2) flatPath.push([x - 40, T_ * R - z, 2 * R - y]); }
for (let t = 10.2; t < 13.4; t += .01) { const p = V(...cPos(t)).applyMatrix4(TBi); const g = TWIST * tubeAt(t) * ss(9.6, 11, t) * (p.x + 480), c = Math.cos(-g), s = Math.sin(-g), a = p.y - TC, b = p.z, y = TC + a * c - b * s, z = a * s + b * c, k = 1 + HT * tubeAt(t), H = HW, D = 980;
  for (const [q, h] of [[z, y], [LEN + z, y], [H + y, H - z], [2 * H + D - z, D - y], [3 * H + 2 * D - y, H + z]]) flatPath.push([p.x, q, h / k]); }
for (let t = 14; t < 15; t += .01) { const p = V(...cPos(t)).applyMatrix4(TBi); flatPath.push([p.x, p.z, p.y]); }
// (경로 표본이 많아 100m 격자로 나눠 찾는다)
const grid = new Map(), gk = (a, b) => a * 1000 + b; for (const p of flatPath) { const k = gk(Math.floor(p[0] / 100), Math.floor(p[1] / 100)); (grid.get(k) ?? grid.set(k, []).get(k)).push(p); }
const blocked = (x, s, hw, hd, h) => { const i = Math.floor(x / 100), j = Math.floor(s / 100); for (let a = -1; a < 2; a++) for (let b = -1; b < 2; b++) for (const p of grid.get(gk(i + a, j + b)) ?? []) if (Math.abs(p[0] - x) < hw + 7 && Math.abs(p[1] - s) < hd + 7 && p[2] < h + 9) return true; return false; };

// ───────── 렌더러 ─────────
const renderer = new THREE.WebGLRenderer({ antialias: false, powerPreference: 'high-performance', preserveDrawingBuffer: CAP });
renderer.autoClear = false; document.body.appendChild(renderer.domElement);
const cam = new THREE.PerspectiveCamera(75, 1, 1, 14000); cam.matrixAutoUpdate = false;
const scene = new THREE.Scene(), W = f => ({ value: f });
const lutA = makeLut(), lutB = makeLut(), lutF = makeLut(); fillLut(lutF, () => 0, 0);
const shared = { uT: W(0), uFog: W(1 / 2600), uFogC: W(V(.046, .062, .104)) };
const geoCity = makeCity({ x0: X0, x1: X1, s0: S0, s1: S1, blocked });
const layerBlocked = (x, s, hw) => false;
const geoLayer = makeCity({ x0: -720, x1: 720, s0: -720, s1: 720, dense: true });
const geoRiver = makeRiver(), geoLM = makeLandmarks(), geoOver = makeOverpasses();
const sheets = [];
function sheet(lut, parts, mat4) {
  const u = { ...shared, uCam: W(V(0, 0, 0)), uLut: W(lut), uShift: W(0), uGear: W(1), uTwist: W(0), uTail: W(1), uAxis: W(new THREE.Vector2(TC, 0)), uOpen: W(new THREE.Vector4(0, 0, 0, 3)), uHs: W(1), uSink: W(0), uGlow: W(0), uCeil: W(0) };
  const g = new THREE.Group(); g.matrixAutoUpdate = false; g.matrix.copy(mat4);
  for (const [geo, vs, fs, side] of parts) { const m = new THREE.Mesh(geo, new THREE.ShaderMaterial({ uniforms: u, vertexShader: vs, fragmentShader: fs, side: side ?? THREE.FrontSide })); m.frustumCulled = false; g.add(m); }
  scene.add(g); const o = { g, u, inv: mat4.clone().invert() }; sheets.push(o); return o; }
const cityP = [geoCity, S.cityVS, S.cityFS], lmP = [geoLM, S.lmVS, S.lmFS, THREE.DoubleSide], rvP = [geoRiver, S.riverVS, S.riverFS, THREE.DoubleSide];
const farG = new THREE.PlaneGeometry(24000, 24000, 1, 1).rotateX(-PI / 2).translate(0, -14, 0), farP = [farG, S.farVS, S.farFS, THREE.DoubleSide];
const I4 = new THREE.Matrix4(), flip = y => new THREE.Matrix4().makeRotationZ(PI).setPosition(CX, y, CRACK_Z);
const A = sheet(lutA, [cityP, lmP, rvP, farP], I4), Bs = sheet(lutB, [cityP, lmP, rvP, farP], TB);
const geoSide = makeCity({ x0: 1520, x1: 3280, s0: -3600, s1: 1200, blocked });
const SA = sheet(lutF, [[geoSide, S.cityVS, S.cityFS]], I4), SB = sheet(lutF, [[geoSide, S.cityVS, S.cityFS]], TB);
const ov = [geoOver, S.lmVS, S.lmFS, THREE.DoubleSide], lay = [geoLayer, S.cityVS, S.cityFS];
const F1 = sheet(lutF, [lay, ov], flip(L1)), F2 = sheet(lutF, [lay, ov], flip(L2).multiply(new THREE.Matrix4().makeRotationY(PI)));
const capAt = x => { const m = flip(BY - X0 + x); return m.multiply(new THREE.Matrix4().makeScale(2.2, 2.2, 2.2)); };
const F3 = sheet(lutF, [lay, ov], capAt(X1 + 700)), F4 = sheet(lutF, [lay, ov], new THREE.Matrix4());
const sky = new THREE.Mesh(new THREE.SphereGeometry(1, 32, 24), new THREE.ShaderMaterial({ uniforms: { ...shared, uCam: W(V(0, 0, 0)), uCeil: W(0) }, vertexShader: S.skyVS, fragmentShader: S.skyFS, side: THREE.BackSide, depthWrite: false, depthFunc: THREE.LessEqualDepth }));
sky.matrixAutoUpdate = false; sky.frustumCulled = false; sky.renderOrder = 10; scene.add(sky);

// ───────── 후처리 ─────────
const HF = { type: THREE.HalfFloatType, depthBuffer: false, minFilter: THREE.LinearFilter, magFilter: THREE.LinearFilter };
const rt = new THREE.WebGLRenderTarget(4, 4, { ...HF, depthBuffer: true, samples: CAP ? 2 : 4 }); rt.depthTexture = new THREE.DepthTexture(4, 4, THREE.UnsignedIntType);
const rtM = new THREE.WebGLRenderTarget(4, 4, HF), dn = [], up = []; const NB = 6;
for (let i = 0; i < NB; i++) { dn.push(new THREE.WebGLRenderTarget(4, 4, HF)); up.push(new THREE.WebGLRenderTarget(4, 4, HF)); }
const qs = new THREE.Scene(), qc = new THREE.Camera(), qm = new THREE.Mesh(new THREE.BufferGeometry().setAttribute('position', new THREE.BufferAttribute(new Float32Array([-1, -1, 0, 3, -1, 0, -1, 3, 0]), 3))); qm.frustumCulled = false; qs.add(qm);
const pm = (fs, u) => new THREE.ShaderMaterial({ vertexShader: S.fsVS, fragmentShader: fs, uniforms: u, depthTest: false, depthWrite: false });
const mBlur = pm(S.blurFS, { tC: W(rt.texture), tD: W(rt.depthTexture), uInv: W(new THREE.Matrix4()), uPrev: W(new THREE.Matrix4()), uRes: W(new THREE.Vector2()), uAmt: W(1) });
const mDn = pm(S.downFS, { tC: W(null), uPx: W(new THREE.Vector2()), uTh: W(0) }), mUp = pm(S.upFS, { tC: W(null), tB: W(null), uPx: W(new THREE.Vector2()), uK: W(1) }), mOut = pm(S.outFS, { tC: W(rtM.texture), tB: W(up[0].texture), uT: shared.uT, uAsp: W(1), uExp: W(1.62) });
const pass = (m, t) => { qm.material = m; renderer.setRenderTarget(t); renderer.render(qs, qc); };
let scale = Math.min(window.devicePixelRatio || 1, 2);
function resize() { const w = innerWidth, h = innerHeight; renderer.setPixelRatio(scale); renderer.setSize(w, h, false); const W2 = Math.max(8, Math.floor(w * scale)), H2 = Math.max(8, Math.floor(h * scale)); rt.setSize(W2, H2); rtM.setSize(W2, H2);
  for (let i = 0; i < NB; i++) { const q = 2 ** (i + 1); dn[i].setSize(Math.max(1, W2 / q | 0), Math.max(1, H2 / q | 0)); up[i].setSize(dn[i].width, dn[i].height); } cam.aspect = w / h; mOut.uniforms.uAsp.value = w / h; }
addEventListener('resize', resize); resize();

// ───────── 카메라 ─────────
function pose(t, out) { const p = V(...cPos(t)), f = V(...cFwd(t)).normalize(), u = V(...cUp(t));
  const sh = .0035 * (ss(6.4, 7.4, t) - ss(12.6, 13.4, t)); f.x += sh * Math.sin(t * 31); f.z += sh * Math.cos(t * 27);
  const z = f.clone().negate().normalize(), x = u.clone().cross(z).normalize(), y = z.clone().cross(x); out.makeBasis(x, y, z).setPosition(p); return p; }
const mW = new THREE.Matrix4(), mPrev = new THREE.Matrix4(), pvPrev = new THREE.Matrix4(), DEG = PI / 180;
const setFov = t => { const a = cam.aspect; let f = fov(t); if (a < 1.2) f = Math.min(104, 2 * Math.atan(Math.tan(f * DEG / 2) * Math.min(1.75, 1.35 / Math.max(a, .5))) / DEG * .92); cam.fov = f; cam.updateProjectionMatrix(); };

function render(t) {
  t = ((t % LOOP) + LOOP) % LOOP; shared.uT.value = t;
  fillLut(lutA, thA, t); if (t > 8) fillLut(lutB, thB, t);
  // 이전 프레임 자세 (셔터 180도)
  const dt = 1 / 60; setFov(t); pose(t - dt, mPrev); pvPrev.copy(cam.projectionMatrix).multiply(mPrev.clone().invert());
  const p = pose(t, mW); cam.matrix.copy(mW); cam.matrixWorld.copy(mW); cam.matrixWorldInverse.copy(mW).invert();
  SA.g.visible = t < 3; SB.g.visible = t > 13.05; A.g.visible = t < 8.4; F1.g.visible = t > 5.9 && t < 9.5; F2.g.visible = t > 6.9 && t < 10.3; Bs.g.visible = t > 8.2;
  for (const s of sheets) s.u.uCam.value.copy(p).applyMatrix4(s.inv);
  if (t > 9) sky.matrix.extractRotation(TB); else sky.matrix.identity(); sky.matrixWorldNeedsUpdate = true;
  // 시트 A
  A.u.uShift.value = 40; A.u.uGear.value = 1;
  A.u.uOpen.value.set(400, PI * Ra(t) - CRACK_Z, 66 * ss(6.0, 7.0, t), 3.4);
  A.u.uSink.value = 0; A.u.uCeil.value = .15 + .5 * ss(.2, 2, t);
  A.g.children[3].visible = t < 6.5;
  // 추락 층: 부딪히기 직전에 열린다
  F3.g.visible = t > 9.0 && t < 12.95; F4.g.visible = t > 12.35 && t < 13.75; F3.u.uCeil.value = F4.u.uCeil.value = .5;
  F4.g.matrix.makeRotationY(.4).scale(V(2.6, 2.6, 2.6)).setPosition(CX, BY - 500 - 5200 * ss(12.95, 13.75, t), CRACK_Z); F4.g.matrixWorldNeedsUpdate = true; F4.inv.copy(F4.g.matrix).invert();
  const near = (y, w) => 66 * ss(w, 105, y - p.y);
  F1.u.uOpen.value.set(0, 0, near(L1, 330), 3.6); F2.u.uOpen.value.set(0, 0, near(L2, 360), 3.6); F1.u.uHs.value = F2.u.uHs.value = 1.75; F1.u.uCeil.value = F2.u.uCeil.value = .55;
  // 시트 B
  const tube = tubeAt(t);
  Bs.u.uTwist.value = tube * TWIST * ss(9.6, 11, t); Bs.u.uTail.value = ss(13.0, 14.25, t); Bs.u.uHs.value = 1 + HT * tube; Bs.u.uCeil.value = lerp(.15, .6, 1 - ss(13.4, 15, t));
  Bs.u.uGlow.value = .85 * ss(11.2, 13.4, t) * (1 - ss(14.3, 15, t)) + .25; A.u.uGlow.value = .25;
  Bs.g.children[3].visible = t > 13.0;
  shared.uFog.value = steps([[0, 1 / 2900], [2, 1 / 1900], [6, 1 / 1450], [10, 1 / 1500], [10.8, 1 / 1250], [12.4, 1 / 1500], [13.6, 1 / 4600], [14.4, 1 / 4300], [15, 1 / 2900]])(t);
  renderer.setRenderTarget(rt); renderer.setClearColor(0x0b1020, 1); renderer.clear(); renderer.render(scene, cam);
  mBlur.uniforms.uInv.value.copy(mW).multiply(cam.projectionMatrixInverse); mBlur.uniforms.uPrev.value.copy(pvPrev); mBlur.uniforms.uAmt.value = .25; pass(mBlur, rtM);
  let src = rtM; for (let i = 0; i < NB; i++) { mDn.uniforms.tC.value = src.texture; mDn.uniforms.uPx.value.set(1 / src.width, 1 / src.height); mDn.uniforms.uTh.value = i ? 0 : .9; pass(mDn, dn[i]); src = dn[i]; }
  for (let i = NB - 2; i >= 0; i--) { mUp.uniforms.tC.value = src.texture; mUp.uniforms.tB.value = dn[i].texture; mUp.uniforms.uPx.value.set(1 / src.width, 1 / src.height); mUp.uniforms.uK.value = .9; pass(mUp, up[i]); src = up[i]; }
  pass(mOut, null);
}

if (CAP) { window.shot = t => { render(t); renderer.getContext().finish(); return p2(t); }; const p2 = t => cPos(t).map(Math.round); window.info = { city: geoCity.userData.count, layer: geoLayer.userData.count }; window.ready = true; }
else {
  render(0); let start = 0, last = 0, slow = 0, fast = 0, n = 0;
  const loop = now => { requestAnimationFrame(loop); start ||= now - (+Q.get('t') || 0) * 1000; const d = now - last; last = now;
    // 느린 기기에서는 해상도를 낮춰 움직임을 지킨다
    if (++n > 20 && d < 400) { slow = d > 24 ? slow + 1 : Math.max(0, slow - 1); if (slow > 24 && scale > .6) { scale = Math.max(.6, scale * .82); slow = 0; n = 0; resize(); } }
    render((now - start) / 1000); };
  requestAnimationFrame(loop);
}
