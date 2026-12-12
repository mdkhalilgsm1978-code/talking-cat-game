import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flame/game.dart';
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

const String appVersion = '1.2.0';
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
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFF8A3D)),
      ),
      home: const HomePage(),
    );
  }
}

/// Flame sparkle background for the playground (draws in render()).
class SparkleGame extends FlameGame {
  double _t = 0;
  final List<Offset> _stars = List.generate(
      40,
      (i) => Offset(
          math.Random(i * 3 + 1).nextDouble(), math.Random(i * 7 + 2).nextDouble()));

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.7);
    for (var i = 0; i < _stars.length; i++) {
      final s = _stars[i];
      final tw = 0.5 + 0.5 * math.sin(_t * 2 + i);
      canvas.drawCircle(Offset(s.dx * size.x, s.dy * size.y), 1.5 + 2 * tw, paint);
    }
  }
}

enum Room {
  living,
  kitchen,
  bathroom,
  bedroom,
  garden,
  wardrobe,
  decorate,
  playground,
  settings
}

enum CatAction {
  idle,
  talking,
  singing,
  dancing,
  eating,
  laughing,
  purring,
  surprised,
  highFive,
  sleeping,
  showering,
  brushing,
  crying,
  angry,
  yawning,
  sneezing,
  burping,
  hiccup,
  dizzy,
  jumping,
  waving,
  walking,
  sour,
  spicy,
  drinking,
  toilet,
}

class Particle {
  Particle(this.x, this.y, this.vx, this.vy, this.emoji, this.life, this.size);
  double x, y, vx, vy, life, size;
  final String emoji;
}

class Ent {
  Ent(this.x, this.y, this.vy, this.emoji, {this.vx = 0, this.kind = 0});
  double x, y, vy, vx;
  final String emoji;
  final int kind;
}

class Food {
  const Food(this.id, this.emoji, this.en, this.bn, this.price, this.taste, this.fill);
  final String id, emoji, en, bn, taste;
  final int price;
  final double fill;
}

const List<Food> foods = [
  Food('milk', '🥛', 'Milk', 'দুধ', 0, 'tasty', 18),
  Food('fish', '🐟', 'Fish', 'মাছ', 10, 'tasty', 26),
  Food('cake', '🍰', 'Cake', 'কেক', 15, 'sweet', 20),
  Food('apple', '🍎', 'Apple', 'আপেল', 5, 'sweet', 12),
  Food('banana', '🍌', 'Banana', 'কলা', 5, 'sweet', 12),
  Food('orange', '🍊', 'Orange', 'কমলা', 5, 'sour', 10),
  Food('lemon', '🍋', 'Lemon', 'লেবু', 5, 'sour', 6),
  Food('chili', '🌶️', 'Chili', 'মরিচ', 5, 'spicy', 4),
  Food('pizza', '🍕', 'Pizza', 'পিজ্জা', 25, 'tasty', 30),
  Food('burger', '🍔', 'Burger', 'বার্গার', 25, 'tasty', 30),
  Food('icecream', '🍦', 'Ice Cream', 'আইসক্রিম', 15, 'sweet', 14),
  Food('egg', '🍳', 'Egg', 'ডিম', 8, 'tasty', 16),
  Food('cheese', '🧀', 'Cheese', 'পনির', 12, 'tasty', 18),
  Food('grapes', '🍇', 'Grapes', 'আঙুর', 8, 'sour', 10),
  Food('strawberry', '🍓', 'Strawberry', 'স্ট্রবেরি', 10, 'sweet', 12),
  Food('watermelon', '🍉', 'Watermelon', 'তরমুজ', 10, 'sweet', 14),
  Food('pineapple', '🍍', 'Pineapple', 'আনারস', 12, 'sour', 12),
  Food('noodles', '🍜', 'Spicy Noodles', 'ঝাল নুডলস', 18, 'spicy', 24),
  Food('chicken', '🍗', 'Chicken', 'মুরগি', 22, 'tasty', 28),
  Food('donut', '🍩', 'Donut', 'ডোনাট', 12, 'sweet', 16),
  Food('cookie', '🍪', 'Cookie', 'বিস্কুট', 8, 'sweet', 12),
  Food('soup', '🍲', 'Hot Soup', 'গরম স্যুপ', 14, 'spicy', 20),
];

class ShopItem {
  const ShopItem(this.id, this.slot, this.emoji, this.en, this.bn, this.price,
      this.variant,
      {this.level = 1});
  final String id, slot, emoji, en, bn;
  final int price, variant, level;
}

const List<ShopItem> shopItems = [
  ShopItem('shirt0', 'shirt', '👕', 'Sky Tee', 'আকাশি টি-শার্ট', 0, 0),
  ShopItem('shirt1', 'shirt', '👕', 'Pink Tee', 'গোলাপি টি-শার্ট', 60, 1),
  ShopItem('shirt2', 'shirt', '👕', 'Mint Tee', 'পুদিনা টি-শার্ট', 60, 2),
  ShopItem('shirt3', 'shirt', '👕', 'Sunny Tee', 'হলুদ টি-শার্ট', 80, 3),
  ShopItem('shirt4', 'shirt', '👕', 'Grape Tee', 'বেগুনি টি-শার্ট', 100, 4, level: 2),
  ShopItem('shirt5', 'shirt', '👕', 'Rainbow Tee', 'রংধনু টি-শার্ট', 150, 5, level: 3),
  ShopItem('hat0', 'hat', '🧢', 'Blue Cap', 'নীল টুপি', 60, 0),
  ShopItem('hat1', 'hat', '🎉', 'Party Hat', 'পার্টি টুপি', 80, 1),
  ShopItem('hat2', 'hat', '👑', 'Golden Crown', 'সোনার মুকুট', 250, 2, level: 3),
  ShopItem('hat3', 'hat', '🌸', 'Flower Hat', 'ফুলের টুপি', 90, 3),
  ShopItem('hat4', 'hat', '🧶', 'Wool Beanie', 'উলের টুপি', 70, 4),
  ShopItem('hat5', 'hat', '🏴‍☠️', 'Pirate Hat', 'জলদস্যু টুপি', 140, 5, level: 2),
  ShopItem('gl0', 'glasses', '🕶️', 'Cool Shades', 'কুল চশমা', 70, 0),
  ShopItem('gl1', 'glasses', '⭐', 'Star Glasses', 'তারা চশমা', 90, 1),
  ShopItem('gl2', 'glasses', '💖', 'Heart Glasses', 'হার্ট চশমা', 90, 2),
  ShopItem('gl3', 'glasses', '👓', 'Round Glasses', 'গোল চশমা', 60, 3),
  ShopItem('gl4', 'glasses', '🧐', 'Monocle', 'একচোখা চশমা', 120, 4, level: 2),
  ShopItem('gl5', 'glasses', '🌈', 'Rainbow Glasses', 'রংধনু চশমা', 130, 5, level: 3),
  ShopItem('bow0', 'bow', '🎀', 'Pink Bow', 'গোলাপি ফিতা', 50, 0),
  ShopItem('bow1', 'bow', '🎀', 'Red Bow', 'লাল ফিতা', 50, 1),
  ShopItem('bow2', 'bow', '🎀', 'Sky Bow', 'আকাশি ফিতা', 65, 2),
  ShopItem('bow3', 'bow', '🎀', 'Sunny Bow', 'হলুদ ফিতা', 65, 3),
  ShopItem('bow4', 'bow', '🎀', 'Grape Bow', 'বেগুনি ফিতা', 75, 4),
  ShopItem('bow5', 'bow', '🎀', 'Mint Bow', 'পুদিনা ফিতা', 75, 5),
  ShopItem('sc0', 'scarf', '🧣', 'Red Scarf', 'লাল মাফলার', 80, 0),
  ShopItem('sc1', 'scarf', '🧣', 'Teal Scarf', 'সবুজ মাফলার', 80, 1),
  ShopItem('sc2', 'scarf', '🧣', 'Purple Scarf', 'বেগুনি মাফলার', 100, 2),
  ShopItem('sc3', 'scarf', '🧣', 'Blue Scarf', 'নীল মাফলার', 100, 3),
  ShopItem('sc4', 'scarf', '🧣', 'Orange Scarf', 'কমলা মাফলার', 90, 4),
  ShopItem('sc5', 'scarf', '🧣', 'Pink Scarf', 'গোলাপি মাফলার', 90, 5),
  ShopItem('wall0', 'wall', '🩷', 'Pink Wall', 'গোলাপি দেয়াল', 100, 0),
  ShopItem('wall1', 'wall', '🩵', 'Sky Wall', 'আকাশি দেয়াল', 100, 1),
  ShopItem('wall2', 'wall', '💚', 'Mint Wall', 'পুদিনা দেয়াল', 120, 2),
  ShopItem('wall3', 'wall', '💜', 'Lavender Wall', 'ল্যাভেন্ডার দেয়াল', 120, 3),
  ShopItem('wall4', 'wall', '🧡', 'Peach Wall', 'পিচ দেয়াল', 140, 4, level: 2),
  ShopItem('wall5', 'wall', '🌌', 'Starry Wall', 'তারাভরা দেয়াল', 200, 5, level: 4),
  ShopItem('floor0', 'floor', '🟫', 'Wood Floor', 'কাঠের মেঝে', 90, 0),
  ShopItem('floor1', 'floor', '🟦', 'Blue Floor', 'নীল মেঝে', 90, 1),
  ShopItem('floor2', 'floor', '🟩', 'Grass Floor', 'ঘাসের মেঝে', 110, 2),
  ShopItem('floor3', 'floor', '🟪', 'Purple Floor', 'বেগুনি মেঝে', 110, 3),
  ShopItem('bed0', 'bed', '🛏️', 'Cozy Bed', 'আরামদায়ক বিছানা', 120, 0),
  ShopItem('bed1', 'bed', '☁️', 'Cloud Bed', 'মেঘের বিছানা', 180, 1, level: 2),
  ShopItem('bed2', 'bed', '🚀', 'Rocket Bed', 'রকেট বিছানা', 260, 2, level: 4),
  ShopItem('lamp0', 'lamp', '💡', 'Sun Lamp', 'সূর্য বাতি', 80, 0),
  ShopItem('lamp1', 'lamp', '🌙', 'Moon Lamp', 'চাঁদ বাতি', 110, 1),
  ShopItem('lamp2', 'lamp', '⭐', 'Star Lamp', 'তারা বাতি', 130, 2, level: 2),
  ShopItem('plant0', 'plant', '🪴', 'Plant', 'গাছ', 70, 0),
  ShopItem('plant1', 'plant', '🌻', 'Sunflower', 'সূর্যমুখী', 90, 1),
  ShopItem('plant2', 'plant', '🌴', 'Palm', 'নারিকেল গাছ', 130, 2),
];

class Reaction {
  const Reaction(this.action, this.sound, this.particle, this.en, this.bn, this.seconds);
  final CatAction action;
  final String sound, particle, en, bn;
  final double seconds;
}

const List<Reaction> reactions = [
  Reaction(CatAction.purring, 'purr', '💖', 'Purr purr... so nice!', 'ঘড়ঘড়... খুব ভালো!', 2.2),
  Reaction(CatAction.purring, 'purr', '✨', 'More pets please!', 'আরও আদর করো!', 2.2),
  Reaction(CatAction.laughing, 'laugh', '😂', 'Hahaha! That tickles!', 'হাহাহা! সুড়সুড়ি লাগছে!', 2.0),
  Reaction(CatAction.laughing, 'laugh', '⭐', "Stop! I can't stop laughing!", 'থামো! হাসি থামছে না!', 2.0),
  Reaction(CatAction.sneezing, 'sneeze', '💨', 'Achoo!', 'হাঁচি!', 1.2),
  Reaction(CatAction.sneezing, 'sneeze', '🌸', 'My nose tickles!', 'নাকে সুড়সুড়ি!', 1.2),
  Reaction(CatAction.angry, 'angry', '💢', 'Hey! Not my tail!', 'এই! আমার লেজ না!', 1.8),
  Reaction(CatAction.angry, 'angry', '😾', 'Grr! That hurt!', 'গরর! ব্যথা পেলাম!', 1.8),
  Reaction(CatAction.highFive, 'chime', '⭐', 'High five, friend!', 'হাই ফাইভ, বন্ধু!', 1.4),
  Reaction(CatAction.highFive, 'pop', '🎉', 'Yes! Team Mimi!', 'হ্যাঁ! টিম মিমি!', 1.4),
  Reaction(CatAction.jumping, 'boing', '💥', 'Ouch! My foot!', 'আউ! আমার পা!', 1.2),
  Reaction(CatAction.jumping, 'surprised', '⚡', 'Yikes! Jump!', 'বাবা! লাফ!', 1.2),
  Reaction(CatAction.dizzy, 'boing', '🌀', 'Whoa... dizzy...', 'ওহ... মাথা ঘুরছে...', 2.4),
  Reaction(CatAction.dizzy, 'surprised', '⭐', 'The room is spinning!', 'ঘর ঘুরছে!', 2.4),
  Reaction(CatAction.waving, 'meow', '👋', 'Hello hello!', 'হ্যালো হ্যালো!', 1.6),
  Reaction(CatAction.surprised, 'surprised', '❗', 'Oh! You scared me!', 'ওহ! ভয় পেলাম!', 1.4),
  Reaction(CatAction.burping, 'burp', '🫧', 'Oops... burp! Excuse me!', 'উফ... ঢেকুর! মাফ করো!', 1.4),
  Reaction(CatAction.hiccup, 'hiccup', '🫧', 'Hic! Hic!', 'হিক! হিক!', 2.0),
  Reaction(CatAction.yawning, 'yawn', '💤', 'So sleepy...', 'খুব ঘুম পাচ্ছে...', 2.0),
  Reaction(CatAction.crying, 'cry', '💧', 'Waaah! Be gentle!', 'ওয়াহ! আস্তে করো!', 2.2),
  Reaction(CatAction.laughing, 'laugh', '🎈', 'You are so funny!', 'তুমি খুব মজার!', 2.0),
  Reaction(CatAction.purring, 'kiss', '💋', 'Mwah! Love you!', 'মুয়া! ভালোবাসি!', 1.8),
  Reaction(CatAction.jumping, 'jump', '🌟', 'Wheee! Again!', 'হুইই! আবার!', 1.4),
  Reaction(CatAction.waving, 'chime', '🎵', 'La la la!', 'লা লা লা!', 1.8),
  Reaction(CatAction.surprised, 'meow', '🐾', 'Meow? What was that?', 'ম্যাও? ওটা কী ছিল?', 1.6),
  Reaction(CatAction.laughing, 'fart', '💨', 'Pfft! Oopsie!', 'পফট! উফসি!', 1.6),
  Reaction(CatAction.dizzy, 'boing', '💫', 'Stars everywhere...', 'চারদিকে তারা...', 2.4),
  Reaction(CatAction.angry, 'angry', '🔥', 'No tail pulling!', 'লেজ টানবে না!', 1.8),
  Reaction(CatAction.purring, 'purr', '🌈', 'Best friend ever!', 'সেরা বন্ধু!', 2.2),
  Reaction(CatAction.highFive, 'coin', '🪙', 'Paw-some!', 'দারুণ থাবা!', 1.4),
  Reaction(CatAction.sneezing, 'sneeze', '🤧', 'Achoo! Tissue please!', 'হাঁচি! টিস্যু দাও!', 1.4),
  Reaction(CatAction.yawning, 'yawn', '🌙', 'Five more minutes...', 'আর পাঁচ মিনিট...', 2.0),
  Reaction(CatAction.burping, 'burp', '🍽️', 'That was yummy!', 'খুব মজা ছিল!', 1.4),
  Reaction(CatAction.hiccup, 'hiccup', '🥤', 'Hic! Too much juice!', 'হিক! বেশি জুস খেয়েছি!', 2.0),
];

const Map<String, Map<String, String>> strings = {
  'en': {
    'title': 'Talking Cat Mimi', 'living': 'Living', 'kitchen': 'Kitchen',
    'bathroom': 'Bath', 'bedroom': 'Sleep', 'garden': 'Garden',
    'wardrobe': 'Wardrobe', 'decorate': 'Decorate', 'playground': 'Games',
    'settings': 'Settings', 'talk': 'Talk to me!', 'listening': 'Listening...',
    'sing': 'Sing', 'dance': 'Dance', 'sleep': 'Sleep', 'wake': 'Wake up',
    'soap': 'Soap', 'sponge': 'Rub sponge', 'shower': 'Shower',
    'towel': 'Towel', 'brush': 'Brush teeth', 'toilet': 'Toilet',
    'hunger': 'Food', 'clean': 'Clean', 'energy': 'Energy', 'happy': 'Happy',
    'toiletNeed': 'Toilet', 'daily': 'Daily Reward!', 'claim': 'Claim 50 coins',
    'sound': 'Sound', 'music': 'Music', 'mic': 'Microphone',
    'language': 'Language', 'checkUpdate': 'Check for Update',
    'upToDate': 'You have the latest version!',
    'updateAvailable': 'Update available', 'download': 'Update',
    'later': 'Later', 'noInternet': 'No internet. Try again later.',
    'rateLimit': 'GitHub is busy (rate limit). Try again in a few minutes.',
    'micDenied': 'Microphone permission is needed to talk with Mimi.',
    'micWhy': 'Mimi listens to your voice and repeats it in a funny cat voice. Recordings stay on your phone and are never uploaded.',
    'allow': 'Allow', 'dragFood': 'Drag food to my mouth!',
    'tapCat': 'Tap my head, belly, nose, tail, paw and foot!',
    'catchFish': 'Catch the Fish', 'popBalloon': 'Pop Balloons',
    'ballBounce': 'Ball Bounce', 'memory': 'Memory Cards',
    'jumpGame': 'Endless Jump', 'score': 'Score', 'best': 'Best',
    'buy': 'Buy', 'equip': 'Wear', 'equipped': 'Wearing', 'remove': 'Take off',
    'notEnough': 'Not enough coins! Play games to earn more.',
    'gameOver': 'Great job!', 'coinsEarned': 'coins earned',
    'version': 'Version', 'downloading': 'Downloading update...',
    'downloadFailed': 'Download failed. Please try again.',
    'chooseSong': 'Choose a song', 'chooseDance': 'Choose a dance',
    'blender': 'Blender', 'blend': 'Blend!', 'drink': 'Drink it',
    'pickFruits': 'Pick 2-3 fruits', 'drums': 'Tap the drums!',
    'tasks': 'Daily Tasks', 'level': 'Level', 'levelUp': 'Level up!',
    'reset': 'Reset progress', 'resetSure': 'Delete all progress, coins and items?',
    'cancel': 'Cancel', 'yes': 'Yes', 'pause': 'Pause', 'resume': 'Resume',
    'lockedLevel': 'Unlocks at level', 'fridge': 'Fridge & Shop',
    'lamp': 'Lamp', 'duck': 'Duck', 'rooms': 'Rooms', 'food': 'Food',
    'games': 'Games', 'tut1': 'Tap Mimi to play with her!',
    'tut2': 'Talk to her — she repeats in a funny voice!',
    'tut3': 'Use the buttons below to feed, wash and play!',
    'next': 'Next', 'done': 'Done', 'size': 'Size',
    'taskFeed': 'Feed Mimi 3 times', 'taskPlay': 'Play 1 mini game',
    'taskPet': 'Pet Mimi 5 times', 'claimTask': 'Claim',
    'sourFace': 'So sour!!', 'spicyFace': 'Hot hot hot!!',
    'superPurr': 'SUPER PURR! I love you SO much!', 'combo': 'Combo! Belly + tail = dizzy giggles!',
    'tapStop': 'Tap stop when done', 'all': 'All',
    'yummy': 'Yummy yummy!', 'sweetFace': 'So sweet!',
  },
  'bn': {
    'title': 'কথা বলা বিড়াল মিমি', 'living': 'বসার ঘর', 'kitchen': 'রান্নাঘর',
    'bathroom': 'গোসল', 'bedroom': 'ঘুম', 'garden': 'বাগান',
    'wardrobe': 'পোশাক', 'decorate': 'সাজানো', 'playground': 'খেলা',
    'settings': 'সেটিংস', 'talk': 'আমার সাথে কথা বলো!', 'listening': 'শুনছি...',
    'sing': 'গান গাও', 'dance': 'নাচো', 'sleep': 'ঘুমাও', 'wake': 'জাগো',
    'soap': 'সাবান', 'sponge': 'স্পঞ্জ ঘষো', 'shower': 'ঝরনা',
    'towel': 'তোয়ালে', 'brush': 'দাঁত মাজো', 'toilet': 'টয়লেট',
    'hunger': 'খাবার', 'clean': 'পরিষ্কার', 'energy': 'শক্তি', 'happy': 'খুশি',
    'toiletNeed': 'টয়লেট', 'daily': 'প্রতিদিনের পুরস্কার!', 'claim': '৫০ কয়েন নাও',
    'sound': 'শব্দ', 'music': 'গান', 'mic': 'মাইক্রোফোন',
    'language': 'ভাষা', 'checkUpdate': 'আপডেট দেখো',
    'upToDate': 'তোমার কাছে সবচেয়ে নতুন সংস্করণ আছে!',
    'updateAvailable': 'নতুন আপডেট আছে', 'download': 'আপডেট করো',
    'later': 'পরে', 'noInternet': 'ইন্টারনেট নেই। পরে আবার চেষ্টা করো।',
    'rateLimit': 'GitHub ব্যস্ত আছে। কিছুক্ষণ পরে চেষ্টা করো।',
    'micDenied': 'মিমির সাথে কথা বলতে মাইক্রোফোনের অনুমতি লাগবে।',
    'micWhy': 'মিমি তোমার কথা শুনে মজার বিড়ালের গলায় বলবে। রেকর্ডিং ফোনেই থাকে, কোথাও পাঠানো হয় না।',
    'allow': 'অনুমতি দাও', 'dragFood': 'খাবার টেনে আমার মুখে দাও!',
    'tapCat': 'আমার মাথা, পেট, নাক, লেজ, থাবা আর পায়ে ট্যাপ করো!',
    'catchFish': 'মাছ ধরো', 'popBalloon': 'বেলুন ফাটাও',
    'ballBounce': 'বল লাফাও', 'memory': 'মেমোরি কার্ড',
    'jumpGame': 'অন্তহীন লাফ', 'score': 'স্কোর', 'best': 'সেরা',
    'buy': 'কেনো', 'equip': 'পরো', 'equipped': 'পরে আছে', 'remove': 'খুলে ফেলো',
    'notEnough': 'কয়েন কম! খেলে আরও কয়েন জেতো।',
    'gameOver': 'দারুণ খেলেছো!', 'coinsEarned': 'কয়েন পেয়েছো',
    'version': 'সংস্করণ', 'downloading': 'আপডেট ডাউনলোড হচ্ছে...',
    'downloadFailed': 'ডাউনলোড হয়নি। আবার চেষ্টা করো।',
    'chooseSong': 'গান বেছে নাও', 'chooseDance': 'নাচ বেছে নাও',
    'blender': 'ব্লেন্ডার', 'blend': 'ব্লেন্ড করো!', 'drink': 'খেয়ে ফেলো',
    'pickFruits': '২-৩টা ফল বেছে নাও', 'drums': 'ঢোল বাজাও!',
    'tasks': 'প্রতিদিনের কাজ', 'level': 'লেভেল', 'levelUp': 'লেভেল বেড়েছে!',
    'reset': 'সব মুছে ফেলো', 'resetSure': 'সব অগ্রগতি, কয়েন আর জিনিস মুছে যাবে?',
    'cancel': 'বাতিল', 'yes': 'হ্যাঁ', 'pause': 'থামাও', 'resume': 'চালাও',
    'lockedLevel': 'আনলক হবে লেভেলে', 'fridge': 'ফ্রিজ ও দোকান',
    'lamp': 'বাতি', 'duck': 'হাঁস', 'rooms': 'ঘর', 'food': 'খাবার',
    'games': 'খেলা', 'tut1': 'মিমিকে ট্যাপ করে খেলো!',
    'tut2': 'ওর সাথে কথা বলো — মজার গলায় বলবে!',
    'tut3': 'নিচের বাটনে খাওয়াও, গোসল করাও, খেলো!',
    'next': 'পরের', 'done': 'শেষ', 'size': 'আকার',
    'taskFeed': 'মিমিকে ৩ বার খাওয়াও', 'taskPlay': '১টা খেলা খেলো',
    'taskPet': 'মিমিকে ৫ বার আদর করো', 'claimTask': 'নাও',
    'sourFace': 'খুব টক!!', 'spicyFace': 'ঝাল ঝাল ঝাল!!',
    'superPurr': 'সুপার ঘড়ঘড়! তোমাকে অনেক ভালোবাসি!', 'combo': 'কম্বো! পেট + লেজ = মাথা ঘোরা হাসি!',
    'tapStop': 'শেষ হলে থামাও ট্যাপ করো', 'all': 'সব',
    'yummy': 'মজা মজা!', 'sweetFace': 'খুব মিষ্টি!',
  },
};

