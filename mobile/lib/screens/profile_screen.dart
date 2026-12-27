import 'package:flutter/material.dart';
import '../main.dart';
import '../services/api.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final displayName = TextEditingController();
  final bio = TextEditingController();
  final avatarUrl = TextEditingController();
  Map<String, dynamic>? me;
  bool loading = true, saving = false;
  String? error;

  @override
  void initState() { super.initState(); load(); }
  @override
  void dispose() { displayName.dispose(); bio.dispose(); avatarUrl.dispose(); super.dispose(); }

  Future<void> load() async {
    try {
      final data = await Api.request('/api/me', auth: true) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() { me = data; displayName.text = (data['displayName'] ?? data['username'] ?? '').toString(); bio.text = (data['bio'] ?? '').toString(); avatarUrl.text = (data['avatarUrl'] ?? '').toString(); loading = false; });
    } catch (e) { if (mounted) setState(() { error = e.toString(); loading = false; }); }
  }

  Future<void> save() async {
    if (displayName.text.trim().length < 2) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name must contain at least 2 characters'))); return; }
    setState(() => saving = true);
    try {
      final url = avatarUrl.text.trim();
      final data = await Api.request('/api/me/profile', method: 'PATCH', auth: true, body: {
        'displayName': displayName.text.trim(), 'bio': bio.text.trim(), 'avatarUrl': url.isEmpty ? null : url,
      });
      if (!mounted) return;
      setState(() { me = data as Map<String, dynamic>; saving = false; });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated successfully')));
    } catch (e) { if (mounted) { setState(() => saving = false); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); } }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('My profile')),
    body: loading
        ? const Center(child: CircularProgressIndicator(color: cupcakePink))
        : error != null
            ? Center(child: Text(error!, style: const TextStyle(color: cupcakeMuted)))
            : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 26), children: [
                _cover(),
                const SizedBox(height: 20),
                _fieldLabel('Display name'),
                TextField(controller: displayName, maxLength: 32, decoration: const InputDecoration(hintText: 'How your name shows in rooms', prefixIcon: Icon(Icons.badge_outlined))),
                const SizedBox(height: 6),
                _fieldLabel('About me'),
                TextField(controller: bio, maxLength: 160, maxLines: 3, decoration: const InputDecoration(hintText: 'Tell everyone a little about yourself', prefixIcon: Icon(Icons.edit_note_rounded))),
                const SizedBox(height: 6),
                _fieldLabel('Profile photo URL'),
                TextField(controller: avatarUrl, decoration: const InputDecoration(hintText: 'https://...', prefixIcon: Icon(Icons.image_outlined))),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: saving ? null : save,
                  child: saving
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Save profile'),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: cupcakePanel, borderRadius: BorderRadius.circular(18), border: Border.all(color: cupcakeLine)),
                  child: const Row(children: [
                    Icon(Icons.lock_outline_rounded, color: cupcakeMuted, size: 17),
                    SizedBox(width: 10),
                    Expanded(child: Text('Your username and email are account identifiers and cannot be changed from this screen.', style: TextStyle(color: cupcakeMuted, fontSize: 11, height: 1.5))),
                  ]),
                ),
              ]),
  );

  Widget _cover() {
    final avatar = (me?['avatarUrl'] ?? '').toString();
    final name = (me?['displayName'] ?? '').toString().trim();
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(colors: [Color(0xFF47254F), Color(0xFF6B3D72), Color(0xFF242044)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        border: Border.all(color: Colors.white.withOpacity(.10)),
        boxShadow: [BoxShadow(color: cupcakeBerry.withOpacity(.18), blurRadius: 22, offset: const Offset(0, 10))],
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: cupcakeGold, width: 2)),
          child: CircleAvatar(
            radius: 34,
            backgroundColor: const Color(0xFF3A2450),
            backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
            child: avatar.isEmpty ? const Icon(Icons.person_rounded, size: 34, color: cupcakePink) : null,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name.isEmpty ? '@${me?['username'] ?? ''}' : name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Text('@${me?['username'] ?? ''}', style: const TextStyle(color: Color(0xFFD4C5DB), fontSize: 11)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF6F4B9A), Color(0xFFBD8A4E)]), borderRadius: BorderRadius.circular(20)),
            child: const Text('♛ CUPCAKE MEMBER', style: TextStyle(color: Color(0xFFFFE9B9), fontSize: 8.5, fontWeight: FontWeight.w900, letterSpacing: .8)),
          ),
        ])),
      ]),
    );
  }

  Widget _fieldLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6, left: 2),
    child: Text(text, style: const TextStyle(color: cupcakeMuted, fontSize: 10.5, fontWeight: FontWeight.w900, letterSpacing: .8)),
  );
}
