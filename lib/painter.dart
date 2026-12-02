import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'game.dart';

class WorldStyle {
  final List<Color> sky, tile;
  final Color cap, accent, amb;
  const WorldStyle(this.sky, this.tile, this.cap, this.accent, this.amb);
}

const worldStyles = [
  WorldStyle([Color(0xFF16305E), Color(0xFF4F86C6), Color(0xFFBFE3F7)],
      [Color(0xFFDDF3FF), Color(0xFF86BEEA), Color(0xFF3F78B5)], Color(0xFFFFFFFF), Color(0xFFFF5D73), Color(0xFFFFFFFF)),
  WorldStyle([Color(0xFF0C0726), Color(0xFF2A1B5E), Color(0xFF5A3C9E)],
      [Color(0xFFD5C6FF), Color(0xFF7A5AD8), Color(0xFF3B2588)], Color(0xFFE6FBFF), Color(0xFF4FF0FF), Color(0xFF9BF6FF)),
  WorldStyle([Color(0xFF1A0710), Color(0xFF6B1A2A), Color(0xFFF0763A)],
      [Color(0xFF8A7F8C), Color(0xFF4A3F4F), Color(0xFF231C27)], Color(0xFFFFF3EA), Color(0xFFFFB347), Color(0xFFFFB347)),
];

Paint _f(Color c) => Paint()..color = c;
void _oval(Canvas c, double x, double y, double rx, double ry, Paint p) =>
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2), p);
Paint _radial(double x, double y, double r, Color a, Color b) =>
    Paint()..shader = ui.Gradient.radial(Offset(x, y), r, [a, b]);
Paint _linear(Offset a, Offset b, List<Color> cs, [List<double>? stops]) =>
    Paint()..shader = ui.Gradient.linear(a, b, cs, stops);

void drawText(Canvas c, String s, double x, double y, double size, Color color,
    {TextAlign align = TextAlign.center, bool stroke = true, FontWeight weight = FontWeight.w900}) {
  final style = TextStyle(fontSize: size, fontWeight: weight, letterSpacing: 0.5, height: 1);
  if (stroke) {
    final tp = TextPainter(
        text: TextSpan(
            text: s,
            style: style.copyWith(
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = size / 5
                  ..strokeJoin = StrokeJoin.round
                  ..color = const Color(0xCC0B1530))),
        textDirection: TextDirection.ltr)
      ..layout();
    tp.paint(c, Offset(_ax(x, tp.width, align), y - tp.height / 2));
  }
  final tp = TextPainter(text: TextSpan(text: s, style: style.copyWith(color: color)), textDirection: TextDirection.ltr)
    ..layout();
  tp.paint(c, Offset(_ax(x, tp.width, align), y - tp.height / 2));
}

double _ax(double x, double w, TextAlign a) => a == TextAlign.center ? x - w / 2 : (a == TextAlign.right ? x - w : x);

// ------------------------------------------------------------------ background
ui.Picture recordBackground(Game g, {bool withTiles = true}) {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec, const Rect.fromLTWH(0, 0, gw, gh));
  final st = worldStyles[g.world];
  final rnd = Rng(g.level * 31 + 5);
  c.drawRect(const Rect.fromLTWH(0, 0, gw, gh),
      _linear(Offset.zero, const Offset(0, gh), st.sky, const [0, 0.55, 1]));
  switch (g.world) {
    case 0:
      _drawPines(c, rnd);
      break;
    case 1:
      _drawCaverns(c, rnd);
      break;
    default:
      _drawEmber(c, rnd);
  }
  if (withTiles) _drawTiles(c, g, st, rnd);
  return rec.endRecording();
}

void _drawPines(Canvas c, Rng rnd) {
  for (var i = 0; i < 40; i++) {
    c.drawCircle(Offset(rnd.next() * gw, rnd.next() * 150), rnd.next() * 1.4 + 0.3,
        _f(Colors.white.withValues(alpha: 0.3 + rnd.next() * 0.5)));
  }
  c.drawCircle(const Offset(400, 80), 34, _f(const Color(0x33FFFFFF)));
  c.drawCircle(const Offset(400, 80), 24, _f(const Color(0xFFF6FBFF)));
  void range(double base, double amp, Color col, Color snow, int seed) {
    final r = Rng(seed);
    final path = Path()..moveTo(0, gh);
    final peaks = <Offset>[];
    double x = -40;
    while (x < gw + 60) {
      final px = x + 40 + r.next() * 50, py = base - amp * (0.5 + r.next() * 0.5);
      peaks.add(Offset(px, py));
      x = px + 30 + r.next() * 40;
    }
    path.lineTo(-40, base);
    for (final p in peaks) {
      path.lineTo(p.dx, p.dy);
      path.lineTo(p.dx + 45, base - amp * 0.25);
    }
    path.lineTo(gw + 40, base);
    path.lineTo(gw, gh);
    path.close();
    c.drawPath(path, _f(col));
    for (final p in peaks) {
      final cap = Path()
        ..moveTo(p.dx, p.dy)
        ..lineTo(p.dx + 14, p.dy + 16)
        ..lineTo(p.dx + 6, p.dy + 12)
        ..lineTo(p.dx, p.dy + 18)
        ..lineTo(p.dx - 6, p.dy + 12)
        ..lineTo(p.dx - 14, p.dy + 16)
        ..close();
      c.drawPath(cap, _f(snow));
    }
  }

  range(260, 120, const Color(0xFF7FA9D6), const Color(0xFFEAF4FF), 3);
  range(320, 90, const Color(0xFF4E7DB4), const Color(0xFFD9EBFF), 9);
  for (var i = 0; i < 22; i++) {
    final x = i * 25.0 + rnd.next() * 10, h = 50 + rnd.next() * 50, base = gh - ts + 4;
    final p = Path()
      ..moveTo(x, base - h)
      ..lineTo(x + h * 0.32, base)
      ..lineTo(x - h * 0.32, base)
      ..close();
    c.drawPath(p, _f(const Color(0xFF1F4E6B)));
    final s = Path()
      ..moveTo(x, base - h)
      ..lineTo(x + h * 0.12, base - h * 0.62)
      ..lineTo(x - h * 0.12, base - h * 0.62)
      ..close();
    c.drawPath(s, _f(const Color(0xCCEAF6FF)));
  }
}

