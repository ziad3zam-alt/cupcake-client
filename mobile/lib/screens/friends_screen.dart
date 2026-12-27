import 'package:flutter/material.dart';
import '../main.dart';
import '../services/api.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});
  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> with SingleTickerProviderStateMixin {
  late final TabController tabs;
  final search = TextEditingController();
  List<dynamic> friends = [], results = [], incoming = [], outgoing = [];
  bool loading = true, searching = false;
  String? error;

  @override
  void initState() { super.initState(); tabs = TabController(length: 3, vsync: this); load(); }
  @override
  void dispose() { tabs.dispose(); search.dispose(); super.dispose(); }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final values = await Future.wait([
        Api.request('/api/friends', auth: true),
        Api.request('/api/friends/requests', auth: true),
      ]);
      if (!mounted) return;
      final req = values[1] as Map<String, dynamic>;
      setState(() { friends = values[0] as List<dynamic>; incoming = req['incoming'] ?? []; outgoing = req['outgoing'] ?? []; loading = false; });
    } catch (e) { if (mounted) setState(() { error = e.toString(); loading = false; }); }
  }

  Future<void> find(String q) async {
    if (q.trim().length < 2) { setState(() { results = []; searching = false; }); return; }
    setState(() => searching = true);
    try {
      final data = await Api.request('/api/users/search?q=${Uri.encodeQueryComponent(q.trim())}', auth: true);
      if (mounted) setState(() { results = data as List<dynamic>; searching = false; });
    } catch (_) { if (mounted) setState(() => searching = false); }
  }

  Future<void> action(String path, {String method = 'POST', Map<String, dynamic>? body}) async {
    try { await Api.request(path, method: method, auth: true, body: body); await load(); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Friends'), actions: [IconButton(onPressed: load, icon: const Icon(Icons.refresh))], bottom: TabBar(controller: tabs, labelColor: cupcakeBerry, unselectedLabelColor: Colors.white60, indicatorColor: cupcakeBerry, tabs: const [Tab(text: 'Friends'), Tab(text: 'Requests'), Tab(text: 'Find people')])),
    body: loading ? const Center(child: CircularProgressIndicator(color: cupcakeBerry)) : error != null ? Center(child: Text(error!)) : TabBarView(controller: tabs, children: [
      _list(friends, empty: 'Your friend list is waiting for its first hello.'),
      _requests(),
      _discover(),
    ]),
  );

  Widget _list(List<dynamic> items, {required String empty}) => RefreshIndicator(onRefresh: load, child: items.isEmpty ? ListView(children: [const SizedBox(height: 110), Icon(Icons.people_outline, size: 58, color: cupcakeLilac), const SizedBox(height: 12), Center(child: Text(empty, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60)))]) : ListView.builder(itemCount: items.length, itemBuilder: (_, i) => _person(items[i], trailing: items == friends ? IconButton(icon: const Icon(Icons.person_remove_outlined), onPressed: () => action('/api/friends/${items[i]['id']}', method: 'DELETE')) : null)));

  Widget _requests() => RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(14), children: [
    const Text('Incoming requests', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: cupcakeInk)),
    if (incoming.isEmpty) const Padding(padding: EdgeInsets.all(18), child: Text('No new requests.', style: TextStyle(color: Colors.white60))),
    ...incoming.map((r) => _person(r['sender'], trailing: Row(mainAxisSize: MainAxisSize.min, children: [IconButton(icon: const Icon(Icons.check_circle, color: Colors.green), onPressed: () => action('/api/friends/requests/${r['id']}/accept')), IconButton(icon: const Icon(Icons.close, color: Colors.redAccent), onPressed: () => action('/api/friends/requests/${r['id']}/decline'))]))),
    const SizedBox(height: 20), const Text('Sent requests', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: cupcakeInk)),
    if (outgoing.isEmpty) const Padding(padding: EdgeInsets.all(18), child: Text('No pending sent requests.', style: TextStyle(color: Colors.white60))),
    ...outgoing.map((r) => _person(r['receiver'], trailing: const Chip(label: Text('Pending')))),
  ]));

  Widget _discover() => Column(children: [Padding(padding: const EdgeInsets.all(14), child: TextField(controller: search, onChanged: find, decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search by name or username'))), if (searching) const LinearProgressIndicator(color: cupcakeBerry), Expanded(child: results.isEmpty ? const Center(child: Text('Search for people to meet on Cupcake.', style: TextStyle(color: Colors.white60))) : ListView(children: results.map((u) => _person(u, trailing: FilledButton.tonal(onPressed: () => action('/api/friends/requests', body: {'userId': u['id']}), child: const Text('Add')))).toList()))]);

  Widget _person(dynamic user, {Widget? trailing}) {
    if (user == null) return const SizedBox.shrink();
    final name = (user['displayName'] ?? '').toString().trim();
    final username = user['username'] ?? 'Cupcake user';
    return ListTile(leading: CircleAvatar(backgroundColor: const Color(0xFF34283F), backgroundImage: user['avatarUrl'] != null ? NetworkImage(user['avatarUrl']) : null, child: user['avatarUrl'] == null ? const Icon(Icons.person, color: cupcakeBerry) : null), title: Text(name.isEmpty ? username : name, style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Text('@$username'), trailing: trailing);
  }
}
