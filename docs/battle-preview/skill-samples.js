const fxControls = {
  scenario: document.querySelector('#scenario'),
  action: document.querySelector('#action'),
  play: document.querySelector('#play'),
  restart: document.querySelector('#restart'),
  speed: document.querySelector('#speed'),
  still: document.querySelector('#still'),
  scrub: document.querySelector('#scrub'),
  time: document.querySelector('#time'),
  feedback: document.querySelector('#feedback'),
};
// Slot order and x anchors follow BattleScene.standPoints. Y is fitted to the preview's visible floor.
const standPoints = [
  [290,180,106], [246,104,98],
  [176,208,108], [112,132,108],
];
const allPositions = standPoints.map(([x,y,size]) => ({
  x: x / 844 * 100, y: (y - 92) * .4, size, depth: 300 - y,
}));
const wardSize = { width: 60, height: 52, anchorY: 66/80 };
const dragonMouth = {
  attack_0: [326,156],
  attack_1: [293,132],
  breath_2: [237,146],
};
const foePosition = { x: 74, y: 5, size: 125, depth: 3 };
const textures = {
  tailor: [192, 32], tailor_ward: [80, 80], tailor_break: [48, 48],
  dragon_inhale: [48, 48], dragon: [192, 64], dragon_hit: [80, 80], dragon_embers: [48, 40],
  ...basicTextures,
};
const loaded = new Map();
const source = art + 'production/fx/skill-samples/fx_skill_';
const motion = window.matchMedia('(prefers-reduced-motion: reduce)');
const skillLength = 3200;
const basicLength = 1660;
const compareOffset = 1910;
const duration = () => ({ compare:compareOffset+skillLength, basic:basicLength, skill:skillLength })[fxControls.action.value];
function timeline(t) {
  if (fxControls.action.value === 'compare') {
    return t >= compareOffset ? { basic:false, time:t-compareOffset } : { basic:true, time:Math.min(t,basicLength) };
  }
  return { basic:fxControls.action.value === 'basic', time:t };
}
const when = {
  weave: 500, ward: 750, shieldHit: 1250, shieldBreak: 1700,
  inhale: 600, breath: 1100, impact: 1400, burnTick: 2350,
};
const hits = [
  { time: when.weave, kind: 'tailor', label: '재단사 · 금실을 보냅니다' },
  { time: when.inhale, kind: 'dragon', label: '용 · 숨을 들이마십니다' },
  { time: when.ward, kind: 'tailor', label: '루미에와 사냥꾼 · 방벽 생성' },
  { time: when.breath, kind: 'dragon', label: '용 · 한 모금 불' },
  { time: when.shieldHit, kind: 'tailor', label: '루미에 · 방벽이 피해를 흡수합니다' },
  { time: when.impact, kind: 'dragon', label: '이끼 슬라임 · 명중, 잔불' },
  { time: when.shieldBreak, kind: 'tailor', label: '루미에 · 방벽 파괴' },
  { time: when.burnTick, kind: 'dragon', label: '이끼 슬라임 · 잔불 피해' },
];
let elapsed = 0;
let speedFactor = 2;
let running = false;
let lastTick = null;
let frameRequest = 0;
let lastState = '';

function enabled(kind) {
  return fxControls.scenario.value === 'both' || fxControls.scenario.value === kind;
}

function makeState(t) {
  const ward = enabled('tailor'), flame = enabled('dragon');
  const created = ward && t >= when.ward;
  const absorbed = ward && t >= when.shieldHit;
  const broken = ward && t >= when.shieldBreak;
  const hit = flame && t >= when.impact;
  const ticked = flame && t >= when.burnTick;
  const tailorPose = !ward || t >= 1000 || t < 210 ? 'idle_0' : t < 390 ? 'attack_0' : t < when.weave ? 'attack_1' : t < when.ward ? 'ward_2' : 'attack_3';
  const dragonPose = !flame || t >= 1800 || t < when.inhale ? 'idle_0' : t < 850 ? 'attack_0' : t < when.breath ? 'attack_1' : t < 1510 ? 'breath_2' : 'attack_3';
  const members = [
    { ...keeper, hp: broken ? 83 : 86, shield: broken ? 0 : absorbed ? 7 : created ? 14 : 0, broken, statuses: [],
      pose: ward && (t >= when.shieldHit && t < 1390 || t >= when.shieldBreak && t < 1850) ? 'hit_0' : 'idle_0' },
    { ...hunter, hp: 52, shield: created ? 10 : 0, statuses: [] },
    { ...tailor, mana: ward ? t >= when.weave ? 0 : tailor.maxMana : tailor.mana, statuses: [], pose: tailorPose },
    { ...dragon, mana: flame ? t >= when.breath ? 0 : dragon.maxMana : dragon.mana, bond: false, pose: dragonPose },
  ];
  const enemy = { id: 'slime', hp: ticked ? 30 : hit ? 34 : 64, maxHp: 64,
    pose: flame && t >= when.impact && t < 1580 ? 'hit_0' :
      ward && (t >= 990 && t < 1250 || t >= 1530 && t < 1700) ? 'attack_0' : 'idle_0' };
  return {
    members,
    scene: { night: 1, room: '슬라임방', background: 'slime', formation: allPositions, enemyPosition: foePosition, enemy, chips: [] },
  };
}

