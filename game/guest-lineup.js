(() => {
  const {guests,sheetPath,portraitPath}=GUEST_ROSTER;
  const {baseHeight,draw}=GUEST_PIXEL_STYLE;
  const keys=Object.keys(guests);
  const ctx=document.getElementById('lineup').getContext('2d');
  const labels=document.getElementById('lineup-labels');
  const portraits=document.getElementById('lineup-portraits');
  const idle=document.getElementById('idle'),action=document.getElementById('action');
  const sheets=new Map();
  const pitch=ctx.canvas.width/keys.length;
  const ground=130;
  let isAction=false;

  function render(){
    ctx.fillStyle='#282233';ctx.fillRect(0,0,ctx.canvas.width,ctx.canvas.height);
    for(let i=0;i<keys.length;i++){
      const x=i*pitch;
      if(i%2){ctx.fillStyle='#302739';ctx.fillRect(x,0,pitch,ctx.canvas.height);}
      if(i){ctx.fillStyle='#41364a';ctx.fillRect(x,8,1,ctx.canvas.height-17);}
    }
    ctx.fillStyle='#ac8a6a';ctx.fillRect(0,ground,ctx.canvas.width,1);
    ctx.fillStyle='#624c48';ctx.fillRect(0,ground+20,ctx.canvas.width,1);
    keys.forEach((key,i)=>{
      const sheet=sheets.get(key);
      if(sheet) draw(ctx,sheet,key,isAction?2:0,i*pitch+pitch/2,ground);
    });
  }

  for(const key of keys){
    const name=guests[key].name;
    const item=document.createElement('li'), height=document.createElement('span');
    item.textContent=name;height.textContent=baseHeight[key]+' px';item.append(height);labels.append(item);
    const link=document.createElement('a'), image=document.createElement('img');
    link.href=portraitPath(key);link.setAttribute('aria-label',name+' 일러스트 원본 열기');
    image.src=link.href;image.alt=name+' 도감 일러스트';link.append(image);portraits.append(link);
    const sprite=new Image();
    sprite.addEventListener('load',render);
    sheets.set(key,{image:sprite,poses:GUEST_FRAMES[key]});
    sprite.src=sheetPath(key);
  }
  function mode(next){
    isAction=next;idle.setAttribute('aria-pressed',String(!next));action.setAttribute('aria-pressed',String(next));render();
  }
  idle.addEventListener('click',()=>mode(false));action.addEventListener('click',()=>mode(true));
  render();
})();
