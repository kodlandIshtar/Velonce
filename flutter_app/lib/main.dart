import 'dart:io';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _ink = Color(0xFF111827);
const _muted = Color(0xFF64748B);
const _line = Color(0xFFE2E8F0);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  final prefs = await SharedPreferences.getInstance();
  final directory = await getApplicationSupportDirectory();
  final cookies = PersistCookieJar(
    storage: FileStorage('${directory.path}${Platform.pathSeparator}cookies'),
  );
  runApp(VelonceApp(prefs: prefs, cookies: cookies));
}

class VelonceApp extends StatefulWidget {
  const VelonceApp({super.key, required this.prefs, required this.cookies});
  final SharedPreferences prefs;
  final PersistCookieJar cookies;

  @override
  State<VelonceApp> createState() => _VelonceAppState();
}

class _VelonceAppState extends State<VelonceApp> {
  late String _baseUrl;
  late Dio _dio;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _baseUrl = widget.prefs.getString('api_base_url') ?? '';
    _configureDio();
    _ready = true;
  }

  void _configureDio() {
    _dio = Dio(BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      validateStatus: (status) => status != null && status < 500,
    ));
    _dio.interceptors.add(CookieManager(widget.cookies));
  }

  Future<void> _saveBaseUrl(String value) async {
    final parsed = Uri.tryParse(value.trim());
    if (parsed == null || !parsed.hasScheme || parsed.host.isEmpty ||
        !{'https', 'http'}.contains(parsed.scheme)) {
      throw const FormatException('Masukkan URL lengkap, contoh https://nama-project.vercel.app');
    }
    _baseUrl = value.trim().replaceFirst(RegExp(r'/+$'), '');
    await widget.prefs.setString('api_base_url', _baseUrl);
    _configureDio();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Velonce',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: _ink, primary: _ink),
          scaffoldBackgroundColor: const Color(0xFFF8FAFC),
          appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: _ink),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: _line)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: _line)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: const BorderSide(color: _ink, width: 1.5)),
          ),
        ),
        home: !_ready
            ? const Scaffold(body: Center(child: CircularProgressIndicator()))
            : _baseUrl.isEmpty
                ? _ServerSetup(onSave: _saveBaseUrl)
                : HomePage(dio: _dio, baseUrl: _baseUrl, onServerChanged: _saveBaseUrl),
      );
}

class Category {
  const Category(this.key, this.label, this.tag, this.title, this.description,
      this.nameLabel, this.detailLabel, this.deadlineLabel);
  final String key, label, tag, title, description, nameLabel, detailLabel, deadlineLabel;
  static const all = [
    Category('PESANAN', 'Pesanan', '[PESANAN & TUGAS]', 'Catat Pesanan & Tugas Tim',
        'Kelola pesanan dan pekerjaan tim dalam satu daftar.', 'Nama pelanggan & keperluan',
        'Detail pekerjaan & penanggung jawab', 'Tanggal tenggat'),
    Category('PELANGGAN', 'Pelanggan', '[PELANGGAN TETAP]', 'Tambah Pelanggan Tetap',
        'Simpan pelanggan yang sering memesan.', 'Nama pelanggan / instansi',
        'Riwayat pesanan & jadwal', 'Jadwal berikutnya'),
    Category('RENCANA', 'Rencana Usaha', '[RENCANA USAHA]', 'Catat Rencana Usaha',
        'Ubah ide pengembangan usaha menjadi langkah yang tercatat.', 'Nama ide / inovasi',
        'Tahapan dan kebutuhan', 'Target tanggal'),
  ];
}

class _ServerSetup extends StatefulWidget {
  const _ServerSetup({required this.onSave});
  final Future<void> Function(String) onSave;
  @override
  State<_ServerSetup> createState() => _ServerSetupState();
}