function sourcePoint(field, p, w, h, imageX, imageY) {
  const scale = p.size / Math.max(w,h);
  return {
    x: field.clientWidth * p.x / 100 + (imageX - w/2) * scale,
    y: field.clientHeight * (1 - p.y / 100) - (h-imageY) * scale,
  };
}

function drawSheet(context, name, index, x, y, w, h, ax = .5, ay = .5, angle = 0, exposedLength = 0) {
  const img = loaded.get(name);
  if (!img?.naturalWidth) return;
  const [width, height] = textures[name];
  context.save();
  context.translate(Math.round(x),Math.round(y));
  context.rotate(angle);
  if (exposedLength > 0) {
    context.beginPath();
    context.rect(0,-h,exposedLength,h*2);
    context.clip();
  }
  context.drawImage(img,index*width*2,0,width*2,height*2,Math.round(-ax*w),Math.round(-ay*h),Math.round(w),Math.round(h));
  context.restore();
}

function drawEffects(front, back, field, t, basic) {
  const width = field.clientWidth, height = field.clientHeight;
  const [ctx, threadLayer] = [front,back].map(canvas => {
    if (canvas.width !== width || canvas.height !== height) {
      canvas.width = width;
      canvas.height = height;
    }
    const context = canvas.getContext('2d');
    context.imageSmoothingEnabled = false;
    context.clearRect(0,0,width,height);
    return context;
  });
  const still = motion.matches || fxControls.still.getAttribute('aria-pressed') === 'true';
  if (basic) { drawBasics(ctx,field,t,still); return; }
  const sequence = (start, duration, draw, repeat = false) => {
    if (t < start || t >= start + duration && !repeat) return;
    draw(still ? 3 : Math.min(5, Math.floor(((t-start) % duration) * 6 / duration)));
  };
  const foot = p => sourcePoint(field,p,100,100,50,100);
  const pin = sourcePoint(field,allPositions[2],354,284,311,100);
  const mouthPoint = pose => sourcePoint(field,allPositions[3],471,465,...dragonMouth[pose]);
  const mouth = mouthPoint('breath_2');
  const enemy = foot(foePosition);
  const target = { x: enemy.x-4, y: enemy.y-42 };
  if (enabled('tailor')) {
    for (const [i, p] of allPositions.slice(0,2).entries()) {
      const receiver = foot(p);
      const seam = { x: receiver.x, y: receiver.y - 25 };
      const dx = seam.x - pin.x, dy = seam.y - pin.y;
      const drawWard = frame => drawSheet(ctx,'tailor_ward',frame,receiver.x,receiver.y,
        wardSize.width,wardSize.height,.5,wardSize.anchorY);
      if (!still) sequence(when.weave,when.ward-when.weave,frame =>
        drawSheet(threadLayer,'tailor',frame,pin.x,pin.y,Math.hypot(dx,dy),16,0,.5,Math.atan2(dy,dx)));
      const last = i === 0 ? when.shieldBreak : skillLength + 1;
      if (t >= when.ward && t < last) {
        const progress = t - when.ward;
        const frame = still ? 4 : progress >= 570 ? 5 : Math.floor(progress * 6 / 570);
        drawWard(frame);
      }
      if (i === 0) {
        sequence(when.shieldHit,180,drawWard);
        sequence(when.shieldBreak,440,frame =>
          drawSheet(ctx,'tailor_break',frame,seam.x,seam.y,34,34));
      }
    }
  }
  if (enabled('dragon')) {
    sequence(when.inhale,when.breath-when.inhale,frame => {
      const inhale = mouthPoint(t < 850 ? 'attack_0' : 'attack_1');
      drawSheet(ctx,'dragon_inhale',frame,inhale.x,inhale.y,32,32);
    });
    const dx = target.x-mouth.x, dy = target.y-mouth.y;
    if (!still) sequence(when.breath,590,frame => {
      const span = Math.hypot(dx,dy)+10;
      const angle = Math.atan2(dy,dx);
      drawSheet(threadLayer,'dragon',frame,mouth.x,mouth.y,span,58,.02,31/64,angle);
      // Continue the same sheet over the extended arm, then let the long stream pass behind the formation.
      drawSheet(ctx,'dragon',frame,mouth.x,mouth.y,span,58,.02,31/64,angle,43);
    });
    sequence(when.impact,440,frame =>
      drawSheet(ctx,'dragon_hit',frame,target.x,target.y,77,74,37/80,.5));
    sequence(when.impact+120,420,frame =>
      drawSheet(ctx,'dragon_embers',frame,enemy.x,enemy.y,55,44,.5,.78),true);
  }
}

