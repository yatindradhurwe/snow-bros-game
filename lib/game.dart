import 'dart:math';

const double ts = 32;
const int cols = 16, rows = 14;
const double gw = cols * ts, gh = rows * ts;
const int totalLevels = 30;

const worldNames = ['Frosted Pines', 'Crystal Caverns', 'Ember Peak'];

class Rng {
  int s;
  Rng(int seed) : s = (seed % 2147483646) + 1;
  double next() {
    s = (s * 16807) % 2147483647;
    return s / 2147483647;
  }
}

class Input {
  bool left = false, right = false, jump = false, fire = false;
}

class Body {
  double x, y, w, h, vx = 0, vy = 0;
  bool onGround = false;
  Body(this.x, this.y, this.w, this.h);
  double get cx => x + w / 2;
  double get cy => y + h / 2;
  bool overlaps(Body o, [double s = 0]) =>
      x + s < o.x + o.w - s && x + w - s > o.x + s && y + s < o.y + o.h - s && y + h - s > o.y + s;
}

class Player extends Body {
  int dir = 1, cool = 0, throwT = 0, inv = 0, deadT = 0, frenzy = 0, anim = 0;
  int speed = 0, power = 0, range = 0;
  bool alive = true, jumpHeld = false, walking = false;
  Player() : super(0, 0, 22, 28);
}

class Enemy extends Body {
  final String type; // imp, hopper, bat, cinder
  String state = 'spawn'; // spawn, live, dead
  int t = 0, snow = 0, decay = 0, encT = 0, bounces = 0, chain = 0, angry = 0, dir;
  int turnCD = 0, cd = 120;
  double hopT, roll = 0, spin = 0, baseY = 0;
  bool rolling = false, remove = false;
  Enemy(this.type, double x, double y, this.dir, this.hopT) : super(x, y, 24, type == 'bat' ? 20 : 24) {
    baseY = y;
  }
  bool get encased => snow >= 4 && !rolling;
}

class Shot {
  double x, y, vx, vy = 0, life, r;
  int pow, fall = 0;
  bool dead = false;
  Shot(this.x, this.y, this.vx, this.life, this.r, this.pow);
}

class Item extends Body {
  final String kind; // f0..f4 food, pRed pBlue pYellow pGreen potions
  int t = 0;
  bool dead = false;
  Item(double x, double y, this.kind) : super(x, y, 18, 18);
}

class Hazard {
  double x, y, vx, vy, g, r;
  final String kind; // fire, rock, shard
  int life;
  bool dead = false;
  Hazard(this.x, this.y, this.vx, this.vy, this.g, this.r, this.kind, [this.life = 400]);
}

class Particle {
  double x, y, vx, vy, r, g;
  int life, max;
  final int color;
  Particle(this.x, this.y, this.vx, this.vy, this.r, this.life, this.color, [this.g = 0.08]) : max = life;
}

class FloatText {
  double x, y;
  final String text;
  int t = 0;
  FloatText(this.x, this.y, this.text);
}

class Boss extends Body {
  final int kind;
  double hp, maxHp;
  int t = 0, flash = 0, dir = -1, deadT = 0;
  bool dead = false, gone = false;
  String mode = 'hover';
  double tx = 0, ty = 0;
  Boss(this.kind, double x, double y, double w, double h, this.maxHp)
      : hp = maxHp,
        super(x, y, w, h);
}

class Wraith {
  double x, y;
  int t = 0;
  Wraith(this.x, this.y);
}

class Game {
  String state = 'title'; // title select intro play clear paused gameover victory
  int level = 1, score = 0, lives = 3, nextLife = 50000, world = 0;
  int stateT = 0, levelT = 0, frame = 0, clearBonus = 0;
  int maxLevel = 1, best = 0;
  List<List<int>> grid = genLevel(1);
  final enemies = <Enemy>[];
  final shots = <Shot>[];
  final items = <Item>[];
  final hazards = <Hazard>[];
  final parts = <Particle>[];
  final texts = <FloatText>[];
  Boss? boss;
  Wraith? wraith;
  final p = Player();
  double shake = 0;
  int bgVersion = 0;
  void Function(String)? onSfx;
  void Function()? onSave;
  void Function(String)? onMusic;
  final R = Random();
  double r() => R.nextDouble();

  void sfx(String s) => onSfx?.call(s);

  int tileAt(int c, int r) {
    if (c < 0 || c >= cols) return 2;
    if (r < 0) return 0;
    if (r >= rows) return 2;
    return grid[r][c];
  }

