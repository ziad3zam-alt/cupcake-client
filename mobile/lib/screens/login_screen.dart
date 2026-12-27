import 'package:flutter/material.dart';
import '../main.dart';
import '../services/api.dart';
import 'home_screen.dart';

/// Sign in and create an account.
///
/// His v14 login screen only signed in, and it came with a demo account typed
/// into the fields. The live app he uses has signup (500 welcome coins), so
/// without this screen nobody new could ever get in.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final username = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  bool register = false;
  bool loading = false;
  bool obscure = true;
  String? error;

  Future<void> submit() async {
    FocusScope.of(context).unfocus();
    setState(() { loading = true; error = null; });
    try {
      final path = register ? '/api/auth/register' : '/api/auth/login';
      final body = register
          ? {'username': username.text.trim(), 'email': email.text.trim(), 'password': password.text}
          : {'email': email.text.trim(), 'password': password.text};
      final result = await Api.request(path, method: 'POST', body: body);
      await Api.saveToken(result['token']);
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
    } catch (e) {
      if (mounted) setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() { username.dispose(); email.dispose(); password.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        Positioned(top: -95, right: -75, child: _bubble(240, cupcakeBerry)),
        Positioned(bottom: -120, left: -85, child: _bubble(270, cupcakeLilac)),
        SafeArea(child: Center(child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(25, 28, 25, 28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(child: Container(
              width: 104, height: 104,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [cupcakePink, cupcakeLilac], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(34),
                boxShadow: [BoxShadow(color: cupcakeBerry.withOpacity(.35), blurRadius: 30, offset: const Offset(0, 14))],
              ),
              child: const Icon(Icons.cake_rounded, color: Colors.white, size: 58),
            )),
            const SizedBox(height: 20),
            const Text('Cupcake', textAlign: TextAlign.center, style: TextStyle(fontSize: 38, fontWeight: FontWeight.w900, color: cupcakeInk, letterSpacing: -.8)),
            const SizedBox(height: 7),
            const Text('Your voice. Your people. Your happy place.', textAlign: TextAlign.center, style: TextStyle(color: cupcakePink, fontSize: 14)),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xFF251D34),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Colors.white24),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(child: _tab('Sign in', !register, () => setState(() { register = false; error = null; }))),
                  const SizedBox(width: 8),
                  Expanded(child: _tab('Create account', register, () => setState(() { register = true; error = null; }))),
                ]),
                const SizedBox(height: 18),
                if (register) ...[
                  TextField(controller: username, decoration: const InputDecoration(labelText: 'Username', hintText: '3-24 letters, numbers or _', prefixIcon: Icon(Icons.alternate_email_rounded))),
                  const SizedBox(height: 13),
                ],
                TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.mail_outline_rounded))),
                const SizedBox(height: 13),
                TextField(controller: password, obscureText: obscure, onSubmitted: (_) => submit(), decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline_rounded), suffixIcon: IconButton(onPressed: () => setState(() => obscure = !obscure), icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined)))),
                if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: const TextStyle(color: Color(0xFFFF8AB5), fontSize: 13))),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: loading ? null : submit,
                  child: loading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(register ? 'Create my account' : 'Let’s go'),
                ),
              ]),
            ),
            const SizedBox(height: 18),
            Text(
              register ? 'New accounts start with 500 coins to try the gifts.' : 'Tap Create account if you are new here.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ]),
        ))),
      ]),
    );
  }

  Widget _tab(String label, bool active, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? cupcakeBerry.withOpacity(.22) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: active ? cupcakeBerry : Colors.white24),
          ),
          child: Text(label, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: active ? cupcakeInk : Colors.white54)),
        ),
      );

  Widget _bubble(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color.withOpacity(.22), shape: BoxShape.circle),
      );
}