function show() {
  const { basic,time } = timeline(elapsed);
  const { scene,members } = basic ? basicState(time) : makeState(time);
  const state = JSON.stringify([basic,scene.enemy,members]);
  if (state !== lastState) {
    speed = speedFactor;
    renderBattle(scene,members);
    lastState = state;
  }
  for (const screen of screens) {
    const field = screen.querySelector('.sprite-field');
    if (!field.querySelector('.fx-actors')) {
      const actors = document.createElement('div');
      actors.className = 'fx-actors';
      actors.append(...field.querySelectorAll('.combatant'));
      field.append(actors);
    }
    const layers = ['front','back'].map(layer => {
      let canvas = field.querySelector('.fx-' + layer);
      if (!canvas) {
        canvas = document.createElement('canvas');
        canvas.className = 'fx-canvas fx-' + layer;
        canvas.setAttribute('aria-hidden','true');
        field.append(canvas);
      }
      return canvas;
    });
    drawEffects(...layers,field,time,basic);
  }
  fxControls.scrub.value = elapsed;
  fxControls.time.value = (elapsed/1000).toFixed(2) + '초';
  const recent = (basic ? basicEvents : hits).findLast(event => time >= event.time && enabled(event.kind));
  const label = (basic ? '평타' : '스킬') + ' · ' + (recent?.label ?? '준비');
  if (fxControls.feedback.textContent !== label) fxControls.feedback.textContent = label;
}

function setPlaying(active) {
  running = active;
  fxControls.play.textContent = running ? '일시정지' : '재생';
  fxControls.play.setAttribute('aria-pressed',running);
  lastTick = null;
  if (running) frameRequest = requestAnimationFrame(step);
  else cancelAnimationFrame(frameRequest);
}

function step(stamp) {
  if (lastTick !== null) elapsed = Math.min(duration(),elapsed + (stamp-lastTick)*speedFactor);
  lastTick = stamp;
  show();
  if (elapsed < duration()) frameRequest = requestAnimationFrame(step);
  else setPlaying(false);
}

fxControls.play.addEventListener('click',() => {
  if (elapsed >= duration()) elapsed = 0;
  setPlaying(!running);
  show();
});
fxControls.restart.addEventListener('click',() => {
  elapsed = 0;
  show();
  if (!running) setPlaying(true);
});
for (const select of [fxControls.scenario,fxControls.action]) {
  select.addEventListener('change',() => {
    setPlaying(false);
    elapsed = 0;
    lastState = '';
    fxControls.scrub.max = duration();
    show();
  });
}
fxControls.speed.addEventListener('click',() => {
  speedFactor = speedFactor === 2 ? 1 : 2;
  fxControls.speed.textContent = speedFactor + '배속';
  fxControls.speed.setAttribute('aria-pressed',speedFactor === 2);
  lastState = '';
  show();
});
fxControls.still.addEventListener('click',() => {
  const enabled = fxControls.still.getAttribute('aria-pressed') !== 'true';
  fxControls.still.setAttribute('aria-pressed',enabled);
  screens.forEach(screen => screen.classList.toggle('still',enabled));
  show();
});
fxControls.scrub.addEventListener('input',() => {
  setPlaying(false);
  elapsed = Number(fxControls.scrub.value);
  show();
});
motion.addEventListener('change',show);
window.addEventListener('resize',show);
const requestedAction = new URLSearchParams(location.search).get('action');
if (['basic','skill','compare'].includes(requestedAction)) fxControls.action.value = requestedAction;
fxControls.scrub.max = duration();

for (const name of Object.keys(textures)) {
  const image = new Image();
  image.addEventListener('load',show);
  image.src = name in basicTextures ? art + 'production/fx/basic-attacks/fx_' + name + '@2x.png' : source + name + '@2x.png';
  loaded.set(name,image);
}
for (const group of [
  ['characters','dragon','attack_0','attack_1','breath_2','attack_3'],
  ['characters','tailor','attack_0','attack_1','ward_2','attack_2','attack_3','walk_0','walk_1'],
  ['characters','innkeeper','hit_0'], ['monsters','slime','attack_0','hit_0'],
]) {
  const [kind,id,...poses] = group;
  for (const pose of poses) {
    const image = new Image();
    image.src = art + kind + '/' + id + '/cuts/' + pose + '.png';
  }
}
show();
