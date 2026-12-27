import 'package:flutter/material.dart';
import '../l10n/s.dart';
import '../services/api.dart';
import '../theme/cream.dart';
import 'discover_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'room_screen.dart';

class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key});
  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  int tab = 1; // 0 following, 1 latest, 2 joined
  List<dynamic> rooms = [];
  bool loading = true;
  String? error;

  static const tabs = [S.tabFollowing, S.tabLatest, S.tabJoined];
  static const tabKeys = ['following', 'latest', 'joined'];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final rows = await Api.request('/api/rooms?tab=${tabKeys[tab]}', auth: true);
      if (!mounted) return;
      setState(() { rooms = rows as List<dynamic>; loading = false; });
    } catch (e) {
      if (mounted) setState(() { error = e.toString().replaceFirst('Exception: ', ''); loading = false; });
    }
  }

  Future<void> createRoom() async {
    final name = TextEditingController();
    String category = S.categoryValues.first;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text(S.createRoom),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, maxLength: 48, decoration: const InputDecoration(labelText: S.roomName)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: category,
              decoration: const InputDecoration(labelText: S.roomCategory),
              items: List.generate(S.categoryValues.length, (i) =>
                  DropdownMenuItem(value: S.categoryValues[i], child: Text(S.categoryLabels[i]))),
              onChanged: (v) { if (v != null) setLocal(() => category = v); },
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text(S.cancel)),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text(S.create)),
          ],
        ),
      ),
    );
    final title = name.text.trim();
    name.dispose();
    if (ok != true || title.length < 3) return;
    try {
      await Api.request('/api/rooms', method: 'POST', auth: true, body: {'title': title, 'category': category});
      await load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  void go(int i) {
    if (i == 1) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) {
      if (i == 0) return const HomeScreen();
      if (i == 2) return const DiscoverScreen();
      return const ProfileScreen();
    }));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(S.navRooms)),
      body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: createRoom,
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text(S.createRoom),
              ),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: List.generate(tabs.length, (i) {
            final active = i == tab;
            return Expanded(
              child: InkWell(
                onTap: () { setState(() => tab = i); load(); },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: active ? C.goldDeep : Colors.transparent, width: 2.5)),
                  ),
                  child: Text(tabs[i], textAlign: TextAlign.center, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: active ? C.ink : C.muted)),
                ),
              ),
            );
          })),
        ),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator(color: C.goldDeep))
              : error != null
                  ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: C.muted))))
                  : RefreshIndicator(
                      color: C.goldDeep,
                      onRefresh: load,
                      child: rooms.isEmpty
                          ? ListView(children: [
                              const SizedBox(height: 80),
                              const Icon(Icons.meeting_room_outlined, size: 46, color: C.gold),
                              const SizedBox(height: 10),
                              const Center(child: Text(S.noRooms, style: TextStyle(fontWeight: FontWeight.w900, color: C.ink))),
                              const SizedBox(height: 4),
                              const Center(child: Text(S.noRoomsHint, style: TextStyle(fontSize: 11.5, color: C.muted))),
                            ])
                          : ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 16), children: rooms.map(_card).toList()),
                    ),
        ),
      ]))),
      bottomNavigationBar: BottomPillBar(index: 1, onSelect: go),
    );
  }

  Widget _card(dynamic room) {
    final title = (room['title'] ?? '').toString();
    final owner = room['owner'] is Map ? (room['owner']['username'] ?? '').toString() : '';
    final members = room['_count']?['members'] ?? 0;
    final category = S.categoryLabel((room['category'] ?? S.categoryValues.first).toString());
    return Panel(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RoomScreen(room: room))),
      child: Row(children: [
        RoomCover(seed: title, url: room['coverUrl']?.toString(), size: 78),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: C.ink)),
            const SizedBox(height: 5),
            Wrap(spacing: 6, runSpacing: 4, children: [
              _tag(category),
              _tag('$members ${S.members}'),
            ]),
            const SizedBox(height: 7),
            Row(children: [
              CircleAvatar(radius: 8, backgroundColor: C.cream, child: Text(owner.isEmpty ? 'ك' : owner.substring(0, 1), style: const TextStyle(fontSize: 9, color: C.goldDeep, fontWeight: FontWeight.w900))),
              const SizedBox(width: 5),
              Flexible(child: Text(owner, textDirection: TextDirection.ltr, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, color: C.muted))),
              const SizedBox(width: 5),
              const Text('🇪🇬', style: TextStyle(fontSize: 10)),
            ]),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: C.cream, borderRadius: BorderRadius.circular(20), border: Border.all(color: C.gold)),
          child: const Text(S.joinRoom, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: C.goldDeep)),
        ),
      ]),
    );
  }

  Widget _tag(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: C.cream, borderRadius: BorderRadius.circular(20), border: Border.all(color: C.line)),
        child: Text(text, style: const TextStyle(fontSize: 10, color: C.goldDeep, fontWeight: FontWeight.w700)),
      );
}
