import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flame/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cat.dart';
import 'synth.dart';

/// Keep in sync with the GitHub release tag (workflow builds with the tag).
const String appVersion = '1.0.0';
const String updateApiUrl =
    'https://api.github.com/repos/mdkhalilgsm1978-code/talking-cat-game/releases/latest';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const TalkingCatApp());
}

class TalkingCatApp extends StatelessWidget {
  const TalkingCatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Talking Cat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFFFF8A3D),
        fontFamily: 'Roboto',
      ),
      home: const HomePage(),
    );
  }
}

/// Tiny Flame game used as the animated sparkle background in the
/// playground. Draws everything itself in render() for simplicity.
class SparkleGame extends FlameGame {
  double _t = 0;
  final List<Offset> _stars = () {
    final r = math.Random(9);
    return List.generate(40, (_) => Offset(r.nextDouble(), r.nextDouble()));
  }();

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final paint = Paint()..color = Colors.white;
    for (var i = 0; i < _stars.length; i++) {
      final p = _stars[i];
      final twinkle = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(_t * 2.4 + i));
      paint.color = Colors.white.withValues(alpha: twinkle * 0.8);
      final x = (p.dx + _t * 0.008 * (1 + i % 3)) % 1.0 * size.x;
      final y = p.dy * size.y;
      final r = 2.0 + (i % 4);
      canvas.drawCircle(Offset(x, y), r, paint);
      canvas.drawLine(Offset(x - r * 2, y), Offset(x + r * 2, y), paint);
      canvas.drawLine(Offset(x, y - r * 2), Offset(x, y + r * 2), paint);
    }
  }
}

enum Room { living, kitchen, bathroom, bedroom, playground, shop, settings }

enum CatAction {
  idle,
  talking,
  singing,
  dancing,
  sleeping,
  eating,
  laughing,
  surprised,
  highFive,
  purring,
  brushing,
  showering,
}

class Particle {
  Particle(this.x, this.y, this.emoji, this.vy);
  double x;
  double y;
  final String emoji;
  final double vy;
  double life = 1;
}

class Ent {
  Ent(this.x, this.y, this.speed, this.emoji);
  double x;
  double y;
  final double speed;
  final String emoji;
}

class ShopItem {
  const ShopItem(this.id, this.category, this.emoji, this.nameEn, this.nameBn,
      this.price, this.index);
  final String id;
  final String category; // hat, glasses, bow, scarf, wall, rug, plant
  final String emoji;
  final String nameEn;
  final String nameBn;
  final int price;
  final int index; // outfit/decor variant index
}

const List<ShopItem> shopItems = [
  ShopItem('hat0', 'hat', '🎉', 'Party Hat', 'পার্টি টুপি', 60, 0),
  ShopItem('hat1', 'hat', '🧢', 'Blue Cap', 'নীল ক্যাপ', 80, 1),
  ShopItem('hat2', 'hat', '👑', 'Golden Crown', 'সোনার মুকুট', 250, 2),
  ShopItem('hat3', 'hat', '👒', 'Flower Hat', 'ফুলের টুপি', 120, 3),
  ShopItem('gl0', 'glasses', '🕶️', 'Cool Shades', 'কুল চশমা', 70, 0),
  ShopItem('gl1', 'glasses', '👓', 'Red Glasses', 'লাল চশমা', 70, 1),
  ShopItem('gl2', 'glasses', '🥽', 'Blue Glasses', 'নীল চশমা', 90, 2),
  ShopItem('gl3', 'glasses', '🤓', 'Purple Glasses', 'বেগুনি চশমা', 90, 3),
  ShopItem('bow0', 'bow', '🎀', 'Pink Bow', 'গোলাপি ফিতা', 50, 0),
  ShopItem('bow1', 'bow', '🎀', 'Red Bow', 'লাল ফিতা', 50, 1),
  ShopItem('bow2', 'bow', '🎀', 'Sky Bow', 'আকাশি ফিতা', 65, 2),
  ShopItem('bow3', 'bow', '🎀', 'Sunny Bow', 'হলুদ ফিতা', 65, 3),
  ShopItem('sc0', 'scarf', '🧣', 'Red Scarf', 'লাল মাফলার', 80, 0),
  ShopItem('sc1', 'scarf', '🧣', 'Teal Scarf', 'সবুজ মাফলার', 80, 1),
  ShopItem('sc2', 'scarf', '🧣', 'Purple Scarf', 'বেগুনি মাফলার', 100, 2),
  ShopItem('sc3', 'scarf', '🧣', 'Blue Scarf', 'নীল মাফলার', 100, 3),
  ShopItem('wall0', 'wall', '🩷', 'Pink Wall', 'গোলাপি দেয়াল', 100, 0),
  ShopItem('wall1', 'wall', '🩵', 'Sky Wall', 'আকাশি দেয়াল', 100, 1),
  ShopItem('wall2', 'wall', '💚', 'Mint Wall', 'পুদিনা দেয়াল', 120, 2),
  ShopItem('wall3', 'wall', '💜', 'Lavender Wall', 'ল্যাভেন্ডার দেয়াল', 120, 3),
  ShopItem('rug0', 'rug', '🟠', 'Orange Rug', 'কমলা গালিচা', 90, 0),
  ShopItem('rug1', 'rug', '🔵', 'Blue Rug', 'নীল গালিচা', 90, 1),
  ShopItem('rug2', 'rug', '🟣', 'Purple Rug', 'বেগুনি গালিচা', 110, 2),
  ShopItem('plant0', 'plant', '🪴', 'Plant', 'গাছ', 70, 0),
  ShopItem('plant1', 'plant', '🌻', 'Sunflower', 'সূর্যমুখী', 90, 1),
  ShopItem('plant2', 'plant', '🌴', 'Palm', 'নারিকেল গাছ', 130, 2),
];