class _ServerSetupState extends State<_ServerSetup> {
  final _controller = TextEditingController();
  bool _saving = false;
  String? _error;
  Future<void> _submit() async {
    setState(() { _saving = true; _error = null; });
    try { await widget.onSave(_controller.text); }
    on FormatException catch (e) { setState(() => _error = e.message); }
    finally { if (mounted) setState(() => _saving = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440), child: _Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const _Brand(), const SizedBox(height: 28), const Text('Hubungkan website', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8), const Text('Masukkan alamat deployment Vercel Velonce agar aplikasi memakai akun dan database yang sama.', style: TextStyle(color: _muted, height: 1.5)),
            const SizedBox(height: 20), TextField(controller: _controller, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'URL website Vercel', hintText: 'https://nama-project.vercel.app')),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: const TextStyle(color: Colors.red))),
            const SizedBox(height: 16), SizedBox(width: double.infinity, child: FilledButton(onPressed: _saving ? null : _submit, child: Text(_saving ? 'Menyimpan…' : 'Sambungkan'))),
          ])),
        ))),
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.dio, required this.baseUrl, required this.onServerChanged});
  final Dio dio;
  final String baseUrl;
  final Future<void> Function(String) onServerChanged;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Map<String, dynamic>? _user;
  List<Map<String, dynamic>> _orders = [];
  bool _loading = true;
  String? _error;
  int _tab = 0;
  String _search = '';

  @override
  void initState() { super.initState(); _loadUser(); }

  Future<void> _loadUser() async {
    setState(() { _loading = true; _error = null; });
    try {
      final response = await widget.dio.get('/api/auth/me');
      final data = Map<String, dynamic>.from(response.data as Map);
      if (data['authenticated'] == true) {
        _user = Map<String, dynamic>.from(data['user'] as Map);
        await _loadOrders();
      } else { _user = null; _orders = []; }
    } catch (e) { _error = _message(e); }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadOrders() async {
    final response = await widget.dio.get('/api/orderan');
    if (response.statusCode == 401) { _user = null; return; }
    _orders = (response.data as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  String _message(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['error'] != null) return data['error'].toString();
      if (error.type == DioExceptionType.connectionError || error.type == DioExceptionType.connectionTimeout) return 'Tidak dapat terhubung. Periksa URL website dan koneksi internet.';
    }
    return 'Terjadi kendala saat menghubungi website.';
  }

  Future<void> _auth({required bool register, required String email, required String password, String name = ''}) async {
    final data = <String, dynamic>{'email': email, 'password': password};
    if (register) data['name'] = name;
    final response = await widget.dio.post(register ? '/api/auth/register' : '/api/auth/login', data: data);
    if ((response.statusCode ?? 500) >= 400) throw Exception((response.data as Map?)?['error'] ?? 'Tidak dapat masuk.');
    await _loadUser();
  }

  Future<void> _logout() async {
    await widget.dio.post('/api/auth/logout');
    await _loadUser();
  }

  Future<void> _addOrder(Category category, String name, String detail, String budget, DateTime due) async {
    final client = '${category.tag} $name';
    final service = '$detail — Tenggat: ${DateFormat('yyyy-MM-dd').format(due)}';
    final payload = {
      'klien': client.length > 250 ? client.substring(0, 250) : client,
      'layanan': service.length > 250 ? service.substring(0, 250) : service,
      'budget': int.tryParse(budget) ?? 0,
    };
    final response = await widget.dio.post('/api/orderan', data: payload);
    if ((response.statusCode ?? 500) >= 400) throw Exception((response.data as Map?)?['error'] ?? 'Gagal menyimpan catatan.');
    await _loadUser();
  }

  Future<void> _finish(Map<String, dynamic> order) async {
    await widget.dio.put('/api/orderan/${order['id']}');
    await _loadUser();
  }

  Future<void> _delete(Map<String, dynamic> order) async {
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Hapus catatan?'), content: const Text('Catatan ini akan dihapus dari daftar.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus'))],
    ));
    if (ok == true) { await widget.dio.delete('/api/orderan/${order['id']}'); await _loadUser(); }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_user == null) return Scaffold(appBar: AppBar(title: const _Brand(), actions: [IconButton(onPressed: _showServerSettings, icon: const Icon(Icons.settings_outlined))]), body: _error != null ? _Problem(message: _error!, retry: _loadUser) : AuthView(onSubmit: _auth));
    return Scaffold(
      appBar: AppBar(title: const _Brand(), actions: [
        if (_user?['name'] != null) Padding(padding: const EdgeInsets.only(right: 6), child: Center(child: Text(_user!['name'].toString(), style: const TextStyle(color: _muted, fontSize: 13)))),
        PopupMenuButton<String>(onSelected: (value) { if (value == 'logout') _logout(); if (value == 'server') _showServerSettings(); }, itemBuilder: (_) => const [PopupMenuItem(value: 'server', child: Text('Alamat website')), PopupMenuItem(value: 'logout', child: Text('Keluar'))]),
      ]),
      body: RefreshIndicator(onRefresh: _loadUser, child: _error != null
          ? ListView(children: [const SizedBox(height: 100), _Problem(message: _error!, retry: _loadUser)])
          : _tab == 0 ? _Dashboard(orders: _orders) : _Workspace(
              category: Category.all[_tab - 1], orders: _orders, search: _search,
              onSearch: (value) => setState(() => _search = value), onAdd: _addOrder,
              onFinish: _finish, onDelete: _delete)),
      bottomNavigationBar: NavigationBar(selectedIndex: _tab, onDestinationSelected: (value) => setState(() { _tab = value; _search = ''; }), destinations: const [
        NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard), label: 'Beranda'),
        NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'Pesanan'),
        NavigationDestination(icon: Icon(Icons.people_outline), label: 'Pelanggan'),
        NavigationDestination(icon: Icon(Icons.lightbulb_outline), label: 'Rencana'),
      ]),
    );
  }

  Future<void> _showServerSettings() async {
    final controller = TextEditingController(text: widget.baseUrl);
    final value = await showDialog<String>(context: context, builder: (context) => AlertDialog(
      title: const Text('Alamat website'), content: TextField(controller: controller, keyboardType: TextInputType.url, decoration: const InputDecoration(hintText: 'https://nama-project.vercel.app')),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')), FilledButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('Simpan'))],
    ));
    if (value == null || !mounted) return;
    try { await widget.onServerChanged(value); await _loadUser(); }
    on FormatException catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message))); }
  }
}