void _drawCaverns(Canvas c, Rng rnd) {
  for (var i = 0; i < 14; i++) {
    final x = rnd.next() * gw, h = 60 + rnd.next() * 120, w = 14 + rnd.next() * 22;
    final top = rnd.next() < 0.5;
    final y0 = top ? 0.0 : gh - ts;
    final tip = top ? h : y0 - h;
    final p = Path()
      ..moveTo(x - w, y0)
      ..lineTo(x, tip)
      ..lineTo(x + w, y0)
      ..close();
    final col = i % 2 == 0 ? const Color(0xFF4FF0FF) : const Color(0xFFFF7AD9);
    c.drawPath(p, _linear(Offset(x, y0), Offset(x, tip), [col.withValues(alpha: 0.05), col.withValues(alpha: 0.35)]));
    c.drawLine(Offset(x, tip), Offset(x - w * 0.4, y0), Paint()
      ..color = Colors.white.withValues(alpha: 0.15)
      ..strokeWidth = 2);
  }
  for (var i = 0; i < 30; i++) {
    c.drawCircle(Offset(rnd.next() * gw, rnd.next() * gh), rnd.next() * 2 + 0.5,
        _f(const Color(0xFF9BF6FF).withValues(alpha: 0.2 + rnd.next() * 0.3)));
  }
}

void _drawEmber(Canvas c, Rng rnd) {
  c.drawCircle(const Offset(110, 120), 40, _f(const Color(0x55FFD27A)));
  c.drawCircle(const Offset(110, 120), 28, _f(const Color(0xFFFFC46B)));
  final v = Path()
    ..moveTo(150, gh)
    ..lineTo(250, 170)
    ..lineTo(300, 170)
    ..lineTo(420, gh)
    ..close();
  c.drawPath(v, _linear(const Offset(0, 170), const Offset(0, gh), [const Color(0xFF3A1622), const Color(0xFF14070C)]));
  c.drawPath(
      Path()
        ..moveTo(250, 170)
        ..lineTo(300, 170)
        ..lineTo(286, 200)
        ..lineTo(275, 185)
        ..lineTo(262, 205)
        ..close(),
      _f(const Color(0xFFFF7A2E)));
  for (var i = 0; i < 6; i++) {
    c.drawCircle(Offset(275 + (rnd.next() - 0.5) * 40, 150 - i * 22.0), 14 + i * 5.0,
        _f(const Color(0xFF2A0E16).withValues(alpha: 0.35)));
  }
  final ridge = Path()..moveTo(0, gh);
  for (var x = 0.0; x <= gw; x += 32) {
    ridge.lineTo(x, 330 - rnd.next() * 40);
  }
  ridge
    ..lineTo(gw, gh)
    ..close();
  c.drawPath(ridge, _f(const Color(0xFF240A12)));
}

void _drawTiles(Canvas c, Game g, WorldStyle st, Rng rnd) {
  // side walls and floor
  final wallPaint = _linear(Offset.zero, const Offset(ts, 0), [st.tile[1], st.tile[2]]);
  for (final x in [0.0, gw - ts]) {
    c.drawRect(Rect.fromLTWH(x, 0, ts, gh), wallPaint);
    for (var r = 0; r < rows; r++) {
      final off = r.isEven ? 0.0 : ts / 2;
      c.drawLine(Offset(x, r * ts), Offset(x + ts, r * ts), Paint()
        ..color = st.tile[2].withValues(alpha: 0.8)
        ..strokeWidth = 2);
      c.drawLine(Offset(x + off + 0.5, r * ts), Offset(x + off + 0.5, r * ts + ts), Paint()
        ..color = st.tile[2].withValues(alpha: 0.8)
        ..strokeWidth = 2);
      c.drawLine(Offset(x + 3, r * ts + 4), Offset(x + 12, r * ts + 4), Paint()
        ..color = Colors.white.withValues(alpha: 0.25)
        ..strokeWidth = 2);
    }
  }
  void slab(double x0, double y, double w, double h) {
    final rr = RRect.fromRectAndRadius(Rect.fromLTWH(x0, y, w, h), const Radius.circular(7));
    c.drawRRect(rr.shift(const Offset(0, 4)), _f(Colors.black.withValues(alpha: 0.25)));
    c.drawRRect(rr, _linear(Offset(0, y), Offset(0, y + h), st.tile, const [0, 0.35, 1]));
    if (g.world == 2) {
      final crack = Paint()
        ..color = const Color(0xFFFF8A3D)
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke;
      for (var cx = x0 + 10; cx < x0 + w - 10; cx += 22 + rnd.next() * 20) {
        c.drawPath(
            Path()
              ..moveTo(cx, y + h - 2)
              ..lineTo(cx + 4, y + h * 0.55)
              ..lineTo(cx - 2, y + h * 0.35),
            crack);
      }
    } else {
      for (var cx = x0 + 8; cx < x0 + w - 8; cx += 30) {
        c.drawLine(Offset(cx, y + h * 0.55), Offset(cx + 10, y + h * 0.55), Paint()
          ..color = Colors.white.withValues(alpha: 0.35)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round);
      }
    }
    // snow cap with drips
    final cap = Path()..moveTo(x0 + 2, y + 5);
    cap.quadraticBezierTo(x0 + 2, y - 3, x0 + 10, y - 3);
    cap.lineTo(x0 + w - 10, y - 3);
    cap.quadraticBezierTo(x0 + w - 2, y - 3, x0 + w - 2, y + 5);
    var dx = x0 + w - 6;
    while (dx > x0 + 8) {
      final dw = 6 + rnd.next() * 8, dh = 3 + rnd.next() * 6;
      cap.lineTo(dx, y + 5);
      cap.quadraticBezierTo(dx - dw / 2, y + 5 + dh * 2, dx - dw, y + 5);
      dx -= dw + 4 + rnd.next() * 10;
    }
    cap.lineTo(x0 + 2, y + 5);
    cap.close();
    c.drawPath(cap, _f(st.cap));
    c.drawLine(Offset(x0 + 8, y - 1), Offset(x0 + w * 0.4, y - 1), Paint()
      ..color = const Color(0xFFBFE6FF)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round);
  }

  slab(ts - 2, gh - ts, gw - 2 * ts + 4, ts);
  for (var r = 0; r < rows - 1; r++) {
    var c0 = -1;
    for (var col = 0; col <= cols; col++) {
      final solid = col < cols && g.grid[r][col] == 1;
      if (solid && c0 < 0) c0 = col;
      if (!solid && c0 >= 0) {
        slab(c0 * ts, r * ts, (col - c0) * ts, 20);
        c0 = -1;
      }
    }
  }
}

