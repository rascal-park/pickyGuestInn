const basicTextures = { atk_tailor_hit:[64,64], atk_dragon:[48,24], atk_dragon_hit:[48,48] };
const basicWhen = { thrust:470, launch:760, impact:1200 };
const basicEvents = [
  { time:150, kind:'tailor', label:'재단사 · 짧게 접근' },
  { time:basicWhen.thrust, kind:'tailor', label:'재단사 · 바늘 찌르기' },
  { time:basicWhen.launch, kind:'dragon', label:'용 · 작은 불꽃 발사' },
  { time:basicWhen.impact, kind:'dragon', label:'용 · 불똥이 튀며 명중' },
];

function basicState(t) {
  const needle = enabled('tailor'), bolt = enabled('dragon');
  const meleeHit = needle && t >= basicWhen.thrust, rangedHit = bolt && t >= basicWhen.impact;
  const tailorPose = !needle || t < 150 || t >= 870 ? 'idle_0' : t < 345 ? 'walk_0' :
    t < basicWhen.thrust ? 'attack_0' : t < 590 ? 'attack_2' : t < 660 ? 'attack_3' : 'walk_1';
  const dragonPose = !bolt || t < 560 || t >= 1110 ? 'idle_0' : t < 670 ? 'attack_0' :
    t < 910 ? 'attack_1' : 'attack_3';
  const members = [
    { ...keeper, shield:0, statuses:[] },
    { ...hunter, hp:52, shield:0, statuses:[] },
    { ...tailor, mana:34 + (meleeHit ? 10 : 0), statuses:[], pose:tailorPose },
    { ...dragon, mana:36 + (bolt && t >= basicWhen.launch ? 10 : 0), bond:false, pose:dragonPose },
  ];
  const enemy = {
    id:'slime', maxHp:64, hp:64 - (meleeHit ? 6 : 0) - (rangedHit ? 12 : 0),
    pose:(meleeHit && t < basicWhen.thrust+160) || (rangedHit && t < basicWhen.impact+160) ? 'hit_0' : 'idle_0',
  };
  return { members, scene:{ night:1, room:'슬라임방', background:'slime', formation:allPositions, enemyPosition:foePosition, enemy, chips:[] } };
}

function drawBasics(context, field, t, still) {
  const p = allPositions[2];
  const clamp = n => Math.min(1,Math.max(0,n));
  const positionAt = (from,to,fraction) => from + (to-from)*fraction;
  const progress = t < basicWhen.thrust ? clamp((t-150)/260) : 1-clamp((t-645)/225);
  const actor = field.querySelectorAll('.fx-actors .combatant')[2];
  if (actor && enabled('tailor') && !still) {
    actor.style.setProperty('--x',positionAt(p.x,foePosition.x-11,progress) + '%');
    actor.style.setProperty('--y',positionAt(p.y,foePosition.y-1,progress) + '%');
  }
  const feet = sourcePoint(field,foePosition,100,100,50,100);
  const target = { x:feet.x-15,y:feet.y-39 };
  const normalFrame = (started, duration) => still ? 2 : Math.floor((t-started)/duration*6);
  if (enabled('tailor') && t >= basicWhen.thrust && t < basicWhen.thrust+240) {
    drawSheet(context,'atk_tailor_hit',normalFrame(basicWhen.thrust,240),target.x,target.y,45,45,40/64,26/64);
  }
  if (!enabled('dragon')) return;
  if (!still && t >= basicWhen.launch && t < basicWhen.impact) {
    const from = sourcePoint(field,allPositions[3],471,465,365,77);
    const phase = clamp((t-basicWhen.launch)/(basicWhen.impact-basicWhen.launch));
    const x = positionAt(from.x,target.x,phase);
    const y = positionAt(from.y,target.y,phase) - 12*Math.sin(phase*Math.PI);
    const angle = Math.atan2(target.y-from.y-12*Math.PI*Math.cos(phase*Math.PI),target.x-from.x);
    drawSheet(context,'atk_dragon',Math.floor((t-basicWhen.launch)/42)%6,x,y,37,19,46/48,.5,angle);
  }
  if (t >= basicWhen.impact && t < basicWhen.impact+250) {
    drawSheet(context,'atk_dragon_hit',normalFrame(basicWhen.impact,250),target.x,target.y,33,33);
  }
}
