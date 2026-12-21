"use strict";

const artRoot = "../../assets/ui/native/";
const bondIcons = { "수호": "bond_guard", "사격": "bond_shot", "지원": "bond_support", "특수": "bond_special" };
const guests = {
  innkeeper: { name: "루미에" },
  tailor: { name: "재단사", role: "수호", bond: "바늘 방벽" },
  witch: { name: "마녀", role: "사격", bond: "등불 폭발" },
  ferryman: { name: "뱃사공", role: "사격", bond: "등불 따라 젓는 노" },
  hunter: { name: "사냥꾼", role: "사격", wish: "놓친 사냥감의 자취 찾기", bond: "열쇠구멍 조준", effect: "다음 화살 +50% · 불붙은 적 +20% 추가" },
  cook: { name: "요리사", role: "지원", wish: "따뜻한 밥 먹이기", bond: "한 입 더", effect: "전원 회복 3% · 요리사 대기 −0.3초" },
  dragon: { name: "용", role: "사격", wish: "작아진 불꽃 키우기", bond: "한 모금 불", effect: "다음 공격 +50% · 불 1초 연장" }
};
const recruits = ["hunter", "cook", "dragon"];
const synergies = [
  { ids: ["hunter", "witch"], name: "불꽃 사냥" },
  { ids: ["tailor", "innkeeper"], name: "바늘 방벽" },
  { ids: ["ferryman"], name: "배웅" },
  { ids: ["cook", "tailor"], name: "든든한 밥상" },
  { ids: ["dragon", "witch"], name: "용의 숨결" }
];

const opener = { name: "첫 일격", type: "일반 카드", image: "card_cc_opener", effect: "파도마다 아군 첫 타격 피해 +80%", cost: "공격 간격 +3%" };
const bell = { name: "놋쇠 종", type: "소품", image: "relic_k_bell", effect: "30초마다 적 전체 1초 기절" };
const curfew = { name: "통금", type: "저주", image: "card_x_curfew", effect: "60초 안에 승리하면 +25G", cost: "60초 초과 피해 · 대상 미확정" };
const tailorCard = { name: "두 겹 방벽", type: "재단사 전용", image: "card_gc_tailor", effect: "동료 2명에게 방벽 · 각 기존 강도의 60%", owner: "tailor" };
const shopItems = [
  { ...opener, base: 40, price: 36 },
  { ...tailorCard, type: "희귀 카드", base: 90, price: 81 },
  { ...bell, base: 130, price: 117 },
  { name: "작은 회복", type: "회복", effect: "체력 40% 회복", base: 25, price: 23 }
];
const doors = {
  battle: { name: "일반 전투", hint: "일반 적과 전투", reward: "전투 보상", page: "next", keyholeAnchor: [85, 107], scene: "../../assets/backgrounds/battle_slime.png" },
  elite: { name: "정예 전투", hint: "강한 적이 기다립니다", reward: "소품 선택 기회", page: "next", keyholeAnchor: [86, 108], scene: "../../assets/backgrounds/battle_wolf.png" },
  shop: { name: "로벨 상점", hint: "카드·소품·회복", reward: "상품 10% 할인", page: "shop", keyholeAnchor: [82, 106], scene: "doors/counter.svg" },
  rest: { name: "촛불방", hint: "전투 없이 쉬어갑니다", reward: "일행 체력 회복", page: "rest", keyholeAnchor: [79, 109], scene: "doors/hearth.svg" },
  event: { name: "이벤트", hint: "뜻밖의 만남", reward: "선택에 따라 결과 변화", page: "event", keyholeAnchor: [82, 107] }
};
const doorScenarios = {
  doors: ["elite", "shop", "rest"],
  "doors-four": ["battle", "elite", "shop", "rest"],
  "doors-event": ["battle", "event", "elite"]
};
const keyholes = {
  battle: "M0-14C-5-14-9-10-9-5C-9-1-7 2-4 4L-7 14H7L4 4C7 2 9-1 9-5C9-10 5-14 0-14Z",
  elite: "M0-15L9-9V0L4 5L7 14H-7L-4 5L-9 0V-9Z",
  shop: "M0-15C-6-15-9-11-9-6C-9-2-7 1-4 3V7L-8 14H8L4 7V3C7 1 9-2 9-6C9-11 6-15 0-15Z",
  event: "M0-15L9-6L8 0L4 4L7 14H-7L-4 4L-8 0L-9-6Z"
};
const game = document.querySelector(".game");
const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)");
let doorTransition;

