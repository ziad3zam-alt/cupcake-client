import 'package:flutter/material.dart';

/// The look Ziad drew himself in Cupcake_UI_Flutter_v7.
/// Not wired by default: the screens in lib/screens were written against the
/// light palette in main.dart, and nobody has been able to run a build to
/// check a dark pass. To switch, see the note at the top of main.dart.
const v7Bg = Color(0xFF160526);
const v7Panel = Color(0xFF2B1046);
const v7PanelDeep = Color(0xFF220D37);
const v7Pink = Color(0xFFFF38C8);
const v7Purple = Color(0xFF9B45FF);
const v7Gold = Color(0xFFFFC857);
const v7CardTop = Color(0xFF42116D);
const v7CardBottom = Color(0xFF28103F);

ThemeData cupcakeThemeV7() {
  final scheme = ColorScheme.fromSeed(
    seedColor: v7Pink,
    primary: v7Pink,
    secondary: v7Purple,
    surface: v7Panel,
    brightness: Brightness.dark,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: v7Bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: v7Bg,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: v7Panel,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
      hintStyle: const TextStyle(color: Colors.white54),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: const BorderSide(color: v7Pink, width: 1.5)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: v7Pink,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xFF210D36),
      indicatorColor: v7Pink.withOpacity(.22),
      labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
    ),
  );
}

/// The rounded, gradient card from v7.
class GlowCard extends StatelessWidget {
  const GlowCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(14)});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(colors: [v7CardTop, v7CardBottom]),
          border: Border.all(color: Colors.white24),
        ),
        child: child,
      ),
    );
  }
}

/// The gold coin pill from v7.
class CoinPill extends StatelessWidget {
  const CoinPill(this.value, {super.key});
  final String value;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF4A2A5F),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: v7Gold.withOpacity(.5)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.monetization_on, color: v7Gold, size: 17),
          const SizedBox(width: 5),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ]),
      );
}
