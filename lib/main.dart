import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ======================= MODEL & DATA =======================
class Fruit {
  final String id, name, category, image, desc, origin;
  final int price; // harga per kg
  final Color color;
  const Fruit(this.id, this.name, this.category, this.image, this.price,
      this.desc, this.origin, this.color);
}

const List<Fruit> fruits = [
  Fruit('m1', 'Mangga Harum Manis', 'Mangga', 'assets/images/harum_manis.png',
      28000,
      'Daging tebal, manis, harum, dan sedikit berserat. Cocok dimakan langsung.',
      'Probolinggo', Color(0xFFFFB300)),
  Fruit('m2', 'Mangga Gedong Gincu', 'Mangga',
      'assets/images/gedong_gincu.png', 35000,
      'Kulit merah merona, rasa manis segar dengan aroma kuat.',
      'Cirebon', Color(0xFFFF7043)),
  Fruit('r1', 'Rambutan Binjai', 'Rambutan', 'assets/images/rambutan.png',
      22000,
      'Daging tebal, renyah, manis, dan mudah lepas dari biji.',
      'Deli Serdang', Color(0xFFE53935)),
];

Fruit getFruit(String id) => fruits.firstWhere((f) => f.id == id);

String rp(int n) =>
    'Rp ${n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')}';

// Widget kecil untuk menampilkan foto buah (kotak dengan sudut membulat)
Widget fruitImage(Fruit f, double size, {bool circle = false}) {
  final img = Image.asset(f.image,
      width: size, height: size, fit: BoxFit.cover);
  return circle
      ? ClipOval(child: img)
      : ClipRRect(borderRadius: BorderRadius.circular(14), child: img);
}

// ======================= STATE + LOCAL STORAGE =======================
class AppState extends ChangeNotifier {
  Map<String, int> cart = {}; // id buah -> jumlah kg
  List<Map<String, dynamic>> orders = [];
  late SharedPreferences _prefs;

  // Ambil data tersimpan saat aplikasi dibuka
  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final c = _prefs.getString('cart');
    if (c != null) {
      cart = Map<String, int>.from(jsonDecode(c));
      // buang item yang sudah tidak ada di katalog
      cart.removeWhere((id, _) => !fruits.any((f) => f.id == id));
    }
    final o = _prefs.getString('orders');
    if (o != null) {
      orders = (jsonDecode(o) as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
  }

  // Simpan data ke SharedPreferences
  Future<void> _save() async {
    await _prefs.setString('cart', jsonEncode(cart));
    await _prefs.setString('orders', jsonEncode(orders));
  }

  int get cartCount => cart.values.fold(0, (a, b) => a + b);
  int get cartTotal =>
      cart.entries.fold(0, (s, e) => s + getFruit(e.key).price * e.value);

  void addToCart(String id, int qty) {
    cart[id] = (cart[id] ?? 0) + qty;
    _save();
    notifyListeners();
  }

  void changeQty(String id, int delta) {
    final n = (cart[id] ?? 0) + delta;
    if (n <= 0) {
      cart.remove(id);
    } else {
      cart[id] = n;
    }
    _save();
    notifyListeners();
  }

  void checkout() {
    if (cart.isEmpty) return;
    orders.insert(0, {
      'date': DateTime.now().toIso8601String(),
      'total': cartTotal,
      'items': cart.entries
          .map((e) => {
                'name': getFruit(e.key).name,
                'qty': e.value,
                'price': getFruit(e.key).price,
              })
          .toList(),
    });
    cart.clear();
    _save();
    notifyListeners();
  }

  void clearHistory() {
    orders.clear();
    _save();
    notifyListeners();
  }
}

final appState = AppState();

// ======================= MAIN =======================
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await appState.load();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Toko Buah Segar',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.orange, brightness: Brightness.light),
        scaffoldBackgroundColor: const Color(0xFFFFF8E1),
      ),
      home: const HomePage(),
    );
  }
}