const Map<String, Map<String, String>> strings = {
  'en': {
    'title': 'Talking Cat',
    'living': 'Living',
    'kitchen': 'Kitchen',
    'bathroom': 'Bath',
    'bedroom': 'Sleep',
    'playground': 'Play',
    'shop': 'Shop',
    'settings': 'Settings',
    'talk': 'Talk to me!',
    'listening': 'Listening... tap to stop',
    'sing': 'Sing',
    'dance': 'Dance',
    'sleep': 'Sleep',
    'wake': 'Wake up',
    'soap': 'Soap',
    'shower': 'Shower',
    'towel': 'Towel',
    'brush': 'Brush teeth',
    'toilet': 'Toilet',
    'hunger': 'Food',
    'clean': 'Clean',
    'energy': 'Energy',
    'happy': 'Happy',
    'daily': 'Daily Reward!',
    'claim': 'Claim 50 coins',
    'sound': 'Sound',
    'music': 'Music',
    'language': 'Language',
    'checkUpdate': 'Check for Update',
    'upToDate': 'You have the latest version!',
    'updateAvailable': 'Update available',
    'download': 'Download & Install',
    'later': 'Later',
    'noInternet': 'No internet connection. Please try again later.',
    'micDenied': 'Microphone permission is needed to talk with the cat.',
    'dragFood': 'Drag food to my mouth!',
    'tapCat': 'Tap my head, belly, tail and paw!',
    'catchFish': 'Catch the Fish',
    'popBalloon': 'Pop Balloons',
    'ballBounce': 'Ball Bounce',
    'score': 'Score',
    'buy': 'Buy',
    'equip': 'Wear',
    'equipped': 'Wearing',
    'remove': 'Take off',
    'notEnough': 'Not enough coins! Play games to earn more.',
    'gameOver': 'Great job!',
    'coinsEarned': 'coins earned',
    'version': 'Version',
    'downloading': 'Downloading update...',
    'downloadFailed': 'Download failed. Please try again.',
    'chooseSong': 'Choose a song',
    'chooseDance': 'Choose a dance',
    'dressUp': 'Dress up & decorate',
  },
  'bn': {
    'title': 'কথা বলা বিড়াল',
    'living': 'বসার ঘর',
    'kitchen': 'রান্নাঘর',
    'bathroom': 'গোসল',
    'bedroom': 'ঘুম',
    'playground': 'খেলা',
    'shop': 'দোকান',
    'settings': 'সেটিংস',
    'talk': 'আমার সাথে কথা বলো!',
    'listening': 'শুনছি... থামাতে ট্যাপ করো',
    'sing': 'গান গাও',
    'dance': 'নাচো',
    'sleep': 'ঘুমাও',
    'wake': 'জাগো',
    'soap': 'সাবান',
    'shower': 'ঝরনা',
    'towel': 'তোয়ালে',
    'brush': 'দাঁত মাজো',
    'toilet': 'টয়লেট',
    'hunger': 'খাবার',
    'clean': 'পরিষ্কার',
    'energy': 'শক্তি',
    'happy': 'খুশি',
    'daily': 'প্রতিদিনের পুরস্কার!',
    'claim': '৫০ কয়েন নাও',
    'sound': 'শব্দ',
    'music': 'গান',
    'language': 'ভাষা',
    'checkUpdate': 'আপডেট দেখো',
    'upToDate': 'তোমার কাছে সবচেয়ে নতুন সংস্করণ আছে!',
    'updateAvailable': 'নতুন আপডেট আছে',
    'download': 'ডাউনলোড ও ইনস্টল',
    'later': 'পরে',
    'noInternet': 'ইন্টারনেট নেই। পরে আবার চেষ্টা করো।',
    'micDenied': 'বিড়ালের সাথে কথা বলতে মাইক্রোফোনের অনুমতি লাগবে।',
    'dragFood': 'খাবার টেনে আমার মুখে দাও!',
    'tapCat': 'আমার মাথা, পেট, লেজ আর থাবায় ট্যাপ করো!',
    'catchFish': 'মাছ ধরো',
    'popBalloon': 'বেলুন ফাটাও',
    'ballBounce': 'বল লাফাও',
    'score': 'স্কোর',
    'buy': 'কেনো',
    'equip': 'পরো',
    'equipped': 'পরে আছে',
    'remove': 'খুলে ফেলো',
    'notEnough': 'কয়েন কম! খেলে আরও কয়েন জেতো।',
    'gameOver': 'দারুণ খেলেছো!',
    'coinsEarned': 'কয়েন পেয়েছো',
    'version': 'সংস্করণ',
    'downloading': 'আপডেট ডাউনলোড হচ্ছে...',
    'downloadFailed': 'ডাউনলোড হয়নি। আবার চেষ্টা করো।',
    'chooseSong': 'গান বেছে নাও',
    'chooseDance': 'নাচ বেছে নাও',
    'dressUp': 'সাজ ও ঘর সাজানো',
  },
};