const ui = Object.fromEntries(
  ["scenario", "reset", "night", "title", "gold", "content", "actions", "status", "confirm"]
    .map(id => [id, document.getElementById(id)])
);
const titles = { reward: "밤의 보상", inn: "여관", recruit: "손님 영입", shop: "상점", formation: "배치", doors: "문을 고르세요", rest: "촛불방", event: "이벤트", next: "다음 밤" };
let state;

function node(tag, className, value) {
  const element = document.createElement(tag);
  if (className) element.className = className;
  if (value) element.textContent = value;
  return element;
}

function button(label, key, action, { selected, disabled = false, className } = {}) {
  const element = node("button", className, label);
  element.type = "button";
  element.dataset.key = key;
  element.disabled = disabled;
  if (selected !== undefined) element.setAttribute("aria-pressed", String(selected));
  element.addEventListener("click", () => {
    action();
    render();
  });
  return element;
}

function image(path, className) {
  const img = node("img", className);
  img.src = path;
  img.alt = "";
  return img;
}

function bondBadge(guest, label, className = "") {
  const badge = node("span", "bond-badge " + className);
  badge.append(image(artRoot + bondIcons[guest.role] + ".png", "bond-icon"), node("span", "", label));
  return badge;
}

function sprite(id) {
  return image("../../assets/characters/" + id + "/cuts/idle_0.png", "sprite");
}

function figure(id) {
  const element = node("span", "figure");
  element.append(node("span", "light"), sprite(id));
  return element;
}

function reset() {
  if (doorTransition) finishDoorTransition(doorTransition);
  const scenario = ui.scenario.value;
  state = {
    page: "reward", scenario, gold: 105,
    party: ["innkeeper", "tailor", "witch", scenario === "vacancy" ? null : "ferryman"],
    visitors: scenario === "shop" ? [] : [...recruits],
    health: { innkeeper: 82, tailor: 56, witch: 94, ferryman: 68 },
    rerolled: false, purchased: new Set(), notice: ""
  };
  go(doorScenarios[scenario] ? "doors" : "reward");
  render();
}

function go(page, notice = "") {
  state.page = page;
  state.choice = null;
  state.slot = null;
  state.notice = notice;
  state.refusing = false;
}

function select(choice, slot = null) {
  state.choice = choice;
  state.slot = slot;
  state.notice = "";
  state.refusing = false;
}

function layout(className, children, parent = ui.content) {
  const element = node("div", className);
  element.append(...children);
  parent.append(element);
  return element;
}

function status(...lines) {
  ui.status.replaceChildren(...lines.map(([value, style]) => node("span", style, value)));
}

function action(label, key, handler, disabled = false) {
  ui.actions.append(button(label, key, handler, { disabled }));
}

function confirm(label, handler, disabled = false) {
  ui.confirm.hidden = false;
  ui.confirm.textContent = label;
  ui.confirm.disabled = disabled;
  ui.confirm.onclick = () => {
    handler();
    render();
  };
}

function roster({ highlighted = [], replace = false, parent = ui.content } = {}) {
  return layout("roster", state.party.map((id, index) => {
    const canReplace = replace && id !== "innkeeper";
    const marked = highlighted.includes(index);
    const className = marked ? "slot highlight" : "slot";
    const cell = canReplace
      ? button("", "out-" + index, () => { state.slot = index; state.refusing = false; }, { selected: marked, className })
      : node("div", className);
    if (id) cell.append(sprite(id));
    cell.append(node("span", "", guests[id]?.name ?? "빈자리"));
    if (id === "innkeeper" && state.page === "recruit") cell.append(node("small", "", "고정 🔒"));
    if (canReplace && marked) cell.append(node("small", "", "교체 대상"));
    if (!id && marked) cell.append(node("small", "", "합류 자리"));
    return cell;
  }), parent);
}

