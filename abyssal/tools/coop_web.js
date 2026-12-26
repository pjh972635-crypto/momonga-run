// 웹판 두 개를 진짜 중개 서버로 이어 본다. 방 번호를 받고, 초대 링크로 들어가고, 대기실이 열리는지까지.
//   node tools/coop_web.js [주소]
//   BROKER=ws://127.0.0.1:9000/peerjs  직접 띄운 중개 서버로 (npx peerjs --port 9000 --path / --key peerjs)
//   ROOM=123456                        없는 방에 들어가 실패하는 모습을 본다
//   DIVE=1                             이어진 뒤 둘이 심연으로 내려가 본다
//   SHOTS=폴더                          화면을 남긴다. LOG=1 이면 오간 말도 적는다
// 공개 서버는 직접 띄운 것보다 까다롭다(신청에 빈칸이 있으면 말없이 끊는다). 통신을 건드렸으면 꼭 진짜 서버로 돌린다.
const { chromium } = require('playwright');
const url = process.argv[2] || 'https://pjh972635-crypto.github.io/momonga-run/abyssal-web/';
const broker = process.env.BROKER || '', shots = process.env.SHOTS || '';
const proxy = process.env.HTTPS_PROXY ? { server: process.env.HTTPS_PROXY, bypass: '127.0.0.1,localhost' } : undefined;

const spy = broker => {
  const log = window.__net = [], start = performance.now();
  const say = (...a) => log.push(((performance.now() - start) / 1000).toFixed(1) + ' ' + a.join(' '));
  const text = async d => typeof d === 'string' ? d : new TextDecoder().decode(d instanceof Blob ? await d.arrayBuffer() : d);
  const Socket = window.WebSocket;
  window.WebSocket = function (u, p) {
    say('WS', u);
    const w = p ? new Socket(broker ? broker + new URL(u).search : u, p) : new Socket(broker ? broker + new URL(u).search : u);
    w.addEventListener('close', e => say('WS close', e.code));
    w.addEventListener('message', async e => say('<-', (await text(e.data)).slice(0, 90)));
    const send = w.send.bind(w);
    w.send = d => { text(d).then(t => t.includes('HEARTBEAT') || say('->', t.slice(0, 90))); send(d); };
    return w;
  };
  window.WebSocket.prototype = Socket.prototype;
  Object.assign(window.WebSocket, { CONNECTING: 0, OPEN: 1, CLOSING: 2, CLOSED: 3 });
  const Peer = window.RTCPeerConnection;
  window.RTCPeerConnection = function (...a) {
    const p = new Peer(...a);
    p.addEventListener('connectionstatechange', () => say('RTC', p.connectionState));
    p.addEventListener('icecandidate', e => e.candidate && say('RTC cand', e.candidate.candidate));
    return p;
  };
  window.RTCPeerConnection.prototype = Peer.prototype;
};

(async () => {
  const browser = await chromium.launch({ proxy, args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--disable-background-timer-throttling', '--disable-renderer-backgrounding', '--disable-backgrounding-occluded-windows'] });
  const errors = [];
  const visit = async query => {
    const page = await (await browser.newContext({ viewport: { width: 640, height: 360 } })).newPage();
    await page.addInitScript(spy, broker);
    page.on('pageerror', e => errors.push(String(e)));
    await page.goto(url + query);
    await page.waitForSelector('#start:not([hidden])', { timeout: 80000 });
    await page.evaluate(() => document.getElementById('start').click());
    await page.waitForFunction(() => document.getElementById('cover').hidden, undefined, { timeout: 80000 });
    return page;
  };
  const net = page => page.evaluate(() => window.__net);
  const until = async (page, test, seconds) => { for (let i = 0; i < seconds * 2; i++) { if ((await net(page)).some(l => test.test(l))) return true; await page.waitForTimeout(500); } return false; };
  const tap = async (page, x, y, ms = 1500) => { await page.mouse.click(x, y); await page.waitForTimeout(ms); };
  // 처음 온 이는 초대를 받으면 직업만 고르고 거점으로 간다.
  const arrive = async room => {
    const page = await visit('?room=' + room);
    for (let i = 0; i < 6 && !(await net(page)).some(l => /WS wss/.test(l)); i++) { await tap(page, 120, 217, 2500); await tap(page, 260, 341, 2500); await until(page, /WS wss/, 12); }
    return page;
  };
  const picture = async (page, name) => shots && await page.screenshot({ path: `${shots}/${name}.png`, timeout: 60000 });
  let good = false;
  const pages = [];
  try {
    if (process.env.ROOM) {
      const guest = await arrive(process.env.ROOM); pages.push(guest);
      await guest.waitForTimeout(6000); await picture(guest, 'calling');
      await guest.waitForTimeout(34000); await picture(guest, 'nobody');
    } else {
      const host = await arrive('000000'); pages.push(host);
      await host.waitForTimeout(1500);
      await tap(host, 320, 229); await tap(host, 320, 217); // 그만두기 (판마다 높이가 조금 다르다)
      await picture(host, 'menu');
      await tap(host, 258, 174, 500);
      await until(host, /id=abyssal-lost-depths-\d{6}&/, 20);
      const code = (await net(host)).join('\n').match(/id=abyssal-lost-depths-(\d{6})&/)[1];
      console.log('방 번호', code);
      const guest = await arrive(code); pages.push(guest);
      const start = Date.now();
      good = await until(guest, /RTC connected/, 40) && await until(host, /RTC connected/, 5);
      console.log(good ? `이어졌다 (${((Date.now() - start) / 1000).toFixed(1)}초)` : '이어지지 않았다');
      await guest.waitForTimeout(5000);
      await picture(host, 'host'); await picture(guest, 'guest');
      if (good && process.env.DIVE) {
        await tap(guest, 320, 231); await tap(host, 320, 244); // 창 닫기
        await tap(host, 378, 15, 4000); // 심연으로
        await picture(host, 'dive0');
        for (let i = 1; i < 7; i++) { await host.waitForTimeout(9000); await picture(host, 'dive_h' + i); await picture(guest, 'dive_g' + i); }
      }
    }
  } catch (e) { console.log('멈춤', e); }
  if (process.env.LOG) for (const page of pages) console.log('---\n' + (await net(page)).join('\n'));
  if (errors.length) console.log('페이지 오류', errors);
  await browser.close();
  process.exit(good || process.env.ROOM ? 0 : 1);
})();
