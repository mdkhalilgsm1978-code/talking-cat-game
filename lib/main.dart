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

const String appVersion = '1.1.0';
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
    'yummy': 'মজা মজা!', 'sweetFace': 'খুব মিষ্টি!',
  },
};

const List<String> songNamesEn = ['Sunny Morning', 'Fishy Wish', 'Moonlight Nap', 'Bouncy Paws', 'Rainbow Parade'];
const List<String> songNamesBn = ['রোদেলা সকাল', 'মাছের ইচ্ছা', 'চাঁদের ঘুম', 'লাফানো থাবা', 'রংধনু মিছিল'];
const List<String> danceNamesEn = ['Bounce', 'Spin Party', 'Side Shuffle', 'Jump Star', 'Wiggle', 'Tail Twist'];
const List<String> danceNamesBn = ['লাফ', 'ঘূর্ণি পার্টি', 'পাশে দোলা', 'তারকা লাফ', 'দোলদোল', 'লেজ মোচড়'];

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

  void _onCatTap(Offset local, Size size) {
    if (_action == CatAction.sleeping || _game != 0) return;
    final fx = local.dx / size.width;
    final fy = local.dy / size.height;
    _petTask();
    if (fy < 0.30 && fx > 0.38 && fx < 0.62) {
      // nose zone (center of face)
      _react(reactions[_rand.nextBool() ? 4 : 30]);
    } else if (fy < 0.38) {
      _react(reactions[_rand.nextBool() ? 0 : 21]); // head stroke purr
    } else if (fx > 0.78 && fy > 0.45 && fy < 0.85) {
      _react(reactions[_rand.nextBool() ? 6 : 27]); // tail pull angry
    } else if (fy > 0.88) {
      _react(reactions[_rand.nextBool() ? 10 : 11]); // foot comic jump
    } else if (fx < 0.22 && fy > 0.5) {
      _react(reactions[_rand.nextBool() ? 8 : 29]); // paw high five
    } else if (fy > 0.55 && fy < 0.85) {
      _react(reactions[_rand.nextBool() ? 2 : 3]); // belly tickle laugh
    } else {
      _react();
    }
  }

  void _onSwipe(double velocity) {
    if (_action == CatAction.sleeping || _game != 0) return;
    if (velocity.abs() > 900) {
      _react(reactions[_rand.nextBool() ? 12 : 26]); // dizzy spin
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
      // Small delay so we never record the game's own playback tail.
      await Future<void>.delayed(const Duration(milliseconds: 350));
      final path = '$_tmpDir/voice.wav';
      await _recorder.start(const RecordConfig(encoder: AudioEncoder.wav), path: path);
      _recording = true;
      _heardVoice = false;
      _recStart = DateTime.now();
      _lastLoud = DateTime.now();
      _say(t('listening'), 8);
      _ampSub = _recorder
          .onAmplitudeChanged(const Duration(milliseconds: 120))
          .listen((amp) {
        // Amplitude in dBFS (negative). Voice is roughly > -38 dB.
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
    var eyeOpen = _blink > 0 ? 0.08 : 1.0;
    var mouth = 0.0, bob = math.sin(_t * 2.2) * 2.5, tilt = 0.0;
    var squash = 1 + math.sin(_t * 2.2) * 0.012; // breathing
    var paw = 0.0, leftPaw = 0.0, roll = 0.0, walk = 0.0;
    var expr = 0, tears = 0.0, dizzy = 0.0, angry = 0.0, sour = 0.0, spicy = 0.0;
    final tail = math.sin(_t * 2.6) * 0.28;
    switch (_action) {
      case CatAction.talking:
        mouth = 0.35 + 0.4 * (0.5 + 0.5 * math.sin(_t * 13));
        bob = math.sin(_t * 6) * 3;
        break;
      case CatAction.singing:
        expr = 10;
        mouth = 0.45 + 0.4 * (0.5 + 0.5 * math.sin(_t * 7));
        tilt = math.sin(_t * 2.4) * 0.09;
        paw = 0.6 + 0.3 * math.sin(_t * 4);
        break;
      case CatAction.dancing:
        final style = _danceStyle;
        if (style == 0) bob = -math.max(0, math.sin(_t * 7)) * 22;
        if (style == 1) roll = math.sin(_t * 3.2) * 0.5;
        if (style == 2) tilt = math.sin(_t * 5) * 0.22;
        if (style == 3) bob = -math.max(0, math.sin(_t * 5.5)) * 34;
        if (style == 4) squash = 1 + math.sin(_t * 9) * 0.07;
        if (style == 5) tilt = math.sin(_t * 6.5) * 0.16;
        paw = 0.8;
        leftPaw = 0.8;
        mouth = 0.5;
        expr = 1;
        break;
      case CatAction.eating:
      case CatAction.drinking:
        mouth = 0.3 + 0.35 * (0.5 + 0.5 * math.sin(_t * 11));
        bob = math.sin(_t * 11) * 2;
        eyeOpen = 0.4;
        break;
      case CatAction.laughing:
        expr = 1;
        mouth = 0.8;
        bob = math.sin(_t * 16) * 5;
        roll = math.sin(_t * 5) * 0.35;
        eyeOpen = 0.1;
        break;
      case CatAction.purring:
        eyeOpen = 0.1;
        tilt = 0.08;
        squash = 1.02;
        break;
      case CatAction.surprised:
        expr = 7;
        bob = -math.max(0, math.sin(math.min(1, 1.4 - _actionLeft) * math.pi)) * 30;
        mouth = 0.6;
        break;
      case CatAction.highFive:
        paw = 1;
        mouth = 0.45;
        bob = -8;
        break;
      case CatAction.sleeping:
        expr = 4;
        eyeOpen = 0;
        bob = math.sin(_t * 1.4) * 3;
        squash = 1 + math.sin(_t * 1.4) * 0.02;
        break;
      case CatAction.showering:
        eyeOpen = 0.15;
        bob = math.sin(_t * 9) * 3;
        break;
      case CatAction.brushing:
        mouth = 0.55 + 0.3 * math.sin(_t * 14);
        tilt = math.sin(_t * 7) * 0.05;
        break;
      case CatAction.crying:
        expr = 2;
        tears = 1;
        mouth = 0.5;
        bob = math.sin(_t * 10) * 3;
        break;
      case CatAction.angry:
        expr = 3;
        angry = 1;
        tilt = math.sin(_t * 18) * 0.03;
        break;
      case CatAction.yawning:
        expr = 5;
        mouth = 0.95;
        eyeOpen = 0.15;
        paw = 0.7;
        break;
      case CatAction.sneezing:
        expr = 6;
        eyeOpen = 0.05;
        bob = math.sin(math.min(1, 1.2 - _actionLeft) * math.pi) * 14;
        mouth = 0.7;
        break;
      case CatAction.burping:
        expr = 7;
        mouth = 0.85;
        squash = 1.04;
        break;
      case CatAction.hiccup:
        bob = -math.max(0, math.sin(_t * 9)) * 12;
        mouth = 0.5;
        expr = 7;
        break;
      case CatAction.dizzy:
        dizzy = 1;
        roll = math.sin(_t * 2.2) * 0.4;
        tilt = math.sin(_t * 3.1) * 0.18;
        mouth = 0.35;
        break;
      case CatAction.jumping:
        bob = -math.max(0, math.sin(math.min(1, 1.2 - _actionLeft) * math.pi)) * 46;
        paw = 0.7;
        leftPaw = 0.7;
        mouth = 0.6;
        break;
      case CatAction.waving:
        paw = 1;
        tilt = math.sin(_t * 6) * 0.05;
        mouth = 0.45;
        break;
      case CatAction.walking:
        walk = _t * 9;
        bob = -math.max(0, math.sin(_t * 9)) * 6;
        tilt = _walkDir * 0.06;
        break;
      case CatAction.sour:
        expr = 8;
        sour = 1;
        eyeOpen = 0.25;
        tilt = math.sin(_t * 12) * 0.06;
        break;
      case CatAction.spicy:
        expr = 9;
        spicy = 1;
        mouth = 0.8;
        bob = math.sin(_t * 14) * 4;
        break;
      case CatAction.toilet:
        eyeOpen = 0.3;
        squash = 0.96;
        break;
      case CatAction.idle:
        if (_energy < 25) {
          expr = 4;
          eyeOpen = math.min(eyeOpen, 0.45);
        }
        break;
    }
    return CatPose(
      eyeOpen: eyeOpen,
      mouthOpen: mouth,
      tailAngle: _action == CatAction.dancing ? math.sin(_t * 9) * 0.55 : tail,
      bob: bob,
      tilt: tilt,
      squash: squash,
      pawRaise: paw,
      leftPawRaise: leftPaw,
      earTwitch: _ear > 0 ? math.sin(_t * 40) * 0.25 : 0,
      sleeping: _action == CatAction.sleeping,
      foam: _foam,
      lookX: _lookX,
      lookY: _lookY,
      expression: expr,
      roll: roll,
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
            _game == 1 ? '🐟' : '🎈'));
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
    return GestureDetector(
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
              color: _needColor(need).withValues(alpha: active ? 1 : 0.85),
              border: Border.all(
                  color: active ? Colors.white : Colors.white54,
                  width: active ? 4 : 2),
              boxShadow: const [
                BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3))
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
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 15)),
        const SizedBox(width: 3),
        SizedBox(
          width: 52,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (value / 100).clamp(0.0, 1.0),
              minHeight: 9,
              backgroundColor: Colors.white54,
              color: _needColor(value),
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
          _lookX = ((e.position.dx / size.width) - 0.5) * 2;
          _lookY = ((e.position.dy / size.height) - 0.45) * 2;
        },
        onPointerDown: (e) {
          _lookX = ((e.position.dx / size.width) - 0.5) * 2;
          _lookY = ((e.position.dy / size.height) - 0.45) * 2;
        },
        child: Stack(
          children: [
            // room background
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: _wallColors,
                  ),
                ),
              ),
            ),
            if (_room == Room.playground)
              Positioned.fill(child: GameWidget(game: _sparkles)),
            // floor
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: size.height * 0.20,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _floorColor.withValues(alpha: 0.75),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.elliptical(400, 60)),
                ),
              ),
            ),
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
            // speech bubble
            if (_speechLeft > 0 && _speech.isNotEmpty)
              Positioned(
                top: size.height * 0.16,
                left: size.width * 0.14,
                right: size.width * 0.14,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: const [
                        BoxShadow(color: Colors.black26, blurRadius: 8)
                      ],
                    ),
                    child: Text(_speech,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 19, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            _topBar(),
            if (_game == 0) _bottomBar(),
            if (_tutorial) _tutorialOverlay(size),
          ],
        ),
      ),
    );
  }

  Widget _roomDecor(Size size) {
    final plant = _equipped['plant'];
    return Stack(
      children: [
        if (plant != null)
          Positioned(
            left: 14,
            bottom: size.height * 0.17,
            child: Text(['🪴', '🌻', '🌴'][plant.clamp(0, 2)],
                style: const TextStyle(fontSize: 54)),
          ),
        if (_room == Room.bedroom)
          Positioned(
            right: 10,
            bottom: size.height * 0.15,
            child: Text(
                ['🛏️', '☁️', '🚀'][(_equipped['bed'] ?? 0).clamp(0, 2)],
                style: const TextStyle(fontSize: 76)),
          ),
        if (_room == Room.bedroom)
          Positioned(
            right: 26,
            top: size.height * 0.13,
            child: GestureDetector(
              onTap: () {
                setState(() => _lampOn = !_lampOn);
                _playSound('click');
              },
              child: Text(
                  _lampOn
                      ? ['💡', '🌙', '⭐'][(_equipped['lamp'] ?? 0).clamp(0, 2)]
                      : '🌑',
                  style: const TextStyle(fontSize: 48)),
            ),
          ),
        if (_room == Room.garden)
          const Positioned(
            left: 16,
            top: 110,
            child: Text('🌳', style: TextStyle(fontSize: 64)),
          ),
        if (_room == Room.garden)
          const Positioned(
            right: 16,
            top: 120,
            child: Text('🌻', style: TextStyle(fontSize: 44)),
          ),
        if (_room == Room.kitchen)
          const Positioned(
            left: 12,
            top: 110,
            child: Text('🧊', style: TextStyle(fontSize: 52)),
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
                SizedBox(
                  width: 56,
                  height: 56,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 56,
                        height: 56,
                        child: CircularProgressIndicator(
                          value: (_xp / _xpNeed).clamp(0.0, 1.0),
                          strokeWidth: 6,
                          backgroundColor: Colors.white54,
                          color: Colors.deepOrange,
                        ),
                      ),
                      Text('$_level',
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text('🪙 $_coins',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold)),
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
    return Container(
      width: 58,
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(f.emoji, style: const TextStyle(fontSize: 26)),
          Text(f.price == 0 ? 'FREE' : '🪙${f.price}',
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _shopPanel(List<String> slots) {
    final items = shopItems.where((i) => slots.contains(i.slot)).toList();
    return _panel(Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        for (final item in items)
          GestureDetector(
            onTap: () => _buyOrEquip(item),
            child: Container(
              width: 84,
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
              decoration: BoxDecoration(
                color: _equipped[item.slot] == item.variant &&
                        _owned.contains(item.id)
                    ? Colors.green.shade100
                    : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: _equipped[item.slot] == item.variant &&
                            _owned.contains(item.id)
                        ? Colors.green
                        : Colors.orange.shade200,
                    width: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(item.emoji, style: const TextStyle(fontSize: 30)),
                  Text(_lang == 'bn' ? item.bn : item.en,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11),
                      maxLines: 2),
                  Text(
                    _owned.contains(item.id)
                        ? (_equipped[item.slot] == item.variant
                            ? '✓ ${t('equipped')}'
                            : t('equip'))
                        : (_level < item.level
                            ? '🔒 Lv${item.level}'
                            : '🪙 ${item.price}'),
                    style: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
      ],
    ));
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
                left: e.x * size.width - 30,
                top: 50 + e.y * (height - 110),
                child: GestureDetector(
                  onTap: () => _tapEnt(e),
                  child: Text(e.emoji, style: const TextStyle(fontSize: 56)),
                ),
              ),
          if (_game == 3)
            Positioned(
              left: _ballX * size.width - 36,
              top: 50 + _ballY * (height - 140),
              child: GestureDetector(
                onTap: () {
                  _ballVy = -0.85;
                  _ballVx = (_rand.nextDouble() - 0.5) * 0.7;
                  _score++;
                  _playSound('boing');
                  setState(() {});
                },
                child: const Text('🏀', style: TextStyle(fontSize: 68)),
              ),
            ),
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
                          color: _matched.contains(i)
                              ? Colors.green.shade200
                              : (_flipped.contains(i)
                                  ? Colors.white
                                  : Colors.deepOrange.shade300),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _flipped.contains(i) || _matched.contains(i)
                              ? ['🐟', '🎈', '⭐', '🍰', '🌈', '🐾'][_cards[i]]
                              : '❓',
                          style: const TextStyle(fontSize: 44),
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
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 26,
                      child: Container(height: 6, color: Colors.brown.shade300),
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
                      bottom: 30,
                      child:
                          const Text('🌵', style: TextStyle(fontSize: 54)),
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
