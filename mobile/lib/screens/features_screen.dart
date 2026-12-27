import 'package:flutter/material.dart';
import '../services/api.dart';
import '../services/dates.dart';
import '../l10n/s.dart';
import '../theme/cream.dart';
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${plan['name']} اتفعلت')));
      load();
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }

  Future<void> requestWithdrawal() async {
    final amount = TextEditingController();
    final method = TextEditingController(text: 'Vodafone Cash');
    final account = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text(S.requestPayout, style: TextStyle(color: C.ink)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '${S.diamonds} (${'الحد الأدنى'} 100)')),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: method.text,
          decoration: const InputDecoration(labelText: 'طريقة السحب'),
          items: const [
            DropdownMenuItem(value: 'Vodafone Cash', child: Text('فودافون كاش', style: TextStyle(color: C.ink))),
            DropdownMenuItem(value: 'Bank transfer', child: Text('تحويل بنكي', style: TextStyle(color: C.ink))),
          ],
          onChanged: (v) { if (v != null) setState(() => method.text = v); },
        ),
        const SizedBox(height: 10), TextField(controller: account, decoration: const InputDecoration(labelText: 'رقم المحفظة أو الحساب')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), style: TextButton.styleFrom(foregroundColor: C.goldDeep), child: const Text(S.cancel)),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ابعت'))],
    ));
    if (ok != true) return;
    try {
      await Api.request('/api/wallet/withdrawals', method: 'POST', auth: true, body: {
        'amount': int.parse(amount.text), 'method': method.text.trim(), 'accountRef': account.text.trim(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('الطلب اتبعت للمراجعة')));
      load();
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }

  Future<void> reportUser() async {
    final id = TextEditingController();
    final reason = TextEditingController(text: 'Harassment');
    final details = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text(S.reportUser, style: TextStyle(color: C.ink)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: id, decoration: const InputDecoration(labelText: 'معرف المستخدم')),
        const SizedBox(height: 10), TextField(controller: reason, decoration: const InputDecoration(labelText: 'السبب')),
        const SizedBox(height: 10), TextField(controller: details, maxLines: 3, decoration: const InputDecoration(labelText: 'تفاصيل (اختياري)')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), style: TextButton.styleFrom(foregroundColor: C.goldDeep), child: const Text(S.cancel)),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ابعت البلاغ'))],
    ));
    if (ok != true) return;
    try {
      await Api.request('/api/reports', method: 'POST', auth: true, body: {
        'reportedId': id.text.trim(), 'reason': reason.text.trim(), 'details': details.text.trim(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('البلاغ اتبعت للمراجعة')));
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
    appBar: AppBar(title: const Text(S.mySpace), actions: [
      Padding(
        padding: const EdgeInsets.only(left: 10),
        child: Center(child: GoldPill(text: '$coinBalance')),
      ),
      IconButton(onPressed: load, tooltip: S.refresh, icon: const Icon(Icons.refresh_rounded)),
    ]),
    body: busy && plans.isEmpty
        ? const Center(child: CircularProgressIndicator(color: C.goldDeep))
        : RefreshIndicator(
            color: C.goldDeep,
            onRefresh: load,
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 26), children: [
              if (error != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(error!, style: const TextStyle(color: C.danger, fontSize: 12))),
              _balanceCard(),
              const SizedBox(height: 20),
              _sectionTitle(S.vipMembership, Icons.workspace_premium_rounded),
              _vipCard(),
              if (plans.isEmpty) Panel(child: const Text('خطط VIP هتظهر هنا أول ما تتظبط من السيرفر.', style: TextStyle(color: C.muted, fontSize: 12))),
              ...plans.map((p) => _planCard(p)),
              if ((vipStatus['history'] as List? ?? const []).isNotEmpty) ...[
                const SizedBox(height: 4),
                const Text(S.vipHistory, style: TextStyle(fontWeight: FontWeight.w900, color: C.ink, fontSize: 13.5)),
                const SizedBox(height: 8),
                ...((vipStatus['history'] as List).take(5)).map((item) => _rowCard(
                      leading: const Icon(Icons.workspace_premium_outlined, color: C.goldDeep, size: 19),
                      title: '${item['planName']} • ${item['durationDays']} يوم',
                      subtitle: '${S.expires} ${readableDate(item['expiresAt'])}',
                      trailing: '${item['priceCoins']} ${S.coins}',
                    )),
              ],
              const SizedBox(height: 12),
              _sectionTitle(S.walletActivity, Icons.account_balance_wallet_rounded),
              if (ledger.isEmpty) Panel(child: const Text(S.noActivity, style: TextStyle(color: C.muted, fontSize: 12))),
              ...ledger.take(12).map((e) => _rowCard(
                    leading: const Icon(Icons.receipt_long_rounded, color: C.purple, size: 18),
                    title: '${e['note'] ?? e['type'] ?? ''}',
                    subtitle: readableDate(e['createdAt'], withTime: true),
                    trailing: '${e['amount'] ?? 0}',
                  )),
              const SizedBox(height: 12),
              _sectionTitle(S.coinPackages, Icons.local_mall_rounded),
              _packageCard('1,000', 'EGP 25.00', 'starter', false),
              _packageCard('5,000', 'EGP 100.00', 'popular', true),
              _packageCard('12,000', 'EGP 200.00', 'premium', false),
              if (topups.isNotEmpty) ...[
                const SizedBox(height: 4),
                const Text(S.topupRequests, style: TextStyle(fontWeight: FontWeight.w900, color: C.ink, fontSize: 13.5)),
                const SizedBox(height: 8),
                ...topups.take(5).map((o) => _rowCard(
                      leading: const Icon(Icons.monetization_on_rounded, color: C.goldDeep, size: 18),
                      title: '${o['coins']} ${S.coins}',
                      subtitle: readableDate(o['createdAt'], withTime: true),
                      trailingWidget: _statusChip('${o['status'] ?? 'PENDING'}'),
                    )),
              ],
              const SizedBox(height: 12),
              _sectionTitle(S.payoutRequests, Icons.payments_rounded),
              Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text(S.payoutBody, style: TextStyle(color: C.muted, fontSize: 11.5, height: 1.55)),
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(onPressed: requestWithdrawal, icon: const Icon(Icons.add_rounded, size: 18), label: const Text(S.requestPayout)),
                ]),
              ),
              ...withdrawals.map((w) => _rowCard(
                    leading: const Icon(Icons.payments_outlined, color: C.purple, size: 18),
                    title: '${w['amount']} ${S.diamonds} • ${w['method']}',
                    subtitle: readableDate(w['createdAt'], withTime: true),
                    trailingWidget: _statusChip('${w['status'] ?? 'PENDING'}'),
                  )),
              const SizedBox(height: 12),
              _sectionTitle(S.community, Icons.groups_rounded),
              Panel(
                padding: EdgeInsets.zero,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AgencyScreen())),
                child: ListTile(
                  leading: const Icon(Icons.apartment_rounded, color: C.goldDeep),
                  title: const Text(S.agencies, style: TextStyle(color: C.ink, fontWeight: FontWeight.w800, fontSize: 13.5)),
                  subtitle: const Text(S.agenciesBody, style: TextStyle(color: C.muted, fontSize: 11)),
                  trailing: const Icon(Icons.chevron_left_rounded, color: C.muted),
                ),
              ),
              const SizedBox(height: 12),
              _sectionTitle(S.safety, Icons.shield_rounded),
              Panel(
                padding: EdgeInsets.zero,
                onTap: reportUser,
                child: const ListTile(
                  leading: Icon(Icons.flag_outlined, color: C.goldDeep),
                  title: Text(S.reportUser, style: TextStyle(color: C.ink, fontWeight: FontWeight.w800, fontSize: 13.5)),
                  trailing: Icon(Icons.chevron_left_rounded, color: C.muted),
                ),
              ),
              const Padding(padding: EdgeInsets.all(14), child: Text(S.payoutNote, style: TextStyle(color: C.muted, fontSize: 11, height: 1.55))),
            ]),
          ),
  );

  Widget _balanceCard() => Container(
    padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: C.gold),
      gradient: const LinearGradient(colors: [Color(0xFFFBF1DA), Color(0xFFF3E2BE)], begin: Alignment.topLeft, end: Alignment.bottomRight),
    ),
    child: Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text(S.yourBalance, style: TextStyle(color: C.muted, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
          const SizedBox(height: 6),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('$coinBalance', style: const TextStyle(color: C.ink, fontSize: 30, fontWeight: FontWeight.w900, height: 1)),
            const SizedBox(width: 6),
            const Padding(padding: EdgeInsets.only(bottom: 3), child: Text(S.coins, style: TextStyle(color: C.goldDeep, fontSize: 12, fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            const Icon(Icons.diamond_rounded, color: C.purple, size: 14),
            const SizedBox(width: 5),
            Text('$diamondBalance ${S.diamonds}', style: const TextStyle(color: C.muted, fontSize: 11, fontWeight: FontWeight.w700)),
          ]),
        ]),
      ),
      const Icon(Icons.monetization_on_rounded, color: C.gold, size: 48),
    ]),
  );

  Widget _vipCard() {
    final active = vipStatus['active'] == true;
    return Panel(
      margin: const EdgeInsets.only(bottom: 10),
      color: C.cream,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.gold)),
            child: const Icon(Icons.workspace_premium_rounded, color: C.goldDeep, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(active ? '${S.vipActive} • VIP ${vipStatus['level']}' : S.noActiveVip, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: C.ink)),
              const SizedBox(height: 2),
              if (vipStatus['expiresAt'] != null)
                Text('${S.expires} ${readableDate(vipStatus['expiresAt'])}', style: const TextStyle(color: C.muted, fontSize: 11))
              else
                const Text(S.pickLevel, style: TextStyle(color: C.muted, fontSize: 11)),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 7, runSpacing: 7, children: [
          if (vipStatus['perks']?['badge'] == true) _perk('شارة VIP', Icons.verified_rounded),
          if (vipStatus['perks']?['profileFrame'] == true) _perk('إطار الحساب', Icons.crop_square_rounded),
          if (vipStatus['perks']?['nameColor'] == true) _perk('لون الاسم', Icons.palette_rounded),
          if (vipStatus['perks']?['exclusiveGiftEffects'] == true) _perk('تأثيرات الهدايا', Icons.card_giftcard_rounded),
          if (vipStatus['perks']?['roomEntranceEffect'] == true) _perk('دخول الغرفة', Icons.auto_awesome_rounded),
          if (vipStatus['perks']?['prioritySupport'] == true) _perk('دعم أسرع', Icons.support_agent_rounded),
          if (vipStatus['perks']?['animatedProfile'] == true) _perk('حساب متحرك', Icons.animation_rounded),
          if (vipStatus['perks']?['exclusiveRoomTheme'] == true) _perk('ثيم غرفة خاص', Icons.meeting_room_rounded),
          if (vipStatus['perks']?['royalCrown'] == true) _perk('التاج الملكي', Icons.workspace_premium_rounded),
        ]),
      ]),
    );
  }

  Widget _planCard(dynamic p) {
    final level = p['level'] as int;
    final active = vipStatus['active'] == true;
    final current = active && level == (vipStatus['level'] as int);
    final lower = active && level < (vipStatus['level'] as int);
    return Panel(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(shape: BoxShape.circle, color: C.cream, border: Border.all(color: current ? C.goldDeep : C.gold)),
          child: Center(child: Text('V$level', textDirection: TextDirection.ltr, style: const TextStyle(fontWeight: FontWeight.w900, color: C.goldDeep, fontSize: 12))),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${p['name']}', textDirection: TextDirection.ltr, style: const TextStyle(color: C.ink, fontWeight: FontWeight.w900, fontSize: 12.5)),
            const SizedBox(height: 3),
            Text('${p['benefits']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.muted, fontSize: 10.5, height: 1.4)),
            const SizedBox(height: 5),
            Text('${p['priceCoins']} ${S.coins} • ${p['durationDays']} يوم', style: const TextStyle(color: C.goldDeep, fontSize: 11, fontWeight: FontWeight.w800)),
          ]),
        ),
        const SizedBox(width: 8),
        if (current)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: C.cream, borderRadius: BorderRadius.circular(20), border: Border.all(color: C.goldDeep)),
            child: const Text(S.current, style: TextStyle(color: C.goldDeep, fontSize: 10, fontWeight: FontWeight.w900)),
          )
        else
          FilledButton(
            onPressed: lower ? null : () => buyVip(p),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 36), padding: const EdgeInsets.symmetric(horizontal: 16)),
            child: Text(lower ? S.lower : S.buy, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
          ),
      ]),
    );
  }

  Widget _packageCard(String coins, String price, String id, bool featured) => Panel(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        color: featured ? C.cream : C.surface,
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(coins, textDirection: TextDirection.ltr, style: const TextStyle(color: C.goldDeep, fontSize: 16, fontWeight: FontWeight.w900)),
                const SizedBox(width: 5),
                const Text(S.coins, style: TextStyle(color: C.muted, fontSize: 11, fontWeight: FontWeight.w700)),
                if (featured) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: C.gold, borderRadius: BorderRadius.circular(20)),
                    child: const Text('الأكثر طلبًا', style: TextStyle(color: Color(0xFF5A4212), fontSize: 8.5, fontWeight: FontWeight.w900)),
                  ),
                ],
              ]),
              const SizedBox(height: 3),
              Text(price, textDirection: TextDirection.ltr, style: const TextStyle(color: C.muted, fontSize: 11)),
            ]),
          ),
          FilledButton.tonal(onPressed: () => createTopup(id), child: const Text(S.request, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900))),
        ]),
      );

  Widget _statusChip(String status) {
    final pending = status.toUpperCase() == 'PENDING';
    final color = pending ? C.goldDeep : C.greenDeep;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withValues(alpha: .6))),
      child: Text(status, textDirection: TextDirection.ltr, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w900)),
    );
  }

  Widget _rowCard({required Widget leading, required String title, String? subtitle, String? trailing, Widget? trailingWidget}) => Panel(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(children: [
          leading,
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.ink, fontSize: 12.5, fontWeight: FontWeight.w700)),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(color: C.muted, fontSize: 10.5)),
              ],
            ]),
          ),
          if (trailingWidget != null)
            trailingWidget
          else if (trailing != null)
            Text(trailing, textDirection: TextDirection.ltr, style: const TextStyle(color: C.goldDeep, fontSize: 12, fontWeight: FontWeight.w900)),
        ]),
      );

  Widget _perk(String label, IconData icon) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: C.line)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 13, color: C.goldDeep),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: C.ink, fontSize: 10.5, fontWeight: FontWeight.w700)),
        ]),
      );

  Widget _sectionTitle(String title, IconData icon) => Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 9),
        child: Row(children: [
          Icon(icon, color: C.goldDeep, size: 19),
          const SizedBox(width: 7),
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: C.ink)),
        ]),
      );
}
