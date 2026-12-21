const get = id => document.getElementById(id);
const screen = document.querySelector('.device');
const detail = get('detail');
const artRoot = '../../assets/ui/native/';
const characters = '../../assets/characters/';
const formatGold = gold => `${gold}G`;
let detailSource;

function openDetail(title, body, source) {
  detailSource = source;
  detail.innerHTML = `<div class="dialog-head"><h2 id="detail-title">${title}</h2>
    <form method="dialog"><button class="quiet" autofocus>닫기</button></form></div>${body}`;
  detail.showModal();
}
detail.addEventListener('close', () => detailSource?.focus({ preventScroll: true }));

function status(message, alert = false) {
  get('status').textContent = message;
  get('status').dataset.alert = alert;
}

function selectedButton(container, attribute, value) {
  container.querySelector(`button[data-${attribute}="${value}"]`)?.focus({ preventScroll: true });
}

const cardData = [
  ['card_c_blade', '일반 카드', '날 선 칼날', '파티 · 상시', '공격 +8%', '획득하면 파티의 공격이 8% 증가해요.'],
  ['card_c_soup', '일반 카드', '따뜻한 수프', '파티 · 즉시', '체력 30% 회복', '선택 즉시 파티 전원이 체력을 30% 회복해요.'],
  ['card_x_greed', '저주 카드', '탐욕의 칼날', '파티 · 상시', '공격 +30%', '파티의 공격이 30% 증가하고 최대 체력이 15% 감소해요.', '체력 −15%', 'curse'],
  ['card_r_wall', '희귀 카드', '오래된 성벽', '파티 · 상시', '체력 +18%', '파티의 최대 체력이 18% 증가해요.'],
  ['card_c_gear', '일반 카드', '기름 친 톱니', '파티 · 상시', '공격 간격 −4%', '파티의 공격 간격이 4% 짧아져요.'],
  ['card_r_fang', '희귀 카드', '붉은 송곳니', '파티 · 상시', '공격 +18%', '파티의 공격이 18% 증가해요.'],
  ['card_c_coat', '일반 카드', '두꺼운 외투', '파티 · 상시', '체력 +8%', '파티의 최대 체력이 8% 증가해요.']
];
const relicData = [
  ['relic_k_bell', '소품', '놋쇠 종', '적 전체 · 전투 30초마다', '1초 기절', '전투 중 30초마다 종이 울려 적 전체가 1초간 기절해요.'],
  ['relic_k_dew', '소품', '아침 이슬병', '가장 약한 동료 · 밤 시작', '최대 체력 25% 방벽', '밤이 시작되면 가장 약한 동료에게 최대 체력의 25%만큼 방벽을 씌워요.'],
  ['relic_k_lamp', '소품', '짝 등잔', '시너지 짝 · 회복을 받을 때', '짝도 회복량의 절반 회복', '시너지로 묶인 동료 하나가 회복을 받으면 짝도 그 회복량의 절반을 회복해요.'],
  ['relic_k_key', '소품', '금 간 열쇠', '파티 · 전투 보상', '골드 +15%', '전투에서 얻는 골드가 15% 늘어요.'],
  ['relic_k_herb', '소품', '약초 주머니', '파티 · 전투 시작 3초', '불·봉인 면역', '전투 시작 후 3초간 파티가 불과 봉인에 걸리지 않아요.'],
  ['relic_k_dice', '소품', '닳은 주사위', '보상마다 · 다시 뽑기', '1회 무료', '보상 화면마다 한 번 무료로 다시 뽑을 수 있어요.'],
  ['relic_k_hourglass', '소품', '모래시계', '밤 끝 · 보상', '선택지 +1', '밤을 마칠 때 받는 보상 후보가 한 개 늘어요.']
];

