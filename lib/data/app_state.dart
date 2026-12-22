import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';
import '../theme.dart';
import 'cloud.dart';
import 'seed.dart';
import 'store.dart';

enum SortMode { newest, priceLow, priceHigh, rating, name }

/// State global aplikasi + seluruh operasi CRUD.
class AppState extends ChangeNotifier {
  final LocalStore _db = LocalStore.create();
  final CloudService cloud = CloudService();
  late SharedPreferences prefs;

  bool loading = true;
  bool syncing = false;
  bool get online => cloud.ready;

  List<Product> products = [];
  Set<int> favorites = {};
  final Map<int, int> _favRowIds = {};
  List<CartItem> cart = [];
  List<ShopOrder> orders = [];
  List<AppNotification> notifications = [];

  /// Sesi akun yang sedang masuk (null = belum masuk).
  Map<String, dynamic>? session;
  bool get loggedIn => session != null;
  bool get isGuest => session?['guest'] == true;

  /// Akun penjual (admin toko) boleh mengelola produk & semua pesanan.
  bool get isSeller => session?['role'] == 'penjual';
  String? get _orderFilter => isSeller ? null : ownerKey;

  String userName = 'Pelanggan Atlete';
  String userEmail = 'pelanggan@atletetrend.id';
  String userPhone = '0812-3456-7890';
  String userAddress = 'Jl. Senopati No. 12, Kebayoran Baru, Jakarta Selatan';

  Future<void> init() async {
    prefs = await SharedPreferences.getInstance();
    userName = prefs.getString('user_name') ?? userName;
    userEmail = prefs.getString('user_email') ?? userEmail;
    userPhone = prefs.getString('user_phone') ?? userPhone;
    userAddress = prefs.getString('user_address') ?? userAddress;
    final rawSession = prefs.getString('session');
    if (rawSession != null) {
      try {
        session = Map<String, dynamic>.from(jsonDecode(rawSession) as Map);
      } catch (_) {
        session = null;
      }
    }

    await _db.init();
    await cloud.init();

    final seeded = prefs.getBool('seeded') ?? false;
    if (!seeded) {
      if (!cloud.ready) {
        for (final p in seedProducts()) {
          await _db.insert('products', p.toMap());
        }
      }
      await prefs.setBool('seeded', true);
      await _addNotif('Selamat datang di Atlete Trend 👟',
          'Merek original, tren terbaru. Temukan pasangan sneakers favoritmu.');
    }

    await _loadLocal();

    // Tamu tidak disimpan: setiap app dibuka kembali ke halaman Masuk/Daftar.
    if (isGuest) {
      session = null;
      await prefs.remove('session');
    }
    // Validasi sesi akun ke server (akun dihapus / token tidak berlaku -> keluar).
    final token = session?['token'];
    if (token is String && cloud.ready) {
      try {
        final u = await cloud
            .callUser('session_user_info', {'p_token': token});
        session = {...?session, ...u};
        await prefs.setString('session', jsonEncode(session));
      } on CloudError catch (e) {
        if (!e.message.startsWith('Tidak bisa terhubung')) {
          session = null;
          await prefs.remove('session');
          await _db.clear('orders');
        }
      }
    }

    if (cloud.ready) {
      _startRealtime();
      await syncFromCloud(silent: true);
      await loadMessages();
    }

    // Versi lama mengisi keranjang dengan barang contoh: kosongkan sekali.
    if ((prefs.getBool('demo_seeded') ?? false) &&
        !(prefs.getBool('demo_cleared') ?? false)) {
      await _db.clear('cart');
      await _db.clear('favorites');
      await prefs.setBool('demo_cleared', true);
      await _loadLocal();
    }

    loading = false;
    notifyListeners();
  }

  Future<void> _loadLocal() async {
    products = (await _db.all('products')).map(Product.fromMap).toList();
    final favRows = await _db.all('favorites');
    favorites = {};
    _favRowIds.clear();
    for (final r in favRows) {
      final pid = (r['product_id'] as num).toInt();
      favorites.add(pid);
      _favRowIds[pid] = (r['id'] as num).toInt();
    }
    cart = (await _db.all('cart')).map(CartItem.fromMap).toList();
    orders = (await _db.all('orders')).map(ShopOrder.fromMap).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    notifications = (await _db.all('notifications'))
        .map(AppNotification.fromMap)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    // Bersihkan relasi yatim (produk sudah dihapus).
    final ids = products.map((e) => e.id).toSet();
    for (final c in List<CartItem>.from(cart)) {
      if (!ids.contains(c.productId)) {
        await _db.delete('cart', c.id!);
        cart.remove(c);
      }
    }
    for (final pid in Set<int>.from(favorites)) {
      if (!ids.contains(pid)) {
        await _db.deleteWhere('favorites', 'product_id', pid);
        favorites.remove(pid);
      }
    }
  }