function renderReward() {
  const cards = state.rerolled ? [tailorCard, opener, bell] : [opener, bell, curfew];
  const choice = state.choice;
  layout("grid three", cards.map(card => {
    const pick = button("", card.image, () => select(card), {
      selected: choice === card, className: card === curfew ? "card curse" : "card"
    });
    pick.append(node("em", "", card.type), image(artRoot + card.image + ".png"),
      node("strong", "", card.name), node("span", "gain", card.effect));
    if (card.cost) pick.append(node("span", "loss", "대가 · " + card.cost));
    return pick;
  }));
  const highlighted = state.party.flatMap((id, index) =>
    choice && id && (!choice.owner || choice.owner === id) ? [index] : []);
  roster({ highlighted });
  status([choice ? (choice.owner ? "재단사에게 적용" : "파티 공용") : "보상 하나를 골라 적용 대상을 확인하세요."]);
  action("넘기기 +15G", "skip", () => {
    state.gold += 15;
    go("inn", "보상을 넘겨 15G를 받았습니다.");
  });
  action("다시 뽑기 20G", "reroll", () => {
    state.gold -= 20;
    state.rerolled = true;
    select(null);
  }, state.rerolled || state.gold < 20);
  confirm(choice === bell ? "소품 받기" : "카드 받기", () => go("inn", choice.name + " 획득"), !choice);
}

function renderInn() {
  layout("grid four stage", state.party.map(id => {
    const cell = node("div", "character");
    cell.append(id ? figure(id) : node("span", "empty", "빈자리"));
    if (id) cell.append(node("span", "name", guests[id].name));
    return cell;
  }));
  const canShop = state.scenario === "shop";
  const canRecruit = state.visitors.length > 0;
  const links = [
    ["shop", "상점", canShop, "이번 밤에는 닫힘"],
    ["recruit", "손님 영입", canRecruit, "기다리는 손님 없음"],
    ["formation", "배치", true]
  ];
  layout("menu", links.map(([page, label, available, hint]) => {
    const link = button(label, page, () => go(page), { disabled: !available });
    if (!available) link.append(node("small", "", hint));
    return link;
  }));
  status([state.notice]);
  confirm("다음 밤", () => go(doorScenarios[state.scenario] && !state.door ? "doors" : "next"));
}

function svgElement(tag, attributes) {
  const element = document.createElementNS("http://www.w3.org/2000/svg", tag);
  Object.entries(attributes).forEach(([name, value]) => element.setAttribute(name, value));
  return element;
}

function playDoorTransition(page, scene, mark, anchor, aperture) {
  if (doorTransition) return;
  const { left, top, width, height } = game.getBoundingClientRect();
  const overlay = svgElement("svg", { class: "door-transition", viewBox: `0 0 ${width} ${height}`, "aria-hidden": "true" });
  const artwork = svgElement("g", {});
  artwork.append(svgElement("rect", { width, height, fill: "#231a26" }));
  if (scene) artwork.append(svgElement("image", {
    href: scene, width, height, preserveAspectRatio: "xMidYMid slice"
  }));
  overlay.append(artwork);
  doorTransition = overlay;
  for (const section of [game.querySelector("header"), ui.content, game.querySelector("footer")]) section.inert = true;
  game.append(overlay);

  const iris = mark && !reducedMotion.matches;
  if (!iris) {
    overlay.style.opacity = 0;
    const duration = reducedMotion.matches ? 200 : 300;
    const fadeIn = overlay.animate([{ opacity: 0 }, { opacity: 1 }], { duration: duration / 2, fill: "forwards" });
    fadeIn.onfinish = () => {
      if (doorTransition !== overlay) return;
      go(page);
      render();
      const fadeOut = overlay.animate([{ opacity: 1 }, { opacity: 0 }], { duration: duration / 2, fill: "forwards" });
      fadeOut.onfinish = () => finishDoorTransition(overlay);
    };
    return;
  }

  const bounds = mark.getBoundingClientRect();
  const scale = bounds.width / 120;
  const x = bounds.left - left + anchor[0] * scale;
  const y = bounds.top - top + anchor[1] * scale;
  const fullScale = Math.hypot(Math.max(x, width - x), Math.max(y, height - y)) / 3;
  const clip = svgElement("clipPath", { id: "door-aperture", clipPathUnits: "userSpaceOnUse" });
  const path = svgElement("path", { d: aperture, transform: `translate(${x} ${y}) scale(${scale})` });
  clip.append(path);
  overlay.prepend(clip);
  artwork.setAttribute("clip-path", "url(#door-aperture)");
  const start = performance.now();
  function advance(now) {
    if (doorTransition !== overlay) return;
    const progress = Math.min(1, Math.max(0, (now - start - 60) / 360));
    const magnification = scale + (fullScale - scale) * progress ** 3;
    path.setAttribute("transform", `translate(${x} ${y}) scale(${magnification})`);
    if (progress < 1) requestAnimationFrame(advance);
    else {
      go(page);
      render();
      finishDoorTransition(overlay);
    }
  }
  requestAnimationFrame(advance);
}

