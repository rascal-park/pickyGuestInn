(() => {
  const { guests,sheetPath,portraitPath }=GUEST_ROSTER;
  const get=id=>document.getElementById(id);
  const canvases={ codex:get('codex-sprite').getContext('2d'), arena:get('arena').getContext('2d') };
  const sheets={};
  let current='hunt', view='', playing=!matchMedia('(prefers-reduced-motion: reduce)').matches, codexTime=0;
  let mode='bright', battle=GUEST_PRACTICE.create(mode), running=false, previous=null, accumulator=0, snapshot='';
  const load=path=>{const image=new Image();image.src=path;return image;};
  const floor=load('../assets/production/environment/inn-floor-clean-v1.png');
  const slime=load('../assets/production/battle/monsters/slime/slime_idle_01.png');
  const buttons={};
  const guestIds=Object.keys(guests);
  for(const [id,guest] of Object.entries(guests)){
    const poses=GUEST_FRAMES[id];
    sheets[id]={image:load(sheetPath(id)),poses};
    const button=document.createElement('button');
    const dot=document.createElement('i');
    dot.className='dot';
    button.type='button';button.className='guest-btn';button.style.setProperty('--guest-accent',guest.color);
    button.append(dot,guest.name);button.addEventListener('click',()=>selectGuest(id));
    get('guest-list').append(button);buttons[id]=button;
  }
  function selectGuest(id){
    current=id;codexTime=0;
    get('guest-count').textContent=(guestIds.indexOf(id)+1)+' / '+guestIds.length;
    const guest=guests[id], portrait=get('portrait');
    get('codex').style.setProperty('--guest-accent',guest.color);
    portrait.src=portraitPath(id);portrait.alt=guest.name+' 도감 일러스트';
    const fields={role:'role','guest-name':'name','guest-copy':'copy',skill:'skill',ability:'ability',
      partner:'partner',caution:'caution','motion-label':'motion'};
    for(const [field,key] of Object.entries(fields))get(field).textContent=guest[key];
    for(const [key,button] of Object.entries(buttons))button.setAttribute('aria-pressed',String(key===id));
    drawCodex();
  }
  for(const [button,direction] of [['guest-prev',-1],['guest-next',1]]) {
    get(button).addEventListener('click',()=>{
      const index=(guestIds.indexOf(current)+direction+guestIds.length)%guestIds.length;
      selectGuest(guestIds[index]);
    });
  }
  function drawCodex(){
    const ctx=canvases.codex, {width,height}=ctx.canvas, guest=guests[current];
    ctx.clearRect(0,0,width,height);
    ctx.save();
    ctx.strokeStyle=guest.color+'55';
    ctx.beginPath();ctx.ellipse(width/2,height-15,48,11,0,0,Math.PI*2);ctx.stroke();
    const index=guest.frames[Math.floor(codexTime*(current==='rabbit'?6:4))%guest.frames.length];
    GUEST_PIXEL_STYLE.draw(ctx,sheets[current],current,index,width/2,height-15);
    if(index===2 && current==='guide'){
      const light=GUEST_PIXEL_STYLE.point(sheets.guide,'guide',index,width/2,height-15);
      if(light){
        const halo=ctx.createRadialGradient(light.x,light.y,1,light.x,light.y,34);
        halo.addColorStop(0,'#ffe4a773');halo.addColorStop(1,'#ffe4a700');
        ctx.fillStyle=halo;ctx.fillRect(light.x-34,light.y-34,68,68);
        INN_ART.spark(ctx,light.x,light.y,5,'#ffeab8',.82);
      }
    }
    if(index===2 && current==='giant'){
      INN_ART.spark(ctx,133,126,9,'#c5efff',.75);
      INN_ART.spark(ctx,147,119,5,'#b4e0f8',.7);
    }
    if(index===2 && current==='bard'){
      ctx.fillStyle='#d9baf2';ctx.font='bold 15px system-ui';ctx.fillText('♪',137,62);
    }
    ctx.restore();
  }
  function updateMotionButton(){get('motion-toggle').textContent=playing?'일시정지':'모션 재생';}
  get('motion-toggle').addEventListener('click',()=>{playing=!playing;updateMotionButton();});
  get('open-art').addEventListener('click',()=>{get('art-full').src=portraitPath(current);get('art-full').alt=guests[current].name+' 원본 일러스트';get('art-dialog').showModal();});

  function setup(next){
    mode=next;battle=GUEST_PRACTICE.create(mode);running=false;accumulator=0;snapshot='';
    for(const key of ['bright','restless'])get(key).setAttribute('aria-pressed',String(key===mode));
    get('run').textContent='웨이브 시작';
    get('placement-info').textContent=battle.bothered
      ?'안내원 B3 · C3의 용과 이웃입니다. 밝은 등불 때문에 용의 불숨결이 멈춥니다.'
      :'안내원 D2 · 통로 쪽을 비춥니다. 안개 적이 드러나면 사냥꾼이 조준합니다.';
    get('outcome').textContent='안개 적 2마리와 일반 슬라임 2마리가 같은 길로 들어옵니다.';
    updateStats();drawArena();
  }
  for(const key of ['bright','restless'])get(key).addEventListener('click',()=>setup(key));
  get('run').addEventListener('click',()=>{
    if(running){running=false;get('run').textContent='계속하기';return;}
    if(battle.done)setup(mode);
    running=true;accumulator=0;get('run').textContent='일시정지';
    get('outcome').textContent='등불에 드러난 적과 두 손님의 공격을 살펴보세요.';
  });
  function updateStats(){
    const values=[battle.revealed,battle.shots,battle.fire,battle.escaped], next=values.join(',');
    if(snapshot===next)return;snapshot=next;
    ['reveal','hunt','fire','leak'].forEach((key,i)=>get('count-'+key).textContent=values[i]);
  }
  function drawArena(){
    const ctx=canvases.arena;
    ctx.fillStyle='#342833';ctx.fillRect(0,0,1344,756);
    if(floor.naturalWidth)ctx.drawImage(floor,0,0,1344,756);
    ctx.fillStyle='#231d3958';ctx.fillRect(0,0,1344,756);
    ctx.save();ctx.strokeStyle='#f5d6aa8c';ctx.lineWidth=3;ctx.setLineDash([10,10]);ctx.beginPath();
    INN_BOARD_V1.path.forEach(([x,y],i)=>i?ctx.lineTo(x,y):ctx.moveTo(x,y));ctx.stroke();ctx.restore();
    const guide=battle.guide, radius=GUEST_PRACTICE.rules.lamp;
    const glow=ctx.createRadialGradient(guide.x,guide.y-20,1,guide.x,guide.y,radius);
    glow.addColorStop(0,'#ffeab873');glow.addColorStop(1,'#ffeab800');
    ctx.fillStyle=glow;ctx.fillRect(guide.x-radius,guide.y-radius,radius*2,radius*2);
    ctx.beginPath();ctx.arc(guide.x,guide.y,radius,0,Math.PI*2);ctx.strokeStyle='#ffe4a77c';ctx.lineWidth=2;ctx.stroke();
    if(battle.bothered){
      ctx.beginPath();ctx.moveTo(guide.x,guide.y);ctx.lineTo(battle.dragon.x,battle.dragon.y);
      ctx.strokeStyle='#ff9a92';ctx.lineWidth=5;ctx.stroke();
    }
    const drawOrder=[...battle.enemies,...battle.actors].sort((a,b)=>a.y-b.y);
    for(const actor of drawOrder){
      const {id,x,y}=actor;
      if(!id){
        ctx.save();ctx.globalAlpha=actor.visible?1:.30;
        if(slime.naturalWidth)ctx.drawImage(slime,141,194,232,272,x-22,y-48,44,48);
        if(actor.mist){ctx.fillStyle=actor.visible?'#ffeeaf':'#bdd7eb';ctx.fillRect(x-12,y-47,24,5);}
        ctx.restore();continue;
      }
      let pose=0;
      if(id==='guide' && running)pose=battle.t<.4?1:2;
      if(id==='hunt')pose=actor.cast>0?(actor.cast>.13?1:2):actor.recoil>0?3:0;
      if(id==='dragon')pose=actor.cast>0?1:actor.recoil>.10?2:actor.recoil>0?3:0;
      GUEST_PIXEL_STYLE.draw(ctx,sheets[id],id,pose,x,y,2,actor.facing<0);
      if(id==='guide'){
        const light=GUEST_PIXEL_STYLE.point(sheets.guide,'guide',pose,x,y,2,actor.facing<0);
        if(light) INN_ART.spark(ctx,light.x,light.y,5,'#fff0b2',.8);
      }
      const text=id==='dragon'&&battle.bothered?'C3 · 불숨결 잠김':actor.slot+' · '+guests[id].name;
      ctx.font='700 19px system-ui';ctx.textAlign='center';const w=ctx.measureText(text).width+14;
      ctx.fillStyle='#211c2ced';ctx.fillRect(x-w/2,y+5,w,27);
      ctx.fillStyle=guests[id].color;ctx.fillText(text,x,y+25);
    }
    for(const shot of battle.projectiles){
      const unit=battle.dragon;
      const origin=shot.type==='fire' ? GUEST_PIXEL_STYLE.point(sheets.dragon,'dragon',2,unit.x,unit.y,2,unit.facing<0) : null;
      INN_ART.particles(ctx,{...shot,from:origin ?? shot.from},false);
    }
    for(const effect of battle.bursts) INN_ART.particles(ctx,effect,false);
  }
  function route(){
    view=location.hash==='#practice'?'practice':'codex';
    for(const key of ['codex','practice']){
      get(key).hidden=view!==key;
      const tab=get(key+'-tab');
      if(view===key)tab.setAttribute('aria-current','page');else tab.removeAttribute('aria-current');
    }
    if(view!=='practice'&&running){running=false;get('run').textContent='계속하기';}
  }
  function frame(now){
    const dt=previous===null?0:Math.min(.07,(now-previous)/1000);previous=now;
    if(view==='practice'){
      if(running){
        accumulator+=dt;
        while(accumulator>=1/60){GUEST_PRACTICE.step(battle,1/60);accumulator-=1/60;}
        updateStats();
        if(battle.done){running=false;get('run').textContent='같은 배치로 다시';
          get('outcome').textContent=battle.bothered
            ?'웨이브 종료. 이번 배치에서는 용이 불숨결을 쓰지 못했습니다.'
            :'웨이브 종료. 안개 적 탐지 수와 사냥꾼·용의 발사 횟수를 비교해 보세요.';}
      }
      drawArena();
    }else{
      if(playing)codexTime+=dt;
      drawCodex();
    }
    requestAnimationFrame(frame);
  }
  addEventListener('hashchange',route);
  selectGuest(current);setup(mode);route();updateMotionButton();requestAnimationFrame(frame);
})();
