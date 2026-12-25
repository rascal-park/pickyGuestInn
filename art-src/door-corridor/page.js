(async () => {
// 이름, 설명, 보상, 효과 설명. 마지막 1 = 게임에 없던 문이라 문구를 새로 쓴 것
const I = [
['슬라임 숲', '축축한 풀 냄새. 문틈이 말랑하게 부풀었다 꺼진다.', '체력 +10%\n골드 +25', '손잡이 슬라임이 숨 쉬고 이슬이 떨어진다', 1],
['묘지', '비뚤어진 묘비와 마른 바람. 어딘가에서 뼈 부딪히는 소리가 난다.', '보상에 소품 1개 추가', '도깨비불이 돌고 안개가 깔리며 해골이 턱을 떤다'],
['개미굴', '흙 냄새가 짙다. 땅 아래에서 작은 발소리가 끝없이 들린다.', '정비 때 체력 +25%', '개미가 테두리를 줄지어 돌고 호박이 빛난다'],
['늑대의 방', '짐승 냄새와 낮은 울음소리. 바닥에 깊은 발톱 자국.', '골드 +45', '어둠 속 눈이 깜빡이고 발톱 자국이 빛난다'],
['버섯 숲', '달콤하고 눅눅한 냄새. 발밑에서 포자가 폴폴 피어오른다.', '희귀 카드 1장 추가', '갓이 들썩이고 포자가 피어오른다'],
['거친 평야', '노을빛 흙먼지. 멀리서 북소리와 거친 발소리가 다가온다.', '체력 +10%\n골드 +25', '북소리에 맞춰 문이 울리고 흙먼지가 분다'],
['거친 산', '붉은 바위벽에서 열기가 오른다. 하늘에서 큰 날갯짓 소리가 난다.', '골드 +70', '용암 금이 맥박처럼 밝아지고 불티가 오른다'],
['물 빠진 선착장', '젖은 밧줄 소리. 말라붙은 바닥에 물 자국이 길게 이어진다.', '손님·시너지 카드 1장 추가', '둥근 창에 물이 출렁이고 물방울이 떨어진다'],
['시계탑', '멎은 초침 소리가 어딘가에서 한 번 울린다.', '보상 1장 추가\n골드 +20', '초침이 한 칸씩 가고 톱니와 김이 움직인다'],
['심연 입구', '발아래에서 차가운 바람이 분다. 바닥이 보이지 않는다.', '희귀 카드 1장 추가\n골드 +30', '소용돌이가 돌고 두 눈이 따로 깜빡인다'],
['얼어붙은 고개', '문고리에 서리가 앉았다. 눈 밟는 소리가 문 앞에서 멈춘다.', '정비 때 체력 +25%', '눈이 날리고 고드름에 빛이 지나간다', 1],
['붉은 인형극장', '막 뒤에서 박수 소리. 객석은 비어 있는데 인형이 고개를 든다.', '보상에 소품 1개 추가', '막이 흔들리고 가면이 번갈아 고개를 끄덕인다', 1],
['잊힌 서고', '마른 종이 냄새. 아무도 없는데 책장이 한 장 넘어간다.', '보상 1장 추가', '깃펜이 혼자 글을 쓰고 책장이 날아오른다', 1],
['빈 객실 복도', '아무도 묵지 않는 방. 문 밑으로 누군가 지나간다.', '골드 +45', '문 밑 빛을 발 그림자가 지나고 손잡이가 덜컥인다', 1],
['새벽 문', '문이 손님의 이름을 하나씩 부른다. 이 문 너머가 마지막이다.', '마지막 밤', '햇살과 꽃잎이 흩날리고 열쇠구멍이 빛난다'],
['맡김방', '긴 귀 하나가 먼저 보인다. 로벨이 망치를 안고 기다린다.', '싸움 없음 · 로벨의 상점', '로벨이 창구에 서서 눈을 깜빡이며 동전을 튕긴다', 1],
['난롯방', '싸움 없이 쉴 수 있는 방. 이번 밤은 지나간다.', '체력 +70% · 보상 없음', '불빛이 천천히 숨 쉬고 촛불 곁에서 고양이가 잔다'],
['수상한 문', '손잡이가 따뜻하다. 안에서 누군가 웃는 소리가 난다.', '도박·거래·휴식·싸움 중 하나', '주사위, 돈주머니, 달, 발톱이 번갈아 튀어나온다']];
const $ = q => document.querySelector(q), { floor, round, hypot } = Math, load = async s => { const i = new Image(); i.src = s; await i.decode(); return i; };
await Promise.all([document.fonts.load('22px G', '가'), document.fonts.load('bold 22px G', '가')]);
const F = DOORFX, doors = await F.load(), hall = { 3: await load('hall3.png'), 4: await load('hall4.png') }, M = '../monster-75/maps/';
const rooms = await Promise.all(I.map((_, i) => load(i < 15 ? `${M}flat_${String(i).padStart(2, '0')}.png` : i === 15 ? M + 'inn_shop.png' : i === 16 ? 'room_hearth.png' : 'room_attic.png')));
const st = $('#stage').getContext('2d'), TOP = 32, BASE = 570, Y0 = 280, XS = { 3: [294, 672, 1050], 4: [205, 515, 829, 1139] }, PW = { 3: 306, 4: 246 };
let via = '', surprise = 0, set = [0, 1, 3], mode = 'three', mark = '', fx = true, hover = -1, enter = null, room = -1;
const mk = (w, h) => { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; }, hex = c => [1, 3, 5].map(i => parseInt(c.slice(i, i + 2), 16));
// 문빛과 그림자를 배경 점에 직접 칠한 조각 (4단계, 흐림 없음)
const lit = {}; function light(n, x, i, l, red) { const key = [n, x, i, l, red].join(); if (lit[key]) return lit[key]; const w = 310, h = 380, X = x - 155, Y = Y0, c = mk(w, h), g = c.getContext('2d', { willReadFrequently: true }); g.drawImage(hall[n], -X, -Y); const d = g.getImageData(0, 0, w, h), p = d.data, col = hex(red ? '#ff3a28' : F.FX[i].glow);
  const dr = doors[i], A = dr.src.data, warm = F.FX[i].warm, solid = (sx, sy) => sx >= 0 && sy >= 0 && sx < F.W && sy < F.H && A[(sy * F.W + sx) * 4 + 3] > 0, R = warm ? 1.35 : 1;
  for (let y = 0; y < h; y++) for (let u = 0; u < w; u++) { const a = floor(u / 2) * 2 - 155, b = floor(y / 2) * 2 + Y, k = (y * w + u) * 4, sx = a + F.W / 2, sy = b - BASE + F.FL; let v;
    // 문틀이 벽에 드리운 그림자: 문 모양 그대로 두 단계
    if (b < BASE - 4) { const s = solid(sx - 4, sy - 4) || solid(sx + 2, sy) || solid(sx - 2, sy) || solid(sx, sy + 2) ? .5 : solid(sx - 8, sy - 6) || solid(sx + 4, sy) ? .76 : 1; if (s < 1) { p[k] *= s; p[k + 1] *= s; p[k + 2] *= s + (1 - s) * .12; } v = l ? (warm ? .3 : .17) * Math.max(0, 1 - hypot(a / (150 * (warm ? 1.03 : 1)), (b - BASE + 110) / 185)) : 0; }
    else { const e = hypot(a / (warm ? 154 : 140), (b - BASE + 4) / (warm ? 88 : 66)); v = l && e < 1 ? .5 * R * (1 - e) : 0; const s = hypot(a / (dr.w / 2 + 8), (b - BASE) / 8); if (s < 1) { p[k] *= .42; p[k + 1] *= .42; p[k + 2] *= .48; } }
    v = floor(v * (1 + l * .22) * 40) / 40; for (let q = 0; q < 3; q++) p[k + q] = Math.min(255, p[k + q] + col[q] * v * (.35 + p[k + q] / 200)); }
  g.putImageData(d, 0, 0); return lit[key] = c; }
// 글자는 반투명 가장자리를 없애 도트로 맞춘다
const texts = {}; function text(s, bold, color) { const key = s + bold + color; if (texts[key]) return texts[key]; const f = `${bold ? 'bold ' : ''}22px G`, m = mk(8, 8).getContext('2d'); m.font = f; const c = mk(Math.ceil(m.measureText(s).width) + 4, 30), g = c.getContext('2d'); g.font = f; g.fillStyle = color; g.textBaseline = 'middle'; g.fillText(s, 2, 15); const d = g.getImageData(0, 0, c.width, 30); for (let k = 3; k < d.data.length; k += 4) d.data[k] = d.data[k] > 110 ? 255 : 0; g.putImageData(d, 0, 0); return texts[key] = c; }
function wrap(s, w) { const o = []; let l = ''; for (const a of s.split(' ')) { const n = l ? l + ' ' + a : a; if (l && text(n, false, '#000').width > w) { o.push(l); l = a; } else l = n; } return [...o, l]; }
const over = [];
function panel(x, i, n, tag) { let name = I[i][0], hint = I[i][1], rew = I[i][2]; if (tag === 'red') { name = '붉은 문 · ' + name; rew = '정예 방벽 · 소품 3택1\n골드 +50%'; } if (tag === 'boss') { name += '의 문지기'; hint = '방패에 쓸린 자국이 깊다. 구역의 주인이 기다린다.'; rew = '희귀 카드 확정\n골드 +40'; }
  const L = [[name, true, tag ? '#8c1410' : '#2a140c'], ...wrap(hint, PW[n]).map(s => [s, false, '#3a2218']), ...rew.split('\n').flatMap(s => wrap(s, PW[n])).map(s => [s, true, '#74300a'])], lh = L.length > 5 ? 25 : 27; if (L.length > 6 || L.some((l, k) => k && text(...l).width > PW[n] + 4)) over.push([i, n, L.length]); let y = 172 - floor(L.length * lh / 2); for (const l of L) { const c = text(...l); st.drawImage(c, round(x - c.width / 2), y - TOP); y += lh; } }
const frame = (i, t) => doors[i].draw(fx ? t + i * 1.7 : 0), still = i => { const d = doors[i]; return d.still(); };
const slots = () => { const n = set.length === 4 ? 4 : 3; return (set.length === 1 ? [[672, set[0]]] : set.map((i, k) => [XS[n][k], i])).map(([x, i], k) => ({ n, x, i, tag: mark === 'boss' ? 'boss' : mark === 'red' && k === 1 ? 'red' : '' })); };
const cache = new Map(); let last = -1; const pic = (i, t) => { if (cache.get(i) !== last) { fx ? frame(i, t) : still(i); cache.set(i, last); } return doors[i].c; };
function hallDraw(t) { const S = slots(), n = S[0].n; st.imageSmoothingEnabled = false; st.drawImage(hall[n], 0, -TOP); const l = fx ? 1 + floor((Math.sin(t * 2.2) + 1) * 1.49) : 0; for (const s of S) { st.drawImage(light(n, s.x, s.i, l, s.tag === 'red'), s.x - 155, Y0 - TOP); st.drawImage(pic(s.i, t), s.x - F.W / 2, BASE - F.FL - TOP); panel(s.x, s.i, n, s.tag); }
  if (hover >= 0 && S[hover] && !enter) { const x = S[hover].x, y = BASE - TOP + 20 + (fx ? floor(t * 3) % 2 * 2 : 0); st.fillStyle = '#ffe2a0'; for (let k = 0; k < 5; k++) st.fillRect(x - 2 - k * 2, y + k * 2, 4 + k * 4, 2); } }
const buf = mk(1344, 618), bg = buf.getContext('2d');
function draw(t) { if (room >= 0) { const r = rooms[room], z = r.width < 700 ? 2 : 1, w = r.width * z, h = r.height * z; st.imageSmoothingEnabled = false; st.fillStyle = '#0c0808'; st.fillRect(0, 0, 1344, 618); st.drawImage(r, round((1344 - w) / 2), h > 618 ? round((618 - h) * .6) : round((618 - h) / 2), w, h); const c = text(via + I[room][0], true, '#fff0cc'); st.fillStyle = '#1c100c'; st.fillRect(24, 20, c.width + 24, 40); st.drawImage(c, 36, 25); return; }
  hallDraw(t); if (enter) { const k = (performance.now() - enter.at) / 110, z = [1, 2, 3, 4, 6][Math.min(4, floor(k))]; if (k > 6) { room = enter.i; via = ''; if (room === 17) { if (surprise++ % 2) { room = floor(Math.random() * 14); via = '수상한 문 · '; } } enter = null; return; } bg.drawImage(st.canvas, 0, 0); st.fillStyle = '#0c0808'; st.fillRect(0, 0, 1344, 618); if (k < 5) st.drawImage(buf, round(672 - enter.x * z), round(309 - (BASE - TOP - 100) * z), 1344 * z, 618 * z); } }
const hit = e => { const r = st.canvas.getBoundingClientRect(), x = (e.clientX - r.left) * 1344 / r.width; return slots().findIndex(s => Math.abs(s.x - x) < 150); };
st.canvas.onmousemove = e => hover = hit(e); st.canvas.onmouseleave = () => hover = -1; st.canvas.onclick = e => { if (room >= 0) { room = -1; return; } const k = hit(e); if (k >= 0 && !enter) { const s = slots()[k]; enter = { i: s.i, x: s.x, at: performance.now() }; } };
const bar = $('#bar'); let deck = [2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 16, 17, 0, 1, 3];
const next = n => { set = deck.splice(0, n); deck.push(...set); }, B = [['three', '문 3개', () => { mark = ''; next(3); }], ['four', '문 4개', () => { mark = ''; next(4); }], ['red', '붉은 문', () => { mark = 'red'; set = [2, 3, 4]; }], ['boss', '문지기', () => { mark = 'boss'; set = [1]; }], ['dawn', '새벽 문', () => { mark = ''; set = [14]; }]];
const paint = () => [...bar.children].forEach(b => b.setAttribute('aria-pressed', b.dataset.k === mode || b.dataset.k === 'fx' && fx)); const add = (k, s, f) => { const b = document.createElement('button'); b.dataset.k = k; b.textContent = s; b.onclick = () => { f(); paint(); }; bar.append(b); };
B.forEach(([k, s, f]) => add(k, s, () => { room = -1; enter = null; mode = k; f(); })); add('more', '다른 문으로', () => { room = -1; mark = ''; const n = set.length === 4 ? 4 : 3; mode = n === 4 ? 'four' : 'three'; next(n); }); add('fx', '효과', () => { fx = !fx; cache.clear(); }); paint();
const cards = I.map((d, i) => { const b = document.createElement('button'), c = mk(316, 340); b.append(c, Object.assign(document.createElement('b'), { textContent: d[0] }), Object.assign(document.createElement('span'), { textContent: d[3] + (d[4] ? ' (설명 문구 새로 씀)' : '') })); b.onclick = () => { room = -1; enter = null; mark = ''; mode = 'three'; const o = set.filter(x => x !== i && x !== 14); set = [o[0] ?? 0, i, o[1] ?? (i === 1 ? 3 : 1)]; if (set[0] === set[2]) set[2] = set[0] === 3 ? 5 : 3; paint(); scrollTo({ top: 0, behavior: 'smooth' }); }; $('#all').append(b); return { b, c, i, on: false }; });
cards.forEach(c => { new IntersectionObserver(([e]) => c.on = e.isIntersecting).observe(c.b); });
function card(c, t) { const g = c.c.getContext('2d'); g.drawImage(hall[3], 672 - 158, 250, 316, 340, 0, 0, 316, 340); g.drawImage(light(3, 672, c.i, fx ? 2 : 0, false), 3, 30); g.drawImage(pic(c.i, t), 0, BASE - F.FL - 250); }
function tick(t) { last = t; draw(t); for (const c of cards) if (c.on) card(c, t); }
window.DBG = { over, cards, card, tick, setSet: (s, m = '') => { set = s; mark = m; room = -1; }, stop: () => stop = true, get frame() { return last; } }; let stop = false, prev = -1;
(function loop(now) { const f = floor((now || 0) / 1000 * 12); if (!stop && f !== prev) { prev = f; tick(f / 12); } requestAnimationFrame(loop); })();
})();
