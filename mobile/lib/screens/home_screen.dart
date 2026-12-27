import 'package:flutter/material.dart';
import '../main.dart';
import '../services/api.dart';
import 'room_screen.dart';
import 'features_screen.dart';
import 'friends_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<dynamic> rooms = [];
  Map<String, dynamic>? me;
  bool loading = true;
  String? error;
  String category = 'For you';
  final categories = const ['For you', 'Friends', 'Music', 'Chill', 'Gaming'];
  @override void initState() { super.initState(); load(); }

  Future<void> load() async {
    try {
      final values = await Future.wait([Api.request('/api/rooms'), Api.request('/api/me', auth: true)]);
      if (!mounted) return;
      setState(() { rooms = values[0] as List<dynamic>; me = values[1] as Map<String, dynamic>; loading = false; error = null; });
    } catch (e) { if (mounted) setState(() { error = e.toString().replaceFirst('Exception: ', ''); loading = false; }); }
  }

  Future<void> createRoom() async {
    final c = TextEditingController();
    final title = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Create a voice room'),
      content: TextField(controller: c, maxLength: 48, decoration: const InputDecoration(hintText: 'Give your room a name')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Create'))],
    ));
    c.dispose();
    if (title == null || title.length < 3) return;
    try { await Api.request('/api/rooms', method: 'POST', auth: true, body: {'title': title}); await load(); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }
  void openSpace() => Navigator.push(context, MaterialPageRoute(builder: (_) => const FeaturesScreen()));

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(toolbarHeight: 72, titleSpacing: 18, title: Row(children: [
      Container(width: 43, height: 43, decoration: BoxDecoration(gradient: const LinearGradient(colors: [cupcakePink, cupcakeLilac]), borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.cake_rounded, color: Colors.white, size: 25)),
      const SizedBox(width: 11), const Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [Text('Cupcake', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Colors.white)), Text('VOICE COMMUNITY', style: TextStyle(fontSize: 9, letterSpacing: 1.8, fontWeight: FontWeight.w800, color: cupcakePink))]),
    ]), actions: [
      InkWell(onTap: openSpace, borderRadius: BorderRadius.circular(20), child: Container(margin: const EdgeInsets.only(right: 8), padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8), decoration: BoxDecoration(color: const Color(0xFF34283F), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF57405D))), child: Row(children: [const Icon(Icons.toll_rounded, size: 17, color: cupcakeGold), const SizedBox(width: 5), Text('${me?['coins'] ?? '—'}', style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white))]))),
      IconButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())), icon: const Icon(Icons.account_circle_rounded, color: cupcakePink, size: 29)), const SizedBox(width: 4),
    ]),
    floatingActionButton: FloatingActionButton.extended(onPressed: createRoom, backgroundColor: cupcakeBerry, foregroundColor: Colors.white, icon: const Icon(Icons.add_rounded), label: const Text('Create room', style: TextStyle(fontWeight: FontWeight.w800))),
    bottomNavigationBar: NavigationBar(height: 70, selectedIndex: 0, onDestinationSelected: (i) { if (i == 1) Navigator.push(context, MaterialPageRoute(builder: (_) => const FriendsScreen())); if (i == 2) openSpace(); }, destinations: const [
      NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: 'Discover'),
      NavigationDestination(icon: Icon(Icons.people_outline_rounded), selectedIcon: Icon(Icons.people), label: 'Friends'),
      NavigationDestination(icon: Icon(Icons.grid_view_rounded), selectedIcon: Icon(Icons.grid_view), label: 'My space'),
    ]),
    body: loading ? const Center(child: CircularProgressIndicator(color: cupcakePink)) : error != null ? _error() : RefreshIndicator(color: cupcakePink, onRefresh: load, child: ListView(padding: const EdgeInsets.fromLTRB(17, 8, 17, 110), children: [
      _hero(), const SizedBox(height: 27),
      Row(children: [const Text('Explore rooms', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)), const Spacer(), Text('${rooms.length} LIVE', style: const TextStyle(color: cupcakePink, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1))]),
      const SizedBox(height: 13), SizedBox(height: 39, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: categories.length, separatorBuilder: (_, __) => const SizedBox(width: 8), itemBuilder: (_, i) { final item = categories[i]; final active = item == category; return ChoiceChip(label: Text(item), selected: active, onSelected: (_) => setState(() => category = item), selectedColor: cupcakeBerry, backgroundColor: cupcakePanel, side: BorderSide(color: active ? cupcakePink : const Color(0xFF44354F)), labelStyle: TextStyle(color: active ? Colors.white : const Color(0xFFC7B8D0), fontWeight: FontWeight.w700)); })),
      const SizedBox(height: 16),
      if (rooms.isEmpty) _empty() else ...rooms.asMap().entries.map((e) => _room(e.value, e.key)),
      const SizedBox(height: 12), _tip(),
    ])),
  );

  Widget _hero() => Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF48265D), Color(0xFF743C80), Color(0xFFB65D9C)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(27), border: Border.all(color: const Color(0xFFB77ACB).withOpacity(.35)), boxShadow: [BoxShadow(color: cupcakeBerry.withOpacity(.18), blurRadius: 24, offset: const Offset(0, 10))]), child: Stack(children: [
    const Positioned(right: 0, top: 2, child: Icon(Icons.graphic_eq_rounded, color: Colors.white24, size: 100)),
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: Colors.white.withOpacity(.14), borderRadius: BorderRadius.circular(20)), child: const Text('✦  AUDIO • FRIENDS • FUN', style: TextStyle(color: Colors.white, fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w900))),
      const SizedBox(height: 16), const Text('Good vibes sound\nbetter together.', style: TextStyle(color: Colors.white, fontSize: 27, height: 1.12, fontWeight: FontWeight.w900)),
      const SizedBox(height: 9), const Text('Find your people. Join the conversation.', style: TextStyle(color: Color(0xFFEAD9F0), fontSize: 12)),
      const SizedBox(height: 18), InkWell(onTap: createRoom, borderRadius: BorderRadius.circular(14), child: Container(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)), child: const Row(mainAxisSize: MainAxisSize.min, children: [Text('Start a room', style: TextStyle(color: Color(0xFF713B80), fontWeight: FontWeight.w900, fontSize: 12)), SizedBox(width: 7), Icon(Icons.arrow_forward_rounded, color: Color(0xFF713B80), size: 16)]))),
    ]),
  ]));

  Widget _room(dynamic room, int index) {
    final palettes = [[const Color(0xFF55365F), const Color(0xFF9B5D9B)], [const Color(0xFF29465B), const Color(0xFF5D70A6)], [const Color(0xFF594039), const Color(0xFFAA687A)], [const Color(0xFF285348), const Color(0xFF568B83)]];
    final p = palettes[index % palettes.length];
    final title = room is Map ? (room['title'] ?? 'Voice room').toString() : 'Voice room';
    final owner = room is Map && room['owner'] is Map ? (room['owner']['username'] ?? 'Cupcake host').toString() : 'Cupcake host';
    final id = room is Map ? (room['id'] ?? '').toString() : '';
    return Container(margin: const EdgeInsets.only(bottom: 13), decoration: BoxDecoration(gradient: LinearGradient(colors: [const Color(0xFF2B213A), const Color(0xFF211A2D)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFF46344F))), child: InkWell(borderRadius: BorderRadius.circular(22), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RoomScreen(room: room))), child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [
      Row(children: [Container(width: 56, height: 56, decoration: BoxDecoration(gradient: LinearGradient(colors: p), borderRadius: BorderRadius.circular(18)), child: const Icon(Icons.graphic_eq_rounded, color: Colors.white, size: 29)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white)), const SizedBox(height: 5), Text('Hosted by $owner', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFB8A9C3), fontSize: 11))])), Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: const Color(0xFF3B263D), borderRadius: BorderRadius.circular(20)), child: const Row(children: [Icon(Icons.circle, color: Color(0xFF55D6A0), size: 7), SizedBox(width: 5), Text('LIVE', style: TextStyle(color: cupcakePink, fontWeight: FontWeight.w900, fontSize: 9, letterSpacing: .5))]))]),
      const SizedBox(height: 14), Row(children: [const Icon(Icons.headphones_rounded, size: 15, color: Color(0xFFB69AC5)), const SizedBox(width: 5), const Text('Voice lounge', style: TextStyle(color: Color(0xFFB9A9C4), fontSize: 10, fontWeight: FontWeight.w600)), if (id.isNotEmpty) ...[const Spacer(), Text('#${id.length > 8 ? id.substring(0, 8) : id}', style: const TextStyle(color: Color(0xFF897A94), fontSize: 10))], const Spacer(), const Text('Join room', style: TextStyle(color: cupcakePink, fontSize: 11, fontWeight: FontWeight.w900)), const SizedBox(width: 3), const Icon(Icons.arrow_forward_rounded, color: cupcakePink, size: 15)]),
    ]))));
  }

  Widget _empty() => Container(padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20), decoration: BoxDecoration(color: cupcakePanel, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFF493651))), child: Column(children: [Container(width: 68, height: 68, decoration: BoxDecoration(color: cupcakeBerry.withOpacity(.18), shape: BoxShape.circle), child: const Icon(Icons.mic_none_rounded, color: cupcakePink, size: 34)), const SizedBox(height: 13), const Text('It’s quiet in here…', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)), const SizedBox(height: 5), const Text('Open the first room and bring everyone together.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFB7A8C1), fontSize: 12)), const SizedBox(height: 15), FilledButton.tonalIcon(onPressed: createRoom, icon: const Icon(Icons.add), label: const Text('Create first room'))]));
  Widget _tip() => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFF2A2038), borderRadius: BorderRadius.circular(19), border: Border.all(color: const Color(0xFF46334F))), child: const Row(children: [Icon(Icons.favorite_rounded, color: cupcakePink), SizedBox(width: 11), Expanded(child: Text('Keep it kind, keep it cozy. Make everyone feel welcome in Cupcake.', style: TextStyle(color: Color(0xFFD0C0D9), fontSize: 11, height: 1.4, fontWeight: FontWeight.w600)))]));
  Widget _error() => Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.wifi_off_rounded, color: cupcakePink, size: 48), const SizedBox(height: 12), const Text('Couldn’t load Cupcake', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)), const SizedBox(height: 6), Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFB7A8C1))), const SizedBox(height: 16), FilledButton.icon(onPressed: () { setState(() { loading = true; error = null; }); load(); }, icon: const Icon(Icons.refresh), label: const Text('Try again'))])));
}