  /// Moves a body with one-way platforms. Returns -1/1 when it hit a side wall.
  int moveBody(Body e, {bool noPlat = false}) {
    int wall = 0;
    e.x += e.vx;
    if (e.x < ts) {
      e.x = ts;
      wall = -1;
    } else if (e.x + e.w > gw - ts) {
      e.x = gw - ts - e.w;
      wall = 1;
    }
    e.onGround = false;
    if (e.vy >= 0) {
      final pb = e.y + e.h;
      e.y += e.vy;
      final nb = e.y + e.h;
      final r0 = ((pb - 0.5) / ts).floor() + 1, r1 = (nb / ts).floor();
      final c0 = ((e.x + 3) / ts).floor(), c1 = ((e.x + e.w - 4) / ts).floor();
      outer:
      for (var r = r0; r <= r1; r++) {
        for (var c = c0; c <= c1; c++) {
          final t = tileAt(c, r);
          if (t == 2 || (t == 1 && !noPlat)) {
            e.y = r * ts - e.h;
            e.vy = 0;
            e.onGround = true;
            break outer;
          }
        }
      }
    } else {
      e.y += e.vy;
      if (e.y < -40) {
        e.y = -40;
        e.vy = 0;
      }
    }
    return wall;
  }

  // ---------------------------------------------------------------- flow
  void newGame(int startLevel) {
    score = 0;
    lives = 3;
    nextLife = 50000;
    p.speed = p.power = p.range = 0;
    startLevel_(startLevel);
  }

  void startLevel_(int n) {
    level = n;
    world = (n - 1) ~/ 10;
    grid = genLevel(n);
    enemies.clear();
    shots.clear();
    items.clear();
    hazards.clear();
    texts.clear();
    parts.clear();
    boss = null;
    wraith = null;
    levelT = 0;
    if (n % 10 == 0) {
      boss = makeBoss(world);
    } else {
      spawnEnemies(n);
    }
    respawn(initial: true);
    state = 'intro';
    stateT = 0;
    bgVersion++;
    if (n > maxLevel) {
      maxLevel = n;
      onSave?.call();
    }
    onMusic?.call(n % 10 == 0 ? 'boss' : 'w$world');
    sfx('start');
  }

  void respawn({bool initial = false}) {
    p
      ..x = boss != null && boss!.kind != 1 ? ts + 24 : gw / 2 - p.w / 2
      ..y = gh - ts - p.h
      ..vx = 0
      ..vy = 0
      ..alive = true
      ..deadT = 0
      ..dir = 1
      ..inv = initial ? 60 : 150
      ..frenzy = 0;
    levelT = 0;
    wraith = null;
    hazards.clear();
  }

  void spawnEnemies(int n) {
    final rnd = Rng(n * 104729 + 7);
    final idx = (n - 1) % 10;
    final count = min(3 + idx ~/ 2 + world, 8);
    final spots = <List<int>>[];
    for (var r = 1; r < rows - 1; r++) {
      for (var c = 1; c < cols - 1; c++) {
        if (grid[r][c] == 1 && grid[r - 1][c] == 0) spots.add([c, r]);
      }
    }
    // shuffle deterministically
    for (var i = spots.length - 1; i > 0; i--) {
      final j = (rnd.next() * (i + 1)).floor();
      final t = spots[i];
      spots[i] = spots[j];
      spots[j] = t;
    }
    final pool = [
      idx < 2 ? ['imp'] : ['imp', 'imp', 'hopper'],
      ['imp', 'hopper', 'bat', 'imp', 'bat'],
      ['imp', 'hopper', 'bat', 'cinder', 'cinder'],
    ][world];
    final used = <List<int>>[];
    for (final s in spots) {
      if (used.length >= count) break;
      if (used.any((u) => u[1] == s[1] && (u[0] - s[0]).abs() < 3)) continue;
      used.add(s);
    }
    for (final s in used) {
      final type = pool[(rnd.next() * pool.length).floor()];
      final e = makeEnemy(type, s[0] * ts + 4, s[1] * ts - 24);
      if (type == 'bat') e.y -= 10;
      e.baseY = e.y;
      enemies.add(e);
    }
  }

  Enemy makeEnemy(String type, double x, double y) =>
      Enemy(type, x, y, r() < 0.5 ? -1 : 1, 40 + r() * 60);

  Boss makeBoss(int w) {
    switch (w) {
      case 0:
        return Boss(0, gw - ts - 84 - 8, gh - ts - 84, 84, 84, 80);
      case 1:
        return Boss(1, gw / 2 - 42, 56, 84, 64, 100);
      default:
        return Boss(2, gw - ts - 88 - 8, gh - ts - 96, 88, 96, 130);
    }
  }