  /// Ambil data terbaru dari Supabase lalu simpan ke cache lokal (sqflite).
  Future<String?> syncFromCloud({bool silent = false}) async {
    if (!cloud.ready) return 'Supabase belum dikonfigurasi';
    syncing = true;
    if (!silent) notifyListeners();
    String? err;
    try {
      var rows = await cloud.fetchProducts();
      if (rows.isEmpty && !(prefs.getBool('cloud_seeded') ?? false)) {
        await cloud.insertProducts(
            seedProducts().map((e) => e.toMap()).toList());
        rows = await cloud.fetchProducts();
      }
      await prefs.setBool('cloud_seeded', true);
      await _db.replaceAll('products', rows.map(_cleanRow).toList());
      final orderRows = await cloud.fetchOrders(_orderFilter);
      await _db.replaceAll('orders', orderRows.map(_cleanRow).toList());
      await _loadLocal();
      await _loadShipments();
    } catch (e) {
      err = e.toString();
    }
    syncing = false;
    notifyListeners();
    return err;
  }

  /// Hanya ambil kolom yang dikenal tabel lokal.
  Map<String, dynamic> _cleanRow(Map<String, dynamic> r) {
    final m = Map<String, dynamic>.from(r);
    m.remove('updated_at');
    m.remove('owner');
    m.remove('inserted_at');
    return m;
  }

  Future<void> _seedDemoCartAndFavorites() async {
    Product? byName(String n) {
      for (final p in products) {
        if (p.name == n) return p;
      }
      return null;
    }

    for (final n in [
      'Nike Dunk Low',
      'New Balance 2002R',
      'Adidas Samba',
      'Nike Air Max 270',
      'Nike Air Force 1 \'07',
      'Air Jordan 1 High',
    ]) {
      final p = byName(n);
      if (p != null && !favorites.contains(p.id)) {
        await _db.insert('favorites', {'product_id': p.id});
      }
    }
    final demoCart = [
      ['Nike Air Force 1 \'07', 42, 'Krem Tulang'],
      ['New Balance 530', 40, 'Abu-abu'],
      ['Adidas Campus 00s', 41, 'Hitam'],
    ];
    for (final d in demoCart) {
      final p = byName(d[0] as String);
      if (p == null) continue;
      await _db.insert(
          'cart',
          CartItem(
            productId: p.id!,
            size: d[1] as int,
            color: kColorPalette[d[2]] ?? 0xFF8E8E93,
            colorName: d[2] as String,
            qty: 1,
          ).toMap());
    }
  }

