(() => {
  const { cells, defenders, wave, destination } = FIRST_NIGHT;
  const { width, height, path } = INN_BOARD_V1;
  const byId = id => document.getElementById(id);
  const scene = byId('scene').getContext('2d');
  const slots = byId('slots');
  const cards = document.querySelectorAll('[data-unit]');
  const buttons = new Map();
  let placement = {};
  let selected = 'dragon';
  let previewCell = null;
  let battle = null;
  let phase = 'title';
  let paused = false;
  let previousTime = null;
  let accumulator = 0;
  let lastStats = '';
  let lesson = null;
  let harmfulExample = false;
  let reviewedCombo = false;
  let ambientRequest = null;
  let motionTime = 0;
  let prepOpenedAt = 0;
  let settle = .48;
  const settings = {
    reduce: matchMedia('(prefers-reduced-motion: reduce)').matches,
    guide: true, learned: false
  };
  for (const key of Object.keys(settings)) {
    try {
      const saved = localStorage.getItem('picky-first-night-' + key);
      if (saved !== null) settings[key] = saved === 'true';
    } catch {}
  }
  byId('reduce-motion').checked = settings.reduce;
  byId('title-screen').dataset.still = String(settings.reduce);
  byId('path-guide').checked = settings.guide;

  function saveSetting(key, value) {
    settings[key] = value;
    try { localStorage.setItem('picky-first-night-' + key, String(value)); } catch {}
  }

  function loadImage(source) {
    const image = new Image();
    image.addEventListener('load', () => {
      if (phase !== 'title') draw();
    });
    image.src = source;
    return image;
  }

  const background = loadImage('../assets/production/environment/inn-floor-clean-v1.png');
  const frames = Object.fromEntries(['rabbit','giant','dragon'].map(type => [type, {
    image: loadImage(GUEST_ROSTER.sheetPath(type)), poses: GUEST_FRAMES[type]
  }]));
  const sprites = {
    dragon: { color: '#ffbc74', width: 94 },
    giant: { color: '#abd9e6', width: 65 },
    slime: { image: loadImage('../assets/production/battle/monsters/slime/slime_idle_01.png'),
      crop: [141,194,232,272], width: 44, height: 48, color: '#a3c36b' },
    rug: { image: loadImage('../assets/production/environment/rug-v1.png'), crop: [206,170,1109,665] },
    lantern: { image: loadImage('../assets/production/environment/furniture-lantern.png'),
      crop: [372,244,280,572], width: 41, height: 84, color: '#f0b969' },
    table: { image: loadImage('../assets/production/environment/inn-table.png'),
      crop: [445, 241, 628, 548], width: 122, height: 101, color: '#876042' },
    luggage: { image: loadImage('../assets/production/environment/inn-luggage.png'),
      crop: [377, 197, 761, 666], width: 92, height: 78, color: '#876042' },
    rabbit: { color:'#dfd49e', width: 69 }
  };

  function circle(x, y, radius, fill, stroke, lineWidth = 2) {
    scene.beginPath();
    scene.arc(x, y, radius, 0, 2 * Math.PI);
    if (fill) { scene.fillStyle = fill; scene.fill(); }
    if (stroke) { scene.strokeStyle = stroke; scene.lineWidth = lineWidth; scene.stroke(); }
  }

  function line(points, color, thickness) {
    scene.beginPath();
    scene.moveTo(...points[0]);
    for (const point of points.slice(1)) scene.lineTo(...point);
    scene.strokeStyle = color;
    scene.lineWidth = thickness;
    scene.lineJoin = 'round';
    scene.lineCap = 'round';
    scene.stroke();
  }

  function sign(x, y, label) {
    scene.font = 'bold 19px system-ui';
    scene.textAlign = 'center';
    const span = scene.measureText(label).width + 22;
    scene.fillStyle = '#24302f';
    scene.fillRect(x - span / 2, y - 20, span, 27);
    scene.fillStyle = '#c7ead3';
    scene.fillText(label, x, y);
  }

  function drawRug(x, y, width, height, opacity) {
    const { image, crop } = sprites.rug;
    if (!image.complete || !image.naturalWidth) return;
    scene.save();
    scene.globalAlpha = opacity;
    scene.drawImage(image, ...crop, x - width / 2, y - height / 2, width, height);
    scene.restore();
  }

  function lanternLight(x, y) {
    const active = (battle?.durability ?? wave.durability) > 0;
    if (!active) return;
    const radius = phase === 'prep' ? 56 : 76;
    const light = scene.createRadialGradient(x, y - 53, 2, x, y - 53, radius);
    light.addColorStop(0, '#ffd68d99');
    light.addColorStop(.45, '#ffbe6861');
    light.addColorStop(1, '#ffab4e00');
    scene.fillStyle = light;
    scene.fillRect(x - radius, y - 53 - radius, radius * 2, radius * 2);
  }

  function paintBoard(units) {
    scene.fillStyle = '#362832';
    scene.fillRect(0, 0, width, height);
    if (background.complete && background.naturalWidth) scene.drawImage(background, 0, 0, width, height);

    if (phase !== 'prep') {
      scene.fillStyle = 'rgba(23,28,61,.29)';
      scene.fillRect(0, 0, width, height);
    }

    drawRug(313, 480, 143, 75, .82);
    drawRug(579, 341, 106, 54, .48);
    for (const { x, y } of cells.values()) drawRug(x, y + 1, 75, 40, .75);
    scene.save();
    scene.setLineDash([10, 12]);
    if (settings.guide) line(path, phase === 'prep' ? '#e2dcc284' : '#e2dcc24a', 3);
    scene.restore();
    if (phase === 'prep' && settings.guide && lesson !== 'combo') {
      path.slice(1).forEach(([x, y], i) => {
        const [sx, sy] = path[i];
        if (Math.hypot(x-sx, y-sy) < 65) return;
        const angle = Math.atan2(y-sy, x-sx);
        const mx = (x + sx) / 2;
        const my = (y + sy) / 2;
        for (const offset of [-.62,.62]) {
          line([[mx,my],[mx - 13 * Math.cos(angle + offset),my - 13 * Math.sin(angle + offset)]], '#eddfb4a6', 3);
        }
      });
      sign(path[0][0], path[0][1] + 38, '입구');
      const unit = previewCell && !Object.values(placement).includes(previewCell)
        ? cells.get(previewCell) : units.find(item => item.type === selected);
      if (unit) circle(unit.x, unit.y, defenders[unit.type].range, selected === 'giant' ? '#99d9f325' : '#ffcd7f12', selected === 'giant' ? '#aae2f3b8' : '#ffda9c80', 2);
    }
    lanternLight(destination.x, destination.y);
  }

  function sprite(type, x, y, lift = 0, flash = 0, squash = 1, facing = 1, tilt = 0, reach = 0) {
    const art = sprites[type];
    scene.fillStyle = '#2017247c';
    scene.beginPath();
    scene.ellipse(x, y, art.width * .39, 7, 0, 0, Math.PI * 2);
    scene.fill();

    if (!art.image?.complete || !art.image.naturalWidth) {
      circle(x, y - 15, 15, art.color, '#29232b');
      return;
    }
    scene.save();
    if (flash > 0) scene.filter = 'brightness(1.45)';
    if (type === 'lantern' && battle?.durability === 0) scene.filter = 'brightness(.45) saturate(.55)';
    const artX = x + reach*facing;
    const drawWidth = art.width * (2 - squash);
    const drawHeight = art.height * squash;
    INN_ART.cutout(scene,art,artX,y,drawWidth,drawHeight,{ flip:facing < 0, angle:tilt, lift });
    scene.restore();
  }

  function comboUnits() {
    return [['dragon','C3'],['giant',harmfulExample ? 'A1' : 'D3']]
      .map(([type,cell]) => ({ type, ...cells.get(cell) }));
  }

  function drawLinks(units) {
    for (const unit of units) {
      const isGiant = unit.type === 'giant';
      circle(unit.x,unit.y,defenders[unit.type].range,
        isGiant ? '#a4e8ff24' : '#f9b45a23',isGiant ? '#b4e8fb' : '#ffcc90',3);
      sign(unit.x,unit.y+36,isGiant ? '서리 범위' : '불숨결 범위');
    }
  }

  function drawUnit(item, t) {
    const { type, x, y } = item;
    if (type === 'lantern') {
      sprite(type,x,y);
      if (phase === 'prep' && lesson !== 'combo') sign(x+5,y-98,'여관 등불');
      if ((battle?.durability ?? wave.durability) > 0) {
        scene.save();
        INN_ART.spark(scene,x+3+Math.sin(t*4)*2,y-47,4,'#ffeabb',.63+Math.sin(t*8)*.23);
        scene.restore();
      }
      return;
    }
    const cast = item.target ? item.cast / defenders[type].windup : 0;
    scene.save();
    if (item.ghost) scene.globalAlpha = .5;
    if (type === 'rabbit') {
      if (!GUEST_PIXEL_STYLE.draw(scene,frames.rabbit,'rabbit',item.walkPose,x,y)) sprite(type,x,y);
    } else if (type === 'dragon') {
      const pose = cast > 0 ? 1 : item.recoil > .1 ? 2 : item.recoil > 0 ? 3 : 0;
      if (!GUEST_PIXEL_STYLE.draw(scene,frames.dragon,'dragon',pose,x,y,2,item.facing<0)) {
        sprite(type,x,y,0,0,1,item.facing ?? 1);
      }
      if (cast > 0 && !settings.reduce) {
        INN_ART.spark(scene,x+(item.facing ?? 1)*29,y-38,5+6*(1-cast),'#ffcb89',.8);
      }
    } else {
      if (type === 'giant') {
        const casting=phase==='night' && battle.enemies.some(enemy=>enemy.slowed);
        const pose=casting && !settings.reduce ? [0,1,2,3][Math.floor(t*5)%4] : 0;
        if (!GUEST_PIXEL_STYLE.draw(scene,frames.giant,'giant',pose,x,y)) sprite(type,x,y);
      } else sprite(type,x,y);
      if (type === 'giant' && phase === 'night') {
        for (let i=0;i<5;i++) {
          const angle=i*1.257+(settings.reduce ? 0 : t*.42);
          INN_ART.spark(scene,x+Math.cos(angle)*29,y+Math.sin(angle)*10,3,'#c9f1ff',.52);
        }
      }
    }
    scene.restore();
  }

  function draw() {
    const units = lesson === 'combo' && phase === 'prep' ? comboUnits() :
      battle?.units ?? Object.entries(placement).map(([type, cell]) => ({ type, ...cells.get(cell) }));
    const t = settings.reduce ? 0 : (battle?.elapsed ?? motionTime);
    paintBoard(units);
    if (lesson === 'combo' && phase === 'prep') drawLinks(units);

    const enemies = battle?.enemies ?? [];
    const decor = [
      { type: 'table', x: 313, y: 480 }, { type: 'luggage', x: 579, y: 341 },
      { type: 'lantern', ...destination }
    ];
    if (phase === 'prep' && lesson !== 'combo') {
      const elapsed = Math.max(0,motionTime-prepOpenedAt);
      const walk = settings.reduce ? 1 : Math.min(1,elapsed/2.9);
      decor.push({ type:'rabbit', x:374-walk*12, y:598-walk*88,
        walkPose:walk<1 ? Math.floor(elapsed*7.5)%4 : 1 });
    }
    const layer = [...decor, ...units, ...enemies.map(slime => ({ type: 'slime', ...slime }))];
    if (phase === 'prep' && lesson !== 'combo' && previewCell && !Object.values(placement).includes(previewCell)) {
      layer.push({ type: selected, ghost: true, ...cells.get(previewCell) });
    }
    layer.sort((a,b) => a.y - b.y);
    for (const item of layer) {
      if (item.type !== 'slime') { drawUnit(item,t); continue; }
      const hop = settings.reduce ? 0 : Math.sin(t*11 + item.id);
      const lift = item.warning === null ? Math.max(0,hop) * 13 : 0;
      const squash = settings.reduce ? 1 : item.warning === null ? 1 + hop*.16
        : .73 + .27 * Math.max(0,item.warning)/wave.windup;
      sprite('slime',item.x,item.y,lift,settings.reduce ? 0 : item.flash,squash);
      if (hop < -.68 && item.warning === null) {
        scene.save();
        INN_ART.spark(scene,item.x-14,item.y+2,4,'#75a85f',(-hop-.68)*1.8);
        scene.restore();
      }
      if (item.slowed) {
        scene.save();
        circle(item.x,item.y+2,13,null,'#a4e8ff91',2);
        INN_ART.spark(scene,item.x+13,item.y-9,4,'#b7ecfc',.85);
        scene.restore();
      }
      scene.fillStyle = '#221c2b';
      scene.fillRect(item.x - 15, item.y - 46, 30, 5);
      scene.fillStyle = '#b8ed8f';
      scene.fillRect(item.x - 15, item.y - 46, 30 * item.hp / wave.hp, 5);
      if (item.warning !== null) {
        circle(item.x, item.y - 58, 10, '#eda85e', '#fff2ba');
        scene.textAlign = 'center';
        scene.font = 'bold 15px system-ui';
        scene.fillStyle = '#35232a';
        scene.fillText('!', item.x, item.y - 52);
      }
    }

    for (const shot of battle?.shots ?? []) {
      const origin=GUEST_PIXEL_STYLE.point(frames.dragon,'dragon',2,shot.unit.x,shot.unit.y,2,shot.unit.facing<0);
      INN_ART.particles(scene,{ ...shot.flight, from:origin ?? shot.flight.from },settings.reduce);
    }
    for (const effect of battle?.effects ?? []) INN_ART.particles(scene,effect,settings.reduce);
  }

  function updateStats() {
    const durability = battle?.durability ?? wave.durability;
    const stats = [durability, battle?.spawned, battle?.killed, battle?.leaked].join('/');
    if (lastStats === stats) return;
    lastStats = stats;
    byId('durability').textContent = durability + ' / ' + wave.durability;
    byId('pips').replaceChildren(...Array.from({ length: wave.durability }, (_, i) => {
      const pip = document.createElement('span');
      pip.className = i < durability ? 'pip' : 'pip empty';
      return pip;
    }));
    if (!battle) return;
    byId('spawned').textContent = battle.spawned + ' / ' + wave.count;
    byId('killed').textContent = battle.killed;
    byId('leaked').textContent = battle.leaked;
  }

  function setPhase(next) {
    phase = next;
    if (next === 'prep') startAmbient();
    else stopAmbient();
    previewCell = null;
    for (const section of ['prep','night','result']) byId(section).hidden = section !== next;
    slots.hidden = next !== 'prep' || lesson === 'combo';
    byId('back-title').hidden = next === 'night';
  }

  function updatePlacement(message) {
    const count = Object.keys(placement).length;
    byId('placement-help').textContent = message ?? (count === 2
      ? '준비 완료. 손님이나 가구를 눌러 다른 러그로 옮겨보세요.'
      : defenders[selected].name + ' · 놓을 러그를 선택하세요.');
    byId('start').disabled = count !== 2 || lesson !== null;
    byId('clear').disabled = count === 0;
    for (const card of cards) {
      const type = card.dataset.unit;
      const label = defenders[type].name + (placement[type] ? ' · ' + placement[type] : '');
      card.querySelector('.card-name').textContent = label;
      card.setAttribute('aria-pressed', String(type === selected));
    }
    for (const [cell, button] of buttons) {
      const type = Object.keys(placement).find(key => placement[key] === cell);
      button.classList.toggle('occupied', Boolean(type));
      button.classList.toggle('selected', type === selected);
      button.setAttribute('aria-label', cell + (type ? ' · ' + defenders[type].name : ' 빈자리'));
      button.textContent = cell;
    }
    updateLesson();
    draw();
  }

  function place(cell) {
    if (phase !== 'prep' || lesson === 'combo') return;
    const occupant = Object.keys(placement).find(type => placement[type] === cell);
    if (lesson && occupant && occupant !== lesson) return;
    if (occupant && occupant !== selected) {
      selected = occupant;
      updatePlacement(defenders[occupant].name + ' 선택됨. 다른 러그를 누르면 이동합니다.');
      return;
    }
    placement[selected] = cell;
    const unplaced = Object.keys(defenders).find(type => !placement[type]);
    if (unplaced) selected = unplaced;
    if (lesson === 'dragon') lesson = 'giant';
    else if (lesson === 'giant' && placement.giant) lesson = 'combo';
    updatePlacement();
    if (lesson === 'combo') byId('lesson-switch').focus();
  }

  for (const [cell, { x, y }] of cells) {
    const button = document.createElement('button');
    button.type = 'button';
    button.className = 'slot';
    button.style.left = x / width * 100 + '%';
    button.style.top = y / height * 100 + '%';
    button.addEventListener('pointerenter', event => {
      if (event.pointerType === 'touch') return;
      previewCell = cell;
      draw();
    });
    button.addEventListener('pointerleave', () => {
      previewCell = null;
      draw();
    });
    button.addEventListener('click', () => place(cell));
    buttons.set(cell, button);
    slots.append(button);
  }
  for (const card of cards) card.addEventListener('click', () => {
    if (lesson === 'combo') return;
    selected = card.dataset.unit;
    updatePlacement();
  });

  function updateLesson() {
    const active = Boolean(lesson);
    const combo = lesson === 'combo';
    byId('lesson').hidden = !active;
    byId('night-story').hidden = active;
    byId('placement-help').hidden = active;
    slots.hidden = phase !== 'prep' || combo;
    for (const card of cards) {
      card.hidden = combo;
      card.disabled = active && card.dataset.unit !== lesson;
    }
    byId('clear').hidden = active;
    byId('start').hidden = active;
    if (!active) return;

    byId('lesson-switch').hidden = !combo;
    byId('lesson-next').hidden = !combo;
    const steps = {
      dragon: ['1 / 3   손님 배치', '잠꾸러기 용을 빈 러그에 놓으세요. 불숨결은 통로에 모인 적을 함께 태웁니다.'],
      giant: ['2 / 3   서리 거인 배치', '거인을 다른 러그에 놓으세요. 푸른 범위에 들어온 적은 이동 속도가 느려집니다.'],
      combo: ['3 / 3   손님 조합', harmfulExample
        ? '거인을 안쪽으로 옮겼어요. 서리가 통로에 닿지 않으니 용의 공격 범위를 적이 더 빨리 지나갑니다.'
        : '통로에 서리와 불숨결 범위가 겹치면 느려진 적을 용이 여러 번 공격할 수 있습니다.']
    };
    const [title,text] = steps[lesson];
    byId('lesson-title').textContent = title;
    byId('lesson-text').textContent = text;
    byId('lesson-switch').textContent = harmfulExample ? '통로 배치 보기' : '안쪽 배치 보기';
    byId('lesson-next').textContent = '첫날 준비';
    byId('lesson-next').disabled = !reviewedCombo;
  }

  function begin(withLesson) {
    battle = null;
    placement = {};
    selected = 'dragon';
    lesson = withLesson ? 'dragon' : null;
    harmfulExample = false;
    reviewedCombo = false;
    prepOpenedAt = performance.now()/1000;
    motionTime = prepOpenedAt;
    byId('title-screen').hidden = true;
    byId('game-screen').hidden = false;
    setPhase('prep');
    updateStats();
    updatePlacement();
    cards[0].focus();
  }

  byId('begin-game').addEventListener('click', () => begin(!settings.learned));
  byId('begin-lesson').addEventListener('click', () => begin(true));
  byId('back-title').addEventListener('click', () => {
    phase = 'title';
    stopAmbient();
    byId('game-screen').hidden = true;
    byId('title-screen').hidden = false;
    byId('begin-game').focus();
    byId('title-screen').dataset.still = String(settings.reduce);
  });
  byId('lesson-switch').addEventListener('click', () => {
    harmfulExample = !harmfulExample;
    reviewedCombo = true;
    updatePlacement();
  });
  byId('lesson-next').addEventListener('click', () => {
    if (lesson !== 'combo' || !reviewedCombo) return;
    lesson = null;
    saveSetting('learned',true);
    updatePlacement('배치를 확인한 뒤 밤을 시작하세요.');
    byId('start').focus();
  });
  byId('reduce-motion').addEventListener('change', event => {
    saveSetting('reduce',event.target.checked);
    byId('title-screen').dataset.still = String(settings.reduce);
  });
  byId('path-guide').addEventListener('change', event => saveSetting('guide',event.target.checked));

  function setPaused(value) {
    paused = value;
    previousTime = null;
    accumulator = 0;
    byId('pause').textContent = paused ? '계속하기' : '일시정지';
    byId('pause').setAttribute('aria-pressed', String(paused));
  }

  byId('clear').addEventListener('click', () => {
    placement = {};
    selected = 'dragon';
    updatePlacement();
    cards[0].focus();
  });
  byId('start').addEventListener('click', () => {
    if (phase !== 'prep' || lesson || Object.keys(placement).length !== 2) return;
    battle = FIRST_NIGHT.create(placement);
    settle = .48;
    setPhase('night');
    setPaused(false);
    updateStats();
    draw();
    byId('pause').focus();
    requestAnimationFrame(frame);
  });
  byId('pause').addEventListener('click', () => setPaused(!paused));
  document.addEventListener('visibilitychange', () => {
    if (document.hidden && phase === 'night') setPaused(true);
  });
  byId('retry').addEventListener('click', () => {
    battle = null;
    setPhase('prep');
    updateStats();
    updatePlacement('같은 배치에서 시작합니다. 자리를 바꿔 결과를 비교해 보세요.');
    cards[0].focus();
  });

  function finish() {
    const victory = battle.state === 'won';
    byId('result-title').textContent = victory ? '방어 성공' : '방어 실패';
    byId('result-tip').textContent = !victory
      ? '등불이 꺼졌어요. 용이나 거인을 통로 가까운 러그로 옮겨보세요.'
      : battle.leaked
        ? '등불이 아침까지 버텼어요. 일부 슬라임은 등불 받침대까지 닿았어요.'
        : '등불을 지켰어요. 해가 뜨자 슬라임은 숲으로 돌아갑니다.';
    byId('end-durability').textContent = battle.durability + ' / ' + wave.durability;
    byId('end-killed').textContent = battle.killed + ' / ' + wave.count;
    byId('end-leaked').textContent = battle.leaked + '회';
    byId('end-slowed').textContent = battle.slowed + '마리';
    setPhase('result');
    byId('result-title').focus();
    draw();
  }

  function frame(now) {
    if (phase !== 'night') return;
    if (!paused) {
      if (previousTime !== null) accumulator += Math.min(.1, (now - previousTime) / 1000);
      previousTime = now;
      const stepTime = 1 / 60;
      while (accumulator >= stepTime) {
        if (battle.state === 'running') FIRST_NIGHT.step(battle, stepTime);
        else {
          settle -= stepTime;
          battle.shots = [];
          for (const effect of battle.effects) effect.remaining = Math.max(0,effect.remaining-stepTime);
        }
        accumulator -= stepTime;
      }
      updateStats();
      draw();
      if (battle.state !== 'running' && settle <= 0) { finish(); return; }
    }
    requestAnimationFrame(frame);
  }

  function startAmbient() {
    if (ambientRequest === null) ambientRequest = requestAnimationFrame(ambientFrame);
  }

  function stopAmbient() {
    if (ambientRequest === null) return;
    cancelAnimationFrame(ambientRequest);
    ambientRequest = null;
  }

  function ambientFrame(now) {
    ambientRequest = null;
    if (phase !== 'prep') return;
    if (now / 1000 - motionTime > .05) {
      motionTime = now / 1000;
      draw();
    }
    startAmbient();
  }
})();
