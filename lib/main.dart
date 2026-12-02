import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'audio.dart';
import 'game.dart';
import 'painter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const FrostfallApp());
}

class FrostfallApp extends StatelessWidget {
  const FrostfallApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Frostfall',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: Brightness.dark, useMaterial3: true, colorSchemeSeed: const Color(0xFF4F86C6)),
        home: const GameScreen(),
      );
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final game = Game();
  final input = Input();
  final audio = GameAudio();
  final repaint = ValueNotifier<int>(0);
  final focus = FocusNode();
  late final Ticker _ticker;
  late final GamePainter _painter;
  Duration _last = Duration.zero;
  double _acc = 0;
  String _shownState = '';
  bool _touch = !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
  SharedPreferences? _prefs;
  final _keys = <LogicalKeyboardKey>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _painter = GamePainter(game, repaint);
    game.onSfx = audio.play;
    game.onMusic = audio.music;
    game.onSave = _save;
    audio.init().then((_) => audio.music('w0'));
    _load();
    _ticker = createTicker(_tick)..start();
  }

  Future<void> _load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      game.maxLevel = _prefs!.getInt('maxLevel') ?? 1;
      game.best = _prefs!.getInt('best') ?? 0;
      audio.musicOn = _prefs!.getBool('music') ?? true;
      if (mounted) setState(() {});
    } catch (_) {}
  }

  void _save() {
    _prefs?.setInt('maxLevel', game.maxLevel);
    _prefs?.setInt('best', game.best);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s != AppLifecycleState.resumed && game.state == 'play') {
      game.state = 'paused';
      audio.pause();
      setState(() {});
    }
  }

  void _tick(Duration d) {
    final dt = (d - _last).inMicroseconds / 1000.0;
    _last = d;
    _acc += min(dt, 100);
    const step = 1000 / 60;
    while (_acc >= step) {
      if (game.state != 'paused') game.update(input);
      _acc -= step;
    }
    repaint.value++;
    if (_shownState != game.state) {
      _shownState = game.state;
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    focus.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ input
  KeyEventResult _onKey(FocusNode n, KeyEvent e) {
    final k = e.logicalKey;
    if (e is KeyDownEvent) {
      _keys.add(k);
      if (k == LogicalKeyboardKey.keyP || k == LogicalKeyboardKey.escape) _togglePause();
      if (k == LogicalKeyboardKey.keyM) _toggleMusic();
      if (k == LogicalKeyboardKey.enter) {
        if (game.state == 'title') _start(1);
        if (game.state == 'gameover') _start(game.level);
        if (game.state == 'victory') _toTitle();
      }
    } else if (e is KeyUpEvent) {
      _keys.remove(k);
    }
    bool any(List<LogicalKeyboardKey> ks) => ks.any(_keys.contains);
    input.left = any([LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.keyA]);
    input.right = any([LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.keyD]);
    input.jump = any([LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.keyW, LogicalKeyboardKey.keyZ, LogicalKeyboardKey.space]);
    input.fire = any([LogicalKeyboardKey.keyX, LogicalKeyboardKey.keyJ, LogicalKeyboardKey.keyK, LogicalKeyboardKey.shiftLeft]);
    return KeyEventResult.handled;
  }

  void _start(int lvl) {
    game.newGame(lvl);
    setState(() {});
  }

  void _toTitle() {
    game.state = 'title';
    game.world = 0;
    game.bgVersion++;
    audio.music('w0');
    setState(() {});
  }

  void _togglePause() {
    if (game.state == 'play') {
      game.state = 'paused';
      audio.pause();
    } else if (game.state == 'paused') {
      game.state = 'play';
      audio.resume();
    }
    setState(() {});
  }

  void _toggleMusic() {
    audio.setMusic(!audio.musicOn);
    _prefs?.setBool('music', audio.musicOn);
    setState(() {});
  }

  // ------------------------------------------------------------ layout
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF070D20),
      body: Focus(
        focusNode: focus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: Listener(
          onPointerDown: (e) {
            if (e.kind == PointerDeviceKind.touch && !_touch) setState(() => _touch = true);
          },
          child: LayoutBuilder(builder: (context, box) {
            final pad = MediaQuery.paddingOf(context);
            final portrait = box.maxHeight > box.maxWidth;
            var avW = box.maxWidth - pad.left - pad.right, avH = box.maxHeight - pad.top - pad.bottom;
            if (_touch && portrait) avH -= 170;
            if (_touch && !portrait) avW -= 300;
            final scale = max(0.1, min(avW / gw, avH / gh));
            final w = gw * scale, h = gh * scale;
            final left = (box.maxWidth - w) / 2;
            final top = _touch && portrait ? pad.top + max(0.0, (avH - h) / 2) : (box.maxHeight - h) / 2;
            return Stack(children: [
              Positioned(
                left: left,
                top: top,
                width: w,
                height: h,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Stack(fit: StackFit.expand, children: [
                    RepaintBoundary(child: CustomPaint(painter: _painter)),
                    ..._overlay(scale),
                  ]),
                ),
              ),
              if (_touch && (game.state == 'play' || game.state == 'clear' || game.state == 'intro')) ..._controls(pad),
            ]);
          }),
        ),
      ),
    );
  }

  List<Widget> _controls(EdgeInsets pad) => [
        Positioned(
          left: pad.left + 16,
          bottom: pad.bottom + 18,
          child: _DPad(onChange: (l, r) {
            input.left = l;
            input.right = r;
          }),
        ),
        Positioned(
          right: pad.right + 16,
          bottom: pad.bottom + 18,
          child: Row(children: [
            _HoldButton(label: 'SNOW', color: const Color(0xFF4F86C6), onChange: (v) => input.fire = v),
            const SizedBox(width: 14),
            Padding(
              padding: const EdgeInsets.only(bottom: 36),
              child: _HoldButton(label: 'JUMP', color: const Color(0xFFE8394D), onChange: (v) => input.jump = v),
            ),
          ]),
        ),
      ];

  List<Widget> _overlay(double scale) {
    final s = game.state;
    final topBar = Positioned(
      top: 0,
      right: 0,
      child: Row(children: [
        _iconBtn(audio.musicOn ? Icons.music_note : Icons.music_off, _toggleMusic, scale),
        _iconBtn(Icons.pause, _togglePause, scale),
      ]),
    );
    switch (s) {
      case 'title':
        return [
          _panel(Column(mainAxisSize: MainAxisSize.min, children: [
            const _Logo(),
            const SizedBox(height: 4),
            const Text('Freeze them. Kick them. Clear the valley.',
                style: TextStyle(color: Color(0xFFDDEEFF), fontSize: 15)),
            const SizedBox(height: 18),
            _menuBtn('Play', () => _start(1), primary: true),
            const SizedBox(height: 10),
            _menuBtn('Stages', () => setState(() => game.state = 'select')),
            const SizedBox(height: 12),
            Text('Best ${game.best}   ·   Reached stage ${game.maxLevel}',
                style: const TextStyle(color: Color(0xFFB8CCE6), fontSize: 13)),
            if (!_touch) ...[
              const SizedBox(height: 8),
              const Text('Arrows move · Z / Space jump · X throw snow · P pause',
                  style: TextStyle(color: Color(0xFF8FA6C6), fontSize: 12)),
            ],
          ])),
        ];
      case 'select':
        return [
          _panel(Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Choose a stage', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white)),
            const SizedBox(height: 10),
            for (var w = 0; w < 3; w++) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Text(worldNames[w], style: TextStyle(color: worldStyles[w].accent, fontWeight: FontWeight.w800, fontSize: 13)),
              ),
              const SizedBox(height: 4),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (var i = 1; i <= 10; i++) _stageBtn(w * 10 + i),
              ]),
              const SizedBox(height: 8),
            ],
            _menuBtn('Back', () => setState(() => game.state = 'title')),
          ]), maxW: 460),
        ];
      case 'paused':
        return [
          _panel(Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Paused', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: Colors.white)),
            const SizedBox(height: 16),
            _menuBtn('Resume', _togglePause, primary: true),
            const SizedBox(height: 10),
            _menuBtn('Quit to title', _toTitle),
          ])),
        ];
      case 'gameover':
        return [
          topBar,
          _panel(Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Game over', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Color(0xFFFF8FA3))),
            const SizedBox(height: 6),
            Text('Score ${game.score}', style: const TextStyle(fontSize: 18, color: Colors.white)),
            const SizedBox(height: 16),
            _menuBtn('Continue from stage ${game.level}', () => _start(game.level), primary: true),
            const SizedBox(height: 10),
            _menuBtn('Title', _toTitle),
          ])),
        ];
      case 'victory':
        return [
          _panel(Column(mainAxisSize: MainAxisSize.min, children: [
            const _Logo(),
            const SizedBox(height: 8),
            const Text('All 30 stages cleared!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFFFFE066))),
            const SizedBox(height: 6),
            Text('Final score ${game.score}', style: const TextStyle(fontSize: 18, color: Colors.white)),
            const SizedBox(height: 16),
            _menuBtn('Title', _toTitle, primary: true),
          ])),
        ];
      default:
        return [topBar];
    }
  }

  Widget _iconBtn(IconData i, VoidCallback f, double scale) => SizedBox(
        width: max(36, 30 * scale),
        height: max(36, 24 * scale),
        child: IconButton(
          padding: EdgeInsets.zero,
          iconSize: max(18, 16 * scale),
          onPressed: f,
          icon: Icon(i, color: Colors.white),
        ),
      );

  Widget _panel(Widget child, {double maxW = 380}) => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            constraints: BoxConstraints(maxWidth: maxW),
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xCC0B1530),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0x55BFE3F7), width: 1.5),
            ),
            child: child,
          ),
        ),
      );

  Widget _menuBtn(String label, VoidCallback f, {bool primary = false}) => SizedBox(
        width: 240,
        height: 46,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: primary ? const Color(0xFFE8394D) : const Color(0xFF2A4C80),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: f,
          child: Text(label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white)),
        ),
      );

  Widget _stageBtn(int n) {
    final open = n <= game.maxLevel;
    final w = (n - 1) ~/ 10;
    return SizedBox(
      width: 34,
      height: 34,
      child: TextButton(
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: open ? worldStyles[w].tile[2] : const Color(0x33FFFFFF),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        onPressed: open ? () => _start(n) : null,
        child: open
            ? Text(n % 10 == 0 ? '★' : '$n', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))
            : const Icon(Icons.lock, size: 14, color: Color(0x88FFFFFF)),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();
  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 52, fontWeight: FontWeight.w900, letterSpacing: 1, height: 1);
    return Stack(children: [
      Text('FROSTFALL',
          style: style.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 8
                ..color = const Color(0xFF16305E))),
      ShaderMask(
        shaderCallback: (r) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Color(0xFF9FD0FF)],
        ).createShader(r),
        child: Text('FROSTFALL', style: style.copyWith(color: Colors.white)),
      ),
    ]);
  }
}

