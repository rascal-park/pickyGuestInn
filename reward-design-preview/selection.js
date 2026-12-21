const rewardCards = [
  { name: "선수", tag: "일반 카드", style: "common", art: "../assets/ui/native/card_cc_opener.png", effect: "파도 첫 공격 피해 +80%", cost: "공격 간격 +3%", target: "파티 공용 · 파도당 첫 타격 1회" },
  { name: "놋쇠 종", tag: "소품", style: "relic", art: "../assets/ui/native/relic_k_bell.png", effect: "전투 중 30초마다 적 전체를 1초간 기절", target: "파티 공용 · 적 전체에 발동" },
  { name: "두꺼운 방패", tag: "저주", style: "curse", art: "../assets/ui/native/card_x_glass.png", effect: "체력 +30%", cost: "공격 간격 +10% (느려짐)", target: "파티 공용" }
];
const starterRelics = [
  { name: "아침 이슬병", tag: "소품", style: "relic", art: "../assets/ui/native/relic_k_dew.png",
    effect: "밤 시작 시 가장 약한 동료에게 방벽(최대 체력의 25%)", target: "가장 약한 동료 · 밤 시작 시" },
  { name: "은촛대", tag: "소품", style: "relic", art: "../assets/ui/native/relic_k_candle.png",
    effect: "파도 첫 공격은 체력이 가장 많은 적을 조준", target: "파티 공용 · 파도 첫 공격" },
  { name: "행운의 동전", tag: "소품", style: "relic", art: "../assets/ui/native/relic_k_coin.png",
    effect: "손님의 소원을 이루면 골드 +10", target: "여관 골드 · 소원 달성마다" }
];
const loanCard = { name: "외상 장부", tag: "저주", style: "curse", art: "../assets/ui/native/card_x_gamble.png",
  effect: "즉시 골드 +80", cost: "다음 밤 보상 후보 −1 (최소 2개)", target: "여관 골드 · 다음 밤 보상" };
const fiveRewards = [...rewardCards, loanCard, starterRelics[0]];
const tailorCard = {
  name: "두 겹 방벽", tag: "재단사 전용", style: "guest", art: "../assets/ui/native/card_gc_tailor.png",
  effect: "동료 2명에게 방벽 부여 · 각각 기존 강도의 60%", target: "재단사에게 적용", owner: "재단사", badge: "tailor"
};
const guests = [
  { name: "사냥꾼", tag: "사격", portrait: "hunter", bond: "열쇠구멍 조준", effect: "다음 화살 피해 +50% · 불붙은 적에게 +20% 추가" },
  { name: "요리사", tag: "지원", portrait: "cook", bond: "한 입 더", effect: "전원 회복 3% · 요리사 대기 −0.3초" },
  { name: "검사", tag: "수호", portrait: "swordsman", bond: "맞댄 칼과 열쇠", effect: "방벽 8% · 다음 공격 피해 +20%" }
];
const partyBonds = new Map([
  ["재단사", "바늘 방벽"], ["사서", "불씨 색인"], ["뱃사공", "등불 따라 젓는 노"]
]);
const ui = Object.fromEntries(
  ["scenario", "reset", "title", "headerNote", "gold", "candidates", "moreChoices", "emptyState",
    "party", "preview", "backToGuests", "skip", "reroll",
    "rerollGroup", "shortfall", "confirm", "details", "sheet", "sheetTitle", "sheetBody",
    "sheetClose", "sheetAccept"]
    .map(id => [id, document.getElementById(id)])
);
let state;

function element(tag, className, text) {
  const node = document.createElement(tag);
  node.className = className;
  if (text) node.textContent = text;
  return node;
}

function reset() {
  const scenario = ui.scenario.value;
  const full = scenario === "replace";
  const recruit = full || scenario === "recruit";
  const first = scenario === "first-relic" || scenario === "first-empty";
  const samples = {
    "first-relic": starterRelics,
    "first-empty": [],
    elite: starterRelics,
    exclusive: exclusiveCards(),
    wide: fiveRewards,
    two: rewardCards.slice(0, 2)
  };
  state = {
    scenario, full, recruit, first, away: false, rerolled: false,
    gold: scenario === "low-gold" ? 10 : 40, price: 20, choice: null, slot: null, result: "",
    party: ["루미에", "재단사", "사서", full ? "뱃사공" : null],
    candidates: recruit ? guests : (samples[scenario] ?? rewardCards)
  };
  ui.candidates.scrollLeft = 0;
  render();
}

function exclusiveCards() {
  return [tailorCard, rewardCards[1], rewardCards[2]];
}

