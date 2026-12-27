import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'theme/cream.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/api.dart';

// The app is Arabic RTL from here on. These names are kept so the screens that
// have not been converted yet still compile; they now carry the cream palette.
const cupcakeInk = C.ink;
const cupcakeBerry = C.purple;
const cupcakePink = C.goldDeep;
const cupcakeLilac = C.purple;
const cupcakeGold = C.goldDeep;
const cupcakeBg = C.bg;
const cupcakePanel = C.surface;
const cupcakePanelDeep = C.cream;
const cupcakeLine = C.line;
const cupcakeMuted = C.muted;

void main() => runApp(const CupcakeApp());

class CupcakeApp extends StatelessWidget {
  const CupcakeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cupcake',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: creamTheme(),
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child ?? const SizedBox.shrink()),
      home: const StartScreen(),
    );
  }
}

/// Where the app opens.
///
/// Read the stored token, ask the server who it belongs to, and go straight to
/// home when the server answers. Anything else - no token, an expired token,
/// the server unreachable - lands on the login screen.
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
    return const Scaffold(body: Center(child: CircularProgressIndicator(color: C.goldDeep)));
  }
}
