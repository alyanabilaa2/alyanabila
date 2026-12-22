import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'chat_screen.dart';
import 'main_shell.dart';
import 'product_form_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final int productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final _pc = PageController();
  int _img = 0;
  int? _size;
  int _color = 0;
  int _qty = 1;
  bool _expanded = false;

  Future<void> _delete(Product p) async {
    final ok = await confirmDialog(context,
        title: 'Hapus produk?',
        message:
            '"${p.name}" akan dihapus permanen dari katalog, keranjang, dan favorit.');
    if (!ok) return;
    final err = await app.deleteProduct(p);
    if (!mounted) return;
    if (err != null) {
      toast(context, 'Gagal menghapus: $err');
    } else {
      Navigator.pop(context);
      toast(context, '${p.name} dihapus');
    }
  }

  void _sizeGuide() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Panduan Ukuran',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              const Text('Panduan ukuran (EU ke panjang kaki)',
                  style: TextStyle(color: AppColors.sub)),
              const SizedBox(height: 14),
              Table(
                border: TableBorder.all(color: const Color(0xFFEAEAEA)),
                children: [
                  _row(['EU', 'US', 'UK', 'CM'], head: true),
                  _row(['36', '4.5', '3.5', '22.5']),
                  _row(['38', '6', '5', '24']),
                  _row(['40', '7', '6', '25']),
                  _row(['42', '8.5', '7.5', '26.5']),
                  _row(['44', '10', '9', '28']),
                  _row(['46', '12', '11', '29.5']),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  TableRow _row(List<String> c, {bool head = false}) => TableRow(
        decoration: BoxDecoration(color: head ? AppColors.field : null),
        children: c
            .map((e) => Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(e,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontWeight:
                              head ? FontWeight.w600 : FontWeight.w400)),
                ))
            .toList(),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final p = app.productById(widget.productId);
        if (p == null) {
          return Scaffold(
            appBar: AppBar(leading: const BackChevron()),
            body: const EmptyState(
                icon: Icons.inventory_2_outlined,
                title: 'Produk tidak tersedia',
                subtitle: 'Produk ini sudah dihapus.'),
          );
        }
        final images = p.images.isEmpty ? [p.cover] : p.images;
        // Ukuran otomatis terpilih supaya tombol keranjang langsung bisa dipakai.
        if (_size == null || !p.sizes.contains(_size)) {
          _size = p.sizes.isEmpty
              ? 0
              : (p.sizes.contains(42) ? 42 : p.sizes[p.sizes.length ~/ 2]);
        }
        if (_img >= images.length) _img = 0;
        if (_color >= p.colors.length) _color = 0;
        final fav = app.isFav(p.id);
        final colorName =
            p.colors.isEmpty ? p.colorName : (_color == 0 ? p.colorName : colorNameOf(p.colors[_color]));
        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    children: [
                      const BackChevron(),
                      const Spacer(),
                      if (!app.isSeller)
                        IconButton(
                          tooltip: 'Tanya Penjual',
                          onPressed: () => openChat(context,
                              draft:
                                  'Halo kak, saya mau tanya tentang ${p.name}. '),
                          icon: const Icon(Icons.chat_bubble_outline_rounded,
                              size: 23),
                        ),
                      IconButton(
                        onPressed: () => app.toggleFav(p),
                        icon: Icon(fav ? Icons.favorite : Icons.favorite_border,
                            size: 26),
                      ),
                      IconButton(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(
                              text:
                                  '${p.name} - ${rupiah(p.price)} di Atlete Trend 👟'));
                          toast(context, 'Info produk disalin untuk dibagikan');
                        },
                        icon: const Icon(Icons.ios_share_rounded, size: 24),
                      ),
                      if (app.isSeller)
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        onSelected: (v) {
                          if (v == 'edit') {
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        ProductFormScreen(product: p)));
                          } else if (v == 'delete') {
                            _delete(p);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                              value: 'edit',
                              child: Row(children: [
                                Icon(Icons.edit_outlined, size: 20),
                                SizedBox(width: 10),
                                Text('Ubah Produk')
                              ])),
                          PopupMenuItem(
                              value: 'delete',
                              child: Row(children: [
                                Icon(Icons.delete_outline,
                                    size: 20, color: AppColors.danger),
                                SizedBox(width: 10),
                                Text('Hapus Produk',
                                    style: TextStyle(color: AppColors.danger))
                              ])),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      // Image carousel
                      SizedBox(
                        height: 250,
                        child: Stack(
                          children: [
                            PageView.builder(
                              controller: _pc,
                              itemCount: images.length,
                              onPageChanged: (i) => setState(() => _img = i),
                              itemBuilder: (c, i) => Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(18),
                                  child: Container(
                                    color: AppColors.card,
                                    child: AppImage(images[i],
                                        fit: BoxFit.contain,
                                        cacheWidth: 1200),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 28,
                              bottom: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: const Color(0xFFE5E5E5)),
                                ),
                                child: Text('${_img + 1}/${images.length}',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Thumbnails
                      SizedBox(
                        height: 52,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemCount: images.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (c, i) => GestureDetector(
                            onTap: () {
                              _pc.animateToPage(i,
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeOut);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 62,
                              decoration: BoxDecoration(
                                color: AppColors.card,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: i == _img
                                        ? AppColors.black
                                        : Colors.transparent,
                                    width: 1.6),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: AppImage(images[i], fit: BoxFit.cover, cacheWidth: 240),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                      color: AppColors.field,
                                      borderRadius: BorderRadius.circular(6)),
                                  child: Text('${p.brand} • ${p.category}',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.sub)),
                                ),
                                const Spacer(),
                                Text(
                                    p.stock > 0
                                        ? 'Stok: ${p.stock}'
                                        : 'Stok habis',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: p.stock > 0
                                            ? AppColors.success
                                            : AppColors.danger,
                                        fontWeight: FontWeight.w500)),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(p.name,
                                style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.4)),
                            const SizedBox(height: 6),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(rupiah(p.price),
                                    style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w700)),
                                if (p.onSale) ...[
                                  const SizedBox(width: 8),
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 3),
                                    child: Text(rupiah(p.oldPrice!),
                                        style: const TextStyle(
                                            color: AppColors.muted,
                                            decoration:
                                                TextDecoration.lineThrough)),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                ...List.generate(5, (i) {
                                  final full = p.rating >= i + 1;
                                  final half = !full && p.rating > i;
                                  return Icon(
                                      full
                                          ? Icons.star_rounded
                                          : (half
                                              ? Icons.star_half_rounded
                                              : Icons.star_outline_rounded),
                                      size: 16,
                                      color: AppColors.star);
                                }),
                                const SizedBox(width: 4),
                                Text(p.rating.toStringAsFixed(1),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13)),
                                Text(' (${p.reviews})',
                                    style: const TextStyle(
                                        color: AppColors.sub, fontSize: 12.5)),
                              ],
                            ),
                            const SizedBox(height: 12),
                            GestureDetector(
                              onTap: () =>
                                  setState(() => _expanded = !_expanded),
                              child: Text(p.description,
                                  maxLines: _expanded ? 50 : 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Color(0xFF555555),
                                      fontSize: 13,
                                      height: 1.5)),
                            ),
                            const SizedBox(height: 18),
                            Row(
                              children: [
                                const Text('Ukuran',
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600)),
                                const Spacer(),
                                GestureDetector(
                                  onTap: _sizeGuide,
                                  child: const Text('Panduan Ukuran',
                                      style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                          decoration:
                                              TextDecoration.underline)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: [
                                for (final s in p.sizes)
                                  GestureDetector(
                                    onTap: () => setState(() => _size = s),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 150),
                                      width: 40,
                                      height: 38,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: _size == s
                                            ? AppColors.black
                                            : AppColors.field,
                                        borderRadius: BorderRadius.circular(9),
                                      ),
                                      child: Text('$s',
                                          style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color: _size == s
                                                  ? Colors.white
                                                  : AppColors.text)),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Text.rich(TextSpan(children: [
                              const TextSpan(
                                  text: 'Warna: ',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600)),
                              TextSpan(
                                  text: colorName,
                                  style: const TextStyle(
                                      fontSize: 13, color: AppColors.sub)),
                            ])),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                for (int i = 0; i < p.colors.length; i++)
                                  GestureDetector(
                                    onTap: () => setState(() => _color = i),
                                    child: Container(
                                      margin: const EdgeInsets.only(right: 10),
                                      padding: const EdgeInsets.all(2.5),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: i == _color
                                                ? AppColors.black
                                                : Colors.transparent,
                                            width: 1.5),
                                      ),
                                      child: Container(
                                        width: 24,
                                        height: 24,
                                        decoration: BoxDecoration(
                                          color: Color(p.colors[i]),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: const Color(0x22000000)),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Bottom actions
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: Color(0xFFF0F0F0))),
                  ),
                  child: app.isSeller
                      ? BlackButton(
                          label: 'Ubah Produk & Stok (Stok: ${p.stock})',
                          icon: Icons.edit_outlined,
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      ProductFormScreen(product: p))),
                        )
                      : Row(
                    children: [
                      QtyStepper(
                        value: _qty,
                        compact: false,
                        max: p.stock > 0 ? p.stock : 1,
                        onChanged: (v) => setState(() => _qty = v),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: BlackButton(
                          label: p.stock > 0 ? 'Tambah ke Keranjang' : 'Stok Habis',
                          icon: Icons.shopping_bag_outlined,
                          onTap: p.stock <= 0
                              ? null
                              : () async {
                                  if (_size == null) {
                                    toast(context, 'Pilih ukuran terlebih dahulu');
                                    return;
                                  }
                                  final c = p.colors.isEmpty
                                      ? 0xFF8E8E93
                                      : p.colors[_color];
                                  final stockErr = await app.addToCart(
                                      p, _size!, c, colorName, _qty);
                                  if (!context.mounted) return;
                                  if (stockErr != null) {
                                    toast(context, stockErr);
                                    return;
                                  }
                                  final nav = Navigator.of(context);
                                  final messenger =
                                      ScaffoldMessenger.of(context);
                                  messenger
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(SnackBar(
                                      content: Text(
                                          '${p.name} (EU $_size) masuk keranjang'),
                                      duration: const Duration(seconds: 3),
                                      action: SnackBarAction(
                                        label: 'Lihat',
                                        textColor: Colors.white,
                                        onPressed: () {
                                          messenger.hideCurrentSnackBar();
                                          nav.popUntil((r) => r.isFirst);
                                          shellTab.value = 3;
                                        },
                                      ),
                                    ));
                                  // Snackbar ber-aksi tidak hilang sendiri di
                                  // Flutter terbaru, jadi ditutup manual.
                                  Future.delayed(const Duration(seconds: 3),
                                      () => messenger.hideCurrentSnackBar());
                                },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
