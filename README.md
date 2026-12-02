# Frostfall

An original single-screen snow platformer for **Android and iOS**, built with Flutter.
You play Pip, a small yeti. Throw snow at enemies until they freeze into snowballs, then kick
the balls so they roll across the stage, bounce off the walls and knock out every enemy in their path.

## What's in the game

- **30 stages in 3 worlds**: Frosted Pines (1–10), Crystal Caverns (11–20) and Ember Peak (21–30)
- **A boss every 10th stage**: Stone Golem, Storm Owl and Cinder King
- **4 enemy types**: ember imps (walk and jump), moss hoppers, gloom bats (fly, then drop when snowed)
  and cinders (shoot fireballs)
- **Combos**: one rolling ball that knocks out several enemies scores 200 → 400 → 800 … points.
  If one ball clears a stage with 3 or more knockouts, you get a jackpot.
- **Potions**: red makes you faster, blue makes bigger snowballs, yellow gives longer throws, and
  green triggers Blizzard (8 seconds of invincibility)
- **Hurry-up ghost**: a frost wraith comes after you if you take longer than 45 seconds on a stage
- An extra life every 50,000 points, a time bonus for each cleared stage, and saved progress
  (stage select and best score)
- Vector graphics that stay sharp on any screen, synthesized sound effects and a music loop for
  each world
- Touch controls on phones (D-pad, SNOW and JUMP buttons). Keyboard controls in a browser:
  arrow keys to move, Z or Space to jump, X to throw, P to pause, M for music.

## Build it

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.50 or newer).

```bash
flutter pub get
flutter run                     # on a plugged-in phone or an emulator
flutter build apk --release     # Android APK, written to build/app/outputs/flutter-apk/
flutter build ios --release     # iOS (needs a Mac with Xcode)
```

**No local setup:** push this folder to a GitHub repository. The workflow in
`.github/workflows/build.yml` builds the Android APK and an unsigned iOS build. Download them
from the run's **Artifacts** section on the Actions tab.

**iPhone installs / App Store:** open `ios/Runner.xcworkspace` in Xcode, choose your team under
*Signing & Capabilities*, change the bundle ID `com.frostfall.frostfall` to your own, then run
the app on your phone or archive it for the App Store.

## Code map

| File | What it holds |
| --- | --- |
| `lib/game.dart` | Physics, player, enemies, snow/kick/combo rules, bosses, items, stage generator |
| `lib/painter.dart` | All drawing: world backgrounds, tiles, characters, bosses, effects, HUD |
| `lib/main.dart` | App shell, game loop, touch + keyboard input, menus, saving |
| `lib/audio.dart` | Sound effects and music playback |
| `tool/make_audio.py` | Generates every sound file in `assets/audio` |
| `test/game_test.dart` | Plays all 30 stages with random input, checks combos, boss kills and platform reachability |
