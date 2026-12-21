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

  // ---------------- STORAGE ----------------
  Future<String> uploadImage(Uint8List bytes) async {
    final path =
        'products/${DateTime.now().millisecondsSinceEpoch}_${bytes.length}.jpg';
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