  // ======================= PRODUCT CRUD =======================
  Product? productById(int id) {
    for (final p in products) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<String> get brands {
    final s = <String>{};
    for (final p in products) {
      s.add(p.brand);
    }
    final list = s.toList();
    const order = ['Nike', 'Adidas', 'New Balance'];
    list.sort((a, b) {
      final ia = order.indexOf(a), ib = order.indexOf(b);
      if (ia != -1 || ib != -1) {
        return (ia == -1 ? 99 : ia).compareTo(ib == -1 ? 99 : ib);
      }
      return a.compareTo(b);
    });
    return list;
  }

  List<Product> query({
    String text = '',
    String? brand,
    String? category,
    bool saleOnly = false,
    bool trendingOnly = false,
    SortMode sort = SortMode.newest,
    double? minPrice,
    double? maxPrice,
  }) {
    final t = text.trim().toLowerCase();
    final list = products.where((p) {
      if (brand != null && p.brand != brand) return false;
      if (category != null && p.category != category) return false;
      if (saleOnly && !p.onSale) return false;
      if (trendingOnly && !p.trending) return false;
      if (minPrice != null && p.price < minPrice) return false;
      if (maxPrice != null && p.price > maxPrice) return false;
      if (t.isNotEmpty &&
          !('${p.name} ${p.brand} ${p.category} ${p.colorName}')
              .toLowerCase()
              .contains(t)) {
        return false;
      }
      return true;
    }).toList();
    switch (sort) {
      case SortMode.newest:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case SortMode.priceLow:
        list.sort((a, b) => a.price.compareTo(b.price));
        break;
      case SortMode.priceHigh:
        list.sort((a, b) => b.price.compareTo(a.price));
        break;
      case SortMode.rating:
        list.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case SortMode.name:
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;
    }
    return list;
  }

  int countCategory(String? category, {bool sale = false}) =>
      query(category: category, saleOnly: sale).length;

  /// Upload foto ke Supabase Storage (jika online) atau simpan base64 lokal.
  Future<String> storeImage(Uint8List bytes) async {
    if (cloud.ready) {
      try {
        return await cloud.uploadImage(bytes);
      } catch (_) {}
    }
    return 'b64:${base64Encode(bytes)}';
  }

  Future<String?> addProduct(Product p) async {
    try {
      if (cloud.ready) {
        final row = await cloud.insertProduct(p.toMap());
        final saved = Product.fromMap(row);
        await _db.insert('products', {...saved.toMap(), 'id': saved.id});
      } else {
        await _db.insert('products', p.toMap());
      }
      await _addNotif('Produk ditambahkan', '${p.name} berhasil ditambahkan ke katalog.');
      await _loadLocal();
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> updateProduct(Product p) async {
    debugPrint('UPDATE product ${p.id} ${p.name}');
    try {
      if (cloud.ready) await cloud.updateProduct(p.id!, p.toMap());
      await _db.update('products', p.id!, p.toMap());
      await _loadLocal();
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> deleteProduct(Product p) async {
    try {
      if (cloud.ready) await cloud.deleteProduct(p.id!);
      await _db.delete('products', p.id!);
      await _db.deleteWhere('cart', 'product_id', p.id!);
      await _db.deleteWhere('favorites', 'product_id', p.id!);
      await _addNotif('Produk dihapus', '${p.name} telah dihapus dari katalog.');
      await _loadLocal();
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // ======================= FAVORITES =======================
  bool isFav(int? id) => id != null && favorites.contains(id);

  Future<void> toggleFav(Product p) async {
    final id = p.id!;
    if (favorites.contains(id)) {
      favorites.remove(id);
      notifyListeners();
      await _db.deleteWhere('favorites', 'product_id', id);
    } else {
      favorites.add(id);
      notifyListeners();
      final rid = await _db.insert('favorites', {'product_id': id});
      _favRowIds[id] = rid;
    }
  }

  List<Product> get favoriteProducts =>
      products.where((p) => favorites.contains(p.id)).toList();

  // ======================= CART =======================
  int get cartCount => cart.fold(0, (a, b) => a + b.qty);

  double get subtotal {
    double s = 0;
    for (final c in cart) {
      final p = productById(c.productId);
      if (p != null) s += p.price * c.qty;
    }
    return s;
  }

  double get shipping => (subtotal >= 1000000 || cart.isEmpty) ? 0 : 25000;
  double get total => subtotal + shipping;

  /// Mengembalikan pesan error bila stok tidak cukup.
  Future<String?> addToCart(
      Product p, int size, int color, String colorName, int qty) async {
    final inCart = cart
        .where((c) => c.productId == p.id)
        .fold<int>(0, (a, b) => a + b.qty);
    if (inCart + qty > p.stock) {
      return p.stock - inCart <= 0
          ? 'Stok ${p.name} sudah habis di keranjangmu'
          : 'Stok tersisa ${p.stock - inCart} pasang';
    }
    final existing = cart.where((c) =>
        c.productId == p.id && c.size == size && c.color == color);
    if (existing.isNotEmpty) {
      final c = existing.first;
      final upd = c.copyWith(qty: c.qty + qty);
      await _db.update('cart', c.id!, upd.toMap());
    } else {
      await _db.insert(
          'cart',
          CartItem(
                  productId: p.id!,
                  size: size,
                  color: color,
                  colorName: colorName,
                  qty: qty)
              .toMap());
    }
    cart = (await _db.all('cart')).map(CartItem.fromMap).toList();
    notifyListeners();
    return null;
  }

  Future<void> updateCartItem(CartItem c) async {
    if (c.qty <= 0) {
      await removeCartItem(c);
      return;
    }
    final i = cart.indexWhere((e) => e.id == c.id);
    if (i >= 0) cart[i] = c;
    notifyListeners();
    await _db.update('cart', c.id!, c.toMap());
  }

  Future<void> removeCartItem(CartItem c) async {
    cart.removeWhere((e) => e.id == c.id);
    notifyListeners();
    await _db.delete('cart', c.id!);
  }

  Future<void> clearCart() async {
    cart = [];
    notifyListeners();
    await _db.clear('cart');
  }

  // ======================= ORDERS =======================
  String? lastCheckoutError;

  Future<ShopOrder?> checkout({
    required String name,
    required String phone,
    required String address,
    required String payment,
    String courier = '',
  }) async {
    if (cart.isEmpty) return null;
    final lines = <OrderLine>[];
    for (final c in cart) {
      final p = productById(c.productId);
      if (p == null) continue;
      lines.add(OrderLine(
        productId: p.id!,
        name: p.name,
        image: p.cover,
        size: c.size,
        colorName: c.colorName,
        qty: c.qty,
        price: p.price,
      ));
    }
    final now = DateTime.now();
    final code =
        'AT-${now.year % 100}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${(now.millisecondsSinceEpoch % 100000).toString().padLeft(5, '0')}';
    var order = ShopOrder(
      code: code,
      lines: lines,
      subtotal: subtotal,
      shipping: shipping,
      total: total,
      name: name,
      phone: phone,
      address: address,
      payment: payment,
      status: 'Diproses',
      createdAt: now.millisecondsSinceEpoch,
    );
    lastCheckoutError = null;
    if (cloud.ready) {
      // Stok dicek & dikurangi di server dalam satu transaksi,
      // sehingga stok penjual dan pembeli selalu sama.
      try {
        final m = order.toMap();
        final row = await cloud.placeOrder({
          'p_owner': ownerKey,
          'p_code': code,
          'p_items': m['items'],
          'p_lines': lines
              .map((l) => {'pid': l.productId, 'qty': l.qty, 'name': l.name})
              .toList(),
          'p_subtotal': order.subtotal,
          'p_shipping': order.shipping,
          'p_total': order.total,
          'p_name': name,
          'p_phone': phone,
          'p_address': address,
          'p_payment': payment,
          'p_created_at': order.createdAt,
          'p_courier': courier,
        });
        final saved = ShopOrder.fromMap(_cleanRow(row));
        await _db.insert('orders', {...saved.toMap(), 'id': saved.id});
      } catch (e) {
        lastCheckoutError = e.toString();
        await syncFromCloud(silent: true);
        return null;
      }
      await _db.clear('cart');
      await syncFromCloud(silent: true);
      await _addNotif('Pesanan $code berhasil 🎉',
          'Total ${rupiah(order.total)} • ${order.itemCount} item sedang diproses.');
      await _loadLocal();
      notifyListeners();
      return orders.firstWhere((o) => o.code == code, orElse: () => order);
    }
    await _db.insert('orders', order.toMap());
    // kurangi stok (mode offline)
    for (final l in lines) {
      final p = productById(l.productId);
      if (p != null) {
        final np = p.copyWith(stock: (p.stock - l.qty).clamp(0, 9999));
        await _db.update('products', p.id!, np.toMap());
        if (cloud.ready) {
          try {
            await cloud.updateProduct(p.id!, {'stock': np.stock});
          } catch (_) {}
        }
      }
    }
    await _db.clear('cart');
    await _addNotif('Pesanan $code berhasil 🎉',
        'Total ${rupiah(order.total)} • ${order.itemCount} item sedang diproses.');
    await _loadLocal();
    notifyListeners();
    order = orders.firstWhere((o) => o.code == code, orElse: () => order);
    return order;
  }

  Future<void> setOrderStatus(ShopOrder o, String status) async {
    final upd = o.copyWith(status: status);
    if (cloud.ready) {
      try {
        // Server mengembalikan stok bila pesanan dibatalkan.
        await cloud.setOrderStatus(o.id!, status);
        await syncFromCloud(silent: true);
      } catch (_) {}
    }
    await _db.update('orders', o.id!, upd.toMap());
    if (isSeller || !cloud.ready) {
      await _addNotif('Pesanan ${o.code}', 'Status diubah ke $status');
    }
    await _loadLocal();
    notifyListeners();
  }

  Future<void> deleteOrder(ShopOrder o) async {
    if (cloud.ready) {
      try {
        await cloud.deleteOrder(o.id!);
      } catch (_) {}
    }
    await _db.delete('orders', o.id!);
    await _loadLocal();
    notifyListeners();
  }

  // ======================= NOTIFICATIONS =======================
  int get unreadCount => notifications.where((n) => !n.read).length;

  Future<void> _addNotif(String title, String body) async {
    await _db.insert(
        'notifications',
        AppNotification(
                title: title,
                body: body,
                createdAt: DateTime.now().millisecondsSinceEpoch)
            .toMap());
  }

  Future<void> markAllRead() async {
    for (final n in notifications) {
      if (!n.read) {
        await _db.update('notifications', n.id!, {'is_read': 1});
      }
    }
    await _loadLocal();
    notifyListeners();
  }

  Future<void> deleteNotif(AppNotification n) async {
    await _db.delete('notifications', n.id!);
    await _loadLocal();
    notifyListeners();
  }

  Future<void> clearNotifs() async {
    await _db.clear('notifications');
    await _loadLocal();
    notifyListeners();
  }

  // ======================= PROFILE =======================
  Future<String?> saveProfile(
      {required String name,
      required String email,
      required String phone,
      required String address,
      bool syncCloud = true}) async {
    final token = session?['token'];
    if (syncCloud && token is String && cloud.ready) {
      try {
        final u = await cloud.callUser('update_user_profile', {
          'p_token': token,
          'p_name': name,
          'p_phone': phone,
          'p_address': address,
        });
        session = {...?session, ...u};
        await prefs.setString('session', jsonEncode(session));
      } catch (e) {
        return e.toString();
      }
    }
    userName = name;
    userEmail = email;
    userPhone = phone;
    userAddress = address;
    await prefs.setString('user_name', name);
    await prefs.setString('user_email', email);
    await prefs.setString('user_phone', phone);
    await prefs.setString('user_address', address);
    notifyListeners();
    return null;
  }

  // ======================= PENGIRIMAN =======================
  Map<int, Shipment> shipments = {};

  Future<void> _loadShipments() async {
    if (!cloud.ready) return;
    try {
      final rows = await cloud
          .fetchShipments(orders.map((o) => o.id).whereType<int>().toList());
      shipments = {
        for (final s in rows.map(Shipment.fromMap)) s.orderId: s,
      };
    } catch (_) {
      return;
    }
    if (isSeller) return;
    // Beri tahu pembeli bila ada perkembangan paket yang baru.
    var changed = false;
    for (final o in orders) {
      final s = shipments[o.id];
      if (s == null || s.events.isEmpty) continue;
      final key = 'lacak_${o.id}';
      if (s.events.length > (prefs.getInt(key) ?? 0)) {
        final e = s.events.last;
        await prefs.setInt(key, s.events.length);
        await _addNotif('Pesanan ${o.code}',
            e.note.isEmpty ? e.title : '${e.title} • ${e.note}');
        changed = true;
      }
    }
    if (changed) await _loadLocal();
  }

  Future<String?> _sellerCall(String fn, Map<String, dynamic> params) async {
    final token = session?['token'];
    if (!cloud.ready || token is! String) return 'Butuh koneksi internet';
    try {
      await cloud.callUser(fn, {'p_token': token, ...params});
      await syncFromCloud(silent: true);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Penjual mengirim paket: status jadi Dikirim + kurir & resi.
  Future<String?> shipOrder(ShopOrder o, String courier, String resi) =>
      _sellerCall('ship_order',
          {'p_id': o.id, 'p_courier': courier, 'p_resi': resi});

  Future<String?> addTracking(ShopOrder o, String title, String note) =>
      _sellerCall(
          'add_tracking', {'p_id': o.id, 'p_title': title, 'p_note': note});

  // ======================= CHAT & REALTIME =======================
  List<ChatMessage> messages = [];
  Timer? _rtDebounce;
  final Set<String> _rtPending = {};

  void _startRealtime() {
    cloud.listen((table) {
      _rtPending.add(table);
      _rtDebounce?.cancel();
      _rtDebounce = Timer(const Duration(milliseconds: 500), () async {
        final t = Set<String>.from(_rtPending);
        _rtPending.clear();
        if (t.contains('products') || t.contains('orders')) {
          await syncFromCloud(silent: true);
        }
        if (t.contains('messages')) await loadMessages();
      });
    });
  }

  Future<void> loadMessages() async {
    if (!cloud.ready || session == null) {
      messages = [];
      notifyListeners();
      return;
    }
    try {
      final rows = await cloud.fetchMessages(isSeller ? null : ownerKey);
      messages = rows.map(ChatMessage.fromMap).toList();
    } catch (_) {}
    notifyListeners();
  }

  List<ChatMessage> threadMessages(String thread) =>
      messages.where((m) => m.thread == thread).toList();

  /// Daftar percakapan (untuk penjual), terbaru di atas.
  List<ChatThread> get threads {
    final map = <String, List<ChatMessage>>{};
    for (final m in messages) {
      (map[m.thread] ??= []).add(m);
    }
    final list = map.entries.map((e) {
      final msgs = e.value;
      final name = msgs
          .map((m) => m.buyerName)
          .firstWhere((n) => n.isNotEmpty, orElse: () => 'Pembeli');
      final unread =
          msgs.where((m) => m.sender == 'pembeli' && !m.readBySeller).length;
      return ChatThread(e.key, name, msgs.last, unread);
    }).toList()
      ..sort((a, b) => b.last.id.compareTo(a.last.id));
    return list;
  }

  int get unreadChat => isSeller
      ? messages.where((m) => m.sender == 'pembeli' && !m.readBySeller).length
      : messages.where((m) => m.sender == 'penjual' && !m.readByBuyer).length;

  Future<String?> sendMessage(String thread, String body) async {
    final text = body.trim();
    if (text.isEmpty) return null;
    if (!cloud.ready) return 'Chat butuh koneksi internet';
    final buyerName = isSeller
        ? threadMessages(thread).map((m) => m.buyerName).firstWhere(
            (n) => n.isNotEmpty,
            orElse: () => 'Pembeli')
        : (isGuest ? 'Tamu' : userName);
    try {
      await cloud.sendMessage({
        'thread': thread,
        'buyer_name': buyerName,
        'sender': isSeller ? 'penjual' : 'pembeli',
        'body': text,
        'created_at': DateTime.now().millisecondsSinceEpoch,
        'read_by_seller': isSeller,
        'read_by_buyer': !isSeller,
      });
      await loadMessages();
      return null;
    } catch (e) {
      return 'Gagal mengirim pesan';
    }
  }

  /// Hapus satu pesan milik sendiri (hilang untuk kedua pihak).
  Future<String?> deleteMessage(ChatMessage m) async {
    if (!cloud.ready) return 'Butuh koneksi internet';
    try {
      await cloud.deleteMessage(m.id);
      await loadMessages();
      return null;
    } catch (_) {
      return 'Gagal menghapus pesan';
    }
  }

  /// Hapus seluruh chat di sisi sendiri.
  Future<String?> deleteThread(String thread) async {
    if (!cloud.ready) return 'Butuh koneksi internet';
    try {
      await cloud.hideThread(thread, asSeller: isSeller);
      await loadMessages();
      return null;
    } catch (_) {
      return 'Gagal menghapus chat';
    }
  }

  Future<void> markThreadRead(String thread) async {
    if (!cloud.ready) return;
    final has = isSeller
        ? messages.any((m) =>
            m.thread == thread && m.sender == 'pembeli' && !m.readBySeller)
        : messages.any((m) =>
            m.thread == thread && m.sender == 'penjual' && !m.readByBuyer);
    if (!has) return;
    try {
      await cloud.markRead(thread, asSeller: isSeller);
      await loadMessages();
    } catch (_) {}
  }

  // ======================= AKUN =======================
  /// Pemilik pesanan: email akun, atau ID perangkat untuk tamu.
  String get ownerKey {
    final e = session?['email'];
    if (session != null && !isGuest && e is String && e.isNotEmpty) {
      return e.toLowerCase();
    }
    var id = prefs.getString('device_id');
    if (id == null) {
      id = 'tamu-${DateTime.now().microsecondsSinceEpoch}';
      prefs.setString('device_id', id);
    }
    return id;
  }

  Future<void> _reloadOrders() async {
    await _db.clear('orders');
    if (cloud.ready) {
      try {
        final rows = await cloud.fetchOrders(_orderFilter);
        await _db.replaceAll('orders', rows.map(_cleanRow).toList());
      } catch (_) {}
    }
    await _loadLocal();
    await _loadShipments();
    await loadMessages();
  }

  Future<void> _applySession(Map<String, dynamic> u) async {
    session = u;
    await prefs.setString('session', jsonEncode(u));
    await saveProfile(
      name: (u['name'] ?? userName).toString(),
      email: (u['email'] ?? userEmail).toString(),
      phone: (u['phone'] ?? '').toString().isEmpty
          ? userPhone
          : u['phone'].toString(),
      address: (u['address'] ?? '').toString().isEmpty
          ? userAddress
          : u['address'].toString(),
      syncCloud: false,
    );
    await _reloadOrders();
  }

  /// Daftar akun baru. Mengembalikan pesan error, atau null bila berhasil.
  Future<String?> register(
      {required String name,
      required String email,
      required String phone,
      required String password,
      String role = 'pembeli'}) async {
    if (!cloud.ready) return 'Tidak terhubung ke server. Periksa internet kamu.';
    try {
      final u = await cloud.callUser('register_user', {
        'p_name': name,
        'p_email': email,
        'p_phone': phone,
        'p_password': password,
        'p_role': role,
      });
      await _applySession(u);
      await _addNotif('Akun berhasil dibuat 🎉', 'Selamat datang, $name!');
      await _loadLocal();
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> login(String email, String password) async {
    if (!cloud.ready) return 'Tidak terhubung ke server. Periksa internet kamu.';
    try {
      final u = await cloud.callUser(
          'login_user', {'p_email': email, 'p_password': password});
      await _applySession(u);
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  String get avatarUrl => (session?['avatar'] ?? '').toString();

  /// Ganti foto profil; [bytes] null = hapus foto.
  Future<String?> changeAvatar(Uint8List? bytes) async {
    final token = session?['token'];
    if (token is! String) return 'Masuk ke akunmu dulu untuk mengganti foto';
    if (!cloud.ready) return 'Butuh koneksi internet';
    try {
      final url =
          bytes == null ? '' : await cloud.uploadImage(bytes, folder: 'avatars');
      final u = await cloud.callUser(
          'update_user_avatar', {'p_token': token, 'p_avatar': url});
      session = {...?session, ...u};
      await prefs.setString('session', jsonEncode(session));
      notifyListeners();
      return null;
    } on CloudError catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal mengunggah foto. Coba lagi.';
    }
  }

  /// Masuk ke akun demo penjual (untuk penguji), tanpa password.
  Future<String?> loginDemoSeller() async {
    if (!cloud.ready) return 'Tidak terhubung ke server. Periksa internet kamu.';
    try {
      final u = await cloud.callUser('login_demo_seller', {});
      await _applySession(u);
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Masuk ke panel penjual: login biasa + kode toko (sekali saja).
  Future<String?> loginAsSeller(
      String email, String password, String code) async {
    final err = await login(email, password);
    if (err != null) return err;
    if (isSeller) return null;
    try {
      final u = await cloud.callUser('promote_to_seller', {
        'p_token': session?['token'],
        'p_code': code.trim().toUpperCase(),
      });
      await _applySession(u);
      notifyListeners();
      return null;
    } catch (e) {
      await logout();
      return e.toString();
    }
  }

  Future<void> loginAsGuest() async {
    session = {'guest': true, 'name': 'Tamu'};
    await prefs.setString('session', jsonEncode(session));
    await _reloadOrders();
    notifyListeners();
  }

  Future<void> logout() async {
    final token = session?['token'];
    if (token is String && cloud.ready) await cloud.logoutUser(token);
    session = null;
    await prefs.remove('session');
    await _db.clear('cart');
    await _db.clear('orders');
    messages = [];
    await _loadLocal();
    notifyListeners();
  }

  bool get onboarded => prefs.getBool('onboarded') ?? false;
  Future<void> setOnboarded(bool v) async {
    await prefs.setBool('onboarded', v);
    notifyListeners();
  }

  /// Reset data lokal (keranjang, favorit, notifikasi) & muat ulang katalog.
  Future<void> resetLocal() async {
    await _db.clear('cart');
    await _db.clear('favorites');
    await _db.clear('notifications');
    if (!cloud.ready) {
      await _db.clear('products');
      await _db.clear('orders');
      for (final p in seedProducts()) {
        await _db.insert('products', p.toMap());
      }
    }
    await _loadLocal();
    if (cloud.ready) await syncFromCloud(silent: true);
    await _loadLocal();
    notifyListeners();
  }
}

final app = AppState();
