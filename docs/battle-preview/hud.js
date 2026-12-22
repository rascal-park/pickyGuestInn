const art = '../../assets/';
const hudArt = art + 'production/ui/battle-hud/hud_';
const screens = [...document.querySelectorAll('.screen')];
const controls = Object.fromEntries(['scenario', 'mana', 'speed', 'monochrome', 'large', 'still', 'feedback'].map(id => [id, document.getElementById(id)]));
const statusNames = { burn: '불', mark: '표식', focus: '집중', stun: '기절', seal: '봉인', evade: '회피', taunt: '도발', ward: '방벽', mana: '마나', bond: '인연' };
const keeper = { id: 'innkeeper', name: '루미에', hp: 86, maxHp: 120, mana: 24, maxMana: 54, shield: 28, statuses: ['taunt'], note: '앞열 · 열쇠' };
const tailor = { id: 'tailor', name: '재단사', hp: 65, maxHp: 88, mana: 40, maxMana: 60, shield: 0, statuses: ['focus'], wish: '2/3' };
const dragon = { id: 'dragon', name: '용', hp: 82, maxHp: 96, mana: 57, maxMana: 72, shield: 0, statuses: [], bond: true };
const hunter = { id: 'hunter', name: '사냥꾼', hp: 23, maxHp: 82, mana: 22, maxMana: 60, shield: 0, statuses: ['seal'], wish: '1/3' };
const dawnBoss = { id: 'dawn_guardian', name: '새벽 문 수호자', hp: 264, maxHp: 480, shield: 0, phases: 3, phase: 2, thresholds: [0.33, 0.66] };

const scenes = {
  dawn: { night: 12, room: '새벽 문', background: 'dawn', boss: dawnBoss, party: [keeper, hunter, tailor, dragon], chips: ['방벽 2/3', '불씨 2/3'] },
  ward: {
    night: 4, room: '슬라임방', background: 'slime',
    boss: { id: 'slime_king', name: '슬라임킹', hp: 268, maxHp: 400, shield: 32, phases: 2, phase: 1, thresholds: [0.5] },
    party: [keeper, { ...hunter, statuses: ['evade'] }, { ...tailor, shield: 16 }, dragon], chips: ['방벽 2/3']
  },
  broken: {
    night: 12, room: '새벽 문', background: 'dawn',
    boss: { ...dawnBoss, hp: 143, phase: 3, rage: '새벽 재촉' },
    party: [{ ...keeper, hp: 21, shield: 0, statuses: ['stun'], broken: true }, { ...hunter, hp: 0, mana: 0, statuses: [] }, tailor, dragon],
    chips: ['불씨 2/3']
  },
  first: { night: 1, room: '슬라임방', background: 'slime', party: [{ ...keeper, hp: 108, shield: 0, statuses: [] }, { ...hunter, hp: 74, statuses: ['mark'] }, dragon], chips: [] },
};
const formation = [
  { x: 39, y: 12, size: 104, depth: 3 },
  { x: 28, y: 1, size: 97, depth: 4 },
  { x: 24, y: 35, size: 100, depth: 1 },
  { x: 10, y: 20, size: 105, depth: 2 },
];
const skins = {
  'party-frame': 'party_frame', 'boss-frame': 'boss_frame', 'hp-track': 'hp_track', 'mana-track': 'mana_track',
  'ward-track': 'ward_track', 'boss-track': 'boss_track', 'hp-fill': 'hp_fill', 'hp-low-fill': 'hp_low_fill',
  'mana-fill': 'mana_fill', 'mana-ready-fill': 'mana_ready_fill', 'boss-fill': 'boss_fill', 'ward-fill': 'ward_fill'
};
let manaFull = false;
let speed = 1;

function ratio(value, maximum) {
  return maximum > 0 ? Math.min(1, Math.max(0, value / maximum)) : 0;
}

function icon(id, decorative = false) {
  return '<img class="icon" src="' + hudArt + id + '.png" alt="' + (decorative ? '' : statusNames[id]) + '">';
}

function statusRow(ids) {
  return ids.length ? '<ul class="statuses" aria-label="상태">' + ids.map(id => '<li>' + icon(id) + '</li>').join('') + '</ul>' : '';
}

