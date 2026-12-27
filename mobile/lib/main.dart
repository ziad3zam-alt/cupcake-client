import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/api.dart';

// v21 design identity, taken from Ziad's own design kit: dark aubergine ground,
// berry and pink for action, gold for hosts and VIP. Every screen reads these
// names, so the whole app moves together when one of them changes.
const cupcakeInk = Color(0xFFF8F1FC);
const cupcakeBerry = Color(0xFFB85AC8);
const cupcakePink = Color(0xFFFF8FC7);
const cupcakeLilac = Color(0xFF9068EE);
const cupcakeGold = Color(0xFFF3C879);
const cupcakeBg = Color(0xFF171321);
const cupcakePanel = Color(0xFF251D34);
const cupcakePanelDeep = Color(0xFF1E1729);
const cupcakeLine = Color(0xFF3B2D4C);
const cupcakeMuted = Color(0xFFB7A8C1);

void main() => runApp(const CupcakeApp());

class CupcakeApp extends StatelessWidget {
  const CupcakeApp({super.key});

  @override
  Widget build(BuildContext context) {
    const text = cupcakeInk;
    final scheme = ColorScheme.fromSeed(
      seedColor: cupcakeBerry,
      brightness: Brightness.dark,
      primary: cupcakeBerry,
      secondary: cupcakePink,
      surface: cupcakePanel,
    );
    return MaterialApp(
      title: 'Cupcake',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: scheme,
        scaffoldBackgroundColor: cupcakeBg,
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(backgroundColor: cupcakeBg, foregroundColor: text, elevation: 0, centerTitle: false),
        cardTheme: CardThemeData(
          color: cupcakePanel,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: cupcakeLine)),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF30253F),
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          hintStyle: const TextStyle(color: cupcakeMuted),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: cupcakePink, width: 1.4)),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: cupcakeBerry,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            textStyle: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: const Color(0xFF21192E),
          indicatorColor: cupcakeBerry.withOpacity(.25),
          labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF3A2B49),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      home: const StartScreen(),
    );
  }
}

/// Where the app opens.
///
/// The app used to always open on the login screen, so reloading the page (or
/// opening the home-screen icon on a phone) asked for the password again even
/// though the token was still stored. Now: read the stored token, ask the
/// server who it belongs to, and go straight to home when the server answers.
/// Anything else - no token, an expired token, the server unreachable - lands
/// on the login screen exactly as before.
class StartScreen extends StatefulWidget {
  const StartScreen({super.key});
  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  Widget? _next;

  @override
  void initState() {
    super.initState();
    restore();
  }

  Future<void> restore() async {
    Widget next = const LoginScreen();
    try {
      final token = await Api.token();
      if (token != null && token.isNotEmpty) {
        // Store it back unquoted so every later request sends a clean header.
        await Api.saveToken(token);
        await Api.request('/api/me', auth: true);
        next = const HomeScreen();
      }
    } catch (_) {
      // Stored token no longer works (or the server is unreachable): log in.
    }
    if (!mounted) return;
    setState(() => _next = next);
  }

  @override
  Widget build(BuildContext context) {
    final next = _next;
    if (next != null) return next;
    return const Scaffold(body: Center(child: CircularProgressIndicator(color: cupcakeBerry)));
  }
}
