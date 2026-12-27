import 'package:flutter/material.dart';
import '../l10n/s.dart';
import '../services/api.dart';
import '../theme/cream.dart';
import 'discover_screen.dart';
import 'rooms_screen.dart';
import 'profile_screen.dart';
import 'features_screen.dart';
import 'room_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? me;
  List<dynamic> rooms = [];
  int friends = 0;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final values = await Future.wait([
        Api.request('/api/me', auth: true),
        Api.request('/api/rooms?tab=latest'),
        Api.request('/api/friends', auth: true).catchError((_) => <dynamic>[]),
      ]);
      if (!mounted) return;
      setState(() {
        me = values[0] as Map<String, dynamic>;
        rooms = values[1] as List<dynamic>;
        friends = (values[2] as List<dynamic>).length;
        loading = false;
        error = null;
      });
    } catch (e) {
      if (mounted) setState(() { error = e.toString().replaceFirst('Exception: ', ''); loading = false; });
    }
  }

  void go(int i) {
    if (i == 0) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) {
      if (i == 1) return const RoomsScreen();
      if (i == 2) return const DiscoverScreen();
      return const ProfileScreen();
    }));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: loading
            ? const Center(child: CircularProgressIndicator(color: C.goldDeep))
            : error != null
                ? _errorView()
                : RefreshIndicator(
                    color: C.goldDeep,
                    onRefresh: load,
                    child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), children: [
                      _header(),
                      const SizedBox(height: 16),
                      _statsRow(),
                      const SizedBox(height: 16),
                      _coinBar(),
                      const SizedBox(height: 14),
                      _vipBanners(),
                      const SizedBox(height: 14),
                      _quickActions(),
                      const SizedBox(height: 18),
                      _sectionHead(S.exploreRooms, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RoomsScreen()))),
                      const SizedBox(height: 10),
                      if (rooms.isEmpty) _emptyRooms() else ...rooms.take(4).map((r) => _roomTile(r)),
                      const SizedBox(height: 8),
                      _missionsBanner(),
                      const SizedBox(height: 16),
                    ]),
                  ),
        ))),
      bottomNavigationBar: BottomPillBar(index: 0, onSelect: go),
    );
  }

  Widget _errorView() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.wifi_off_rounded, color: C.goldDeep, size: 42),
            const SizedBox(height: 10),
            Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: C.muted, fontSize: 12)),
            const SizedBox(height: 14),
            FilledButton(onPressed: () { setState(() { loading = true; error = null; }); load(); }, child: const Text(S.retry)),
          ]),
        ),
      );

  Widget _header() {
    final name = (me?['displayName'] ?? me?['username'] ?? '').toString();
    final avatar = (me?['avatarUrl'] ?? '').toString();
    return Row(children: [
      Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.gold, width: 2)),
        child: CircleAvatar(
          radius: 24,
          backgroundColor: C.cream,
          backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
          child: avatar.isEmpty ? Text(name.isEmpty ? 'ك' : name.substring(0, 1), style: const TextStyle(fontWeight: FontWeight.w900, color: C.goldDeep)) : null,
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Flexible(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: C.ink))),
            const SizedBox(width: 6),
            const Text('🇪🇬', style: TextStyle(fontSize: 14)),
          ]),
          const SizedBox(height: 2),
          Text('ID: ${me?['numericId'] ?? '—'}', style: const TextStyle(fontSize: 11, color: C.muted, fontWeight: FontWeight.w600)),
        ]),
      ),
      GoldPill(text: '${me?['coins'] ?? 0}', icon: Icons.monetization_on_rounded),
    ]);
  }

  Widget _statsRow() => Panel(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          Expanded(child: StatTile(value: '$friends', label: S.followers)),
          Container(width: 1, height: 26, color: C.line),
          Expanded(child: StatTile(value: '${me?['vipLevel'] ?? 0}', label: 'VIP')),
          Container(width: 1, height: 26, color: C.line),
          Expanded(child: StatTile(value: '${me?['diamonds'] ?? 0}', label: S.diamonds, accent: C.purple)),
        ]),
      );

  Widget _coinBar() => Panel(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FeaturesScreen())),
        child: Row(children: [
          const Icon(Icons.monetization_on_rounded, color: C.goldDeep, size: 22),
          const SizedBox(width: 8),
          Text('${me?['coins'] ?? 0}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: C.ink)),
          const SizedBox(width: 6),
          const Text(S.coins, style: TextStyle(fontSize: 12, color: C.muted, fontWeight: FontWeight.w700)),
          const Spacer(),
          const Text(S.mySpace, style: TextStyle(fontSize: 12, color: C.goldDeep, fontWeight: FontWeight.w800)),
          const Icon(Icons.chevron_left_rounded, color: C.goldDeep, size: 20),
        ]),
      );

  Widget _vipBanners() => Column(children: [
        Panel(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FeaturesScreen())),
          padding: const EdgeInsets.all(0),
          child: Container(
            height: 78,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), gradient: const LinearGradient(colors: [Color(0xFFF7E4C4), Color(0xFFEFD1A6)])),
            child: Row(children: [
              const SizedBox(width: 16),
              Expanded(
                child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: const [
                  Text(S.vipBannerTitle, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF6B4A12))),
                  SizedBox(height: 3),
                  Text(S.vipBannerBody, style: TextStyle(fontSize: 11, color: Color(0xFF8A6A2E))),
                ]),
              ),
              const Padding(padding: EdgeInsets.only(left: 14), child: Icon(Icons.workspace_premium_rounded, size: 44, color: Color(0xFFC9A356))),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        Panel(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FeaturesScreen())),
          padding: const EdgeInsets.all(0),
          child: Container(
            height: 62,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), gradient: const LinearGradient(colors: [Color(0xFF3A2B1A), Color(0xFF6B4A12)])),
            child: Row(children: [
              const SizedBox(width: 16),
              const Expanded(child: Text('VIP 7', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFFF3D9A4)))),
              const Padding(padding: EdgeInsets.only(left: 14), child: Icon(Icons.workspace_premium_rounded, size: 34, color: Color(0xFFE4C580))),
            ]),
          ),
        ),
      ]);

  Widget _quickActions() => Row(children: const [
        QuickTile(icon: Icons.verified_rounded, label: S.quickBadge, tint: Color(0xFFB79BD8)),
        SizedBox(width: 9),
        QuickTile(icon: Icons.military_tech_rounded, label: S.quickLevel, tint: Color(0xFF7FD1A6)),
        SizedBox(width: 9),
        QuickTile(icon: Icons.badge_rounded, label: S.quickId, tint: Color(0xFF9DBBD8)),
        SizedBox(width: 9),
        QuickTile(icon: Icons.storefront_rounded, label: S.quickStore, tint: Color(0xFFE0B36A)),
      ]);

  Widget _sectionHead(String title, VoidCallback onTap) => Row(children: [
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: C.ink)),
        const Spacer(),
        InkWell(onTap: onTap, child: Row(children: const [
          Text(S.seeAll, style: TextStyle(fontSize: 12, color: C.goldDeep, fontWeight: FontWeight.w800)),
          Icon(Icons.chevron_left_rounded, size: 18, color: C.goldDeep),
        ])),
      ]);

  Widget _roomTile(dynamic room) {
    final title = (room['title'] ?? '').toString();
    final owner = room['owner'] is Map ? (room['owner']['username'] ?? '').toString() : '';
    final members = room['_count']?['members'] ?? 0;
    final category = S.categoryLabel((room['category'] ?? S.categoryValues.first).toString());
    return Panel(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RoomScreen(room: room))),
      child: Row(children: [
        RoomCover(seed: title, url: room['coverUrl']?.toString(), size: 64),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: C.ink)),
            const SizedBox(height: 4),
            Row(children: [
              _tag(category),
              const SizedBox(width: 6),
              _tag('$members ${S.members}'),
            ]),
            const SizedBox(height: 5),
            Text('@$owner', textDirection: TextDirection.ltr, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, color: C.muted)),
          ]),
        ),
        const Icon(Icons.chevron_left_rounded, color: C.muted),
      ]),
    );
  }

  Widget _tag(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: C.cream, borderRadius: BorderRadius.circular(20), border: Border.all(color: C.line)),
        child: Text(text, style: const TextStyle(fontSize: 10, color: C.goldDeep, fontWeight: FontWeight.w700)),
      );

  Widget _emptyRooms() => Panel(
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
        child: Column(children: [
          Container(
            width: 56, height: 56,
            decoration: const BoxDecoration(color: C.cream, shape: BoxShape.circle),
            child: const Icon(Icons.mic_none_rounded, color: C.goldDeep, size: 28),
          ),
          const SizedBox(height: 10),
          const Text(S.quietHere, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: C.ink)),
          const SizedBox(height: 4),
          const Text(S.noRoomsHint, textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: C.muted)),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RoomsScreen())), child: const Text(S.createRoom)),
        ]),
      );

  Widget _missionsBanner() => Panel(
        padding: const EdgeInsets.all(0),
        child: Container(
          height: 66,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), gradient: const LinearGradient(colors: [Color(0xFFFBEFD6), Color(0xFFF3DFB8)])),
          child: Row(children: const [
            SizedBox(width: 16),
            Icon(Icons.card_giftcard_rounded, color: Color(0xFFB9902F), size: 30),
            SizedBox(width: 12),
            Expanded(child: Text(S.dailyMissions, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF6B4A12)))),
            Padding(padding: EdgeInsets.only(left: 14), child: Icon(Icons.chevron_left_rounded, color: Color(0xFFB9902F))),
          ]),
        ),
      );
}
