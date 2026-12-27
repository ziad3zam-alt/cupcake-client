import 'package:flutter/material.dart';
import 'dart:async';
import 'package:livekit_client/livekit_client.dart';
import '../l10n/s.dart';
import '../theme/cream.dart';
import '../theme/frames.dart';
import '../widgets/app_avatar.dart';
import '../services/api.dart';

class RoomScreen extends StatefulWidget {
  final Map room;
  const RoomScreen({super.key, required this.room});
  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  Timer? seatsTimer;
  Room? voiceRoom;
  EventsListener<RoomEvent>? listener;
  bool muted = true;
  bool connecting = true;
  String status = S.connecting;
  String? error;
  List<dynamic> seats = [];
  String? myId;
  bool canSpeak = false;
  bool roomClosed = false;
  bool reconnecting = false;

  @override
  void initState() { super.initState(); connect(); }

  Future<void> connect() async {
    try {
      await loadSeats();
      final auth = await Api.request('/api/rooms/${widget.room['id']}/token', method: 'POST', auth: true);
      voiceRoom = Room();
      listener = voiceRoom!.createListener();
      listener!
        ..on<ParticipantConnectedEvent>((event) { if (mounted) setState(() {}); })
        ..on<ParticipantDisconnectedEvent>((event) { if (mounted) setState(() {}); })
        ..on<ActiveSpeakersChangedEvent>((event) { if (mounted) setState(() {}); })
        ..on<RoomReconnectingEvent>((event) {
          if (mounted) setState(() { reconnecting = true; status = S.connecting; });
        })
        ..on<RoomReconnectedEvent>((event) {
          if (mounted) setState(() { reconnecting = false; status = S.inRoom; });
        })
        ..on<RoomDisconnectedEvent>((event) {
          // Either the connection dropped or the host removed us through the
          // server. Both mean we are off the stage: drop the mic and refresh.
          canSpeak = false;
          muted = true;
          seatsTimer?.cancel();
          if (mounted && !roomClosed) {
            setState(() { reconnecting = false; status = S.disconnected; });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('انت نزلت من المسرح. ممكن المضيف شالك.')),
            );
          }
        });
      await voiceRoom!.connect(
        auth['serverUrl'], auth['token'],
        roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true),
      );
      await voiceRoom!.localParticipant?.setMicrophoneEnabled(false);
      // No Socket.IO on Cloudflare Workers: a Worker is request-scoped and cannot
      // hold a socket server. Seats refresh on a timer, and LiveKit itself tells
      // us the moment the host removes us from the room.
      seatsTimer?.cancel();
      seatsTimer = Timer.periodic(const Duration(seconds: 5), (_) { if (mounted) loadSeats(); });
      if (mounted) setState(() { connecting = false; status = S.inRoom; });
    } catch (e) {
      if (mounted) setState(() { connecting = false; error = e.toString().replaceFirst('Exception: ', ''); status = S.loadFailed; });
    }
  }

  Future<void> toggleMic() async {
    if (!canSpeak) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اقعد على مقعد فاضي الأول عشان تفتح المايك.')));
      return;
    }
    try {
      final next = muted;
      await voiceRoom?.localParticipant?.setMicrophoneEnabled(next);
      if (mounted) setState(() => muted = !next);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('مشكلة في المايك: $e')));
    }
  }

  Future<void> loadSeats() async {
    final values = await Future.wait([
      Api.request('/api/rooms/${widget.room['id']}/seats'),
      Api.request('/api/me', auth: true),
    ]);
    if (!mounted) return;
    final loadedSeats = values[0] as List<dynamic>;
    final loadedId = values[1]['id'] as String;
    setState(() { seats = loadedSeats; myId = loadedId; canSpeak = widget.room['ownerId'] == loadedId || loadedSeats.any((s) => s['user']?['id'] == loadedId); });
  }

  Future<void> claimSeat(int seatNo) async {
    try {
      await Api.request('/api/rooms/${widget.room['id']}/seats/$seatNo/claim', method: 'POST', auth: true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
      return;
    }
    await loadSeats();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('انت على المسرح!')));
    // Getting publish rights needs a fresh voice token; if that hiccups the
    // seat is still his, so it must not show a raw English client error.
    try { await refreshVoicePermissions(); } catch (_) {}
  }

  Future<void> releaseSeat() async {
    try {
      await Api.request('/api/rooms/${widget.room['id']}/seats/mine', method: 'DELETE', auth: true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
      return;
    }
    if (mounted) setState(() { canSpeak = false; muted = true; });
    await loadSeats();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(S.micDown)));
    // Reconnecting voice is a nicety; the seat is already free even if it fails.
    try { await refreshVoicePermissions(); } catch (_) {}
  }

  /// Sit on the first free seat - the one-tap way onto the mic.
  Future<void> takeMic() async {
    final free = seats.firstWhere(
      (s) => s['user'] == null && s['isLocked'] != true,
      orElse: () => null,
    );
    if (free == null) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(S.noFreeSeat)));
      return;
    }
    await claimSeat(free['seatNo'] as int);
  }

  Future<void> toggleSeatLock(int seatNo, bool locked) async {
    try {
      await Api.request('/api/rooms/${widget.room['id']}/seats/$seatNo/lock', method: 'PATCH', auth: true, body: {'locked': !locked});
      await loadSeats();
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }

  Future<void> removeSpeaker(String userId) async {
    try {
      await Api.request('/api/rooms/${widget.room['id']}/stage/$userId/remove', method: 'POST', auth: true);
      await loadSeats();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('المتحدث اتشال من المسرح.')));
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }

  Future<void> refreshVoicePermissions() async {
    try {
      final auth = await Api.request('/api/rooms/${widget.room['id']}/token', method: 'POST', auth: true);
      await voiceRoom?.disconnect();
      await voiceRoom?.connect(
        auth['serverUrl'], auth['token'],
        roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true),
      );
      await voiceRoom?.localParticipant?.setMicrophoneEnabled(false);
      if (mounted) setState(() { muted = true; });
    } catch (_) { /* the seat is already his; a voice hiccup only means muted */ }
  }

  Future<void> showGifts() async {
    final participants = voiceRoom?.remoteParticipants.values.toList() ?? [];
    if (participants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('استنى حد يدخل قبل ما تبعت هدية.')));
      return;
    }
    try {
      final gifts = await Api.request('/api/gifts') as List<dynamic>;
      if (!mounted || gifts.isEmpty) return;
      final selected = await showModalBottomSheet<Map<String, dynamic>>(
        context: context, isScrollControlled: true, builder: (ctx) => SafeArea(child: Padding(
          padding: const EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('ابعت حتة سعادة 🧁', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...participants.map((p) => ListTile(
              leading: const CircleAvatar(child: Text('🎧')),
              title: Text(p.name.isNotEmpty ? p.name : p.identity),
              subtitle: const Text('اختار الشخص ده'),
              onTap: () => Navigator.pop(ctx, {'receiverId': p.identity, 'receiverName': p.name.isNotEmpty ? p.name : p.identity, 'gift': null}),
            )),
          ]),
        )),
      );
      if (selected == null || !mounted) return;
      final gift = await showModalBottomSheet<Map<String, dynamic>>(
        context: context, builder: (ctx) => SafeArea(child: ListView(shrinkWrap: true, children: [
          Padding(padding: const EdgeInsets.all(16), child: Text('اختار هدية لـ ${selected['receiverName']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
          ...gifts.map((g) => ListTile(
            leading: Text(g['emoji'] ?? '🎁', style: const TextStyle(fontSize: 28)),
            title: Text(g['name'] ?? S.gift), subtitle: Text('${g['coinCost']} coins'),
            onTap: () => Navigator.pop(ctx, Map<String, dynamic>.from(g)),
          )),
        ])),
      );
      if (gift == null) return;
      await Api.request('/api/rooms/${widget.room['id']}/gifts', method: 'POST', auth: true, body: {
        'giftId': gift['id'], 'receiverId': selected['receiverId'], 'quantity': 1,
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${gift['emoji']} الهدية وصلت لـ ${selected['receiverName']}!')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> leave() async {
    seatsTimer?.cancel();
    try { await Api.request('/api/rooms/${widget.room['id']}/seats/mine', method: 'DELETE', auth: true); } catch (_) {}
    await voiceRoom?.disconnect();
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    seatsTimer?.cancel();
    listener?. dispose();
    voiceRoom?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final participants = voiceRoom?.remoteParticipants.values.toList() ?? [];
    final isHost = widget.room['ownerId'] == myId;
    final title = (widget.room['title'] ?? S.navRooms).toString();
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [IconButton(onPressed: loadSeats, tooltip: S.refresh, icon: const Icon(Icons.refresh_rounded))],
      ),
      body: Column(children: [
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: C.gold),
              gradient: const LinearGradient(colors: [Color(0xFFFBF1DA), Color(0xFFF3E2BE)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
            ),
            child: Column(children: [
              const Text('✦  كب كيك فويس  ✦', style: TextStyle(color: C.goldDeep, fontSize: 10, letterSpacing: 3, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text(title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: C.ink)),
              const SizedBox(height: 5),
              Text(
                reconnecting ? S.connecting : status,
                textAlign: TextAlign.center,
                style: TextStyle(color: reconnecting ? C.goldDeep : C.muted, fontSize: 11.5),
              ),
              if (roomClosed) const Padding(padding: EdgeInsets.only(top: 5), child: Text(S.roomEnded, style: TextStyle(color: C.danger, fontWeight: FontWeight.w800, fontSize: 11.5))),
              if (error != null) Padding(padding: const EdgeInsets.only(top: 5), child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: C.danger, fontSize: 11))),
              if (connecting) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator(color: C.goldDeep, minHeight: 3)),
              const SizedBox(height: 16),
              Wrap(spacing: 8, runSpacing: 14, alignment: WrapAlignment.center, children: seats.map((seat) => _stageSeat(seat, isHost)).toList()),
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _legendDot(C.goldDeep, S.host), const SizedBox(width: 14),
                _legendDot(C.purple, S.speaking), const SizedBox(width: 14),
                _legendDot(C.muted, S.micOff),
              ]),
            ]),
          ),
          const SizedBox(height: 16),
          Row(children: [
            const Text(S.inTheRoom, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: C.ink)),
            const Spacer(),
            Text('${participants.length + 1}', style: const TextStyle(color: C.goldDeep, fontSize: 12, fontWeight: FontWeight.w900)),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 12, children: [
            _Seat(name: 'انت', icon: '🧁', speaking: voiceRoom?.localParticipant?.isSpeaking ?? false, mine: true),
            ...participants.take(15).map((p) => _Seat(name: p.name.isNotEmpty ? p.name : p.identity, icon: '🎧', speaking: p.isSpeaking, mine: false)),
          ]),
          const SizedBox(height: 14),
          Panel(
            child: const Text(S.tapSeatHint, style: TextStyle(fontSize: 11, color: C.muted, height: 1.5)),
          ),
        ])),
        _controls(),
      ]),
    );
  }

  Widget _stageSeat(dynamic seat, bool isHost) {
    final user = seat['user'];
    final occupied = user != null;
    final mine = occupied && user['id'] == myId;
    final locked = seat['isLocked'] == true;
    final name = occupied ? (user['username'] ?? S.host).toString() : '${S.emptySeat} ${seat['seatNo']}';
    final ring = mine ? C.purple : (locked ? C.muted : (occupied ? C.goldDeep : C.gold));
    return InkWell(
      onTap: locked ? null : (mine ? releaseSeat : (!occupied ? () => claimSeat(seat['seatNo']) : null)),
      onLongPress: isHost ? () => (occupied ? removeSpeaker(user['id']) : toggleSeatLock(seat['seatNo'], locked)) : null,
      borderRadius: BorderRadius.circular(40),
      child: SizedBox(width: 74, child: Column(children: [
        if (occupied)
          FramedAvatar(
            url: (user['avatarUrl'] ?? '').toString(),
            name: (user['displayName'] ?? user['username'] ?? '').toString(),
            size: 62,
            frameId: (user['activeFrame'] ?? 'none').toString(),
          )
        else
          Container(
            width: 62, height: 62,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: C.surface,
              border: Border.all(color: ring, width: 1.4),
            ),
            child: Center(child: Text(locked ? '🔒' : '＋',
              style: TextStyle(fontSize: 22, color: C.muted))),
          ),
        const SizedBox(height: 5),
        Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: C.ink, fontWeight: FontWeight.w700)),
        Text(mine ? 'انت' : (occupied ? S.speaking : (locked ? S.lockedSeat : S.emptySeat)), style: const TextStyle(fontSize: 9, color: C.muted)),
      ])),
    );
  }

  Widget _legendDot(Color color, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    const SizedBox(width: 4),
    Text(label, style: const TextStyle(fontSize: 10, color: C.muted, fontWeight: FontWeight.w600)),
  ]);

  Widget _controls() => Container(
    padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
    decoration: const BoxDecoration(color: C.surface, border: Border(top: BorderSide(color: C.line))),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
      _control(icon: muted ? Icons.mic_off_rounded : Icons.mic_rounded, label: muted ? S.micOff : S.micOn,
        onTap: connecting || reconnecting || roomClosed || error != null || !canSpeak ? null : toggleMic, primary: true),
      _control(
        icon: canSpeak ? Icons.keyboard_arrow_down_rounded : Icons.mic_external_on_rounded,
        label: canSpeak ? S.leaveMic : S.takeMic,
        onTap: connecting || reconnecting || roomClosed || error != null ? null : (canSpeak ? releaseSeat : takeMic),
      ),
      _control(icon: Icons.card_giftcard_rounded, label: S.gift,
        onTap: connecting || reconnecting || roomClosed || error != null ? null : showGifts),
      _control(icon: Icons.call_end_rounded, label: S.leave, onTap: leave),
    ]),
  );

  Widget _control({required IconData icon, required String label, VoidCallback? onTap, bool primary = false}) => Opacity(
    opacity: onTap == null ? .45 : 1,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 74,
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: primary ? C.gold : C.line),
          color: primary ? C.cream : C.surface,
        ),
        child: Column(children: [
          Icon(icon, color: primary ? C.goldDeep : C.ink, size: 21),
          const SizedBox(height: 3),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, color: primary ? C.goldDeep : C.ink, fontWeight: FontWeight.w800)),
        ]),
      ),
    ),
  );
}

class _Seat extends StatelessWidget {
  final String name, icon;
  final bool speaking, mine;
  const _Seat({required this.name, required this.icon, required this.speaking, this.mine = false});
  @override
  Widget build(BuildContext context) => SizedBox(width: 68, child: Column(children: [
    Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(shape: BoxShape.circle,
        border: Border.all(color: speaking ? C.purple : (mine ? C.goldDeep : C.line), width: speaking ? 2.4 : 1.2)),
      child: CircleAvatar(radius: 22, backgroundColor: C.cream, child: Text(icon, style: const TextStyle(fontSize: 18))),
    ),
    const SizedBox(height: 5),
    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, color: C.ink)),
  ]));
}
