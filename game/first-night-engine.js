/* First-night prototype. The simulation uses logical board coordinates. */
const FIRST_NIGHT = (() => {
  const { origin, columnStep, rowStep, path } = INN_BOARD_V1;
  const cells = new Map();
  for (let row = 0; row < 3; row++) {
    for (let column = 0; column < 4; column++) {
      const id = String.fromCharCode(65 + column) + (row + 1);
      const [x, y] = origin.map((n, axis) =>
        n + column * columnStep[axis] + row * rowStep[axis]);
      cells.set(id, { x, y });
    }
  }

  const segments = path.slice(1).map(([x, y], i) => {
    const [startX, startY] = path[i];
    const dx = x - startX;
    const dy = y - startY;
    return { startX, startY, dx, dy, length: Math.hypot(dx, dy) };
  });
  const pathLength = segments.reduce((total, segment) => total + segment.length, 0);
  const destination = { x: path.at(-1)[0], y: path.at(-1)[1] };
  const defenders = {
    dragon: { name: '잠꾸러기 용', range: 174, damage: 21, interval: .88, splash: 53, windup: .26, flight: .29 },
    giant: { name: '서리 거인', range: 168, slow: .53 }
  };
  const wave = { count: 7, hp: 42, speed: 96, gap: 1.18, windup: .85, durability: 4 };

  function pathPosition(progress) {
    for (const segment of segments) {
      if (progress <= segment.length) {
        return {
          x: segment.startX + segment.dx * progress / segment.length,
          y: segment.startY + segment.dy * progress / segment.length
        };
      }
      progress -= segment.length;
    }
    return destination;
  }

  function create(placement) {
    const units = Object.keys(defenders).map(type => {
      const cell = placement[type];
      if (!cells.has(cell)) throw new Error('Place both defenders in valid cells.');
      return { type, cell, ...cells.get(cell), cooldown: 0, kills: 0, cast: 0, recoil: 0, facing: 1, target: null };
    });
    if (units[0].cell === units[1].cell) throw new Error('A cell can hold one defender.');
    return {
      state: 'running', units, enemies: [], effects: [], shots: [], elapsed: 0,
      nextSpawn: .35, spawned: 0, killed: 0, leaked: 0, slowed: 0, durability: wave.durability
    };
  }

  const distanceSquared = (a, b) => (a.x - b.x) ** 2 + (a.y - b.y) ** 2;

  function effect(battle, type, to, duration, damage) {
    battle.effects.push({ type, to, duration, remaining: duration, damage });
  }

  function launch(battle, unit, target, spec) {
    const from = { x: unit.x + unit.facing * 62, y: unit.y - 45 };
    const to = { x: target.x, y: target.y - 15 };
    const flight = { type: 'fire', from, to,
      duration: spec.flight, remaining: spec.flight };
    battle.shots.push({ flight, target, unit });
    unit.recoil = spec.flight + .11;
  }

  function advanceShots(battle, dt) {
    for (const shot of battle.shots) {
      const { flight, target, unit } = shot;
      flight.remaining -= dt;
      if (target.hp > 0) {
        flight.to.x = target.x;
        flight.to.y = target.y - 15;
      }
      if (flight.remaining > 0) continue;

      const spec = defenders[unit.type];
      for (const slime of battle.enemies) {
        if (slime.hp <= 0) continue;
        const atCenter = slime === target;
        const center = { x: flight.to.x, y: flight.to.y + 15 };
        if (!atCenter && (!spec.splash || distanceSquared(center, slime) > spec.splash ** 2)) continue;
        slime.hp = Math.max(0, slime.hp - spec.damage);
        slime.flash = .14;
        effect(battle, flight.type + 'Hit', { x: slime.x, y: slime.y - 15 }, .31, spec.damage);
        if (!slime.hp) {
          battle.killed++;
          unit.kills++;
          effect(battle, 'slime', { x: slime.x, y: slime.y - 12 }, .41);
        }
      }
    }
    battle.shots = battle.shots.filter(shot => shot.flight.remaining > 0);
  }

  function attack(battle, unit, dt) {
    const spec = defenders[unit.type];
    unit.cooldown = Math.max(0, unit.cooldown - dt);
    unit.recoil = Math.max(0, unit.recoil - dt);
    if (unit.target) {
      unit.cast = Math.max(0, unit.cast - dt);
      if (unit.cast > 0) return;
      if (unit.target.hp > 0) launch(battle, unit, unit.target, spec);
      else unit.cooldown = 0;
      unit.target = null;
      return;
    }
    if (unit.cooldown > 0) return;

    for (const slime of battle.enemies) {
      if (slime.hp <= 0 || distanceSquared(unit, slime) > spec.range ** 2) continue;
      if (!unit.target || slime.progress > unit.target.progress) unit.target = slime;
    }
    if (!unit.target) return;

    unit.facing = unit.target.x < unit.x ? -1 : 1;
    unit.cast = spec.windup;
    unit.cooldown = spec.interval;
  }

  function step(battle, dt) {
    if (battle.state !== 'running') return;
    battle.elapsed += dt;
    for (const effect of battle.effects) effect.remaining -= dt;
    battle.effects = battle.effects.filter(effect => effect.remaining > 0);

    while (battle.spawned < wave.count && battle.elapsed >= battle.nextSpawn) {
      battle.enemies.push({
        id: ++battle.spawned, progress: 0, hp: wave.hp, warning: null,
        flash: 0, ...pathPosition(0)
      });
      battle.nextSpawn += wave.gap;
    }

    const giant = battle.units.find(unit => unit.type === 'giant');
    const frost = defenders.giant;
    for (const slime of battle.enemies) {
      const covered = distanceSquared(giant, slime) <= frost.range ** 2;
      if (covered && !slime.slowed) {
        effect(battle, 'frost', { x: slime.x, y: slime.y + 3 }, .28);
        if (!slime.wasSlowed) { battle.slowed++; slime.wasSlowed = true; }
      }
      slime.slowed = covered;
      slime.flash = Math.max(0, slime.flash - dt);
      if (slime.warning !== null) {
        slime.warning -= dt;
        continue;
      }
      slime.progress = Math.min(pathLength, slime.progress + dt * wave.speed * (covered ? frost.slow : 1));
      Object.assign(slime, pathPosition(slime.progress));
      if (slime.progress === pathLength) slime.warning = wave.windup;
    }

    advanceShots(battle, dt);
    attack(battle, battle.units.find(unit => unit.type === 'dragon'), dt);

    for (const slime of battle.enemies) {
      if (slime.hp <= 0 || slime.warning === null || slime.warning > 0) continue;
      slime.hp = 0;
      battle.leaked++;
      battle.durability--;
      effect(battle, 'lamp', { x: destination.x, y: destination.y - 24 }, .48);
      if (!battle.durability) break;
    }
    battle.enemies = battle.enemies.filter(slime => slime.hp > 0);

    if (!battle.durability) battle.state = 'lost';
    else if (battle.killed + battle.leaked === wave.count) battle.state = 'won';
  }

  return { cells, defenders, wave, create, step, destination };
})();