const List<String> songNamesEn = ['Sunny Morning', 'Fishy Wish', 'Moonlight Nap', 'Bouncy Paws', 'Rainbow Parade'];
const List<String> songNamesBn = ['রোদেলা সকাল', 'মাছের ইচ্ছা', 'চাঁদের ঘুম', 'লাফানো থাবা', 'রংধনু মিছিল'];
const List<String> danceNamesEn = ['Bounce', 'Spin Party', 'Side Shuffle', 'Jump Star', 'Wiggle', 'Tail Twist'];
const List<String> danceNamesBn = ['লাফ', 'ঘূর্ণি পার্টি', 'পাশে দোলা', 'তারকা লাফ', 'দোলদোল', 'লেজ মোচড়'];


// ---- animation easing helpers (Part 2) ----
double _clamp01(double v) => v.clamp(0.0, 1.0);
double _easeInOut(double v) {
  final x = _clamp01(v);
  return x < 0.5 ? 2 * x * x : 1 - math.pow(-2 * x + 2, 2) / 2;
}
double _easeOut(double v) => 1 - math.pow(1 - _clamp01(v), 3).toDouble();
/// Smooth 0->1->0 envelope between [a] and [b] of progress [p].
double _env(double p, double a, double b) {
  if (p <= a || p >= b) return 0;
  final m = (a + b) / 2;
  return p < m ? _easeInOut((p - a) / (m - a)) : _easeInOut((b - p) / (b - m));
}
/// Eased value within phase [a,b] of progress [p].
double _phase(double p, double a, double b) => _easeInOut((p - a) / (b - a));
double _lerpD(double a, double b, double f) => a + (b - a) * f;

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  Room _room = Room.living;
  CatAction _action = CatAction.idle;
  double _actionLeft = 0;
  double _t = 0;
  Timer? _timer;
  final math.Random _rand = math.Random();
  final SparkleGame _sparkles = SparkleGame();

  double _hunger = 80, _clean = 80, _energy = 85, _happy = 80, _toilet = 85;
  int _coins = 100, _xp = 0, _level = 1;
  final Set<String> _owned = {'shirt0'};
  final Map<String, int> _equipped = {'shirt': 0};
  String _lang = 'en';
  bool _sound = true, _music = true, _micOn = true;
  bool _loaded = false, _tutorial = false;
  int _tutStep = 0;
  String _speech = '';
  double _speechLeft = 0;
  double _foam = 0;
  bool _lampOn = true;
  int _lastReaction = -1;
  double _lookX = 0, _lookY = 0;
  double _blinkAt = 2, _blink = 0, _earAt = 4, _ear = 0;
  double _catX = 0; // walk offset -1..1
  double _walkDir = 1;
  double _pipHop = 0;
  // Part 2 animation state
  double _actionTotal = 1;
  double _lip = 0, _lipTarget = 0, _lipAt = 0;
  double _pointerAt = -10, _idleLookX = 0, _idleLookY = 0, _lookAt = 3;
  double _idleFor = 0;
  // smoothed pose channels (lerped every build => no snapping)
  double _sEye = 1, _sMouth = 0, _sBob = 0, _sTilt = 0, _sSquash = 1;
  double _sPaw = 0, _sLeftPaw = 0, _sRoll = 0, _sTail = 0, _sEar = 0;
  double _sLookX = 0, _sLookY = 0;
  final List<Particle> _particles = [];

  // audio / voice
  final AudioPlayer _player = AudioPlayer();
  final AudioPlayer _musicPlayer = AudioPlayer();
  final AudioRecorder _recorder = AudioRecorder();
  String _tmpDir = '';
  bool _recording = false, _playingVoice = false, _micExplained = false;
  StreamSubscription<Amplitude>? _ampSub;
  DateTime? _recStart, _lastLoud;
  bool _heardVoice = false;
  double _ampLevel = 0; // 0..1 live mic level for the meter
  int _petStreak = 0;
  double _lastPetAt = -10;
  String _lastZone = '';
  double _lastZoneAt = -10;
  int _shopTab = 0;

  // blender
  final List<Food> _blendPick = [];
  bool _blending = false;
  Color? _drinkColor;

  // mini games: 0 none,1 fish,2 balloon,3 ball,4 memory,5 jump
  int _game = 0;
  bool _gamePaused = false;
  int _score = 0;
  double _gameLeft = 0, _spawnAt = 0, _difficulty = 1;
  final List<Ent> _ents = [];
  double _ballX = 0.5, _ballY = 0.3, _ballVx = 0.25, _ballVy = 0;
  int _lives = 3;
  List<int> _cards = [];
  final Set<int> _flipped = {}, _matched = {};
  int _firstCard = -1, _moves = 0;
  bool _cardLock = false;
  double _jumpY = 0, _jumpVy = 0, _obstacleX = 1.2, _jumpSpeed = 0.45;
  final Map<int, int> _high = {};

  // daily tasks: feed/play/pet counts + claimed
  final Map<String, int> _taskCount = {'feed': 0, 'play': 0, 'pet': 0};
  final Set<String> _taskClaimed = {};

  String t(String key) => strings[_lang]?[key] ?? strings['en']?[key] ?? key;
  int get _xpNeed => 100 + (_level - 1) * 60;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _timer = Timer.periodic(const Duration(milliseconds: 33), (_) => _tick(0.033));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _ampSub?.cancel();
    _player.dispose();
    _musicPlayer.dispose();
    _recorder.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _save();
    }
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final dir = await getTemporaryDirectory();
    _tmpDir = dir.path;
    _coins = prefs.getInt('coins') ?? 100;
    _xp = prefs.getInt('xp') ?? 0;
    _level = prefs.getInt('level') ?? 1;
    _hunger = prefs.getDouble('hunger') ?? 80;
    _clean = prefs.getDouble('clean') ?? 80;
    _energy = prefs.getDouble('energy') ?? 85;
    _happy = prefs.getDouble('happy') ?? 80;
    _toilet = prefs.getDouble('toilet') ?? 85;
    _lang = prefs.getString('lang') ?? 'en';
    _sound = prefs.getBool('sound') ?? true;
    _music = prefs.getBool('music') ?? true;
    _micOn = prefs.getBool('micOn') ?? true;
    _micExplained = prefs.getBool('micExplained') ?? false;
    _owned.addAll(prefs.getStringList('owned') ?? []);
    for (final e in (prefs.getStringList('equipped') ?? [])) {
      final p = e.split(':');
      if (p.length == 2) _equipped[p[0]] = int.tryParse(p[1]) ?? 0;
    }
    for (var g = 1; g <= 5; g++) {
      _high[g] = prefs.getInt('high$g') ?? 0;
    }
    // Offline decay from last saved timestamp (cat never dies: floor 5).
    final last = prefs.getInt('lastSaved') ?? 0;
    if (last > 0) {
      final hours =
          (DateTime.now().millisecondsSinceEpoch - last) / 3600000.0;
      final h = hours.clamp(0.0, 72.0);
      _hunger = math.max(5, _hunger - h * 2.2);
      _clean = math.max(5, _clean - h * 1.4);
      _energy = math.max(5, _energy - h * 1.1);
      _happy = math.max(5, _happy - h * 1.6);
      _toilet = math.max(5, _toilet - h * 2.6);
    }
    // Daily tasks reset.
    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (prefs.getString('taskDay') != today) {
      await prefs.setString('taskDay', today);
    } else {
      for (final k in _taskCount.keys.toList()) {
        _taskCount[k] = prefs.getInt('task_$k') ?? 0;
      }
      _taskClaimed.addAll(prefs.getStringList('taskClaimed') ?? []);
    }
    _tutorial = !(prefs.getBool('tutorialDone') ?? false);
    if (!mounted) return;
    setState(() => _loaded = true);
    _startMusic();
    // Daily reward.
    if (prefs.getString('dailyDay') != today) {
      await prefs.setString('dailyDay', today);
      if (mounted) _showDaily();
    }
    _checkUpdate(silent: true);
  }

  Future<void> _save() async {
    if (!_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('coins', _coins);
    await prefs.setInt('xp', _xp);
    await prefs.setInt('level', _level);
    await prefs.setDouble('hunger', _hunger);
    await prefs.setDouble('clean', _clean);
    await prefs.setDouble('energy', _energy);
    await prefs.setDouble('happy', _happy);
    await prefs.setDouble('toilet', _toilet);
    await prefs.setString('lang', _lang);
    await prefs.setBool('sound', _sound);
    await prefs.setBool('music', _music);
    await prefs.setBool('micOn', _micOn);
    await prefs.setBool('micExplained', _micExplained);
    await prefs.setStringList('owned', _owned.toList());
    await prefs.setStringList(
        'equipped', _equipped.entries.map((e) => '${e.key}:${e.value}').toList());
    for (var g = 1; g <= 5; g++) {
      await prefs.setInt('high$g', _high[g] ?? 0);
    }
    for (final e in _taskCount.entries) {
      await prefs.setInt('task_${e.key}', e.value);
    }
    await prefs.setStringList('taskClaimed', _taskClaimed.toList());
    await prefs.setInt('lastSaved', DateTime.now().millisecondsSinceEpoch);
  }

  void _addXp(int amount) {
    _xp += amount;
    while (_xp >= _xpNeed) {
      _xp -= _xpNeed;
      _level++;
      _coins += 50;
      _say('${t('levelUp')} ${t('level')} $_level 🎉', 3);
      _burst('🎉', 14);
      _playSound('levelUp');
    }
  }

  void _say(String text, double seconds) {
    _speech = text;
    _speechLeft = seconds;
  }

  void _burst(String emoji, int count) {
    for (var i = 0; i < count; i++) {
      _particles.add(Particle(
        0.5 + (_rand.nextDouble() - 0.5) * 0.4,
        0.45 + (_rand.nextDouble() - 0.5) * 0.3,
        (_rand.nextDouble() - 0.5) * 0.25,
        -0.25 - _rand.nextDouble() * 0.3,
        emoji,
        1.4,
        22 + _rand.nextDouble() * 16,
      ));
    }
  }

  Future<void> _playSound(String key) async {
    if (!_sound || _tmpDir.isEmpty) return;
    try {
      final Future<File> f = switch (key) {
        'meow' => Synth.meow(_tmpDir),
        'purr' => Synth.purr(_tmpDir),
        'laugh' => Synth.laugh(_tmpDir),
        'surprised' => Synth.surprised(_tmpDir),
        'pop' => Synth.pop(_tmpDir),
        'chime' => Synth.chime(_tmpDir),
        'coin' => Synth.coin(_tmpDir),
        'chew' => Synth.chew(_tmpDir),
        'snore' => Synth.snore(_tmpDir),
        'splash' => Synth.splash(_tmpDir),
        'flush' => Synth.flush(_tmpDir),
        'brush' => Synth.brush(_tmpDir),
        'click' => Synth.click(_tmpDir),
        'sneeze' => Synth.sneeze(_tmpDir),
        'burp' => Synth.burp(_tmpDir),
        'hiccup' => Synth.hiccup(_tmpDir),
        'cry' => Synth.cry(_tmpDir),
        'angry' => Synth.angry(_tmpDir),
        'yawn' => Synth.yawn(_tmpDir),
        'squeak' => Synth.squeak(_tmpDir),
        'blender' => Synth.blender(_tmpDir),
        'jump' => Synth.jump(_tmpDir),
        'levelUp' => Synth.levelUp(_tmpDir),
        'boing' => Synth.boing(_tmpDir),
        'fart' => Synth.fart(_tmpDir),
        'kiss' => Synth.kiss(_tmpDir),
        _ => Synth.click(_tmpDir),
      };
      final file = await f;
      await _player.setPitch(1.0);
      await _player.setSpeed(1.0);
      await _player.setFilePath(file.path);
      await _player.play();
    } catch (_) {}
  }

  Future<void> _startMusic() async {
    if (!_music || _tmpDir.isEmpty) return;
    try {
      final file = await Synth.backgroundMusic(_tmpDir);
      await _musicPlayer.setFilePath(file.path);
      await _musicPlayer.setLoopMode(LoopMode.one);
      await _musicPlayer.setVolume(0.35);
      await _musicPlayer.play();
    } catch (_) {}
  }

  void _setAction(CatAction action, double seconds) {
    _action = action;
    _actionLeft = seconds;
    _actionTotal = seconds <= 0 ? 1 : seconds;
    _idleFor = 0;
  }

  void _tick(double dt) {
    if (!mounted || !_loaded) return;
    _t += dt;
    // needs decay (slow; cat never dies)
    final sleeping = _action == CatAction.sleeping;
    _hunger = math.max(5, _hunger - dt * 0.045);
    _clean = math.max(5, _clean - dt * 0.03);
    _happy = math.max(5, _happy - dt * 0.035);
    _toilet = math.max(5, _toilet - dt * 0.055);
    _energy = sleeping
        ? math.min(100, _energy + dt * 2.2)
        : math.max(5, _energy - dt * 0.04);
    if (_speechLeft > 0) _speechLeft -= dt;
    // blink + ear twitch timers
    _blinkAt -= dt;
    if (_blinkAt <= 0) {
      _blink = 0.16;
      _blinkAt = 1.6 + _rand.nextDouble() * 2.6;
    }
    if (_blink > 0) _blink -= dt;
    _earAt -= dt;
    if (_earAt <= 0) {
      _ear = 0.35;
      _earAt = 2.5 + _rand.nextDouble() * 4;
    }
    if (_ear > 0) _ear -= dt;
    // action timer
    if (_actionLeft > 0) {
      _actionLeft -= dt;
      if (_actionLeft <= 0 && _action != CatAction.sleeping) {
        _action = CatAction.idle;
      }
    }
    // occasional walk in living/garden
    if (_action == CatAction.idle &&
        (_room == Room.living || _room == Room.garden) &&
        _rand.nextDouble() < dt * 0.06) {
      _setAction(CatAction.walking, 2.6);
      _walkDir = _catX > 0 ? -1 : 1;
    }
    if (_action == CatAction.walking) {
      _catX = (_catX + _walkDir * dt * 0.35).clamp(-1.0, 1.0);
    }
    _pipHop = math.max(0, _pipHop - dt * 2);
    // Lip-sync envelope: pseudo-random syllable targets, smoothed.
    _lipAt -= dt;
    if (_lipAt <= 0) {
      _lipAt = 0.07 + _rand.nextDouble() * 0.09;
      _lipTarget = _rand.nextDouble() < 0.22
          ? 0.05
          : 0.35 + _rand.nextDouble() * 0.65;
    }
    _lip = _lerpD(_lip, _lipTarget, 1 - math.exp(-dt * 22));
    // Idle life: look around when finger has been away a while.
    _lookAt -= dt;
    if (_lookAt <= 0) {
      _lookAt = 1.8 + _rand.nextDouble() * 2.4;
      _idleLookX = (_rand.nextDouble() - 0.5) * 1.4;
      _idleLookY = (_rand.nextDouble() - 0.5) * 0.7;
    }
    // Occasional stretch/yawn or wave when idle for a while.
    if (_action == CatAction.idle && _game == 0) {
      _idleFor += dt;
      if (_idleFor > 14 && _rand.nextDouble() < dt * 0.25) {
        _idleFor = 0;
        if (_rand.nextBool()) {
          _setAction(CatAction.yawning, 1.8);
          _playSound('yawn');
        } else {
          _setAction(CatAction.waving, 1.6);
          _pipHop = 1;
        }
      }
    } else {
      _idleFor = 0;
    }
    for (final p in _particles) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += dt * 0.12;
      p.life -= dt;
    }
    _particles.removeWhere((p) => p.life <= 0);
    if (_game != 0 && !_gamePaused) _tickGame(dt);
    setState(() {});
  }

  // ---------------------------------------------------------- reactions
  void _react([Reaction? forced]) {
    Reaction r;
    if (forced != null) {
      r = forced;
    } else {
      var i = _rand.nextInt(reactions.length);
      if (i == _lastReaction) i = (i + 1) % reactions.length;
      _lastReaction = i;
      r = reactions[i];
    }
    _setAction(r.action, r.seconds);
    _say(_lang == 'bn' ? r.bn : r.en, r.seconds);
    _burst(r.particle, 8);
    _playSound(r.sound);
    _pipHop = 1;
    _happy = math.min(100, _happy + 2);
    _addXp(2);
  }

  void _petTask() {
    _taskCount['pet'] = (_taskCount['pet'] ?? 0) + 1;
    _save();
  }

  /// Pick a reaction from [idxs] that is not the one just played.
  void _reactFrom(List<int> idxs) {
    var pool = idxs.where((i) => i != _lastReaction).toList();
    if (pool.isEmpty) pool = idxs;
    final i = pool[_rand.nextInt(pool.length)];
    _lastReaction = i;
    _react(reactions[i]);
  }

  void _onCatTap(Offset local, Size size) {
    if (_action == CatAction.sleeping || _game != 0) return;
    final fx = local.dx / size.width;
    final fy = local.dy / size.height;
    _petTask();
    final String zone;
    if (fy < 0.30 && fx > 0.38 && fx < 0.62) {
      zone = 'nose';
    } else if (fy < 0.38) {
      zone = 'head';
    } else if (fx > 0.78 && fy > 0.45 && fy < 0.85) {
      zone = 'tail';
    } else if (fy > 0.88) {
      zone = 'foot';
    } else if (fx < 0.22 && fy > 0.5) {
      zone = 'paw';
    } else if (fy > 0.55 && fy < 0.85) {
      zone = 'belly';
    } else {
      zone = 'body';
    }
    final prevZone = _lastZone;
    final prevAt = _lastZoneAt;
    _lastZone = zone;
    _lastZoneAt = _t;
    // Combo: belly tickle + tail pull in quick succession.
    if (((zone == 'tail' && prevZone == 'belly') ||
            (zone == 'belly' && prevZone == 'tail')) &&
        _t - prevAt < 2.2) {
      _setAction(CatAction.dizzy, 2.6);
      _say(t('combo'), 2.6);
      _burst('💖', 10);
      _burst('⭐', 8);
      _playSound('laugh');
      _pipHop = 1;
      _happy = math.min(100, _happy + 5);
      _addXp(4);
      return;
    }
    // Combo: 3 fast head pets = super purr hearts burst.
    if (zone == 'head') {
      _petStreak = (_t - _lastPetAt < 1.6) ? _petStreak + 1 : 1;
      _lastPetAt = _t;
      if (_petStreak >= 3) {
        _petStreak = 0;
        _setAction(CatAction.purring, 3.0);
        _say(t('superPurr'), 3.0);
        _burst('💖', 22);
        _burst('✨', 10);
        _playSound('purr');
        _pipHop = 1;
        _happy = math.min(100, _happy + 6);
        _addXp(4);
        return;
      }
    } else {
      _petStreak = 0;
    }
    switch (zone) {
      case 'nose':
        _reactFrom([4, 30, 5]);
        break;
      case 'head':
        _reactFrom([0, 21, 1, 28]);
        break;
      case 'tail':
        _reactFrom([6, 27, 7]);
        break;
      case 'foot':
        _reactFrom([10, 11, 22]);
        break;
      case 'paw':
        _reactFrom([8, 29, 9]);
        break;
      case 'belly':
        _reactFrom([2, 3, 20]);
        break;
      default:
        _react();
    }
  }

  void _onSwipe(double velocity) {
    if (_action == CatAction.sleeping || _game != 0) return;
    if (velocity.abs() > 900) {
      _reactFrom([12, 26, 13]); // dizzy spin
    }
  }

  // ---------------------------------------------------------- voice
  Future<void> _talkTap() async {
    if (!_micOn || _playingVoice) return;
    if (_recording) {
      await _stopRecording(play: true);
      return;
    }
    if (!_micExplained) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          title: const Text('🎤'),
          content: Text(t('micWhy')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('allow'))),
          ],
        ),
      );
      if (ok != true) return;
      _micExplained = true;
      _save();
    }
    try {
      if (!await _recorder.hasPermission()) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(t('micDenied'))));
        }
        return;
      }
      // Never record the game's own sound: stop effects, pause music,
      // then wait for the playback tail to die away.
      try {
        await _player.stop();
        await _musicPlayer.pause();
      } catch (_) {}
      await Future<void>.delayed(const Duration(milliseconds: 350));
      final path = '$_tmpDir/voice.wav';
      await _recorder.start(const RecordConfig(encoder: AudioEncoder.wav), path: path);
      _recording = true;
      _heardVoice = false;
      _recStart = DateTime.now();
      _lastLoud = DateTime.now();
      _ampLevel = 0;
      _say(t('listening'), 8);
      _ampSub = _recorder
          .onAmplitudeChanged(const Duration(milliseconds: 90))
          .listen((amp) {
        // Amplitude in dBFS (negative). Voice is roughly > -38 dB.
        final level = ((amp.current + 52) / 40).clamp(0.0, 1.0);
        _ampLevel = _ampLevel * 0.55 + level * 0.45;
        if (amp.current > -38) {
          _heardVoice = true;
          _lastLoud = DateTime.now();
        }
      });
      setState(() {});
    } catch (_) {}
  }

  Future<void> _stopRecording({required bool play}) async {
    if (!_recording) return;
    _recording = false;
    _ampLevel = 0;
    await _ampSub?.cancel();
    _ampSub = null;
    String? path;
    try {
      path = await _recorder.stop();
    } catch (_) {}
    setState(() {});
    if (!play || path == null) return;
    final dur = _recStart == null
        ? 0
        : DateTime.now().difference(_recStart!).inMilliseconds;
    if (!_heardVoice || dur < 450) {
      _say('Meow?', 1.4);
      _playSound('meow');
      if (_music) _musicPlayer.play();
      try {
        await File(path).delete();
      } catch (_) {}
      return;
    }
    _playingVoice = true;
    try {
      await _player.setFilePath(path);
      final d = _player.duration ?? const Duration(seconds: 2);
      await _player.setPitch(1.8);
      await _player.setSpeed(1.05);
      _setAction(CatAction.talking, d.inMilliseconds / 1000.0 + 0.3);
      _pipHop = 1;
      await _player.play();
      await _player.playerStateStream.firstWhere(
          (s) => s.processingState == ProcessingState.completed);
    } catch (_) {}
    _playingVoice = false;
    if (_music) _musicPlayer.play();
    try {
      await File(path).delete();
    } catch (_) {}
    if (mounted) setState(() {});
  }

  void _voiceAutoStopCheck() {
    if (!_recording || _lastLoud == null) return;
    final now = DateTime.now();
    final silence = now.difference(_lastLoud!).inMilliseconds;
    final total =
        _recStart == null ? 0 : now.difference(_recStart!).inMilliseconds;
    if ((_heardVoice && silence > 1200) || total > 8000) {
      _stopRecording(play: true);
    }
  }

  // ---------------------------------------------------------- pose
  CatPose _pose() {
    // Action progress 0..1 (sleeping/idle loop on _t instead).
    final p = _actionTotal > 0
        ? _clamp01(1 - _actionLeft / _actionTotal)
        : 0.0;
    final env = _env(p, 0, 1); // smooth in/out envelope for one-shots
    var eyeOpen = _blink > 0 ? 0.08 : 1.0;
    var mouth = 0.0;
    var bob = math.sin(_t * 2.2) * 2.5;
    var tilt = math.sin(_t * 0.9) * 0.015;
    var squash = 1 + math.sin(_t * 2.2) * 0.012; // breathing
    var paw = 0.0, leftPaw = 0.0, roll = 0.0, walk = 0.0;
    var expr = 0;
    var tears = 0.0, dizzy = 0.0, angry = 0.0, sour = 0.0, spicy = 0.0;
    var tail = math.sin(_t * 2.6) * 0.28 + math.sin(_t * 1.1) * 0.08;
    var ear = _ear > 0 ? math.sin(_t * 40) * 0.25 * _env(1 - _ear / 0.35, 0, 1) : 0.0;
    switch (_action) {
      case CatAction.talking:
        mouth = 0.08 + _lip * 0.85;
        bob = math.sin(_t * 5.2) * 2.4;
        tilt = math.sin(_t * 1.7) * 0.045;
        eyeOpen = 0.92;
        break;
      case CatAction.singing:
        expr = 10;
        mouth = 0.25 + _lip * 0.7;
        tilt = math.sin(_t * 2.4) * 0.1;
        bob = -math.max(0, math.sin(_t * 4.8)) * 5;
        paw = 0.55 + 0.35 * math.sin(_t * 4);
        leftPaw = 0.55 + 0.35 * math.sin(_t * 4 + math.pi);
        break;
      case CatAction.dancing:
        // Beat-synced: ~132 BPM, each style a distinct eased pattern.
        final beat = _t * 2.2;
        final frac = beat - beat.floorToDouble();
        final bounce = math.pow(math.sin(frac * math.pi), 1.6).toDouble();
        expr = 1;
        mouth = 0.35 + _lip * 0.4;
        switch (_danceStyle) {
          case 0: // Bounce
            bob = -bounce * 24;
            squash = 1 - (1 - bounce) * 0.05 + bounce * 0.03;
            paw = 0.4 + bounce * 0.6;
            leftPaw = 0.4 + bounce * 0.6;
          case 1: // Spin Party
            roll = math.sin(_t * 3.4) * 0.55;
            bob = -bounce * 12;
            paw = 1;
            leftPaw = 1;
          case 2: // Side Shuffle
            tilt = math.sin(beat * math.pi) * 0.24;
            bob = -bounce * 8;
            paw = 0.3 + math.max(0, math.sin(beat * math.pi)) * 0.7;
            leftPaw = 0.3 + math.max(0, -math.sin(beat * math.pi)) * 0.7;
          case 3: // Jump Star
            bob = -math.pow(math.sin(frac * math.pi), 1.2).toDouble() * 38;
            paw = bounce;
            leftPaw = bounce;
            squash = 1 + bounce * 0.05 - (1 - bounce) * 0.06;
          case 4: // Wiggle
            squash = 1 + math.sin(_t * 9) * 0.07;
            tilt = math.sin(_t * 9) * 0.1;
            bob = math.sin(_t * 18) * 2;
            paw = 0.6;
            leftPaw = 0.6;
          default: // Tail Twist
            tilt = math.sin(_t * 6.5) * 0.17;
            bob = -bounce * 10;
            paw = 0.5 + 0.4 * math.sin(_t * 6.5);
            leftPaw = 0.5 - 0.4 * math.sin(_t * 6.5);
        }
        tail = math.sin(_t * 8.8) * 0.55;
        break;
      case CatAction.eating:
      case CatAction.drinking:
        // Head dip toward bowl, then chew cycles.
        final dip = _env(p, 0, 0.35);
        final chew = 0.5 + 0.5 * math.sin(_t * 10.5);
        tilt = dip * 0.16;
        bob = dip * 9 + chew * 1.6;
        mouth = 0.12 + chew * 0.42;
        eyeOpen = 0.45;
        paw = 0.25;
        leftPaw = 0.25;
        break;
      case CatAction.laughing:
        expr = 1;
        mouth = 0.55 + 0.35 * env;
        bob = math.sin(_t * 15) * 4.5 * env;
        roll = math.sin(_t * 4.6) * 0.38 * env;
        tilt = math.sin(_t * 7.5) * 0.08 * env;
        eyeOpen = 0.12;
        paw = 0.5 * env;
        leftPaw = 0.5 * env;
        break;
      case CatAction.purring:
        eyeOpen = 0.1;
        tilt = 0.09 * env + math.sin(_t * 1.8) * 0.02;
        squash = 1 + 0.025 * env + math.sin(_t * 9) * 0.006; // purr vibration
        tail = math.sin(_t * 1.6) * 0.18;
        break;
      case CatAction.surprised:
        expr = 7;
        // Startle: quick hop up, freeze, settle.
        bob = -_env(p, 0.05, 0.75) * 30;
        squash = 1 + _env(p, 0, 0.3) * 0.06 - _env(p, 0.7, 1) * 0.05;
        mouth = 0.65 * env;
        paw = 0.8 * env;
        leftPaw = 0.8 * env;
        eyeOpen = 1;
        break;
      case CatAction.highFive:
        paw = _easeOut(_phase(p, 0, 0.35)) - _phase(p, 0.75, 1) * 0.9;
        bob = -_env(p, 0.1, 0.8) * 10;
        mouth = 0.5 * env;
        tilt = -0.06 * env;
        break;
      case CatAction.sleeping:
        expr = 4;
        eyeOpen = 0;
        // Slow deep breathing, relaxed ears and tail.
        final br = math.sin(_t * 1.25);
        bob = br * 2.6;
        squash = 1 + br * 0.022;
        tilt = 0.07;
        tail = math.sin(_t * 0.7) * 0.1;
        ear = 0.12;
        break;
      case CatAction.showering:
        eyeOpen = 0.15;
        // Scrub wiggle.
        roll = math.sin(_t * 8.5) * 0.07;
        tilt = math.sin(_t * 8.5 + 1.2) * 0.06;
        bob = math.sin(_t * 17) * 2.2;
        paw = 0.65 + 0.3 * math.sin(_t * 8.5);
        leftPaw = 0.65 - 0.3 * math.sin(_t * 8.5);
        mouth = 0.3;
        break;
      case CatAction.brushing:
        mouth = 0.5 + 0.28 * math.sin(_t * 13);
        tilt = math.sin(_t * 6.5) * 0.055;
        paw = 0.85;
        break;
      case CatAction.crying:
        expr = 2;
        tears = env;
        mouth = 0.45 * env;
        bob = math.sin(_t * 9) * 2.6 * env;
        tilt = 0.1 * env;
        eyeOpen = 0.55;
        break;
      case CatAction.angry:
        expr = 3;
        angry = env;
        tilt = math.sin(_t * 17) * 0.035 * env;
        bob = -3 * env;
        squash = 1 + 0.03 * env;
        tail = math.sin(_t * 7) * 0.5;
        ear = 0.35 * env;
        break;
      case CatAction.yawning:
        expr = 5;
        // Slow open, hold, close; paw covers mouth at the peak; stretch.
        mouth = _env(p, 0.05, 0.95) * 0.95;
        eyeOpen = 1 - _env(p, 0, 0.8) * 0.85;
        paw = _env(p, 0.3, 0.95) * 0.75;
        squash = 1 + _env(p, 0.1, 0.9) * 0.045;
        bob = -_env(p, 0.1, 0.9) * 5;
        break;
      case CatAction.sneezing:
        expr = 6;
        // Anticipation: head pulls back, then explosive forward sneeze.
        final anti = _phase(p, 0, 0.45);
        final blast = _env(p, 0.45, 0.72);
        tilt = -anti * 0.14 + blast * 0.3;
        bob = -anti * 6 + blast * 16;
        eyeOpen = 1 - anti * 0.7 - blast * 0.3;
        mouth = anti * 0.35 + blast * 0.75;
        squash = 1 + anti * 0.03 - blast * 0.05;
        break;
      case CatAction.burping:
        expr = 7;
        final b = _env(p, 0.25, 0.8);
        mouth = b * 0.9;
        squash = 1 + b * 0.05;
        bob = -b * 4;
        tilt = b * 0.07;
        break;
      case CatAction.hiccup:
        expr = 7;
        // Three sharp hiccup pops.
        final h = math.pow(math.max(0, math.sin(p * math.pi * 3)), 3).toDouble();
        bob = -h * 15;
        mouth = h * 0.6;
        squash = 1 + h * 0.04;
        eyeOpen = 1 - h * 0.4;
        break;
      case CatAction.dizzy:
        dizzy = env;
        roll = math.sin(_t * 2.1) * 0.42 * env;
        tilt = math.sin(_t * 3.0) * 0.2 * env;
        bob = math.sin(_t * 4.2) * 3 * env;
        mouth = 0.35 * env;
        eyeOpen = 0.7;
        break;
      case CatAction.jumping:
        // Anticipation crouch -> launch stretch -> land squash -> recover.
        final crouch = _env(p, 0, 0.32);
        final air = _env(p, 0.22, 0.82);
        final land = _env(p, 0.78, 1);
        bob = crouch * 10 - air * 54;
        squash = 1 - crouch * 0.13 + air * 0.07 - land * 0.1;
        paw = air * 0.85;
        leftPaw = air * 0.85;
        mouth = 0.25 + air * 0.45;
        tilt = -air * 0.05;
        tail = math.sin(_t * 5) * 0.4;
        break;
      case CatAction.waving:
        // Paw up with eased oscillation, friendly head tilt.
        paw = _easeOut(_phase(p, 0, 0.25)) * (1 - _phase(p, 0.8, 1));
        tilt = (0.08 + math.sin(_t * 7) * 0.045) * env;
        bob = -math.max(0, math.sin(_t * 7)) * 3 * env;
        mouth = 0.5 * env;
        break;
      case CatAction.walking:
        walk = _t * 8.6;
        // Double-bounce gait with arm swing and forward lean.
        bob = -math.max(0, math.sin(_t * 17.2)) * 4.5;
        tilt = _walkDir * 0.055;
        paw = math.max(0, math.sin(_t * 8.6)) * 0.45;
        leftPaw = math.max(0, -math.sin(_t * 8.6)) * 0.45;
        squash = 1 + math.sin(_t * 17.2) * 0.015;
        tail = math.sin(_t * 4.3) * 0.35;
        break;
      case CatAction.sour:
        expr = 8;
        sour = env;
        eyeOpen = 1 - env * 0.75;
        tilt = math.sin(_t * 11) * 0.07 * env;
        bob = math.sin(_t * 22) * 1.8 * env;
        break;
      case CatAction.spicy:
        expr = 9;
        spicy = env;
        mouth = 0.85 * env;
        bob = math.sin(_t * 13) * 4 * env;
        paw = 0.7 * env + math.sin(_t * 13) * 0.2 * env;
        leftPaw = 0.7 * env - math.sin(_t * 13) * 0.2 * env;
        break;
      case CatAction.toilet:
        eyeOpen = 0.3;
        squash = 0.96 + math.sin(_t * 3) * 0.008;
        tilt = 0.05;
        break;
      case CatAction.idle:
        if (_energy < 25) {
          expr = 4;
          eyeOpen = math.min(eyeOpen, 0.45);
          bob = math.sin(_t * 1.6) * 2;
          tilt = math.sin(_t * 0.8) * 0.05;
        }
        break;
    }
    // ---- smooth transitions: lerp every channel toward its target ----
    const f = 0.38; // ~30fps tick => settles in ~150ms, no snapping
    _sEye = _lerpD(_sEye, eyeOpen, 0.55);
    _sMouth = _lerpD(_sMouth, mouth, 0.65);
    _sBob = _lerpD(_sBob, bob, 0.6);
    _sTilt = _lerpD(_sTilt, tilt, f);
    _sSquash = _lerpD(_sSquash, squash, 0.5);
    _sPaw = _lerpD(_sPaw, paw, 0.5);
    _sLeftPaw = _lerpD(_sLeftPaw, leftPaw, 0.5);
    _sRoll = _lerpD(_sRoll, roll, f);
    _sTail = _lerpD(_sTail, tail, 0.5);
    _sEar = _lerpD(_sEar, ear, 0.6);
    // Eyes follow finger; wander when idle and finger is away.
    final fingerAway = _t - _pointerAt > 3;
    final targetLookX = fingerAway ? _idleLookX : _lookX.clamp(-1.0, 1.0);
    final targetLookY = fingerAway ? _idleLookY : _lookY.clamp(-1.0, 1.0);
    _sLookX = _lerpD(_sLookX, targetLookX, 0.18);
    _sLookY = _lerpD(_sLookY, targetLookY, 0.18);
    return CatPose(
      eyeOpen: _sEye.clamp(0.0, 1.0),
      mouthOpen: _sMouth.clamp(0.0, 1.0),
      tailAngle: _sTail,
      bob: _sBob,
      tilt: _sTilt,
      squash: _sSquash,
      pawRaise: _sPaw.clamp(0.0, 1.0),
      leftPawRaise: _sLeftPaw.clamp(0.0, 1.0),
      earTwitch: _sEar,
      sleeping: _action == CatAction.sleeping,
      foam: _foam,
      lookX: _sLookX,
      lookY: _sLookY,
      expression: expr,
      roll: _sRoll,
      walkPhase: walk,
      shirt: _equipped['shirt'] ?? 0,
      hat: _equipped['hat'] ?? -1,
      glasses: _equipped['glasses'] ?? -1,
      bow: _equipped['bow'] ?? -1,
      scarf: _equipped['scarf'] ?? -1,
      tears: tears,
      dizzy: dizzy,
      angry: angry,
      sour: sour,
      spicy: spicy,
    );
  }

  int _danceStyle = 0;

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
      if (res.statusCode == 403 || res.statusCode == 429) {
        if (!silent && mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(t('rateLimit'))));
        }
        return;
      }
      if (res.statusCode != 200) throw Exception('http ${res.statusCode}');
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final tag = (data['tag_name'] as String? ?? '').replaceFirst('v', '');
      final notes = data['body'] as String? ?? '';
      String? apkUrl;
      var apkSize = 0;
      for (final asset in (data['assets'] as List? ?? [])) {
        final m = asset as Map;
        final url = m['browser_download_url'] as String? ?? '';
        if (url.endsWith('.apk')) {
          apkUrl = url;
          apkSize = (m['size'] as num?)?.toInt() ?? 0;
        }
      }
      if (!mounted) return;
      if (tag.isNotEmpty && _compareVersion(tag, appVersion) > 0 && apkUrl != null) {
        _showUpdateDialog(tag, notes, apkUrl, apkSize);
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

  void _showUpdateDialog(String version, String notes, String apkUrl, int size) {
    final mb = size > 0 ? (size / 1048576).toStringAsFixed(1) : '?';
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text('🎉 ${t('updateAvailable')} v$version',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Text(
              '${t('size')}: $mb MB\n\n${notes.isEmpty ? 'Talking Cat v$version' : notes}'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('later'))),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              _downloadUpdate(apkUrl, version, size);
            },
            child: Text(t('download')),
          ),
        ],
      ),
    );
  }

  Future<void> _downloadUpdate(String url, String version, int expectedSize) async {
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
            title: Text(t('downloading')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(
                    value: progress > 0 ? progress : null, minHeight: 12),
                const SizedBox(height: 12),
                Text(failed ? t('downloadFailed') : '${(progress * 100).round()}%'),
              ],
            ),
            actions: [
              if (failed)
                FilledButton(
                    onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
            ],
          );
        },
      ),
    );
    try {
      final dir = await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/TalkingCat-v$version.apk');
      final client = http.Client();
      final response = await client
          .send(http.Request('GET', Uri.parse(url)))
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) throw Exception('http');
      final total = response.contentLength ?? expectedSize;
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
      client.close();
      // Verify size before opening the installer.
      final actual = await file.length();
      if (expectedSize > 0 && actual != expectedSize) {
        throw Exception('size mismatch $actual != $expectedSize');
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      await OpenFilex.open(file.path);
    } catch (_) {
      failed = true;
      setDialogState?.call(() {});
    }
  }

  void _showDaily() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text('🎁 ${t('daily')}'),
        content: const Text('🪙 +50', style: TextStyle(fontSize: 32)),
        actions: [
          FilledButton(
            onPressed: () {
              _coins += 50;
              _playSound('coin');
              _burst('🪙', 10);
              _save();
              Navigator.pop(ctx);
              setState(() {});
            },
            child: Text(t('claim')),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------- room actions
  void _feed(Food food) {
    if (food.price > _coins) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(t('notEnough'))));
      return;
    }
    _coins -= food.price;
    _hunger = math.min(100, _hunger + food.fill);
    _toilet = math.max(5, _toilet - 4);
    _taskCount['feed'] = (_taskCount['feed'] ?? 0) + 1;
    _playSound('chew');
    if (food.taste == 'sour') {
      _setAction(CatAction.sour, 2.0);
      _say(t('sourFace'), 2);
      _burst('🍋', 6);
    } else if (food.taste == 'spicy') {
      _setAction(CatAction.spicy, 2.4);
      _say(t('spicyFace'), 2.4);
      _burst('🔥', 10);
      _happy = math.max(5, _happy - 3);
    } else if (food.taste == 'sweet') {
      _setAction(CatAction.eating, 2.0);
      _say(t('sweetFace'), 2);
      _burst('💖', 8);
      _happy = math.min(100, _happy + 5);
    } else {
      _setAction(CatAction.eating, 2.0);
      _say(t('yummy'), 2);
      _burst('💖', 8);
      _happy = math.min(100, _happy + 4);
    }
    _pipHop = 1;
    _addXp(4);
    _save();
    setState(() {});
  }

  void _blend() {
    if (_blendPick.length < 2 || _blending) return;
    _blending = true;
    _playSound('blender');
    _burst('🫧', 12);
    final colors = <String, Color>{
      'apple': Colors.red, 'banana': Colors.yellow, 'orange': Colors.orange,
      'lemon': Colors.yellow, 'grapes': Colors.purple,
      'strawberry': Colors.pink, 'watermelon': Colors.red,
      'pineapple': Colors.amber,
    };
    var r = 0, g = 0, b = 0;
    for (final f in _blendPick) {
      final c = colors[f.id] ?? Colors.green;
      r += (c.r * 255).round();
      g += (c.g * 255).round();
      b += (c.b * 255).round();
    }
    final n = _blendPick.length;
    Future<void>.delayed(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      setState(() {
        _blending = false;
        _drinkColor = Color.fromARGB(255, r ~/ n, g ~/ n, b ~/ n);
        _blendPick.clear();
      });
      _burst('🥤', 8);
      _playSound('chime');
    });
    setState(() {});
  }

  void _drink() {
    if (_drinkColor == null) return;
    _drinkColor = null;
    _hunger = math.min(100, _hunger + 15);
    _happy = math.min(100, _happy + 6);
    _setAction(CatAction.drinking, 2.0);
    _say(t('yummy'), 2);
    _burst('💖', 8);
    _playSound('chew');
    _addXp(4);
    _save();
    setState(() {});
  }

  void _sing(int index) {
    _setAction(CatAction.singing, Synth.songSeconds(index));
    _happy = math.min(100, _happy + 6);
    _burst('🎵', 12);
    _pipHop = 1;
    _addXp(5);
    if (_sound) {
      Synth.song(_tmpDir, index).then((file) async {
        await _player.setPitch(1.0);
        await _player.setSpeed(1.0);
        await _player.setFilePath(file.path);
        await _player.play();
      }).catchError((_) {});
    }
    _save();
  }

  void _dance(int style) {
    _danceStyle = style;
    _setAction(CatAction.dancing, 8);
    _happy = math.min(100, _happy + 8);
    _energy = math.max(5, _energy - 3);
    _burst('🎶', 14);
    _pipHop = 1;
    _addXp(5);
    if (_sound) {
      Synth.danceBeat(_tmpDir, style).then((file) async {
        await _player.setPitch(1.0);
        await _player.setSpeed(1.0);
        await _player.setFilePath(file.path);
        await _player.play();
      }).catchError((_) {});
    }
    _save();
  }

  void _buyOrEquip(ShopItem item) {
    if (!_owned.contains(item.id)) {
      if (_level < item.level) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('${t('lockedLevel')} ${item.level} 🔒')));
        return;
      }
      if (_coins < item.price) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(t('notEnough'))));
        return;
      }
      _coins -= item.price;
      _owned.add(item.id);
      _playSound('coin');
    }
    if (_equipped[item.slot] == item.variant &&
        item.slot != 'shirt' &&
        item.slot != 'wall' &&
        item.slot != 'floor') {
      _equipped.remove(item.slot);
    } else {
      _equipped[item.slot] = item.variant;
    }
    _burst('✨', 8);
    _pipHop = 1;
    _addXp(3);
    _save();
    setState(() {});
  }

  // ---------------------------------------------------------- mini games
  void _startGame(int game) {
    _game = game;
    _gamePaused = false;
    _score = 0;
    _difficulty = 1;
    _ents.clear();
    _spawnAt = 0;
    _lives = 3;
    _gameLeft = (game == 4 || game == 5) ? 0 : 30;
    if (game == 3) {
      _ballX = 0.5;
      _ballY = 0.3;
      _ballVx = 0.25;
      _ballVy = 0;
    }
    if (game == 4) {
      _cards = [0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5]..shuffle(_rand);
      _flipped.clear();
      _matched.clear();
      _firstCard = -1;
      _moves = 0;
    }
    if (game == 5) {
      _jumpY = 0;
      _jumpVy = 0;
      _obstacleX = 1.2;
      _jumpSpeed = 0.45;
    }
    _playSound('click');
    setState(() {});
  }

  void _endGame() {
    final reward = _game == 4 ? math.max(5, 40 - _moves) : _score;
    _coins += reward;
    if (_score > (_high[_game] ?? 0)) _high[_game] = _score;
    _taskCount['play'] = (_taskCount['play'] ?? 0) + 1;
    _addXp(10);
    _playSound('coin');
    _burst('🪙', 12);
    final score = _score;
    _game = 0;
    _save();
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text('🏆 ${t('gameOver')}'),
        content: Text('${t('score')}: $score\n🪙 +$reward ${t('coinsEarned')}',
            style: const TextStyle(fontSize: 20)),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
    setState(() {});
  }

  void _tickGame(double dt) {
    _difficulty += dt * 0.03;
    if (_game == 1 || _game == 2) {
      _gameLeft -= dt;
      _spawnAt -= dt;
      if (_spawnAt <= 0) {
        _spawnAt = math.max(0.35, 0.9 / _difficulty);
        _ents.add(Ent(_rand.nextDouble() * 0.85 + 0.05, -0.05,
            (0.25 + _rand.nextDouble() * 0.2) * _difficulty,
            _game == 1 ? '🐟' : '🎈',
            kind: _rand.nextInt(5)));
      }
      for (final e in _ents) {
        e.y += e.vy * dt;
        if (_game == 2) e.x += math.sin(_t * 3 + e.y * 8) * dt * 0.05;
      }
      _ents.removeWhere((e) => e.y > 1.05);
      if (_gameLeft <= 0) _endGame();
    } else if (_game == 3) {
      _gameLeft -= dt;
      _ballVy += dt * 0.9;
      _ballX += _ballVx * dt;
      _ballY += _ballVy * dt;
      if (_ballX < 0.05 || _ballX > 0.95) _ballVx = -_ballVx;
      if (_ballY > 0.92) {
        _lives--;
        _ballY = 0.3;
        _ballVy = 0;
        _playSound('surprised');
        if (_lives <= 0) _endGame();
      }
      if (_gameLeft <= 0 && _game == 3) _endGame();
    } else if (_game == 5) {
      _jumpSpeed += dt * 0.02;
      _obstacleX -= _jumpSpeed * dt;
      if (_jumpY > 0 || _jumpVy > 0) {
        _jumpVy -= dt * 2.6;
        _jumpY = math.max(0, _jumpY + _jumpVy * dt);
      }
      if (_obstacleX < -0.1) {
        _obstacleX = 1.1 + _rand.nextDouble() * 0.5;
        _score++;
        _playSound('pop');
      }
      // collision: obstacle near cat and cat on ground
      if (_obstacleX > 0.16 && _obstacleX < 0.30 && _jumpY < 0.10) {
        _endGame();
      }
    }
  }

  void _tapEnt(Ent e) {
    _ents.remove(e);
    _score++;
    _playSound('pop');
    _burst(_game == 1 ? '✨' : '💥', 4);
    setState(() {});
  }

  void _tapCard(int i) {
    if (_cardLock || _flipped.contains(i) || _matched.contains(i)) return;
    _playSound('click');
    setState(() => _flipped.add(i));
    if (_firstCard == -1) {
      _firstCard = i;
      return;
    }
    _moves++;
    final first = _firstCard;
    _firstCard = -1;
    if (_cards[first] == _cards[i]) {
      _matched.addAll([first, i]);
      _score += 10;
      _playSound('chime');
      if (_matched.length == _cards.length) {
        Future<void>.delayed(const Duration(milliseconds: 600), () {
          if (mounted && _game == 4) _endGame();
        });
      }
    } else {
      _cardLock = true;
      Future<void>.delayed(const Duration(milliseconds: 750), () {
        if (!mounted) return;
        setState(() {
          _flipped.remove(first);
          _flipped.remove(i);
          _cardLock = false;
        });
      });
    }
    setState(() {});
  }

  // ---------------------------------------------------------- UI helpers
  Color _needColor(double v) =>
      v >= 55 ? Colors.green : (v >= 30 ? Colors.amber : Colors.red);

  List<Color> get _wallColors {
    const walls = [
      [Color(0xFFFFD6E8), Color(0xFFFFF3E0)],
      [Color(0xFFB3E5FC), Color(0xFFE1F5FE)],
      [Color(0xFFC8E6C9), Color(0xFFF1F8E9)],
      [Color(0xFFD1C4E9), Color(0xFFF3E5F5)],
      [Color(0xFFFFCCBC), Color(0xFFFFF8E1)],
      [Color(0xFF283593), Color(0xFF5E35B1)],
    ];
    return switch (_room) {
      Room.kitchen => [const Color(0xFFFFF9C4), const Color(0xFFFFECB3)],
      Room.bathroom => [const Color(0xFFB2EBF2), const Color(0xFFE0F7FA)],
      Room.bedroom => _lampOn
          ? [const Color(0xFFD1C4E9), const Color(0xFFEDE7F6)]
          : [const Color(0xFF1A237E), const Color(0xFF283593)],
      Room.garden => [const Color(0xFFA5D6A7), const Color(0xFFE8F5E9)],
      Room.playground => [const Color(0xFF81D4FA), const Color(0xFFE1F5FE)],
      _ => walls[(_equipped['wall'] ?? 0).clamp(0, 5)],
    };
  }

  Color get _floorColor {
    const floors = [
      Color(0xFFBCAAA4), Color(0xFF90CAF9), Color(0xFF81C784), Color(0xFFCE93D8)
    ];
    if (_room == Room.garden) return const Color(0xFF66BB6A);
    return floors[(_equipped['floor'] ?? 0).clamp(0, 3)];
  }

  Widget _roundBtn(String emoji, String label, double need, VoidCallback onTap,
      {bool active = false}) {
    final base = _needColor(need);
    return _Pressable(
      onTap: () {
        _playSound('click');
        onTap();
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-0.35, -0.45),
                radius: 1.15,
                colors: [
                  Color.lerp(base, Colors.white, 0.45)!,
                  base,
                  Color.lerp(base, Colors.black, 0.22)!,
                ],
                stops: const [0.0, 0.55, 1.0],
              ),
              border: Border.all(
                  color: active ? Colors.white : Colors.white54,
                  width: active ? 4 : 2),
              boxShadow: [
                BoxShadow(
                    color: base.withValues(alpha: 0.5),
                    blurRadius: active ? 12 : 6,
                    offset: const Offset(0, 3))
              ],
            ),
            alignment: Alignment.center,
            child: Text(emoji, style: const TextStyle(fontSize: 28)),
          ),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black87)),
        ],
      ),
    );
  }

  Widget _chip(String emoji, String label, VoidCallback onTap,
      {bool selected = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: FilledButton.tonal(
        style: FilledButton.styleFrom(
          backgroundColor: selected ? Colors.orange.shade200 : null,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        ),
        onPressed: () {
          _playSound('click');
          onTap();
        },
        child: Text('$emoji $label', style: const TextStyle(fontSize: 16)),
      ),
    );
  }

  Widget _needBar(String emoji, double value) {
    final frac = (value / 100).clamp(0.0, 1.0);
    // Smooth red -> amber -> green colour transition.
    final color = frac < 0.3
        ? Color.lerp(Colors.red, Colors.amber, frac / 0.3)!
        : Color.lerp(Colors.amber, Colors.green, (frac - 0.3) / 0.7)!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 15)),
        const SizedBox(width: 3),
        Container(
          width: 54,
          height: 11,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.white70),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: frac),
              duration: const Duration(milliseconds: 450),
              builder: (ctx, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 11,
                backgroundColor: Colors.transparent,
                color: color,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    _voiceAutoStopCheck();
    if (!_loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final size = MediaQuery.of(context).size;
    return Scaffold(
      body: Listener(
        onPointerMove: (e) {
          _pointerAt = _t;
          _lookX = ((e.position.dx / size.width) - 0.5) * 2;
          _lookY = ((e.position.dy / size.height) - 0.45) * 2;
        },
        onPointerDown: (e) {
          _pointerAt = _t;
          _lookX = ((e.position.dx / size.width) - 0.5) * 2;
          _lookY = ((e.position.dy / size.height) - 0.45) * 2;
        },
        child: Stack(
          children: [
            // room scene (Part 3 painter: walls, floor, furniture, garden)
            Positioned.fill(
              child: CustomPaint(
                painter: RoomPainter(
                  room: _room,
                  wall: _wallColors,
                  floor: _floorColor,
                  lampOn: _lampOn,
                  bed: _equipped['bed'] ?? 0,
                  lamp: _equipped['lamp'] ?? 0,
                  plant: _equipped['plant'] ?? -1,
                  catX: _catX,
                  t: _t,
                ),
              ),
            ),
            if (_room == Room.playground)
              Positioned.fill(child: GameWidget(game: _sparkles)),
            _roomDecor(size),
            // cat + sidekick
            if (_game == 0) _catArea(size),
            if (_game != 0) _gameArea(size),
            // particles
            for (final p in _particles)
              Positioned(
                left: p.x * size.width - 14,
                top: p.y * size.height - 14,
                child: IgnorePointer(
                  child: Text(p.emoji,
                      style: TextStyle(
                          fontSize: p.size,
                          color: Colors.white.withValues(
                              alpha: (p.life / 1.4).clamp(0.0, 1.0)))),
                ),
              ),
            // speech bubble (rounded, gradient, tail pointer to Mimi)
            if (_speechLeft > 0 && _speech.isNotEmpty)
              Positioned(
                top: size.height * 0.155,
                left: size.width * 0.13,
                right: size.width * 0.13,
                child: IgnorePointer(child: _speechBubble()),
              ),
            _topBar(),
            if (_game == 0) _bottomBar(),
            if (_tutorial) _tutorialOverlay(size),
          ],
        ),
      ),
    );
  }

  Widget _speechBubble() {
    final listening = _recording;
    final dots = listening ? '.' * (1 + (_t * 2.4).floor() % 3) : '';
    final text = listening ? '${t('listening')}$dots' : _speech;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: listening
                  ? [Colors.red.shade50, Colors.white]
                  : [Colors.white, Colors.orange.shade50],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
                color: listening ? Colors.red.shade300 : Colors.orange.shade200,
                width: 2),
            boxShadow: const [
              BoxShadow(color: Colors.black26, blurRadius: 9, offset: Offset(0, 3))
            ],
          ),
          child: Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF4E342E))),
        ),
        // tail pointer
        Transform.translate(
          offset: const Offset(0, -7),
          child: Transform.rotate(
            angle: math.pi / 4,
            child: Container(
              width: 15,
              height: 15,
              decoration: BoxDecoration(
                color: listening ? Colors.white : Colors.orange.shade50,
                border: Border(
                  right: BorderSide(
                      color: listening
                          ? Colors.red.shade300
                          : Colors.orange.shade200,
                      width: 2),
                  bottom: BorderSide(
                      color: listening
                          ? Colors.red.shade300
                          : Colors.orange.shade200,
                      width: 2),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Pulsing mic + live level meter shown while recording.
  Widget _recordingIndicator() {
    final pulse = 1 + 0.16 * math.sin(_t * 6);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Transform.scale(
            scale: pulse,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  Colors.red.shade300,
                  Colors.red.shade700,
                ]),
                boxShadow: [
                  BoxShadow(
                      color: Colors.red.withValues(alpha: 0.45),
                      blurRadius: 12,
                      spreadRadius: 2)
                ],
              ),
              alignment: Alignment.center,
              child: const Text('🎤', style: TextStyle(fontSize: 20)),
            ),
          ),
          const SizedBox(width: 10),
          // level bars
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 9; i++)
                Container(
                  width: 7,
                  height: 8.0 + i * 3.2,
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    color: _ampLevel * 9 > i
                        ? (i < 5
                            ? Colors.green
                            : (i < 7 ? Colors.amber : Colors.red))
                        : Colors.black12,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Text(t('tapStop'),
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.red)),
        ],
      ),
    );
  }

  Widget _roomDecor(Size size) {
    // Scene furniture is drawn by RoomPainter; here only interactive
    // overlays: bedroom lamp tap area, bathroom duck, sleep bubbles.
    return Stack(
      children: [
        if (_room == Room.bedroom)
          Positioned(
            left: size.width * 0.02,
            bottom: size.height * 0.17,
            width: size.width * 0.24,
            height: size.height * 0.16,
            child: GestureDetector(
              onTap: () {
                setState(() => _lampOn = !_lampOn);
                _playSound('click');
              },
              child: const ColoredBox(color: Colors.transparent),
            ),
          ),
        if (_room == Room.bathroom)
          Positioned(
            right: 18,
            bottom: size.height * 0.30,
            child: GestureDetector(
              onTap: () {
                _playSound('squeak');
                _burst('🫧', 6);
                _say('Squeak! 🦆', 1.4);
                _pipHop = 1;
              },
              child: const Text('🦆', style: TextStyle(fontSize: 52)),
            ),
          ),
        if (_action == CatAction.sleeping)
          Positioned(
            right: size.width * 0.22,
            top: size.height * 0.30,
            child: Text('💤',
                style: TextStyle(
                    fontSize: 30 + 8 * math.sin(_t * 2),
                    color: Colors.indigo.shade200)),
          ),
        if (_action == CatAction.sleeping)
          Positioned(
            right: size.width * 0.30,
            top: size.height * 0.24,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Text(['🐟', '🌈', '🎈', '🍰'][(_t ~/ 3) % 4],
                  style: const TextStyle(fontSize: 26)),
            ),
          ),
      ],
    );
  }

  Widget _catArea(Size size) {
    final catW = size.width * 0.78;
    final catH = catW * 1.2;
    return Positioned(
      left: (size.width - catW) / 2 + _catX * size.width * 0.16,
      bottom: size.height * 0.235,
      width: catW,
      height: catH,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // sidekick Pip
          Positioned(
            right: -size.width * 0.04,
            bottom: 0,
            width: catW * 0.34,
            height: catW * 0.38,
            child: Transform.translate(
              offset: Offset(0, -_pipHop * 26 - math.max(0, math.sin(_t * 3)) * 4),
              child: CustomPaint(
                painter: SidekickPainter(SidekickPose(
                  eyeOpen: _blink > 0 ? 0.1 : 1,
                  hop: _pipHop,
                  tilt: math.sin(_t * 2.4) * 0.06,
                  mouthOpen: _action == CatAction.singing ? 0.7 : 0.25,
                  wave: _action == CatAction.waving ? 1 : 0,
                  lookX: _lookX,
                )),
              ),
            ),
          ),
          GestureDetector(
            onTapDown: (d) => _onCatTap(d.localPosition, Size(catW, catH)),
            onHorizontalDragEnd: (d) =>
                _onSwipe(d.velocity.pixelsPerSecond.dx),
            child: DragTarget<Food>(
              onAcceptWithDetails: (d) => _feed(d.data),
              builder: (ctx, cand, rej) => CustomPaint(
                size: Size(catW, catH),
                painter: CatPainter(_pose()),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBar() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          children: [
            Row(
              children: [
                // level ring
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      center: Alignment(-0.35, -0.45),
                      colors: [Colors.white, Color(0xFFFFE0B2)],
                    ),
                    boxShadow: const [
                      BoxShadow(
                          color: Colors.black26,
                          blurRadius: 6,
                          offset: Offset(0, 3))
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 54,
                        height: 54,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                              end: (_xp / _xpNeed).clamp(0.0, 1.0)),
                          duration: const Duration(milliseconds: 500),
                          builder: (ctx, v, _) => CircularProgressIndicator(
                            value: v,
                            strokeWidth: 6,
                            backgroundColor: Colors.orange.shade100,
                            color: Colors.deepOrange,
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('$_level',
                              style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                  height: 1)),
                          Text(t('level'),
                              style: const TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.deepOrange)),
                        ],
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFF8E1), Color(0xFFFFE082)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.amber.shade600, width: 2),
                    boxShadow: const [
                      BoxShadow(
                          color: Colors.black26,
                          blurRadius: 6,
                          offset: Offset(0, 3))
                    ],
                  ),
                  child: Text('🪙 $_coins',
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF5D4037))),
                ),
                const Spacer(),
                IconButton.filled(
                  onPressed: () => setState(() => _room = Room.settings),
                  icon: const Icon(Icons.settings, size: 28),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 10,
              alignment: WrapAlignment.center,
              children: [
                _needBar('🍽️', _hunger),
                _needBar('🚽', _toilet),
                _needBar('🫧', _clean),
                _needBar('⚡', _energy),
                _needBar('💖', _happy),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomBar() {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _roomPanel(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.88),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _roundBtn('🎮', t('games'), _happy,
                      () => setState(() => _room = Room.playground),
                      active: _room == Room.playground),
                  _roundBtn('🍽️', t('food'), _hunger,
                      () => setState(() => _room = Room.kitchen),
                      active: _room == Room.kitchen),
                  _roundBtn('🚽', t('toilet'), _toilet, () {
                    setState(() => _room = Room.bathroom);
                  }, active: _room == Room.bathroom),
                  _roundBtn('🌙', t('sleep'), _energy,
                      () => setState(() => _room = Room.bedroom),
                      active: _room == Room.bedroom),
                  _roundBtn('🏠', t('rooms'), 100, _roomsSheet),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _roomsSheet() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(18),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _chip('🛋️', t('living'), () {
              Navigator.pop(ctx);
              setState(() => _room = Room.living);
            }),
            _chip('🌳', t('garden'), () {
              Navigator.pop(ctx);
              setState(() => _room = Room.garden);
            }),
            _chip('👕', t('wardrobe'), () {
              Navigator.pop(ctx);
              setState(() => _room = Room.wardrobe);
            }),
            _chip('🖼️', t('decorate'), () {
              Navigator.pop(ctx);
              setState(() => _room = Room.decorate);
            }),
            _chip('🫧', t('bathroom'), () {
              Navigator.pop(ctx);
              setState(() => _room = Room.bathroom);
            }),
            _chip('📋', t('tasks'), () {
              Navigator.pop(ctx);
              _tasksDialog();
            }),
          ],
        ),
      ),
    );
  }

  void _tasksDialog() {
    final defs = [
      ('feed', t('taskFeed'), 3, 30),
      ('play', t('taskPlay'), 1, 30),
      ('pet', t('taskPet'), 5, 20),
    ];
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          title: Text('📋 ${t('tasks')}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final d in defs)
                ListTile(
                  title: Text(d.$2),
                  subtitle: Text(
                      '${math.min(_taskCount[d.$1] ?? 0, d.$3)}/${d.$3} • 🪙 ${d.$4}'),
                  trailing: FilledButton(
                    onPressed: (_taskCount[d.$1] ?? 0) >= d.$3 &&
                            !_taskClaimed.contains(d.$1)
                        ? () {
                            _taskClaimed.add(d.$1);
                            _coins += d.$4;
                            _playSound('coin');
                            _save();
                            setD(() {});
                            setState(() {});
                          }
                        : null,
                    child: Text(_taskClaimed.contains(d.$1) ? '✓' : t('claimTask')),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
          ],
        ),
      ),
    );
  }

  Widget _tutorialOverlay(Size size) {
    final texts = [t('tut1'), t('tut2'), t('tut3')];
    final tops = [size.height * 0.42, size.height * 0.60, size.height * 0.78];
    return Positioned.fill(
      child: Container(
        color: Colors.black45,
        child: Stack(
          children: [
            Positioned(
              top: tops[_tutStep],
              left: size.width * 0.55,
              child: Transform.translate(
                offset: Offset(math.sin(_t * 4) * 10, math.cos(_t * 4) * 8),
                child: const Text('👆', style: TextStyle(fontSize: 56)),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: size.height * 0.16,
              child: Card(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24)),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(texts[_tutStep],
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () async {
                          if (_tutStep < 2) {
                            setState(() => _tutStep++);
                          } else {
                            final prefs =
                                await SharedPreferences.getInstance();
                            await prefs.setBool('tutorialDone', true);
                            if (mounted) setState(() => _tutorial = false);
                          }
                        },
                        child: Text(_tutStep < 2 ? t('next') : t('done')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _panel(Widget child) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 215),
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
      ),
      child: SingleChildScrollView(child: child),
    );
  }

  Widget _roomPanel() {
    switch (_room) {
      case Room.living:
        return _panel(Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(t('tapCat'),
                style: const TextStyle(fontWeight: FontWeight.bold)),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                _chip(_recording ? '⏹️' : '🎤',
                    _recording ? t('listening') : t('talk'), _talkTap,
                    selected: _recording),
                _chip('🎵', t('sing'), () => _chooseSong()),
                _chip('💃', t('dance'), () => _chooseDance()),
                _chip(_micOn ? '🔊' : '🔇', t('mic'), () {
                  setState(() => _micOn = !_micOn);
                  _save();
                }, selected: _micOn),
              ],
            ),
            if (_recording) _recordingIndicator(),
          ],
        ));
      case Room.kitchen:
        return _panel(Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('🧊 ${t('fridge')} • ${t('dragFood')}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final f in foods)
                  Draggable<Food>(
                    data: f,
                    feedback: Text(f.emoji, style: const TextStyle(fontSize: 52)),
                    childWhenDragging: Opacity(
                        opacity: 0.35,
                        child: _foodTile(f)),
                    child: GestureDetector(
                        onTap: () => _feed(f), child: _foodTile(f)),
                  ),
              ],
            ),
            const Divider(),
            Text('🥤 ${t('blender')} • ${t('pickFruits')}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            Wrap(
              spacing: 6,
              children: [
                for (final f in foods.where((f) =>
                    ['apple', 'banana', 'orange', 'lemon', 'grapes', 'strawberry', 'watermelon', 'pineapple']
                        .contains(f.id)))
                  _chip(f.emoji, _lang == 'bn' ? f.bn : f.en, () {
                    setState(() {
                      if (_blendPick.contains(f)) {
                        _blendPick.remove(f);
                      } else if (_blendPick.length < 3) {
                        _blendPick.add(f);
                      }
                    });
                  }, selected: _blendPick.contains(f)),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_drinkColor != null)
                  Container(
                    width: 44,
                    height: 56,
                    decoration: BoxDecoration(
                      color: _drinkColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.black26),
                    ),
                    alignment: Alignment.center,
                    child: const Text('🥤', style: TextStyle(fontSize: 26)),
                  ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: _blendPick.length >= 2 && !_blending ? _blend : null,
                  child: Text(_blending ? '🌀...' : t('blend')),
                ),
                const SizedBox(width: 10),
                FilledButton.tonal(
                  onPressed: _drinkColor != null ? _drink : null,
                  child: Text(t('drink')),
                ),
              ],
            ),
          ],
        ));
      case Room.bathroom:
        return _panel(Wrap(
          alignment: WrapAlignment.center,
          children: [
            _chip('🧼', t('soap'), () {
              setState(() => _foam = math.min(1, _foam + 0.45));
              _burst('🫧', 10);
              _playSound('splash');
              _say('🫧🫧🫧', 1.6);
            }),
            _chip('🧽', t('sponge'), () {
              setState(() => _foam = math.min(1, _foam + 0.3));
              _burst('🫧', 8);
              _playSound('splash');
              _happy = math.min(100, _happy + 2);
            }),
            _chip('🚿', t('shower'), () {
              _foam = 0;
              _clean = math.min(100, _clean + 40);
              _setAction(CatAction.showering, 2.4);
              _burst('💧', 14);
              _playSound('splash');
              _addXp(4);
              _save();
              setState(() {});
            }),
            _chip('🏖️', t('towel'), () {
              _foam = 0;
              _clean = math.min(100, _clean + 8);
              _burst('✨', 8);
              _playSound('chime');
              _save();
              setState(() {});
            }),
            _chip('🪥', t('brush'), () {
              _setAction(CatAction.brushing, 2.6);
              _clean = math.min(100, _clean + 10);
              _burst('✨', 8);
              _playSound('brush');
              _addXp(3);
              _save();
              setState(() {});
            }),
            _chip('🚽', t('toilet'), () {
              _setAction(CatAction.toilet, 2.2);
              _toilet = 100;
              _playSound('flush');
              _burst('💧', 6);
              _addXp(3);
              _save();
              setState(() {});
            }),
          ],
        ));
      case Room.bedroom:
        return _panel(Wrap(
          alignment: WrapAlignment.center,
          children: [
            _chip('💡', t('lamp'), () {
              setState(() => _lampOn = !_lampOn);
            }, selected: _lampOn),
            if (_action != CatAction.sleeping)
              _chip('😴', t('sleep'), () {
                _lampOn = false;
                _setAction(CatAction.yawning, 1.6);
                _playSound('yawn');
                Future<void>.delayed(const Duration(milliseconds: 1600), () {
                  if (!mounted) return;
                  _setAction(CatAction.sleeping, 9999);
                  _playSound('snore');
                  setState(() {});
                });
                setState(() {});
              }),
            if (_action == CatAction.sleeping)
              _chip('☀️', t('wake'), () {
                _lampOn = true;
                _setAction(CatAction.yawning, 1.6);
                _playSound('yawn');
                _say('Good morning! ☀️', 2);
                _addXp(3);
                _save();
                setState(() {});
              }),
          ],
        ));
      case Room.garden:
        return _panel(Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('🥁 ${t('drums')}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var pad = 0; pad < 4; pad++)
                  Padding(
                    padding: const EdgeInsets.all(5),
                    child: GestureDetector(
                      onTap: () async {
                        if (!_sound) return;
                        final file = await Synth.drum(_tmpDir, pad);
                        await _player.setPitch(1.0);
                        await _player.setFilePath(file.path);
                        await _player.play();
                        _pipHop = 1;
                        _burst('🎵', 3);
                        setState(() {});
                      },
                      child: Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: [Colors.red, Colors.orange, Colors.teal, Colors.purple][pad],
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: const [
                            BoxShadow(color: Colors.black26, blurRadius: 5)
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(['🥁', '🪘', '🔔', '🎵'][pad],
                            style: const TextStyle(fontSize: 28)),
                      ),
                    ),
                  ),
              ],
            ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                _chip('🎵', t('sing'), () => _chooseSong()),
                _chip('💃', t('dance'), () => _chooseDance()),
              ],
            ),
          ],
        ));
      case Room.wardrobe:
        return _shopPanel(['shirt', 'hat', 'glasses', 'bow', 'scarf']);
      case Room.decorate:
        return _shopPanel(['wall', 'floor', 'bed', 'lamp', 'plant']);
      case Room.playground:
        return _panel(Wrap(
          alignment: WrapAlignment.center,
          children: [
            _chip('🐟', '${t('catchFish')} (${t('best')} ${_high[1] ?? 0})',
                () => _startGame(1)),
            _chip('🎈', '${t('popBalloon')} (${t('best')} ${_high[2] ?? 0})',
                () => _startGame(2)),
            _chip('🏀', '${t('ballBounce')} (${t('best')} ${_high[3] ?? 0})',
                () => _startGame(3)),
            _chip('🃏', '${t('memory')} (${t('best')} ${_high[4] ?? 0})',
                () => _startGame(4)),
            _chip('🐱', '${t('jumpGame')} (${t('best')} ${_high[5] ?? 0})',
                () => _startGame(5)),
          ],
        ));
      case Room.settings:
        return _settingsPanel();
    }
  }

  Widget _foodTile(Food f) {
    final tasteColor = switch (f.taste) {
      'sour' => Colors.lime.shade600,
      'spicy' => Colors.red.shade400,
      'sweet' => Colors.pink.shade300,
      _ => Colors.orange.shade400,
    };
    return Container(
      width: 60,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.white, Color.lerp(tasteColor, Colors.white, 0.78)!],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tasteColor.withValues(alpha: 0.55), width: 1.6),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(f.emoji, style: const TextStyle(fontSize: 27)),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFFFFF8E1), Color(0xFFFFE082)]),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.amber.shade600),
            ),
            child: Text(f.price == 0 ? 'FREE' : '🪙${f.price}',
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF5D4037))),
          ),
        ],
      ),
    );
  }

  Widget _shopPanel(List<String> slots) {
    final tab = _shopTab.clamp(0, slots.length - 1);
    final items =
        shopItems.where((i) => i.slot == slots[tab]).toList();
    const slotEmoji = {
      'shirt': '👕', 'hat': '🧢', 'glasses': '🕶️', 'bow': '🎀',
      'scarf': '🧣', 'wall': '🖼️', 'floor': '🟫', 'bed': '🛏️',
      'lamp': '💡', 'plant': '🪴',
    };
    return _panel(Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // category tabs
        Wrap(
          spacing: 6,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < slots.length; i++)
              ChoiceChip(
                label: Text(slotEmoji[slots[i]] ?? '⭐',
                    style: const TextStyle(fontSize: 17)),
                selected: i == tab,
                selectedColor: Colors.orange.shade200,
                backgroundColor: Colors.orange.shade50,
                side: BorderSide(color: Colors.orange.shade200),
                onSelected: (_) {
                  _playSound('click');
                  setState(() => _shopTab = i);
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          alignment: WrapAlignment.center,
          children: [
            for (final item in items) _shopCard(item),
          ],
        ),
      ],
    ));
  }

  Widget _shopCard(ShopItem item) {
    final owned = _owned.contains(item.id);
    final equipped = owned && _equipped[item.slot] == item.variant;
    final locked = !owned && _level < item.level;
    return _Pressable(
      onTap: () => _buyOrEquip(item),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 86,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: equipped
                    ? [Colors.green.shade50, Colors.green.shade200]
                    : [Colors.white, Colors.orange.shade100],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                  color: equipped ? Colors.green : Colors.orange.shade300,
                  width: equipped ? 2.6 : 1.6),
              boxShadow: const [
                BoxShadow(
                    color: Colors.black12, blurRadius: 5, offset: Offset(0, 2))
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Opacity(
                  opacity: locked ? 0.45 : 1,
                  child: Text(item.emoji, style: const TextStyle(fontSize: 32)),
                ),
                Text(_lang == 'bn' ? item.bn : item.en,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11),
                    maxLines: 2),
                const SizedBox(height: 3),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: equipped
                          ? [Colors.green.shade400, Colors.green.shade600]
                          : (locked
                              ? [Colors.grey.shade400, Colors.grey.shade600]
                              : const [Color(0xFFFFF8E1), Color(0xFFFFE082)]),
                    ),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                        color: equipped || locked
                            ? Colors.white54
                            : Colors.amber.shade600),
                  ),
                  child: Text(
                    equipped
                        ? '✓ ${t('equipped')}'
                        : (owned
                            ? t('equip')
                            : (locked
                                ? '🔒 Lv${item.level}'
                                : '🪙 ${item.price}')),
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: equipped || locked
                            ? Colors.white
                            : const Color(0xFF5D4037)),
                  ),
                ),
              ],
            ),
          ),
          if (equipped)
            Positioned(
              top: -7,
              right: -7,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    Colors.green.shade300,
                    Colors.green.shade700,
                  ]),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 4)
                  ],
                ),
                alignment: Alignment.center,
                child: const Text('✓',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold)),
              ),
            ),
          if (locked)
            Positioned(
              top: -7,
              right: -7,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.grey.shade700,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white, width: 1.6),
                ),
                child: Text('Lv${item.level}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _settingsPanel() {
    return _panel(Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SwitchListTile(
          title: Text('🔊 ${t('sound')}'),
          value: _sound,
          onChanged: (v) {
            setState(() => _sound = v);
            _save();
          },
        ),
        SwitchListTile(
          title: Text('🎵 ${t('music')}'),
          value: _music,
          onChanged: (v) {
            setState(() => _music = v);
            if (v) {
              _startMusic();
            } else {
              _musicPlayer.pause();
            }
            _save();
          },
        ),
        SwitchListTile(
          title: Text('🎤 ${t('mic')}'),
          value: _micOn,
          onChanged: (v) {
            setState(() => _micOn = v);
            _save();
          },
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('🌐 ${t('language')}: ',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            _chip('🇬🇧', 'English', () {
              setState(() => _lang = 'en');
              _save();
            }, selected: _lang == 'en'),
            _chip('🇧🇩', 'বাংলা', () {
              setState(() => _lang = 'bn');
              _save();
            }, selected: _lang == 'bn'),
          ],
        ),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            _chip('🔄', t('checkUpdate'), () => _checkUpdate()),
            _chip('🗑️', t('reset'), () => _resetDialog()),
          ],
        ),
        Text('${t('title')} • ${t('version')} $appVersion'),
      ],
    ));
  }

  void _resetDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text(t('reset')),
        content: Text(t('resetSure')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'))),
          FilledButton(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              if (!mounted) return;
              setState(() {
                _coins = 100;
                _xp = 0;
                _level = 1;
                _hunger = _clean = _happy = 80;
                _energy = _toilet = 85;
                _owned
                  ..clear()
                  ..add('shirt0');
                _equipped
                  ..clear()
                  ..['shirt'] = 0;
                _taskCount.updateAll((k, v) => 0);
                _taskClaimed.clear();
                _high.clear();
              });
              _save();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(t('yes')),
          ),
        ],
      ),
    );
  }

  void _chooseSong() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('🎵 ${t('chooseSong')}',
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            for (var i = 0; i < 5; i++)
              ListTile(
                leading: const Text('🎶', style: TextStyle(fontSize: 26)),
                title: Text(_lang == 'bn' ? songNamesBn[i] : songNamesEn[i]),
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
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('💃 ${t('chooseDance')}',
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            for (var i = 0; i < 6; i++)
              ListTile(
                leading: const Text('🪩', style: TextStyle(fontSize: 26)),
                title: Text(_lang == 'bn' ? danceNamesBn[i] : danceNamesEn[i]),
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

  // ---------------------------------------------------------- game area
  Widget _gameArea(Size size) {
    final top = size.height * 0.17;
    final height = size.height * 0.66;
    return Positioned(
      left: 0,
      right: 0,
      top: top,
      height: height,
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${t('score')}: $_score'
                '${_game == 3 ? '  ❤️$_lives' : ''}'
                '${_gameLeft > 0 ? '  ⏰${_gameLeft.ceil()}' : ''}',
                style:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 14,
            child: Row(
              children: [
                IconButton.filled(
                  onPressed: () => setState(() => _gamePaused = !_gamePaused),
                  icon: Icon(_gamePaused ? Icons.play_arrow : Icons.pause),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  onPressed: () => setState(() => _game = 0),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          if (_gamePaused)
            const Center(
                child: Text('⏸️', style: TextStyle(fontSize: 72))),
          if (_game == 1 || _game == 2)
            for (final e in _ents)
              Positioned(
                left: e.x * size.width - 34,
                top: 50 + e.y * (height - 110),
                child: GestureDetector(
                  onTap: () => _tapEnt(e),
                  child: SizedBox(
                    width: 68,
                    height: 76,
                    child: CustomPaint(
                      painter: _game == 1
                          ? FishPainter(e.kind, _t)
                          : BalloonPainter(e.kind, _t),
                    ),
                  ),
                ),
              ),
          if (_game == 3) ...[
            // ground shadow shrinks as the ball rises
            Positioned(
              left: _ballX * size.width - 30,
              top: height - 34,
              child: Container(
                width: 60,
                height: 13,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(
                      alpha: (0.30 - _ballY * 0.18).clamp(0.05, 0.3)),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            Positioned(
              left: _ballX * size.width - 38,
              top: 50 + _ballY * (height - 140),
              child: GestureDetector(
                onTap: () {
                  _ballVy = -0.85;
                  _ballVx = (_rand.nextDouble() - 0.5) * 0.7;
                  _score++;
                  _playSound('boing');
                  setState(() {});
                },
                child: SizedBox(
                  width: 76,
                  height: 76,
                  child: CustomPaint(painter: BallPainter(_t)),
                ),
              ),
            ),
          ],
          if (_game == 4)
            Positioned.fill(
              top: 56,
              child: GridView.count(
                crossAxisCount: 3,
                padding: const EdgeInsets.all(22),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                children: [
                  for (var i = 0; i < _cards.length; i++)
                    GestureDetector(
                      onTap: () => _tapCard(i),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: _matched.contains(i)
                                ? [Colors.green.shade100, Colors.green.shade300]
                                : (_flipped.contains(i)
                                    ? [Colors.white, Colors.orange.shade50]
                                    : [
                                        Colors.deepOrange.shade300,
                                        Colors.deepOrange.shade600
                                      ]),
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: const [
                            BoxShadow(
                                color: Colors.black26,
                                blurRadius: 6,
                                offset: Offset(0, 3))
                          ],
                        ),
                        child: CustomPaint(
                          painter: (_flipped.contains(i) ||
                                  _matched.contains(i))
                              ? CardFacePainter(_cards[i])
                              : const CardBackPainter(),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (_game == 5)
            Positioned.fill(
              top: 50,
              child: GestureDetector(
                onTap: () {
                  if (_jumpY == 0) {
                    _jumpVy = 1.35;
                    _playSound('jump');
                  }
                },
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                          painter: JumpScenePainter(_t, _jumpSpeed)),
                    ),
                    Positioned(
                      left: size.width * 0.14,
                      bottom: 30 + _jumpY * height * 0.45,
                      child: SizedBox(
                        width: 92,
                        height: 110,
                        child: CustomPaint(painter: CatPainter(_pose())),
                      ),
                    ),
                    Positioned(
                      left: _obstacleX * size.width,
                      bottom: 28,
                      child: SizedBox(
                        width: 52,
                        height: 72,
                        child: CustomPaint(painter: CactusPainter()),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}



// ============================================================
// Part 5 — pressable wrapper + mini-game sprite painters.
// All sprites are original vector art drawn in code.
// ============================================================

/// Scale-down press animation wrapper for glossy buttons/cards.
class _Pressable extends StatefulWidget {
  const _Pressable({required this.child, required this.onTap});
  final Widget child;
  final VoidCallback onTap;
  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.88 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

const List<List<Color>> _spritePalettes = [
  [Color(0xFFFF8A65), Color(0xFFD84315)],
  [Color(0xFF4FC3F7), Color(0xFF0277BD)],
  [Color(0xFFFFD54F), Color(0xFFF9A825)],
  [Color(0xFFBA68C8), Color(0xFF6A1B9A)],
  [Color(0xFF81C784), Color(0xFF2E7D32)],
];

/// A glossy fish with tail, fins, stripes and a wiggle.
class FishPainter extends CustomPainter {
  FishPainter(this.kind, this.t);
  final int kind;
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final pal = _spritePalettes[kind % _spritePalettes.length];
    final w = size.width, h = size.height;
    final wig = math.sin(t * 9 + kind * 2) * 0.09;
    canvas.save();
    canvas.translate(w / 2, h / 2);
    canvas.rotate(wig);
    // tail
    final tail = Path()
      ..moveTo(-w * 0.18, 0)
      ..quadraticBezierTo(-w * 0.52, -h * 0.34, -w * 0.46, -h * 0.05)
      ..quadraticBezierTo(-w * 0.40, 0, -w * 0.46, h * 0.05)
      ..quadraticBezierTo(-w * 0.52, h * 0.34, -w * 0.18, 0)
      ..close();
    canvas.drawPath(tail, Paint()..color = pal[1].withValues(alpha: 0.9));
    // body
    final body = Rect.fromCenter(
        center: Offset(w * 0.06, 0), width: w * 0.78, height: h * 0.62);
    canvas.drawOval(
        body,
        Paint()
          ..shader = LinearGradient(
            colors: [pal[0], pal[1]],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(body));
    // belly shine
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(w * 0.10, h * 0.13),
            width: w * 0.55,
            height: h * 0.30),
        Paint()..color = Colors.white.withValues(alpha: 0.35));
    // stripes
    final stripe = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final x = -w * 0.08 + i * w * 0.14;
      canvas.drawArc(
          Rect.fromCenter(
              center: Offset(x, 0), width: w * 0.22, height: h * 0.56),
          -1.1,
          2.2,
          false,
          stripe);
    }
    // dorsal + side fin
    final fin = Path()
      ..moveTo(-w * 0.05, -h * 0.26)
      ..quadraticBezierTo(w * 0.08, -h * 0.52, w * 0.22, -h * 0.24)
      ..close();
    canvas.drawPath(fin, Paint()..color = pal[1].withValues(alpha: 0.85));
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(w * 0.08, h * 0.10),
            width: w * 0.26,
            height: h * 0.16),
        Paint()..color = pal[1].withValues(alpha: 0.75));
    // eye + smile + gloss
    canvas.drawCircle(Offset(w * 0.30, -h * 0.08), 5.2,
        Paint()..color = Colors.white);
    canvas.drawCircle(Offset(w * 0.31, -h * 0.08), 2.9,
        Paint()..color = const Color(0xFF263238));
    canvas.drawCircle(Offset(w * 0.33, -h * 0.12), 1.2,
        Paint()..color = Colors.white);
    canvas.drawArc(
        Rect.fromCenter(
            center: Offset(w * 0.36, h * 0.06),
            width: w * 0.18,
            height: h * 0.18),
        0.4,
        1.7,
        false,
        Paint()
          ..color = pal[1]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(w * 0.12, -h * 0.17),
            width: w * 0.34,
            height: h * 0.13),
        Paint()..color = Colors.white.withValues(alpha: 0.45));
    canvas.restore();
  }

  @override
  bool shouldRepaint(FishPainter old) => old.t != t || old.kind != kind;
}

/// A glossy balloon with knot and wavy string.
class BalloonPainter extends CustomPainter {
  BalloonPainter(this.kind, this.t);
  final int kind;
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final pal = _spritePalettes[kind % _spritePalettes.length];
    final w = size.width, h = size.height;
    final sway = math.sin(t * 2.6 + kind * 1.7) * 0.07;
    canvas.save();
    canvas.translate(w / 2, h * 0.36);
    canvas.rotate(sway);
    // string
    final string = Path()..moveTo(0, h * 0.34);
    for (var i = 1; i <= 4; i++) {
      string.quadraticBezierTo(
        (i.isOdd ? 7 : -7).toDouble(),
        h * 0.34 + i * h * 0.13,
        0,
        h * 0.34 + (i + 0.5) * h * 0.13,
      );
    }
    canvas.drawPath(
        string,
        Paint()
          ..color = Colors.black45
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8);
    // body
    final body = Rect.fromCenter(
        center: Offset.zero, width: w * 0.82, height: h * 0.66);
    canvas.drawOval(
        body,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.45),
            radius: 1.1,
            colors: [Color.lerp(pal[0], Colors.white, 0.55)!, pal[0], pal[1]],
            stops: const [0.0, 0.45, 1.0],
          ).createShader(body));
    // knot
    final knot = Path()
      ..moveTo(-6, h * 0.32)
      ..lineTo(6, h * 0.32)
      ..lineTo(0, h * 0.42)
      ..close();
    canvas.drawPath(knot, Paint()..color = pal[1]);
    // gloss highlight
    canvas.save();
    canvas.translate(-w * 0.17, -h * 0.16);
    canvas.rotate(-0.5);
    canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: w * 0.24, height: h * 0.34),
        Paint()..color = Colors.white.withValues(alpha: 0.55));
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(BalloonPainter old) => old.t != t || old.kind != kind;
}

/// A striped glossy ball (spins slowly with time).
class BallPainter extends CustomPainter {
  BallPainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2 - 3;
    final c = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.save();
    canvas.clipPath(Path()..addOval(rect));
    canvas.drawRect(rect, Paint()..color = const Color(0xFFFF7043));
    // curved stripes
    final spin = (t * 0.7) % 1.0;
    for (var i = -1; i < 4; i++) {
      final x = c.dx - r + (i + spin) * r * 0.72;
      canvas.drawOval(
          Rect.fromCenter(center: Offset(x, c.dy), width: r * 0.42, height: r * 2.3),
          Paint()
            ..color = i.isEven
                ? Colors.white.withValues(alpha: 0.9)
                : const Color(0xFFFFCA28));
    }
    // shading + gloss
    canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.45, -0.5),
            radius: 1.25,
            colors: [
              Colors.white.withValues(alpha: 0.35),
              Colors.transparent,
              Colors.black.withValues(alpha: 0.28),
            ],
            stops: const [0.0, 0.5, 1.0],
          ).createShader(rect));
    canvas.restore();
    canvas.drawOval(
        rect,
        Paint()
          ..color = Colors.black26
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(BallPainter old) => old.t != t;
}

/// Memory-card back: paw print on a patterned field.
class CardBackPainter extends CustomPainter {
  const CardBackPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // dotted pattern
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.22);
    for (var y = 0; y < 5; y++) {
      for (var x = 0; x < 4; x++) {
        canvas.drawCircle(
            Offset(w * (0.16 + x * 0.23), h * (0.13 + y * 0.19)), 3.4, dot);
      }
    }
    _paw(canvas, Offset(w / 2, h / 2), w * 0.30, Colors.white);
  }

  @override
  bool shouldRepaint(CardBackPainter old) => false;
}

void _paw(Canvas canvas, Offset c, double r, Color color) {
  final paint = Paint()..color = color.withValues(alpha: 0.92);
  canvas.drawOval(
      Rect.fromCenter(
          center: Offset(c.dx, c.dy + r * 0.32),
          width: r * 1.25,
          height: r * 0.95),
      paint);
  const toes = [
    Offset(-0.62, -0.28),
    Offset(-0.22, -0.52),
    Offset(0.22, -0.52),
    Offset(0.62, -0.28),
  ];
  for (final toe in toes) {
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(c.dx + toe.dx * r, c.dy + toe.dy * r),
            width: r * 0.42,
            height: r * 0.56),
        paint);
  }
}

/// Memory-card faces drawn as little vector icons (no emoji art).
class CardFacePainter extends CustomPainter {
  CardFacePainter(this.kind);
  final int kind;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final c = Offset(w / 2, h / 2);
    final r = math.min(w, h) * 0.30;
    switch (kind % 6) {
      case 0: // fish
        FishPainter(1, 0).paint(
            canvas, Size(w * 0.92, h * 0.92));
        break;
      case 1: // balloon
        BalloonPainter(0, 0).paint(
            canvas, Size(w * 0.92, h * 0.92));
        break;
      case 2: // star
        final star = Path();
        for (var i = 0; i < 10; i++) {
          final ang = -math.pi / 2 + i * math.pi / 5;
          final rad = i.isEven ? r * 1.25 : r * 0.55;
          final p = Offset(c.dx + math.cos(ang) * rad, c.dy + math.sin(ang) * rad);
          if (i == 0) {
            star.moveTo(p.dx, p.dy);
          } else {
            star.lineTo(p.dx, p.dy);
          }
        }
        star.close();
        canvas.drawPath(
            star,
            Paint()
              ..shader = LinearGradient(
                colors: [Colors.amber.shade300, Colors.orange.shade600],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ).createShader(Rect.fromCircle(center: c, radius: r * 1.3)));
        canvas.drawPath(
            star,
            Paint()
              ..color = Colors.orange.shade800
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.4
              ..strokeJoin = StrokeJoin.round);
        break;
      case 3: // cake slice
        final cake = Path()
          ..moveTo(c.dx - r, c.dy + r * 0.75)
          ..lineTo(c.dx + r, c.dy + r * 0.75)
          ..lineTo(c.dx + r, c.dy - r * 0.25)
          ..lineTo(c.dx - r, c.dy - r * 0.75)
          ..close();
        canvas.drawPath(cake, Paint()..color = const Color(0xFFFFCC80));
        final icing = Path()
          ..moveTo(c.dx - r, c.dy - r * 0.75)
          ..lineTo(c.dx + r, c.dy - r * 0.25)
          ..lineTo(c.dx + r, c.dy + r * 0.02)
          ..quadraticBezierTo(c.dx + r * 0.4, c.dy - r * 0.35, c.dx,
              c.dy - r * 0.05)
          ..quadraticBezierTo(
              c.dx - r * 0.5, c.dy - r * 0.55, c.dx - r, c.dy - r * 0.42)
          ..close();
        canvas.drawPath(icing, Paint()..color = Colors.pink.shade300);
        canvas.drawCircle(Offset(c.dx + r * 0.25, c.dy - r * 0.62), r * 0.24,
            Paint()..color = Colors.red.shade500);
        canvas.drawCircle(Offset(c.dx + r * 0.17, c.dy - r * 0.70), r * 0.08,
            Paint()..color = Colors.white.withValues(alpha: 0.8));
        break;
      case 4: // rainbow
        const cols = [
          Color(0xFFEF5350),
          Color(0xFFFFA726),
          Color(0xFFFFEE58),
          Color(0xFF66BB6A),
          Color(0xFF42A5F5),
        ];
        for (var i = 0; i < cols.length; i++) {
          canvas.drawArc(
              Rect.fromCircle(center: Offset(c.dx, c.dy + r * 0.55),
                  radius: r * (1.25 - i * 0.19)),
              math.pi,
              math.pi,
              false,
              Paint()
                ..color = cols[i]
                ..style = PaintingStyle.stroke
                ..strokeWidth = r * 0.19);
        }
        final cloud = Paint()..color = Colors.white;
        canvas.drawCircle(Offset(c.dx - r * 1.05, c.dy + r * 0.55), r * 0.34, cloud);
        canvas.drawCircle(Offset(c.dx + r * 1.05, c.dy + r * 0.55), r * 0.34, cloud);
        break;
      default: // paw
        _paw(canvas, c, r * 1.05, Colors.deepOrange.shade400);
        break;
    }
  }

  @override
  bool shouldRepaint(CardFacePainter old) => old.kind != kind;
}

