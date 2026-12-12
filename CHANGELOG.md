# Changelog

All notable changes to Talking Cat are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/), and
versions follow [Semantic Versioning](https://semver.org/).

## [1.2.0] — Realistic rebuild

A full quality rebuild of Mimi and the game around her, done part by part.

### Changed
- **Realistic cat** — Mimi redrawn with layered fur texture, tabby
  striping, realistic eyes with limbal ring and highlights, pink nose
  with nostrils, long whiskers, fluffy striped tail, soft shadows and
  rim light. Pip the sidekick polished to match.
- **Animation** — smoothed pose channels (no snapping), lip-sync
  envelope, eyes follow your finger, idle look-around, ear twitches,
  walk/jump/wave/laugh/cry/angry/sleepy/yawn/sneeze/burp/hiccup/dizzy
  with eased envelopes.
- **Rooms** — illustrated room scenes: perspective plank floors,
  windows with daylight, furniture, garden and decoration variants.
- **Voice** — permission explanation, voice-activity auto-stop,
  silence ignored, pulsing mic with live level meter, "Listening..."
  bubble, music pauses so Mimi never records the game itself, replay
  in a high-pitched voice with lip sync. Recordings never leave the
  phone.
- **Reactions** — 34 variants with no immediate repeats, plus combos:
  3 fast head pets trigger a super-purr hearts burst; belly + tail in
  quick succession makes Mimi dizzy-giggle. Styled speech bubble with
  tail pointer.
- **Sound** — richer synthesized audio: formant meow, fluttering
  purr, descending laugh chirps, sharper sneeze, balloon pop, coin
  ding, wet chew, rattly snore, droplet splash, distinct drum pads.
- **Mini-games** — painted sprites: glossy fish with fins and
  stripes, balloons with strings, striped spinning ball with ground
  shadow, memory cards with paw-print backs and drawn faces, endless
  jump with parallax hills/clouds and a cactus obstacle.
- **Shop & HUD** — gradient cards with price pills, equipped check
  badge, level-lock badge, category tabs; glossy need-coloured
  bottom buttons with press animation, animated need bars, gold coins
  pill and XP level ring.

## [1.1.0] — Unreleased

A big content update: a new look, a new friend, and much more to do.

### Added
- **New orange kitten** — Mimi redrawn as a cuter orange kitten with
  stripes, big blue eyes and a cream muzzle, plus matching new app
  icons (launcher, round and adaptive-icon foreground, all densities).
- **Pip, the purple sidekick** — a second original character who
  reacts, squeaks and plays along with Mimi.
- **30+ reactions** — many new touch/talk reactions with new
  synthesized sounds: sneeze, burp, hiccup, cry, angry hiss, yawn,
  rubber-duck squeak, jump, kiss, boing and a funny little toot.
- **Voice activity detection** — Mimi notices when you start and stop
  talking and answers in her funny high-pitched cat voice, all
  processed on-device.
- **5+ rooms** — more places to visit and care for Mimi, including the
  garden.
- **Kitchen blender** — whizz up smoothies with a spinning blender
  (and its motor sound).
- **Garden drums** — four playable drum pads (kick, snare, hat, tom),
  every sound synthesized in code.
- **Wardrobe with 20+ items** — many more hats, glasses, bows, scarves
  and outfits to buy with coins.
- **Room decoration** — more wall colours, rugs, plants and furniture
  to make each room your own.
- **5 mini games with high scores** — two new games join Catch the
  Fish, Pop Balloons and Ball Bounce; best scores are saved.
- **Needs decay offline** — hunger, cleanliness, energy and happiness
  now also go down while the app is closed, so Mimi needs regular care.
- **Daily tasks** — small goals every day that reward coins.
- **Tutorial** — a friendly first-run walkthrough for new players.
- **Level ring UI** — XP progress shown as a ring around Mimi's
  portrait, with a level-up fanfare when you level up.

### Changed
- New synthesized sound set for the added reactions and activities
  (blender, drums, big splash, level-up fanfare and more) — still 100%
  original, generated in code, no audio files.

## [1.0.1]

### Changed
- Version bump released to verify the in-app update flow end to end:
  installed 1.0.0 copies detect this release on GitHub, show the
  changelog, download the signed APK with a progress bar and open the
  Android installer. Same permanent signing key, so it installs over
  1.0.0 keeping all progress.

## [1.0.0]

First release.

### Added
- **Talk back** — talk to Mimi and she repeats your words in a funny
  high-pitched cat voice with lip movement; recordings stay on-device
  and are deleted right after playback.
- **Touch reactions** — pet her head (purr), tickle her belly (laugh),
  pull her tail (surprised), tap her paw (high five).
- **5 original songs** with singing animation and floating notes, and
  **6 dance styles** with original beats.
- **Kitchen** — drag milk, fish, cake and fruit to her mouth, with
  chewing animation.
- **Bathroom** — soap & foam, shower rinse, towel drying, tooth
  brushing, toilet with flush.
- **Bedroom** — lights off, snoring, energy refills while she sleeps.
- **Playground** — 3 mini games: Catch the Fish, Pop Balloons and Ball
  Bounce, earning coins, with an animated Flame sparkle background.
- **Dress-up & decoration** — hats, glasses, bows, scarves, wall
  colours, rugs and plants, bought with coins.
- **Needs bars** — hunger, cleanliness, energy and happiness, saved on
  the device.
- **Daily reward** and **Settings** (sound, music, English/বাংলা).
- **In-app update** — checks GitHub Releases on start and from
  Settings, shows the changelog, downloads the new APK with a progress
  bar and opens the Android installer.
- All art drawn in code and all music/sound effects synthesized in
  code — no third-party assets (see [CREDITS.md](CREDITS.md)).

## 1.1.1
- Update-flow verification release.
