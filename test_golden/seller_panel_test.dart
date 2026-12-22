// Tes tampilan panel penjual dengan data contoh + simpan gambar layar.
import 'dart:io';

import 'package:atlete_trend/data/app_state.dart';
import 'package:atlete_trend/data/seed.dart';
import 'package:atlete_trend/models.dart';
import 'package:atlete_trend/screens/auth_screen.dart';
import 'package:atlete_trend/screens/checkout_screen.dart';
import 'package:atlete_trend/screens/guide_screen.dart';
import 'package:atlete_trend/screens/seller_shell.dart';
import 'package:atlete_trend/screens/tracking_screen.dart';
import 'package:atlete_trend/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    loader.addFont(rootBundle.load(f));
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFont('Inter', [
      'assets/fonts/Inter-Regular.ttf',
      'assets/fonts/Inter-Medium.ttf',
      'assets/fonts/Inter-SemiBold.ttf',
      'assets/fonts/Inter-Bold.ttf',
    ]);
    await _loadFont('Playfair', ['assets/fonts/PlayfairDisplay.ttf']);
    await _loadFont('MaterialIcons', ['fonts/MaterialIcons-Regular.otf']);
  });

  testWidgets('Panel penjual tampil tanpa error', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    var id = 1;
    app.products = seedProducts().map((p) => p.copyWith(id: id++)).toList();
    app.products[3] = app.products[3].copyWith(stock: 2);
    app.products[8] = app.products[8].copyWith(stock: 0);
    app.session = {'role': 'penjual', 'name': 'Alya Nabila', 'token': 'x'};
    app.userName = 'Alya Nabila';
    final now = DateTime.now().millisecondsSinceEpoch;
    OrderLine line(Product p, int q) => OrderLine(
        productId: p.id!, name: p.name, image: p.cover, size: 42,
        colorName: p.colorName, qty: q, price: p.price);
    ShopOrder order(int i, String name, String status, List<OrderLine> l) =>
        ShopOrder(
            id: i, code: 'AT-261222-0000$i', lines: l,
            subtotal: l.fold(0, (a, b) => a + b.price * b.qty), shipping: 0,
            total: l.fold(0, (a, b) => a + b.price * b.qty), name: name,
            phone: '0812', address: 'Jakarta', payment: 'COD',
            status: status, createdAt: now - i * 3600000);
    app.orders = [
      order(1, 'Budi Santoso', 'Diproses', [line(app.products[0], 1)]),
      order(2, 'Siti Rahma', 'Dikirim', [line(app.products[5], 2)]),
      order(3, 'Andi Wijaya', 'Selesai', [line(app.products[1], 1)]),
      order(4, 'Rina Putri', 'Dibatalkan', [line(app.products[3], 1)]),
    ];

    await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const SellerShell()));
    await t.runAsync(() async {
      for (final p in app.products) {
        final name = p.cover.substring(6).split('#').first;
        await precacheImage(
            AssetImage('assets/images/$name.jpg'), t.element(find.byType(SellerShell)));
      }
    });
    await t.pumpAndSettle();

    expect(find.text('PANEL PENJUAL'), findsOneWidget);
    expect(find.text('Total Pendapatan'), findsOneWidget);
    expect(find.text('Perlu Diproses'), findsOneWidget);
    expect(find.text('Stok Menipis'), findsWidgets);
    await expectLater(find.byType(SellerShell),
        matchesGoldenFile('goldens/seller_dashboard.png'));

    // Pindah ke tab lain untuk memastikan tidak ada error tampilan.
    for (final tab in ['Produk', 'Pesanan', 'Chat', 'Profil']) {
      await t.tap(find.text(tab).last);
      await t.pumpAndSettle();
      await expectLater(find.byType(SellerShell),
          matchesGoldenFile('goldens/seller_${tab.toLowerCase()}.png'));
    }
    expect(Directory('test_golden/goldens').existsSync(), isTrue);
  });

  testWidgets('Halaman masuk dan panduan tampil tanpa error', (t) async {
    t.view.physicalSize = const Size(1080, 2640);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    app.session = null;
    final now = DateTime(2026, 12, 22, 15).millisecondsSinceEpoch;
    const jam = 3600000;
    final paket = ShopOrder(
        id: 9, code: 'AT-261222-00009', lines: const [], subtotal: 0,
        shipping: 0, total: 0, name: 'Budi', phone: '', payment: 'COD',
        address: 'Jl. Contoh No. 1, Bekasi', status: 'Dikirim',
        createdAt: now - 30 * jam);
    app.orders = [paket];
    app.products = [seedProducts()[1].copyWith(id: 2)];
    app.cart = [
      const CartItem(
          id: 1, productId: 2, size: 42, color: 0, colorName: 'Abu-abu', qty: 1)
    ];
    app.shipments = {
      9: Shipment(9, 'JNE', 'JNE1234567890', [
        TrackEvent(now - 24 * jam, 'Paket diserahkan ke kurir', ''),
        TrackEvent(now - 10 * jam, 'Paket menuju kota tujuan', 'Jakarta'),
        TrackEvent(now, 'Paket tiba di kota tujuan', 'Bekasi'),
      ]),
    };
    for (final e in {
      'login': const LoginScreen(),
      'panduan': const GuideScreen(),
      'lacak': TrackingScreen(order: paket),
      'checkout': const CheckoutScreen(),
    }.entries) {
      await t.pumpWidget(MaterialApp(
          key: ValueKey(e.key),
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          home: e.value));
      await t.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/${e.key}.png'));
    }
  });
}
