import 'package:flutter/material.dart';
import '../services/api.dart';
import '../services/dates.dart';
import '../main.dart';
import 'agency_screen.dart';

class FeaturesScreen extends StatefulWidget {
  const FeaturesScreen({super.key});
  @override
  State<FeaturesScreen> createState() => _FeaturesScreenState();
}

class _FeaturesScreenState extends State<FeaturesScreen> {
  bool busy = false;
  List<dynamic> plans = [];
  List<dynamic> ledger = [];
  List<dynamic> withdrawals = [];
  List<dynamic> topups = [];
  Map<String, dynamic> vipStatus = {};
  int coinBalance = 0;
  int diamondBalance = 0;
  String? error;

  Future<void> load() async {
    setState(() { busy = true; error = null; });
    // VIP status is fetched on its own: if that call fails the rest of My space
    // must still load, and the Buy buttons fall back to plain plans.
    Map<String, dynamic> vip = {};
    try {
      vip = Map<String, dynamic>.from(await Api.request('/api/vip/me', auth: true) as Map);
    } catch (_) {}
    try {
      final values = await Future.wait([
        Api.request('/api/vip/plans'),
        Api.request('/api/wallet/ledger', auth: true),
        Api.request('/api/wallet/withdrawals', auth: true),
        Api.request('/api/wallet/topups', auth: true),
      ]);
      if (!mounted) return;
      setState(() {
        plans = values[0]; ledger = values[1]; withdrawals = values[2];
        final wallet = values[3] as Map<String, dynamic>;
        final balance = (wallet['balance'] ?? {}) as Map<String, dynamic>;
        coinBalance = (balance['coins'] ?? 0) as int;
        diamondBalance = (balance['diamonds'] ?? 0) as int;
        topups = (wallet['orders'] ?? []) as List<dynamic>;
        vipStatus = vip;
        busy = false;
      });
    } catch (e) {
      if (mounted) setState(() { error = e.toString(); busy = false; });
    }
  }

  @override
  void initState() { super.initState(); load(); }