function rewardPreview() {
  const list = get('list');
  const grid = get('cards');
  const more = get('more');
  const reveal = get('reveal');
  const confirm = get('confirm');
  const skip = get('skip');
  const reroll = get('reroll');
  let source, options, selected, gold, rolls, result, isRelic, expanded, nextIndex;

  function reset() {
    const fixture = get('fixture').value;
    isRelic = fixture.endsWith('relics');
    expanded = fixture.startsWith('expanded');
    source = isRelic ? relicData : cardData;
    options = source.slice(0, expanded ? 7 : 3);
    selected = null;
    gold = 35;
    rolls = 0;
    result = '';
    nextIndex = 0;
    list.scrollLeft = 0;
    render();
  }

  function render() {
    const scroll = list.scrollLeft;
    const unit = isRelic ? '개' : '장';
    get('context').textContent = isRelic ? '정예 전투 보상' : '6번째 밤 · 전투 보상';
    get('screen-title').textContent = isRelic ? '소품 선택' : '카드 선택';
    get('gold').textContent = '보유 ' + formatGold(gold);
    grid.dataset.expanded = options.length > 3;
    grid.innerHTML = options.map(([id, kind, name, timing, effect, , cost, tone], index) => {
      const picked = id === selected;
      const added = expanded && rolls === 0 && index >= 3;
      return `<article class="offer ${picked ? 'selected' : ''}" data-tone="${isRelic ? 'relic' : (tone ?? '')}" data-new="${added}">
        <button class="offer-pick" data-pick="${id}" aria-pressed="${picked}" ${result ? 'disabled' : ''}>
          <span class="kind">${picked ? '✓ ' : ''}${kind}${added ? ' · 추가' : ''}</span>
          <img class="offer-art" src="${artRoot}${id}.png" alt="">
          <strong class="offer-name">${name}</strong><span class="condition">${timing}</span>
          <span class="effect-text">${effect}</span><span class="cost">${cost ?? ''}</span>
        </button>
        <button class="offer-detail" data-detail="${id}" aria-label="${name} 상세 보기">상세</button>
      </article>`;
    }).join('');
    list.scrollLeft = scroll;
    const item = options.find(([id]) => id === selected);
    const price = 20 + rolls * 10;
    skip.disabled = Boolean(result);
    get('add').disabled = expanded || rolls > 0 || Boolean(result);
    reroll.disabled = Boolean(result) || gold < price;
    reroll.textContent = `다시 뽑기 · ${formatGold(price)}`;
    confirm.disabled = Boolean(result) || !item;
    confirm.textContent = result ? '보상 처리 완료' : item ? `${item[2]} ${isRelic ? '장착' : '선택'}` : '선택 확정';
    const prompt = `${options.length}${unit} 중 하나를 골라 주세요.`;
    const summary = item ? `${item[2]} · ${item[4]}${item[6] ? ' / ' + item[6] : ''}` : prompt;
    const shortage = gold < price ? ` · 다시 뽑기 ${formatGold(price - gold)} 부족` : '';
    status(result || summary + shortage, !result && Boolean(shortage));
    updateMore();
  }

  function nextOffer() {
    const edge = list.getBoundingClientRect().right;
    return [...grid.children].find(offer => offer.getBoundingClientRect().right > edge + 2);
  }

  function updateMore() {
    const edge = list.getBoundingClientRect().right;
    const hiddenCount = [...grid.children].filter(offer => offer.getBoundingClientRect().right > edge + 2).length;
    more.hidden = reveal.hidden = hiddenCount === 0;
    reveal.textContent = `+${hiddenCount}${isRelic ? '개' : '장'} →`;
    reveal.setAttribute('aria-label', `오른쪽 후보 ${hiddenCount}${isRelic ? '개' : '장'} 더 보기`);
  }

  let drag;
  let suppressClick = false;
  list.addEventListener('pointerdown', event => {
    suppressClick = false;
    if (event.pointerType !== 'mouse' || event.button !== 0) return;
    drag = { id: event.pointerId, x: event.clientX, left: list.scrollLeft };
  });
  list.addEventListener('pointermove', event => {
    if (drag?.id !== event.pointerId) return;
    const distance = event.clientX - drag.x;
    if (!suppressClick && (Math.abs(distance) < 6 || list.scrollWidth <= list.clientWidth)) return;
    if (!suppressClick) {
      suppressClick = true;
      list.setPointerCapture(event.pointerId);
    }
    list.scrollLeft = drag.left - distance;
  });
  for (const type of ['pointerup', 'pointercancel', 'lostpointercapture', 'pointerleave']) {
    list.addEventListener(type, event => {
      if (event.pointerId === drag?.id && (type !== 'pointerleave' || !suppressClick)) drag = undefined;
    });
  }
  list.addEventListener('click', event => {
    if (suppressClick && event.detail > 0) {
      event.preventDefault();
      event.stopPropagation();
      suppressClick = false;
    }
  }, true);
  list.addEventListener('scroll', updateMore, { passive: true });
  new ResizeObserver(updateMore).observe(list);
  grid.addEventListener('click', event => {
    const pick = event.target.closest('[data-pick]');
    const info = event.target.closest('[data-detail]');
    if (pick && !result) {
      selected = pick.dataset.pick;
      render();
      selectedButton(grid, 'pick', selected);
    }
    if (info) {
      const item = options.find(([id]) => id === info.dataset.detail);
      openDetail(item[2], `<p class="condition">${item[1]} · ${item[3]}</p><p>${item[5]}</p>`, info);
    }
  });
  reveal.addEventListener('click', () => {
    const target = nextOffer();
    if (!target) return;
    const left = list.scrollLeft + target.getBoundingClientRect().left - list.getBoundingClientRect().left - 2;
    list.scrollLeft = left;
    target.querySelector('button:not(:disabled)')?.focus({ preventScroll: true });
    updateMore();
  });
  get('add').addEventListener('click', () => {
    if (expanded || rolls > 0 || result) return;
    expanded = true;
    options = source.slice();
    render();
  });
  confirm.addEventListener('click', () => {
    const item = options.find(([id]) => id === selected);
    if (!item || result) return;
    result = `${item[2]} ${isRelic ? '장착' : '획득'} 완료`;
    render();
  });
  skip.addEventListener('click', () => {
    if (result) return;
    gold += 15;
    result = '보상을 넘겼어요. +15G';
    render();
  });
  reroll.addEventListener('click', () => {
    if (result || gold < 20 + rolls * 10) return;
    gold -= 20 + rolls * 10;
    rolls += 1;
    nextIndex = (nextIndex + 3) % source.length;
    options = [...source.slice(nextIndex), ...source.slice(0, nextIndex)].slice(0, expanded ? 7 : 3);
    selected = null;
    list.scrollLeft = 0;
    render();
  });
  return reset;
}

