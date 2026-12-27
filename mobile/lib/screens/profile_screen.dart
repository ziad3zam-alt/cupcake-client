import 'package:flutter/material.dart';
import '../l10n/s.dart';
import '../theme/cream.dart';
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
    if (displayName.text.trim().length < 2) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الاسم لازم يكون حرفين على الأقل'))); return; }
    setState(() => saving = true);
    try {
      final url = avatarUrl.text.trim();
      final data = await Api.request('/api/me/profile', method: 'PATCH', auth: true, body: {
        'displayName': displayName.text.trim(), 'bio': bio.text.trim(), 'avatarUrl': url.isEmpty ? null : url,
      });
      if (!mounted) return;
      setState(() { me = data as Map<String, dynamic>; saving = false; });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الحساب اتحدث')));
    } catch (e) { if (mounted) { setState(() => saving = false); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); } }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(S.myProfile)),
    body: loading
        ? const Center(child: CircularProgressIndicator(color: C.goldDeep))
        : error != null
            ? Center(child: Text(error!, style: const TextStyle(color: C.muted)))
            : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 26), children: [
                _cover(),
                const SizedBox(height: 18),
                _label(S.displayName),
                TextField(controller: displayName, maxLength: 32, decoration: const InputDecoration(hintText: S.displayNameHint, prefixIcon: Icon(Icons.badge_outlined))),
                const SizedBox(height: 4),
                _label(S.aboutMe),
                TextField(controller: bio, maxLength: 160, maxLines: 3, decoration: const InputDecoration(hintText: S.aboutHint, prefixIcon: Icon(Icons.edit_note_rounded))),
                const SizedBox(height: 4),
                _label(S.photoUrl),
                TextField(controller: avatarUrl, textDirection: TextDirection.ltr, decoration: const InputDecoration(hintText: 'https://...', prefixIcon: Icon(Icons.image_outlined))),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: saving ? null : save,
                    child: saving
                        ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF6B4A12)))
                        : const Text(S.save),
                  ),
                ),
                const SizedBox(height: 16),
                Panel(
                  child: const Row(children: [
                    Icon(Icons.lock_outline_rounded, color: C.muted, size: 17),
                    SizedBox(width: 9),
                    Expanded(child: Text(S.lockedNote, style: TextStyle(color: C.muted, fontSize: 11, height: 1.5))),
                  ]),
                ),
              ]),
  );

  Widget _cover() {
    final avatar = (me?['avatarUrl'] ?? '').toString();
    final name = (me?['displayName'] ?? '').toString().trim();
    final username = (me?['username'] ?? '').toString();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: C.gold),
        gradient: const LinearGradient(colors: [Color(0xFFFBF1DA), Color(0xFFF3E2BE)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.goldDeep, width: 2)),
          child: CircleAvatar(
            radius: 33,
            backgroundColor: C.surface,
            backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
            child: avatar.isEmpty ? Text(name.isEmpty ? 'ك' : name.substring(0, 1), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: C.goldDeep)) : null,
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Text(name.isEmpty ? username : name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.ink, fontSize: 18, fontWeight: FontWeight.w900))),
              const SizedBox(width: 6),
              const Text('🇪🇬', style: TextStyle(fontSize: 14)),
            ]),
            const SizedBox(height: 3),
            Text('@$username', textDirection: TextDirection.ltr, style: const TextStyle(color: C.muted, fontSize: 11)),
            const SizedBox(height: 7),
            Row(children: [
              _chip('ID: ${me?['numericId'] ?? '—'}'),
              const SizedBox(width: 6),
              _chip('VIP ${me?['vipLevel'] ?? 0}'),
            ]),
          ]),
        ),
      ]),
    );
  }

  Widget _chip(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: C.gold)),
        child: Text(text, textDirection: TextDirection.ltr, style: const TextStyle(color: C.goldDeep, fontSize: 10, fontWeight: FontWeight.w800)),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6, right: 2),
        child: Text(text, style: const TextStyle(color: C.muted, fontSize: 11, fontWeight: FontWeight.w800)),
      );
}
