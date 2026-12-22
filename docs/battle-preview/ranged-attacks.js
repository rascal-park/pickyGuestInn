const roster = [
  { id:'librarian', name:'사서', shot:'먹물 책장', hit:'먹물 얼룩', frame:[455,428], tip:[329,127], release:1, size:[42,22] },
  { id:'clockmaker', name:'시계공', shot:'황동 톱니', hit:'금속 불꽃', frame:[425,417], tip:[326,142], release:2, size:[37,22] },
  { id:'bard', name:'음유시인', shot:'류트 음표', hit:'짧은 소리 물결', frame:[455,453], tip:[305,234], release:1, size:[39,22] },
  { id:'courier', name:'배달부', shot:'봉인된 편지', hit:'종이와 밀랍 조각', frame:[439,416], tip:[307,112], release:2, size:[42,22] },
  { id:'rabbit', name:'토끼', shot:'달빛 조각', hit:'부서지는 달빛', frame:[388,409], tip:[333,204], release:2, size:[39,22] },
  { id:'guide', name:'안내인', shot:'등불빛 한 점', hit:'푸른 빛 번짐', frame:[504,431], tip:[442,135], release:2, size:[40,22] },
  { id:'ferryman', name:'뱃사공', shot:'노 끝 물살', hit:'물보라', frame:[463,478], tip:[333,408], release:2, size:[43,22] },
];
const controlsRanged = Object.fromEntries(['guest','play','reset','speed','still','seek','time','feedback'].map(id => [id,document.getElementById(id)]));
const pathOf = (id, hit = false) => art + 'test/fx/ranged-attacks/fx_atk_' + id + (hit ? '_hit' : '') + '@2x.png';
const shotTime = 440;
const hitTime = 960;
const clipLength = 1940;
const effectLength = 250;
const placements = [
  { x:290/844*100,y:35.2,size:106,depth:120 }, { x:246/844*100,y:4.8,size:98,depth:196 },
  { x:176/844*100,y:46.4,size:108,depth:92 }, { x:112/844*100,y:16,size:108,depth:168 },
];
const foeSpot = { x:74,y:5,size:125,depth:30 };
const spriteCache = new Map();
const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
let clock = 0;
let rate = 2;
let rendering = false;
let request = 0;
let lastFrame;
let viewKey = '';

for (const guest of roster) {
  controlsRanged.guest.add(new Option(guest.name,guest.id));
  const textures = [false,true].map(hit => {
    const image = new Image();
    image.addEventListener('load',paint);
    image.src = pathOf(guest.id,hit);
    return image;
  });
  spriteCache.set(guest.id,textures);
  for (const pose of ['attack_0','attack_1','attack_2','attack_3','idle_0']) {
    const image = new Image();
    image.src = art + 'characters/' + guest.id + '/cuts/' + pose + '.png';
  }
}
document.getElementById('attack-board').innerHTML = roster.map(guest => '<tr><th scope="row">' + guest.name + '</th>' +
  [false,true].map(hit => '<td><div class="sample' + (hit ? ' hit' : '') + '" style="--sheet:url(\'' +
    pathOf(guest.id,hit) + '\')"></div><span>' + (hit ? guest.hit : guest.shot) + '</span></td>').join('') + '</tr>').join('');

const length = () => (controlsRanged.guest.value === 'all' ? roster.length : 1) * clipLength;

function localScene() {
  const all = controlsRanged.guest.value === 'all';
  const index = all ? Math.min(roster.length-1,Math.floor(clock/clipLength)) : roster.findIndex(g => g.id === controlsRanged.guest.value);
  const time = Math.min(clipLength,all ? clock-index*clipLength : clock);
  return { guest:roster[index],time,index };
}

function drawFrame(ctx,image,sourceHeight,frame,x,y,width,height,anchorX,angle = 0) {
  if (!image.complete || !image.naturalWidth) return;
  ctx.save();
  ctx.translate(Math.round(x),Math.round(y));
  ctx.rotate(angle);
  ctx.drawImage(image,96*frame,0,96,sourceHeight*2,-width*anchorX,-height/2,width,height);
  ctx.restore();
}