/// A friendly cactus obstacle with flower.
class CactusPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final green = Paint()
      ..shader = LinearGradient(
        colors: [Colors.green.shade400, Colors.green.shade800],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ).createShader(Offset.zero & size);
    RRect rr(double x, double y, double ww, double hh) => RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, ww, hh), Radius.circular(ww / 2));
    canvas.drawRRect(rr(w * 0.36, h * 0.06, w * 0.28, h * 0.94), green);
    canvas.drawRRect(rr(w * 0.06, h * 0.34, w * 0.20, h * 0.34), green);
    canvas.drawRRect(rr(w * 0.06, h * 0.56, w * 0.38, h * 0.16), green);
    canvas.drawRRect(rr(w * 0.74, h * 0.24, w * 0.20, h * 0.36), green);
    canvas.drawRRect(rr(w * 0.56, h * 0.48, w * 0.38, h * 0.16), green);
    // ribs + spines
    final rib = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(w * 0.46, h * 0.14), Offset(w * 0.46, h * 0.94), rib);
    canvas.drawLine(Offset(w * 0.56, h * 0.14), Offset(w * 0.56, h * 0.94), rib);
    // flower
    for (var i = 0; i < 5; i++) {
      final ang = i * math.pi * 2 / 5;
      canvas.drawCircle(
          Offset(w * 0.5 + math.cos(ang) * 6, h * 0.05 + math.sin(ang) * 6),
          5.5,
          Paint()..color = Colors.pink.shade300);
    }
    canvas.drawCircle(Offset(w * 0.5, h * 0.05), 4,
        Paint()..color = Colors.amber.shade400);
  }

  @override
  bool shouldRepaint(CactusPainter old) => false;
}