const guests = {
  innkeeper: { name: '루미에' },
  giant: { name: '거인', role: '방어 · 앞열 전용', skill: '받는 피해 감소', note: '받는 피해가 15% 줄어요.', bond: '든든한 등', bondText: '방벽 8% · 적 하나 0.5초 멈춤' },
  hunter: { name: '사냥꾼', role: '원거리 공격', skill: '마녀와 함께라면 화살로 점화', note: '불꽃 사냥이 활성화되면 세 번째 화살마다 적에게 불을 붙여요.', bond: '열쇠구멍 조준', bondText: '다음 화살 +50% · 불붙으면 +20% 추가' },
  bathkeeper: { name: '목욕탕지기', role: '회복 지원', skill: '밤 시작 시 파티 회복', note: '밤이 시작되면 살아 있는 아군을 모두 회복해요.', bond: '온탕의 온기', bondText: '방벽 8% · 다친 아군 회복 3%' },
  witch: { name: '마녀', role: '범위 마법', skill: '표적 주변에 마법 피해', note: '마법이 표적 주변의 적도 맞혀요. 불꽃 사냥이 활성화되면 불붙은 표적에서 연쇄 폭발이 일어나요.', bond: '등불 폭발', bondText: '다음 공격 피해 +50%' },
  tailor: { name: '재단사', role: '방벽 지원', skill: '동료에게 방벽 부여', note: '세 번째 공격마다 남은 체력 비율이 가장 낮은 아군에게 방벽을 씌워요. 바늘 방벽 시너지가 활성화되면 방벽이 깨질 때 바늘이 튀어나가요.', bond: '바늘 방벽', bondText: '재단사와 루미에에게 방벽 8%' },
  swordsman: { name: '검사', role: '근접 공격', skill: '처치 후 다음 공격 강화', note: '적을 직접 쓰러뜨리면 다음 일격이 강해져요.', bond: '맞댄 칼과 열쇠', bondText: '방벽 8% · 다음 공격 피해 +20%' },
  clockmaker: { name: '시계공', role: '가속 지원', skill: '동료 한 명의 공격 가속', note: '주기적으로 동료 한 명이 잠시 더 빠르게 공격해요.', bond: '맞물린 톱니', bondText: '아군 회복 3% · 적 전체 0.3초 멈춤' },
  bard: { name: '음유시인', role: '공격 지원', skill: '공격할 때마다 아군 공격 강화', note: '공격하면 노래가 쌓여 아군의 공격이 잠시 강해져요.', bond: '문 앞 합창', bondText: '아군 회복 3% · 노래 중첩 추가' },
  cook: { name: '요리사', role: '회복 지원', skill: '가장 다친 동료에게 식사', note: '주기적으로 남은 체력 비율이 가장 낮은 부상 아군을 회복시켜요.', bond: '한 입 더', bondText: '아군 회복 3% · 요리사 공격 대기 감소' },
  librarian: { name: '사서', role: '표식 지원', skill: '표식이 찍힌 적은 피해 증가', note: '공격한 적에게 먹물 표식을 남겨 받는 피해를 잠시 늘려요.', bond: '색인', bondText: '다음 공격이 불붙은 적을 맞히면 피해 +50%' },
  potter: { name: '도공', role: '방어', skill: '적 무리마다 자신에게 방벽', note: '새 적 무리가 들어오면 자신의 방벽을 최소 25로 채워요.', bond: '구운 그릇', bondText: '방벽 8% · 방벽이 있는 도공은 12%' },
  courier: { name: '배달부', role: '빠른 공격', skill: '처치 후 다음 공격이 빨라짐', note: '적을 직접 쓰러뜨리면 다음 공격까지의 대기 시간이 짧아져요.', bond: '급한 배달', bondText: '배달부 가속 · 루미에 공격 대기 감소' },
  ferryman: { name: '뱃사공', role: '공격 · 인연 강화', skill: '루미에 인연으로 다음 공격 강화', note: '루미에가 네 번 공격하면 뱃사공의 다음 일격이 강해져요.', bond: '노 젓는 소리', bondText: '다음 공격 피해 +50%' },
  guide: { name: '안내인', role: '인연 회복', skill: '루미에 인연으로 아군 회복', note: '루미에가 네 번 공격할 때마다 살아 있는 아군을 모두 회복시켜요.', bond: '먼 등불', bondText: '아군 회복 3%' },
  rabbit: { name: '토끼', role: '회피', skill: '적이 쓰러지면 회피 준비', note: '적이 쓰러질 때 일정 확률로 다음 피격을 한 번 피할 준비를 해요.', bond: '구석의 눈치', bondText: '체력 절반 이하 회피 준비 · 그 외 회복 3%' },
  dragon: { name: '용', role: '범위 화염', skill: '세 번째 공격으로 범위 화상', note: '세 번째 공격마다 표적 주변에 불을 뿜고 살아남은 적에게 화상을 남겨요.', bond: '한 모금 불', bondText: '다음 공격 피해 +50% · 화상 1초 연장' }
};
const recruitChoices = {
  classic: ['witch', 'tailor', 'swordsman'],
  support: ['clockmaker', 'bard', 'cook'],
  marks: ['librarian', 'potter', 'courier'],
  bonds: ['ferryman', 'guide', 'rabbit'],
  flame: ['dragon', 'witch', 'tailor']
};
const synergies = [
  { name: '불꽃 사냥', needs: ['hunter', 'witch'], text: '사냥꾼의 세 번째 화살이 불을 붙이고, 불붙은 적에게 마법이 닿으면 폭발해요.' },
  { name: '바늘 방벽', needs: ['tailor', 'innkeeper'], text: '재단사의 방벽이 깨지면 바늘이 튀어 적 두 명을 찔러요.' },
  { name: '쌍검 사냥', needs: ['swordsman', 'hunter'], text: '처치 시 사냥꾼이 추가 화살을 쏴요.' }
];