const List<String> songNamesEn = [
  'Sunny Morning',
  'Fishy Wish',
  'Moonlight Nap',
  'Bouncy Paws',
  'Rainbow Parade',
];
const List<String> songNamesBn = [
  'রোদেলা সকাল',
  'মাছের ইচ্ছা',
  'চাঁদের ঘুম',
  'লাফানো থাবা',
  'রংধনু মিছিল',
];
const List<String> danceNamesEn = [
  'Bounce',
  'Spin Party',
  'Side Shuffle',
  'Jump Star',
  'Wiggle',
  'Tail Twist',
];
const List<String> danceNamesBn = [
  'লাফ',
  'ঘূর্ণি পার্টি',
  'পাশে দোলা',
  'তারকা লাফ',
  'দোলদোল',
  'লেজ মোচড়',
];

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Room _room = Room.living;
  CatAction _action = CatAction.idle;
  double _actionLeft = 0; // seconds remaining for timed action
  double _t = 0;
  Timer? _timer;
  final math.Random _rand = math.Random();
  final SparkleGame _sparkles = SparkleGame();

  // needs 0..100
  double _hunger = 80;
  double _clean = 80;
  double _energy = 90;
  double _happy = 85;
  int _coins = 100;
  String _lang = 'en';
  bool _soundOn = true;
  bool _musicOn = true;
  final Set<String> _owned = {};
  final Map<String, int> _equipped = {}; // category -> variant index
  double _foam = 0;
  bool _lightsOff = false;
  int _danceStyle = 0;
  final List<Particle> _particles = [];

  // audio
  final AudioPlayer _sfx = AudioPlayer();
  final AudioPlayer _music = AudioPlayer();
  final AudioPlayer _voice = AudioPlayer();
  final AudioRecorder _recorder = AudioRecorder();
  String _tmpDir = '';
  bool _recording = false;
  Timer? _recordTimer;

  // mini games: 0 none, 1 fish, 2 balloons, 3 ball
  int _game = 0;
  int _score = 0;
  double _gameLeft = 0;
  double _spawnIn = 0;
  final List<Ent> _ents = [];
  double _ballX = 0.5;
  double _ballY = 0.3;
  double _ballVx = 0.12;
  double _ballVy = 0;
  int _ballLives = 3;

  String t(String key) => strings[_lang]?[key] ?? strings['en']![key] ?? key;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 33), (_) => _tick());
    _init();
  }

  Future<void> _init() async {
    final tmp = await getTemporaryDirectory();
    _tmpDir = tmp.path;
    await _load();
    if (_musicOn) _startMusic();
    // check for updates shortly after start (silent if none/offline)
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) _checkUpdate(silent: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _recordTimer?.cancel();
    _sfx.dispose();
    _music.dispose();
    _voice.dispose();
    _recorder.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------- persistence
  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _hunger = p.getDouble('hunger') ?? 80;
      _clean = p.getDouble('clean') ?? 80;
      _energy = p.getDouble('energy') ?? 90;
      _happy = p.getDouble('happy') ?? 85;
      _coins = p.getInt('coins') ?? 100;
      _lang = p.getString('lang') ?? 'en';
      _soundOn = p.getBool('sound') ?? true;
      _musicOn = p.getBool('music') ?? true;
      _owned.addAll(p.getStringList('owned') ?? []);
      for (final cat in ['hat', 'glasses', 'bow', 'scarf', 'wall', 'rug', 'plant']) {
        final v = p.getInt('eq_$cat');
        if (v != null) _equipped[cat] = v;
      }
    });
    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (p.getString('lastReward') != today && mounted) {
      await p.setString('lastReward', today);
      WidgetsBinding.instance.addPostFrameCallback((_) => _dailyReward());
    }
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setDouble('hunger', _hunger);
    await p.setDouble('clean', _clean);
    await p.setDouble('energy', _energy);
    await p.setDouble('happy', _happy);
    await p.setInt('coins', _coins);
    await p.setString('lang', _lang);
    await p.setBool('sound', _soundOn);
    await p.setBool('music', _musicOn);
    await p.setStringList('owned', _owned.toList());
    for (final e in _equipped.entries) {
      await p.setInt('eq_${e.key}', e.value);
    }
  }

  void _dailyReward() {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text('🎁 ${t('daily')}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        content: const Text('🪙🪙🪙',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 44)),
        actions: [
          Center(
            child: FilledButton(
              onPressed: () {
                setState(() => _coins += 50);
                _save();
                _playSynth(Synth.coin);
                Navigator.pop(ctx);
              },
              child: Text(t('claim'), style: const TextStyle(fontSize: 18)),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------- audio
  Future<void> _playSynth(Future<File> Function(String) make,
      {bool music = false}) async {
    if (_tmpDir.isEmpty) return;
    if (music ? !_musicOn : !_soundOn) return;
    try {
      final file = await make(_tmpDir);
      final player = music ? _music : _sfx;
      await player.stop();
      await player.setFilePath(file.path);
      await player.play();
    } catch (_) {
      // audio is best-effort; never crash the game for a sound
    }
  }

  Future<void> _startMusic() async {
    if (_tmpDir.isEmpty || !_musicOn) return;
    try {
      final file = await Synth.backgroundMusic(_tmpDir);
      await _music.setFilePath(file.path);
      await _music.setLoopMode(LoopMode.one);
      await _music.setVolume(0.5);
      await _music.play();
    } catch (_) {}
  }

  Future<void> _stopMusic() async {
    try {
      await _music.stop();
    } catch (_) {}
  }

  // ---------------------------------------------------------- cat actions
  void _doAction(CatAction action, double seconds) {
    setState(() {
      _action = action;
      _actionLeft = seconds;
    });
  }

  void _burst(String emoji, int count) {
    for (var i = 0; i < count; i++) {
      _particles.add(Particle(
          0.3 + _rand.nextDouble() * 0.4, 0.55, emoji, -0.25 - _rand.nextDouble() * 0.2));
    }
  }

  void _touchCat(Offset local, Size size) {
    if (_action == CatAction.sleeping) return;
    final rx = local.dx / size.width;
    final ry = local.dy / size.height;
    if (ry < 0.34) {
      // head: pet -> purr
      _doAction(CatAction.purring, 1.8);
      _playSynth(Synth.purr);
      _burst('💗', 6);
      _happy = math.min(100, _happy + 2);
    } else if (rx > 0.78 && ry > 0.55) {
      // tail: surprised
      _doAction(CatAction.surprised, 1.0);
      _playSynth(Synth.surprised);
      _burst('❗', 3);
    } else if (rx > 0.62 && ry > 0.5) {
      // paw: high five
      _doAction(CatAction.highFive, 1.2);
      _playSynth(Synth.chime);
      _burst('⭐', 6);
      _happy = math.min(100, _happy + 2);
    } else {
      // belly: laugh
      _doAction(CatAction.laughing, 1.4);
      _playSynth(Synth.laugh);
      _burst('😹', 4);
      _happy = math.min(100, _happy + 3);
    }
    _save();
  }

  Future<void> _toggleRecord() async {
    if (_recording) {
      await _stopAndTalkBack();
      return;
    }
    try {
      if (!await _recorder.hasPermission()) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(t('micDenied'))));
        }
        return;
      }
      await _stopMusic();
      final path = '$_tmpDir/voice.wav';
      await _recorder.start(
          RecordConfig(encoder: AudioEncoder.wav), path: path);
      setState(() => _recording = true);
      _recordTimer = Timer(const Duration(seconds: 8), () {
        if (_recording) _stopAndTalkBack();
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(t('micDenied'))));
      }
    }
  }

  Future<void> _stopAndTalkBack() async {
    _recordTimer?.cancel();
    String? path;
    try {
      path = await _recorder.stop();
    } catch (_) {}
    setState(() => _recording = false);
    if (path == null) {
      if (_musicOn) _startMusic();
      return;
    }
    try {
      await _voice.stop();
      final duration = await _voice.setFilePath(path);
      await _voice.setPitch(1.8);
      await _voice.setSpeed(1.05);
      final seconds = (duration?.inMilliseconds ?? 1500) / 1000.0;
      _doAction(CatAction.talking, seconds + 0.2);
      await _voice.play();
      // recording stays only on this device and is deleted after replay
      Future.delayed(Duration(milliseconds: (seconds * 1000).round() + 600),
          () async {
        try {
          await File(path!).delete();
        } catch (_) {}
        if (_musicOn && mounted) _startMusic();
      });
    } catch (_) {
      if (_musicOn) _startMusic();
    }
  }

  void _sing(int index) {
    _stopMusic();
    _doAction(CatAction.singing, Synth.songSeconds(index));
    _happy = math.min(100, _happy + 4);
    _playSynth((dir) => Synth.song(dir, index));
    _save();
  }

  void _dance(int style) {
    _danceStyle = style;
    _stopMusic();
    _doAction(CatAction.dancing, 16);
    _happy = math.min(100, _happy + 4);
    _energy = math.max(0, _energy - 2);
    _playSynth((dir) => Synth.danceBeat(dir, style));
    _save();
  }

  void _feed(String food) {
    _doAction(CatAction.eating, 1.6);
    _playSynth(Synth.chew);
    _hunger = math.min(100, _hunger + 18);
    _happy = math.min(100, _happy + 2);
    _burst(food, 3);
    _save();
  }

  // ---------------------------------------------------------- game loop
  void _tick() {
    if (!mounted) return;
    const dt = 0.033;
    _t += dt;
    if (_actionLeft > 0) {
      _actionLeft -= dt;
      if (_actionLeft <= 0 && _action != CatAction.sleeping) {
        _action = CatAction.idle;
        if (_musicOn &&
            (_room == Room.living || _room == Room.playground)) {
          _startMusic();
        }
      }
    }
    // needs decay slowly (full bar lasts roughly 50 minutes)
    _hunger = math.max(0, _hunger - dt * 0.03);
    _clean = math.max(0, _clean - dt * 0.02);
    _happy = math.max(0, _happy - dt * 0.025);
    if (_action == CatAction.sleeping) {
      _energy = math.min(100, _energy + dt * 1.4);
      if ((_t * 2).floor() != ((_t - dt) * 2).floor() && _rand.nextBool()) {
        _particles.add(Particle(0.62, 0.3, '💤', -0.12));
      }
    } else {
      _energy = math.max(0, _energy - dt * 0.02);
    }
    // particles
    for (final p in _particles) {
      p.y += p.vy * dt;
      p.life -= dt * 0.7;
    }
    _particles.removeWhere((p) => p.life <= 0);
    // singing / dancing notes
    if ((_action == CatAction.singing || _action == CatAction.dancing) &&
        _rand.nextDouble() < 0.08) {
      _particles.add(Particle(0.25 + _rand.nextDouble() * 0.5, 0.5,
          _rand.nextBool() ? '🎵' : '🎶', -0.3));
    }
    if (_game > 0) _tickGame(dt);
    setState(() {});
  }

  void _startGame(int game) {
    setState(() {
      _game = game;
      _score = 0;
      _gameLeft = 30;
      _spawnIn = 0;
      _ents.clear();
      _ballX = 0.5;
      _ballY = 0.3;
      _ballVx = 0.14;
      _ballVy = 0;
      _ballLives = 3;
    });
    _playSynth(Synth.chime);
  }

  void _endGame() {
    final earned = _score;
    setState(() {
      _game = 0;
      _coins += earned;
      _happy = math.min(100, _happy + 6);
      _energy = math.max(0, _energy - 3);
    });
    _save();
    _playSynth(Synth.coin);
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text('🏆 ${t('gameOver')}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        content: Text('${t('score')}: $_score\n🪙 +$earned ${t('coinsEarned')}',
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 20)),
        actions: [
          Center(
            child: FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK', style: TextStyle(fontSize: 18))),
          ),
        ],
      ),
    );
  }

  void _tickGame(double dt) {
    _gameLeft -= dt;
    if (_gameLeft <= 0) {
      _endGame();
      return;
    }
    if (_game == 1 || _game == 2) {
      _spawnIn -= dt;
      if (_spawnIn <= 0) {
        _spawnIn = _game == 1 ? 0.75 : 0.9;
        final emojis = _game == 1
            ? ['🐟', '🐠', '🐡']
            : ['🎈', '🟣', '🟡', '🔵', '🟢'];
        _ents.add(Ent(
          0.06 + _rand.nextDouble() * 0.85,
          _game == 1 ? -0.08 : 1.05,
          0.16 + _rand.nextDouble() * 0.14,
          emojis[_rand.nextInt(emojis.length)],
        ));
      }
      for (final e in _ents) {
        e.y += (_game == 1 ? e.speed : -e.speed) * dt;
        if (_game == 2) e.x += math.sin(_t * 3 + e.y * 6) * dt * 0.03;
      }
      _ents.removeWhere((e) => e.y > 1.12 || e.y < -0.15);
    } else if (_game == 3) {
      _ballVy += dt * 0.85; // gravity
      _ballY += _ballVy * dt;
      _ballX += _ballVx * dt;
      if (_ballX < 0.06 || _ballX > 0.9) _ballVx = -_ballVx;
      _ballX = _ballX.clamp(0.05, 0.91);
      if (_ballY > 0.92) {
        _ballLives--;
        _playSynth(Synth.surprised);
        if (_ballLives <= 0) {
          _endGame();
          return;
        }
        _ballY = 0.3;
        _ballVy = 0;
        _ballX = 0.5;
      }
    }
  }

  void _tapEnt(Ent e) {
    setState(() {
      _ents.remove(e);
      _score++;
    });
    _playSynth(Synth.pop);
  }

  void _tapBall() {
    setState(() {
      _ballVy = -0.62;
      _ballVx += (_rand.nextDouble() - 0.5) * 0.22;
      _ballVx = _ballVx.clamp(-0.35, 0.35);
      _score++;
    });
    _playSynth(Synth.pop);
  }

  // ---------------------------------------------------------- pose
  CatPose _pose() {
    final blinkCycle = _t % 3.4;
    var eyeOpen = blinkCycle > 3.22 ? 0.05 : 1.0;
    var mouth = 0.0;
    var bob = math.sin(_t * 2.0) * 3;
    var tilt = math.sin(_t * 1.3) * 0.02;
    var squash = 1 + math.sin(_t * 2.0) * 0.012;
    var paw = 0.0;
    final tail = math.sin(_t * 2.6) * 0.28;
    switch (_action) {
      case CatAction.talking:
      case CatAction.singing:
        mouth = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(_t * 13));
        bob += math.sin(_t * 6) * 2;
        break;
      case CatAction.dancing:
        final beat = _t * 6.2;
        switch (_danceStyle) {
          case 0: // bounce
            bob = -math.max(0, math.sin(beat)) * 26;
            squash = 1 - math.max(0, math.cos(beat)) * 0.08;
            break;
          case 1: // spin party (tilt swirls)
            tilt = math.sin(_t * 5.2) * 0.5;
            bob = -math.max(0, math.sin(beat)) * 16;
            break;
          case 2: // side shuffle
            tilt = math.sin(beat * 0.5) * 0.34;
            bob = -math.max(0, math.sin(beat)) * 10;
            break;
          case 3: // jump star
            bob = -math.max(0, math.sin(beat * 0.5)) * 44;
            paw = 0.5 + 0.5 * math.sin(beat);
            break;
          case 4: // wiggle
            tilt = math.sin(_t * 11) * 0.16;
            squash = 1 + math.sin(_t * 11) * 0.05;
            break;
          default: // tail twist
            bob = -math.max(0, math.sin(beat)) * 14;
            tilt = math.sin(beat * 0.5) * 0.22;
            paw = 0.5 + 0.5 * math.cos(beat * 0.5);
        }
        mouth = 0.25 + 0.3 * (0.5 + 0.5 * math.sin(_t * 9));
        break;
      case CatAction.sleeping:
        eyeOpen = 0;
        bob = math.sin(_t * 1.1) * 2;
        mouth = 0.08 + 0.08 * math.sin(_t * 1.1);
        break;
      case CatAction.eating:
        mouth = 0.2 + 0.55 * (0.5 + 0.5 * math.sin(_t * 10));
        tilt = 0.1;
        break;
      case CatAction.laughing:
        mouth = 0.75;
        bob = math.sin(_t * 16) * 5;
        tilt = math.sin(_t * 8) * 0.08;
        eyeOpen = 0.1;
        break;
      case CatAction.surprised:
        bob = -math.max(0, math.sin(math.min(1, (1.0 - _actionLeft)) * math.pi)) * 34;
        eyeOpen = 1;
        mouth = 0.55;
        break;
      case CatAction.highFive:
        paw = math.min(1, (1.2 - _actionLeft) * 4);
        mouth = 0.4;
        bob = -6;
        break;
      case CatAction.purring:
        eyeOpen = 0.12;
        tilt = 0.07;
        break;
      case CatAction.brushing:
        mouth = 0.5 + 0.3 * math.sin(_t * 14);
        tilt = math.sin(_t * 7) * 0.05;
        break;
      case CatAction.showering:
        eyeOpen = 0.15;
        bob = math.sin(_t * 9) * 3;
        break;
      case CatAction.idle:
        break;
    }
    return CatPose(
      eyeOpen: eyeOpen,
      mouthOpen: mouth,
      tailAngle: _action == CatAction.dancing
          ? math.sin(_t * 9) * 0.55
          : tail,
      bob: bob,
      tilt: tilt,
      squash: squash,
      pawRaise: paw,
      earWiggle: math.sin(_t * 3.1) * 0.03,
      sleeping: _action == CatAction.sleeping,
      foam: _foam,
      hat: _equipped['hat'] ?? -1,
      glasses: _equipped['glasses'] ?? -1,
      bow: _equipped['bow'] ?? -1,
      scarf: _equipped['scarf'] ?? -1,
    );
  }

  // ---------------------------------------------------------- update
  int _compareVersion(String a, String b) {
    final pa = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final pb = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    for (var i = 0; i < 3; i++) {
      final x = i < pa.length ? pa[i] : 0;
      final y = i < pb.length ? pb[i] : 0;
      if (x != y) return x.compareTo(y);
    }
    return 0;
  }

  Future<void> _checkUpdate({bool silent = false}) async {
    try {
      final res = await http
          .get(Uri.parse(updateApiUrl),
              headers: {'Accept': 'application/vnd.github+json'})
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) throw Exception('http ${res.statusCode}');
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final tag = (data['tag_name'] as String? ?? '').replaceFirst('v', '');
      final notes = data['body'] as String? ?? '';
      String? apkUrl;
      for (final asset in (data['assets'] as List? ?? [])) {
        final url = (asset as Map)['browser_download_url'] as String? ?? '';
        if (url.endsWith('.apk')) apkUrl = url;
      }
      if (!mounted) return;
      if (tag.isNotEmpty && _compareVersion(tag, appVersion) > 0 && apkUrl != null) {
        _showUpdateDialog(tag, notes, apkUrl);
      } else if (!silent) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(t('upToDate'))));
      }
    } catch (_) {
      if (!silent && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(t('noInternet'))));
      }
    }
  }

  void _showUpdateDialog(String version, String notes, String apkUrl) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text('🎉 ${t('updateAvailable')} v$version',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Text(notes.isEmpty ? 'Talking Cat v$version' : notes),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: Text(t('later'))),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              _downloadUpdate(apkUrl, version);
            },
            child: Text(t('download')),
          ),
        ],
      ),
    );
  }

  Future<void> _downloadUpdate(String url, String version) async {
    var progress = 0.0;
    var failed = false;
    StateSetter? setDialogState;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          setDialogState = setState;
          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
            title: Text(t('downloading')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(
                    value: progress > 0 ? progress : null, minHeight: 12),
                const SizedBox(height: 12),
                Text(failed
                    ? t('downloadFailed')
                    : '${(progress * 100).round()}%'),
              ],
            ),
            actions: [
              if (failed)
                FilledButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('OK')),
            ],
          );
        },
      ),
    );
    try {
      final dir = await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/TalkingCat-v$version.apk');
      final request = http.Request('GET', Uri.parse(url));
      final response = await http.Client()
          .send(request)
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) throw Exception('http');
      final total = response.contentLength ?? 0;
      var received = 0;
      final sink = file.openWrite();
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          progress = received / total;
          setDialogState?.call(() {});
        }
      }
      await sink.close();
      if (!mounted) return;
      Navigator.of(context).pop(); // close progress dialog
      // Opens the Android installer (FileProvider is configured in the
      // manifest by tool/patch_android.py). Recordings/data never leave
      // the device; this only downloads the new APK from GitHub.
      await OpenFilex.open(file.path);
    } catch (_) {
      failed = true;
      setDialogState?.call(() {});
    }
  }

  // ---------------------------------------------------------- UI helpers
  List<Color> _roomColors() {
    final wall = _equipped['wall'];
    if (_room == Room.living && wall != null) {
      return [
        [const Color(0xFFFFD1E8), const Color(0xFFFFF3E0)],
        [const Color(0xFFB3E5FC), const Color(0xFFE1F5FE)],
        [const Color(0xFFC8E6C9), const Color(0xFFF1F8E9)],
        [const Color(0xFFD1C4E9), const Color(0xFFF3E5F5)],
      ][wall % 4];
    }
    switch (_room) {
      case Room.kitchen:
        return [const Color(0xFFFFE0B2), const Color(0xFFFFF8E1)];
      case Room.bathroom:
        return [const Color(0xFFB2EBF2), const Color(0xFFE0F7FA)];
      case Room.bedroom:
        return [const Color(0xFFC5CAE9), const Color(0xFFE8EAF6)];
      case Room.playground:
        return [const Color(0xFFA5D6A7), const Color(0xFFE8F5E9)];
      case Room.shop:
        return [const Color(0xFFFFCCBC), const Color(0xFFFFF3E0)];
      case Room.settings:
        return [const Color(0xFFD7CCC8), const Color(0xFFEFEBE9)];
      case Room.living:
        return [const Color(0xFFFFE082), const Color(0xFFFFF8E1)];
    }
  }

  Widget _needBar(String emoji, String label, double value, Color color) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$emoji $label',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: value / 100,
              minHeight: 10,
              backgroundColor: Colors.white70,
              valueColor: AlwaysStoppedAnimation<Color>(
                  value < 25 ? Colors.red : color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bigButton(String emoji, String label, VoidCallback onTap,
      {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: color ?? const Color(0xFFFF8A3D),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          elevation: 3,
        ),
        onPressed: () {
          _playSynth(Synth.click);
          onTap();
        },
        child: Text('$emoji $label',
            style: const TextStyle(
                fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white)),
      ),
    );
  }

  void _chooseSong() {
    final names = _lang == 'bn' ? songNamesBn : songNamesEn;
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('🎤 ${t('chooseSong')}',
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            for (var i = 0; i < names.length; i++)
              ListTile(
                leading: const Text('🎵', style: TextStyle(fontSize: 26)),
                title: Text(names[i], style: const TextStyle(fontSize: 19)),
                onTap: () {
                  Navigator.pop(ctx);
                  _sing(i);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _chooseDance() {
    final names = _lang == 'bn' ? danceNamesBn : danceNamesEn;
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('💃 ${t('chooseDance')}',
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            for (var i = 0; i < names.length; i++)
              ListTile(
                leading: const Text('🪩', style: TextStyle(fontSize: 26)),
                title: Text(names[i], style: const TextStyle(fontSize: 19)),
                onTap: () {
                  Navigator.pop(ctx);
                  _dance(i);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _catWidget(double width, double height) {
    final size = Size(width, height);
    return DragTarget<String>(
      onAcceptWithDetails: (details) => _feed(details.data),
      builder: (ctx, candidate, rejected) => GestureDetector(
        onTapDown: (details) => _touchCat(details.localPosition, size),
        child: CustomPaint(size: size, painter: CatPainter(_pose())),
      ),
    );
  }

  Widget _roomActions() {
    switch (_room) {
      case Room.living:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _bigButton(
              _recording ? '⏹️' : '🎤',
              _recording ? t('listening') : t('talk'),
              _toggleRecord,
              color: _recording ? Colors.red : const Color(0xFFE91E63),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _bigButton('🎵', t('sing'), _chooseSong,
                    color: const Color(0xFF7B1FA2)),
                const SizedBox(width: 10),
                _bigButton('💃', t('dance'), _chooseDance,
                    color: const Color(0xFF00897B)),
              ],
            ),
            Text(t('tapCat'),
                style: const TextStyle(fontSize: 14, color: Colors.brown)),
          ],
        );
      case Room.kitchen:
        final foods = ['🥛', '🐟', '🍰', '🍎'];
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(t('dragFood'),
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.brown)),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final food in foods)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Draggable<String>(
                      data: food,
                      feedback: Text(food,
                          style: const TextStyle(fontSize: 64)),
                      childWhenDragging: const Opacity(
                          opacity: 0.3,
                          child: Text('🍽️', style: TextStyle(fontSize: 52))),
                      child: GestureDetector(
                        onTap: () => _feed(food),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: const [
                              BoxShadow(color: Colors.black26, blurRadius: 6)
                            ],
                          ),
                          child:
                              Text(food, style: const TextStyle(fontSize: 44)),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      case Room.bathroom:
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            _bigButton('🧼', t('soap'), () {
              setState(() => _foam = 1);
              _playSynth(Synth.splash);
            }, color: const Color(0xFF29B6F6)),
            _bigButton('🚿', t('shower'), () {
              _doAction(CatAction.showering, 2.2);
              _playSynth(Synth.splash);
              _burst('💧', 8);
              setState(() {
                _foam = 0;
                _clean = math.min(100, _clean + 35);
              });
              _save();
            }, color: const Color(0xFF0288D1)),
            _bigButton('🧖', t('towel'), () {
              _playSynth(Synth.chime);
              _burst('✨', 6);
              setState(() => _clean = math.min(100, _clean + 10));
              _save();
            }, color: const Color(0xFF26A69A)),
            _bigButton('🪥', t('brush'), () {
              _doAction(CatAction.brushing, 1.8);
              _playSynth(Synth.brush);
              _burst('🫧', 5);
              setState(() => _clean = math.min(100, _clean + 12));
              _save();
            }, color: const Color(0xFF66BB6A)),
            _bigButton('🚽', t('toilet'), () {
              _playSynth(Synth.flush);
              _burst('💦', 5);
              setState(() => _clean = math.min(100, _clean + 15));
              _save();
            }, color: const Color(0xFF8D6E63)),
          ],
        );
      case Room.bedroom:
        final sleeping = _action == CatAction.sleeping;
        return _bigButton(
          sleeping ? '☀️' : '🌙',
          sleeping ? t('wake') : t('sleep'),
          () {
            if (sleeping) {
              setState(() {
                _action = CatAction.idle;
                _lightsOff = false;
              });
              _playSynth(Synth.meow);
              if (_musicOn) _startMusic();
            } else {
              setState(() {
                _action = CatAction.sleeping;
                _lightsOff = true;
              });
              _stopMusic();
              _playSynth(Synth.snore);
            }
            _save();
          },
          color: const Color(0xFF5E35B1),
        );
      case Room.playground:
        if (_game > 0) {
          return Text(
              '${t('score')}: $_score   ⏰ ${_gameLeft.ceil()}s',
              style: const TextStyle(
                  fontSize: 24, fontWeight: FontWeight.bold, color: Colors.brown));
        }
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            _bigButton('🐟', t('catchFish'), () => _startGame(1),
                color: const Color(0xFF039BE5)),
            _bigButton('🎈', t('popBalloon'), () => _startGame(2),
                color: const Color(0xFFD81B60)),
            _bigButton('⚽', t('ballBounce'), () => _startGame(3),
                color: const Color(0xFF43A047)),
          ],
        );
      case Room.shop:
      case Room.settings:
        return const SizedBox.shrink();
    }
  }

  Widget _shopView() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Text('👗 ${t('dressUp')}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.78,
          ),
          itemCount: shopItems.length,
          itemBuilder: (ctx, i) {
            final item = shopItems[i];
            final owned = _owned.contains(item.id);
            final equipped = _equipped[item.category] == item.index;
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: equipped ? Colors.green : Colors.orange.shade200,
                    width: equipped ? 3 : 1),
              ),
              padding: const EdgeInsets.all(6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(item.emoji, style: const TextStyle(fontSize: 36)),
                  Text(_lang == 'bn' ? item.nameBn : item.nameEn,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      minimumSize: Size.zero,
                      backgroundColor:
                          equipped ? Colors.green : const Color(0xFFFF8A3D),
                    ),
                    onPressed: () {
                      setState(() {
                        if (!owned) {
                          if (_coins < item.price) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(t('notEnough'))));
                            return;
                          }
                          _coins -= item.price;
                          _owned.add(item.id);
                          _equipped[item.category] = item.index;
                          _playSynth(Synth.coin);
                        } else if (equipped) {
                          _equipped.remove(item.category);
                        } else {
                          _equipped[item.category] = item.index;
                          _playSynth(Synth.chime);
                        }
                      });
                      _save();
                    },
                    child: Text(
                      owned
                          ? (equipped ? t('remove') : t('equip'))
                          : '🪙 ${item.price}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _settingsView() {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text('⚙️ ${t('settings')}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Column(
            children: [
              SwitchListTile(
                title: Text('🔊 ${t('sound')}',
                    style: const TextStyle(fontSize: 19)),
                value: _soundOn,
                onChanged: (v) {
                  setState(() => _soundOn = v);
                  _save();
                },
              ),
              SwitchListTile(
                title: Text('🎶 ${t('music')}',
                    style: const TextStyle(fontSize: 19)),
                value: _musicOn,
                onChanged: (v) {
                  setState(() => _musicOn = v);
                  if (v) {
                    _startMusic();
                  } else {
                    _stopMusic();
                  }
                  _save();
                },
              ),
              ListTile(
                title: Text('🌐 ${t('language')}',
                    style: const TextStyle(fontSize: 19)),
                trailing: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'en', label: Text('English')),
                    ButtonSegment(value: 'bn', label: Text('বাংলা')),
                  ],
                  selected: {_lang},
                  onSelectionChanged: (s) {
                    setState(() => _lang = s.first);
                    _save();
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _bigButton('🔄', t('checkUpdate'), () => _checkUpdate(),
            color: const Color(0xFF00897B)),
        const SizedBox(height: 10),
        Text('${t('title')} • ${t('version')} $appVersion',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.brown)),
      ],
    );
  }

  Widget _gameLayer(Size size) {
    if (_game == 0) return const SizedBox.shrink();
    return Stack(
      children: [
        if (_game == 1 || _game == 2)
          for (final e in _ents)
            Positioned(
              left: e.x * size.width,
              top: e.y * size.height,
              child: GestureDetector(
                onTap: () => _tapEnt(e),
                child: Text(e.emoji, style: const TextStyle(fontSize: 54)),
              ),
            ),
        if (_game == 3) ...[
          Positioned(
            left: _ballX * size.width,
            top: _ballY * size.height,
            child: GestureDetector(
              onTap: _tapBall,
              child: const Text('⚽', style: TextStyle(fontSize: 64)),
            ),
          ),
          Positioned(
            top: 8,
            right: 14,
            child: Text('❤️' * _ballLives,
                style: const TextStyle(fontSize: 22)),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final rooms = <(Room, String, String)>[
      (Room.living, '🏠', t('living')),
      (Room.kitchen, '🍽️', t('kitchen')),
      (Room.bathroom, '🛁', t('bathroom')),
      (Room.bedroom, '🛏️', t('bedroom')),
      (Room.playground, '🎡', t('playground')),
      (Room.shop, '🛍️', t('shop')),
      (Room.settings, '⚙️', t('settings')),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // top bar: needs + coins
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              color: const Color(0xFFFFF3E0),
              child: Row(
                children: [
                  _needBar('🍗', t('hunger'), _hunger, Colors.orange),
                  const SizedBox(width: 8),
                  _needBar('🫧', t('clean'), _clean, Colors.lightBlue),
                  const SizedBox(width: 8),
                  _needBar('⚡', t('energy'), _energy, Colors.amber),
                  const SizedBox(width: 8),
                  _needBar('😻', t('happy'), _happy, Colors.pink),
                  const SizedBox(width: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade200,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('🪙 $_coins',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (ctx, constraints) {
                  final w = constraints.maxWidth;
                  final h = constraints.maxHeight;
                  final catW = math.min(w * 0.78, 360.0);
                  final catH = catW * 1.2;
                  final rug = _equipped['rug'];
                  final plant = _equipped['plant'];
                  return Stack(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: _roomColors(),
                          ),
                        ),
                      ),
                      if (_room == Room.playground)
                        Positioned.fill(
                            child: GameWidget(game: _sparkles)),
                      // window / room emoji decor
                      Positioned(
                        top: 10,
                        left: 14,
                        child: Text(
                          switch (_room) {
                            Room.living => '🪟',
                            Room.kitchen => '🧊',
                            Room.bathroom => '🪞',
                            Room.bedroom => '🌙',
                            Room.playground => '🌳',
                            Room.shop => '🏪',
                            Room.settings => '🎨',
                          },
                          style: const TextStyle(fontSize: 46),
                        ),
                      ),
                      if (plant != null && _room == Room.living)
                        Positioned(
                          top: h * 0.42,
                          right: 12,
                          child: Text(['🪴', '🌻', '🌴'][plant % 3],
                              style: const TextStyle(fontSize: 64)),
                        ),
                      if (rug != null && _room == Room.living)
                        Positioned(
                          bottom: h * 0.16,
                          left: w * 0.14,
                          child: Container(
                            width: w * 0.72,
                            height: 44,
                            decoration: BoxDecoration(
                              color: [
                                Colors.orange.shade300,
                                Colors.blue.shade300,
                                Colors.purple.shade300
                              ][rug % 3],
                              borderRadius: BorderRadius.circular(50),
                            ),
                          ),
                        ),
                      if (_room == Room.shop)
                        Positioned.fill(child: _shopView())
                      else if (_room == Room.settings)
                        Positioned.fill(child: _settingsView())
                      else ...[
                        Positioned(
                          left: (w - catW) / 2,
                          bottom: h * 0.2,
                          child: _catWidget(catW, catH),
                        ),
                        Positioned(
                          left: 8,
                          right: 8,
                          bottom: 8,
                          child: _roomActions(),
                        ),
                      ],
                      // particles
                      for (final p in _particles)
                        Positioned(
                          left: p.x * w,
                          top: p.y * h,
                          child: Opacity(
                            opacity: p.life.clamp(0.0, 1.0),
                            child: Text(p.emoji,
                                style: const TextStyle(fontSize: 30)),
                          ),
                        ),
                      if (_room == Room.playground)
                        Positioned.fill(child: _gameLayer(Size(w, h))),
                      if (_lightsOff)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: Container(
                                color: const Color(0xFF1A237E)
                                    .withValues(alpha: 0.55)),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            // bottom room navigation
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final (room, emoji, label) in rooms)
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _room = room;
                          _game = 0;
                          if (room != Room.bedroom) _lightsOff = false;
                          if (_action == CatAction.sleeping &&
                              room != Room.bedroom) {
                            _action = CatAction.idle;
                          }
                        });
                        _playSynth(Synth.click);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _room == room
                              ? Colors.orange.shade100
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(emoji, style: const TextStyle(fontSize: 26)),
                            Text(label,
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: _room == room
                                        ? FontWeight.bold
                                        : FontWeight.normal)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