/// Endless-jump parallax backdrop: sun, clouds, two hill layers,
/// scrolling ground with tufts. Scroll speed follows game speed.
class JumpScenePainter extends CustomPainter {
  JumpScenePainter(this.t, this.speed);
  final double t;
  final double speed;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final groundY = h - 30;
    // sun with glow
    canvas.drawCircle(Offset(w * 0.84, h * 0.16), 42,
        Paint()..color = Colors.amber.withValues(alpha: 0.30));
    canvas.drawCircle(Offset(w * 0.84, h * 0.16), 27,
        Paint()..color = Colors.amber.shade400);
    // clouds (slow parallax)
    final cloudPaint = Paint()..color = Colors.white.withValues(alpha: 0.9);
    for (var i = 0; i < 4; i++) {
      final cx = ((i * 0.34 - (t * speed * 0.045) % 1.36) % 1.36 - 0.18) * w;
      final cy = h * (0.10 + (i % 2) * 0.10);
      canvas.drawCircle(Offset(cx, cy), 17, cloudPaint);
      canvas.drawCircle(Offset(cx + 19, cy + 3), 13, cloudPaint);
      canvas.drawCircle(Offset(cx - 19, cy + 4), 12, cloudPaint);
    }
    // far hills
    void hills(double par, double base, double amp, Color color) {
      final path = Path()..moveTo(0, groundY);
      for (var x = 0.0; x <= w; x += 14) {
        final y = groundY -
            base -
            amp * (0.5 + 0.5 * math.sin((x / w) * 6.2 + t * speed * par));
        path.lineTo(x, y);
      }
      path
        ..lineTo(w, groundY)
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }

    hills(0.55, h * 0.16, h * 0.10, Colors.green.shade200);
    hills(1.15, h * 0.05, h * 0.07, Colors.green.shade300);
    // ground
    canvas.drawRect(
        Rect.fromLTWH(0, groundY, w, h - groundY),
        Paint()
          ..shader = LinearGradient(
            colors: [Colors.brown.shade300, Colors.brown.shade500],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(Rect.fromLTWH(0, groundY, w, h - groundY)));
    canvas.drawRect(Rect.fromLTWH(0, groundY, w, 5),
        Paint()..color = Colors.green.shade500);
    // scrolling stones + grass tufts (fast parallax)
    final off = (t * speed * 260) % 72;
    for (var x = -off; x < w; x += 72) {
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(x + 18, groundY + 15), width: 17, height: 7),
          Paint()..color = Colors.brown.shade200.withValues(alpha: 0.8));
      final tuft = Paint()
        ..color = Colors.green.shade600
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      for (var b = -1; b <= 1; b++) {
        canvas.drawLine(Offset(x + 48, groundY + 4),
            Offset(x + 48 + b * 5, groundY - 8), tuft);
      }
    }
  }

  @override
  bool shouldRepaint(JumpScenePainter old) => old.t != t || old.speed != speed;
}

// ============================================================
// Part 3 — room scene painter: proper illustrated rooms with
// wall texture, wainscot, perspective plank floor, window light,
// furniture silhouettes and decoration-variant support.
// ============================================================
class RoomPainter extends CustomPainter {
  RoomPainter({
    required this.room,
    required this.wall,
    required this.floor,
    required this.lampOn,
    required this.bed,
    required this.lamp,
    required this.plant,
    required this.catX,
    required this.t,
  });

