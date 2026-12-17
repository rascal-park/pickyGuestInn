/* Original pixel effects and camera loop for the prototype. */
const INN_ART = (() => {
  const palettes = {
    bolt: ['#334353','#526976','#87b5ba','#c0e2dc','#fff3ca'],
    fire: ['#642d45','#b84542','#ea7044','#ffc470','#fff0b8'],
    frost: ['#30455c','#4e8196','#84bed4','#bdedf8','#effdff'],
    slime: ['#253b39','#47724d','#79a854','#b3d279','#eef5a2'],
    lamp: ['#5f3446','#a54e4b','#de775a','#fac080','#fff0b8']
  };
  const clamp = value => Math.min(1, Math.max(0, value));
  const jitter = index => (Math.sin(index * 78.233 + 4.25) * 43758.5453) % 1 + 1;
  const seed = index => jitter(index) % 1;
  const mix = (a, b, t) => a + (b-a)*t;

  function pixel(ctx,x,y,size,color,alpha=1) {
    ctx.globalAlpha = clamp(alpha);
    ctx.fillStyle = color;
    ctx.fillRect(Math.round(x/2)*2,Math.round(y/2)*2,size,size);
  }

  function spark(ctx,x,y,r,color,alpha=1) {
    for (let i=-r; i<=r; i+=2) {
      pixel(ctx,x+i,y,2,color,alpha);
      pixel(ctx,x,y+i,2,color,alpha);
    }
  }

  function burst(ctx,x,y,age,palette,size,count) {
    for (let i=0; i<count; i++) {
      const angle = seed(i+12)*Math.PI*2;
      const travel = (6+seed(i+64)*size) * (1 - (1-age)**2);
      const dx = Math.cos(angle)*travel;
      const dy = Math.sin(angle)*travel*.68 + age**2*18;
      const side = 2+2*Math.floor((1-age)*(1+seed(i+91)*2));
      pixel(ctx,x+dx,y+dy,side,palette[(i%4)+1],1-age);
    }
    if (age < .34) {
      spark(ctx,x,y,12*(1-age),palette[4],1-age*2);
      spark(ctx,x-8,y+4,6,palette[3],1-age*2);
    }
  }

  function particles(ctx,e,lowMotion) {
    const t = clamp(1-e.remaining/e.duration);
    const to = e.to;
    const kind = e.type.replace(/Hit$/, '');
    const palette = palettes[kind] ?? palettes.lamp;
    ctx.save();
    if (e.type === 'bolt') {
      const {from,to} = e;
      const x=mix(from.x,to.x,t), y=mix(from.y,to.y,t);
      for(let i=0;i<12;i++){
        const p=Math.max(0,t-i*.017);
        pixel(ctx,mix(from.x,to.x,p),mix(from.y,to.y,p),i<4?4:2,palette[i<4?4:2],1-i*.07);
      }
      spark(ctx,x,y,4,palette[4],.88);
    } else if (e.type === 'fire') {
      const u = e.from;
      const dx = to.x-u.x, dy = to.y-u.y;
      const distance = Math.hypot(dx,dy) || 1;
      const nx = -dy/distance, ny = dx/distance;
      const head = 1 - (1-t)**1.22;
      const tail = Math.max(0,head-.52);
      const count = lowMotion ? 21 : 68;
      for (let i=0;i<count;i++) {
        const drift = seed(i+33);
        const along = mix(tail,head,drift);
        const spread = (seed(i+86)-.5)*(6+along*42);
        const wave = Math.sin(i*1.2+t*9)*Math.min(5,12*t);
        const rise = -Math.max(0,head-along)*19;
        const color = palette[drift>.84 ? 4 : i%4];
        const size = i%6===0 ? 6 : 2+2*(i%3===0);
        pixel(ctx,u.x+dx*along+nx*(spread+wave),u.y+dy*along+ny*(spread+wave)+rise,
          size,color,(.42+drift*.55)*Math.min(1,t*12+.2));
      }
      for (let i=0;i<10;i++) {
        const p = mix(tail,head,i/10);
        const offset = Math.sin(i+t*6)*3;
        pixel(ctx,u.x+dx*p+nx*offset,u.y+dy*p+ny*offset,4,palette[i>6?4:3],.67);
      }
      spark(ctx,mix(u.x,to.x,head),mix(u.y,to.y,head),4,palette[4],.75);
    } else {
      burst(ctx,to.x,to.y,t,palette,e.type==='lamp'?51:31,lowMotion?9:27);
      if (e.damage && t<.9) {
        ctx.globalAlpha = Math.min(1,(1-t)*2);
        ctx.font = 'bold 18px system-ui';
        ctx.textAlign = 'center';
        ctx.strokeStyle = '#322235';
        ctx.lineWidth = 4;
        const y = to.y - 18 - (lowMotion ? 0 : t*27);
        ctx.strokeText(e.damage,to.x,y);
        ctx.fillStyle = palette[4];
        ctx.fillText(e.damage,to.x,y);
      }
    }
    ctx.restore();
  }

  function cutout(ctx,art,x,y,w,h,{flip=false,angle=0,lift=0}={}) {
    if (!art.image.complete || !art.image.naturalWidth) return;
    ctx.save();
    ctx.translate(Math.round(x),Math.round(y-lift));
    ctx.scale(flip ? -1 : 1,1);
    ctx.rotate(angle);
    ctx.imageSmoothingEnabled=false;
    ctx.drawImage(art.image,...art.crop,-w/2,-h,w,h);
    ctx.restore();
  }

  function pose(ctx,sheet,index,x,y,height,flip=false) {
    if (!sheet.image.complete || !sheet.image.naturalWidth) return false;
    const frame = sheet.poses[index];
    const [sx,sy,sw,sh] = frame.crop;
    const scale=height/sheet.poses[0].crop[3];
    ctx.save();
    ctx.translate(Math.round(x),Math.round(y));
    if (flip) ctx.scale(-1,1);
    ctx.imageSmoothingEnabled=false;
    ctx.drawImage(sheet.image,sx,sy,sw,sh,-frame.anchor*scale,-sh*scale,sw*scale,sh*scale);
    ctx.restore();
    return true;
  }

  // Position a particle emitter from the same crop and baseline used to draw a cel.
  function posePoint(sheet,index,x,y,height,flip=false) {
    const frame=sheet.poses[index];
    if (!frame.point) return null;
    const scale=height/sheet.poses[0].crop[3];
    return {
      x:Math.round(x)+(frame.point[0]-frame.anchor)*scale*(flip?-1:1),
      y:Math.round(y)+(frame.point[1]-frame.crop[3])*scale
    };
  }

  return { particles, cutout, pose, posePoint, spark };
})();