function refresh() {
  if (state.result || state.recruit || state.first || state.rerolled || state.gold < state.price) return;
  state.gold -= state.price;
  state.rerolled = true;
  state.candidates = [...state.candidates.slice(1), state.scenario === "elite" ?
    rewardCards[1] : state.candidates[0] === tailorCard ? rewardCards[0] : tailorCard];
  state.choice = null;
  ui.candidates.scrollLeft = 0;
  render();
  ui.candidates.querySelector("button")?.focus();
}

function select(choice) {
  state.choice = choice;
  state.slot = state.recruit && !state.full ? state.party.indexOf(null) : null;
  render();
  ui.candidates.querySelector('[aria-pressed="true"]')?.focus({ preventScroll: true });
}

function renderCandidate(candidate) {
  const button = element("button", "card " + (candidate.style || "guest"));
  if (candidate.portrait) button.classList.add("recruit-card");
  button.type = "button";
  button.disabled = Boolean(state.result);
  button.setAttribute("aria-pressed", String(candidate === state.choice));
  button.append(element("span", "tag", candidate.tag));
  const mark = element("span", "choice-mark", "✓");
  mark.setAttribute("aria-hidden", "true");
  button.append(mark);
  const art = element("span", "card-art");
  if (candidate.badge) {
    const badge = element("img", "portrait");
    badge.src = "portraits/" + candidate.badge + ".png";
    badge.alt = "";
    art.append(badge);
  }
  const img = element("img", candidate.portrait ? "art guest-art" : "art");
  img.src = candidate.portrait ? "portraits/" + candidate.portrait + ".png" : candidate.art;
  img.alt = "";
  art.append(img);
  button.append(art, element("span", "card-label", candidate.name));
  const effect = element("span", "effect");
  if (candidate.bond) effect.append(element("span", "plus", candidate.bond));
  effect.append(element("span", "benefit", candidate.effect));
  if (candidate.cost) effect.append(element("span", "caution", "대가 · " + candidate.cost));
  if (candidate.target) effect.append(element("span", "scope", candidate.target));
  button.append(effect);
  button.addEventListener("click", () => select(candidate));
  return button;
}

function renderSlot(name, index) {
  const choice = state.choice;
  const selectable = state.full && choice && !state.result && index > 0;
  const marked = choice && (state.recruit ? state.slot === index : choice.owner === name);
  const slot = element(selectable ? "button" : "div", "slot");
  slot.dataset.mark = String(Boolean(marked));
  slot.append(element("span", "", name || "빈자리"));
  if (index === 0) slot.append(element("small", "", "고정"));
  if (marked && !state.recruit) slot.append(element("small", "", "적용 대상"));
  if (marked && state.recruit) slot.append(element("small", "", "→ " + choice.name));
  if (selectable) {
    slot.type = "button";
    slot.setAttribute("aria-pressed", String(marked));
    slot.addEventListener("click", () => {
      state.slot = index;
      render();
      ui.party.children[index].focus();
    });
  }
  return slot;
}

function renderPreview() {
  const choice = state.choice;
  const preview = ui.preview;
  preview.replaceChildren();
  if (state.result) preview.textContent = state.result;
  else if (state.away || (state.first && !state.candidates.length)) return;
  else if (!choice) preview.textContent = state.recruit ? "후보를 탭해 인연과 합류 자리를 확인하세요." :
    state.first ? "소품을 하나 고르세요." : "보상을 하나 고르세요.";
  else if (!state.recruit) preview.textContent = "적용 · " + choice.target;
  else if (state.slot === null) preview.textContent = "교체할 손님을 탭하세요.";
  else {
    const outgoing = state.party[state.slot];
    preview.append(element("span", "plus", "추가 · " + choice.bond));
    if (outgoing) preview.append(element("span", "caution", "해제 · " + partyBonds.get(outgoing)));
  }
}

