import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'cream.dart';

/// Profile frames: a cosmetic ring drawn around an avatar.
///
/// The old Cupcake build had no frame system at all - "Profile frame" was only a
/// VIP perk label in the features screen - so there was nothing to recover from
/// it. These are new, drawn in the cream and gold identity, and the ids and
/// prices here are mirrored in the worker, which is what actually charges coins.
enum FrameKind { ring, doubleRing, crown, sparkle, petals, neon, royal }

class FrameSpec {
  final String id;
  final String name;
  final int price;
  final List<Color> colors;
  final FrameKind kind;
  final double thickness;
  const FrameSpec(this.id, this.name, this.price, this.colors, this.kind, {this.thickness = .035});
}

const List<FrameSpec> kFrames = [
  FrameSpec('none', 'من غير إطار', 0, [C.line, C.line], FrameKind.ring),
  FrameSpec('gold', 'ذهبي كلاسيك', 0, [C.gold, C.goldDeep], FrameKind.ring),
  FrameSpec('rose', 'وردي هادي', 600, [Color(0xFFE9A6B6), Color(0xFFC9738C)], FrameKind.doubleRing),
  FrameSpec('sakura', 'ساكورا', 1200, [Color(0xFFF2B8C6), Color(0xFFB97A8E)], FrameKind.petals),
  FrameSpec('sparkle', 'لمعة', 2000, [C.gold, Color(0xFFF6E7BE)], FrameKind.sparkle),
  FrameSpec('neon', 'نيون', 3000, [Color(0xFF8FD3E8), Color(0xFF5B9ECF)], FrameKind.neon),
  FrameSpec('royal', 'ملكي', 4500, [C.goldDeep, Color(0xFF8C6A2A)], FrameKind.royal),
  FrameSpec('crown', 'تاج', 6000, [C.gold, C.goldDeep], FrameKind.crown),
];

FrameSpec? frameById(String? id) {
  if (id == null || id.isEmpty || id == 'none') return null;
  for (final f in kFrames) {
    if (f.id == id) return f;
  }
  return null;
}

FrameSpec specOrDefault(String id) => frameById(id) ?? kFrames.firstWhere((f) => f.id == 'gold');

class FramePainter extends CustomPainter {
  final FrameSpec spec;
  const FramePainter(this.spec);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final stroke = size.width * spec.thickness;
    final r = size.width / 2 - stroke / 2;
    final rect = Rect.fromCircle(center: center, radius: r);
    final sweep = SweepGradient(colors: [spec.colors.first, spec.colors.last, spec.colors.first]);

    Paint ring(double width, {double radius = 0}) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = sweep.createShader(Rect.fromCircle(center: center, radius: r + radius));

    switch (spec.kind) {
      case FrameKind.ring:
        canvas.drawCircle(center, r, ring(stroke));
        break;
      case FrameKind.doubleRing:
        canvas.drawCircle(center, r, ring(stroke));
        canvas.drawCircle(center, r - stroke * 2.4, ring(stroke * .45));
        break;
      case FrameKind.neon:
        final glow = ring(stroke)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, stroke * 1.6);
        canvas.drawCircle(center, r, glow);
        canvas.drawCircle(center, r, ring(stroke * .8));
        break;
      case FrameKind.petals:
        canvas.drawCircle(center, r, ring(stroke * .8));
        final petal = Paint()..color = spec.colors.first;
        for (var i = 0; i < 10; i++) {
          final a = i * math.pi / 5;
          canvas.drawCircle(center + Offset(math.cos(a), math.sin(a)) * r, stroke * .85, petal);
        }
        break;
      case FrameKind.sparkle:
        canvas.drawCircle(center, r, ring(stroke));
        final sparkle = Paint()..color = spec.colors.last;
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4 + math.pi / 8;
          final p = center + Offset(math.cos(a), math.sin(a)) * r;
          final path = Path()
            ..moveTo(p.dx, p.dy - stroke * 1.7)
            ..lineTo(p.dx + stroke * .8, p.dy)
            ..lineTo(p.dx, p.dy + stroke * 1.7)
            ..lineTo(p.dx - stroke * .8, p.dy)
            ..close();
          canvas.drawPath(path, sparkle);
        }
        break;
      case FrameKind.royal:
        canvas.drawCircle(center, r, ring(stroke * 1.5));
        canvas.drawCircle(center, r - stroke * 2.6, ring(stroke * .5));
        final gem = Paint()..color = spec.colors.last;
        for (var i = 0; i < 4; i++) {
          final a = i * math.pi / 2;
          canvas.drawCircle(center + Offset(math.cos(a), math.sin(a)) * r, stroke * 1.1, gem);
        }
        break;
      case FrameKind.crown:
        canvas.drawCircle(center, r, ring(stroke));
        final crown = Paint()..color = spec.colors.first;
        final top = center.dy - r;
        final w = size.width * .17;
        final path = Path()
          ..moveTo(center.dx - w, top - stroke * .4)
          ..lineTo(center.dx - w * .5, top - w * .95)
          ..lineTo(center.dx, top - stroke * .4)
          ..lineTo(center.dx + w * .5, top - w * .95)
          ..lineTo(center.dx + w, top - stroke * .4)
          ..close();
        canvas.drawPath(path, crown);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant FramePainter old) => old.spec.id != spec.id;
}
