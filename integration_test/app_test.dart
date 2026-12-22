// Tes end-to-end: menekan semua fitur utama seperti pengguna asli
// dan menyimpan screenshot setiap langkah.
import 'package:atlete_trend/data/app_state.dart';
import 'package:atlete_trend/main.dart' as entry;
import 'package:atlete_trend/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

late IntegrationTestWidgetsFlutterBinding binding;
int _shot = 0;

Future<void> pumpUntil(WidgetTester t, Finder f, {int seconds = 30}) async {
  // ignore: avoid_print
  print('E2E> tunggu $f');
  final end = DateTime.now().add(Duration(seconds: seconds));
  while (DateTime.now().isBefore(end)) {
    await t.pump(const Duration(milliseconds: 200));
    if (f.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Timeout menunggu: $f');
}

Future<void> settle(WidgetTester t, [int ms = 900]) async {
  for (int i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> shot(WidgetTester t, String name) async {
  await settle(t, 600);
  _shot++;
  // ignore: avoid_print
  print('E2E> OK langkah $_shot: $name');
}

Future<void> scrollTo(WidgetTester t, Finder f) async {
  // Scroll ke bawah dulu, lalu ke atas, sampai elemen ditemukan.
  for (int i = 0; i < 18 && f.evaluate().isEmpty; i++) {
    await settle(t, 300);
    if (f.evaluate().isNotEmpty) break;
    // Abaikan area scroll di dalam kolom teks.
    final scrollables = find.byElementPredicate((e) {
      final w = e.widget;
      return w is Scrollable &&
          w.axisDirection == AxisDirection.down &&
          e.findAncestorWidgetOfExactType<EditableText>() == null;
    });
    if (scrollables.evaluate().isEmpty) break;
    final dy = i < 8 ? -250.0 : 250.0;
    await t.drag(scrollables.last, Offset(0, dy), warnIfMissed: false);
    await settle(t, 300);
  }
  await pumpUntil(t, f);
}

Future<void> tapIt(WidgetTester t, Finder f) async {
  await scrollTo(t, f);
  final el = f.first.evaluate().first;
  if (Scrollable.maybeOf(el) != null) {
    await Scrollable.ensureVisible(el, alignment: 0.5);
  }
  await t.pump(const Duration(milliseconds: 300));
  await t.tap(f.first, warnIfMissed: false);
  await settle(t);
}

Future<void> typeIn(WidgetTester t, Finder f, String text) async {
  await scrollTo(t, f);
  final el = f.first.evaluate().first;
  if (Scrollable.maybeOf(el) != null) {
    await Scrollable.ensureVisible(el, alignment: 0.4);
  }
  await settle(t, 300);
  await t.enterText(f.first, text);
  await settle(t, 300);
  // Pastikan teks benar-benar masuk ke controller.
  final ed = find.descendant(of: f.first, matching: find.byType(EditableText));
  if (ed.evaluate().isNotEmpty) {
    final ctrl = t.widget<EditableText>(ed.first).controller;
    if (ctrl.text != text) {
      // ignore: avoid_print
      print('E2E> isi ulang manual: ${ctrl.text} -> $text');
      ctrl.text = text;
      await settle(t, 300);
    }
  }
}

Future<void> back(WidgetTester t) async {
  await tapIt(t, find.byIcon(Icons.arrow_back_ios_new_rounded));
}

Future<void> tab(WidgetTester t, String label) async {
  await tapIt(t, find.text(label).last);
}

void main() {
  binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Semua fitur Atlete Trend', timeout: const Timeout(Duration(minutes: 12)), (t) async {
    final originalErrorBuilder = ErrorWidget.builder;
    entry.main();
    await settle(t, 500);

    // ---------- ONBOARDING ----------
    await pumpUntil(t, find.text('LEWATI'), seconds: 60);
    await shot(t, 'onboarding_1');
    await tapIt(t, find.text('Jelajahi'));
    await shot(t, 'onboarding_2');
    await tapIt(t, find.text('LEWATI'));

    // ---------- DAFTAR AKUN ----------
    final email = 'e2e${DateTime.now().millisecondsSinceEpoch}@atletetrend.id';
    await pumpUntil(t, find.text('Selamat Datang'), seconds: 30);
    await shot(t, 'login');
    await tapIt(t, find.text('Daftar Sekarang'));
    await pumpUntil(t, find.text('Daftar Akun'));
    await typeIn(t, find.widgetWithText(TextFormField, 'Nama Lengkap'), 'Penguji Otomatis');
    await typeIn(t, find.widgetWithText(TextFormField, 'Email'), email);
    await typeIn(t, find.widgetWithText(TextFormField, 'No. Telepon'), '081234567890');
    await typeIn(t, find.widgetWithText(TextFormField, 'Password'), 'rahasia123');
    await typeIn(t, find.widgetWithText(TextFormField, 'Ulangi Password'), 'rahasia123');
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t);
    await tapIt(t, find.byType(Checkbox));
    await shot(t, 'register');
    await tapIt(t, find.widgetWithText(BlackButton, 'Daftar'));

    // ---------- HOME ----------
    await pumpUntil(t, find.text('Sedang Tren'), seconds: 40);
    await shot(t, 'home');
    await tapIt(t, find.text('Adidas'));
    await shot(t, 'home_filter_adidas');
    await tapIt(t, find.text('Semua'));
    await shot(t, 'home_after_all');

    // ---------- SEARCH ----------
    await tapIt(t, find.text('Cari sneakers, merek...'));
    await pumpUntil(t, find.byType(TextField));
    await t.enterText(find.byType(TextField).first, 'samba');
    await settle(t);
    expect(find.text('Adidas Samba'), findsWidgets);
    await shot(t, 'search_samba');
    await back(t);

    // ---------- DETAIL + ADD TO CART ----------
    await tapIt(t, find.text("Nike Air Force 1 '07"));
    await pumpUntil(t, find.text('Tambah ke Keranjang'));
    await shot(t, 'detail');
    await tapIt(t, find.text('Panduan Ukuran'));
    await shot(t, 'size_guide');
    await t.tapAt(const Offset(20, 60));
    await settle(t);
    await tapIt(t, find.text('42'));
    await tapIt(t, find.text('Tambah ke Keranjang'));
    await pumpUntil(t, find.textContaining('masuk keranjang'));
    await shot(t, 'added_to_cart');
    await back(t);

    // ---------- CART ----------
    await tab(t, 'Keranjang');
    await pumpUntil(t, find.textContaining('Keranjang ('));
    await shot(t, 'cart');
    await tapIt(t, find.byIcon(Icons.add));
    await settle(t);
    await shot(t, 'cart_qty_plus');

    // ---------- CHECKOUT ----------
    await tapIt(t, find.text('Lanjut ke Pembayaran'));
    await scrollTo(t, find.text('Pilih Kurir'));
    await shot(t, 'checkout');
    await tapIt(t, find.widgetWithText(ChoiceChip, 'AnterAja'));
    await tapIt(t, find.text('Transfer Bank'));
    await tapIt(t, find.textContaining('Bayar Rp'));
    await pumpUntil(t, find.text('Pesanan Berhasil!'), seconds: 40);
    await shot(t, 'order_success');
    await tapIt(t, find.text('Lihat Pesanan Saya'));
    await pumpUntil(t, find.textContaining('AT-'));
    await shot(t, 'orders');
    await tapIt(t, find.textContaining('AT-'));
    // Pembeli tidak boleh mengubah status, hanya membatalkan.
    expect(find.text('Ubah Status'), findsNothing);
    await tapIt(t, find.text('Batalkan Pesanan'));
    await shot(t, 'order_detail');
    await tapIt(t, find.widgetWithText(TextButton, 'Batalkan'));
    await settle(t, 2500);
    await tapIt(t, find.textContaining('AT-'));
    await tapIt(t, find.text('Hapus Riwayat Pesanan'));
    await tapIt(t, find.widgetWithText(TextButton, 'Hapus'));
    await settle(t, 2000);
    await shot(t, 'orders_after_delete');
    await back(t);

    // ---------- FAVORITES ----------
    await tab(t, 'Favorit');
    await pumpUntil(t, find.textContaining('Favorit ('));
    await shot(t, 'favorites');

    // ---------- SHOP / CATEGORIES ----------
    await tab(t, 'Belanja');
    await pumpUntil(t, find.text('Kategori'));
    await shot(t, 'categories');
    await tapIt(t, find.text('Lari'));
    await pumpUntil(t, find.textContaining('produk'));
    await shot(t, 'category_running');
    await tapIt(t, find.byIcon(Icons.tune_rounded));
    await pumpUntil(t, find.text('Filter & Urutkan'));
    await tapIt(t, find.text('Harga Terendah'));
    await shot(t, 'filter_sheet');
    await tapIt(t, find.text('Terapkan'));
    await shot(t, 'category_sorted');
    await back(t);

    // ---------- PEMBELI TIDAK MELIHAT MENU ADMIN ----------
    await tab(t, 'Profil');
    await pumpUntil(t, find.text('Notifikasi'));
    await shot(t, 'profile_buyer');
    // Foto profil: unggah ke Supabase, tampil, lalu hapus lewat menu.
    final foto = await rootBundle.load('assets/images/samba.jpg');
    expect(await app.changeAvatar(foto.buffer.asUint8List()), isNull);
    expect(app.avatarUrl, startsWith('https://'));
    final res = await NetworkAssetBundle(Uri.parse(app.avatarUrl)).load('');
    expect(res.lengthInBytes, foto.lengthInBytes);
    await settle(t, 2000);
    await tapIt(t, find.byTooltip('Ganti Foto Profil'));
    await pumpUntil(t, find.text('Pilih dari Galeri'));
    await tapIt(t, find.text('Hapus Foto'));
    await settle(t, 3000);
    expect(app.avatarUrl, isEmpty);
    await shot(t, 'avatar_ok');
    expect(find.text('Kelola Produk'), findsNothing);
    expect(find.text('Pesanan Masuk'), findsNothing);

    // ---------- ABOUT / CONTACT / NOTIF ----------
    await tapIt(t, find.text('Tentang Atlete Trend'));
    await pumpUntil(t, find.text('Lebih dari\nSekadar Toko.'));
    await shot(t, 'about');
    await back(t);
    await tapIt(t, find.text('Hubungi Kami'));
    await pumpUntil(t, find.text('Lokasi Kami'));
    await shot(t, 'contact');
    await back(t);
    await tapIt(t, find.text('Chat dengan Penjual'));
    await pumpUntil(t, find.text('Tulis pesan...'));
    await shot(t, 'buyer_chat_open');
    await back(t);
    await tapIt(t, find.text('Notifikasi'));
    await shot(t, 'notifications');
    await back(t);

    // ---------- TARIK UNTUK REFRESH (sinkron Supabase) ----------
    await tab(t, 'Beranda');
    await pumpUntil(t, find.text('Sedang Tren'));
    await t.drag(find.byType(CustomScrollView).first, const Offset(0, 400));
    await settle(t, 6000);
    await pumpUntil(t, find.text('Sedang Tren'));
    await shot(t, 'after_refresh');

    // ---------- KELUAR & MASUK LAGI ----------
    await tab(t, 'Profil');
    await tapIt(t, find.text('Keluar dari Akun'));
    await tapIt(t, find.widgetWithText(TextButton, 'Keluar'));
    await pumpUntil(t, find.text('Selamat Datang'), seconds: 20);
    await typeIn(t, find.widgetWithText(TextFormField, 'Email'), email);
    await typeIn(t, find.widgetWithText(TextFormField, 'Password'), 'rahasia123');
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t);
    await tapIt(t, find.widgetWithText(BlackButton, 'Masuk'));
    await pumpUntil(t, find.text('Sedang Tren'), seconds: 30);
    await shot(t, 'login_again');
    // Pesanan milik akun uji, dipakai untuk tes pengiriman di sisi penjual.
    final uji = app.products.firstWhere((p) => p.name == 'Adidas Samba');
    expect(
        await app.addToCart(uji, 42, uji.colors.first, uji.colorName, 1), isNull);
    final kirim = (await app.checkout(
        name: 'Penguji Otomatis',
        phone: '081234567890',
        address: 'Alamat uji otomatis',
        payment: 'Transfer Bank',
        courier: 'SiCepat'))!;
    expect(app.shipments[kirim.id]?.courier, 'SiCepat');
    await settle(t, 1500);

    // ---------- SISI PEMBELI (tamu): chat, checkout, batalkan ----------
    await tab(t, 'Profil');
    await tapIt(t, find.text('Keluar dari Akun'));
    await tapIt(t, find.widgetWithText(TextButton, 'Keluar'));
    await pumpUntil(t, find.text('Lanjut sebagai Tamu'), seconds: 20);
    await tapIt(t, find.text('Lanjut sebagai Tamu'));
    await pumpUntil(t, find.text('Sedang Tren'), seconds: 30);
    await tapIt(t, find.byTooltip('Chat Penjual'));
    await pumpUntil(t, find.text('Tulis pesan...'));
    await t.enterText(find.byType(TextField).last, 'Halo kak, stok Samba ukuran 42 ada?');
    await settle(t);
    await tapIt(t, find.byIcon(Icons.send_rounded));
    await pumpUntil(t, find.text('Halo kak, stok Samba ukuran 42 ada?'),
        seconds: 20);
    await shot(t, 'buyer_chat');
    // Hapus satu pesan (tahan), lalu hapus seluruh chat.
    final msg = find.text('Halo kak, stok Samba ukuran 42 ada?');
    await t.longPress(msg.last);
    await settle(t);
    await tapIt(t, find.widgetWithText(TextButton, 'Hapus'));
    await settle(t, 3000);
    expect(msg, findsNothing);
    await t.enterText(find.byType(TextField).last, 'Pesan kedua');
    await settle(t);
    await tapIt(t, find.byIcon(Icons.send_rounded));
    await pumpUntil(t, find.text('Pesan kedua'), seconds: 20);
    await settle(t, 2000);
    await tapIt(t, find.byTooltip('Hapus Chat'));
    await tapIt(t, find.widgetWithText(TextButton, 'Hapus'));
    await pumpUntil(t, find.text('Mulai percakapan'), seconds: 20);
    await shot(t, 'chat_deleted');
    await back(t);
    await tapIt(t, find.text('Adidas Samba'));
    await pumpUntil(t, find.text('Tambah ke Keranjang'));
    await tapIt(t, find.text('Tambah ke Keranjang'));
    await settle(t, 3500);
    await back(t);
    await tab(t, 'Keranjang');
    await tapIt(t, find.text('Lanjut ke Pembayaran'));
    // Tamu wajib masuk/daftar sebelum checkout.
    await pumpUntil(t, find.text('Masuk Dulu Yuk'));
    await shot(t, 'guest_must_login');
    await tapIt(t, find.text('Nanti Saja'));
    // ---------- PANEL PENJUAL ----------
    await tab(t, 'Profil');
    await tapIt(t, find.text('Masuk / Daftar Akun'));
    await pumpUntil(t, find.text('Selamat Datang'), seconds: 20);
    await tapIt(t, find.text('Masuk sebagai Penjual'));
    await pumpUntil(t, find.text('Panel Penjual'));
    await typeIn(t, find.widgetWithText(TextFormField, 'Email'), email);
    await typeIn(t, find.widgetWithText(TextFormField, 'Password'), 'rahasia123');
    // Tanpa kode yang benar, pembeli tidak bisa masuk panel penjual.
    await typeIn(t, find.widgetWithText(TextFormField, 'Kode Toko'), 'SALAH-123');
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t);
    await tapIt(t, find.widgetWithText(BlackButton, 'Masuk ke Panel Penjual'));
    await settle(t, 4000);
    expect(find.text('Panel Penjual'), findsOneWidget);
    await shot(t, 'seller_code_rejected');
    await back(t);

    // ---------- PANDUAN & DEMO PENJUAL ----------
    await tapIt(t, find.text('Panduan Penggunaan'));
    await pumpUntil(t, find.text('Fitur CRUD Produk'));
    await shot(t, 'guide');
    await back(t);
    await tapIt(t, find.text('Coba Demo Penjual'));
    await pumpUntil(t, find.text('PANEL PENJUAL'), seconds: 30);
    await shot(t, 'seller_dashboard');
    await tab(t, 'Produk');
    await tapIt(t, find.text('Produk Baru'));
    await pumpUntil(t, find.text('Foto Produk'));
    // CREATE
    await tapIt(t, find.text('Tambah'));
    await tapIt(t, find.byKey(const Key('sample-3')));
    await typeIn(t, find.widgetWithText(TextFormField, 'Nama Produk'), 'Test Sneaker E2E');
    await typeIn(t, find.widgetWithText(TextFormField, 'Merek'), 'Puma');
    await typeIn(t, find.widgetWithText(TextFormField, 'Harga'), '1250000');
    await typeIn(t, find.widgetWithText(TextFormField, 'Deskripsi'), 'Produk uji otomatis untuk memastikan CRUD berjalan.');
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t);
    await shot(t, 'form_create');
    await tapIt(t, find.widgetWithText(BlackButton, 'Simpan Produk'));
    await pumpUntil(t, find.text('Cari produk...'), seconds: 30);
    await t.enterText(find.byType(TextField).first, 'Test Sneaker');
    await settle(t);
    await pumpUntil(t, find.text('Test Sneaker E2E'), seconds: 30);
    await shot(t, 'created');
    // UPDATE
    await tapIt(t, find.descendant(
        of: find.ancestor(
            of: find.text('Test Sneaker E2E'), matching: find.byType(ListTile)),
        matching: find.byTooltip('Ubah')));
    await pumpUntil(t, find.text('Ubah Produk'));
    await typeIn(t, find.widgetWithText(TextFormField, 'Nama Produk'), 'Test Sneaker E2E Edited');
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t);
    await tapIt(t, find.widgetWithText(BlackButton, 'Simpan Perubahan'));
    await pumpUntil(t, find.text('Kelola Produk'), seconds: 30);
    await t.enterText(find.byType(TextField).first, 'E2E Edited');
    await settle(t);
    await pumpUntil(t, find.text('Test Sneaker E2E Edited'), seconds: 30);
    await shot(t, 'updated');
    // DELETE
    await tapIt(t, find.descendant(
        of: find.ancestor(
            of: find.text('Test Sneaker E2E Edited'),
            matching: find.byType(ListTile)),
        matching: find.byTooltip('Hapus')));
    await tapIt(t, find.widgetWithText(TextButton, 'Hapus'));
    await settle(t, 3000);
    expect(find.text('Test Sneaker E2E Edited'), findsNothing);
    await shot(t, 'deleted');

    await tab(t, 'Pesanan');
    await tapIt(t, find.text(kirim.code));
    await scrollTo(t, find.text('Ubah Status'));
    await shot(t, 'seller_order');
    await tapIt(t, find.widgetWithText(ChoiceChip, 'Dikirim').last);
    await pumpUntil(t, find.text('Kirim Paket'));
    expect(find.text('Kurir pilihan pembeli'), findsOneWidget);
    await typeIn(t, find.widgetWithText(TextFormField, 'Nomor Resi SiCepat'),
        '001234567890');
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t);
    await tapIt(t, find.text('Kirim Sekarang'));
    await pumpUntil(t, find.text('Perjalanan Paket'), seconds: 30);
    await pumpUntil(t, find.text('001234567890'));
    await pumpUntil(t, find.text('Paket diserahkan ke kurir'));
    await pumpUntil(t, find.text('SiCepat'));
    await shot(t, 'shipped');
    await settle(t, 2500);
    await tapIt(t, find.text('Tambah Update'));
    await tapIt(t, find.text('Paket tiba di kota tujuan'));
    await tapIt(t, find.text('Simpan Update'));
    await pumpUntil(t, find.text('Tambah Update'), seconds: 20);
    await pumpUntil(t, find.text('Paket tiba di kota tujuan'), seconds: 20);
    await shot(t, 'tracking_update');
    // Penjual mencoba mengganti kurir: pilihan pembeli harus tetap dipakai.
    expect(await app.shipOrder(kirim, 'JNE', '001234567890'), isNull);
    expect(app.shipments[kirim.id]?.courier, 'SiCepat');
    // Sisi pembeli: notifikasi masuk dan konfirmasi paket diterima.
    expect(await app.login(email, 'rahasia123'), isNull);
    await settle(t, 1500);
    expect(app.notifications.any((n) => n.title == 'Pesanan ${kirim.code}'),
        isTrue);
    await tapIt(t, find.text('Paket Sudah Diterima'));
    await tapIt(t, find.widgetWithText(TextButton, 'Sudah Diterima'));
    await pumpUntil(t, find.text('Paket sudah diterima'), seconds: 20);
    expect(app.orders.firstWhere((o) => o.code == kirim.code).status, 'Selesai');
    await shot(t, 'buyer_received');
    // Bersihkan: kembalikan stok lalu hapus pesanan uji.
    await app.setOrderStatus(kirim, 'Dibatalkan');
    await app.deleteOrder(kirim);
    ErrorWidget.builder = originalErrorBuilder;
  });
}