function render() {
  const finished = Boolean(state.result);
  const options = state.away ? [] : state.candidates;
  const nightReward = !state.first && !state.recruit;
  ui.title.textContent = state.away ? "첫밤 준비 · 손님" : state.first ?
    (options.length ? "첫밤 준비 · 소품" : "첫밤 준비") : state.recruit ? "손님 영입" :
      state.scenario === "elite" ? "정예 보상 · 소품" : "밤의 보상";
  ui.headerNote.textContent = options.length ? "1개 선택" : "";
  ui.headerNote.hidden = state.recruit || !options.length;
  ui.gold.textContent = state.recruit ? "" : state.gold + "G";
  ui.gold.hidden = state.recruit;
  ui.candidates.dataset.wide = String(options.length > 3);
  ui.candidates.dataset.two = String(options.length === 2);
  ui.candidates.hidden = !options.length;
  ui.candidates.replaceChildren(...options.map(renderCandidate));
  ui.moreChoices.hidden = options.length <= 3;
  ui.moreChoices.textContent = "후보 " + options.length + "개 · 옆으로 밀어 보기";
  ui.emptyState.hidden = options.length > 0;
  ui.emptyState.textContent = state.away ? "합류할 손님을 확인하는 단계입니다." : "문 너머에서 슬라임이 몰려옵니다.";
  ui.party.replaceChildren(...state.party.map(renderSlot));
  ui.party.hidden = !state.recruit && !state.choice?.owner;
  renderPreview();
  ui.backToGuests.hidden = !state.first || finished || state.away;
  ui.skip.hidden = state.first;
  ui.skip.textContent = state.recruit ? "영입 건너뛰기" : "넘기기 +15G";
  ui.skip.disabled = finished || state.first;
  ui.rerollGroup.hidden = !nightReward;
  ui.reroll.textContent = state.rerolled ? "다시 뽑기 사용함" : "다시 뽑기 " + state.price + "G";
  ui.reroll.disabled = finished || !nightReward || state.rerolled || state.gold < state.price;
  ui.shortfall.hidden = finished || state.rerolled || state.gold >= state.price;
  ui.shortfall.textContent = (state.price - state.gold) + "G 부족";
  ui.details.hidden = state.recruit || !options.length;
  ui.details.disabled = finished || state.away || !state.choice;
  const outgoing = state.party[state.slot];
  if (state.first) {
    ui.confirm.textContent = state.away ? "소품 단계로" : !options.length ? "문을 연다" :
      state.choice ? state.choice.name + " 장착하고 출발" : "소품을 골라 출발";
    ui.confirm.disabled = finished || (!state.away && options.length > 0 && !state.choice);
  } else {
    ui.confirm.textContent = state.full ? (outgoing ? outgoing + " 교체" : "교체 확정") :
      state.recruit ? "손님 영입" : state.choice ? state.choice.name + " 받기" : "보상 받기";
    ui.confirm.disabled = finished || !state.choice || (state.recruit && state.slot === null);
  }
}

ui.scenario.addEventListener("change", reset);
ui.reset.addEventListener("click", reset);
ui.reroll.addEventListener("click", refresh);
ui.backToGuests.addEventListener("click", () => {
  state.away = true;
  render();
  ui.confirm.focus();
});

function finishSkip() {
  if (!state.recruit) state.gold += 15;
  state.result = state.recruit ? "영입을 건너뛰었습니다." : "보상을 넘기고 15G를 받았습니다.";
  state.choice = null;
  render();
  ui.reset.focus();
}

ui.details.addEventListener("click", () => {
  const choice = state.choice;
  if (!choice || state.result) return;
  ui.sheetTitle.textContent = choice.name;
  ui.sheetBody.replaceChildren(
    element("p", "", "효과 · " + choice.effect),
    element("p", "scope", "적용 · " + choice.target)
  );
  if (choice.cost) ui.sheetBody.append(element("p", "caution", "대가 · " + choice.cost));
  ui.sheetAccept.hidden = true;
  ui.sheetClose.textContent = "닫기";
  ui.sheet.showModal();
});
ui.skip.addEventListener("click", () => {
  if (state.recruit) {
    finishSkip();
    return;
  }
  ui.sheetTitle.textContent = "보상을 넘길까요?";
  ui.sheetBody.replaceChildren(element("p", "", "보상 대신 15G를 받습니다. 잔액 " + state.gold + "G → " + (state.gold + 15) + "G"));
  ui.sheetAccept.hidden = false;
  ui.sheetClose.textContent = "계속 비교";
  ui.sheet.showModal();
});
ui.sheetClose.addEventListener("click", () => ui.sheet.close());
ui.sheetAccept.addEventListener("click", () => {
  ui.sheet.close();
  finishSkip();
});
ui.confirm.addEventListener("click", () => {
  if (ui.confirm.disabled) return;
  if (state.away) {
    state.away = false;
    render();
    ui.backToGuests.focus();
    return;
  }
  const name = state.choice?.name;
  if (state.first) {
    state.result = name ? name + " 장착 · 첫밤 시작" : "첫밤 시작";
  } else if (state.recruit) {
    const outgoing = state.party[state.slot];
    state.party[state.slot] = name;
    state.result = outgoing ? outgoing + " → " + name + " 교체 완료" : name + " 합류 완료";
  } else {
    state.result = name + " 획득";
  }
  state.choice = null;
  render();
  ui.reset.focus();
});
const initialScenario = location.hash.slice(1);
if (Array.from(ui.scenario.options).some(option => option.value === initialScenario)) {
  ui.scenario.value = initialScenario;
}
reset();