class AuthView extends StatefulWidget {
  const AuthView({super.key, required this.onSubmit});
  final Future<void> Function({required bool register, required String email, required String password, required String name}) onSubmit;
  @override
  State<AuthView> createState() => _AuthViewState();
}

class _AuthViewState extends State<AuthView> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(), _password = TextEditingController(), _name = TextEditingController();
  bool _register = false, _busy = false, _showPassword = false;
  String? _error;
  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() { _busy = true; _error = null; });
    try { await widget.onSubmit(register: _register, email: _email.text.trim(), password: _password.text, name: _register ? _name.text.trim() : ''); }
    catch (e) { setState(() => _error = e.toString().replaceFirst('Exception: ', '')); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) => Center(child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 460), child: _Panel(child: Form(key: _form, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(_register ? 'Buat akun ruang kerja' : 'Masuk ke ruang kerja', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8), Text(_register ? 'Mulai kelola kegiatan usaha di Velonce.' : 'Kelola catatan usaha Anda di satu tempat.', style: const TextStyle(color: _muted)),
      if (_register) ...[const SizedBox(height: 20), TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Nama usaha / instansi'), validator: (v) => v == null || v.trim().isEmpty ? 'Nama wajib diisi.' : null)],
      const SizedBox(height: 16), TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email'), validator: (v) => v == null || !v.contains('@') ? 'Masukkan email yang valid.' : null),
      const SizedBox(height: 16), TextFormField(controller: _password, obscureText: !_showPassword, decoration: InputDecoration(labelText: 'Kata sandi', suffixIcon: IconButton(onPressed: () => setState(() => _showPassword = !_showPassword), icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility))), validator: (v) => v == null || v.isEmpty ? 'Kata sandi wajib diisi.' : null),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: Colors.red))),
      const SizedBox(height: 18), FilledButton(onPressed: _busy ? null : _submit, child: Text(_busy ? 'Memproses…' : _register ? 'Daftar akun' : 'Masuk')),
      TextButton(onPressed: _busy ? null : () => setState(() { _register = !_register; _error = null; }), child: Text(_register ? 'Sudah punya akun? Masuk' : 'Belum punya akun? Daftar')),
    ]))),
  )));
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({required this.orders});
  final List<Map<String, dynamic>> orders;
  @override
  Widget build(BuildContext context) {
    final active = orders.where((o) => o['status'] != 'Selesai').length;
    final done = orders.length - active;
    final total = orders.fold<int>(0, (sum, o) => sum + ((o['budget'] as num?)?.toInt() ?? int.tryParse('${o['budget']}') ?? 0));
    return ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Ringkasan usaha', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800)),
      const SizedBox(height: 5), const Text('Pantau catatan dan pekerjaan Anda.', style: TextStyle(color: _muted)),
      const SizedBox(height: 18),
      _StatCard(label: 'Catatan aktif', value: '$active', icon: Icons.pending_actions),
      _StatCard(label: 'Terselesaikan', value: '$done', icon: Icons.task_alt),
      _StatCard(label: 'Estimasi nilai', value: NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(total), icon: Icons.payments_outlined),
      const SizedBox(height: 14), const Text('Catatan terbaru', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      if (orders.isEmpty) const _Empty(text: 'Belum ada catatan. Tambahkan dari menu Pesanan, Pelanggan, atau Rencana Usaha.')
      else ...orders.take(5).map((o) => _OrderTile(order: o)),
    ]);
  }
}

