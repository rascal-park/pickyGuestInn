const themes = { ember: '불씨', wall: '방벽', step: '발걸음', warm: '온기' };
const guest = (id, name) => ({ ...tailor, id, name, statuses: [], wish: '1/3' });
const options = {
  emberWall: { counts: { ember: 2, wall: 2, step: 0, warm: 0 }, party: [keeper,hunter,tailor,dragon] },
  emberThree: { counts: { ember: 3, wall: 1, step: 0, warm: 0 }, party: [keeper,hunter,guest('witch','마녀'),dragon] },
  stepWarm: { counts: { ember: 0, wall: 1, step: 2, warm: 1 }, party: [keeper,guest('rabbit','토끼'),guest('cook','요리사'),guest('courier','배달부')] },
  warmThree: { counts: { ember: 0, wall: 1, step: 0, warm: 3 }, party: [keeper,guest('bathkeeper','목욕탕지기'),guest('cook','요리사'),guest('guide','안내인')] },
};
const comparison = document.querySelector('#comparison');
const team = document.querySelector('#team');
const gray = document.querySelector('#gray');
const iconPath = (id, count) => art + 'production/ui/synergy/synergy_' + id + '_' + (count < 2 ? 0 : Math.min(3,count)) + '.png';
const image = (id, count) => '<img alt="" src="' + iconPath(id,count) + '">';
comparison.innerHTML = Object.entries(themes).map(([id,name]) => '<tr><th scope="row">' + name + '</th>' +
  [0,2,3].map(count => '<td>' + image(id,count) + '</td>').join('') + '</tr>').join('');

function showSynergies() {
  const { counts, party } = options[team.value];
  renderBattle({ ...scenes.first, chips: [] }, party);
  for (const screen of screens) {
    const chips = screen.querySelector('.synergy');
    chips.setAttribute('aria-label','시너지 단계 시각 비교');
    chips.innerHTML = Object.entries(themes).map(([id,name]) => {
      const count = counts[id];
      const stage = count < 2 ? 'inactive' : count >= 3 ? 'maximum' : '';
      return '<span class="chip theme-chip ' + stage + '">' + image(id,count) + name +
        '<span class="count">' + count + '명</span></span>';
    }).join('');
  }
}
team.addEventListener('change',showSynergies);
gray.addEventListener('click',() => {
  const on = gray.getAttribute('aria-pressed') !== 'true';
  gray.setAttribute('aria-pressed',on);
  [comparison.closest('table'),...screens].forEach(el => el.classList.toggle('mono',on));
});
showSynergies();