// ------------------------------------------------------------------ characters
void drawPip(Canvas c, double cx, double by, int dir, int t,
    {bool walk = false, bool throwing = false, bool flash = false, bool frenzy = false}) {
  c.save();
  c.translate(cx, by);
  _oval(c, 0, 0, 11, 3, _f(const Color(0x40000020)));
  c.scale(dir.toDouble(), 1);
  final w = walk ? sin(t * 0.35) : 0.0;
  final bob = walk ? sin(t * 0.35).abs() * 1.5 : 0.0;
  _oval(c, -6 + w * 3, -2, 5, 3, _f(const Color(0xFF8FB3D9)));
  _oval(c, 6 - w * 3, -2, 5, 3, _f(const Color(0xFF8FB3D9)));
  c.translate(0, -bob);
  // scarf tail
  final wave = sin(t * 0.25) * 3;
  c.drawPath(
      Path()
        ..moveTo(-8, -12)
        ..quadraticBezierTo(-16, -14 + wave, -22, -9 + wave)
        ..lineTo(-20, -4 + wave)
        ..quadraticBezierTo(-14, -8, -8, -7)
        ..close(),
      _f(const Color(0xFFD62F45)));
  final body = frenzy
      ? _radial(-4, -22, 18, const Color(0xFFFFFFFF), HSVColor.fromAHSV(1, (t * 6) % 360.0, 0.35, 1).toColor())
      : _radial(-4, -22, 18, const Color(0xFFFFFFFF), const Color(0xFFB8D6F5));
  c.drawCircle(const Offset(0, -15), 14, body);
  for (final o in const [Offset(-7, -27), Offset(0, -30), Offset(7, -27)]) {
    c.drawCircle(o, 4.5, body);
  }
  _oval(c, 5, -17, 8, 7, _f(const Color(0xFFD3EBFF)));
  final blink = t % 200 < 6;
  if (blink) {
    final lp = Paint()
      ..color = const Color(0xFF1B2A4A)
      ..strokeWidth = 1.8;
    c.drawLine(const Offset(1, -19), const Offset(5, -19), lp);
    c.drawLine(const Offset(7, -19), const Offset(11, -19), lp);
  } else {
    _oval(c, 3, -19, 2.2, 3.2, _f(const Color(0xFF1B2A4A)));
    _oval(c, 9, -19, 2.2, 3.2, _f(const Color(0xFF1B2A4A)));
    c.drawCircle(const Offset(3.8, -20.3), 0.9, _f(Colors.white));
    c.drawCircle(const Offset(9.8, -20.3), 0.9, _f(Colors.white));
  }
  c.drawCircle(const Offset(0, -14), 2, _f(const Color(0x66FF8FA3)));
  c.drawCircle(const Offset(12, -14), 1.6, _f(const Color(0x66FF8FA3)));
  c.drawArc(Rect.fromCenter(center: const Offset(7, -14.5), width: 5, height: 4), 0.2, 2.6, false,
      Paint()
        ..color = const Color(0xFF1B2A4A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3);
  // scarf band
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-13, -11, 26, 5.5), const Radius.circular(3)),
      _f(const Color(0xFFE8394D)));
  for (var i = -10.0; i < 12; i += 6) {
    c.drawRect(Rect.fromLTWH(i, -11, 2, 5.5), _f(const Color(0xFFFFD9DE)));
  }
  _oval(c, throwing ? 16 : 10, throwing ? -15 : -7, 4.5, 4, body);
  if (flash) c.drawCircle(const Offset(0, -15), 16, _f(Colors.white.withValues(alpha: 0.5)));
  c.restore();
}