  Future<void> buyVip(Map plan) async {
    try {
      await Api.request('/api/vip/purchase', method: 'POST', auth: true, body: {'planId': plan['id']});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${plan['name']} activated successfully')));
      load();
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }

  Future<void> requestWithdrawal() async {
    final amount = TextEditingController();
    final method = TextEditingController(text: 'Vodafone Cash');
    final account = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Request a payout', style: TextStyle(color: cupcakeInk)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Diamonds (minimum 100)')),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: method.text,
          decoration: const InputDecoration(labelText: 'Payout method'),
          items: const [
            DropdownMenuItem(value: 'Vodafone Cash', child: Text('Vodafone Cash', style: TextStyle(color: cupcakeInk))),
            DropdownMenuItem(value: 'Bank transfer', child: Text('Bank transfer', style: TextStyle(color: cupcakeInk))),
          ],
          onChanged: (v) { if (v != null) setState(() => method.text = v); },
        ),
        const SizedBox(height: 10), TextField(controller: account, decoration: const InputDecoration(labelText: 'Account / wallet reference')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), style: TextButton.styleFrom(foregroundColor: cupcakePink), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Submit'))],
    ));
    if (ok != true) return;
    try {
      await Api.request('/api/wallet/withdrawals', method: 'POST', auth: true, body: {
        'amount': int.parse(amount.text), 'method': method.text.trim(), 'accountRef': account.text.trim(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Request submitted for review')));
      load();
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }

  Future<void> reportUser() async {
    final id = TextEditingController();
    final reason = TextEditingController(text: 'Harassment');
    final details = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Report a user', style: TextStyle(color: cupcakeInk)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: id, decoration: const InputDecoration(labelText: 'User ID')),
        const SizedBox(height: 10), TextField(controller: reason, decoration: const InputDecoration(labelText: 'Reason')),
        const SizedBox(height: 10), TextField(controller: details, maxLines: 3, decoration: const InputDecoration(labelText: 'Details (optional)')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), style: TextButton.styleFrom(foregroundColor: cupcakePink), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Send report'))],
    ));
    if (ok != true) return;
    try {
      await Api.request('/api/reports', method: 'POST', auth: true, body: {
        'reportedId': id.text.trim(), 'reason': reason.text.trim(), 'details': details.text.trim(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report sent to moderation')));
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }

  Future<void> createTopup(String packageId) async {
    try {
      final result = await Api.request('/api/wallet/topups', method: 'POST', auth: true, body: {'packageId': packageId});
      if (!mounted) return;
      final payment = (result['payment'] ?? {}) as Map<String, dynamic>;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(payment['message']?.toString() ?? 'Top-up request created')));
      load();
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('My space'), actions: [
      Container(
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(color: const Color(0xFF34283F), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF57405D))),
        child: Row(children: [const Icon(Icons.toll_rounded, size: 16, color: cupcakeGold), const SizedBox(width: 5), Text('$coinBalance', style: const TextStyle(fontWeight: FontWeight.w900, color: cupcakeInk))]),
      ),
      IconButton(onPressed: load, tooltip: 'Refresh', icon: const Icon(Icons.refresh_rounded)),
      const SizedBox(width: 4),
    ]),
    body: busy && plans.isEmpty ? const Center(child: CircularProgressIndicator(color: cupcakePink)) : RefreshIndicator(
      color: cupcakePink,
      onRefresh: load,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 28), children: [
        if (error != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(error!, style: const TextStyle(color: Color(0xFFFF8A8A), fontSize: 12))),
        _walletHero(),
        const SizedBox(height: 22),
        _sectionTitle('VIP membership', Icons.workspace_premium_rounded),
        _vipCard(),
        if (plans.isEmpty) _panel(child: const Text('VIP plans will appear here when configured by the server.', style: TextStyle(color: cupcakeMuted, fontSize: 12))),
        ...plans.map((p) => _planCard(p)),
        if ((vipStatus['history'] as List? ?? const []).isNotEmpty) ...[
          const SizedBox(height: 6),
          const Text('VIP purchase history', style: TextStyle(fontWeight: FontWeight.w900, color: cupcakeInk, fontSize: 14)),
          const SizedBox(height: 9),
          ...((vipStatus['history'] as List).take(5)).map((item) => _rowCard(
            leading: const Icon(Icons.workspace_premium_outlined, color: cupcakeGold, size: 20),
            title: '${item['planName']} • ${item['durationDays']} days',
            subtitle: 'Expires: ${readableDate(item['expiresAt'])}',
            trailing: '${item['priceCoins']} coins',
          )),
        ],
        const SizedBox(height: 14),
        _sectionTitle('Wallet activity', Icons.account_balance_wallet_rounded),
        if (ledger.isEmpty) _panel(child: const Text('No wallet activity yet', style: TextStyle(color: cupcakeMuted, fontSize: 12))),
        ...ledger.take(12).map((e) => _rowCard(
          leading: const Icon(Icons.receipt_long_rounded, color: cupcakePink, size: 19),
          title: '${e['note'] ?? e['type'] ?? 'Transaction'}',
          subtitle: readableDate(e['createdAt'], withTime: true),
          trailing: '${e['amount'] ?? 0}',
        )),
        const SizedBox(height: 14),
        _sectionTitle('Coin packages', Icons.local_mall_rounded),
        _packageCard('Starter', '1,000 coins', 'EGP 25.00', 'starter', false),
        _packageCard('Friends', '5,000 coins', 'EGP 100.00', 'popular', true),
        _packageCard('Premium', '12,000 coins', 'EGP 200.00', 'premium', false),
        if (topups.isNotEmpty) ...[
          const SizedBox(height: 6),
          const Text('Top-up requests', style: TextStyle(fontWeight: FontWeight.w900, color: cupcakeInk, fontSize: 14)),
          const SizedBox(height: 9),
          ...topups.take(5).map((o) => _rowCard(
            leading: const Icon(Icons.toll_rounded, color: cupcakeGold, size: 19),
            title: '${o['coins']} coins',
            subtitle: readableDate(o['createdAt'], withTime: true),
            trailingWidget: _statusChip('${o['status'] ?? 'PENDING'}'),
          )),
        ],
        const SizedBox(height: 14),
        _sectionTitle('Payout requests', Icons.payments_rounded),
        _panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Turn diamonds into money through Vodafone Cash or a bank transfer. The team reviews every request.', style: TextStyle(color: cupcakeMuted, fontSize: 11.5, height: 1.5)),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(onPressed: requestWithdrawal, icon: const Icon(Icons.add_rounded), label: const Text('Request diamond payout')),
        ])),
        ...withdrawals.map((w) => _rowCard(
          leading: const Icon(Icons.payments_outlined, color: cupcakePink, size: 19),
          title: '${w['amount']} diamonds • ${w['method']}',
          subtitle: readableDate(w['createdAt'], withTime: true),
          trailingWidget: _statusChip('${w['status'] ?? 'PENDING'}'),
        )),
        const SizedBox(height: 14),
        _sectionTitle('Community', Icons.groups_rounded),
        _panel(padding: EdgeInsets.zero, child: ListTile(
          leading: const Icon(Icons.apartment_rounded, color: cupcakePink),
          title: const Text('Agencies & hosts', style: TextStyle(color: cupcakeInk, fontWeight: FontWeight.w700)),
          subtitle: const Text('Join an agency or manage your host team', style: TextStyle(color: cupcakeMuted, fontSize: 11)),
          trailing: const Icon(Icons.chevron_right_rounded, color: cupcakeMuted),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AgencyScreen())),
        )),
        const SizedBox(height: 14),
        _sectionTitle('Safety & support', Icons.shield_rounded),
        _panel(padding: EdgeInsets.zero, child: ListTile(
          leading: const Icon(Icons.flag_outlined, color: cupcakePink),
          title: const Text('Report a user', style: TextStyle(color: cupcakeInk, fontWeight: FontWeight.w700)),
          trailing: const Icon(Icons.chevron_right_rounded, color: cupcakeMuted),
          onTap: reportUser,
        )),
        const Padding(padding: EdgeInsets.all(14), child: Text('Payout requests are reviewed by the Cupcake team. Submitting a request does not mean a payment has been made.', style: TextStyle(color: cupcakeMuted, fontSize: 11, height: 1.5))),
      ]),
    ),
  );

  Widget _walletHero() => Container(
    padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      gradient: const LinearGradient(colors: [Color(0xFF6C3D82), Color(0xFF38254F), Color(0xFF262044)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      border: Border.all(color: Colors.white.withOpacity(.10)),
      boxShadow: [BoxShadow(color: cupcakeBerry.withOpacity(.18), blurRadius: 22, offset: const Offset(0, 10))],
    ),
    child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('YOUR BALANCE', style: TextStyle(color: cupcakeMuted, fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w900)),
        const SizedBox(height: 7),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('$coinBalance', style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900, height: 1)),
          const SizedBox(width: 7),
          const Padding(padding: EdgeInsets.only(bottom: 4), child: Text('coins', style: TextStyle(color: cupcakeGold, fontSize: 12, fontWeight: FontWeight.w800))),
        ]),
        const SizedBox(height: 9),
        Row(children: [
          const Icon(Icons.diamond_rounded, color: cupcakePink, size: 14),
          const SizedBox(width: 5),
          Text('$diamondBalance diamonds', style: const TextStyle(color: Color(0xFFE1CDE9), fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
      ])),
      const Icon(Icons.toll_rounded, color: cupcakeGold, size: 52),
    ]),
  );

  Widget _vipCard() {
    final active = vipStatus['active'] == true;
    return _panel(color: const Color(0xFF2A1B3C), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(color: cupcakeGold.withOpacity(.14), borderRadius: BorderRadius.circular(14), border: Border.all(color: cupcakeGold.withOpacity(.45))),
          child: const Icon(Icons.workspace_premium_rounded, color: cupcakeGold, size: 22),
        ),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(active ? 'VIP ${vipStatus['level']} active' : 'No active VIP', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: cupcakeInk)),
          const SizedBox(height: 2),
          if (vipStatus['expiresAt'] != null)
            Text('Expires: ${readableDate(vipStatus['expiresAt'])}', style: const TextStyle(color: cupcakeMuted, fontSize: 11))
          else
            const Text('Pick a level below to unlock perks', style: TextStyle(color: cupcakeMuted, fontSize: 11)),
        ])),
      ]),
      const SizedBox(height: 13),
      Wrap(spacing: 7, runSpacing: 7, children: [
        if (vipStatus['perks']?['badge'] == true) _perk('VIP badge', Icons.verified_rounded),
        if (vipStatus['perks']?['profileFrame'] == true) _perk('Profile frame', Icons.crop_square_rounded),
        if (vipStatus['perks']?['nameColor'] == true) _perk('Name color', Icons.palette_rounded),
        if (vipStatus['perks']?['exclusiveGiftEffects'] == true) _perk('Gift effects', Icons.card_giftcard_rounded),
        if (vipStatus['perks']?['roomEntranceEffect'] == true) _perk('Entrance effect', Icons.auto_awesome_rounded),
        if (vipStatus['perks']?['prioritySupport'] == true) _perk('Priority support', Icons.support_agent_rounded),
        if (vipStatus['perks']?['animatedProfile'] == true) _perk('Animated profile', Icons.animation_rounded),
        if (vipStatus['perks']?['exclusiveRoomTheme'] == true) _perk('Exclusive room theme', Icons.meeting_room_rounded),
        if (vipStatus['perks']?['royalCrown'] == true) _perk('Royal Crown', Icons.workspace_premium_rounded),
      ]),
    ]));
  }

  Widget _planCard(dynamic p) {
    final level = p['level'] as int;
    final active = vipStatus['active'] == true;
    final current = active && level == (vipStatus['level'] as int);
    final lower = active && level < (vipStatus['level'] as int);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(13, 13, 12, 13),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: current ? cupcakeGold : cupcakeLine, width: current ? 1.4 : 1),
        gradient: const LinearGradient(colors: [Color(0xFF2B203C), Color(0xFF171322)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Row(children: [
        Container(
          width: 46, height: 46,
          decoration: BoxDecoration(shape: BoxShape.circle, color: cupcakeLilac.withOpacity(.16), border: Border.all(color: cupcakeLilac.withOpacity(.55))),
          child: Center(child: Text('V$level', style: const TextStyle(fontWeight: FontWeight.w900, color: cupcakeInk, fontSize: 13))),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${p['name']}', style: const TextStyle(color: cupcakeInk, fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 3),
          Text('${p['benefits']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: cupcakeMuted, fontSize: 10.5, height: 1.35)),
          const SizedBox(height: 5),
          Text('${p['priceCoins']} coins • ${p['durationDays']} days', style: const TextStyle(color: cupcakeGold, fontSize: 11, fontWeight: FontWeight.w800)),
        ])),
        const SizedBox(width: 8),
        if (current)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: cupcakeGold.withOpacity(.16), borderRadius: BorderRadius.circular(20), border: Border.all(color: cupcakeGold)),
            child: const Text('Current', style: TextStyle(color: cupcakeGold, fontSize: 10, fontWeight: FontWeight.w900)),
          )
        else
          FilledButton(
            onPressed: lower ? null : () => buyVip(p),
            style: FilledButton.styleFrom(backgroundColor: cupcakeBerry, minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 16)),
            child: Text(lower ? 'Lower' : 'Buy', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          ),
      ]),
    );
  }

  Widget _packageCard(String name, String coins, String price, String id, bool featured) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.fromLTRB(15, 13, 13, 13),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      color: cupcakePanel,
      border: Border.all(color: featured ? cupcakeGold : cupcakeLine, width: featured ? 1.3 : 1),
    ),
    child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(coins, style: const TextStyle(color: cupcakeGold, fontSize: 17, fontWeight: FontWeight.w900)),
          if (featured) ...[
            const SizedBox(width: 8),
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: cupcakeGold, borderRadius: BorderRadius.circular(20)), child: const Text('POPULAR', style: TextStyle(color: Color(0xFF33213A), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: .5))),
          ],
        ]),
        const SizedBox(height: 3),
        Text('$name • $price', style: const TextStyle(color: cupcakeMuted, fontSize: 11)),
      ])),
      FilledButton.tonal(onPressed: () => createTopup(id), child: const Text('Request', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800))),
    ]),
  );

  Widget _statusChip(String status) {
    final pending = status.toUpperCase() == 'PENDING';
    final color = pending ? cupcakeGold : const Color(0xFF55D6A0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: color.withOpacity(.14), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withOpacity(.7))),
      child: Text(status, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w900)),
    );
  }

  Widget _panel({required Widget child, EdgeInsets padding = const EdgeInsets.all(16), Color? color}) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: padding,
    decoration: BoxDecoration(color: color ?? cupcakePanel, borderRadius: BorderRadius.circular(20), border: Border.all(color: cupcakeLine)),
    child: child,
  );

  Widget _rowCard({required Widget leading, required String title, String? subtitle, String? trailing, Widget? trailingWidget}) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    decoration: BoxDecoration(color: cupcakePanel, borderRadius: BorderRadius.circular(16), border: Border.all(color: cupcakeLine)),
    child: ListTile(
      dense: true,
      leading: leading,
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: cupcakeInk, fontSize: 12.5, fontWeight: FontWeight.w700)),
      subtitle: subtitle == null ? null : Text(subtitle, style: const TextStyle(color: cupcakeMuted, fontSize: 10.5)),
      trailing: trailingWidget ?? (trailing == null ? null : Text(trailing, style: const TextStyle(color: cupcakeGold, fontSize: 12, fontWeight: FontWeight.w800))),
    ),
  );

  Widget _perk(String label, IconData icon) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(color: const Color(0xFF3A2B49), borderRadius: BorderRadius.circular(20), border: Border.all(color: cupcakeLine)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 14, color: cupcakePink), const SizedBox(width: 5), Text(label, style: const TextStyle(color: cupcakeInk, fontSize: 10.5, fontWeight: FontWeight.w600))]),
  );

  Widget _sectionTitle(String title, IconData icon) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 9),
    child: Row(children: [Icon(icon, color: cupcakePink, size: 20), const SizedBox(width: 8), Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: cupcakeInk))]),
  );
}
