/* A reproducible comparison: only the guide's slot changes. */
const GUEST_PRACTICE = (() => {
  const { cells, distance, near } = GUEST_ROSTER;
  const rules = { lamp:145, hunt:253, dragon:164 };
  const positions = { bright:'D2', restless:'B3' };
  const source=INN_BOARD_V1.path.slice(1);
  const segments=source.slice(1).map(([x,y],i)=>{
    const [sx,sy]=source[i], dx=x-sx,dy=y-sy;
    return {sx,sy,dx,dy,length:Math.hypot(dx,dy)};
  });
  const length=segments.reduce((sum,s)=>sum+s.length,0);
  function at(s) {
    for(const line of segments) {
      if (s<=line.length) return {x:line.sx+line.dx*s/line.length,y:line.sy+line.dy*s/line.length};
      s-=line.length;
    }
    const [x,y]=source.at(-1);
    return {x,y};
  }
  function create(mode) {
    if (!positions[mode]) throw Error('Unknown practice arrangement');
    const actors=[
      {id:'hunt',slot:'C2'},
      {id:'dragon',slot:'C3'},
      {id:'guide',slot:positions[mode]}
    ].map(actor=>({...actor,...cells.get(actor.slot),attackClock:0,cast:0,recoil:0,facing:1,target:null}));
    const [hunt,dragon,guide]=actors;
    return {mode,actors,hunt,dragon,guide,bothered:near(dragon,guide),t:0,enemies:[],projectiles:[],bursts:[],
      killed:0,revealed:0,shots:0,fire:0,escaped:0,spawned:0,done:false};
  }
  function step(run,dt) {
    if(run.done) return;
    run.t+=dt;
    while(run.spawned<4 && run.t>=.4+run.spawned*1.33){
      const index=run.spawned++;
      run.enemies.push({mist:index%2===0,progress:0,hp:index%2===0?24:55,revealed:false,visible:false,...at(0)});
    }
    for(const enemy of run.enemies){
      enemy.progress=Math.min(length,enemy.progress+dt*117);
      Object.assign(enemy,at(enemy.progress));
      enemy.visible=!enemy.mist || distance(run.guide,enemy)<=rules.lamp;
      if(enemy.mist && enemy.visible && !enemy.revealed){enemy.revealed=true;run.revealed++;}
    }
    for(const projectile of run.projectiles){
      projectile.remaining-=dt;
      const {target,type}=projectile;
      if(target.hp>0) projectile.to={x:target.x,y:target.y-15};
      if(projectile.remaining>0 || target.hp<=0)continue;
      target.hp=Math.max(0,target.hp-24);
      if(!target.hp)run.killed++;
      run.bursts.push({type:type==='fire'?'fireHit':'boltHit',to:{x:target.x,y:target.y-15},remaining:.4,duration:.4});
    }
    run.projectiles=run.projectiles.filter(p=>p.remaining>0);
    for(const unit of [run.hunt,run.dragon]){
      if(unit.id==='dragon' && run.bothered)continue;
      unit.attackClock=Math.max(0,unit.attackClock-dt);
      unit.recoil=Math.max(0,unit.recoil-dt);
      if(unit.target){
        unit.cast-=dt;
        if(unit.cast>0)continue;
        if(unit.target.hp>0){
          const type=unit.id==='hunt'?'bolt':'fire', duration=type==='bolt'?.22:.31;
          run.projectiles.push({type,duration,remaining:duration,target:unit.target,
            from:{x:unit.x+unit.facing*(type==='bolt'?28:50),y:unit.y-42},
            to:{x:unit.target.x,y:unit.target.y-15}});
          unit.recoil=.32;
          if(type==='bolt')run.shots++; else run.fire++;
        }
        unit.target=null;
        continue;
      }
      if(unit.attackClock>0)continue;
      const candidates=run.enemies.filter(enemy=>enemy.hp>0 && enemy.visible && distance(unit,enemy)<=rules[unit.id]);
      // The illuminated scout is the practice hunter's priority.
      const target=candidates.sort((a,b)=>(unit.id==='hunt'?Number(b.mist)-Number(a.mist):0)||b.progress-a.progress)[0];
      if(!target)continue;
      unit.target=target;
      unit.facing=target.x<unit.x?-1:1;
      unit.cast=unit.id==='hunt'?.27:.31;
      unit.attackClock=unit.id==='hunt'?1.11:1.12;
    }
    for(const enemy of run.enemies)if(enemy.hp>0 && enemy.progress>=length){enemy.hp=0;run.escaped++;}
    run.enemies=run.enemies.filter(enemy=>enemy.hp>0);
    for(const effect of run.bursts)effect.remaining-=dt;
    run.bursts=run.bursts.filter(effect=>effect.remaining>0);
    if(run.spawned===4&&!run.enemies.length&&!run.bursts.length&&!run.projectiles.length)run.done=true;
  }
  return { create, step, rules };
})();