  // ---------------------------------------------------------------- update
  void update(Input inp) {
    frame++;
    stateT++;
    if (shake > 0) shake = max(0, shake - 0.6);
    updateParticles();
    switch (state) {
      case 'intro':
        for (final e in enemies) {
          e.t++;
        }
        if (stateT > 80) {
          state = 'play';
          stateT = 0;
          for (final e in enemies) {
            e.state = 'live';
          }
        }
        break;
      case 'play':
        levelT++;
        updatePlayer(inp);
        updateShots();
        for (final e in enemies) {
          updateEnemy(e);
        }
        enemies.removeWhere((e) => e.remove);
        if (boss != null) updateBoss(boss!);
        updateHazards();
        updateItems();
        updateWraith();
        checkPlayerHits();
        final done = enemies.isEmpty && (boss == null || boss!.gone);
        if (done && p.alive && state == 'play') {
          state = 'clear';
          stateT = 0;
          clearBonus = max(0, (60 * 60 - levelT) ~/ 60) * 100;
          addScore(clearBonus);
          sfx('clear');
        }
        break;
      case 'clear':
        updatePlayer(inp);
        updateShots();
        updateItems();
        if (stateT > 170) {
          if (level >= totalLevels) {
            state = 'victory';
            stateT = 0;
            if (score > best) best = score;
            onSave?.call();
            onMusic?.call('w0');
          } else {
            startLevel_(level + 1);
          }
        }
        break;
      default:
        break;
    }
  }

  void addScore(int n, [double? x, double? y]) {
    score += n;
    if (x != null && y != null) texts.add(FloatText(x, y, '$n'));
    if (score >= nextLife) {
      nextLife += 50000;
      lives++;
      sfx('life');
      texts.add(FloatText(p.cx, p.y - 10, '1UP'));
    }
  }

  void burst(double x, double y, int n, int color, {double sp = 3, double size = 3, double g = 0.08}) {
    for (var i = 0; i < n; i++) {
      final a = r() * pi * 2, v = r() * sp;
      parts.add(Particle(x, y, cos(a) * v, sin(a) * v - 1, size * (0.5 + r()), 20 + (r() * 25).floor(), color, g));
    }
  }

  void updateParticles() {
    for (final q in parts) {
      q.x += q.vx;
      q.y += q.vy;
      q.vy += q.g;
      q.vx *= 0.97;
      q.life--;
    }
    parts.removeWhere((q) => q.life <= 0);
    if (parts.length > 400) parts.removeRange(0, parts.length - 400);
    for (final t in texts) {
      t.t++;
      t.y -= 0.6;
    }
    texts.removeWhere((t) => t.t > 60);
  }

  void updatePlayer(Input inp) {
    final pl = p;
    if (!pl.alive) {
      pl.deadT++;
      pl.vy += 0.4;
      pl.y += pl.vy;
      if (pl.deadT == 100) {
        lives--;
        if (lives <= 0) {
          state = 'gameover';
          stateT = 0;
          if (score > best) best = score;
          onSave?.call();
          onMusic?.call('');
          sfx('over');
        } else {
          respawn();
        }
      }
      return;
    }
    if (pl.inv > 0) pl.inv--;
    if (pl.frenzy > 0) pl.frenzy--;
    final sp = 2.2 + pl.speed * 0.6;
    final ax = (inp.right ? 1 : 0) - (inp.left ? 1 : 0);
    pl.vx = ax * sp;
    if (ax != 0) pl.dir = ax;
    if (inp.jump && !pl.jumpHeld && pl.onGround) {
      pl.vy = -10.5;
      sfx('jump');
    }
    pl.jumpHeld = inp.jump;
    if (!inp.jump && pl.vy < -3) pl.vy += 0.55;
    pl.vy = min(pl.vy + 0.45, 9);
    final pb = pl.y + pl.h;
    for (final e in enemies) {
      if (e.state != 'live' || !e.encased) continue;
      final vert = pl.y + pl.h > e.y + 6 && pl.y < e.y + e.h;
      if (vert &&
          ((pl.vx > 0 && pl.x + pl.w >= e.x - 1 && pl.x < e.x) ||
              (pl.vx < 0 && pl.x <= e.x + e.w + 1 && pl.x + pl.w > e.x + e.w))) {
        e.vx = pl.vx * 0.6;
        pl.vx *= 0.6;
      }
    }
    moveBody(pl);
    for (final e in enemies) {
      if (e.state != 'live' || !e.encased) continue;
      if (pl.vy >= 0 && pl.x + pl.w - 4 > e.x && pl.x + 4 < e.x + e.w && pb <= e.y + 1 && pl.y + pl.h >= e.y) {
        pl.y = e.y - pl.h;
        pl.vy = 0;
        pl.onGround = true;
      } else if (pl.overlaps(e, 2) && pl.y + pl.h > e.y + 6) {
        pl.x = pl.cx < e.cx ? e.x - pl.w + 1 : e.x + e.w - 1;
        pl.x = pl.x.clamp(ts, gw - ts - pl.w);
      }
    }
    pl.walking = ax != 0 && pl.onGround;
    if (pl.cool > 0) pl.cool--;
    if (pl.throwT > 0) pl.throwT--;
    if (inp.fire && pl.cool <= 0) {
      final big = pl.power > 0 || pl.frenzy > 0;
      shots.add(Shot(pl.cx + pl.dir * 8, pl.y + 11, pl.dir * 6.5, (110 + pl.range * 60) / 6.5, big ? 8 : 6, big ? 2 : 1));
      pl.cool = 13;
      pl.throwT = 8;
      sfx('shoot');
    }
    pl.anim++;
  }