  final Room room;
  final List<Color> wall;
  final Color floor;
  final bool lampOn;
  final int bed;
  final int lamp;
  final int plant; // -1 none
  final double catX; // -1..1 walk offset, for the contact shadow
  final double t;

  Paint _p(Color c, [double a = 1]) =>
      Paint()..color = c.withValues(alpha: a);
  Paint _stroke(Color c, double w, [double a = 1]) => Paint()
    ..color = c.withValues(alpha: a)
    ..style = PaintingStyle.stroke
    ..strokeWidth = w;

  Color _shade(Color c, double f) {
    // f<1 darker, f>1 lighter (toward white)
    if (f <= 1) {
      return Color.fromARGB(255, (c.r * 255 * f).round(),
          (c.g * 255 * f).round(), (c.b * 255 * f).round());
    }
    final k = (f - 1).clamp(0.0, 1.0);
    return Color.fromARGB(
        255,
        (c.r * 255 + (255 - c.r * 255) * k).round(),
        (c.g * 255 + (255 - c.g * 255) * k).round(),
        (c.b * 255 + (255 - c.b * 255) * k).round());
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    if (room == Room.garden || room == Room.playground) {
      _outdoor(canvas, w, h);
    } else {
      _indoor(canvas, w, h);
    }
  }

  // ---------------------------------------------------------- indoor
  void _indoor(Canvas canvas, double w, double h) {
    final horizon = h * 0.80;
    // Wall gradient + subtle vertical stripe texture.
    final wallRect = Rect.fromLTWH(0, 0, w, horizon);
    canvas.drawRect(
        wallRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: wall,
          ).createShader(wallRect));
    final stripe = _p(Colors.white, 0.05);
    for (var x = 0.0; x < w; x += 34) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 15, horizon), stripe);
    }
    // Wainscot (lower wall panel) + chair rail.
    final wainsTop = h * 0.60;
    canvas.drawRect(Rect.fromLTWH(0, wainsTop, w, horizon - wainsTop),
        _p(_shade(wall[0], 0.88), 0.55));
    for (var x = 18.0; x < w - 40; x += 86) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x, wainsTop + 14, 62, horizon - wainsTop - 30),
              const Radius.circular(6)),
          _stroke(_shade(wall[0], 0.72), 2, 0.5));
    }
    canvas.drawRect(Rect.fromLTWH(0, wainsTop - 4, w, 7),
        _p(_shade(wall[0], 1.25), 0.9));
    // Skirting board.
    canvas.drawRect(
        Rect.fromLTWH(0, horizon - 12, w, 12), _p(const Color(0xFFF5EFE6)));
    canvas.drawRect(
        Rect.fromLTWH(0, horizon - 12, w, 2), _p(Colors.black, 0.12));

    _floor(canvas, w, h, horizon);
    _rug(canvas, w, h);

    switch (room) {
      case Room.living:
        _window(canvas, w * 0.60, h * 0.13, w * 0.34, h * 0.34, true);
        _picture(canvas, w * 0.06, h * 0.15, w * 0.20, h * 0.15, 0);
        _picture(canvas, w * 0.30, h * 0.19, w * 0.15, h * 0.11, 1);
        _sofa(canvas, w, h);
        _hangingLamp(canvas, w * 0.5, h);
      case Room.kitchen:
        _kitchen(canvas, w, h);
      case Room.bathroom:
        _bathroom(canvas, w, h, horizon);
      case Room.bedroom:
        _window(canvas, w * 0.06, h * 0.12, w * 0.32, h * 0.32, lampOn);
        _bed(canvas, w, h);
        _nightstand(canvas, w, h);
      case Room.wardrobe:
        _wardrobe(canvas, w, h);
      case Room.decorate:
        _picture(canvas, w * 0.08, h * 0.14, w * 0.22, h * 0.16, 2);
        _picture(canvas, w * 0.68, h * 0.14, w * 0.22, h * 0.16, 0);
        _shelf(canvas, w, h);
        _hangingLamp(canvas, w * 0.5, h);
      default:
        _window(canvas, w * 0.62, h * 0.13, w * 0.30, h * 0.30, true);
    }
    if (plant >= 0 && room != Room.bathroom) {
      _plant(canvas, w * 0.09, horizon + h * 0.045, w * 0.16);
    }
    _catShadow(canvas, w, h);
  }

  void _floor(Canvas canvas, double w, double h, double horizon) {
    final rect = Rect.fromLTWH(0, horizon, w, h - horizon);
    canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_shade(floor, 1.12), _shade(floor, 0.78)],
          ).createShader(rect));
    // Perspective planks: horizontal seams widen toward viewer,
    // vertical seams converge toward a vanishing point.
    final seam = _stroke(Colors.black, 1.6, 0.16);
    var y = horizon + 8;
    var gap = 9.0;
    while (y < h) {
      canvas.drawLine(Offset(0, y), Offset(w, y), seam);
      y += gap;
      gap *= 1.45;
    }
    final vx = w * 0.5;
    for (var i = -6; i <= 6; i++) {
      canvas.drawLine(Offset(vx + i * w * 0.045, horizon),
          Offset(vx + i * w * 0.30, h), seam);
    }
    // Wood grain hints.
    final grain = _stroke(Colors.black, 1, 0.05);
    final rnd = math.Random(7);
    for (var i = 0; i < 26; i++) {
      final gy = horizon + rnd.nextDouble() * (h - horizon);
      final gx = rnd.nextDouble() * w;
      canvas.drawLine(Offset(gx, gy), Offset(gx + 26 + rnd.nextDouble() * 40, gy), grain);
    }
    // Gloss sheen.
    final sheen = Path()
      ..moveTo(w * 0.18, h)
      ..lineTo(w * 0.52, horizon)
      ..lineTo(w * 0.72, horizon)
      ..lineTo(w * 0.58, h)
      ..close();
    canvas.drawPath(sheen, _p(Colors.white, 0.10));
  }

  void _rug(Canvas canvas, double w, double h) {
    final c = Offset(w * 0.5, h * 0.905);
    final rw = w * 0.86, rh = h * 0.115;
    canvas.drawOval(
        Rect.fromCenter(center: c, width: rw, height: rh),
        _p(const Color(0xFFB8546E), 0.9));
    canvas.drawOval(
        Rect.fromCenter(center: c, width: rw * 0.88, height: rh * 0.82),
        _p(const Color(0xFFD97B93), 0.9));
    canvas.drawOval(
        Rect.fromCenter(center: c, width: rw * 0.72, height: rh * 0.62),
        _stroke(const Color(0xFFF6D8A8), 3, 0.85));
    // Diamond pattern dots.
    final dot = _p(const Color(0xFFF6D8A8), 0.8);
    for (var i = -3; i <= 3; i++) {
      canvas.drawCircle(Offset(c.dx + i * rw * 0.11, c.dy), 3.2, dot);
    }
  }

  void _catShadow(Canvas canvas, double w, double h) {
    final c = Offset(w * 0.5 + catX * w * 0.16, h * 0.885);
    canvas.drawOval(Rect.fromCenter(center: c, width: w * 0.52, height: h * 0.045),
        _p(Colors.black, 0.20));
    canvas.drawOval(Rect.fromCenter(center: c, width: w * 0.36, height: h * 0.032),
        _p(Colors.black, 0.16));
  }

  void _window(Canvas canvas, double x, double y, double ww, double hh,
      bool daylight) {
    final frame = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, ww, hh), const Radius.circular(10));
    canvas.drawRRect(frame, _p(const Color(0xFF8D6E63)));
    final inner = Rect.fromLTWH(x + 8, y + 8, ww - 16, hh - 16);
    canvas.drawRect(
        inner,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: daylight
                ? [const Color(0xFF8ED8FF), const Color(0xFFE8F9FF)]
                : [const Color(0xFF141C4E), const Color(0xFF2A3670)],
          ).createShader(inner));
    canvas.save();
    canvas.clipRect(inner);
    if (daylight) {
      // Sun + hills + cloud.
      canvas.drawCircle(Offset(x + ww * 0.72, y + hh * 0.30), ww * 0.13,
          _p(const Color(0xFFFFE082), 0.55));
      canvas.drawCircle(Offset(x + ww * 0.72, y + hh * 0.30), ww * 0.09,
          _p(const Color(0xFFFFD54F)));
      final hill = Path()
        ..moveTo(inner.left, inner.bottom)
        ..quadraticBezierTo(x + ww * 0.3, y + hh * 0.62, x + ww * 0.55,
            inner.bottom)
        ..close();
      canvas.drawPath(hill, _p(const Color(0xFF7FC97F)));
      final hill2 = Path()
        ..moveTo(x + ww * 0.4, inner.bottom)
        ..quadraticBezierTo(x + ww * 0.75, y + hh * 0.7, inner.right,
            inner.bottom)
        ..close();
      canvas.drawPath(hill2, _p(const Color(0xFF5FB873)));
      _cloud(canvas, x + ww * 0.3, y + hh * 0.26, ww * 0.16, 0.95);
    } else {
      // Moon + stars.
      canvas.drawCircle(Offset(x + ww * 0.7, y + hh * 0.3), ww * 0.11,
          _p(const Color(0xFFFFF3C4)));
      canvas.drawCircle(Offset(x + ww * 0.76, y + hh * 0.26), ww * 0.09,
          _p(const Color(0xFF1B2458)));
      final rnd = math.Random(3);
      for (var i = 0; i < 22; i++) {
        canvas.drawCircle(
            Offset(inner.left + rnd.nextDouble() * inner.width,
                inner.top + rnd.nextDouble() * inner.height * 0.8),
            1.6,
            _p(Colors.white, 0.85));
      }
    }
    canvas.restore();
    // Mullions + sill.
    canvas.drawRect(Rect.fromLTWH(x + ww / 2 - 3, y + 6, 6, hh - 12),
        _p(const Color(0xFF8D6E63)));
    canvas.drawRect(Rect.fromLTWH(x + 6, y + hh / 2 - 3, ww - 12, 6),
        _p(const Color(0xFF8D6E63)));
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x - 6, y + hh, ww + 12, 10),
            const Radius.circular(4)),
        _p(const Color(0xFFA1887F)));
    // Curtains with folds.
    for (final side in [0, 1]) {
      final cx = side == 0 ? x - ww * 0.04 : x + ww * 0.86;
      final cw = ww * 0.18;
      final path = Path()
        ..moveTo(cx, y - 8)
        ..lineTo(cx + cw, y - 8)
        ..quadraticBezierTo(
            cx + cw * 0.7, y + hh * 0.55, cx + cw * 0.45, y + hh + 6)
        ..lineTo(cx + cw * 0.1, y + hh + 6)
        ..quadraticBezierTo(cx + cw * 0.25, y + hh * 0.5, cx, y - 8)
        ..close();
      canvas.drawPath(path, _p(const Color(0xFFE5739B), 0.95));
      for (var i = 1; i <= 2; i++) {
        canvas.drawLine(Offset(cx + cw * i / 3, y),
            Offset(cx + cw * i / 3.4, y + hh), _stroke(Colors.black, 2, 0.10));
      }
    }
    canvas.drawRect(Rect.fromLTWH(x - ww * 0.08, y - 14, ww * 1.16, 6),
        _p(const Color(0xFF6D4C41)));
  }

  void _cloud(Canvas canvas, double x, double y, double r, double a) {
    final p = _p(Colors.white, a);
    canvas.drawCircle(Offset(x, y), r * 0.62, p);
    canvas.drawCircle(Offset(x + r * 0.7, y + r * 0.12), r * 0.48, p);
    canvas.drawCircle(Offset(x - r * 0.7, y + r * 0.14), r * 0.44, p);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x - r * 1.05, y, r * 2.1, r * 0.55),
            Radius.circular(r * 0.3)),
        p);
  }

  void _picture(Canvas canvas, double x, double y, double ww, double hh,
      int kind) {
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, ww, hh), const Radius.circular(6)),
        _p(const Color(0xFF6D4C41)));
    final inner = Rect.fromLTWH(x + 7, y + 7, ww - 14, hh - 14);
    canvas.drawRect(inner, _p(const Color(0xFFFFF8E7)));
    canvas.save();
    canvas.clipRect(inner);
    if (kind == 0) {
      // Fish picture.
      final c = inner.center;
      canvas.drawOval(
          Rect.fromCenter(center: c, width: ww * 0.5, height: hh * 0.42),
          _p(const Color(0xFFFF9F43)));
      final tail = Path()
        ..moveTo(c.dx + ww * 0.22, c.dy)
        ..lineTo(c.dx + ww * 0.4, c.dy - hh * 0.24)
        ..lineTo(c.dx + ww * 0.4, c.dy + hh * 0.24)
        ..close();
      canvas.drawPath(tail, _p(const Color(0xFFF2784B)));
      canvas.drawCircle(
          Offset(c.dx - ww * 0.14, c.dy - hh * 0.05), 3.4, _p(Colors.black87));
    } else if (kind == 1) {
      // Rainbow.
      final cols = [
        const Color(0xFFEF5350),
        const Color(0xFFFFCA28),
        const Color(0xFF66BB6A),
        const Color(0xFF42A5F5)
      ];
      for (var i = 0; i < cols.length; i++) {
        canvas.drawArc(
            Rect.fromCenter(
                center: Offset(inner.center.dx, inner.bottom),
                width: ww * (0.85 - i * 0.16),
                height: hh * (1.5 - i * 0.3)),
            math.pi,
            math.pi,
            false,
            _stroke(cols[i], 5));
      }
    } else {
      // Paw print.
      final c = inner.center;
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(c.dx, c.dy + hh * 0.12),
              width: ww * 0.34,
              height: hh * 0.3),
          _p(const Color(0xFFB07CC6)));
      for (var i = 0; i < 4; i++) {
        canvas.drawOval(
            Rect.fromCenter(
                center: Offset(
                    c.dx + (i - 1.5) * ww * 0.17, c.dy - hh * 0.2),
                width: ww * 0.13,
                height: hh * 0.18),
            _p(const Color(0xFFB07CC6)));
      }
    }
    canvas.restore();
  }

  void _hangingLamp(Canvas canvas, double cx, double h) {
    canvas.drawLine(Offset(cx, 0), Offset(cx, h * 0.085),
        _stroke(const Color(0xFF5D4037), 3));
    // Warm glow.
    canvas.drawCircle(Offset(cx, h * 0.135), h * 0.085,
        _p(const Color(0xFFFFE9A8), 0.30));
    canvas.drawCircle(Offset(cx, h * 0.135), h * 0.05,
        _p(const Color(0xFFFFE9A8), 0.35));
    final shade = Path()
      ..moveTo(cx - 34, h * 0.145)
      ..lineTo(cx - 14, h * 0.085)
      ..lineTo(cx + 14, h * 0.085)
      ..lineTo(cx + 34, h * 0.145)
      ..close();
    canvas.drawPath(shade, _p(const Color(0xFFFFB74D)));
    canvas.drawCircle(
        Offset(cx, h * 0.15), 9, _p(const Color(0xFFFFF3C4)));
  }

  void _sofa(Canvas canvas, double w, double h) {
    final x = -w * 0.06, y = h * 0.585, sw = w * 0.46, sh = h * 0.20;
    final body = _p(const Color(0xFF7E9CC4));
    final dark = _p(const Color(0xFF6889B3));
    // Back + seat + arms + cushions + legs.
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, sw, sh * 0.72), const Radius.circular(26)),
        body);
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x + sw * 0.08, y + sh * 0.10,
            sw * 0.38, sh * 0.5), const Radius.circular(18)),
        dark);
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x + sw * 0.52, y + sh * 0.10,
            sw * 0.38, sh * 0.5), const Radius.circular(18)),
        dark);
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x + sw * 0.04, y + sh * 0.55,
            sw * 0.92, sh * 0.34), const Radius.circular(16)),
        _p(const Color(0xFF8FAFD6)));
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x - 6, y + sh * 0.32, sw * 0.16,
            sh * 0.62), const Radius.circular(20)),
        body);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x + sw * 0.86, y + sh * 0.32, sw * 0.16, sh * 0.62),
            const Radius.circular(20)),
        body);
    // Throw pillow.
    canvas.save();
    canvas.translate(x + sw * 0.72, y + sh * 0.52);
    canvas.rotate(0.18);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: 44, height: 40),
            const Radius.circular(12)),
        _p(const Color(0xFFFFD166)));
    canvas.restore();
    for (final lx in [x + 18, x + sw - 26]) {
      canvas.drawRect(
          Rect.fromLTWH(lx, y + sh * 0.92, 9, h * 0.025),
          _p(const Color(0xFF5D4037)));
    }
  }

  void _plant(Canvas canvas, double cx, double groundY, double s) {
    // Pot.
    final pot = Path()
      ..moveTo(cx - s * 0.26, groundY - s * 0.42)
      ..lineTo(cx + s * 0.26, groundY - s * 0.42)
      ..lineTo(cx + s * 0.18, groundY)
      ..lineTo(cx - s * 0.18, groundY)
      ..close();
    canvas.drawPath(pot, _p(const Color(0xFFC96F4A)));
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(cx - s * 0.3, groundY - s * 0.52, s * 0.6, s * 0.14),
            const Radius.circular(5)),
        _p(const Color(0xFFB45A36)));
    final topY = groundY - s * 0.5;
    if (plant == 1) {
      // Sunflower.
      canvas.drawLine(Offset(cx, topY), Offset(cx, topY - s * 0.85),
          _stroke(const Color(0xFF3E8E4F), 5));
      _leaf(canvas, cx, topY - s * 0.4, s * 0.34, -0.7);
      _leaf(canvas, cx, topY - s * 0.55, s * 0.3, 0.7);
      final c = Offset(cx, topY - s * 1.0);
      for (var i = 0; i < 12; i++) {
        final a = i * math.pi / 6;
        canvas.drawOval(
            Rect.fromCenter(
                center: c + Offset(math.cos(a) * s * 0.24, math.sin(a) * s * 0.24),
                width: s * 0.3,
                height: s * 0.15),
            _p(const Color(0xFFFFC93C)));
      }
      canvas.drawCircle(c, s * 0.2, _p(const Color(0xFF7A4A21)));
      canvas.drawCircle(c, s * 0.13, _p(const Color(0xFF96602C)));
    } else if (plant == 2) {
      // Palm fronds.
      canvas.drawLine(Offset(cx, topY), Offset(cx, topY - s * 0.7),
          _stroke(const Color(0xFF8A6A45), 7));
      for (var i = 0; i < 7; i++) {
        final a = -math.pi * 0.92 + i * math.pi * 0.14;
        final end = Offset(cx + math.cos(a) * s * 0.85,
            topY - s * 0.7 + math.sin(a) * s * 0.55 + s * 0.22);
        final path = Path()
          ..moveTo(cx, topY - s * 0.7)
          ..quadraticBezierTo(cx + math.cos(a) * s * 0.55,
              topY - s * 0.7 + math.sin(a) * s * 0.6, end.dx, end.dy);
        canvas.drawPath(path, _stroke(const Color(0xFF3FA45B), 6));
      }
    } else {
      // Leafy houseplant.
      for (var i = 0; i < 9; i++) {
        final a = -math.pi / 2 + (i - 4) * 0.34;
        _leaf(canvas, cx, topY, s * (0.55 + (i % 3) * 0.14), a + math.pi / 2 );
      }
    }
  }

  void _leaf(Canvas canvas, double x, double y, double len, double angle,
      ) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(len * 0.32, -len * 0.45, 0, -len)
      ..quadraticBezierTo(-len * 0.32, -len * 0.45, 0, 0)
      ..close();
    canvas.drawPath(path, _p(const Color(0xFF43A85E), 0.95));
    canvas.drawLine(Offset.zero, Offset(0, -len * 0.92),
        _stroke(const Color(0xFF2E7D43), 1.6, 0.7));
    canvas.restore();
  }

  void _kitchen(Canvas canvas, double w, double h) {
    _window(canvas, w * 0.34, h * 0.11, w * 0.32, h * 0.27, true);
    // Upper cabinets.
    for (final cx in [w * 0.03, w * 0.72]) {
      final cw = w * 0.25, cy = h * 0.10, ch = h * 0.20;
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(cx, cy, cw, ch), const Radius.circular(8)),
          _p(const Color(0xFFA8C3A0)));
      canvas.drawLine(Offset(cx + cw / 2, cy + 6),
          Offset(cx + cw / 2, cy + ch - 6), _stroke(Colors.black, 2, 0.15));
      for (final hx in [cx + cw / 2 - 14, cx + cw / 2 + 6]) {
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(hx, cy + ch - 26, 8, 16),
                const Radius.circular(4)),
            _p(const Color(0xFF6D4C41)));
      }
    }
    // Counter + lower cabinets (left) and fridge (right).
    final counterY = h * 0.56;
    canvas.drawRect(Rect.fromLTWH(0, counterY, w * 0.68, 12),
        _p(const Color(0xFF8D6E63)));
    canvas.drawRect(Rect.fromLTWH(0, counterY + 12, w * 0.68, h * 0.80 - counterY),
        _p(const Color(0xFFBCD3B4)));
    for (var i = 0; i < 3; i++) {
      final dx = w * 0.03 + i * w * 0.215;
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(dx, counterY + 26, w * 0.185, h * 0.16),
              const Radius.circular(6)),
          _stroke(Colors.black, 2, 0.14));
      canvas.drawCircle(
          Offset(dx + w * 0.155, counterY + 44), 4, _p(const Color(0xFF6D4C41)));
    }
    // Kettle + fruit bowl on counter.
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.08, counterY - 34, 40, 34),
            const Radius.circular(10)),
        _p(const Color(0xFF90A4AE)));
    canvas.drawArc(
        Rect.fromLTWH(w * 0.08 + 4, counterY - 52, 32, 26),
        math.pi,
        math.pi,
        false,
        _stroke(const Color(0xFF607D8B), 4));
    canvas.drawArc(
        Rect.fromLTWH(w * 0.42, counterY - 22, 74, 34), 0, math.pi, false,
        _p(const Color(0xFFE57373)));
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(
          Offset(w * 0.42 + 14 + i * 16, counterY - 20 - (i % 2) * 8), 9,
          _p([
            const Color(0xFFFF7043),
            const Color(0xFFFFCA28),
            const Color(0xFFEF5350),
            const Color(0xFF9CCC65)
          ][i]));
    }
    // Fridge with handles + magnets.
    final fx = w * 0.74, fy = h * 0.34, fw = w * 0.23, fh = h * 0.46;
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(fx, fy, fw, fh), const Radius.circular(14)),
        _p(const Color(0xFFECEFF1)));
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(fx, fy, fw, fh), const Radius.circular(14)),
        _stroke(Colors.black, 2, 0.12));
    canvas.drawLine(Offset(fx + 6, fy + fh * 0.34),
        Offset(fx + fw - 6, fy + fh * 0.34), _stroke(Colors.black, 2, 0.14));
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(fx + fw - 16, fy + fh * 0.38, 6, fh * 0.2),
            const Radius.circular(3)),
        _p(const Color(0xFF90A4AE)));
    final magCols = [
      const Color(0xFFEF5350),
      const Color(0xFFFFCA28),
      const Color(0xFF42A5F5),
      const Color(0xFF66BB6A)
    ];
    for (var i = 0; i < 4; i++) {
      canvas.drawCircle(
          Offset(fx + 20 + (i % 2) * 26, fy + 26 + (i ~/ 2) * 30), 6,
          _p(magCols[i]));
    }
  }

  void _bathroom(Canvas canvas, double w, double h, double horizon) {
    // Wall tiles.
    final tile = _stroke(const Color(0xFF7FB8C4), 1.6, 0.45);
    for (var x = 0.0; x <= w; x += 52) {
      canvas.drawLine(Offset(x, 0), Offset(x, horizon), tile);
    }
    for (var y = 0.0; y <= horizon; y += 52) {
      canvas.drawLine(Offset(0, y), Offset(w, y), tile);
    }
    // Mirror with shine.
    final mx = w * 0.06, my = h * 0.12, mw = w * 0.30, mh = h * 0.30;
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(mx, my, mw, mh), const Radius.circular(16)),
        _p(const Color(0xFF8D6E63)));
    final glass = Rect.fromLTWH(mx + 8, my + 8, mw - 16, mh - 16);
    canvas.drawRRect(
        RRect.fromRectAndRadius(glass, const Radius.circular(12)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFDFF6FB), Color(0xFFA8DCE8)],
          ).createShader(glass));
    final shine = Path()
      ..moveTo(glass.left + glass.width * 0.15, glass.bottom)
      ..lineTo(glass.left + glass.width * 0.55, glass.top)
      ..lineTo(glass.left + glass.width * 0.75, glass.top)
      ..lineTo(glass.left + glass.width * 0.35, glass.bottom)
      ..close();
    canvas.drawPath(shine, _p(Colors.white, 0.35));
    // Sink under mirror.
    canvas.drawRect(Rect.fromLTWH(mx + 6, my + mh + 16, mw - 12, 14),
        _p(Colors.white));
    canvas.drawRect(
        Rect.fromLTWH(mx + mw / 2 - 16, my + mh + 30, 32, h * 0.10),
        _p(const Color(0xFFE3EEF2)));
    // Shower head top-right with droplets.
    final sx = w * 0.84;
    canvas.drawLine(Offset(sx, h * 0.06), Offset(sx, h * 0.16),
        _stroke(const Color(0xFF90A4AE), 7));
    final head = Path()
      ..moveTo(sx - 30, h * 0.20)
      ..quadraticBezierTo(sx, h * 0.13, sx + 30, h * 0.20)
      ..close();
    canvas.drawPath(head, _p(const Color(0xFFB0BEC5)));
    final drop = _stroke(const Color(0xFF7FD4F2), 2.4, 0.75);
    final rnd = math.Random(11);
    for (var i = 0; i < 16; i++) {
      final dx = sx - 28 + rnd.nextDouble() * 56;
      final dy = h * 0.23 + ((rnd.nextDouble() + t * 0.7) % 1) * h * 0.2;
      canvas.drawLine(Offset(dx, dy), Offset(dx - 2, dy + 13), drop);
    }
    // Tub edge bottom-right with bubbles.
    final tx = w * 0.58, ty = h * 0.70, tw = w * 0.46, th = h * 0.13;
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(tx, ty, tw, th), const Radius.circular(26)),
        _p(Colors.white));
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(tx, ty, tw, th), const Radius.circular(26)),
        _stroke(Colors.black, 2, 0.10));
    canvas.drawOval(
        Rect.fromLTWH(tx + 12, ty + 6, tw - 24, th * 0.42),
        _p(const Color(0xFFBDEBF7)));
    for (var i = 0; i < 9; i++) {
      final bx = tx + 26 + rnd.nextDouble() * (tw - 52);
      final by = ty + 8 + rnd.nextDouble() * th * 0.3;
      canvas.drawCircle(Offset(bx, by), 5 + rnd.nextDouble() * 7,
          _p(Colors.white, 0.9));
    }
    for (final lx in [tx + 26, tx + tw - 40]) {
      canvas.drawRect(
          Rect.fromLTWH(lx, ty + th, 12, h * 0.03), _p(const Color(0xFF90A4AE)));
    }
  }

  void _bed(Canvas canvas, double w, double h) {
    final blanketCols = [
      const Color(0xFF7FB3E8),
      const Color(0xFFF3E5F5),
      const Color(0xFF5E35B1)
    ];
    final blanket = blanketCols[bed.clamp(0, 2)];
    final x = w * 0.52, y = h * 0.56, bw = w * 0.52, bh = h * 0.24;
    // Headboard.
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x + bw * 0.72, y - h * 0.13, bw * 0.26, bh + h * 0.13),
            const Radius.circular(18)),
        _p(const Color(0xFF8D6E63)));
    // Mattress + blanket with fold.
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, bw, bh * 0.62), const Radius.circular(16)),
        _p(Colors.white));
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y + bh * 0.22, bw * 0.78,
            bh * 0.62), const Radius.circular(16)),
        _p(blanket));
    canvas.drawRect(Rect.fromLTWH(x, y + bh * 0.22, bw * 0.78, 7),
        _p(Colors.white, 0.45));
    if (bed == 2) {
      // Rocket-bed stars.
      final rnd = math.Random(5);
      for (var i = 0; i < 10; i++) {
        canvas.drawCircle(
            Offset(x + 16 + rnd.nextDouble() * bw * 0.7,
                y + bh * 0.32 + rnd.nextDouble() * bh * 0.42),
            3,
            _p(const Color(0xFFFFE082)));
      }
    }
    // Pillow.
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x + bw * 0.66, y - bh * 0.10,
            bw * 0.3, bh * 0.34), const Radius.circular(14)),
        _p(const Color(0xFFFFF8E7)));
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x + bw * 0.66, y - bh * 0.10,
            bw * 0.3, bh * 0.34), const Radius.circular(14)),
        _stroke(Colors.black, 1.6, 0.08));
    // Base + legs.
    canvas.drawRect(Rect.fromLTWH(x + 4, y + bh * 0.8, bw - 8, bh * 0.18),
        _p(const Color(0xFFA1887F)));
    for (final lx in [x + 14, x + bw - 26]) {
      canvas.drawRect(
          Rect.fromLTWH(lx, y + bh * 0.97, 10, h * 0.028),
          _p(const Color(0xFF6D4C41)));
    }
  }

  void _nightstand(Canvas canvas, double w, double h) {
    final x = w * 0.045, y = h * 0.66, nw = w * 0.20, nh = h * 0.14;
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, nw, nh), const Radius.circular(8)),
        _p(const Color(0xFFA1887F)));
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x + 10, y + 12, nw - 20, nh * 0.38),
            const Radius.circular(6)),
        _stroke(Colors.black, 2, 0.15));
    canvas.drawCircle(Offset(x + nw / 2, y + 12 + nh * 0.19), 4.5,
        _p(const Color(0xFF5D4037)));
    // Lamp (variant colour) with glow when on.
    final lampCols = [
      const Color(0xFFFFB74D),
      const Color(0xFFB39DDB),
      const Color(0xFFFFE082)
    ];
    final cx = x + nw / 2;
    if (lampOn) {
      canvas.drawCircle(Offset(cx, y - h * 0.055), h * 0.075,
          _p(const Color(0xFFFFE9A8), 0.32));
    }
    canvas.drawLine(Offset(cx, y), Offset(cx, y - h * 0.045),
        _stroke(const Color(0xFF5D4037), 5));
    final shade = Path()
      ..moveTo(cx - 30, y - h * 0.038)
      ..lineTo(cx - 16, y - h * 0.095)
      ..lineTo(cx + 16, y - h * 0.095)
      ..lineTo(cx + 30, y - h * 0.038)
      ..close();
    canvas.drawPath(
        shade, _p(lampOn ? lampCols[lamp.clamp(0, 2)] : const Color(0xFF78909C)));
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx, y + 2), width: 44, height: 10),
        _p(const Color(0xFF5D4037)));
  }

  void _wardrobe(Canvas canvas, double w, double h) {
    // Clothing rack with hanging shirts.
    final y = h * 0.20;
    canvas.drawLine(Offset(w * 0.08, y), Offset(w * 0.92, y),
        _stroke(const Color(0xFF8D6E63), 7));
    for (final lx in [w * 0.08, w * 0.92]) {
      canvas.drawLine(Offset(lx, y), Offset(lx, h * 0.78),
          _stroke(const Color(0xFF8D6E63), 7));
      canvas.drawLine(Offset(lx - 22, h * 0.78), Offset(lx + 22, h * 0.78),
          _stroke(const Color(0xFF8D6E63), 7));
    }
    final cols = [
      const Color(0xFFEF5350),
      const Color(0xFF42A5F5),
      const Color(0xFF66BB6A),
      const Color(0xFFFFCA28),
      const Color(0xFFAB47BC),
      const Color(0xFFFF8A65),
    ];
    for (var i = 0; i < cols.length; i++) {
      final cx = w * (0.17 + i * 0.132);
      final sway = math.sin(t * 1.6 + i) * 3;
      canvas.drawLine(Offset(cx, y), Offset(cx + sway, y + 16),
          _stroke(const Color(0xFF607D8B), 3));
      final shirt = Path()
        ..moveTo(cx + sway - 30, y + 30)
        ..lineTo(cx + sway - 13, y + 15)
        ..quadraticBezierTo(
            cx + sway, y + 24, cx + sway + 13, y + 15)
        ..lineTo(cx + sway + 30, y + 30)
        ..lineTo(cx + sway + 20, y + 44)
        ..lineTo(cx + sway + 20, y + h * 0.17)
        ..lineTo(cx + sway - 20, y + h * 0.17)
        ..lineTo(cx + sway - 20, y + 44)
        ..close();
      canvas.drawPath(shirt, _p(cols[i], 0.95));
      canvas.drawRect(
          Rect.fromLTWH(cx + sway - 20, y + h * 0.17 - 9, 40, 7),
          _p(Colors.white, 0.4));
    }
  }

  void _shelf(Canvas canvas, double w, double h) {
    for (var s = 0; s < 2; s++) {
      final y = h * (0.38 + s * 0.17);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(w * 0.14, y, w * 0.72, 10),
              const Radius.circular(4)),
          _p(const Color(0xFF8D6E63)));
      final rnd = math.Random(20 + s);
      var x = w * 0.18;
      while (x < w * 0.78) {
        final bw = 14 + rnd.nextDouble() * 16;
        final bh = 34 + rnd.nextDouble() * 30;
        final cols = [
          const Color(0xFFEF5350),
          const Color(0xFF42A5F5),
          const Color(0xFF66BB6A),
          const Color(0xFFFFCA28),
          const Color(0xFFAB47BC),
        ];
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(x, y - bh, bw, bh), const Radius.circular(3)),
            _p(cols[rnd.nextInt(cols.length)], 0.92));
        x += bw + 7;
      }
    }
  }

  // ---------------------------------------------------------- outdoor
  void _outdoor(Canvas canvas, double w, double h) {
    final horizon = h * 0.62;
    final sky = Rect.fromLTWH(0, 0, w, horizon);
    canvas.drawRect(
        sky,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF6EC6FF), Color(0xFFD8F4FF)],
          ).createShader(sky));
    // Sun with glow.
    final sun = Offset(w * 0.84, h * 0.14);
    canvas.drawCircle(sun, w * 0.11, _p(const Color(0xFFFFE082), 0.45));
    canvas.drawCircle(sun, w * 0.07, _p(const Color(0xFFFFD54F)));
    // Drifting clouds.
    for (var i = 0; i < 3; i++) {
      final cx = ((w * (0.18 + i * 0.34) + t * (6 + i * 3)) % (w * 1.3)) -
          w * 0.15;
      _cloud(canvas, cx, h * (0.10 + i * 0.07), w * 0.075, 0.92);
    }
    // Distant hills.
    final hill = Path()
      ..moveTo(0, horizon)
      ..quadraticBezierTo(w * 0.25, horizon - h * 0.13, w * 0.52, horizon)
      ..quadraticBezierTo(w * 0.78, horizon - h * 0.10, w, horizon)
      ..close();
    canvas.drawPath(hill, _p(const Color(0xFF9BD49B)));
    // Fence pickets.
    final fenceY = horizon - h * 0.015;
    for (var x = 4.0; x < w; x += 34) {
      final picket = Path()
        ..moveTo(x, fenceY + h * 0.075)
        ..lineTo(x, fenceY + 8)
        ..lineTo(x + 11, fenceY)
        ..lineTo(x + 22, fenceY + 8)
        ..lineTo(x + 22, fenceY + h * 0.075)
        ..close();
      canvas.drawPath(picket, _p(const Color(0xFFF3E5CF)));
      canvas.drawPath(picket, _stroke(Colors.black, 1.2, 0.08));
    }
    canvas.drawRect(Rect.fromLTWH(0, fenceY + h * 0.028, w, 6),
        _p(const Color(0xFFE8D5B5)));
    // Grass.
    final grass = Rect.fromLTWH(0, horizon + h * 0.055, w, h);
    canvas.drawRect(
        grass,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF7CCB6B), Color(0xFF4E9E47)],
          ).createShader(grass));
    // Path to the cat.
    final path = Path()
      ..moveTo(w * 0.40, h)
      ..quadraticBezierTo(w * 0.47, h * 0.82, w * 0.485, horizon + h * 0.06)
      ..lineTo(w * 0.545, horizon + h * 0.06)
      ..quadraticBezierTo(w * 0.58, h * 0.82, w * 0.66, h)
      ..close();
    canvas.drawPath(path, _p(const Color(0xFFEAD9AE), 0.9));
    // Grass blades + flowers (deterministic).
    final rnd = math.Random(42);
    final blade = _stroke(const Color(0xFF3E8E3A), 2.2, 0.8);
    for (var i = 0; i < 110; i++) {
      final gx = rnd.nextDouble() * w;
      final gy = horizon + h * 0.07 + rnd.nextDouble() * h * 0.3;
      final sway = math.sin(t * 2 + gx * 0.05) * 2.5;
      canvas.drawLine(Offset(gx, gy), Offset(gx + sway, gy - 9 - rnd.nextDouble() * 8), blade);
    }
    final flowerCols = [
      const Color(0xFFFF8FB2),
      const Color(0xFFFFE066),
      Colors.white,
      const Color(0xFFC39BD3)
    ];
    for (var i = 0; i < 26; i++) {
      final fx = rnd.nextDouble() * w;
      final fy = horizon + h * 0.09 + rnd.nextDouble() * h * 0.27;
      final col = flowerCols[i % flowerCols.length];
      for (var pIdx = 0; pIdx < 5; pIdx++) {
        final a = pIdx * math.pi * 2 / 5;
        canvas.drawCircle(
            Offset(fx + math.cos(a) * 4.5, fy + math.sin(a) * 4.5), 3.6,
            _p(col));
      }
      canvas.drawCircle(Offset(fx, fy), 3, _p(const Color(0xFFFFB300)));
    }
    _tree(canvas, w * 0.13, horizon + h * 0.10, w * 0.30);
    _catShadow(canvas, w, h);
  }

  void _tree(Canvas canvas, double cx, double groundY, double s) {
    // Trunk with branch.
    final trunk = Path()
      ..moveTo(cx - s * 0.07, groundY)
      ..quadraticBezierTo(cx - s * 0.03, groundY - s * 0.5, cx - s * 0.02,
          groundY - s * 0.78)
      ..lineTo(cx + s * 0.05, groundY - s * 0.78)
      ..quadraticBezierTo(cx + s * 0.06, groundY - s * 0.45, cx + s * 0.09,
          groundY)
      ..close();
    canvas.drawPath(trunk, _p(const Color(0xFF7A5230)));
    canvas.drawLine(Offset(cx, groundY - s * 0.62),
        Offset(cx + s * 0.3, groundY - s * 0.88),
        _stroke(const Color(0xFF7A5230), s * 0.06));
    // Layered canopy with light/shade.
    final cy = groundY - s * 1.02;
    final blobs = [
      [0.0, 0.0, 0.46],
      [-0.34, 0.14, 0.34],
      [0.34, 0.12, 0.36],
      [-0.16, -0.24, 0.34],
      [0.2, -0.22, 0.32],
    ];
    for (final b in blobs) {
      canvas.drawCircle(Offset(cx + b[0] * s, cy + b[1] * s), b[2] * s,
          _p(const Color(0xFF4E9E47)));
    }
    for (final b in blobs) {
      canvas.drawCircle(
          Offset(cx + b[0] * s - b[2] * s * 0.25, cy + b[1] * s - b[2] * s * 0.3),
          b[2] * s * 0.62,
          _p(const Color(0xFF6FBF5E), 0.85));
    }
    // Apples.
    final rnd = math.Random(9);
    for (var i = 0; i < 7; i++) {
      canvas.drawCircle(
          Offset(cx + (rnd.nextDouble() - 0.5) * s * 0.85,
              cy + (rnd.nextDouble() - 0.5) * s * 0.6),
          5,
          _p(const Color(0xFFE53935)));
    }
  }

  @override
  bool shouldRepaint(RoomPainter old) =>
      old.room != room ||
      old.wall != wall ||
      old.floor != floor ||
      old.lampOn != lampOn ||
      old.bed != bed ||
      old.lamp != lamp ||
      old.plant != plant ||
      old.catX != catX ||
      old.t != t;
}
