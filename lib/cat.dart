import 'dart:math' as math;

import 'package:flutter/material.dart';

/// An original cute cat drawn entirely with vector shapes (CustomPainter).
/// No existing character was copied; "Mimi" is designed for this game.
class CatPose {
  const CatPose({
    this.eyeOpen = 1,
    this.mouthOpen = 0,
    this.tailAngle = 0,
    this.bob = 0,
    this.tilt = 0,
    this.squash = 1,
    this.pawRaise = 0,
    this.earWiggle = 0,
    this.sleeping = false,
    this.foam = 0,
    this.hat = -1,
    this.glasses = -1,
    this.bow = -1,
    this.scarf = -1,
  });

  final double eyeOpen; // 0 closed .. 1 open
  final double mouthOpen; // 0 .. 1
  final double tailAngle; // radians sway
  final double bob; // vertical pixels in cat space
  final double tilt; // radians
  final double squash; // vertical scale
  final double pawRaise; // 0 .. 1 right paw up
  final double earWiggle;
  final bool sleeping;
  final double foam; // 0 .. 1 soap foam coverage
  final int hat; // outfit indexes, -1 = none
  final int glasses;
  final int bow;
  final int scarf;
}

class CatPainter extends CustomPainter {
  CatPainter(this.pose);

  final CatPose pose;

  static const Color fur = Color(0xFFF6A94B);
  static const Color furDark = Color(0xFFE08A2E);
  static const Color cream = Color(0xFFFFF1DC);
  static const Color pink = Color(0xFFFF9FB2);
  static const Color stripe = Color(0xFFD97A26);