function track(type, value, maximum, label, extras = '', marks = []) {
  const portion = ratio(value, maximum);
  const modifiers = [type, extras, type === 'hp' && portion > 0 && portion <= .30 ? 'low' : ''].filter(Boolean).join(' ');
  const properties = label ? ' role="meter" aria-label="' + label + '" aria-valuemin="0" aria-valuemax="' + maximum +
    '" aria-valuenow="' + Math.min(maximum, value) + '"' : ' aria-hidden="true"';
  return '<div class="track ' + modifiers + '"' + properties + ' style="--fraction:' + (100 * portion) + '%">' +
    '<div class="fill"></div>' + marks.map(x => '<i class="tick" aria-hidden="true" style="left:' + (100 * x) + '%"></i>').join('') + '</div>';
}

function vitals(unit, flash) {
  const ready = unit.hp > 0 && unit.maxMana > 0 && unit.mana >= unit.maxMana;
  const row = (kind, title, value, meter, modifier = '') =>
    '<div class="vital-row ' + kind + ' ' + modifier + '"><span class="vital-label">' + title +
    '</span>' + meter + '<span class="vital-value">' + value + '</span></div>';
  return '<div class="slot-vitals">' +
    row('hp-row', '체력', unit.hp + '/' + unit.maxHp, track('hp',unit.hp,unit.maxHp,'')) +
    row('mana-row', '마나', ready ? '<strong>완충</strong>' : unit.maxMana ? unit.mana + '/' + unit.maxMana : '—',
      track('mana',unit.mana,unit.maxMana,'',ready ? ('ready' + (flash ? ' flash' : '')) : '')) +
    row('ward-row', '방벽', unit.shield ? icon('ward',true) + unit.shield : '—',
      track('ward',unit.shield,Math.max(1,unit.maxHp * .4),''), unit.shield ? 'active' : 'inactive') +
    '</div>';
}

function sprite(unit, position, enemy = false, boss = false) {
  const img = art + (enemy ? 'monsters/' : 'characters/') + unit.id + '/cuts/' + (unit.pose || (!enemy && !unit.hp ? 'down_0' : 'idle_0')) + '.png';
  const overhead = enemy && !boss && unit.hp > 0 ? '<div class="overhead">' + track('enemy-hp',unit.hp,unit.maxHp,'') + '</div>' : '';
  return '<div class="combatant' + (enemy ? ' enemy' : '') + (unit.hp ? '' : ' down') + '" aria-hidden="true" style="--x:' + position.x +
    '%;--y:' + position.y + '%;--sprite:' + position.size + 'px;--depth:' + position.depth + '">' +
    '<img class="sprite" src="' + img + '" alt="">' + overhead + '</div>';
}

function bossBar(boss) {
  if (!boss) return '<div></div>';
  const phase = '페이즈 ' + boss.phase + '/' + boss.phases;
  return '<section class="boss" aria-label="' + boss.name + ', ' + phase + '">' +
    '<div class="boss-top"><strong>' + boss.name + '</strong><span class="boss-numbers">' + boss.hp + ' / ' + boss.maxHp +
    (boss.shield ? ' <span class="boss-ward-value" aria-label="방벽 ' + boss.shield + '"> ◈ ' + boss.shield + '</span>' : '') + '</span></div>' +
    track('boss-hp',boss.hp,boss.maxHp,'보스 체력','',boss.thresholds) +
    (boss.shield ? track('ward',boss.shield,Math.max(1,boss.maxHp * .4),'') : '') +
    '<span class="phase' + (boss.rage ? ' rage' : '') + '">' + phase + (boss.rage ? ' · ' + boss.rage : '') + '</span></section>';
}