class _HoldButton extends StatefulWidget {
  final String label;
  final Color color;
  final ValueChanged<bool> onChange;
  const _HoldButton({required this.label, required this.color, required this.onChange});
  @override
  State<_HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<_HoldButton> {
  final _ptrs = <int>{};
  void _set() {
    widget.onChange(_ptrs.isNotEmpty);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final on = _ptrs.isNotEmpty;
    return Listener(
      onPointerDown: (e) {
        _ptrs.add(e.pointer);
        _set();
      },
      onPointerUp: (e) {
        _ptrs.remove(e.pointer);
        _set();
      },
      onPointerCancel: (e) {
        _ptrs.remove(e.pointer);
        _set();
      },
      child: Container(
        width: 78,
        height: 78,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.color.withValues(alpha: on ? 0.85 : 0.45),
          border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 2),
        ),
        child: Text(widget.label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
      ),
    );
  }
}

class _DPad extends StatefulWidget {
  final void Function(bool l, bool r) onChange;
  const _DPad({required this.onChange});
  @override
  State<_DPad> createState() => _DPadState();
}

class _DPadState extends State<_DPad> {
  bool l = false, r = false;
  int? ptr;
  static const w = 156.0, h = 78.0;
  void _at(Offset p) {
    final dx = p.dx - w / 2;
    _setLR(dx < -6, dx > 6);
  }

  void _setLR(bool nl, bool nr) {
    if (nl == l && nr == r) return;
    l = nl;
    r = nr;
    widget.onChange(l, r);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    Widget arrow(IconData i, bool on) => Expanded(
          child: Container(
            margin: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: on ? 0.55 : 0.18),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(i, color: Colors.white, size: 40),
          ),
        );
    return Listener(
      onPointerDown: (e) {
        ptr = e.pointer;
        _at(e.localPosition);
      },
      onPointerMove: (e) {
        if (e.pointer == ptr) _at(e.localPosition);
      },
      onPointerUp: (e) {
        if (e.pointer == ptr) {
          ptr = null;
          _setLR(false, false);
        }
      },
      onPointerCancel: (e) {
        ptr = null;
        _setLR(false, false);
      },
      child: Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: const Color(0x330B1530),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 2),
        ),
        child: Row(children: [arrow(Icons.arrow_left_rounded, l), arrow(Icons.arrow_right_rounded, r)]),
      ),
    );
  }
}