void drawEnemyBody(Canvas c, Enemy e, int t) {
  final cx = e.cx, by = e.y + e.h;
  c.save();
  c.translate(cx, by);
  if (e.state == 'dead') {
    c.translate(0, -12);
    c.rotate(e.spin);
    c.translate(0, 12);
  }
  if (e.state == 'spawn') {
    final s = min(1.0, e.t / 40);
    c.scale(s, s);
  }
  c.scale(e.dir.toDouble(), 1);
  final angry = e.angry > 0;
  switch (e.type) {
    case 'imp':
      final flick = sin(t * 0.4 + e.x) * 2;
      c.drawPath(
          Path()
            ..moveTo(-7, -18)
            ..quadraticBezierTo(-6, -30 - flick, 0, -34 - flick)
            ..quadraticBezierTo(2, -26, 7, -30 + flick)
            ..quadraticBezierTo(8, -22, 7, -18)
            ..close(),
          _f(const Color(0xFFFFB347)));
      c.drawCircle(const Offset(0, -11), 11,
          _radial(-3, -15, 14, angry ? const Color(0xFFFF6B6B) : const Color(0xFFFF8A5C), const Color(0xFFC21F3A)));
      c.drawPath(Path()
        ..moveTo(-9, -17)
        ..lineTo(-12, -24)
        ..lineTo(-5, -19), _f(const Color(0xFF6B1020)));
      c.drawPath(Path()
        ..moveTo(9, -17)
        ..lineTo(12, -24)
        ..lineTo(5, -19), _f(const Color(0xFF6B1020)));
      _eyes(c, 3, -12, const Color(0xFFFFF2C2), angry);
      _oval(c, -5, -1, 4, 2.5, _f(const Color(0xFF6B1020)));
      _oval(c, 5, -1, 4, 2.5, _f(const Color(0xFF6B1020)));
      break;
    case 'hopper':
      final squash = e.onGround ? 1.0 : 0.85;
      c.save();
      c.scale(1 / squash, squash);
      _oval(c, 0, -10, 13, 10, _radial(-3, -15, 16, const Color(0xFF9BE15D), const Color(0xFF2E7D32)));
      c.restore();
      c.drawPath(
          Path()
            ..moveTo(-2, -19)
            ..quadraticBezierTo(-10, -30, 2, -28)
            ..quadraticBezierTo(4, -22, -2, -19),
          _f(const Color(0xFF5BC236)));
      c.drawCircle(const Offset(-3, -18), 4.5, _f(const Color(0xFF2E7D32)));
      c.drawCircle(const Offset(6, -18), 4.5, _f(const Color(0xFF2E7D32)));
      _eyes(c, 1.5, -18.5, Colors.white, angry, gap: 9);
      c.drawLine(const Offset(2, -7), const Offset(10, -8), Paint()
        ..color = const Color(0xFF1B3A1C)
        ..strokeWidth = 1.5);
      break;
    case 'bat':
      final flap = e.snow > 0 ? 0.2 : sin(t * 0.5);
      for (final s in const [-1.0, 1.0]) {
        c.save();
        c.scale(s, 1);
        c.drawPath(
            Path()
              ..moveTo(5, -11)
              ..quadraticBezierTo(16, -22 - flap * 8, 22, -12 - flap * 10)
              ..lineTo(18, -9)
              ..lineTo(14, -10)
              ..lineTo(10, -6)
              ..close(),
            _f(const Color(0xFF4B2A7A)));
        c.restore();
      }
      c.drawCircle(const Offset(0, -10), 9, _radial(-2, -13, 11, const Color(0xFF9A6BD8), const Color(0xFF3B1F6B)));
      c.drawPath(Path()
        ..moveTo(-6, -16)
        ..lineTo(-5, -23)
        ..lineTo(-1, -17), _f(const Color(0xFF3B1F6B)));
      c.drawPath(Path()
        ..moveTo(6, -16)
        ..lineTo(5, -23)
        ..lineTo(1, -17), _f(const Color(0xFF3B1F6B)));
      _eyes(c, 1, -11, const Color(0xFFFFE066), angry, gap: 6, size: 2.2);
      break;
    default: // cinder
      c.drawCircle(const Offset(0, -11), 11, _radial(-3, -15, 14, const Color(0xFF5A5060), const Color(0xFF1E1A22)));
      final glow = 0.6 + sin(t * 0.2 + e.x) * 0.4;
      final crack = Paint()
        ..color = Color.lerp(const Color(0xFFFF5A1F), const Color(0xFFFFD36B), glow)!
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke;
      c.drawPath(
          Path()
            ..moveTo(-8, -4)
            ..lineTo(-3, -9)
            ..lineTo(-6, -15)
            ..moveTo(4, -2)
            ..lineTo(7, -8),
          crack);
      _eyes(c, 3, -13, const Color(0xFFFFB347), angry);
      _oval(c, -5, -1, 4, 2.5, _f(const Color(0xFF1E1A22)));
      _oval(c, 5, -1, 4, 2.5, _f(const Color(0xFF1E1A22)));
  }
  c.restore();
}

void _eyes(Canvas c, double x, double y, Color col, bool angry, {double gap = 7, double size = 2.6}) {
  c.drawCircle(Offset(x - gap / 2, y), size + 0.6, _f(col));
  c.drawCircle(Offset(x + gap / 2, y), size + 0.6, _f(col));
  c.drawCircle(Offset(x - gap / 2 + 0.8, y), size * 0.55, _f(const Color(0xFF111111)));
  c.drawCircle(Offset(x + gap / 2 + 0.8, y), size * 0.55, _f(const Color(0xFF111111)));
  final b = Paint()
    ..color = const Color(0xFF111111)
    ..strokeWidth = angry ? 2 : 1.4;
  c.drawLine(Offset(x - gap / 2 - 3, y - size - 2 - (angry ? 1 : 0)), Offset(x - gap / 2 + 2, y - size - 0.5), b);
  c.drawLine(Offset(x + gap / 2 + 3, y - size - 2 - (angry ? 1 : 0)), Offset(x + gap / 2 - 2, y - size - 0.5), b);
}

