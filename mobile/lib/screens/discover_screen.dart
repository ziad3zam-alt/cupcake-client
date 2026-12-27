import 'package:flutter/material.dart';
import '../l10n/s.dart';
import '../services/api.dart';
import '../theme/cream.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'rooms_screen.dart';
import 'room_screen.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});
  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  List<dynamic> rooms = [];
  bool loading = true;
  String? error;
  String category = ''; // '' means every category
  final search = TextEditingController();

  static const values = ['', 'Talk', 'Music', 'Chill', 'Gaming', 'Friends'];
  static const labels = [S.catAll, S.catTalk, S.catMusic, S.catChill, S.catGaming, S.catFriends];

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final cat = category.isEmpty ? '' : Uri.encodeComponent(category);
      final rows = await Api.request('/api/rooms?tab=latest&category=$cat');
      if (!mounted) return;
      setState(() { rooms = rows as List<dynamic>; loading = false; });
    } catch (e) {
      if (mounted) setState(() { error = e.toString().replaceFirst('Exception: ', ''); loading = false; });
    }
  }

  void go(int i) {
    if (i == 2) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) {
      if (i == 0) return const HomeScreen();
      if (i == 1) return const RoomsScreen();
      return const ProfileScreen();
    }));
  }

  @override
  Widget build(BuildContext context) {
    final q = search.text.trim();
    final shown = q.isEmpty ? rooms : rooms.where((r) => (r['title'] ?? '').toString().contains(q)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text(S.discoverTitle)),
      body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: TextField(
            controller: search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: S.searchHint),
          ),
        ),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: values.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final c = values[i];
              final active = c == category;
              return InkWell(
                onTap: () { setState(() => category = c); load(); },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: active ? C.cream : C.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: active ? C.gold : C.line),
                  ),
                  child: Text(labels[i], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: active ? C.goldDeep : C.muted)),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator(color: C.goldDeep))
              : error != null
                  ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: C.muted))))
                  : RefreshIndicator(
                      color: C.goldDeep,
                      onRefresh: load,
                      child: shown.isEmpty
                          ? ListView(children: const [
                              SizedBox(height: 80),
                              Icon(Icons.search_off_rounded, size: 44, color: C.gold),
                              SizedBox(height: 10),
                              Center(child: Text(S.noRooms, style: TextStyle(fontWeight: FontWeight.w900, color: C.ink))),
                            ])
                          : LayoutBuilder(builder: (context, box) {
                              final cols = (box.maxWidth / 200).floor().clamp(2, 4);
                              return GridView.builder(
                                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: cols,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  childAspectRatio: .82,
                                ),
                                itemCount: shown.length,
                                itemBuilder: (_, i) => _card(shown[i]),
                              );
                            }),
                    ),
        ),
      ]))),
      bottomNavigationBar: BottomPillBar(index: 2, onSelect: go),
    );
  }

  Widget _card(dynamic room) {
    final title = (room['title'] ?? '').toString();
    final members = room['_count']?['members'] ?? 0;
    final owner = room['owner'] is Map ? (room['owner']['username'] ?? '').toString() : '';
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RoomScreen(room: room))),
      child: Container(
        decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
              child: Stack(fit: StackFit.expand, children: [
                RoomCover(seed: title, url: room['coverUrl']?.toString(), size: 160, radius: 0),
                Positioned(
                  top: 8, left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: .45), borderRadius: BorderRadius.circular(20)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.local_fire_department_rounded, size: 11, color: Color(0xFFFFD79A)),
                      const SizedBox(width: 3),
                      Text('$members', style: const TextStyle(fontSize: 9.5, color: Colors.white, fontWeight: FontWeight.w900)),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: C.ink)),
              const SizedBox(height: 3),
              Row(children: [
                const Text('🇪🇬', style: TextStyle(fontSize: 9)),
                const SizedBox(width: 4),
                Flexible(child: Text('@$owner', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9.5, color: C.muted))),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
