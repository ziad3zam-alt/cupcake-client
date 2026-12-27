import 'package:flutter/material.dart';
import '../l10n/s.dart';
import '../theme/cream.dart';
import '../theme/frames.dart';
import '../widgets/app_avatar.dart';
import '../services/api.dart';

/// The frame store: every frame with its price, what he owns, and what is on.
class FramesScreen extends StatefulWidget {
  const FramesScreen({super.key});
  @override
  State<FramesScreen> createState() => _FramesScreenState();
}

class _FramesScreenState extends State<FramesScreen> {
  List<dynamic> catalog = [];
  Set<String> owned = {};
  String active = 'none';
  int coins = 0;
  String name = '';
  String? avatar;
  bool loading = true;
  String? busyId;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final frames = await Api.request('/api/frames', auth: true) as Map<String, dynamic>;
      final me = await Api.request('/api/me', auth: true) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        catalog = (frames['frames'] as List<dynamic>? ?? []);
        owned = ((frames['owned'] as List<dynamic>? ?? []).map((e) => e.toString())).toSet();
        active = (frames['active'] ?? 'none').toString();
        coins = (me['coins'] ?? 0) is int ? me['coins'] as int : int.tryParse('${me['coins']}') ?? 0;
        name = (me['displayName'] ?? me['username'] ?? '').toString();
        avatar = (me['avatarUrl'] ?? '').toString();
        loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { error = e.toString().replaceFirst('Exception: ', ''); loading = false; });
    }
  }

  Future<void> buy(String id) async {
    setState(() => busyId = id);
    try {
      await Api.request('/api/frames/$id/buy', method: 'POST', auth: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.frameBought)));
      await load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
    } finally {
      if (mounted) setState(() => busyId = null);
    }
  }

  Future<void> equip(String id) async {
    setState(() => busyId = id);
    try {
      await Api.request('/api/me/frame', method: 'POST', auth: true, body: {'frameId': id});
      if (!mounted) return;
      setState(() => active = id);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.frameInUse)));
      await load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
    } finally {
      if (mounted) setState(() => busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(S.framesTitle)),
        body: loading
            ? const Center(child: CircularProgressIndicator(color: C.goldDeep))
            : error != null
                ? Center(child: Text(error!, style: const TextStyle(color: C.muted)))
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 24), children: [
                        _preview(),
                        const SizedBox(height: 16),
                        Text(S.framesHint, style: const TextStyle(fontSize: 11.5, color: C.muted, height: 1.6)),
                        const SizedBox(height: 14),
                        ...catalog.map(_row),
                      ]),
                    ),
                  ),
      );

  Widget _preview() => Panel(
        child: Row(children: [
          FramedAvatar(url: avatar, name: name, size: 74, frameId: active),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name.isEmpty ? S.myProfile : name, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: C.ink)),
              const SizedBox(height: 4),
              Text('${S.balance}: $coins ${S.coins}', style: const TextStyle(fontSize: 12, color: C.muted)),
            ]),
          ),
        ]),
      );

  Widget _row(dynamic item) {
    final id = (item['id'] ?? '').toString();
    final label = (item['name'] ?? id).toString();
    final price = (item['price'] ?? 0) is int ? item['price'] as int : int.tryParse('${item['price']}') ?? 0;
    final isOwned = id == 'none' || id == 'gold' || owned.contains(id);
    final isActive = active == id;
    final busy = busyId == id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        child: Row(children: [
          FramedAvatar(url: avatar, name: name, size: 56, frameId: id),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w800, color: C.ink, fontSize: 13.5)),
              const SizedBox(height: 3),
              Text(
                isOwned ? (isActive ? S.frameActive : S.frameOwned) : '$price ${S.coins}',
                style: TextStyle(fontSize: 11, color: isActive ? C.goldDeep : C.muted, fontWeight: FontWeight.w700),
              ),
            ]),
          ),
          const SizedBox(width: 8),
          if (isActive)
            const Icon(Icons.check_circle_rounded, color: C.goldDeep)
          else if (busy)
            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: C.goldDeep))
          else
            FilledButton(
              onPressed: () => isOwned ? equip(id) : buy(id),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(isOwned ? S.frameUse : S.frameBuy, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            ),
        ]),
      ),
    );
  }
}
