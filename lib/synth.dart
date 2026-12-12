import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Original sound synthesis: every sound in the game is generated in code
/// as a small WAV file. No third-party audio assets are used anywhere.
class Synth {
  static const int sampleRate = 22050;

  static double _midi(int note) => 440.0 * math.pow(2, (note - 69) / 12);

  /// Builds 16-bit mono WAV bytes from raw samples in [-1, 1].
  static Uint8List _wav(List<double> samples) {
    final data = ByteData(44 + samples.length * 2);
    void str(int offset, String s) {
      for (var i = 0; i < s.length; i++) {
        data.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    str(0, 'RIFF');
    data.setUint32(4, 36 + samples.length * 2, Endian.little);
    str(8, 'WAVE');
    str(12, 'fmt ');
    data.setUint32(16, 16, Endian.little);
    data.setUint16(20, 1, Endian.little); // PCM
    data.setUint16(22, 1, Endian.little); // mono
    data.setUint32(24, sampleRate, Endian.little);
    data.setUint32(28, sampleRate * 2, Endian.little);
    data.setUint16(32, 2, Endian.little);
    data.setUint16(34, 16, Endian.little);
    str(36, 'data');
    data.setUint32(40, samples.length * 2, Endian.little);
    for (var i = 0; i < samples.length; i++) {
      final v = samples[i].clamp(-1.0, 1.0);
      data.setInt16(44 + i * 2, (v * 32767).round(), Endian.little);
    }
    return data.buffer.asUint8List();
  }

  static Future<File> _write(String dir, String name, List<double> samples) async {
    final file = File('$dir/$name.wav');
    await file.writeAsBytes(_wav(samples), flush: true);
    return file;
  }

  /// A melody: list of [midiNote, beats]; midiNote 0 = rest.
  static List<double> _melody(List<List<num>> notes, double bpm,
      {double volume = 0.5, bool harmony = true}) {
    final beatSec = 60.0 / bpm;
    final samples = <double>[];
    for (final n in notes) {
      final midi = n[0].toInt();
      final count = (beatSec * n[1].toDouble() * sampleRate).round();
      if (midi == 0) {
        samples.addAll(List<double>.filled(count, 0));
        continue;
      }
      final freq = _midi(midi);
      final bass = _midi(midi - 24);
      for (var i = 0; i < count; i++) {
        final t = i / sampleRate;
        final env = math.min(1.0, i / (sampleRate * 0.02)) *
            math.exp(-2.2 * i / count);
        var v = math.sin(2 * math.pi * freq * t) * 0.75 +
            math.sin(2 * math.pi * freq * 2 * t) * 0.18;
        if (harmony) v += math.sin(2 * math.pi * bass * t) * 0.35;
        samples.add(v * env * volume);
      }
    }
    return samples;
  }

  static List<double> _glide(double from, double to, double seconds,
      {double volume = 0.55}) {
    final count = (seconds * sampleRate).round();
    final samples = <double>[];
    var phase = 0.0;
    for (var i = 0; i < count; i++) {
      final f = from + (to - from) * (i / count);
      phase += 2 * math.pi * f / sampleRate;
      final env = math.sin(math.pi * i / count);
      samples.add((math.sin(phase) * 0.8 + math.sin(phase * 2) * 0.2) *
          env *
          volume);
    }
    return samples;
  }

  static List<double> _noise(double seconds, double volume,
      {double decay = 3, int seed = 7}) {
    final rand = math.Random(seed);
    final count = (seconds * sampleRate).round();
    final samples = <double>[];
    var smooth = 0.0;
    for (var i = 0; i < count; i++) {
      smooth = smooth * 0.72 + (rand.nextDouble() * 2 - 1) * 0.28;
      final env = math.exp(-decay * i / count) *
          math.min(1.0, i / (sampleRate * 0.03));
      samples.add(smooth * env * volume);
    }
    return samples;
  }

  // ---------------------------------------------------------------- songs
  /// Five original children's melodies composed for this game.
  static final List<List<List<num>>> songNotes = [
    // 1. Sunny Morning
    [
      [72, 1], [76, 1], [79, 1], [76, 1], [81, 1], [79, 1], [76, 2],
      [74, 1], [76, 1], [74, 1], [72, 1], [74, 1], [72, 3], [0, 1],
      [72, 1], [76, 1], [79, 1], [76, 1], [81, 1], [84, 1], [81, 2],
      [79, 1], [76, 1], [74, 1], [76, 1], [72, 4],
    ],
    // 2. Fishy Wish
    [
      [69, 0.5], [72, 0.5], [76, 1], [74, 0.5], [72, 0.5], [69, 2],
      [67, 0.5], [69, 0.5], [72, 1], [71, 0.5], [69, 0.5], [67, 2],
      [69, 0.5], [72, 0.5], [76, 1], [79, 1], [76, 1], [74, 2],
      [72, 0.5], [74, 0.5], [72, 1], [69, 3], [0, 1],
    ],
    // 3. Moonlight Nap
    [
      [76, 2], [74, 1], [72, 1], [74, 2], [69, 2],
      [72, 2], [71, 1], [69, 1], [67, 2], [64, 2],
      [65, 2], [67, 1], [69, 1], [72, 2], [74, 2],
      [76, 2], [74, 1], [72, 1], [69, 4],
    ],
    // 4. Bouncy Paws
    [
      [72, 0.5], [72, 0.5], [79, 0.5], [79, 0.5], [81, 0.5], [81, 0.5], [79, 1],
      [77, 0.5], [77, 0.5], [76, 0.5], [76, 0.5], [74, 0.5], [74, 0.5], [72, 1],
      [79, 0.5], [79, 0.5], [77, 0.5], [77, 0.5], [76, 0.5], [76, 0.5], [74, 1],
      [79, 0.5], [79, 0.5], [77, 0.5], [77, 0.5], [76, 0.5], [76, 0.5], [74, 1],
      [72, 0.5], [72, 0.5], [79, 0.5], [79, 0.5], [81, 0.5], [81, 0.5], [79, 1],
      [77, 0.5], [77, 0.5], [76, 0.5], [76, 0.5], [74, 0.5], [74, 0.5], [72, 2],
    ],
    // 5. Rainbow Parade
    [
      [67, 1], [72, 1], [76, 1], [79, 1], [84, 1.5], [79, 0.5], [81, 2],
      [79, 1], [76, 1], [74, 1], [72, 1], [74, 2], [72, 2],
      [67, 1], [72, 1], [76, 1], [79, 1], [81, 1.5], [79, 0.5], [76, 2],
      [74, 1], [76, 1], [74, 1], [72, 1], [72, 4],
    ],
  ];

  static Future<File> song(String dir, int index) {
    final bpms = [112.0, 126.0, 84.0, 132.0, 118.0];
    return _write(dir, 'song$index',
        _melody(songNotes[index], bpms[index], volume: 0.5));
  }

  static double songSeconds(int index) {
    final bpms = [112.0, 126.0, 84.0, 132.0, 118.0];
    var beats = 0.0;
    for (final n in songNotes[index]) {
      beats += n[1].toDouble();
    }
    return beats * 60.0 / bpms[index];
  }

  // ---------------------------------------------------------------- dance
  /// Six original dance beats (bass line + clap noise), 8 seconds each.
  static Future<File> danceBeat(String dir, int style) {
    final roots = [45, 43, 47, 41, 48, 44];
    final bpms = [120.0, 132.0, 104.0, 140.0, 96.0, 126.0];
    final root = roots[style];
    final beatSec = 60.0 / bpms[style];
    final samples = <double>[];
    final rand = math.Random(11 + style);
    final pattern = [
      [0, 0, 7, 0, 3, 0, 7, 10],
      [0, 12, 0, 12, 0, 12, 10, 7],
      [0, 0, 0, 7, 0, 0, 3, 5],
      [0, 0, 12, 0, 10, 0, 7, 12],
      [0, 7, 0, 7, 3, 7, 5, 7],
      [0, 0, 10, 0, 0, 12, 10, 7],
    ][style];
    for (var bar = 0; bar < 4; bar++) {
      for (var step = 0; step < 8; step++) {
        final count = (beatSec / 2 * sampleRate).round();
        final freq = _midi(root + pattern[step]);
        for (var i = 0; i < count; i++) {
          final t = i / sampleRate;
          final env = math.exp(-4.5 * i / count);
          var v = math.sin(2 * math.pi * freq * t) * 0.65 * env;
          v += math.sin(2 * math.pi * freq * 2 * t) * 0.2 * env;
          if (step % 2 == 1 && i < sampleRate * 0.05) {
            v += (rand.nextDouble() * 2 - 1) * 0.22 *
                math.exp(-60 * t); // clap
          }
          if (i < sampleRate * 0.09) {
            v += math.sin(2 * math.pi * (120 - 700 * t) * t) * 0.5 *
                math.exp(-28 * t); // kick
          }
          samples.add(v * 0.8);
        }
      }
    }
    return _write(dir, 'dance$style', samples);
  }

  // ---------------------------------------------------------------- effects
  static Future<File> meow(String dir) {
    const seconds = 0.62;
    final count = (seconds * sampleRate).round();
    final samples = <double>[];
    var phase = 0.0;
    for (var i = 0; i < count; i++) {
      final p = i / count;
      // Pitch: rises to a peak, then falls (me-OW).
      final freq = p < 0.35
          ? 560 + 460 * (p / 0.35)
          : 1020 - 520 * ((p - 0.35) / 0.65);
      phase += 2 * math.pi * freq / sampleRate;
      // Formants sweep down as the vowel opens then closes.
      final f1 = 950 - 420 * p;
      final f2 = 2300 - 900 * p;
      var v = 0.0;
      for (var h = 1; h <= 7; h++) {
        final hf = freq * h;
        final g1 = math.exp(-math.pow((hf - f1) / 420, 2).toDouble());
        final g2 = math.exp(-math.pow((hf - f2) / 650, 2).toDouble());
        v += math.sin(phase * h) * (0.16 + 0.75 * g1 + 0.45 * g2) / h;
      }
      final env = math.pow(math.sin(math.pi * p), 0.7).toDouble();
      samples.add(v * env * 0.62);
    }
    return _write(dir, 'meow', samples);
  }

  static Future<File> purr(String dir) {
    // Low rumble: ~52 Hz fundamental + harmonics, amplitude-modulated
    // at ~25 Hz (the purr flutter) with a slow breathing swell.
    final count = (1.9 * sampleRate).round();
    final samples = <double>[];
    var smooth = 0.0;
    final rand = math.Random(31);
    for (var i = 0; i < count; i++) {
      final t = i / sampleRate;
      final flutter = 0.5 + 0.5 * math.sin(2 * math.pi * 25 * t);
      final am = 0.25 + 0.75 * flutter * flutter;
      final breath = 0.75 + 0.25 * math.sin(2 * math.pi * 0.55 * t);
      smooth = smooth * 0.86 + (rand.nextDouble() * 2 - 1) * 0.14;
      final tone = math.sin(2 * math.pi * 52 * t) * 0.62 +
          math.sin(2 * math.pi * 104 * t) * 0.3 +
          math.sin(2 * math.pi * 156 * t) * 0.14 +
          smooth * 0.35;
      final env = math.pow(math.sin(math.pi * i / count), 0.6).toDouble();
      samples.add(tone * am * breath * env * 0.78);
    }
    return _write(dir, 'purr', samples);
  }

  static Future<File> laugh(String dir) {
    // Descending "ha-ha-ha" chirps, each shorter and lower, with a
    // breathy noise edge.
    final samples = <double>[];
    for (var i = 0; i < 6; i++) {
      final chirp = _overlay(
        _glide(980 - i * 75, 600 - i * 55, 0.115, volume: 0.52),
        _noise(0.115, 0.16, decay: 6, seed: 95 + i),
      );
      samples.addAll(chirp);
      samples.addAll(_silence(0.045 + i * 0.008));
    }
    return _write(dir, 'laugh', samples);
  }

  static Future<File> surprised(String dir) =>
      _write(dir, 'surprised', _glide(500, 1400, 0.22, volume: 0.6));

  static Future<File> pop(String dir) => _write(
        dir,
        'pop',
        _overlay(
          _noise(0.05, 0.85, decay: 26, seed: 101),
          _glide(420, 130, 0.13, volume: 0.6),
        ),
      );

  static Future<File> chime(String dir) => _write(
      dir,
      'chime',
      _melody([
        [84, 0.5],
        [88, 0.5],
        [91, 1],
      ], 160, volume: 0.45, harmony: false));

  static Future<File> coin(String dir) {
    List<double> ding(double freq, double seconds, double vol) {
      final count = (seconds * sampleRate).round();
      return List<double>.generate(count, (i) {
        final t = i / sampleRate;
        final env = math.exp(-7 * t / seconds);
        return (math.sin(2 * math.pi * freq * t) * 0.7 +
                math.sin(2 * math.pi * freq * 2.76 * t) * 0.22 +
                math.sin(2 * math.pi * freq * 5.4 * t) * 0.08) *
            env *
            vol;
      });
    }

    return _write(dir, 'coin', [
      ...ding(1318, 0.14, 0.5),
      ...ding(1760, 0.42, 0.55),
    ]);
  }

  static Future<File> chew(String dir) {
    final samples = <double>[];
    for (var i = 0; i < 4; i++) {
      samples.addAll(_overlay(
        _noise(0.13, 0.62, decay: 11, seed: 20 + i),
        _glide(240 - i * 18, 105, 0.13, volume: 0.34),
      ));
      samples.addAll(_silence(0.15));
    }
    return _write(dir, 'chew', samples);
  }

  static Future<File> snore(String dir) {
    List<double> breath(int seed, bool inhale) {
      const seconds = 0.75;
      final count = (seconds * sampleRate).round();
      final rand = math.Random(seed);
      var smooth = 0.0;
      return List<double>.generate(count, (i) {
        final t = i / sampleRate;
        smooth = smooth * 0.8 + (rand.nextDouble() * 2 - 1) * 0.2;
        final rattle = inhale
            ? 0.55 + 0.45 * math.sin(2 * math.pi * 19 * t)
            : 1.0;
        final env = math.sin(math.pi * i / count);
        final tone =
            math.sin(2 * math.pi * (inhale ? 74 : 62) * t) * 0.3;
        return (smooth * 0.85 + tone) * rattle * env * 0.55;
      });
    }

    final samples = <double>[];
    for (var i = 0; i < 3; i++) {
      samples.addAll(breath(40 + i, true));
      samples.addAll(_silence(0.25));
      samples.addAll(breath(50 + i, false));
      samples.addAll(_silence(0.55));
    }
    return _write(dir, 'snore', samples);
  }

  static Future<File> splash(String dir) {
    var mix = _noise(1.4, 0.55, decay: 1.6, seed: 55);
    // Random droplet "plinks" scattered through the rush.
    final rand = math.Random(56);
    for (var d = 0; d < 9; d++) {
      final at = (rand.nextDouble() * 0.85 * sampleRate).round();
      final drop = _glide(900 + rand.nextDouble() * 700, 420, 0.09,
          volume: 0.22);
      final padded = [..._silence(at / sampleRate), ...drop];
      mix = _overlay(mix, padded, scale: 0.92);
    }
    return _write(dir, 'splash', mix);
  }

  static Future<File> flush(String dir) =>
      _write(dir, 'flush', _noise(1.8, 0.6, decay: 1.1, seed: 66));

  static Future<File> brush(String dir) {
    final samples = <double>[];
    for (var i = 0; i < 8; i++) {
      samples.addAll(_noise(0.09, 0.35, decay: 7, seed: 70 + i));
      samples.addAll(List<double>.filled((0.07 * sampleRate).round(), 0));
    }
    return _write(dir, 'brush', samples);
  }

  static Future<File> click(String dir) =>
      _write(dir, 'click', _glide(700, 500, 0.06, volume: 0.35));

  static List<double> _silence(double seconds) =>
      List<double>.filled((seconds * sampleRate).round(), 0);

  /// Mixes two sample lists together (the shorter one is padded with
  /// silence) and scales the result to avoid clipping.
  static List<double> _overlay(List<double> a, List<double> b,
      {double scale = 0.85}) {
    final count = math.max(a.length, b.length);
    return List<double>.generate(count, (i) {
      final va = i < a.length ? a[i] : 0.0;
      final vb = i < b.length ? b[i] : 0.0;
      return (va + vb) * scale;
    });
  }

  /// A little inhale, then a big "achoo!" burst.
  static Future<File> sneeze(String dir) {
    final burst = _overlay(
      _noise(0.24, 1.0, decay: 7, seed: 81),
      _glide(1100, 420, 0.24, volume: 0.55),
    );
    return _write(dir, 'sneeze', [
      ..._noise(0.2, 0.28, decay: 0.4, seed: 80),
      ..._silence(0.06),
      ...burst,
      ..._glide(520, 340, 0.16, volume: 0.35),
    ]);
  }

  /// A round, low tummy burp.
  static Future<File> burp(String dir) => _write(
        dir,
        'burp',
        _overlay(
          _glide(175, 68, 0.38, volume: 0.75),
          _noise(0.38, 0.4, decay: 2.2, seed: 82),
        ),
      );

  /// Two quick upward hiccups.
  static Future<File> hiccup(String dir) => _write(dir, 'hiccup', [
        ..._glide(520, 1150, 0.08, volume: 0.6),
        ..._silence(0.22),
        ..._glide(470, 1020, 0.08, volume: 0.55),
      ]);

  /// Two sad descending wails.
  static Future<File> cry(String dir) => _write(dir, 'cry', [
        ..._glide(920, 560, 0.38, volume: 0.5),
        ..._silence(0.14),
        ..._glide(860, 470, 0.5, volume: 0.5),
      ]);

  /// A hiss over a low growl, twice.
  static Future<File> angry(String dir) {
    List<double> hissGrowl(double from, double to, int seed) => _overlay(
          _glide(from, to, 0.55, volume: 0.6),
          _noise(0.55, 0.42, decay: 1.1, seed: seed),
        );
    return _write(dir, 'angry', [
      ...hissGrowl(210, 135, 83),
      ..._silence(0.12),
      ...hissGrowl(190, 120, 84),
    ]);
  }

  /// A slow sleepy yawn: pitch rises, then falls away.
  static Future<File> yawn(String dir) => _write(dir, 'yawn', [
        ..._glide(300, 660, 0.55, volume: 0.45),
        ..._glide(660, 270, 0.7, volume: 0.45),
      ]);

  /// Rubber-duck squeak: up, then back down.
  static Future<File> squeak(String dir) => _write(dir, 'squeak', [
        ..._glide(1250, 1950, 0.13, volume: 0.55),
        ..._glide(1950, 1280, 0.16, volume: 0.55),
      ]);

  /// Blender motor: a rising whine with harmonics and rushing noise,
  /// spinning up, running, then winding down.
  static Future<File> blender(String dir) {
    const seconds = 1.8;
    final count = (seconds * sampleRate).round();
    final samples = <double>[];
    final rand = math.Random(85);
    var phase = 0.0;
    var smooth = 0.0;
    for (var i = 0; i < count; i++) {
      final t = i / count; // 0..1 through the sound
      // Spin up over the first third, hold, wind down at the end.
      final speed = t < 0.33
          ? t / 0.33
          : (t > 0.8 ? 1 - (t - 0.8) / 0.2 : 1.0);
      final freq = 65 + 175 * speed;
      phase += 2 * math.pi * freq / sampleRate;
      smooth = smooth * 0.55 + (rand.nextDouble() * 2 - 1) * 0.45;
      final motor = math.sin(phase) * 0.45 +
          math.sin(phase * 2) * 0.28 +
          math.sin(phase * 3) * 0.16 +
          math.sin(phase * 5) * 0.08;
      final env = math.min(1.0, i / (sampleRate * 0.05)) *
          (0.35 + 0.65 * speed);
      samples.add((motor + smooth * 0.35) * env * 0.62);
    }
    return _write(dir, 'blender', samples);
  }

  /// Garden drum pads: 0 kick, 1 snare, 2 hat, 3 tom. All synthesized.
  static Future<File> drum(String dir, int pad) {
    final p = pad.clamp(0, 3);

    // Kick: deep pitch drop.
    List<double> kick() {
      final count = (0.4 * sampleRate).round();
      var phase = 0.0;
      return List<double>.generate(count, (i) {
        final t = i / sampleRate;
        final freq = 45 + 115 * math.exp(-22 * t);
        phase += 2 * math.pi * freq / sampleRate;
        return math.sin(phase) * math.exp(-9 * t) * 0.95;
      });
    }

    // Snare: bright noise burst over a short body tone.
    List<double> snare() {
      final count = (0.28 * sampleRate).round();
      final rand = math.Random(86);
      var previous = 0.0;
      return List<double>.generate(count, (i) {
        final t = i / sampleRate;
        final white = rand.nextDouble() * 2 - 1;
        final bright = white - previous; // crude high-pass
        previous = white;
        final env = math.exp(-16 * t);
        return (bright * 0.5 + math.sin(2 * math.pi * 190 * t) * 0.4) *
            env *
            0.8;
      });
    }

    // Hat: very short, very bright tick.
    List<double> hat() {
      final count = (0.09 * sampleRate).round();
      final rand = math.Random(87);
      var previous = 0.0;
      return List<double>.generate(count, (i) {
        final t = i / sampleRate;
        final white = rand.nextDouble() * 2 - 1;
        final bright = white - previous;
        previous = white;
        return bright * math.exp(-55 * t) * 0.55;
      });
    }

    // Tom: pitched drum, gliding down.
    List<double> tom() => _overlay(
          _glide(205, 95, 0.42, volume: 0.8),
          _noise(0.1, 0.3, decay: 8, seed: 88),
        );

    final samples = switch (p) {
      1 => snare(),
      2 => hat(),
      3 => tom(),
      _ => kick(),
    };
    return _write(dir, 'drum$p', samples);
  }

  /// A springy upward jump.
  static Future<File> jump(String dir) =>
      _write(dir, 'jump', _glide(340, 980, 0.24, volume: 0.6));

  /// Level-up fanfare: a bright rising arpeggio with a held finish.
  static Future<File> levelUp(String dir) => _write(
        dir,
        'levelup',
        _melody([
          [72, 0.5],
          [76, 0.5],
          [79, 0.5],
          [84, 1],
          [79, 0.5],
          [84, 0.5],
          [88, 1.5],
        ], 168, volume: 0.5),
      );

  /// A bigger, longer splash than [splash], with a second wave.
  static Future<File> splashBig(String dir) => _write(dir, 'splashbig', [
        ..._overlay(
          _noise(1.5, 0.85, decay: 1.2, seed: 89),
          _glide(700, 240, 0.5, volume: 0.3),
        ),
        ..._noise(0.9, 0.5, decay: 1.8, seed: 90),
      ]);

  /// A funny, tasteful little toot: a low buzz with a flutter.
  static Future<File> fart(String dir) {
    const seconds = 0.5;
    final count = (seconds * sampleRate).round();
    final samples = <double>[];
    var phase = 0.0;
    for (var i = 0; i < count; i++) {
      final t = i / sampleRate;
      final freq = 95 - 42 * (i / count);
      phase += 2 * math.pi * freq / sampleRate;
      final flutter = 0.65 + 0.35 * math.sin(2 * math.pi * 26 * t);
      final env = math.min(1.0, i / (sampleRate * 0.02)) *
          math.exp(-2.4 * i / count);
      final buzz = math.sin(phase) * 0.7 +
          math.sin(phase * 2) * 0.3 +
          math.sin(phase * 3) * 0.15;
      samples.add(buzz * flutter * env * 0.62);
    }
    return _write(dir, 'fart', samples);
  }

  /// Two soft kiss smacks.
  static Future<File> kiss(String dir) => _write(dir, 'kiss', [
        ..._glide(720, 1500, 0.07, volume: 0.5),
        ..._silence(0.16),
        ..._glide(800, 1650, 0.07, volume: 0.5),
      ]);

  /// A cartoon spring boing: pitch wobbles with a decaying bounce.
  static Future<File> boing(String dir) {
    const seconds = 0.75;
    final count = (seconds * sampleRate).round();
    final samples = <double>[];
    var phase = 0.0;
    for (var i = 0; i < count; i++) {
      final t = i / sampleRate;
      final freq =
          190 + 520 * math.exp(-4.5 * t) * math.cos(2 * math.pi * 9 * t).abs();
      phase += 2 * math.pi * freq / sampleRate;
      final env = math.min(1.0, i / (sampleRate * 0.01)) *
          math.exp(-3.2 * t);
      samples.add(
          (math.sin(phase) * 0.8 + math.sin(phase * 2) * 0.2) * env * 0.62);
    }
    return _write(dir, 'boing', samples);
  }

  /// Gentle looping background music (original soft arpeggio).
  static Future<File> backgroundMusic(String dir) {
    final notes = <List<num>>[];
    const chords = [
      [72, 76, 79, 76],
      [69, 72, 76, 72],
      [65, 69, 72, 69],
      [67, 71, 74, 71],
    ];
    for (var r = 0; r < 2; r++) {
      for (final chord in chords) {
        for (final n in chord) {
          notes.add([n, 0.5]);
        }
      }
    }
    return _write(dir, 'bgmusic', _melody(notes, 92, volume: 0.22));
  }
}