  @override
  void paint(Canvas canvas, Size size) {
    // Cat space is 300 x 360, scaled to fit.
    final scale = math.min(size.width / 300, size.height / 360);
    canvas.translate(size.width / 2, size.height / 2 + pose.bob * scale);
    canvas.scale(scale, scale * pose.squash);
    canvas.rotate(pose.tilt);
    canvas.translate(-150, -180);

    final furPaint = Paint()..color = fur;
    final creamPaint = Paint()..color = cream;
    final stripePaint = Paint()
      ..color = stripe
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;

    // ---- tail (behind body), wagging
    canvas.save();
    canvas.translate(228, 300);
    canvas.rotate(pose.tailAngle);
    final tail = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(58, -8, 62, -78)
      ..quadraticBezierTo(64, -112, 42, -118)
      ..quadraticBezierTo(24, -122, 26, -88)
      ..quadraticBezierTo(28, -44, -6, -26)
      ..close();
    canvas.drawPath(tail, furPaint);
    canvas.drawArc(const Rect.fromLTWH(30, -118, 34, 30), 0.4, 2.2, false,
        stripePaint);
    canvas.restore();

    // ---- feet
    for (final dx in [-52.0, 52.0]) {
      canvas.drawOval(
          Rect.fromCenter(center: Offset(150 + dx, 338), width: 62, height: 30),
          furPaint);
      for (var i = -1; i <= 1; i++) {
        canvas.drawCircle(Offset(150 + dx + i * 15, 336), 5,
            Paint()..color = pink);
      }
    }

    // ---- body
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(150, 268), width: 168, height: 152),
        furPaint);
    // belly
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(150, 288), width: 104, height: 108),
        creamPaint);
    // body stripes
    for (final y in [232.0, 254.0]) {
      canvas.drawArc(Rect.fromLTWH(70, y - 16, 44, 32), 2.6, 1.1, false,
          stripePaint);
      canvas.drawArc(Rect.fromLTWH(186, y - 16, 44, 32), -0.5, 1.1, false,
          stripePaint);
    }

    // ---- arms / paws
    // left paw resting on belly
    canvas.save();
    canvas.translate(82, 252);
    canvas.rotate(0.7);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-14, 0, 28, 66), const Radius.circular(14)),
        furPaint);
    canvas.drawCircle(const Offset(0, 62), 15, furPaint);
    canvas.restore();
    // right paw, can raise for a high five
    canvas.save();
    canvas.translate(218, 252);
    canvas.rotate(-0.7 - pose.pawRaise * 1.9);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-14, 0, 28, 66), const Radius.circular(14)),
        furPaint);
    canvas.drawCircle(const Offset(0, 62), 16, furPaint);
    canvas.drawCircle(const Offset(0, 64), 7, Paint()..color = pink);
    for (var i = -1; i <= 1; i++) {
      canvas.drawCircle(Offset(i * 10, 52), 4.5, Paint()..color = pink);
    }
    canvas.restore();

    // ---- scarf (under head)
    if (pose.scarf >= 0) {
      final colors = [Colors.red, Colors.teal, Colors.purple, Colors.blue];
      final p = Paint()..color = colors[pose.scarf % colors.length];
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(88, 196, 124, 30), const Radius.circular(15)),
          p);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(178, 218, 30, 58), const Radius.circular(10)),
          p);
    }

    // ---- ears
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(150 + side * 72, 78);
      canvas.rotate(side * (0.18 + pose.earWiggle));
      final ear = Path()
        ..moveTo(-34, 26)
        ..quadraticBezierTo(-30, -34, 2, -52)
        ..quadraticBezierTo(30, -30, 32, 28)
        ..close();
      canvas.drawPath(ear, furPaint);
      final inner = Path()
        ..moveTo(-18, 16)
        ..quadraticBezierTo(-15, -20, 2, -34)
        ..quadraticBezierTo(17, -18, 18, 18)
        ..close();
      canvas.drawPath(inner, Paint()..color = pink);
      canvas.restore();
    }

    // ---- head
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(150, 128), width: 196, height: 168),
        furPaint);
    // muzzle
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(150, 162), width: 104, height: 72),
        creamPaint);
    // forehead stripes
    for (final dx in [-26.0, 0.0, 26.0]) {
      canvas.drawLine(Offset(150 + dx, 52), Offset(150 + dx, 74), stripePaint);
    }
    // cheeks
    for (final dx in [-70.0, 70.0]) {
      canvas.drawOval(
          Rect.fromCenter(center: Offset(150 + dx, 156), width: 36, height: 22),
          Paint()..color = pink.withValues(alpha: 0.65));
    }

    // ---- eyes
    final open = pose.sleeping ? 0.0 : pose.eyeOpen.clamp(0.0, 1.0);
    for (final dx in [-42.0, 42.0]) {
      final center = Offset(150 + dx, 122);
      if (open < 0.15) {
        // happy closed eye arc
        canvas.drawArc(
            Rect.fromCenter(center: center, width: 34, height: 24),
            pose.sleeping ? 0.15 : 3.3,
            pose.sleeping ? 2.8 : 2.7,
            false,
            Paint()
              ..color = const Color(0xFF4A2C14)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5
              ..strokeCap = StrokeCap.round);
      } else {
        canvas.drawOval(
            Rect.fromCenter(
                center: center, width: 32, height: 38 * open + 4),
            Paint()..color = Colors.white);
        canvas.drawOval(
            Rect.fromCenter(
                center: center, width: 20, height: 28 * open + 3),
            Paint()..color = const Color(0xFF2E7D5B));
        canvas.drawOval(
            Rect.fromCenter(
                center: center, width: 10, height: 18 * open + 2),
            Paint()..color = const Color(0xFF201408));
        canvas.drawCircle(center + const Offset(-4, -6), 4,
            Paint()..color = Colors.white);
      }
    }

    // ---- nose and mouth
    final nose = Path()
      ..moveTo(138, 150)
      ..quadraticBezierTo(150, 142, 162, 150)
      ..quadraticBezierTo(158, 162, 150, 163)
      ..quadraticBezierTo(142, 162, 138, 150)
      ..close();
    canvas.drawPath(nose, Paint()..color = const Color(0xFFFF7D9C));
    final mouthH = 6 + pose.mouthOpen.clamp(0.0, 1.0) * 30;
    if (pose.mouthOpen > 0.08) {
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(150, 168 + mouthH / 2), width: 34, height: mouthH),
          Paint()..color = const Color(0xFF8E2F3C));
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(150, 176 + mouthH / 2), width: 20, height: mouthH * 0.45),
          Paint()..color = const Color(0xFFFF8FA3));
    } else {
      final mouthPaint = Paint()
        ..color = const Color(0xFF8A4B1F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(const Rect.fromLTWH(128, 158, 22, 18), 0.2, 2.2, false,
          mouthPaint);
      canvas.drawArc(const Rect.fromLTWH(150, 158, 22, 18), 0.7, 2.2, false,
          mouthPaint);
    }

    // ---- whiskers
    final whisker = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 3; i++) {
        final y = 152.0 + i * 11;
        canvas.drawLine(Offset(150 + side * 52, y),
            Offset(150 + side * 108, y - 8 + i * 8), whisker);
      }
    }

    // ---- soap foam
    if (pose.foam > 0) {
      final foamPaint = Paint()..color = Colors.white.withValues(alpha: 0.92);
      final bubbles = <Offset>[
        const Offset(96, 66), const Offset(132, 46), const Offset(172, 50),
        const Offset(206, 76), const Offset(76, 120), const Offset(228, 128),
        const Offset(104, 216), const Offset(196, 220), const Offset(150, 240),
        const Offset(88, 282), const Offset(214, 286), const Offset(150, 316),
      ];
      final count = (bubbles.length * pose.foam).round();
      for (var i = 0; i < count; i++) {
        canvas.drawCircle(bubbles[i], 17 - (i % 3) * 3, foamPaint);
        canvas.drawCircle(bubbles[i] + const Offset(-5, -5), 5,
            Paint()..color = const Color(0xFFD6F2FF));
      }
    }

    // ---- outfit: glasses
    if (pose.glasses >= 0) {
      final colors = [Colors.black, Colors.red, Colors.blue, Colors.purple];
      final p = Paint()
        ..color = colors[pose.glasses % colors.length]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6;
      canvas.drawCircle(const Offset(108, 122), 27, p);
      canvas.drawCircle(const Offset(192, 122), 27, p);
      canvas.drawLine(const Offset(135, 118), const Offset(165, 118), p);
      canvas.drawLine(const Offset(81, 116), const Offset(56, 108), p);
      canvas.drawLine(const Offset(219, 116), const Offset(244, 108), p);
    }

    // ---- outfit: bow on ear
    if (pose.bow >= 0) {
      final colors = [Colors.pink, Colors.red, Colors.cyan, Colors.amber];
      final p = Paint()..color = colors[pose.bow % colors.length];
      canvas.save();
      canvas.translate(222, 52);
      canvas.rotate(0.35);
      canvas.drawOval(
          Rect.fromCenter(center: const Offset(-18, 0), width: 38, height: 26), p);
      canvas.drawOval(
          Rect.fromCenter(center: const Offset(18, 0), width: 38, height: 26), p);
      canvas.drawCircle(Offset.zero, 9, Paint()..color = Colors.white);
      canvas.restore();
    }

    // ---- outfit: hat
    if (pose.hat >= 0) {
      switch (pose.hat % 4) {
        case 0: // party cone
          final cone = Path()
            ..moveTo(116, 62)
            ..lineTo(150, -18)
            ..lineTo(184, 62)
            ..close();
          canvas.drawPath(cone, Paint()..color = Colors.deepPurple);
          canvas.drawCircle(const Offset(150, -20), 12,
              Paint()..color = Colors.amber);
          canvas.drawOval(
              Rect.fromCenter(
                  center: const Offset(150, 64), width: 76, height: 16),
              Paint()..color = Colors.pink);
          break;
        case 1: // cap
          canvas.drawArc(const Rect.fromLTWH(92, 6, 116, 92), 3.14, 3.14,
              true, Paint()..color = Colors.blue);
          canvas.drawOval(
              Rect.fromCenter(
                  center: const Offset(196, 56), width: 74, height: 16),
              Paint()..color = Colors.blue.shade800);
          break;
        case 2: // crown
          final crown = Path()
            ..moveTo(104, 66)
            ..lineTo(104, 22)
            ..lineTo(128, 44)
            ..lineTo(150, 12)
            ..lineTo(172, 44)
            ..lineTo(196, 22)
            ..lineTo(196, 66)
            ..close();
          canvas.drawPath(crown, Paint()..color = Colors.amber);
          for (final dx in [-28.0, 0.0, 28.0]) {
            canvas.drawCircle(Offset(150 + dx, 54), 6,
                Paint()..color = Colors.red);
          }
          break;
        default: // flower hat
          canvas.drawOval(
              Rect.fromCenter(
                  center: const Offset(150, 58), width: 150, height: 26),
              Paint()..color = const Color(0xFFFFE082));
          canvas.drawArc(const Rect.fromLTWH(104, 8, 92, 76), 3.14, 3.14,
              true, Paint()..color = const Color(0xFFFFE082));
          for (var i = 0; i < 5; i++) {
            final a = i * math.pi * 2 / 5;
            canvas.drawCircle(
                Offset(196 + math.cos(a) * 11, 40 + math.sin(a) * 11), 8,
                Paint()..color = Colors.pink);
          }
          canvas.drawCircle(const Offset(196, 40), 7,
              Paint()..color = Colors.amber);
      }
    }

  }

  @override
  bool shouldRepaint(CatPainter oldDelegate) => true;
}