function finishDoorTransition(overlay) {
  if (doorTransition !== overlay) return;
  overlay.remove();
  doorTransition = null;
  for (const section of [game.querySelector("header"), ui.content, game.querySelector("footer")]) section.inert = false;
  ui.title.focus({ preventScroll: true });
}

function renderDoors() {
  const ids = doorScenarios[state.scenario];
  layout("grid " + (ids.length === 4 ? "four" : "three"), ids.map(id => {
    const door = doors[id];
    const mark = image("doors/" + id + ".svg", "door-mark");
    mark.width = 120;
    mark.height = 152;
    const pick = button("", id, () => {
      if (state.door) return;
      state.door = { id, ...door };
      playDoorTransition(door.page, door.scene, mark, door.keyholeAnchor, keyholes[id] ?? keyholes.battle);
    }, { disabled: Boolean(state.door), className: "door-choice" });
    if (state.door?.id === id) pick.classList.add("entering");
    pick.append(mark, node("strong", "", door.name), node("span", "", door.hint), node("span", "gain", door.reward));
    return pick;
  }));
  status([state.door ? state.door.name + "에 들어갑니다." : "각 문의 목적지와 혜택을 비교하세요."]);
}

function renderRest() {
  ui.content.append(node("p", "", "촛불이 밝혀진 방에 도착했습니다."));
  status(["일행이 이곳에서 체력을 회복합니다."]);
  confirm("여관으로", () => go("inn", "촛불방에서 쉬고 돌아왔습니다."));
}

function renderEvent() {
  ui.content.append(node("p", "", "봉인된 편지가 놓여 있습니다."));
  confirm("여관으로", () => go("inn"));
}

function activeSynergies(party) {
  return synergies.filter(pair => pair.ids.every(id => party.includes(id))).map(pair => pair.name);
}

function renderRecruit() {
  const choice = state.choice;
  const vacancy = state.party.indexOf(null);
  const full = vacancy < 0;
  const outgoing = state.party[state.slot];
  const room = layout("recruit-room", []);
  layout("grid recruit-stage", state.visitors.map(id => {
    const guest = guests[id];
    const selected = id === choice;
    const pick = button("", id, () => {
      if (!selected || state.refusing) select(id, full ? null : vacancy);
    }, {
      selected, className: "character"
    });
    pick.append(figure(id), node("span", "name", guest.name),
      bondBadge(guest, guest.role + " · " + guest.bond, "bond"));
    if (selected) pick.append(node("span", "selection-check", "✓"));
    return pick;
  }), room).style.setProperty("--count", state.visitors.length);

  const side = node("aside", "recruit-side");
  room.append(side);
  side.append(node("strong", "", "현재 파티"));
  roster({ highlighted: state.slot === null ? [] : [state.slot], replace: full && Boolean(choice), parent: side });
  if (choice) {
    const guest = guests[choice];
    const next = [...state.party];
    if (state.slot !== null) next[state.slot] = choice;
    const before = activeSynergies(state.party);
    const after = activeSynergies(next);
    const gains = after.filter(name => !before.includes(name));
    const losses = before.filter(name => !after.includes(name));
    const details = node("div", "recruit-details");
    details.append(
      node("span", "", "소원 · " + guest.wish),
      node("span", "", "인연 · " + guest.effect),
      node("span", gains.length ? "gain" : "", gains.length ? "▲ " + gains.join(" · ")
        : state.slot === null ? "시너지 · 교체 자리 선택 후 표시" : "시너지 · 변화 없음")
    );
    if (losses.length) details.append(node("span", "loss", "▼ " + losses.join(" · ")));
    side.append(details);
  }
  if (state.refusing) status([guests[choice].name + "은 이번 여정에 다시 오지 않습니다.", "loss"]);
  else if (!choice) status(["함께할 손님을 고르세요."]);
  else if (full && state.slot === null) status(["현재 파티에서 나갈 손님을 고르세요."]);
  else {
    const incoming = guests[choice];
    const change = outgoing ? guests[outgoing].name + " → " + incoming.name : incoming.name + " 합류";
    const bondChanges = [["▲ 인연 · " + incoming.bond, "gain"]];
    if (outgoing) bondChanges.push(["▼ 인연 · " + guests[outgoing].bond, "loss"]);
    status([change], ...bondChanges);
  }

  action("여관으로", "back", () => go("inn"));
  if (state.refusing) {
    action("취소", "cancel-refusal", () => { state.refusing = false; });
    confirm("돌려보내기 확정", () => {
      state.visitors = state.visitors.filter(id => id !== choice);
      if (state.visitors.length) {
        select(null);
        state.notice = guests[choice].name + "을(를) 돌려보냈습니다.";
      } else go("inn", "기다리는 손님이 없습니다.");
    });
  } else {
    action("돌려보낸다", "refuse", () => { state.refusing = true; }, !choice);
    confirm(full ? (outgoing ? guests[outgoing].name + " 교체" : "교체 대상 선택") : "영입", () => {
      state.party[state.slot] = choice;
      state.visitors = state.visitors.filter(id => id !== choice);
      go("inn", guests[choice].name + " 합류");
    }, state.slot === null);
  }
  if (state.notice) status([state.notice]);
}

