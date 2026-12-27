import 'package:flutter/material.dart';
import 'dart:async';
import 'package:livekit_client/livekit_client.dart';
import '../config.dart';
import '../services/api.dart';
import '../main.dart';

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
  String status = 'Connecting to voice room…';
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
          if (mounted) setState(() { reconnecting = true; status = 'Reconnecting to voice…'; });
        })
        ..on<RoomReconnectedEvent>((event) {
          if (mounted) setState(() { reconnecting = false; status = 'You are in the room'; });
        })
        ..on<RoomDisconnectedEvent>((event) {
          // Either the connection dropped or the host removed us through the
          // server. Both mean we are off the stage: drop the mic and refresh.
          canSpeak = false;
          muted = true;
          seatsTimer?.cancel();
          if (mounted && !roomClosed) {
            setState(() { reconnecting = false; status = 'Disconnected from voice room'; });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('You are off the stage. The host may have removed you.')),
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
      if (mounted) setState(() { connecting = false; status = 'You are in the room'; });
    } catch (e) {
      if (mounted) setState(() { connecting = false; error = e.toString().replaceFirst('Exception: ', ''); status = 'Could not join voice room'; });
    }
  }

  Future<void> toggleMic() async {
    if (!canSpeak) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Take an open stage seat before turning on your microphone.')));
      return;
    }
    try {
      final next = muted;
      await voiceRoom?.localParticipant?.setMicrophoneEnabled(next);
      if (mounted) setState(() => muted = !next);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Microphone error: $e')));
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
      await refreshVoicePermissions();
      await loadSeats();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('You are on stage!')));
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }

  Future<void> releaseSeat() async {
    try {
      await Api.request('/api/rooms/${widget.room['id']}/seats/mine', method: 'DELETE', auth: true);
      await refreshVoicePermissions();
      await loadSeats();
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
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
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Speaker removed from the stage.')));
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
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Voice permission update failed: $e'))); }
  }

  Future<void> showGifts() async {
    final participants = voiceRoom?.remoteParticipants.values.toList() ?? [];
    if (participants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Wait for someone to join before sending a gift.')));
      return;
    }
    try {
      final gifts = await Api.request('/api/gifts') as List<dynamic>;
      if (!mounted || gifts.isEmpty) return;
      final selected = await showModalBottomSheet<Map<String, dynamic>>(
        context: context, isScrollControlled: true, builder: (ctx) => SafeArea(child: Padding(
          padding: const EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Send a little happiness 🧁', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...participants.map((p) => ListTile(
              leading: const CircleAvatar(child: Text('🎧')),
              title: Text(p.name.isNotEmpty ? p.name : p.identity),
              subtitle: const Text('Choose this person'),
              onTap: () => Navigator.pop(ctx, {'receiverId': p.identity, 'receiverName': p.name.isNotEmpty ? p.name : p.identity, 'gift': null}),
            )),
          ]),
        )),
      );
      if (selected == null || !mounted) return;
      final gift = await showModalBottomSheet<Map<String, dynamic>>(
        context: context, builder: (ctx) => SafeArea(child: ListView(shrinkWrap: true, children: [
          Padding(padding: const EdgeInsets.all(16), child: Text('Choose a gift for ${selected['receiverName']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
          ...gifts.map((g) => ListTile(
            leading: Text(g['emoji'] ?? '🎁', style: const TextStyle(fontSize: 28)),
            title: Text(g['name'] ?? 'Gift'), subtitle: Text('${g['coinCost']} coins'),
            onTap: () => Navigator.pop(ctx, Map<String, dynamic>.from(g)),
          )),
        ])),
      );
      if (gift == null) return;
      await Api.request('/api/rooms/${widget.room['id']}/gifts', method: 'POST', auth: true, body: {
        'giftId': gift['id'], 'receiverId': selected['receiverId'], 'quantity': 1,
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${gift['emoji']} Gift sent to ${selected['receiverName']}!')));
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
    final title = (widget.room['title'] ?? 'Voice room').toString();
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [IconButton(onPressed: loadSeats, tooltip: 'Refresh seats', icon: const Icon(Icons.refresh_rounded))],
      ),
      body: Column(children: [
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 16), children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: Colors.white.withOpacity(.09)),
              gradient: const RadialGradient(colors: [Color(0xFF43234F), Color(0xFF1A1428)], radius: .95, center: Alignment.topCenter),
            ),
            child: Column(children: [
              const Text('✦  CUPCAKE VOICE  ✦', style: TextStyle(color: cupcakeGold, fontSize: 10, letterSpacing: 3, fontWeight: FontWeight.w900)),
              const SizedBox(height: 9),
              Text(title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: cupcakeInk)),
              const SizedBox(height: 6),
              Text(status, textAlign: TextAlign.center, style: TextStyle(color: reconnecting ? cupcakeGold : cupcakeMuted, fontSize: 12)),
              if (roomClosed) const Padding(padding: EdgeInsets.only(top: 6), child: Text('Room ended by host', style: TextStyle(color: Color(0xFFFF8A8A), fontWeight: FontWeight.w700, fontSize: 12))),
              if (error != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFF8A8A), fontSize: 12))),
              if (connecting) const Padding(padding: EdgeInsets.only(top: 14), child: LinearProgressIndicator(color: cupcakePink, minHeight: 3)),
              const SizedBox(height: 18),
              Wrap(spacing: 10, runSpacing: 16, alignment: WrapAlignment.center, children: seats.map((seat) => _stageSeat(seat, isHost)).toList()),
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _legendDot(cupcakeGold, 'Host'), const SizedBox(width: 14),
                _legendDot(cupcakePink, 'Speaking'), const SizedBox(width: 14),
                _legendDot(const Color(0xFF82788C), 'Muted'),
              ]),
            ]),
          ),
          const SizedBox(height: 18),
          Row(children: [
            const Text('In the room', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: cupcakeInk)),
            const Spacer(),
            Text('${participants.length + 1} here', style: const TextStyle(color: cupcakePink, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: .5)),
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 14, children: [
            _Seat(name: 'You', icon: '🧁', speaking: voiceRoom?.localParticipant?.isSpeaking ?? false, mine: true),
            ...participants.take(15).map((p) => _Seat(name: p.name.isNotEmpty ? p.name : p.identity, icon: '🎧', speaking: p.isSpeaking, mine: false)),
          ]),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: cupcakePanel, borderRadius: BorderRadius.circular(18), border: Border.all(color: cupcakeLine)),
            child: const Text('Tap an empty seat to join. Tap your seat to leave. Host: long-press an empty seat to lock it, or a speaker seat to remove them.',
              style: TextStyle(fontSize: 11, color: cupcakeMuted, height: 1.5)),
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
    final name = occupied ? (user['username'] ?? 'Host').toString() : 'Seat ${seat['seatNo']}';
    final ring = mine ? cupcakePink : (locked ? const Color(0xFF665A71) : (occupied ? cupcakeGold : const Color(0xFF53425F)));
    return InkWell(
      onTap: locked ? null : (mine ? releaseSeat : (!occupied ? () => claimSeat(seat['seatNo']) : null)),
      onLongPress: isHost ? () => (occupied ? removeSpeaker(user['id']) : toggleSeatLock(seat['seatNo'], locked)) : null,
      borderRadius: BorderRadius.circular(40),
      child: SizedBox(width: 76, child: Column(children: [
        Container(
          width: 66, height: 66,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(.04),
            border: Border.all(color: ring, width: occupied ? 2 : 1.4),
          ),
          child: Center(child: Text(locked ? '🔒' : (occupied ? '🎧' : '＋'),
            style: TextStyle(fontSize: occupied ? 22 : 24, color: occupied ? cupcakeInk : const Color(0xFFBDAACB)))),
        ),
        const SizedBox(height: 6),
        Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: cupcakeInk, fontWeight: FontWeight.w700)),
        Text(mine ? 'You' : (occupied ? 'On stage' : (locked ? 'Locked' : 'Open')), style: const TextStyle(fontSize: 9, color: cupcakeMuted)),
      ])),
    );
  }

  Widget _legendDot(Color color, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    const SizedBox(width: 5),
    Text(label, style: const TextStyle(fontSize: 10, color: cupcakeMuted, fontWeight: FontWeight.w600)),
  ]);

  Widget _controls() => Container(
    padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
    decoration: BoxDecoration(color: const Color(0xFF21192E), border: Border(top: BorderSide(color: Colors.white.withOpacity(.07)))),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
      _control(icon: muted ? Icons.mic_off_rounded : Icons.mic_rounded, label: muted ? 'Unmute' : 'Mute',
        onTap: connecting || reconnecting || roomClosed || error != null || !canSpeak ? null : toggleMic, primary: true),
      _control(icon: Icons.card_giftcard_rounded, label: 'Gift',
        onTap: connecting || reconnecting || roomClosed || error != null ? null : showGifts),
      _control(icon: Icons.call_end_rounded, label: 'Leave', onTap: leave),
    ]),
  );

  Widget _control({required IconData icon, required String label, VoidCallback? onTap, bool primary = false}) => Opacity(
    opacity: onTap == null ? .45 : 1,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        width: 78,
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: Colors.white.withOpacity(.12)),
          gradient: primary ? const LinearGradient(colors: [Color(0xFFB45BD4), Color(0xFF7D54C7)], begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
          color: primary ? null : Colors.white.withOpacity(.05),
        ),
        child: Column(children: [
          Icon(icon, color: Colors.white, size: 22),
          const SizedBox(height: 3),
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w700)),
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
  Widget build(BuildContext context) => SizedBox(width: 70, child: Column(children: [
    Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(shape: BoxShape.circle,
        border: Border.all(color: speaking ? cupcakePink : (mine ? cupcakeGold : const Color(0xFF53425F)), width: speaking ? 2.4 : 1.2)),
      child: CircleAvatar(radius: 24, backgroundColor: const Color(0xFF3A2450), child: Text(icon, style: const TextStyle(fontSize: 20))),
    ),
    const SizedBox(height: 6),
    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: cupcakeInk)),
  ]));
}
