import 'package:audioplayers/audioplayers.dart';

/// Plays the generated sound effects and music loops in assets/audio.
class GameAudio {
  static const _sfx = [
    'jump', 'shoot', 'hit', 'freeze', 'kick', 'bump', 'kill', 'shatter', 'item', 'power', 'die',
    'stomp', 'clear', 'start', 'life', 'warn', 'fire', 'break', 'bosshit', 'bossdie', 'over'
  ];
  final _pool = <AudioPlayer>[];
  final _music = AudioPlayer();
  int _next = 0;
  bool musicOn = true, sfxOn = true, _ready = false;
  String _track = '';
  final _last = <String, int>{};

  Future<void> init() async {
    try {
      for (var i = 0; i < 6; i++) {
        final p = AudioPlayer();
        await p.setReleaseMode(ReleaseMode.stop);
        _pool.add(p);
      }
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.setVolume(0.45);
      _ready = true;
    } catch (_) {}
  }

  void play(String name) {
    if (!_ready || !sfxOn || !_sfx.contains(name)) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - (_last[name] ?? 0) < 45) return; // avoid stacking identical sounds
    _last[name] = now;
    final p = _pool[_next];
    _next = (_next + 1) % _pool.length;
    p.stop().then((_) => p.play(AssetSource('audio/$name.wav'), volume: 0.7)).catchError((_) {});
  }

  void music(String track) {
    _track = track;
    if (!_ready) return;
    if (!musicOn || track.isEmpty) {
      _music.stop().catchError((_) {});
      return;
    }
    _music.stop().then((_) => _music.play(AssetSource('audio/music_$track.wav'))).catchError((_) {});
  }

  void setMusic(bool on) {
    musicOn = on;
    music(_track);
  }

  void pause() => _music.pause().catchError((_) {});
  void resume() {
    if (musicOn && _track.isNotEmpty) _music.resume().catchError((_) {});
  }
}