class _Workspace extends StatelessWidget {
  const _Workspace({required this.category, required this.orders, required this.search, required this.onSearch, required this.onAdd, required this.onFinish, required this.onDelete});
  final Category category;
  final List<Map<String, dynamic>> orders;
  final String search;
  final ValueChanged<String> onSearch;
  final Future<void> Function(Category, String, String, String, DateTime) onAdd;
  final Future<void> Function(Map<String, dynamic>) onFinish, onDelete;
  @override
  Widget build(BuildContext context) {
    final filtered = orders.where((o) {
      final client = '${o['klien'] ?? ''}';
      final service = '${o['layanan'] ?? ''}';
      return client.startsWith(category.tag) && ('$client $service').toLowerCase().contains(search.toLowerCase());
    }).toList();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text(category.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      const SizedBox(height: 5), Text(category.description, style: const TextStyle(color: _muted)),
      const SizedBox(height: 16), _AddOrderCard(category: category, onAdd: onAdd),
      const SizedBox(height: 18), TextField(onChanged: onSearch, decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Cari catatan…')),
      const SizedBox(height: 8),
      if (filtered.isEmpty) const _Empty(text: 'Belum ada data di bagian ini.')
      else ...filtered.map((o) => _OrderTile(order: o, onFinish: o['status'] == 'Selesai' ? null : () => onFinish(o), onDelete: () => onDelete(o))),
    ]);
  }
}

class _AddOrderCard extends StatefulWidget {
  const _AddOrderCard({required this.category, required this.onAdd});
  final Category category;
  final Future<void> Function(Category, String, String, String, DateTime) onAdd;
  @override
  State<_AddOrderCard> createState() => _AddOrderCardState();
}