function renderShop() {
  const choice = state.choice;
  const room = layout("shop-room", []);
  const host = node("aside", "shop-host");
  host.append(figure("rabbit"), node("strong", "", "로벨"), node("span", "host-line", "다음 밤에 쓸 물건을 골라 보세요."), node("span", "", "상점 문 할인 10%"));
  room.append(host);
  layout("grid four", shopItems.map(item => {
    const sold = state.purchased.has(item);
    const tooExpensive = item.price > state.gold;
    const display = button("", item.name, () => select(item), {
      disabled: sold || tooExpensive, selected: item === choice, className: "shop-item"
    });
    const icon = item.image ? image(artRoot + item.image + ".png", "shop-icon") : node("span", "shop-icon recovery", "+");
    display.append(node("small", "", item.type), icon, node("b", "", item.name));
    if (sold) display.append(node("strong", "", "품절"));
    else {
      display.append(node("span", "", item.effect));
      if (item.cost) display.append(node("span", "loss", "대가 · " + item.cost));
      const price = node("div", "price");
      price.append(node("del", "", item.base + "G"), node("strong", tooExpensive ? "loss" : "", item.price + "G"));
      display.append(price);
      if (tooExpensive) display.append(node("span", "loss", "골드 " + (item.price - state.gold) + "G 부족"));
    }
    return display;
  }), room);
  status([state.notice || (choice ? choice.name + " · 구매 후 " + (state.gold - choice.price) + "G" : "상품을 골라 가격과 효과를 확인하세요.")]);
  action("여관으로", "back", () => {
    if (state.door?.id === "shop") playDoorTransition("inn", "doors/hearth.svg");
    else go("inn");
  });
  confirm("구매", () => {
    state.gold -= choice.price;
    state.purchased.add(choice);
    select(null);
    state.notice = choice.name + " 구매 완료";
  }, !choice);
}

function role(index) {
  return index < 2
    ? { text: "열쇠 · 방어", image: "role_key", stats: "공격 ×0.7 · 체력 ×1.3" }
    : { text: "랜턴 · 공격", image: "role_lantern", stats: "공격 ×1.4 · 체력 ×0.8" };
}