  bool circleHits(double x, double y, double r, Body b) {
    final nx = x.clamp(b.x, b.x + b.w), ny = y.clamp(b.y, b.y + b.h);
    return (x - nx) * (x - nx) + (y - ny) * (y - ny) < r * r;
  }

  void kick(Enemy e, double dir) {
    e.rolling = true;
    e.vx = dir * 6.5;
    e.bounces = 0;
    e.chain = 0;
    e.encT = 0;
    sfx('kick');
    addScore(10);
    burst(e.cx, e.cy, 8, 0xFFFFFFFF);
  }

  void updateShots() {
    for (final s in shots) {
      s.x += s.vx;
      s.y += s.vy;
      s.life--;
      if (s.life <= 0) {
        s.vy += 0.35;
        s.fall++;
        if (s.fall > 16) s.dead = true;
      }
      if (s.x < ts + 2 || s.x > gw - ts - 2) {
        s.dead = true;
        burst(s.x, s.y, 4, 0xFFFFFFFF, sp: 1.5);
        continue;
      }
      for (final e in enemies) {
        if (e.state != 'live' || e.rolling) continue;
        if (!circleHits(s.x, s.y, s.r, e)) continue;
        if (e.snow >= 4) {
          kick(e, s.vx.sign);
        } else {
          e.snow = min(4, e.snow + s.pow);
          e.decay = 0;
          addScore(10);
          if (e.snow >= 4) {
            e.encT = 0;
            e.vx = 0;
            e.angry = 0;
            sfx('freeze');
            burst(e.cx, e.cy, 12, 0xFFE8F6FF);
          } else {
            sfx('hit');
          }
        }
        s.dead = true;
        burst(s.x, s.y, 6, 0xFFFFFFFF, sp: 2);
        break;
      }
      final b = boss;
      if (!s.dead && b != null && !b.dead && circleHits(s.x, s.y, s.r, b)) {
        hurtBoss(b, s.pow.toDouble());
        s.dead = true;
        burst(s.x, s.y, 6, 0xFFFFFFFF, sp: 2);
      }
    }
    shots.removeWhere((s) => s.dead);
  }

  void killEnemy(Enemy o, double dir, int chain) {
    o.state = 'dead';
    o.rolling = false;
    o.snow = 0;
    o.vx = dir * 2.5 + (r() - 0.5);
    o.vy = -7;
    o.t = 0;
    o.chain = chain;
    const pts = [200, 400, 800, 1600, 3200, 6400];
    addScore(pts[min(max(chain, 1) - 1, 5)], o.cx, o.y);
    burst(o.cx, o.cy, 14, 0xFFFFD36B, sp: 4);
    sfx('kill');
    shake = max(shake, 3);
  }

  void shatter(Enemy e) {
    burst(e.cx, e.cy, 24, 0xFFFFFFFF, sp: 4.5, size: 4);
    sfx('shatter');
    final c = e.chain;
    killEnemy(e, -e.vx.sign, c + 1);
    if (c >= 3 && enemies.where((o) => o.state != 'dead').isEmpty) {
      // jackpot rain
      texts.add(FloatText(gw / 2, gh / 2, 'JACKPOT!'));
      for (var i = 0; i < 8; i++) {
        items.add(Item(ts + 20 + r() * (gw - 2 * ts - 60), 20, 'f4')..vy = -r() * 3);
      }
      sfx('life');
    }
  }