class _AddOrderCardState extends State<_AddOrderCard> {
  final _form = GlobalKey<FormState>(), _name = TextEditingController(), _detail = TextEditingController(), _budget = TextEditingController();
  DateTime? _due;
  bool _busy = false;
  String? _error;
  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(context: context, initialDate: _due ?? now, firstDate: DateTime(now.year - 1), lastDate: DateTime(now.year + 10));
    if (date != null) setState(() => _due = date);
  }
  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_due == null) { setState(() => _error = 'Pilih tanggal tenggat.'); return; }
    setState(() { _busy = true; _error = null; });
    try { await widget.onAdd(widget.category, _name.text.trim(), _detail.text.trim(), _budget.text, _due!); _name.clear(); _detail.clear(); _budget.clear(); setState(() => _due = null); }
    catch (e) { setState(() => _error = e.toString().replaceFirst('Exception: ', '')); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) => _Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const Text('Tambah catatan', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
    const SizedBox(height: 12), Form(key: _form, child: Column(children: [
      TextFormField(controller: _name, decoration: InputDecoration(labelText: widget.category.nameLabel), validator: (v) => v == null || v.trim().isEmpty ? 'Bagian ini wajib diisi.' : null),
      const SizedBox(height: 12), TextFormField(controller: _detail, decoration: InputDecoration(labelText: widget.category.detailLabel), validator: (v) => v == null || v.trim().isEmpty ? 'Bagian ini wajib diisi.' : null),
      const SizedBox(height: 12), TextFormField(controller: _budget, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Estimasi nilai / modal (Rp)'), validator: (v) => v == null || int.tryParse(v) == null ? 'Masukkan nilai dalam angka.' : null),
      const SizedBox(height: 12), OutlinedButton.icon(onPressed: _pickDate, icon: const Icon(Icons.calendar_month_outlined), label: Text(_due == null ? widget.category.deadlineLabel : DateFormat('d MMMM yyyy', 'id_ID').format(_due!))),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: Colors.red))),
      const SizedBox(height: 8), SizedBox(width: double.infinity, child: FilledButton(onPressed: _busy ? null : _save, child: Text(_busy ? 'Menyimpan…' : 'Simpan catatan'))),
    ])),
  ]));
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order, this.onFinish, this.onDelete});
  final Map<String, dynamic> order;
  final VoidCallback? onFinish, onDelete;
  @override
  Widget build(BuildContext context) {
    final tag = '${order['klien'] ?? ''}';
    final title = tag.replaceFirst(RegExp(r'^\[[^]]+\]\s*'), '');
    final done = order['status'] == 'Selesai';
    final budget = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format((order['budget'] as num?)?.toInt() ?? int.tryParse('${order['budget']}') ?? 0);
    return Card(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: const BorderSide(color: _line)), margin: const EdgeInsets.symmetric(vertical: 5), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700))), Chip(label: Text(done ? 'Selesai' : 'Aktif'), visualDensity: VisualDensity.compact, backgroundColor: done ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7))]),
      Text('${order['layanan'] ?? ''}', style: const TextStyle(color: _muted, height: 1.4)),
      const SizedBox(height: 6), Text(budget, style: const TextStyle(fontWeight: FontWeight.w700)),
      if (onFinish != null || onDelete != null) Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        if (onFinish != null) TextButton.icon(onPressed: onFinish, icon: const Icon(Icons.check_circle_outline), label: const Text('Selesai')),
        if (onDelete != null) IconButton(onPressed: onDelete, tooltip: 'Hapus', icon: const Icon(Icons.delete_outline, color: Colors.redAccent)),
      ]),
    ])));
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon});
  final String label, value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Card(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: const BorderSide(color: _line)), child: ListTile(leading: Icon(icon, color: _muted), title: Text(label, style: const TextStyle(color: _muted, fontSize: 13)), subtitle: Text(value, style: const TextStyle(color: _ink, fontSize: 21, fontWeight: FontWeight.w800))));
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, border: Border.all(color: _line), borderRadius: BorderRadius.circular(18)), child: child);
}

class _Brand extends StatelessWidget {
  const _Brand();
  @override
  Widget build(BuildContext context) => const Row(mainAxisSize: MainAxisSize.min, children: [
    CircleAvatar(radius: 16, backgroundColor: _ink, child: Text('V.', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
    SizedBox(width: 9), Text('Velonce', style: TextStyle(color: _ink, fontWeight: FontWeight.w800, fontSize: 18)),
  ]);
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 14), child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: _muted, height: 1.5)));
}

class _Problem extends StatelessWidget {
  const _Problem({required this.message, required this.retry});
  final String message;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
    const Icon(Icons.cloud_off_outlined, size: 42, color: _muted), const SizedBox(height: 12), Text(message, textAlign: TextAlign.center, style: const TextStyle(color: _muted)), const SizedBox(height: 12), OutlinedButton(onPressed: retry, child: const Text('Coba lagi')),
  ])));
}