void drawEnemy(Canvas c, Enemy e, int t) {
  if (e.rolling || e.snow >= 4) {
    var cx = e.cx;
    final cy = e.y + e.h - 15;
    if (!e.rolling && e.encT > 330) cx += sin(e.encT * 1.3) * 1.5;
    _oval(c, cx, e.y + e.h, 14, 3, _f(const Color(0x40000020)));
    c.save();
    c.translate(cx, cy);
    c.drawCircle(Offset.zero, 16, _radial(-5, -6, 20, Colors.white, const Color(0xFFA9CDEE)));
    if (e.rolling) {
      c.rotate(e.roll);
      final sw = Paint()
        ..color = const Color(0x8078AADC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      c.drawArc(Rect.fromCircle(center: Offset.zero, radius: 10), 0, 2.2, false, sw);
      c.drawArc(Rect.fromCircle(center: Offset.zero, radius: 10), 3.14, 2.2, false, sw);
      c.drawCircle(const Offset(0, -12), 2, _f(const Color(0x8078AADC)));
    } else {
      // peeking eyes
      final eyeCol = e.type == 'hopper' ? const Color(0xFF2E7D32) : const Color(0xFFC21F3A);
      _oval(c, -4 + e.dir * 3, -2, 5, 4, _f(eyeCol.withValues(alpha: 0.35)));
      c.drawCircle(Offset(-5.0 + e.dir * 3, -2), 1.6, _f(const Color(0xFF111111)));
      c.drawCircle(Offset(1.0 + e.dir * 3, -2), 1.6, _f(const Color(0xFF111111)));
      c.drawCircle(const Offset(-6, -8), 3, _f(Colors.white.withValues(alpha: 0.9)));
    }
    c.restore();
    return;
  }
  if (e.state != 'dead') _oval(c, e.cx, e.y + e.h, 11, 3, _f(const Color(0x40000020)));
  drawEnemyBody(c, e, t);
  if (e.snow > 0 && e.state == 'live') {
    final f = e.snow / 4;
    c.save();
    final top = e.y + e.h - (e.h + 4) * f - 2;
    c.clipRect(Rect.fromLTWH(e.x - 6, top, e.w + 12, e.y + e.h - top + 2));
    final sp = _radial(e.cx - 4, e.cy - 6, 20, Colors.white, const Color(0xFFCFE4F7));
    c.drawCircle(Offset(e.cx, e.y + e.h - 11), 14, sp);
    c.restore();
    final rnd = Rng(e.hashCode & 0xffff);
    for (var i = 0; i < 4; i++) {
      c.drawCircle(Offset(e.x + rnd.next() * e.w, top + 1 + rnd.next() * 2), 3 + rnd.next() * 2, sp);
    }
  }
}

void drawItem(Canvas c, Item it, int t) {
  if (it.t > 480 && (it.t ~/ 6) % 2 == 0) return;
  final x = it.cx, y = it.y + it.h;
  final bob = sin((t + it.x) * 0.1) * 1.5;
  c.save();
  c.translate(x, y - 9 + bob);
  if (it.kind.startsWith('p')) {
    final col = {
      'pRed': const Color(0xFFFF4D6D),
      'pBlue': const Color(0xFF4D8DFF),
      'pYellow': const Color(0xFFFFD23F),
      'pGreen': const Color(0xFF3DDC84)
    }[it.kind]!;
    c.drawCircle(const Offset(0, 2), 12, _f(col.withValues(alpha: 0.25)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-3, -9, 6, 5), const Radius.circular(1)),
        _f(const Color(0xFFE6E6F0)));
    c.drawRect(const Rect.fromLTWH(-4, -11, 8, 3), _f(const Color(0xFF8D5A3B)));
    c.drawCircle(const Offset(0, 2), 7, _radial(-2, -1, 9, Colors.white, col));
    c.drawCircle(const Offset(-2.5, 0), 1.8, _f(Colors.white.withValues(alpha: 0.8)));
  } else {
    switch (it.kind) {
      case 'f0': // frost berries
        c.drawLine(const Offset(-3, -4), const Offset(1, -9), Paint()
          ..color = const Color(0xFF2E7D32)
          ..strokeWidth = 1.5);
        c.drawLine(const Offset(3, -4), const Offset(1, -9), Paint()
          ..color = const Color(0xFF2E7D32)
          ..strokeWidth = 1.5);
        c.drawCircle(const Offset(-4, 0), 4.5, _radial(-5, -2, 6, const Color(0xFFFFA3C4), const Color(0xFFC2185B)));
        c.drawCircle(const Offset(4, 1), 4.5, _radial(3, -1, 6, const Color(0xFFFFA3C4), const Color(0xFFC2185B)));
        break;
      case 'f1': // ice cream cone
        c.drawPath(Path()
          ..moveTo(-6, -1)
          ..lineTo(6, -1)
          ..lineTo(0, 10)
          ..close(), _f(const Color(0xFFE0A458)));
        c.drawCircle(const Offset(0, -4), 6.5, _radial(-2, -6, 8, Colors.white, const Color(0xFFFF9EC7)));
        c.drawCircle(const Offset(0, -10), 2, _f(const Color(0xFFE8394D)));
        break;
      case 'f2': // snow cake
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-8, -4, 16, 10), const Radius.circular(3)),
            _f(const Color(0xFFB0703A)));
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-8, -6, 16, 5), const Radius.circular(3)),
            _f(Colors.white));
        c.drawCircle(const Offset(0, -8), 2.5, _f(const Color(0xFFE8394D)));
        break;
      case 'f3': // crystal
        c.drawPath(
            Path()
              ..moveTo(0, -10)
              ..lineTo(7, -2)
              ..lineTo(0, 9)
              ..lineTo(-7, -2)
              ..close(),
            _linear(const Offset(-7, -10), const Offset(7, 9), [const Color(0xFFB9F6FF), const Color(0xFF3FA9F5)]));
        c.drawLine(const Offset(-7, -2), const Offset(7, -2), Paint()
          ..color = Colors.white70
          ..strokeWidth = 1);
        break;
      default: // golden snowflake
        final p = Paint()
          ..color = const Color(0xFFFFD23F)
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round;
        c.rotate(t * 0.03);
        for (var i = 0; i < 6; i++) {
          c.drawLine(Offset.zero, const Offset(0, -9), p);
          c.drawLine(const Offset(0, -5), const Offset(3, -7), p);
          c.drawLine(const Offset(0, -5), const Offset(-3, -7), p);
          c.rotate(pi / 3);
        }
    }
  }
  c.restore();
}