function effect(screen,guest,t) {
  const field = screen.querySelector('.sprite-field');
  let canvas = field.querySelector('canvas');
  if (!canvas) {
    canvas = document.createElement('canvas');
    canvas.className = 'fx-canvas';
    canvas.setAttribute('aria-hidden','true');
    field.appendChild(canvas);
  }
  const width=field.clientWidth,height=field.clientHeight;
  if (canvas.width !== width || canvas.height !== height) {
    canvas.width=width;
    canvas.height=height;
  }
  const ctx=canvas.getContext('2d');
  ctx.imageSmoothingEnabled=false;
  ctx.clearRect(0,0,width,height);
  const still = reducedMotion.matches || controlsRanged.still.getAttribute('aria-pressed') === 'true';
  const p=placements[3], scale=p.size/Math.max(...guest.frame);
  const point={ x:width*p.x/100+(guest.tip[0]-guest.frame[0]/2)*scale,
    y:height*(1-p.y/100)-(guest.frame[1]-guest.tip[1])*scale };
  const target={ x:width*foeSpot.x/100-15,y:height*(1-foeSpot.y/100)-41 };
  const [shot,hit]=spriteCache.get(guest.id);
  if (!still && t>=shotTime && t<hitTime) {
    const k=(t-shotTime)/(hitTime-shotTime);
    const arc=guest.id === 'ferryman' ? 2 : 13;
    const dx=target.x-point.x,dy=target.y-point.y;
    drawFrame(ctx,shot,24,Math.floor((t-shotTime)/50)%6,
      point.x+dx*k,point.y+dy*k-arc*Math.sin(k*Math.PI),...guest.size,46/48,Math.atan2(dy-arc*Math.PI*Math.cos(k*Math.PI),dx));
  }
  if (t>=hitTime && t<hitTime+effectLength) {
    const frame = still ? 2 : Math.floor((t-hitTime)/effectLength*6);
    drawFrame(ctx,hit,48,frame,target.x,target.y,37,37,.5);
  }
}

function paint() {
  const { guest,time,index } = localScene();
  const hit = time >= hitTime;
  const pose = time < 180 || time >= 810 ? 'idle_0' : time < 315 ? 'attack_0' :
    time < shotTime ? 'attack_1' : time < shotTime+115 ? 'attack_'+guest.release : 'attack_3';
  const enemyPose = hit && time<hitTime+170 ? 'hit_0' : 'idle_0';
  const key=[guest.id,pose,hit,enemyPose,rate].join(':');
  if (key!==viewKey) {
    viewKey=key;
    speed=rate;
    const unit = { id:guest.id,name:guest.name,hp:67,maxHp:80,mana:time>=shotTime?34:24,maxMana:60,shield:0,statuses:[],pose };
    renderBattle({ night:1,room:'슬라임방',background:'slime',formation:placements,enemyPosition:foeSpot,
      enemy:{ id:'slime',hp:hit?52:64,maxHp:64,pose:enemyPose },chips:[] },
      [{...keeper,shield:0,statuses:[]},{...hunter,hp:60,statuses:[]},{...tailor,statuses:[]},unit]);
  }
  screens.forEach(screen=>effect(screen,guest,time));
  const phase = hit ? guest.hit : time>=shotTime ? guest.shot : '준비';
  const message = (controlsRanged.guest.value==='all' ? (index+1)+' / 7 · ' : '') + guest.name+' · '+phase;
  if (controlsRanged.feedback.textContent!==message) controlsRanged.feedback.textContent=message;
  controlsRanged.seek.value=clock;
  controlsRanged.time.value=(clock/1000).toFixed(2)+'초';
}

function play(on) {
  rendering=on;
  lastFrame=undefined;
  controlsRanged.play.textContent=on?'일시정지':'재생';
  controlsRanged.play.setAttribute('aria-pressed',on);
  if (on) request=requestAnimationFrame(tick);
  else cancelAnimationFrame(request);
}
function tick(now) {
  if (lastFrame!==undefined) clock=Math.min(length(),clock+(now-lastFrame)*rate);
  lastFrame=now;
  paint();
  if (clock<length()) request=requestAnimationFrame(tick);
  else play(false);
}
controlsRanged.play.addEventListener('click',()=>{
  if(clock>=length()) clock=0;
  play(!rendering);
  paint();
});
controlsRanged.reset.addEventListener('click',()=>{
  clock=0;
  paint();
  if(!rendering) play(true);
});
controlsRanged.guest.addEventListener('change',()=>{
  play(false);
  clock=0;
  controlsRanged.seek.max=length();
  paint();
});
controlsRanged.seek.addEventListener('input',()=>{
  play(false);
  clock=Number(controlsRanged.seek.value);
  paint();
});
controlsRanged.speed.addEventListener('click',()=>{
  rate=rate===2?1:2;
  controlsRanged.speed.setAttribute('aria-pressed',rate===2);
  controlsRanged.speed.textContent=rate+'배속';
  paint();
});
controlsRanged.still.addEventListener('click',()=>{
  const enabled=controlsRanged.still.getAttribute('aria-pressed')!=='true';
  controlsRanged.still.setAttribute('aria-pressed',enabled);
  paint();
});
window.addEventListener('resize',paint);
reducedMotion.addEventListener('change',paint);
paint();