function renderFormation() {
  const formation = layout("formation", []);
  for (const [column, label] of [[1, "뒷열"], [0, "앞열"]]) {
    const line = node("div", "formation-column");
    line.append(node("strong", "column-label", label));
    for (const index of [column * 2, column * 2 + 1]) {
      const id = state.draft[index];
      const origin = state.slot;
      const selected = origin === index;
      const other = state.draft[origin];
      const canMove = origin !== null && !selected &&
        ((id !== "innkeeper" && other !== "innkeeper") || role(origin).image !== role(index).image);
      const cell = button("", "formation-" + index, () => {
        if (origin === null) state.slot = index;
        else if (selected) state.slot = null;
        else {
          state.previousDraft = [...state.draft];
          [state.draft[index], state.draft[origin]] = [state.draft[origin], state.draft[index]];
          state.slot = null;
        }
      }, {
        selected, disabled: origin === null ? !id : !selected && !canMove,
        className: "formation-cell" + (canMove ? " destination" : "")
      });
      const guest = guests[id];
      const keeper = id === "innkeeper" ? role(index) : null;
      const details = keeper ? [keeper.text, keeper.stats] : guest ? ["인연 " + guest.role] : [];
      cell.setAttribute("aria-label", [label, guest?.name ?? "빈자리", ...details].join(", "));
      cell.append(id ? figure(id) : node("span", "empty", "＋"));
      const info = node("span", "formation-info");
      info.append(node("strong", "", guests[id]?.name ?? "빈자리"));
      if (id) {
        const hp = node("progress");
        hp.max = 100;
        hp.value = state.health[id] ?? 100;
        hp.setAttribute("aria-label", guests[id].name + " 체력 " + hp.value + "%");
        info.append(hp);
      }
      if (keeper) {
        const badge = node("span", "keeper-role");
        badge.append(image(artRoot + keeper.image + ".png", "role-icon"), node("span", "", keeper.text));
        info.append(badge, node("span", "role-stats", keeper.stats));
      } else if (guest) info.append(bondBadge(guest, "인연 · " + guest.role));
      cell.append(info);
      line.append(cell);
    }
    formation.append(line);
  }
  const guide = node("aside", "formation-guide");
  guide.append(node("strong", "", "적 방향 →"),
    node("span", "", "루미에는 열에 따라 역할이 바뀝니다."),
    node("span", "", "손님은 열을 옮겨도 기본 역할이 같습니다."));
  formation.append(guide);
  status([state.slot === null ? "옮길 동료를 먼저 고르세요." : "밝아진 목적지 칸을 고르세요."]);
  action("여관으로", "back", () => go("inn"));
  action("되돌리기", "undo", () => {
    state.draft = state.previousDraft;
    state.previousDraft = null;
    state.slot = null;
  }, !state.previousDraft);
  confirm("배치 저장", () => {
    state.party = state.draft;
    go("inn", "배치를 저장했습니다.");
  });
}

function renderNext() {
  const keeper = role(state.party.indexOf("innkeeper"));
  layout("grid four stage", state.party.map(id => {
    const cell = node("div", "character");
    cell.append(id ? figure(id) : node("span", "empty", "빈자리"));
    cell.append(node("span", "name", guests[id]?.name ?? ""));
    return cell;
  }));
  status([state.door?.id === "elite" ? "정예 전투에 도착했습니다." : "루미에 · " + keeper.text]);
  confirm("다시 검수", reset);
}

const pages = { reward: renderReward, inn: renderInn, recruit: renderRecruit, shop: renderShop, formation: renderFormation, doors: renderDoors, rest: renderRest, event: renderEvent, next: renderNext };
let renderedPage;

function render() {
  const previousFocus = document.activeElement?.dataset.key;
  const pageChanged = state.page !== renderedPage;
  if (pageChanged && state.page === "formation") {
    state.draft = [...state.party];
    state.previousDraft = null;
  }
  renderedPage = state.page;
  game.dataset.page = state.page;
  ui.night.textContent = state.page === "next" || doorScenarios[state.scenario] ? "7번째 밤" : "6번째 밤 종료";
  ui.title.textContent = titles[state.page];
  ui.gold.textContent = state.gold + "G";
  ui.content.replaceChildren();
  ui.actions.replaceChildren();
  ui.confirm.hidden = true;
  pages[state.page]();
  if (doorTransition) return;
  if (pageChanged) ui.title.focus({ preventScroll: true });
  else if (previousFocus) {
    const replacement = [...document.querySelectorAll("[data-key]")].find(element => element.dataset.key === previousFocus);
    if (replacement && !replacement.disabled) replacement.focus({ preventScroll: true });
    else ui.title.focus({ preventScroll: true });
  }
}

ui.scenario.addEventListener("change", reset);
ui.reset.addEventListener("click", reset);
reset();
