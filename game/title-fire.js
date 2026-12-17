/* Hand-authored pixel cels. Only the lights move on the 960×540 title plate. */
const INN_TITLE_FIRE = (() => {
  const palette=['transparent','#974039','#df6a38','#ffa447','#ffd878','#fff1bc'];
  const hearth=[
    [
      '.....2.......','.....23......','....233......','....233..2...',
      '..2.234..3...','..23234.233..','..233344333..','..234454343..',
      '.23445554543.','.23445555443.','..234555443..','..123444321..'
    ],[
      '........2....','.......23....','.......233...','...2...233...',
      '...23.2334...','..233.2344.2.','..2333234433.','..2344344533.',
      '.23345454543.','.23445555443.','..234555443..','..123444321..'
    ],[
      '.............','..2..........','..23.....2...','..233...23...',
      '..233...233..','..234..2333..','..234..23433.','..2344234453.',
      '.23344544543.','.23445555443.','..234555443..','..123444321..'
    ],[
      '......2......','......23.....','.....233.....','.....233..2..',
      '....2334..3..','..2.2344.233.','..2333443333.','..2344553443.',
      '.23445554543.','.23445555443.','..234555443..','..123444321..'
    ]
  ];
  const wicks=[
    ['.3.','.4.','345','454','.4.'],
    ['..3','.34','.45','454','.4.'],
    ['3..','43.','543','454','.4.'],
    ['...','.3.','.4.','454','.4.']
  ];
  // Coordinates measured on the original title at 960×540. Each point is a wick base.
  const candles=[
    {x:312,y:351,size:1,phase:1.3},{x:726,y:324,size:1,phase:.45},
    {x:712,y:207,size:1,phase:.15},{x:728,y:207,size:1,phase:.74},
    {x:784,y:147,size:1,phase:1.1},{x:797,y:144,size:1,phase:.98},
    {x:822,y:144,size:1,phase:.28},{x:836,y:151,size:1,phase:1.72},
    {x:407,y:209,size:1,phase:.8},{x:505,y:164,size:1,phase:1.41},
    {x:599,y:131,size:1,phase:1.14},{x:861,y:179,size:1,phase:.34}
  ];
  function cel(ctx,rows,x,y,scale){
    const width=rows[0].length*scale;
    for(let row=0;row<rows.length;row++)for(let col=0;col<rows[row].length;col++){
      const color=rows[row][col];
      if(color==='.')continue;
      ctx.fillStyle=palette[Number(color)];
      ctx.fillRect(Math.round(x-width/2+col*scale),y-(rows.length-row)*scale,scale,scale);
    }
  }
  const motes=[
    [324,483,8,4,1.1],[352,468,7,8,5.2],[378,491,6,7,3.2],
    [424,470,9,5,7.1],[277,460,7,9,2.9],[310,501,4,5,1.8]
  ];
  const stars=[[730,19,0],[766,34,2.8],[799,8,5],[917,35,1.8],[900,61,3.5]];

  function atmosphere(ctx,time) {
    for(const [x,y,dx,dy,phase] of motes){
      const beat=Math.max(0,Math.sin(time*.63+phase));
      if(beat<.25)continue;
      const mx=Math.round(x+Math.sin(time*.34+phase)*dx);
      const my=Math.round(y+Math.cos(time*.47+phase)*dy);
      ctx.globalAlpha=beat*.23;
      ctx.fillStyle='#e5ac61';ctx.fillRect(mx-1,my-1,4,4);
      ctx.globalAlpha=beat*.74;
      ctx.fillStyle='#ffe0a1';ctx.fillRect(mx,my,2,2);
    }
    for(const [x,y,phase] of stars){
      const intensity=Math.max(0,Math.sin(time*.8+phase)-.35);
      ctx.globalAlpha=intensity*.56;ctx.fillStyle='#d0d8ff';ctx.fillRect(x,y,2,1);
    }
    ctx.globalAlpha=1;
  }

  function paint(ctx,time){
    ctx.clearRect(0,0,960,540);
    atmosphere(ctx,time);
    cel(ctx,hearth[Math.floor(time*7)%hearth.length],463,260,2);
    for(const wick of candles) {
      const row=Math.floor((time+wick.phase)*7)%wicks.length;
      cel(ctx,wicks[row],wick.x,wick.y,wick.size);
    }
    for(let i=0;i<3;i++){
      const age=(time*.62+i*.34)%1;
      ctx.globalAlpha=1-age;
      ctx.fillStyle=i===1?'#ffac48':'#ffe19a';
      ctx.fillRect(457+i*6+Math.round((i-1)*age*8),246-Math.floor(age*23),age<.33?2:1,2);
    }
    ctx.globalAlpha=1;
  }
  function start(){
    const stage=document.getElementById('title-screen');
    const canvas=document.getElementById('title-fire');
    const ctx=canvas.getContext('2d');
    let request=null,last=-1;
    function tick(now){
      request=null;
      if(stage.hidden || stage.dataset.still==='true' || document.hidden){
        ctx.clearRect(0,0,960,540);
        last=-1;
        return;
      }
      const frame=Math.floor(now/84);
      if(frame!==last){paint(ctx,now/1000);last=frame;}
      request=requestAnimationFrame(tick);
    }
    function sync(){
      if(request!==null){cancelAnimationFrame(request);request=null;}
      if(!stage.hidden && stage.dataset.still!=='true' && !document.hidden){
        paint(ctx,performance.now()/1000);
        request=requestAnimationFrame(tick);
      }else{
        ctx.clearRect(0,0,960,540);
        last=-1;
      }
    }
    new MutationObserver(sync).observe(stage,{attributes:true,attributeFilter:['hidden','data-still']});
    document.addEventListener('visibilitychange',sync);
    sync();
  }
  return { paint, start };
})();
INN_TITLE_FIRE.start();