  void updateEnemy(Enemy e) {
    e.t++;
    if (e.state == 'spawn') return;
    if (e.state == 'dead') {
      e.spin += 0.3;
      if (e.t < 25) {
        e.vy += 0.35;
        e.x += e.vx;
        e.y += e.vy;
        if (e.x < ts || e.x + e.w > gw - ts) {
          e.vx = -e.vx;
          e.x = e.x.clamp(ts, gw - ts - e.w);
        }
      } else {
        e.vy = min(e.vy + 0.35, 9);
        if (moveBody(e) != 0) e.vx = -e.vx;
        if (e.onGround) {
          e.remove = true;
          dropItem(e.x + 3, e.y + e.h - 18, e.chain);
        }
      }
      return;
    }
    if (e.rolling) {
      e.vy = min(e.vy + 0.5, 10);
      final hit = moveBody(e);
      e.roll += e.vx / 15;
      if (hit != 0) {
        e.vx = -e.vx;
        e.bounces++;
        sfx('bump');
        shake = max(shake, 2);
        if (e.bounces >= 5) {
          shatter(e);
          return;
        }
      }
      for (final o in enemies) {
        if (o == e || o.state != 'live' || o.rolling) continue;
        if (e.overlaps(o, 2)) {
          e.chain++;
          killEnemy(o, e.vx.sign, e.chain);
        }
      }
      final b = boss;
      if (b != null && !b.dead && e.overlaps(b, 4)) {
        hurtBoss(b, 12);
        shatter(e);
      }
      return;
    }
    if (e.snow >= 4) {
      e.encT++;
      e.vy = min(e.vy + 0.5, 10);
      moveBody(e);
      e.vx = 0;
      if (e.encT > 420) {
        e.snow = 0;
        e.encT = 0;
        e.angry = 1;
        burst(e.cx, e.cy, 16, 0xFFFFFFFF, sp: 3.5);
        sfx('break');
      }
      return;
    }
    if (e.snow > 0) {
      e.decay++;
      if (e.decay > 160) {
        e.snow--;
        e.decay = 0;
      }
    }
    final slow = 1 - e.snow * 0.22;
    final lvlBoost = ((level - 1) % 10) * 0.03;
    final spd = (0.9 + world * 0.15 + lvlBoost) * (e.angry > 0 ? 1.6 : 1) * slow;
    if (e.turnCD > 0) e.turnCD--;
    switch (e.type) {
      case 'bat':
        if (e.snow > 0) {
          e.vx = 0;
          e.vy = min(e.vy + 0.45, 9);
          moveBody(e);
          e.baseY = e.y;
        } else {
          e.vx = e.dir * 1.3 * (e.angry > 0 ? 1.5 : 1);
          e.x += e.vx;
          if (e.x < ts || e.x + e.w > gw - ts) {
            e.dir = -e.dir;
            e.x = e.x.clamp(ts, gw - ts - e.w);
          }
          e.baseY += (p.y - e.baseY).sign * 0.15;
          e.baseY = e.baseY.clamp(36, gh - ts - e.h - 8);
          e.y = e.baseY + sin(e.t * 0.06) * 14;
        }
        break;
      case 'hopper':
        e.vy = min(e.vy + 0.45, 9);
        if (e.onGround) {
          e.vx = 0;
          e.hopT -= 1;
          if (e.hopT <= 0) {
            if (r() < 0.3) e.dir = (p.x - e.x).sign.toInt() == 0 ? 1 : (p.x - e.x).sign.toInt();
            e.vy = -(6 + r() * 4);
            e.vx = e.dir * (1.6 + world * 0.2) * slow * (e.angry > 0 ? 1.5 : 1);
            e.hopT = 50 + r() * 60;
          }
        }
        final hit = moveBody(e);
        if (hit != 0) {
          e.dir = -hit;
          e.vx = -e.vx;
        }
        break;
      default: // imp, cinder walkers
        e.vy = min(e.vy + 0.45, 9);
        if (e.onGround) {
          e.vx = e.dir * spd;
          final fx = e.dir > 0 ? e.x + e.w + 2 : e.x - 2, fy = e.y + e.h + 4;
          if (tileAt((fx / ts).floor(), (fy / ts).floor()) == 0 && e.turnCD <= 0) {
            if (r() < 0.5) e.dir = -e.dir;
            e.turnCD = 40;
          }
          if (r() < 0.008 * (1 + e.angry) && e.snow == 0) {
            final c = (e.cx / ts).floor(), rr = ((e.y + e.h) / ts).floor();
            for (var k = 2; k <= 3; k++) {
              if (tileAt(c, rr - k) == 1) {
                e.vy = -10;
                break;
              }
            }
          }
          if (r() < 0.004 && (p.y - e.y).abs() < 20) e.dir = p.x > e.x ? 1 : -1;
        }
        final hit = moveBody(e);
        if (hit != 0) e.dir = -hit;
        if (e.type == 'cinder' && e.snow == 0) {
          e.cd--;
          final facing = (p.x - e.x).sign == e.dir;
          if (e.cd <= 0 && facing && ((p.y + p.h) - (e.y + e.h)).abs() < 18 && p.alive) {
            hazards.add(Hazard(e.cx + e.dir * 10, e.cy, e.dir * 3.2, 0, 0, 6, 'fire', 220));
            e.cd = 150 + (r() * 90).floor();
            sfx('fire');
          }
        }
    }
  }

