import 'package:flutter/material.dart';
import '../l10n/s.dart';
import '../theme/cream.dart';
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
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 84, height: 84,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [C.gold, Color(0xFFEED9A8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [BoxShadow(color: C.gold.withValues(alpha: .45), blurRadius: 26, offset: const Offset(0, 10))],
                ),
                child: const Icon(Icons.cake_rounded, color: Color(0xFF6B4A12), size: 42),
              ),
              const SizedBox(height: 16),
              const Text(S.appName, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: C.ink, letterSpacing: -.5)),
              const SizedBox(height: 6),
              const Text(S.tagline, textAlign: TextAlign.center, style: TextStyle(color: C.goldDeep, fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 22),
              Panel(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  Row(children: [
                    Expanded(child: _tab(S.signIn, !register, () => setState(() { register = false; error = null; }))),
                    const SizedBox(width: 8),
                    Expanded(child: _tab(S.createAccount, register, () => setState(() { register = true; error = null; }))),
                  ]),
                  const SizedBox(height: 16),
                  if (register) ...[
                    TextField(
                      controller: username,
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(labelText: S.username, prefixIcon: Icon(Icons.alternate_email_rounded)),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(labelText: S.email, prefixIcon: Icon(Icons.mail_outline_rounded)),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: password,
                    obscureText: obscure,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      labelText: S.password,
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => obscure = !obscure),
                        icon: Icon(obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 19),
                      ),
                    ),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: C.danger, fontSize: 12)),
                    ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: loading ? null : submit,
                      child: loading
                          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF6B4A12)))
                          : Text(register ? S.createMyAccount : S.letsGo),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 14),
              Text(
                register ? S.newAccountHint : 'لو أول مرة، اعمل حساب جديد من فوق.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: C.muted, fontSize: 11.5),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _tab(String label, bool active, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: active ? C.cream : C.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? C.gold : C.line),
          ),
          child: Text(label, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: active ? C.goldDeep : C.muted)),
        ),
      );
}
