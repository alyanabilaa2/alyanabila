import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';

/// Layanan cloud (Supabase): tabel `products`, tabel `orders`,
/// dan Storage bucket untuk foto produk.
class CloudService {
  bool ready = false;
  String? lastError;

  SupabaseClient get _c => Supabase.instance.client;

  Future<void> init() async {
    if (!AppConfig.cloudConfigured) return;
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        anonKey: AppConfig.supabaseAnonKey,
      );
      ready = true;
    } catch (e) {
      lastError = e.toString();
      ready = false;
    }
  }

  // ---------------- PRODUCTS ----------------
  Future<List<Map<String, dynamic>>> fetchProducts() async {
    final res = await _c.from('products').select().order('id', ascending: true);
    return res.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<Map<String, dynamic>> insertProduct(Map<String, dynamic> row) async {
    final res = await _c.from('products').insert(row).select().single();
    return Map<String, dynamic>.from(res);
  }

  Future<void> insertProducts(List<Map<String, dynamic>> rows) async {
    await _c.from('products').insert(rows);
  }

  Future<void> updateProduct(int id, Map<String, dynamic> row) async {
    await _c.from('products').update(row).eq('id', id);
  }

  Future<void> deleteProduct(int id) async {
    await _c.from('products').delete().eq('id', id);
  }

  // ---------------- ORDERS ----------------
  /// owner null = semua pesanan (khusus penjual).
  Future<List<Map<String, dynamic>>> fetchOrders(String? owner) async {
    final base = _c.from('orders').select();
    final res = await (owner == null ? base : base.eq('owner', owner))
        .order('id', ascending: true);
    return res.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<Map<String, dynamic>> insertOrder(Map<String, dynamic> row) async {
    final res = await _c.from('orders').insert(row).select().single();
    return Map<String, dynamic>.from(res);
  }

  Future<void> updateOrder(int id, Map<String, dynamic> row) async {
    await _c.from('orders').update(row).eq('id', id);
  }

  Future<void> deleteOrder(int id) async {
    await _c.from('orders').delete().eq('id', id);
  }

  // ---------------- AKUN (RPC Supabase) ----------------
  /// Memanggil fungsi Postgres (register_user / login_user / ...).
  /// Melempar [CloudError] berisi pesan yang ramah pengguna.
  Future<Map<String, dynamic>> callUser(
      String fn, Map<String, dynamic> params) async {
    try {
      final res = await _c.rpc(fn, params: params);
      if (res == null) return {};
      return Map<String, dynamic>.from(res as Map);
    } on PostgrestException catch (e) {
      throw CloudError(e.message);
    } catch (e) {
      throw CloudError('Tidak bisa terhubung ke server. Periksa internet kamu.');
    }
  }

  Future<void> logoutUser(String token) async {
    try {
      await _c.rpc('logout_user', params: {'p_token': token});
    } catch (_) {}
  }

  // ---------------- CHECKOUT & STATUS (atomik di server) ----------------
  Future<Map<String, dynamic>> placeOrder(Map<String, dynamic> params) =>
      callUser('place_order', params);

  Future<Map<String, dynamic>> setOrderStatus(int id, String status) =>
      callUser('set_order_status', {'p_id': id, 'p_status': status});

  // ---------------- PENGIRIMAN ----------------
  Future<List<Map<String, dynamic>>> fetchShipments(List<int> orderIds) async {
    if (orderIds.isEmpty) return [];
    final res =
        await _c.from('shipments').select().inFilter('order_id', orderIds);
    return res.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  // ---------------- CHAT ----------------
  Future<List<Map<String, dynamic>>> fetchMessages(String? thread) async {
    // thread null = penjual. Chat yang dihapus di sisi sendiri tidak diambil.
    final base = _c.from('messages').select();
    final res = await (thread == null
            ? base.eq('deleted_by_seller', false)
            : base.eq('thread', thread).eq('deleted_by_buyer', false))
        .order('id', ascending: true)
        .limit(1000);
    return res.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> sendMessage(Map<String, dynamic> row) async {
    await _c.from('messages').insert(row);
  }

  /// Hapus satu pesan (untuk kedua pihak).
  Future<void> deleteMessage(int id) async {
    await _c.from('messages').delete().eq('id', id);
  }

  /// Hapus seluruh chat, hanya di sisi yang menghapus.
  Future<void> hideThread(String thread, {required bool asSeller}) async {
    await _c.from('messages').update({
      asSeller ? 'deleted_by_seller' : 'deleted_by_buyer': true,
    }).eq('thread', thread);
  }

  Future<void> markRead(String thread, {required bool asSeller}) async {
    if (asSeller) {
      await _c
          .from('messages')
          .update({'read_by_seller': true})
          .eq('thread', thread)
          .eq('sender', 'pembeli');
    } else {
      await _c
          .from('messages')
          .update({'read_by_buyer': true})
          .eq('thread', thread)
          .eq('sender', 'penjual');
    }
  }

  // ---------------- REALTIME ----------------
  RealtimeChannel? _channel;

  /// Dengarkan perubahan tabel products / orders / messages secara langsung.
  void listen(void Function(String table) onChange) {
    if (!ready || _channel != null) return;
    try {
      _channel = _c.channel('atlete-sync')
        ..onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'products',
            callback: (_) => onChange('products'))
        ..onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'orders',
            callback: (_) => onChange('orders'))
        ..onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'messages',
            callback: (_) => onChange('messages'))
        ..onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'shipments',
            callback: (_) => onChange('orders'))
        ..subscribe();
    } catch (_) {}
  }

  // ---------------- STORAGE ----------------
  Future<String> uploadImage(Uint8List bytes,
      {String folder = 'products'}) async {
    final path =
        '$folder/${DateTime.now().millisecondsSinceEpoch}_${bytes.length}.jpg';
    await _c.storage.from(AppConfig.storageBucket).uploadBinary(
          path,
          bytes,
          fileOptions:
              const FileOptions(contentType: 'image/jpeg', upsert: true),
        );
    return _c.storage.from(AppConfig.storageBucket).getPublicUrl(path);
  }
}

class CloudError implements Exception {
  final String message;
  CloudError(this.message);
  @override
  String toString() => message;
}
