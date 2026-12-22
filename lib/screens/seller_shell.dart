import 'package:flutter/material.dart';

import '../avatar.dart';
import '../data/app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'chat_screen.dart';
import 'manage_products_screen.dart';
import 'orders_screen.dart';
import 'product_form_screen.dart';
import 'product_list_screen.dart';
import 'profile_screen.dart';

/// Tab aktif panel penjual.
final ValueNotifier<int> sellerTab = ValueNotifier<int>(0);

/// Panel khusus penjual (admin toko).
class SellerShell extends StatefulWidget {
  const SellerShell({super.key});
  @override
  State<SellerShell> createState() => _SellerShellState();
}

class _SellerShellState extends State<SellerShell> {
  void _onTab() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    sellerTab.value = 0;
    sellerTab.addListener(_onTab);
  }

  @override
  void dispose() {
    sellerTab.removeListener(_onTab);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final i = sellerTab.value;
    return PopScope(
      canPop: i == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) sellerTab.value = 0;
      },
      child: Scaffold(
        body: IndexedStack(
          index: i,
          children: const [
            SellerDashboard(),
            ManageProductsScreen(embedded: true),
            OrdersScreen(embedded: true),
            ChatListScreen(embedded: true),
            ProfileScreen(),
          ],
        ),
        bottomNavigationBar: ListenableBuilder(
          listenable: app,
          builder: (context, _) {
            final pending =
                app.orders.where((o) => o.status == 'Diproses').length;
            final items = [
              (Icons.space_dashboard_outlined, Icons.space_dashboard, 'Dasbor', 0),
              (Icons.inventory_2_outlined, Icons.inventory_2, 'Produk', 0),
              (Icons.receipt_long_outlined, Icons.receipt_long, 'Pesanan', pending),
              (Icons.chat_bubble_outline_rounded, Icons.chat_bubble, 'Chat', app.unreadChat),
              (Icons.person_outline, Icons.person, 'Profil', 0),
            ];
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFEFEFEF))),
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  height: 62,
                  child: Row(
                    children: List.generate(items.length, (k) {
                      final it = items[k];
                      final sel = k == i;
                      return Expanded(
                        child: InkWell(
                          onTap: () => sellerTab.value = k,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Icon(sel ? it.$2 : it.$1,
                                      size: 24,
                                      color: sel
                                          ? AppColors.black
                                          : const Color(0xFF6B6B6B)),
                                  if (it.$4 > 0)
                                    Positioned(
                                      right: -9,
                                      top: -6,
                                      child: Container(
                                        padding: const EdgeInsets.all(3.5),
                                        constraints: const BoxConstraints(
                                            minWidth: 17, minHeight: 17),
                                        decoration: const BoxDecoration(
                                            color: AppColors.danger,
                                            shape: BoxShape.circle),
                                        child: Text('${it.$4}',
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w700)),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(it.$3,
                                  style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: sel
                                          ? FontWeight.w700
                                          : FontWeight.w400,
                                      color: sel
                                          ? AppColors.black
                                          : const Color(0xFF6B6B6B))),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ============================== DASBOR ==============================
class SellerDashboard extends StatelessWidget {
  const SellerDashboard({super.key});

  bool _today(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    final n = DateTime.now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final active =
            app.orders.where((o) => o.status != 'Dibatalkan').toList();
        final done = active
            .where((o) => o.status == 'Selesai' || o.status == 'Dikirim')
            .toList();
        final revenue = done.fold<double>(0, (a, b) => a + b.total);
        final pending =
            app.orders.where((o) => o.status == 'Diproses').length;
        final today = active.where((o) => _today(o.createdAt)).length;
        final sold = done.fold<int>(0, (a, b) => a + b.itemCount);
        final lowStock = app.products.where((p) => p.stock <= 5).toList()
          ..sort((a, b) => a.stock.compareTo(b.stock));
        final recent = app.orders.take(5).toList();
        final first = app.userName.split(' ').first;

        return Scaffold(
          backgroundColor: const Color(0xFFF7F7F7),
          body: SafeArea(
            bottom: false,
            child: RefreshIndicator(
              color: AppColors.black,
              onRefresh: () async {
                await app.syncFromCloud();
                await app.loadMessages();
              },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
                children: [
                  // ----- Header -----
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('PANEL PENJUAL',
                                style: TextStyle(
                                    fontSize: 11,
                                    letterSpacing: 1.6,
                                    color: AppColors.sub,
                                    fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Text('Halo, $first 👋',
                                style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.4)),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => sellerTab.value = 4,
                        child:
                            UserAvatar(key: ValueKey(app.avatarUrl), size: 44),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // ----- Kartu pendapatan -----
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.black,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.account_balance_wallet_outlined,
                                color: Colors.white70, size: 18),
                            const SizedBox(width: 8),
                            const Text('Total Pendapatan',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 13)),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white12,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                      app.online
                                          ? Icons.circle
                                          : Icons.circle_outlined,
                                      size: 8,
                                      color: app.online
                                          ? Colors.greenAccent
                                          : Colors.orangeAccent),
                                  const SizedBox(width: 5),
                                  Text(app.online ? 'Live' : 'Offline',
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 11)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(rupiah(revenue),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.5)),
                        ),
                        const SizedBox(height: 4),
                        Text('Dari $sold pasang terjual • pesanan dikirim & selesai',
                            style: const TextStyle(
                                color: Colors.white54, fontSize: 11.5)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // ----- Statistik -----
                  Row(
                    children: [
                      _Stat(
                          icon: Icons.pending_actions_outlined,
                          value: '$pending',
                          label: 'Perlu Diproses',
                          highlight: pending > 0,
                          onTap: () => sellerTab.value = 2),
                      const SizedBox(width: 10),
                      _Stat(
                          icon: Icons.today_outlined,
                          value: '$today',
                          label: 'Pesanan Hari Ini',
                          onTap: () => sellerTab.value = 2),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _Stat(
                          icon: Icons.inventory_2_outlined,
                          value: '${app.products.length}',
                          label: 'Produk Aktif',
                          onTap: () => sellerTab.value = 1),
                      const SizedBox(width: 10),
                      _Stat(
                          icon: Icons.warning_amber_rounded,
                          value: '${lowStock.length}',
                          label: 'Stok Menipis',
                          highlight: lowStock.isNotEmpty,
                          onTap: () => sellerTab.value = 1),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // ----- Aksi cepat -----
                  const Text('Aksi Cepat',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _Action(
                          icon: Icons.add_box_outlined,
                          label: 'Tambah\nProduk',
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const ProductFormScreen()))),
                      _Action(
                          icon: Icons.receipt_long_outlined,
                          label: 'Pesanan\nMasuk',
                          onTap: () => sellerTab.value = 2),
                      _Action(
                          icon: Icons.chat_bubble_outline_rounded,
                          label: 'Chat\nPembeli',
                          badge: app.unreadChat,
                          onTap: () => sellerTab.value = 3),
                      _Action(
                          icon: Icons.storefront_outlined,
                          label: 'Lihat\nToko',
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const ProductListScreen(
                                      title: 'Tampilan Toko')))),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // ----- Pesanan terbaru -----
                  SectionTitle('Pesanan Terbaru',
                      action: 'Lihat Semua',
                      onAction: () => sellerTab.value = 2),
                  const SizedBox(height: 10),
                  if (recent.isEmpty)
                    const _Empty('Belum ada pesanan masuk.')
                  else
                    for (final o in recent) _OrderRow(o),
                  const SizedBox(height: 20),

                  // ----- Stok menipis -----
                  SectionTitle('Stok Menipis',
                      action: 'Kelola',
                      onAction: () => sellerTab.value = 1),
                  const SizedBox(height: 10),
                  if (lowStock.isEmpty)
                    const _Empty('Semua stok aman (lebih dari 5 pasang).')
                  else
                    for (final p in lowStock.take(5)) _StockRow(p),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final bool highlight;
  final VoidCallback onTap;
  const _Stat(
      {required this.icon,
      required this.value,
      required this.label,
      required this.onTap,
      this.highlight = false});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: highlight
                    ? const Color(0xFFFFC9A8)
                    : const Color(0xFFEDEDED)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: highlight
                      ? const Color(0xFFFFF1E8)
                      : AppColors.field,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon,
                    size: 19,
                    color: highlight
                        ? const Color(0xFFEF6C00)
                        : AppColors.black),
              ),
              const SizedBox(height: 12),
              Text(value,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.sub)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;
  const _Action(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.badge = 0});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFEDEDED)),
                  ),
                  child: Icon(icon, size: 24),
                ),
                if (badge > 0)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                          color: AppColors.danger, shape: BoxShape.circle),
                      child: Text('$badge',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, height: 1.25)),
          ],
        ),
      ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  final ShopOrder o;
  const _OrderRow(this.o);
  @override
  Widget build(BuildContext context) {
    final c = statusColor(o.status);
    return GestureDetector(
      onTap: () => sellerTab.value = 2,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEDEDED)),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 48,
                height: 44,
                color: AppColors.card,
                child: o.lines.isEmpty || o.lines.first.image.isEmpty
                    ? const Icon(Icons.receipt_long_outlined, size: 20)
                    : AppImage(o.lines.first.image,
                        fit: BoxFit.cover, cacheWidth: 200),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(o.name.isEmpty ? o.code : o.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text('${o.code} • ${o.itemCount} item',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(fontSize: 11.5, color: AppColors.sub)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(rupiah(o.total),
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: c.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(o.status,
                      style: TextStyle(
                          color: c,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StockRow extends StatelessWidget {
  final Product p;
  const _StockRow(this.p);
  @override
  Widget build(BuildContext context) {
    final empty = p.stock <= 0;
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => ProductFormScreen(product: p))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEDEDED)),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 48,
                height: 44,
                color: AppColors.card,
                child: AppImage(p.cover, fit: BoxFit.cover, cacheWidth: 200),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(p.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: empty ? const Color(0xFFFDECEC) : const Color(0xFFFFF1E8),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(empty ? 'Habis' : 'Sisa ${p.stock}',
                  style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: empty ? AppColors.danger : const Color(0xFFEF6C00))),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  final String text;
  const _Empty(this.text);
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDEDED)),
      ),
      child: Text(text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.sub, fontSize: 13)),
    );
  }
}
