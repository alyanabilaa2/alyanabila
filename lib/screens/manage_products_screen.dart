import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'product_detail_screen.dart';
import 'product_form_screen.dart';

/// Halaman admin: daftar semua produk (READ), tambah (CREATE),
/// edit (UPDATE), dan hapus (DELETE).
class ManageProductsScreen extends StatefulWidget {
  /// true bila ditampilkan sebagai tab di panel penjual (tanpa tombol kembali).
  final bool embedded;
  const ManageProductsScreen({super.key, this.embedded = false});
  @override
  State<ManageProductsScreen> createState() => _ManageProductsScreenState();
}

class _ManageProductsScreenState extends State<ManageProductsScreen> {
  final _q = TextEditingController();
  String? _cat;

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<bool> _delete(Product p) async {
    final ok = await confirmDialog(context,
        title: 'Hapus produk?',
        message: '"${p.name}" akan dihapus permanen.');
    if (!ok) return false;
    final err = await app.deleteProduct(p);
    if (!mounted) return false;
    toast(context, err == null ? '${p.name} dihapus' : 'Gagal: $err');
    return err == null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: widget.embedded ? null : const BackChevron(),
          title: const Text('Kelola Produk')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-manage',
        backgroundColor: AppColors.black,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const ProductFormScreen())),
        icon: const Icon(Icons.add),
        label: const Text('Produk Baru'),
      ),
      body: ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final list =
              app.query(text: _q.text, category: _cat, sort: SortMode.name);
          final totalStock = app.products.fold<int>(0, (a, b) => a + b.stock);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Row(
                  children: [
                    _Stat('${app.products.length}', 'Produk'),
                    const SizedBox(width: 10),
                    _Stat('${app.brands.length}', 'Merek'),
                    const SizedBox(width: 10),
                    _Stat('$totalStock', 'Total Stok'),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  controller: _q,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Cari produk...',
                    prefixIcon: Icon(Icons.search, size: 20),
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              SizedBox(
                height: 42,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final c in [null, ...kCategories])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c ?? 'Semua'),
                          selected: _cat == c,
                          showCheckmark: false,
                          selectedColor: AppColors.black,
                          backgroundColor: AppColors.field,
                          side: BorderSide.none,
                          labelStyle: TextStyle(
                              fontSize: 12.5,
                              color:
                                  _cat == c ? Colors.white : AppColors.text),
                          onSelected: (_) => setState(() => _cat = c),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const EmptyState(
                        icon: Icons.inventory_2_outlined,
                        title: 'Tidak ada produk',
                        subtitle: 'Tambahkan produk dengan tombol di bawah.')
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                        itemCount: list.length,
                        itemBuilder: (c, i) {
                          final p = list[i];
                          return Dismissible(
                            key: ValueKey('mp-${p.id}'),
                            direction: DismissDirection.endToStart,
                            confirmDismiss: (_) => _delete(p),
                            background: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 24),
                              decoration: BoxDecoration(
                                  color: AppColors.danger,
                                  borderRadius: BorderRadius.circular(14)),
                              child: const Icon(Icons.delete_outline,
                                  color: Colors.white),
                            ),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border:
                                    Border.all(color: AppColors.cardBorder),
                              ),
                              child: Material(
                                type: MaterialType.transparency,
                                child: ListTile(
                                contentPadding: const EdgeInsets.fromLTRB(
                                    8, 6, 4, 6),
                                onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => ProductDetailScreen(
                                            productId: p.id!))),
                                leading: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    width: 62,
                                    height: 56,
                                    color: AppColors.card,
                                    child:
                                        AppImage(p.cover, fit: BoxFit.cover),
                                  ),
                                ),
                                title: Text(p.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14)),
                                subtitle: Text(
                                    '${p.brand} • ${p.category}\n${rupiah(p.price)} • Stok ${p.stock}',
                                    style: const TextStyle(
                                        fontSize: 12, height: 1.4)),
                                isThreeLine: true,
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Ubah',
                                      icon: const Icon(Icons.edit_outlined,
                                          size: 20),
                                      onPressed: () => Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                              builder: (_) =>
                                                  ProductFormScreen(
                                                      product: p))),
                                    ),
                                    IconButton(
                                      tooltip: 'Hapus',
                                      icon: const Icon(Icons.delete_outline,
                                          size: 20, color: AppColors.danger),
                                      onPressed: () => _delete(p),
                                    ),
                                  ],
                                ),
                              ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String v;
  final String l;
  const _Stat(this.v, this.l);
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
            color: AppColors.card, borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            Text(v,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            Text(l, style: const TextStyle(fontSize: 11.5, color: AppColors.sub)),
          ],
        ),
      ),
    );
  }
}
