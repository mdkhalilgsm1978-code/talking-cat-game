# Credits

## Original work
- **Cat character ("Mimi")**: original orange kitten design drawn in code
  with Flutter `CustomPainter` vector shapes (`lib/cat.dart`). Not based
  on Talking Tom or any existing character.
- **Sidekick character ("Pip")**: original little purple sidekick, also
  drawn in code with `CustomPainter` vector shapes. Not based on any
  existing character.
- **Rooms, wardrobe, decoration and mini-game art**: original vector
  drawing in code (Flutter `CustomPainter` / Flame components).
- **App icons**: original orange kitten face on a teal-to-green gradient,
  drawn with Python/Pillow by `tool/generate_icons.py` and stored in
  `assets/icon/` (launcher, round and adaptive-icon foreground variants
  for mdpi → xxxhdpi). No icon packs or stock images are used.
- **All music and sound effects**: original melodies and effects
  synthesized in code at runtime (`lib/synth.dart`) — 5 songs, 6 dance
  beats, background music, and effects including meow, purr, laugh,
  surprised, pop, chime, coin, chew, snore, splash and big splash, flush,
  brush, click, sneeze, burp, hiccup, cry, angry hiss/growl, yawn,
  rubber-duck squeak, blender motor, garden drum pads (kick, snare, hat,
  tom), jump, level-up fanfare, funny toot, kiss and boing. No audio
  files or samples from any third party are used.
- **UI icons**: Unicode emoji rendered by the device's own emoji font.
- **Game code**: written for this project.

No third-party art, music, photos or sound assets are included, so there
are no CC0 or stock assets to attribute.

## Open-source libraries
- Flutter SDK — BSD 3-Clause (Google)
- Flame — MIT (flame-engine.org)
- record — BSD 3-Clause
- just_audio — MIT
- shared_preferences — BSD 3-Clause (Flutter team)
- http — BSD 3-Clause (Dart team)
- path_provider — BSD 3-Clause (Flutter team)
- open_filex — MIT
- cupertino_icons — MIT

Build-time only (not shipped in the app):
- Python 3 + Pillow (PIL) — HPND licence; used by
  `tool/generate_icons.py` to draw the app icons and by
  `tool/patch_android.py` to patch the generated Android project.

## Privacy
The game collects no personal data. Voice activity detection runs
on-device; voice recordings are created only for the talk-back feature,
are stored in a temporary file on the device, replayed in a funny cat
voice, and deleted immediately afterwards. Nothing is uploaded anywhere.
The only network use is checking GitHub for app updates and downloading a
new APK when the player accepts an update.
