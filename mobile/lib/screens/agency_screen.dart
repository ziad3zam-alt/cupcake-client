import 'package:flutter/material.dart';
import '../main.dart';
import '../services/api.dart';

class AgencyScreen extends StatefulWidget {
  const AgencyScreen({super.key});
  @override
  State<AgencyScreen> createState() => _AgencyScreenState();
}

class _AgencyScreenState extends State<AgencyScreen> {
  Map<String, dynamic>? data;
  bool loading = true;
  String? error;
  final code = TextEditingController();
  final name = TextEditingController();
  final invite = TextEditingController();
  final rate = TextEditingController();

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    try {
      final result = await Api.request('/api/agencies/mine', auth: true) as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          data = result;
          loading = false;
          error = null;
          final bps = ((result['agency']?['commissionBps'] ?? 1000) as num).toDouble();
          rate.text = (bps / 100).toStringAsFixed(1);
        });
      }
    } catch (e) { if (mounted) setState(() { loading = false; error = e.toString(); }); }
  }

  Future<void> join() async {
    try {
      await Api.request('/api/agencies/join', method: 'POST', auth: true, body: {'code': code.text.trim()});
      code.clear(); await load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('You joined the agency.')));
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }

  Future<void> create() async {
    try {
      await Api.request('/api/agencies', method: 'POST', auth: true, body: {'name': name.text.trim(), 'code': invite.text.trim().toUpperCase()});
      await load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Agency created successfully.')));
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }

  Future<void> saveRate() async {
    final percent = double.tryParse(rate.text.trim());
    if (percent == null || percent < 0 || percent > 30) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Rate must be between 0% and 30%.')));
      return;
    }
    try {
      await Api.request('/api/agencies/mine/commission-rate', method: 'PATCH', auth: true,
        body: {'commissionBps': (percent * 100).round()});
      await load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Commission rate updated.')));
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }

  Future<void> removeHost(String userId) async {
    try {
      await Api.request('/api/agencies/mine/members/$userId', method: 'DELETE', auth: true);
      await load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Host removed from the agency.')));
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }

  Future<void> leave() async {
    try {
      await Api.request('/api/agencies/leave', method: 'POST', auth: true);
      await load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('You left the agency.')));
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }

  @override
  void dispose() { code.dispose(); name.dispose(); invite.dispose(); rate.dispose(); super.dispose(); }

  Widget _stat(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(color: Colors.white70)),
      Text(value, style: const TextStyle(fontWeight: FontWeight.bold, color: cupcakeInk)),
    ]),
  );

  Widget _roleChip(String role) => Chip(
    backgroundColor: const Color(0xFF34283F),
    side: const BorderSide(color: Colors.white24),
    label: Text(role, style: const TextStyle(color: Colors.white70)),
  );

  @override
  Widget build(BuildContext context) {
    final agency = data?['agency'];
    final isOwner = data?['isOwner'] == true;
    final stats = (data?['stats'] ?? {}) as Map;
    return Scaffold(appBar: AppBar(title: const Text('Agencies & hosts')),
      body: loading ? const Center(child: CircularProgressIndicator(color: cupcakeBerry)) : ListView(padding: const EdgeInsets.all(18), children: [
        if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
        Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF35143F), Color(0xFF92558D)]), borderRadius: BorderRadius.circular(20)),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Grow together 🧁', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)), SizedBox(height: 6), Text('Join an agency, build your host team and grow your voice community.', style: TextStyle(color: Colors.white70))])),
        const SizedBox(height: 18),
        if (agency != null) ...[
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(agency['name'] ?? 'My agency', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: cupcakeInk)),
            const SizedBox(height: 8),
            Text(isOwner ? 'Agency owner' : 'Host member', style: const TextStyle(color: Colors.white70)),
            if (isOwner) ...[
              const SizedBox(height: 10), const Text('Invite code', style: TextStyle(color: Colors.white70)),
              SelectableText(agency['code'] ?? '', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 2, color: cupcakeInk)),
              const Divider(),
              Text('Team members (${(agency['members'] as List?)?.length ?? 0})', style: const TextStyle(fontWeight: FontWeight.bold, color: cupcakeInk)),
              ...((agency['members'] as List?) ?? []).map((m) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(backgroundColor: Color(0xFF34283F), child: Icon(Icons.person, color: cupcakeInk)),
                title: Text(m['username'] ?? 'Host', style: const TextStyle(color: cupcakeInk)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  _roleChip(m['role'] ?? 'HOST'),
                  if (m['role'] == 'HOST') IconButton(tooltip: 'Remove host', onPressed: () => removeHost(m['id']), icon: const Icon(Icons.person_remove_alt_1, color: Colors.white60)),
                ]),
              )),
              const Divider(),
              const Text('Commission rate', style: TextStyle(fontWeight: FontWeight.bold, color: cupcakeInk)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: TextField(controller: rate, keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Percent (0–30%)', suffixText: '%'))),
                const SizedBox(width: 10),
                FilledButton(onPressed: saveRate, child: const Text('Save')),
              ]),
              const SizedBox(height: 12),
              _stat('Hosts', '${stats['hosts'] ?? 0}'),
              _stat('Pending commission', '${stats['accruedCoins'] ?? 0} coins'),
              _stat('Marked paid', '${stats['paidCoins'] ?? 0} coins'),
              const SizedBox(height: 8),
              const Text('Recent commission activity', style: TextStyle(fontWeight: FontWeight.bold, color: cupcakeInk)),
              ...((data?['recentCommissions'] as List?) ?? []).take(8).map((c) => ListTile(
                dense: true, contentPadding: EdgeInsets.zero,
                title: Text(c['host']?['username'] ?? 'Host', style: const TextStyle(color: cupcakeInk)),
                subtitle: Text(c['status'] ?? 'ACCRUED', style: const TextStyle(color: Colors.white60)),
                trailing: Text('+${c['commissionCoins']}', style: const TextStyle(fontWeight: FontWeight.bold, color: cupcakeInk)),
              )),
            ] else ...[
              const SizedBox(height: 6),
              Text('Agency code: ${agency['code'] ?? ''}', style: const TextStyle(color: cupcakeInk)),
              const SizedBox(height: 12),
              _stat('Your agency commission', '${stats['ownCommissionCoins'] ?? 0} coins'),
              const SizedBox(height: 8),
              OutlinedButton.icon(onPressed: leave, icon: const Icon(Icons.logout, color: cupcakePink), label: const Text('Leave agency', style: TextStyle(color: cupcakePink))),
            ],
          ]))),
        ] else ...[
          const Text('Join an agency', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: cupcakeInk)),
          const SizedBox(height: 8), TextField(controller: code, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Agency invite code', prefixIcon: Icon(Icons.key))),
          const SizedBox(height: 10), FilledButton.icon(onPressed: join, icon: const Icon(Icons.group_add), label: const Text('Join agency')),
          const SizedBox(height: 24), const Text('Want to own an agency?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: cupcakeInk)),
          const Text('Agency creation is enabled for accounts assigned the AGENT role by an administrator.', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 10), TextField(controller: name, decoration: const InputDecoration(labelText: 'Agency name')),
          const SizedBox(height: 10), TextField(controller: invite, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Invite code (5–16 letters/numbers)')),
          const SizedBox(height: 10), FilledButton.tonal(onPressed: create, child: const Text('Create agency')),
        ],
        const SizedBox(height: 20), const Text('Commissions are tracked as Cupcake coins. Marking a commission paid is an admin accounting action only; real-world cash payouts and payment-provider settlement are not connected.', style: TextStyle(fontSize: 12, color: Colors.white60)),
      ]));
  }
}