  void dropItem(double x, double y, int chain) {
    String kind;
    if (r() < 0.13) {
      kind = const ['pRed', 'pBlue', 'pYellow', 'pGreen'][(r() * 4).floor()];
    } else {
      kind = 'f${min(max(chain, 1) - 1, 4)}';
    }
    items.add(Item(x, y, kind)..vy = -2);
  }

  void updateItems() {
    for (final it in items) {
      it.t++;
      it.vy = min(it.vy + 0.35, 8);
      moveBody(it);
      if (it.t > 600) it.dead = true;
      if (p.alive && it.t > 10 && p.overlaps(it)) {
        it.dead = true;
        collect(it);
      }
    }
    items.removeWhere((i) => i.dead);
  }

  void collect(Item it) {
    if (it.kind.startsWith('f')) {
      const v = [500, 1000, 2000, 4000, 8000];
      addScore(v[int.parse(it.kind.substring(1))], it.cx, it.y);
      sfx('item');
      burst(it.cx, it.cy, 8, 0xFFFFF3A0, sp: 2);
      return;
    }
    sfx('power');
    switch (it.kind) {
      case 'pRed':
        p.speed = min(p.speed + 1, 2);
        texts.add(FloatText(it.cx, it.y, 'SPEED'));
        break;
      case 'pBlue':
        p.power = 1;
        texts.add(FloatText(it.cx, it.y, 'POWER'));
        break;
      case 'pYellow':
        p.range = min(p.range + 1, 2);
        texts.add(FloatText(it.cx, it.y, 'RANGE'));
        break;
      default:
        p.frenzy = 600;
        p.inv = 0;
        texts.add(FloatText(it.cx, it.y, 'BLIZZARD!'));
    }
    burst(it.cx, it.cy, 16, 0xFF9BE7FF, sp: 3);
  }

  void updateHazards() {
    for (final h in hazards) {
      h.vy += h.g;
      h.x += h.vx;
      h.y += h.vy;
      h.life--;
      if (h.y > gh - ts - h.r || h.x < ts || h.x > gw - ts || h.life <= 0) {
        h.dead = true;
        burst(h.x, h.y, 6, h.kind == 'shard' ? 0xFFBFEFFF : (h.kind == 'rock' ? 0xFF8A8094 : 0xFFFF9B45), sp: 2);
      }
      if (h.kind == 'fire' && frame % 3 == 0) {
        parts.add(Particle(h.x, h.y, -h.vx * 0.2, -0.5, 2.5, 14, 0xFFFFB347, 0));
      }
    }
    hazards.removeWhere((h) => h.dead);
  }

  void updateWraith() {
    if (boss != null || !p.alive) return;
    if (levelT == 60 * 38) {
      texts.add(FloatText(gw / 2, gh / 2 - 40, 'HURRY UP!'));
      sfx('warn');
    }
    if (levelT > 60 * 45 && wraith == null) {
      wraith = Wraith(p.x < gw / 2 ? gw - 60 : 60, 30);
      sfx('warn');
    }
    final w = wraith;
    if (w != null) {
      w.t++;
      final dx = p.cx - w.x, dy = p.cy - w.y, d = sqrt(dx * dx + dy * dy) + 0.001;
      final sp = min(1.6, 0.7 + w.t / 1200);
      w.x += dx / d * sp;
      w.y += dy / d * sp;
    }
  }

