import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import '../l10n/s.dart';
import '../theme/cream.dart';
import '../services/api.dart';
import '../widgets/app_avatar.dart';
import 'frames_screen.dart';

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
  bool loading = true, saving = false, photoBusy = false;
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

  /// Pick a photo from the phone gallery, shrink it, and store it on the profile.
  ///
  /// The server keeps the picture as a data URL inside avatarUrl: there is no
  /// file host behind this app, and a phone user cannot paste a link, which is
  /// why the old screen could never actually change his picture.
  Future<void> pickPhoto() async {
    if (photoBusy) return;
    setState(() => photoBusy = true);
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 90, maxWidth: 1024, maxHeight: 1024);
      if (picked == null) { if (mounted) setState(() => photoBusy = false); return; }
      final raw = await picked.readAsBytes();
      final small = _shrink(raw);
      if (small == null) throw Exception(S.photoFailed);
      final dataUrl = 'data:image/jpeg;base64,${base64Encode(small)}';
      await Api.request('/api/me/profile', method: 'PATCH', auth: true, body: {'avatarUrl': dataUrl});
      await load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(S.photoSaved)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${S.photoFailed}: $e')));
    } finally {
      if (mounted) setState(() => photoBusy = false);
    }
  }

  Future<void> clearPhoto() async {
    if (photoBusy) return;
    setState(() => photoBusy = true);
    try {
      await Api.request('/api/me/profile', method: 'PATCH', auth: true, body: {'avatarUrl': ''});
      await load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
    } finally {
      if (mounted) setState(() => photoBusy = false);
    }
  }

  /// Square-crop to 320px and re-encode as JPEG so the payload stays small
  /// enough to travel inside the profile request.
  List<int>? _shrink(List<int> bytes) {
    final decoded = img.decodeImage(Uint8List.fromList(bytes));
    if (decoded == null) return null;
    final side = decoded.width < decoded.height ? decoded.width : decoded.height;
    final cropped = img.copyCrop(decoded,
        x: (decoded.width - side) ~/ 2, y: (decoded.height - side) ~/ 2, width: side, height: side);
    final resized = img.copyResize(cropped, width: 320, height: 320, interpolation: img.Interpolation.average);
    return img.encodeJpg(resized, quality: 82);
  }

  Future<void> save() async {
    if (displayName.text.trim().length < 2) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الاسم لازم يكون حرفين على الأقل'))); return; }
    setState(() => saving = true);
    try {
      final data = await Api.request('/api/me/profile', method: 'PATCH', auth: true, body: {
        'displayName': displayName.text.trim(), 'bio': bio.text.trim(),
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
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: photoBusy ? null : pickPhoto,
                      icon: const Icon(Icons.photo_camera_outlined, size: 18),
                      label: const Text(S.changePhoto),
                    ),
                  ),
                  if (avatarUrl.text.trim().isNotEmpty) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: photoBusy ? null : clearPhoto,
                      tooltip: S.removePhoto,
                      icon: const Icon(Icons.delete_outline_rounded, color: C.muted),
                    ),
                  ],
                ]),
                const SizedBox(height: 12),
                Panel(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FramesScreen())).then((_) => load()),
                  child: Row(children: [
                    const Icon(Icons.auto_awesome_rounded, color: C.goldDeep, size: 19),
                    const SizedBox(width: 9),
                    const Expanded(child: Text(S.framesEntry, style: TextStyle(fontWeight: FontWeight.w800, color: C.ink))),
                    const Text(S.seeAll, style: TextStyle(fontSize: 11.5, color: C.goldDeep, fontWeight: FontWeight.w800)),
                    const Icon(Icons.chevron_left_rounded, size: 18, color: C.goldDeep),
                  ]),
                ),
                const SizedBox(height: 18),
                _label(S.displayName),
                TextField(controller: displayName, maxLength: 32, decoration: const InputDecoration(hintText: S.displayNameHint, prefixIcon: Icon(Icons.badge_outlined))),
                const SizedBox(height: 4),
                _label(S.aboutMe),
                TextField(controller: bio, maxLength: 160, maxLines: 3, decoration: const InputDecoration(hintText: S.aboutHint, prefixIcon: Icon(Icons.edit_note_rounded))),
                const SizedBox(height: 4),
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
        InkWell(
          onTap: photoBusy ? null : pickPhoto,
          borderRadius: BorderRadius.circular(40),
          child: photoBusy
              ? const SizedBox(width: 76, height: 76, child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: C.goldDeep)))
              : FramedAvatar(url: avatar, name: name, size: 76, frameId: (me?['activeFrame'] ?? 'none').toString()),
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