function member(unit, flash = false) {
  if (!unit) return '<li class="slot empty"><div class="slot-title"><span class="avatar" aria-hidden="true"></span><strong>빈자리</strong></div></li>';
  const ready = unit.hp > 0 && unit.maxMana > 0 && unit.mana >= unit.maxMana;
  const notes = [
    !unit.hp ? '전투 불능' : unit.broken ? '방벽 파괴' : '',
    unit.bond ? '인연 열림' : unit.wish ? '소원 ' + unit.wish : unit.note || '',
  ];
  const accessibleLabel = [unit.name, '체력 ' + unit.hp + ' / ' + unit.maxHp, unit.maxMana ? '마나 ' + unit.mana + ' / ' + unit.maxMana : '',
    unit.shield ? '방벽 ' + unit.shield : '', ...notes, ready ? '마나 완충' : '', ...unit.statuses.map(id => statusNames[id])].filter(Boolean).join(', ');
  return '<li class="slot' + (unit.hp ? '' : ' down') + '"><span class="sr-only">' + accessibleLabel + '</span>' +
    '<div aria-hidden="true"><div class="slot-title"><img class="avatar" alt="" src="' + art + 'characters/' + unit.id + '/cuts/idle_0.png">' +
    '<strong>' + unit.name + '</strong>' + statusRow(unit.statuses.slice(0,2)) + '</div>' + vitals(unit,flash) +
    '<div class="slot-note' + (notes[0] ? ' urgent' : unit.bond ? ' bond' : '') + '">' +
    (unit.bond && !notes[0] ? icon('bond',true) : '') + (notes[0] || notes[1]) + '</div></div></li>';
}

function render(flash = false) {
  const scene = scenes[controls.scenario.value];
  const party = scene.party.map(unit => unit.id === 'dragon' && manaFull ? { ...unit, mana: unit.maxMana } : unit);
  renderBattle(scene, party, flash);
}

function renderBattle(scene, party, flash = false) {
  const enemy = scene.boss || scene.enemy || { id: 'slime', name: '이끼 슬라임', hp: 24, maxHp: 42, statuses: ['burn'], shield: 0 };
  screens.forEach(screen => {
    screen.style.setProperty('--field', "url('" + art + 'backgrounds/battle_' + scene.background + ".png')");
    screen.innerHTML = '<header class="hud-top"><div class="night"><strong>' + scene.night + ' / 12번째 밤</strong><small>' + scene.room + '</small></div>' +
      bossBar(scene.boss) + '<span class="speed" aria-label="' + speed + '배속">×' + speed + '</span></header>' +
      '<div class="sprite-field">' + party.map((unit,i) => sprite(unit,(scene.formation || formation)[i])).join('') +
      sprite(enemy,scene.enemyPosition || { x: 77, y: 1, size: scene.boss ? 189 : 102, depth: 0 },true,Boolean(scene.boss)) + '</div>' +
      '<div class="party-hud"><div class="synergy" aria-label="활성 시너지">' + scene.chips.map(chip => '<span class="chip">' + chip + '</span>').join('') +
      '</div><ol class="party" aria-label="손님 4칸">' + Array.from({ length:4 }, (_,i) => member(party[i], flash && party[i]?.id === 'dragon')).join('') + '</ol></div>';
  });
}

screens.forEach(screen => Object.entries(skins).forEach(([key, value]) => screen.style.setProperty('--' + key, "url('" + hudArt + value + ".png')")));
if (!document.body.matches('[data-fx-preview], [data-synergy-preview]')) {
  document.getElementById('legend').innerHTML = Object.entries(statusNames).slice(0,7).map(([id,name]) => '<li>' + icon(id,true) + name + '</li>').join('');
  controls.scenario.addEventListener('change', () => { manaFull = false; render(); });
  controls.mana.addEventListener('click', () => { manaFull = true; render(true); controls.feedback.textContent = '용의 마나가 가득 찼습니다.'; });
  controls.speed.addEventListener('click', () => {
    speed = speed === 1 ? 2 : 1;
    controls.speed.setAttribute('aria-pressed',speed === 2);
    render();
  });
  Object.entries({ monochrome: 'mono', large: 'large', still: 'still' }).forEach(([id, className]) => {
    controls[id].addEventListener('click', () => {
      const enabled = controls[id].getAttribute('aria-pressed') === 'false';
      controls[id].setAttribute('aria-pressed',enabled);
      screens.forEach(screen => screen.classList.toggle(className,enabled));
    });
  });
  render();
}

const fit = new ResizeObserver(entries => {
  for (const { target, contentRect } of entries) {
    const screen = target.firstElementChild;
    const zoom = Math.min(1, contentRect.width / screen.offsetWidth);
    screen.style.setProperty('--zoom',zoom);
    target.style.height = screen.offsetHeight * zoom + 'px';
  }
});
screens.forEach(screen => fit.observe(screen.parentElement));