  void killPlayer() {
    if (!p.alive || p.inv > 0 || p.frenzy > 0) return;
    p.alive = false;
    p.deadT = 0;
    p.vy = -7;
    p.speed = p.power = p.range = 0;
    shake = 6;
    sfx('die');
    burst(p.cx, p.cy, 20, 0xFFBFE3FF, sp: 4);
  }

  void checkPlayerHits() {
    if (!p.alive) return;
    for (final e in enemies) {
      if (e.state != 'live' || e.snow >= 4 || e.rolling) continue;
      if (p.overlaps(e, 4)) {
        if (p.frenzy > 0) {
          killEnemy(e, (e.cx - p.cx).sign, 1);
        } else {
          killPlayer();
          return;
        }
      }
    }
    for (final h in hazards) {
      if (circleHits(h.x, h.y, h.r - 1, p)) {
        if (p.frenzy > 0) {
          h.dead = true;
        } else {
          killPlayer();
          return;
        }
      }
    }
    final b = boss;
    if (b != null && !b.dead && p.overlaps(b, 8)) killPlayer();
    final w = wraith;
    if (w != null) {
      final dx = p.cx - w.x, dy = p.cy - w.y;
      if (dx * dx + dy * dy < 18 * 18) {
        final f = p.frenzy;
        p.frenzy = 0;
        p.inv = 0;
        killPlayer();
        if (p.alive) p.frenzy = f;
      }
    }
  }

  // ---------------------------------------------------------------- bosses
  void hurtBoss(Boss b, double d) {
    if (b.dead) return;
    b.hp -= d;
    b.flash = 6;
    sfx(d > 5 ? 'bosshit' : 'hit');
    if (d > 5) shake = 7;
    if (b.hp <= 0) {
      b.hp = 0;
      b.dead = true;
      b.deadT = 0;
      hazards.clear();
      for (final e in enemies) {
        if (e.state == 'live') killEnemy(e, e.cx < b.cx ? -1 : 1, 1);
      }
      sfx('bossdie');
    }
  }

  void spawnMinion(Boss b, String type) {
    if (enemies.where((e) => e.state != 'dead').length >= 4) return;
    final e = makeEnemy(type, b.cx - 12, b.y + 6);
    e.state = 'live';
    e.vy = -6;
    e.baseY = e.y;
    enemies.add(e);
    burst(e.cx, e.cy, 10, 0xFFFFFFFF);
  }

  void updateBoss(Boss b) {
    b.t++;
    if (b.flash > 0) b.flash--;
    if (b.dead) {
      b.deadT++;
      if (b.deadT % 6 == 0 && b.deadT < 120) {
        burst(b.x + r() * b.w, b.y + r() * b.h, 14, b.kind == 1 ? 0xFFB9A2FF : 0xFFFFB347, sp: 4, size: 4);
        shake = 4;
        sfx('shatter');
      }
      if (b.deadT == 120) {
        b.gone = true;
        addScore(50000, b.cx, b.y);
        for (var i = 0; i < 10; i++) {
          items.add(Item(ts + 16 + r() * (gw - 2 * ts - 50), 10, i % 4 == 0 ? 'pGreen' : 'f${3 + (i % 2)}')..vy = -r() * 3);
        }
      }
      return;
    }
    final rage = b.hp < b.maxHp / 2 ? 1.4 : 1.0;
    switch (b.kind) {
      case 0: // stone golem
        b.vy = min(b.vy + 0.45, 10);
        final wasAir = !b.onGround;
        if (b.onGround) {
          b.vx = b.dir * 0.8 * rage;
          if (b.t % (150 ~/ rage) == 0) {
            b.vy = -9.5;
            b.vx = (p.cx - b.cx).sign * 2.2;
          }
        }
        final hit = moveBody(b);
        if (hit != 0) b.dir = -hit;
        if (wasAir && b.onGround && b.t > 30) {
          shake = 8;
          sfx('stomp');
          for (var i = 0; i < 2 + (rage > 1 ? 1 : 0); i++) {
            hazards.add(Hazard(ts + 20 + r() * (gw - 2 * ts - 40), 8, 0, 0, 0.22, 9, 'rock'));
          }
        }
        if (b.t % 200 == 100) spawnMinion(b, 'imp');
        break;
      case 1: // storm owl
        if (b.mode == 'hover') {
          b.x = gw / 2 + sin(b.t * 0.012 * rage) * 170 - b.w / 2;
          b.y = 56 + sin(b.t * 0.03) * 14;
          if (b.t % (80 ~/ rage) == 0) hazards.add(Hazard(b.cx, b.y + b.h, 0, 1, 0.2, 7, 'shard'));
          if (b.t % 260 == 0) {
            b.mode = 'swoop';
            b.tx = p.cx.clamp(ts + b.w / 2, gw - ts - b.w / 2);
            b.ty = gh - ts - b.h;
            sfx('warn');
          }
          if (b.t % 240 == 120) spawnMinion(b, 'bat');
        } else if (b.mode == 'swoop') {
          final dx = b.tx - b.cx, dy = b.ty - b.y, d = sqrt(dx * dx + dy * dy);
          if (d < 6) {
            b.mode = 'rest';
            b.ty = b.t.toDouble();
          } else {
            b.x += dx / d * 4.5;
            b.y += dy / d * 4.5;
          }
        } else if (b.mode == 'rest') {
          if (b.t - b.ty > 70) b.mode = 'rise';
        } else {
          final tx = gw / 2 + sin(b.t * 0.012 * rage) * 170 - b.w / 2, ty = 56.0;
          b.x += (tx - b.x) * 0.05;
          b.y += (ty - b.y) * 0.05;
          if ((b.y - ty).abs() < 3) b.mode = 'hover';
        }
        break;
      default: // cinder king
        b.vy = min(b.vy + 0.45, 10);
        if (b.onGround) {
          b.vx = b.dir * 1.0 * rage;
          if (r() < 0.01) b.dir = p.cx > b.cx ? 1 : -1;
          if (b.t % 280 == 0) b.vy = -10;
        }
        final hit = moveBody(b);
        if (hit != 0) b.dir = -hit;
        if (b.t % (120 ~/ rage) == 0) {
          final dir = (p.cx - b.cx).sign;
          for (var i = 0; i < 3; i++) {
            hazards.add(Hazard(b.cx, b.y + 20, dir * (1.5 + i * 1.1), -6 - i * 0.6, 0.25, 7, 'fire'));
          }
          sfx('fire');
        }
        if (b.t % 220 == 60) spawnMinion(b, b.t % 440 == 60 ? 'cinder' : 'imp');
    }
  }
}

