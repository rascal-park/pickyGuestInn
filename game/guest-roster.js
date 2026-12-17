/* Guest data shared by the illustrated codex and the playable practice room. */
const GUEST_ROSTER = (() => {
  const art = '../assets/concepts/guest-roster-v3/';
  const previous = '../assets/concepts/guest-roster-v2/';
  const paired = '../assets/concepts/guest-roster-v4/';
  const folder = { hunt:previous, guide:paired, giant:art, bard:art, dragon:paired, rabbit:paired };
  const guests = {
    hunt: { name:'길숲 사냥꾼', role:'원거리 방어', color:'#a8ddb9',
      copy:'숲길에서 돌아온 사냥꾼. 구조 신호로 밝혀진 표적도 놓치지 않는다.',
      skill:'정밀 사격', ability:'조준 후 쇠뇌를 발사한다. 드러난 안개 적도 공격한다.',
      partner:'해골 안내원의 빛이 숨은 적을 드러내면 사격할 수 있다.',
      caution:'숨은 적은 직접 표적으로 삼을 수 없다.',
      motion:'준비 → 장전 → 조준 → 발사', height:108, frames:[0,1,2,3,0] },
    guide: { name:'해골 안내원', role:'탐지 지원', color:'#f8d395',
      copy:'남색 망토와 청록색 목도리를 두른 밤길 안내원. 길을 잃은 손님에게 둥근 황동 등불을 들어 보인다.',
      skill:'길잡이 등불', ability:'등불을 들어 범위 안의 안개 적을 드러낸다.',
      partner:'사냥꾼이 드러난 적을 조준할 수 있게 해 준다.',
      caution:'용과 상하좌우로 이웃하면 불빛 때문에 용의 불숨결이 멈춘다.',
      motion:'대기 → 들어 올리기 → 비추기 → 거두기', height:112, frames:[0,1,2,2,3,0] },
    giant: { name:'서리 거인', role:'범위 감속', color:'#a9e4fa',
      copy:'긴 은빛 머리를 땋은 빙벽의 여전사. 얼음 장갑을 낀 큰 손으로 여관의 작은 물건을 조심스럽게 다룬다.',
      skill:'빙하 강타', ability:'주먹을 들어 바닥을 내려치고, 가까운 통로의 이동을 느리게 한다.',
      partner:'용과 사거리가 겹치면 적이 불숨결 범위에 더 오래 머문다.',
      caution:'통로에서 떨어지면 서리가 적에게 닿지 않는다.',
      motion:'대기 → 힘 모으기 → 내려치기 → 회복', height:129, frames:[0,1,2,3,0] },
    bard: { name:'유령 악사', role:'공격 보조', color:'#d2b8f2',
      copy:'길손의 이야기를 노래로 남기는 여성 악사. 민트빛 꼬리와 황금 깃털 모자 사이로 오래된 류트가 보인다.',
      skill:'사냥꾼의 박자', ability:'이웃한 길숲 사냥꾼의 장전을 돕는 지원 능력.',
      partner:'사냥꾼 옆에서 사격과 장전의 간격을 줄이는 조합 후보.',
      caution:'용 옆에서 연주하면 소음 때문에 조용한 휴식이 깨진다.',
      motion:'대기 → 준비 → 류트 연주 → 회복', height:105, frames:[0,1,2,3,2,0] },
    dragon: { name:'잠꾸러기 아기용', role:'범위 공격', color:'#ffbd85',
      copy:'세이지색 목수건을 두른 꿀빛 아기용. 여관의 불빛은 좋아하지만 잠자리는 어둡고 조용해야 한다.',
      skill:'불숨결', ability:'숨을 들이마시고 가까운 적 무리에게 불을 뿜는다.',
      partner:'서리 거인이 늦춘 적에게 불숨결을 여러 번 맞힐 수 있다.',
      caution:'안내원의 밝은 불빛이나 악사의 연주를 바로 옆에서 견디기 어렵다.',
      motion:'대기 → 들숨 → 불숨결 → 회복', height:79, frames:[0,1,2,3,0] },
    rabbit: { name:'토끼 약초사', role:'전투 후 수리', color:'#cfe3a8',
      copy:'올리브색 후드와 허브 가방을 멘 약초사. 전투가 끝나면 상한 등불 받침과 나무 바닥을 살핀다.',
      skill:'새벽 손질', ability:'방어 성공 후 최대 내구도를 넘지 않는 범위에서 여관을 수리한다는 기획안.',
      partner:'공격 조합을 완성한 뒤 남는 자리에서 다음 밤의 내구도를 돕는다.',
      caution:'전투 중에는 직접 적을 공격하지 않는다.',
      motion:'내딛기 → 교차 → 반대발 내딛기 → 교차', height:106, frames:[0,1,2,3] }
  };
  const cells = new Map();
  for(let row=0;row<3;row++) for(let col=0;col<4;col++){
    const [x,y]=INN_BOARD_V1.origin.map((v,i)=>v+col*INN_BOARD_V1.columnStep[i]+row*INN_BOARD_V1.rowStep[i]);
    cells.set(String.fromCharCode(65+col)+(row+1),{x,y,col,row});
  }
  const distance=(a,b)=>Math.hypot(a.x-b.x,a.y-b.y);
  const near=(a,b)=>Math.abs(a.col-b.col)+Math.abs(a.row-b.row)===1;
  const sheetPath=key=>folder[key]+'sprites/'+key+'.png';
  const illustrated='../assets/concepts/guest-roster-v6/';
  const portraitPath=key=>(key==='guide'?'../assets/concepts/guest-roster-v5/':(key==='dragon'||key==='rabbit')?illustrated:folder[key])+'portraits/'+key+'.png';
  return { guests, cells, distance, near, sheetPath, portraitPath };
})();