void drawBoss(Canvas c, Boss b, int t) {
  if (b.gone) return;
  c.save();
  if (b.dead) {
    c.translate(sin(t * 1.7) * 3, 0);
    c.saveLayer(null, Paint()..color = Colors.white.withValues(alpha: max(0, 1 - b.deadT / 120)));
  }
  final cx = b.cx, by = b.y + b.h;
  final hit = b.flash > 0;
  switch (b.kind) {
    case 0:
      _oval(c, cx, by, 44, 6, _f(const Color(0x50000020)));
      final stone = _radial(cx - 15, b.y + 20, 70, hit ? Colors.white : const Color(0xFF9AA6B8), const Color(0xFF465166));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(b.x + 6, b.y + 10, b.w - 12, b.h - 14), const Radius.circular(26)), stone);
      final sw = sin(b.t * 0.1) * 4;
      c.drawCircle(Offset(b.x + 4, b.y + 50 + sw), 14, stone);
      c.drawCircle(Offset(b.x + b.w - 4, b.y + 50 - sw), 14, stone);
      _oval(c, b.x + 24, by - 3, 14, 7, stone);
      _oval(c, b.x + b.w - 24, by - 3, 14, 7, stone);
      c.drawPath(
          Path()
            ..moveTo(b.x + 10, b.y + 22)
            ..quadraticBezierTo(cx, b.y - 2, b.x + b.w - 10, b.y + 22)
            ..quadraticBezierTo(cx + 10, b.y + 30, cx, b.y + 24)
            ..quadraticBezierTo(cx - 14, b.y + 32, b.x + 10, b.y + 22),
          _f(Colors.white));
      final eye = _f(Color.lerp(const Color(0xFFFFB347), const Color(0xFFFF3D3D), b.hp < b.maxHp / 2 ? 1 : 0)!);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 22, b.y + 36, 14, 8), const Radius.circular(4)), eye);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx + 8, b.y + 36, 14, 8), const Radius.circular(4)), eye);
      c.drawLine(Offset(cx - 14, b.y + 60), Offset(cx + 14, b.y + 60), Paint()
        ..color = const Color(0xFF2C3444)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round);
      for (final o in [Offset(b.x + 22, b.y + 70), Offset(b.x + 64, b.y + 52)]) {
        c.drawLine(o, o + const Offset(8, 6), Paint()
          ..color = const Color(0xFF39425A)
          ..strokeWidth = 2);
      }
      break;
    case 1:
      final flap = b.mode == 'swoop' ? 0.2 : sin(t * 0.2);
      final wing = _f(hit ? Colors.white : const Color(0xFF3E3A78));
      for (final s in const [-1.0, 1.0]) {
        c.save();
        c.translate(cx, b.y + 30);
        c.scale(s, 1);
        c.drawPath(
            Path()
              ..moveTo(20, -10)
              ..quadraticBezierTo(60, -30 - flap * 20, 76, 6 - flap * 16)
              ..lineTo(64, 4)
              ..lineTo(58, 14)
              ..lineTo(48, 10)
              ..lineTo(40, 20)
              ..quadraticBezierTo(26, 14, 20, 10)
              ..close(),
            wing);
        c.restore();
      }
      _oval(c, cx, b.y + 34, 32, 30, _radial(cx - 8, b.y + 22, 40, hit ? Colors.white : const Color(0xFF8E86E0), const Color(0xFF332C70)));
      _oval(c, cx, b.y + 44, 18, 16, _f(const Color(0xFFD9D4FF)));
      for (var i = 0; i < 3; i++) {
        c.drawArc(Rect.fromCenter(center: Offset(cx - 8 + i * 8, b.y + 44 + (i % 2) * 6), width: 8, height: 6), 0, pi, false,
            Paint()
              ..color = const Color(0xFF8E86E0)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5);
      }
      c.drawPath(Path()
        ..moveTo(cx - 26, b.y + 12)
        ..lineTo(cx - 30, b.y - 6)
        ..lineTo(cx - 14, b.y + 6), _f(const Color(0xFF332C70)));
      c.drawPath(Path()
        ..moveTo(cx + 26, b.y + 12)
        ..lineTo(cx + 30, b.y - 6)
        ..lineTo(cx + 14, b.y + 6), _f(const Color(0xFF332C70)));
      for (final s in const [-1.0, 1.0]) {
        c.drawCircle(Offset(cx + s * 12, b.y + 22), 10, _f(const Color(0xFFFFE066)));
        c.drawCircle(Offset(cx + s * 12, b.y + 23), 5, _f(const Color(0xFF111111)));
        c.drawCircle(Offset(cx + s * 12 - 2, b.y + 20), 1.8, _f(Colors.white));
      }
      c.drawPath(Path()
        ..moveTo(cx - 5, b.y + 28)
        ..lineTo(cx + 5, b.y + 28)
        ..lineTo(cx, b.y + 37)
        ..close(), _f(const Color(0xFFFFB347)));
      if (b.mode == 'hover' && t % 40 < 20) {
        c.drawLine(Offset(cx - 40, b.y - 4), Offset(cx - 34, b.y + 6), Paint()
          ..color = const Color(0xFF9BF6FF)
          ..strokeWidth = 2);
      }
      break;
    default:
      _oval(c, cx, by, 46, 6, _f(const Color(0x50000020)));
      final body = _radial(cx - 15, b.y + 30, 70, hit ? Colors.white : const Color(0xFF5A5060), const Color(0xFF17131B));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(b.x + 8, b.y + 22, b.w - 16, b.h - 26), const Radius.circular(30)), body);
      for (var i = 0; i < 5; i++) {
        final fx = b.x + 18 + i * 13.0, fl = sin(t * 0.3 + i) * 4;
        c.drawPath(
            Path()
              ..moveTo(fx - 7, b.y + 26)
              ..quadraticBezierTo(fx - 4, b.y + 6 - fl, fx, b.y - 2 - fl - (i == 2 ? 8 : 0))
              ..quadraticBezierTo(fx + 4, b.y + 6, fx + 7, b.y + 26)
              ..close(),
            _f(i.isEven ? const Color(0xFFFFB347) : const Color(0xFFFF6A2E)));
      }
      c.drawRect(Rect.fromLTWH(b.x + 12, b.y + 20, b.w - 24, 8), _f(const Color(0xFFFFD23F)));
      final glow = 0.5 + sin(t * 0.15) * 0.5;
      final crack = Paint()
        ..color = Color.lerp(const Color(0xFFFF5A1F), const Color(0xFFFFD36B), glow)!
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke;
      c.drawPath(
          Path()
            ..moveTo(b.x + 20, by - 10)
            ..lineTo(b.x + 30, by - 30)
            ..lineTo(b.x + 24, by - 44)
            ..moveTo(b.x + b.w - 18, by - 14)
            ..lineTo(b.x + b.w - 28, by - 34),
          crack);
      for (final s in const [-1.0, 1.0]) {
        c.drawCircle(Offset(cx + s * 13, b.y + 44), 7, _f(const Color(0xFFFFB347)));
        c.drawCircle(Offset(cx + s * 13 + 1, b.y + 45), 3, _f(const Color(0xFF3A0A0A)));
      }
      c.drawArc(Rect.fromCenter(center: Offset(cx, b.y + 60), width: 22, height: 10), 0, pi, false,
          Paint()
            ..color = const Color(0xFFFF6A2E)
            ..strokeWidth = 3
            ..style = PaintingStyle.stroke);
      _oval(c, b.x + 22, by - 4, 15, 7, body);
      _oval(c, b.x + b.w - 22, by - 4, 15, 7, body);
  }
  if (b.dead) c.restore();
  c.restore();
}