function recruitPreview() {
  const candidateSet = get('candidate-set');
  const guestGrid = get('guests');
  const board = get('board');
  const effects = get('effects');
  const hold = get('hold');
  const confirm = get('confirm');
  const undo = get('undo');
  const replacement = get('replacement');
  const outgoingList = get('outgoing');
  const back = get('back');
  let original, saved, draft, candidate, replaceIndex, view, slotSource, history, message, error, expanded, activeEffects;
  let holdPointer;

  function reset() {
    original = ['innkeeper', 'giant', 'hunter', get('fixture').value === 'full' ? 'bathkeeper' : null];
    saved = [...original];
    draft = [...saved];
    candidate = null;
    replaceIndex = original.indexOf(null);
    view = 'recruit';
    slotSource = null;
    history = [];
    message = '';
    error = false;
    expanded = {};
    render();
    get('recruit-area').scrollTop = 0;
    get('arrangement').scrollTop = 0;
  }

  function showPartyEffects(party) {
    return {
      synergy: synergies.filter(item => item.needs.every(id => party.includes(id))),
      bond: party.filter(id => id && id !== 'innkeeper').map(id => ({
        name: guests[id].bond, needs: ['innkeeper', id], text: guests[id].bondText
      }))
    };
  }

  function renderEffects() {
    const baseline = showPartyEffects(saved);
    const projected = showPartyEffects(draft);
    activeEffects = { synergy: [], bond: [] };
    effects.innerHTML = Object.entries(projected).map(([kind, list]) => {
      const label = kind === 'synergy' ? '시너지' : '인연';
      const changes = list.map(item => ({ ...item, change: !baseline[kind].some(old => old.name === item.name) ? '추가' : '' }));
      changes.push(...baseline[kind].filter(item => !list.some(newItem => newItem.name === item.name)).map(item => ({ ...item, change: '해제' })));
      changes.sort((a, b) => Number(Boolean(b.change)) - Number(Boolean(a.change)));
      activeEffects[kind] = changes;
      const visible = expanded[kind] ? changes : changes.slice(0, kind === 'synergy' ? 2 : 1);
      return `<div class="effect-row"><span class="effect-label">${label}</span>
        ${visible.map((item, index) => `<button class="effect-chip ${kind} ${item.change === '해제' ? 'removed' : ''}" data-kind="${kind}" data-effect="${index}" aria-label="${label} ${item.name} ${item.change} 상세">${item.change ? item.change + ' · ' : ''}${item.name}</button>`).join('')}
        ${!changes.length ? '<span class="condition">없음</span>' : ''}
        ${visible.length < changes.length || expanded[kind] ? `<button class="effect-chip ${kind}" data-expand="${kind}" aria-expanded="${Boolean(expanded[kind])}">${expanded[kind] ? '접기' : '+' + (changes.length - visible.length)}</button>` : ''}
      </div>`;
    }).join('');
  }

  function restriction(from, to) {
    const moving = draft[from];
    const other = draft[to];
    if (!moving || !other) return '빈 자리는 손님을 영입하면 채워져요.';
    if ((moving === 'giant' && to >= 2) || (other === 'giant' && from >= 2)) return '거인은 앞열에만 설 수 있어요.';
    if ((moving === 'innkeeper' || other === 'innkeeper') && (from < 2) === (to < 2)) return '루미에는 반대 열로만 옮길 수 있어요.';
    return '';
  }

  function slot(index, incomingIndex) {
    const id = draft[index];
    const guest = guests[id];
    const keeper = id === 'innkeeper';
    const target = slotSource !== null && index !== slotSource && !restriction(slotSource, index);
    const mark = index === slotSource ? 'selected' : target ? 'target' : index === incomingIndex ? 'incoming' : '';
    const label = index === slotSource ? '✓ 선택됨' : target ? '↔ 교대 가능'
      : keeper ? (index < 2 ? '열쇠 · 공격 ×0.7 · 체력 ×1.3' : '랜턴 · 공격 ×1.4 · 체력 ×0.8')
      : guest?.role ?? '빈 자리';
    return `<button class="slot" data-slot="${index}" data-mark="${mark}">
      <span class="slot-person"><img src="${characters}${id}/cuts/idle_0.png" alt="" draggable="false">
      <strong>${guest.name}</strong></span><span class="slot-tag">${label}</span></button>`;
  }

  function render(incomingIndex) {
    hideHold();
    const recruiting = view === 'recruit';
    const adjusting = view === 'arrange';
    const area = get('recruit-area');
    area.hidden = !recruiting;
    get('inn-return').hidden = recruiting || adjusting;
    get('arrangement').hidden = !adjusting;
    get('screen-title').textContent = adjusting ? '배치표' : recruiting ? '손님 영입' : '여관';
    get('occupancy').textContent = `손님 ${saved.filter(Boolean).length - 1}/3`;
    back.hidden = adjusting;
    back.textContent = recruiting ? '돌아가기' : '다시 보기';
    undo.hidden = !adjusting || !history.length;
    const incoming = guests[candidate]?.name;
    const outgoing = guests[original[replaceIndex]]?.name;
    const change = outgoing ? `${outgoing} → ${incoming}` : `${incoming} 합류`;

    if (recruiting) {
      guestGrid.innerHTML = recruitChoices[candidateSet.value].map(id => {
        const guest = guests[id];
        const picked = candidate === id;
        return `<article class="offer ${picked ? 'selected' : ''}">
          <button class="offer-pick" data-guest="${id}" aria-pressed="${picked}">
            <span class="guest-stage" aria-hidden="true"><span class="guest-idle" style="--idle:url('${characters}${id}/sheets/idle.png')"></span></span>
            <strong class="offer-name">${guest.name}</strong>
            <span class="kind">${picked ? '✓ ' : ''}${guest.role}</span>
            <span class="skill">${guest.skill}</span>
          </button>
          <button class="offer-detail" data-guest-detail="${id}" aria-label="${guest.name} 상세 보기">상세</button>
        </article>`;
      }).join('');
      replacement.hidden = original.includes(null) || !candidate;
      outgoingList.innerHTML = original.map((id, index) => id && id !== 'innkeeper'
        ? `<button class="quiet" data-outgoing="${index}" aria-pressed="${replaceIndex === index}">${guests[id].name}</button>` : '').join('');
      confirm.disabled = !candidate || replaceIndex < 0;
      confirm.hidden = false;
      confirm.textContent = original.includes(null) ? '영입하기' : '교체하기';
      status(!candidate ? '함께할 손님을 골라 주세요.' : replaceIndex < 0 ? '파티에서 나갈 손님을 골라 주세요.' : change);
    } else if (adjusting) {
      board.innerHTML = `<div class="lane"><strong class="lane-title">뒷열</strong>${slot(2, incomingIndex)}${slot(3, incomingIndex)}</div>
        <div class="lane front"><strong class="lane-title">앞열</strong>${slot(0, incomingIndex)}${slot(1, incomingIndex)}</div>`;
      renderEffects();
      confirm.disabled = false;
      confirm.textContent = history.length ? '배치 적용' : '계속';
      status(message || '자리를 바꿀 손님을 선택해 주세요.', error);
    } else {
      confirm.hidden = true;
      status('');
    }
  }

  function tapSlot(index) {
    message = '';
    error = false;
    if (slotSource === null) {
      slotSource = index;
      message = `${guests[draft[index]].name}와 교대할 손님을 골라 주세요.`;
    } else if (slotSource === index) {
      slotSource = null;
    } else {
      message = restriction(slotSource, index);
      error = Boolean(message);
      if (!error) {
        history.push([...draft]);
        [draft[slotSource], draft[index]] = [draft[index], draft[slotSource]];
      }
      slotSource = null;
    }
    render();
    selectedButton(board, 'slot', index);
  }

  function effectContent(button) {
    const kind = button.dataset.kind;
    const item = activeEffects[kind][Number(button.dataset.effect)];
    const category = kind === 'bond' ? '인연' : '시너지';
    const heading = `${category} · ${item.name}${item.change ? ' (' + item.change + ')' : ''}`;
    return [heading, `<p class="condition">${item.needs.map(id => guests[id].name).join(' · ')}</p><p>${item.text}</p>`];
  }

  function hideHold(event) {
    if (event?.pointerId !== undefined && event.pointerId !== holdPointer) return;
    holdPointer = undefined;
    hold.hidden = true;
  }

  guestGrid.addEventListener('click', event => {
    const pickButton = event.target.closest('[data-guest]');
    const info = event.target.closest('[data-guest-detail]');
    if (pickButton) {
      candidate = pickButton.dataset.guest;
      render();
      selectedButton(guestGrid, 'guest', candidate);
    }
    if (info) {
      const guest = guests[info.dataset.guestDetail];
      openDetail(guest.name, `<p class="condition">${guest.role}</p><p>${guest.note}</p>`, info);
    }
  });
  outgoingList.addEventListener('click', event => {
    const button = event.target.closest('[data-outgoing]');
    if (!button) return;
    replaceIndex = Number(button.dataset.outgoing);
    render();
    selectedButton(outgoingList, 'outgoing', replaceIndex);
  });
  board.addEventListener('click', event => {
    const button = event.target.closest('[data-slot]');
    if (button) tapSlot(Number(button.dataset.slot));
  });
  effects.addEventListener('pointerdown', event => {
    const button = event.target.closest('[data-effect]');
    if (!button || !event.isPrimary || event.button !== 0) return;
    const [title, body] = effectContent(button);
    hold.firstElementChild.innerHTML = `<h2>${title}</h2>${body}`;
    hold.hidden = false;
    holdPointer = event.pointerId;
    button.setPointerCapture(event.pointerId);
  });
  for (const name of ['pointerup', 'pointercancel', 'lostpointercapture']) screen.addEventListener(name, hideHold);
  window.addEventListener('blur', hideHold);
  document.addEventListener('visibilitychange', () => { if (document.hidden) hideHold(); });
  effects.addEventListener('contextmenu', event => {
    if (event.target.closest('[data-effect]')) event.preventDefault();
  });
  effects.addEventListener('click', event => {
    const button = event.target.closest('[data-effect]');
    const toggle = event.target.closest('[data-expand]');
    if (button && event.detail === 0) openDetail(...effectContent(button), button);
    if (toggle) {
      const kind = toggle.dataset.expand;
      expanded[kind] = !expanded[kind];
      renderEffects();
      selectedButton(effects, 'expand', kind);
    }
  });
  undo.addEventListener('click', () => {
    if (!history.length) return;
    draft = history.pop();
    slotSource = null;
    message = '직전 교대를 되돌렸어요.';
    error = false;
    render();
    (undo.hidden ? confirm : undo).focus({ preventScroll: true });
  });
  back.addEventListener('click', () => {
    if (view === 'continued') {
      reset();
      return;
    }
    if (view !== 'recruit') return;
    view = 'continued';
    render();
    get('inn-return-title').focus();
  });
  candidateSet.addEventListener('change', reset);
  confirm.addEventListener('click', () => {
    if (view === 'recruit' && candidate && replaceIndex >= 0) {
      saved[replaceIndex] = candidate;
      draft = [...saved];
      view = 'arrange';
      render(replaceIndex);
      get('board-heading').focus({ preventScroll: true });
    } else if (view === 'arrange') {
      saved = [...draft];
      view = 'continued';
      render();
      get('inn-return-title').focus();
    }
  });
  return reset;
}

const reset = document.body.dataset.page === 'rewards' ? rewardPreview() : recruitPreview();
get('device').addEventListener('change', event => { screen.dataset.size = event.target.value; });
get('large').addEventListener('click', event => {
  event.currentTarget.setAttribute('aria-pressed', String(screen.classList.toggle('large')));
});
get('fixture').addEventListener('change', reset);
get('reset').addEventListener('click', reset);
reset();
