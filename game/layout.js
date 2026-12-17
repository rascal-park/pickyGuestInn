// 좌표 단일 출처(초안). 기준 해상도 1344x756 (assets/raw/inn-interior.png).
// 그림, 클릭, 인접 판정, 몬스터 경로가 모두 이 파일만 읽는다. 외부 통신 없음.
const LAYOUT = (() => {
  const W = 1344, H = 756, COLS = 4, ROWS = 3;
  // 배치 영역(평행사변형): Bk=뒤 모서리, Rt=오른쪽, A=왼쪽
  const Bk = { x: 600, y: 330 }, Rt = { x: 1110, y: 440 }, A = { x: 190, y: 490 };
  const cells = [];
  for (let r = 0; r < ROWS; r++) for (let c = 0; c < COLS; c++) {
    const s = (c + 0.5) / COLS, t = (r + 0.5) / ROWS;
    cells.push({ id: r * COLS + c, c, r,
      x: Math.round(Bk.x + s * (Rt.x - Bk.x) + t * (A.x - Bk.x)),
      y: Math.round(Bk.y + s * (Rt.y - Bk.y) + t * (A.y - Bk.y)) });
  }
  // 인접: 상하좌우(엔진 규칙 유지). 화면상 가까움과 별개로 격자 기준.
  const neighbors = id => {
    const { c, r } = cells[id], o = [];
    if (c > 0) o.push(id - 1); if (c < COLS - 1) o.push(id + 1);
    if (r > 0) o.push(id - COLS); if (r < ROWS - 1) o.push(id + COLS);
    return o;
  };
  // 몬스터 경로: 중심선 + 폭. 준비 화면 화살표와 실제 이동이 같은 배열을 읽는다. (초안: 스크린샷 검수 필요)
  const PATH = { width: 56, points: [
    { x: 650, y: 740 }, { x: 960, y: 665 }, { x: 1210, y: 520 }, { x: 1120, y: 360 }, { x: 900, y: 345 } ] };
  const DEFENSE = { x: 900, y: 345 }; // 카운터 앞 방어선
  return { W, H, COLS, ROWS, cells, neighbors, PATH, DEFENSE, ASSET_DIR: "../assets/raw/" };
})();