void drawWraith(Canvas c, Wraith w, int t) {
  final a = 0.55 + sin(t * 0.1) * 0.2;
  c.save();
  c.translate(w.x, w.y);
  final p = Path()..moveTo(-16, 0);
  p.quadraticBezierTo(-16, -22, 0, -22);
  p.quadraticBezierTo(16, -22, 16, 0);
  for (var i = 0; i < 4; i++) {
    final x = 16 - i * 8.0;
    p.quadraticBezierTo(x - 2, 16 + sin(t * 0.2 + i) * 4, x - 8, 10);
  }
  p.close();
  c.drawPath(p, _f(const Color(0xFFCFF4FF).withValues(alpha: a)));
  c.drawCircle(const Offset(-6, -8), 3.5, _f(const Color(0xFF0B1530)));
  c.drawCircle(const Offset(6, -8), 3.5, _f(const Color(0xFF0B1530)));
  _oval(c, 0, 2, 4, 5, _f(const Color(0xFF0B1530)));
  c.restore();
}

// ------------------------------------------------------------------ painter
class GamePainter extends CustomPainter {
  final Game g;
  ui.Picture? _bg;
  int _bgVer = -1;
  final amb = <List<double>>[];
  GamePainter(this.g, Listenable repaint) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / gw;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(s);
    if (g.shake > 0) canvas.translate((g.r() - 0.5) * g.shake, (g.r() - 0.5) * g.shake);
    if (_bgVer != g.bgVersion || _bg == null) {
      _bg = recordBackground(g, withTiles: g.state != 'title' && g.state != 'select');
      _bgVer = g.bgVersion;
      amb.clear();
      for (var i = 0; i < 50; i++) {
        amb.add([g.r() * gw, g.r() * gh, 0.3 + g.r() * 0.8, g.r() * 6, 1 + g.r() * 2]);
      }
    }
    canvas.drawPicture(_bg!);
    final st = worldStyles[g.world];
    final t = g.frame;
    // ambient weather
    for (final a in amb) {
      if (g.world == 2) {
        a[1] -= a[2] * 0.7;
        a[0] += sin(t * 0.02 + a[3]) * 0.3;
      } else if (g.world == 1) {
        a[1] -= a[2] * 0.2;
      } else {
        a[1] += a[2];
        a[0] += sin(t * 0.02 + a[3]) * 0.4;
      }
      if (a[1] > gh) a[1] = -4;
      if (a[1] < -4) a[1] = gh;
      if (a[0] > gw) a[0] = 0;
      if (a[0] < 0) a[0] = gw;
      canvas.drawCircle(Offset(a[0], a[1]), a[4], _f(st.amb.withValues(alpha: g.world == 0 ? 0.75 : 0.5)));
    }
    if (g.state == 'title' || g.state == 'select') {
      _titleScene(canvas, t);
      canvas.restore();
      return;
    }
    for (final it in g.items) {
      drawItem(canvas, it, t);
    }
    for (final e in g.enemies) {
      if (e.state == 'spawn' && (t ~/ 4) % 2 == 0 && e.t < 40) {
        canvas.drawCircle(Offset(e.cx, e.cy), 16 * (1 - e.t / 40), _f(Colors.white.withValues(alpha: 0.5)));
      }
      drawEnemy(canvas, e, t);
    }
    final b = g.boss;
    if (b != null) drawBoss(canvas, b, t);
    final p = g.p;
    if (p.alive) {
      if (p.inv == 0 || (t ~/ 4) % 2 == 0) {
        if (p.speed > 0 && p.walking) {
          for (var i = 1; i <= 2; i++) {
            canvas.drawLine(Offset(p.cx - p.dir * (14 + i * 5), p.y + 8 + i * 6), Offset(p.cx - p.dir * (24 + i * 5), p.y + 8 + i * 6),
                Paint()
                  ..color = Colors.white.withValues(alpha: 0.6)
                  ..strokeWidth = 2);
          }
        }
        drawPip(canvas, p.cx, p.y + p.h, p.dir, p.anim,
            walk: p.walking, throwing: p.throwT > 0, frenzy: p.frenzy > 0);
      }
    } else {
      canvas.save();
      canvas.translate(p.cx, p.y + p.h / 2);
      canvas.rotate(p.deadT * 0.2);
      drawPip(canvas, 0, p.h / 2, p.dir, 0);
      canvas.restore();
    }
    for (final sh in g.shots) {
      final a = sh.fall > 0 ? 1 - sh.fall / 16 : 1.0;
      canvas.drawCircle(Offset(sh.x - sh.vx * 1.2, sh.y), sh.r * 0.6, _f(Colors.white.withValues(alpha: 0.3 * a)));
      canvas.drawCircle(Offset(sh.x, sh.y), sh.r, _radial(sh.x - 2, sh.y - 2, sh.r + 2, Colors.white.withValues(alpha: a), const Color(0xFF9FD0FF).withValues(alpha: a)));
    }
    for (final h in g.hazards) {
      if (h.kind == 'fire') {
        canvas.drawCircle(Offset(h.x, h.y), h.r + 3, _f(const Color(0x55FF6A2E)));
        canvas.drawCircle(Offset(h.x, h.y), h.r, _radial(h.x - 1, h.y - 1, h.r, const Color(0xFFFFF3A0), const Color(0xFFFF6A2E)));
      } else if (h.kind == 'rock') {
        canvas.drawCircle(Offset(h.x, h.y), h.r, _radial(h.x - 3, h.y - 3, h.r + 2, const Color(0xFFB0A8BC), const Color(0xFF4A4458)));
      } else {
        canvas.drawPath(
            Path()
              ..moveTo(h.x, h.y + h.r + 4)
              ..lineTo(h.x + 5, h.y - h.r)
              ..lineTo(h.x - 5, h.y - h.r)
              ..close(),
            _f(const Color(0xFFBFEFFF)));
      }
    }
    final w = g.wraith;
    if (w != null) drawWraith(canvas, w, t);
    for (final q in g.parts) {
      canvas.drawCircle(Offset(q.x, q.y), q.r * (q.life / q.max), _f(Color(q.color).withValues(alpha: (q.life / q.max).clamp(0, 1))));
    }
    for (final tx in g.texts) {
      final big = tx.text.length > 6 && !RegExp(r'^\d+$').hasMatch(tx.text);
      drawText(canvas, tx.text, tx.x, tx.y, big ? 26 : 13, big ? const Color(0xFFFFE066) : Colors.white);
    }
    _hud(canvas, t);
    _overlayText(canvas, t);
    canvas.restore();
  }

  void _titleScene(Canvas c, int t) {
    c.drawRect(const Rect.fromLTWH(0, gh - 70, gw, 70),
        _linear(const Offset(0, gh - 70), const Offset(0, gh), [const Color(0xFFEAF6FF), const Color(0xFFBFD9F2)]));
    final x = gw / 2 + sin(t * 0.01) * 140;
    final dir = cos(t * 0.01) >= 0 ? 1 : -1;
    drawPip(c, x, gh - 40, dir, t, walk: true);
    final e = Enemy('imp', x + dir * 70 - 12, gh - 64, dir, 0)
      ..state = 'live'
      ..snow = (t ~/ 50) % 5;
    drawEnemy(c, e, t);
  }

  void _hud(Canvas c, int t) {
    c.drawRect(const Rect.fromLTWH(0, 0, gw, 24), _f(const Color(0x880B1530)));
    drawText(c, g.score.toString().padLeft(7, '0'), 10, 12, 15, Colors.white, align: TextAlign.left, stroke: false);
    drawText(c, 'STAGE ${g.level}', gw / 2, 12, 15, const Color(0xFFFFE066), stroke: false);
    for (var i = 0; i < min(g.lives, 6); i++) {
      final x = gw - 120 + i * 14.0;
      c.drawCircle(Offset(x, 12), 5.5, _f(Colors.white));
      c.drawRect(Rect.fromLTWH(x - 5.5, 13, 11, 2.5), _f(const Color(0xFFE8394D)));
    }
    var px = 120.0;
    final p = g.p;
    void pot(Color col, int n) {
      for (var i = 0; i < n; i++) {
        c.drawCircle(Offset(px, 12), 4.5, _f(col));
        px += 11;
      }
    }

    pot(const Color(0xFFFF4D6D), p.speed);
    pot(const Color(0xFF4D8DFF), p.power);
    pot(const Color(0xFFFFD23F), p.range);
    if (p.frenzy > 0) pot(const Color(0xFF3DDC84), 1);
    final b = g.boss;
    if (b != null && !b.gone) {
      final rr = RRect.fromRectAndRadius(const Rect.fromLTWH(gw / 2 - 110, 30, 220, 9), const Radius.circular(5));
      c.drawRRect(rr, _f(const Color(0xAA0B1530)));
      c.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(gw / 2 - 110, 30, 220 * (b.hp / b.maxHp), 9), const Radius.circular(5)),
          _f(const Color(0xFFFF5D73)));
    }
  }

  void _overlayText(Canvas c, int t) {
    if (g.state == 'intro') {
      final a = min(1.0, g.stateT / 15);
      c.drawRect(const Rect.fromLTWH(0, gh / 2 - 46, gw, 92), _f(Color.fromRGBO(11, 21, 48, 0.55 * a)));
      drawText(c, g.level % 10 == 0 ? 'BOSS STAGE' : 'STAGE ${g.level}', gw / 2, gh / 2 - 12, 38, Colors.white);
      drawText(c, worldNames[g.world], gw / 2, gh / 2 + 24, 16, worldStyles[g.world].accent);
    } else if (g.state == 'clear') {
      drawText(c, 'STAGE CLEAR!', gw / 2, gh / 2 - 20, 38, const Color(0xFFFFE066));
      if (g.clearBonus > 0) drawText(c, 'Time bonus ${g.clearBonus}', gw / 2, gh / 2 + 18, 16, Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant GamePainter old) => true;
}
