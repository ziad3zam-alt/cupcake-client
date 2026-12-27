import 'package:flutter/material.dart';

/// Cream and gold identity, taken from the reference the user pointed at.
/// Light, warm, dense. His purple survives as an accent only.
class C {
  C._();
  static const bg = Color(0xFFFBF7EE);
  static const surface = Color(0xFFFFFFFF);
  static const cream = Color(0xFFF7EFDC);
  static const gold = Color(0xFFE4C580);
  static const goldDeep = Color(0xFFB9902F);
  static const ink = Color(0xFF2A241C);
  static const muted = Color(0xFF8A8072);
  static const line = Color(0xFFEDE2CC);
  static const purple = Color(0xFFB85AC8);
  static const green = Color(0xFF7FD1A6);
  static const greenDeep = Color(0xFF2F7A55);
  static const danger = Color(0xFFD2584F);
}

ThemeData creamTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: C.gold,
    brightness: Brightness.light,
    primary: C.goldDeep,
    secondary: C.purple,
    surface: C.surface,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: C.bg,
    appBarTheme: const AppBarTheme(backgroundColor: C.bg, foregroundColor: C.ink, elevation: 0, centerTitle: false),
    cardTheme: CardThemeData(
      color: C.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: C.line)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      hintStyle: const TextStyle(color: C.muted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.goldDeep, width: 1.4)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: C.gold,
        foregroundColor: const Color(0xFF3A2C12),
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: C.goldDeep)),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.ink,
      contentTextStyle: const TextStyle(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dividerTheme: const DividerThemeData(color: C.line, thickness: 1),
  );
}

/// White card with the warm hairline every block in the reference has.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.margin = EdgeInsets.zero, this.color, this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? C.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: C.line),
      ),
      child: child,
    );
    if (onTap == null) return box;
    return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(18), child: box);
  }
}

/// Gold pill used for balances and small counts.
class GoldPill extends StatelessWidget {
  const GoldPill({super.key, required this.text, this.icon = Icons.monetization_on_rounded});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: C.cream,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: C.gold),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 15, color: C.goldDeep),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(color: C.ink, fontWeight: FontWeight.w800, fontSize: 12)),
        ]),
      );
}

/// One of the four rounded quick actions on the profile/home header.
class QuickTile extends StatelessWidget {
  const QuickTile({super.key, required this.icon, required this.label, required this.tint, this.onTap});
  final IconData icon;
  final String label;
  final Color tint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            decoration: BoxDecoration(
              color: C.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: C.line),
            ),
            child: Column(children: [
              Container(
                width: 42, height: 42,
                decoration: BoxDecoration(color: tint.withValues(alpha: .18), borderRadius: BorderRadius.circular(13)),
                child: Icon(icon, color: tint, size: 22),
              ),
              const SizedBox(height: 8),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: C.ink)),
            ]),
          ),
        ),
      );
}

/// Stat column: big number, small label underneath.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.value, required this.label, this.accent});
  final String value;
  final String label;
  final Color? accent;

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(value, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: accent ?? C.ink)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, color: C.muted, fontWeight: FontWeight.w600)),
      ]);
}

/// Cover art placeholder: a warm gradient with the room's initial, used until a
/// room has a real cover URL. Nothing is ever taken from another app.
class RoomCover extends StatelessWidget {
  const RoomCover({super.key, required this.seed, this.url, this.size = 84, this.radius = 16});
  final String seed;
  final String? url;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final palettes = [
      [const Color(0xFFF3D9A4), const Color(0xFFE0B36A)],
      [const Color(0xFFD9E7F5), const Color(0xFF9DBBD8)],
      [const Color(0xFFE7DCF5), const Color(0xFFB79BD8)],
      [const Color(0xFFD8EFE3), const Color(0xFF9CCFB6)],
    ];
    final p = palettes[seed.hashCode.abs() % palettes.length];
    final trimmed = seed.trim();
    final initial = trimmed.isEmpty ? 'ك' : trimmed.substring(0, 1);
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(colors: p, begin: Alignment.topLeft, end: Alignment.bottomRight),
        image: (url != null && url!.isNotEmpty) ? DecorationImage(image: NetworkImage(url!), fit: BoxFit.cover) : null,
      ),
      alignment: Alignment.center,
      child: (url != null && url!.isNotEmpty)
          ? null
          : Text(initial, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF6B5426))),
    );
  }
}

/// Round floating bar at the bottom of every main screen.
class BottomPillBar extends StatelessWidget {
  const BottomPillBar({super.key, required this.index, required this.onSelect, this.badgeCount = 0});
  final int index;
  final ValueChanged<int> onSelect;
  final int badgeCount;

  static const _icons = [Icons.home_rounded, Icons.forum_rounded, Icons.explore_rounded, Icons.person_rounded];

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: C.surface,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: C.line),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(_icons.length, (i) {
            final active = i == index;
            return InkWell(
              onTap: () => onSelect(i),
              borderRadius: BorderRadius.circular(24),
              child: Stack(clipBehavior: Clip.none, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  decoration: BoxDecoration(
                    color: active ? C.cream : Colors.transparent,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Icon(_icons[i], size: 24, color: active ? C.goldDeep : C.muted),
                ),
                if (i == 1 && badgeCount > 0)
                  Positioned(
                    top: -2, right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(color: C.danger, borderRadius: BorderRadius.circular(20)),
                      child: Text('$badgeCount', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900)),
                    ),
                  ),
              ]),
            );
          }),
        ),
      );
}