List<List<int>> genLevel(int n) {
  final g = List.generate(rows, (_) => List.filled(cols, 0));
  for (var r = 0; r < rows; r++) {
    g[r][0] = 2;
    g[r][cols - 1] = 2;
  }
  for (var c = 0; c < cols; c++) {
    g[rows - 1][c] = 2;
  }
  void put(int r, int c0, int c1) {
    for (var c = c0; c <= c1; c++) {
      if (c > 0 && c < cols - 1) g[r][c] = 1;
    }
  }

  if (n % 10 == 0) {
    put(10, 1, 3);
    put(10, 12, 14);
    put(7, 5, 10);
    put(4, 1, 3);
    put(4, 12, 14);
    return g;
  }
  final rnd = Rng(n * 7919 + 13);
  final world = (n - 1) ~/ 10;
  for (final tr in const [10, 7, 4]) {
    var row = List.filled(14, 1);
    if (rnd.next() < 0.7) {
      final half = List.filled(7, 1);
      final gaps = 1 + (rnd.next() < 0.55 ? 1 : 0);
      for (var i = 0; i < gaps; i++) {
        final len = 1 + (rnd.next() < 0.5 ? 1 : 0);
        final p = (rnd.next() * 7).floor();
        for (var k = 0; k < len && p + k < 7; k++) {
          half[p + k] = 0;
        }
      }
      if (half.fold<int>(0, (a, b) => a + b) < 3) {
        half.fillRange(0, 7, 1);
        half[0] = 0;
      }
      row = [...half, ...half.reversed];
    } else {
      final gaps = 2 + (rnd.next() * 2).floor();
      for (var i = 0; i < gaps; i++) {
        final len = 1 + (rnd.next() * 3).floor();
        final p = (rnd.next() * 14).floor();
        for (var k = 0; k < len && p + k < 14; k++) {
          row[p + k] = 0;
        }
      }
    }
    if (!row.contains(0)) {
      row[6] = 0;
      row[7] = 0;
    }
    if (row.fold<int>(0, (a, b) => a + b) < 5) {
      row = List.filled(14, 1);
      row[0] = 0;
      row[13] = 0;
    }
    final step = world > 0 && rnd.next() < 0.25;
    for (var i = 0; i < 14; i++) {
      if (row[i] == 1) g[(step && i >= 7) ? tr - 1 : tr][i + 1] = 1;
    }
  }
  return g;
}
