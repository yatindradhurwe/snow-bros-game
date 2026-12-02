import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:frostfall/game.dart';

void main() {
  test('all 30 stages generate, spawn enemies and survive random play', () {
    final rnd = Random(1);
    for (var n = 1; n <= totalLevels; n++) {
      final g = Game()..newGame(n);
      expect(g.state, 'intro');
      if (n % 10 == 0) {
        expect(g.boss, isNotNull);
      } else {
        expect(g.enemies.length, greaterThanOrEqualTo(3), reason: 'stage $n');
      }
      final inp = Input();
      for (var f = 0; f < 60 * 90; f++) {
        if (f % 20 == 0) {
          inp.left = rnd.nextBool();
          inp.right = !inp.left && rnd.nextBool();
          inp.jump = rnd.nextDouble() < 0.3;
          inp.fire = rnd.nextDouble() < 0.6;
        }
        g.p.inv = 5; // keep the bot alive so it exercises everything
        g.update(inp);
        for (final e in g.enemies) {
          expect(e.x.isFinite && e.y.isFinite, true);
          expect(e.y < gh + 10, true, reason: 'enemy fell out on stage $n');
        }
        if (g.state != 'play' && g.state != 'intro') break;
      }
    }
  });

  test('freezing then kicking a snowball kills other enemies', () {
    final g = Game()..newGame(1);
    g.state = 'play';
    g.enemies.clear();
    final a = g.makeEnemy('imp', 100, gh - ts - 24)..state = 'live'..snow = 4;
    final b = g.makeEnemy('imp', 300, gh - ts - 24)..state = 'live';
    g.enemies.addAll([a, b]);
    g.kick(a, 1);
    final inp = Input();
    for (var i = 0; i < 120; i++) {
      g.p.inv = 5;
      g.update(inp);
    }
    expect(b.state == 'dead' || !g.enemies.contains(b), true);
  });

  test('bosses can be defeated and stage clears', () {
    for (final n in [10, 20, 30]) {
      final g = Game()..newGame(n);
      final inp = Input();
      for (var i = 0; i < 100; i++) {
        g.update(inp);
      }
      g.hurtBoss(g.boss!, 9999);
      for (var i = 0; i < 400 && g.state == 'play'; i++) {
        g.p.inv = 5;
        g.update(inp);
      }
      expect(g.state == 'clear' || g.state == 'intro', true, reason: 'boss $n state ${g.state}');
    }
  });

  test('every platform tier is reachable (gap from below <= jump height)', () {
    for (var n = 1; n <= totalLevels; n++) {
      final g = genLevel(n);
      final tiers = <int>{};
      for (var r = 0; r < rows - 1; r++) {
        if (g[r].sublist(1, cols - 1).contains(1)) tiers.add(r);
      }
      final sorted = [rows - 1, ...tiers.toList()..sort((a, b) => b - a)];
      for (var i = 1; i < sorted.length; i++) {
        expect(sorted[i - 1] - sorted[i] <= 3, true, reason: 'stage $n tiers $sorted');
      }
    }
  });
}