// ======================= HALAMAN 1: KATALOG =======================
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String filter = 'Semua';

  @override
  Widget build(BuildContext context) {
    final list = filter == 'Semua'
        ? fruits
        : fruits.where((f) => f.category == filter).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('🥭 Toko Buah Segar',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.orange.shade300,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Riwayat',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const HistoryPage())),
          ),
          ListenableBuilder(
            listenable: appState,
            builder: (context, _) => IconButton(
              icon: Badge(
                label: Text('${appState.cartCount}'),
                isLabelVisible: appState.cartCount > 0,
                child: const Icon(Icons.shopping_cart),
              ),
              tooltip: 'Keranjang',
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const CartPage())),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: ['Semua', 'Mangga', 'Rambutan']
                  .map((c) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c),
                          selected: filter == c,
                          onSelected: (_) => setState(() => filter = c),
                        ),
                      ))
                  .toList(),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final f = list[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => DetailPage(fruit: f))),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          fruitImage(f, 76),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(f.name,
                                    style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold)),
                                Text('Asal: ${f.origin}',
                                    style:
                                        TextStyle(color: Colors.grey.shade600)),
                                const SizedBox(height: 4),
                                Text('${rp(f.price)} / kg',
                                    style: TextStyle(
                                        color: Colors.orange.shade800,
                                        fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ======================= HALAMAN 2: DETAIL =======================
class DetailPage extends StatefulWidget {
  final Fruit fruit;
  const DetailPage({super.key, required this.fruit});
  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  int qty = 1;

  @override
  Widget build(BuildContext context) {
    final f = widget.fruit;
    return Scaffold(
      appBar: AppBar(
          title: Text(f.name), backgroundColor: f.color.withOpacity(0.6)),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: fruitImage(f, 190, circle: true)),
            const SizedBox(height: 24),
            Text(f.name,
                style:
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Chip(label: Text(f.category)),
            Text('Asal: ${f.origin}'),
            const SizedBox(height: 12),
            Text(f.desc, style: const TextStyle(fontSize: 15, height: 1.4)),
            const SizedBox(height: 16),
            Text('${rp(f.price)} / kg',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade800)),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filledTonal(
                  onPressed: () => setState(() => qty = qty > 1 ? qty - 1 : 1),
                  icon: const Icon(Icons.remove),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text('$qty kg',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold)),
                ),
                IconButton.filledTonal(
                  onPressed: () => setState(() => qty++),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                icon: const Icon(Icons.add_shopping_cart),
                label: Text('Tambah ke Keranjang • ${rp(f.price * qty)}'),
                onPressed: () {
                  appState.addToCart(f.id, qty);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text('$qty kg ${f.name} masuk keranjang')));
                  Navigator.pop(context);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================= HALAMAN 3: KERANJANG =======================
class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final items = appState.cart.entries.toList();
        return Scaffold(
          appBar: AppBar(
              title: const Text('Keranjang'),
              backgroundColor: Colors.orange.shade300),
          body: items.isEmpty
              ? const Center(
                  child: Text('Keranjang masih kosong 🛒',
                      style: TextStyle(fontSize: 16)))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final f = getFruit(items[i].key);
                    final q = items[i].value;
                    return Card(
                      child: ListTile(
                        leading: fruitImage(f, 52),
                        title: Text(f.name),
                        subtitle: Text('${rp(f.price)} x $q kg = ${rp(f.price * q)}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: () => appState.changeQty(f.id, -1)),
                            Text('$q',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            IconButton(
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: () => appState.changeQty(f.id, 1)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
          bottomNavigationBar: items.isEmpty
              ? null
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('Total'),
                              Text(rp(appState.cartTotal),
                                  style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                        FilledButton(
                          onPressed: () {
                            appState.checkout();
                            Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const HistoryPage()));
                          },
                          child: const Text('Checkout'),
                        ),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }
}

// ======================= HALAMAN 4: RIWAYAT =======================
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  String fmtDate(String iso) {
    final d = DateTime.parse(iso);
    String t(int n) => n.toString().padLeft(2, '0');
    return '${t(d.day)}/${t(d.month)}/${d.year} ${t(d.hour)}:${t(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final orders = appState.orders;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Riwayat Pesanan'),
            backgroundColor: Colors.orange.shade300,
            actions: [
              if (orders.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => appState.clearHistory(),
                ),
            ],
          ),
          body: orders.isEmpty
              ? const Center(child: Text('Belum ada pesanan'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: orders.length,
                  itemBuilder: (context, i) {
                    final o = orders[i];
                    final items = o['items'] as List;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(fmtDate(o['date']),
                                style: TextStyle(color: Colors.grey.shade600)),
                            const Divider(),
                            ...items.map((it) => Text(
                                '• ${it['name']}  ${it['qty']} kg  (${rp(it['price'] * it['qty'])})')),
                            const Divider(),
                            Text('Total: ${rp(o['total'])}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}