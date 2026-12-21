import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'auth_screen.dart';
import 'checkout_screen.dart';
import 'main_shell.dart';
import 'product_detail_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  Future<void> _editSize(BuildContext context, CartItem c, Product p) async {
    final s = await showModalBottomSheet<int>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Ubah ukuran • ${p.name}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in p.sizes)
                    ChoiceChip(
                      label: Text('$s'),
                      selected: s == c.size,
                      showCheckmark: false,
                      selectedColor: AppColors.black,
                      backgroundColor: AppColors.field,
                      side: BorderSide.none,
                      labelStyle: TextStyle(
                          color: s == c.size ? Colors.white : AppColors.text),
                      onSelected: (_) => Navigator.pop(ctx, s),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (s != null && s != c.size) {
      await app.updateCartItem(c.copyWith(size: s));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final items = app.cart;
        return Scaffold(
          appBar: AppBar(
            leading: BackChevron(onTap: () => MainShell.of(context)?.goTab(0)),
            title: Text('Keranjang (${app.cartCount})'),
            actions: [
              if (items.isNotEmpty)
                TextButton(
                  onPressed: () async {
                    final ok = await confirmDialog(context,
                        title: 'Kosongkan keranjang?',
                        message: 'Semua item di keranjang akan dihapus.',
                        ok: 'Hapus Semua');
                    if (ok) await app.clearCart();
                  },
                  child: const Text('Hapus Semua',
                      style: TextStyle(
                          color: AppColors.text,
                          fontSize: 13,
                          decoration: TextDecoration.underline)),
                ),
            ],
          ),
          body: items.isEmpty
              ? EmptyState(
                  icon: Icons.shopping_cart_outlined,
                  title: 'Keranjang masih kosong',
                  subtitle: 'Yuk temukan sneakers favoritmu dan tambahkan ke keranjang.',
                  action: 'Mulai Belanja',
                  onAction: () => MainShell.of(context)?.goTab(1),
                )
              : Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        children: [
                          for (final c in items)
                            Builder(builder: (context) {
                              final p = app.productById(c.productId);
                              if (p == null) return const SizedBox.shrink();
                              return Dismissible(
                                key: ValueKey('cart-${c.id}'),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 24),
                                  decoration: BoxDecoration(
                                      color: AppColors.danger,
                                      borderRadius: BorderRadius.circular(16)),
                                  child: const Icon(Icons.delete_outline,
                                      color: Colors.white),
                                ),
                                onDismissed: (_) {
                                  app.removeCartItem(c);
                                  toast(context, '${p.name} dihapus dari keranjang');
                                },
                                child: _CartTile(
                                  item: c,
                                  product: p,
                                  onSize: () => _editSize(context, c, p),
                                ),
                              );
                            }),
                          const SizedBox(height: 10),
                          const Text('Ringkasan Pesanan',
                              style: TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 14),
                          _sumRow('Subtotal', rupiah(app.subtotal)),
                          const SizedBox(height: 10),
                          _sumRow('Ongkos Kirim',
                              app.shipping == 0 ? 'Gratis' : rupiah(app.shipping)),
                          if (app.shipping > 0)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                  'Gratis ongkir untuk belanja ≥ Rp1.000.000 (kurang ${rupiah(1000000 - app.subtotal)})',
                                  style: const TextStyle(
                                      fontSize: 11.5, color: AppColors.sub)),
                            ),
                          const SizedBox(height: 12),
                          const Divider(),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Text('Total',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600)),
                              const Spacer(),
                              Text(rupiah(app.total),
                                  style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                      child: BlackButton(
                        label: 'Lanjut ke Pembayaran',
                        trailing: Icons.arrow_forward,
                        onTap: () async {
                          if (!await requireAccount(context)) return;
                          if (!context.mounted) return;
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const CheckoutScreen()));
                        },
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _sumRow(String a, String b) => Row(
        children: [
          Text(a, style: const TextStyle(color: Color(0xFF555555))),
          const Spacer(),
          Text(b, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      );
}

class _CartTile extends StatelessWidget {
  final CartItem item;
  final Product product;
  final VoidCallback onSize;
  const _CartTile(
      {required this.item, required this.product, required this.onSize});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: const [
          BoxShadow(color: Color(0x08000000), blurRadius: 8, offset: Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        ProductDetailScreen(productId: product.id!))),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 82,
                height: 76,
                color: AppColors.card,
                child: AppImage(product.cover, fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(product.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w500, fontSize: 13.5)),
                    ),
                    GestureDetector(
                      onTap: () => app.removeCartItem(item),
                      child: const Padding(
                        padding: EdgeInsets.only(left: 6),
                        child: Icon(Icons.delete_outline,
                            size: 20, color: Color(0xFF666666)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                GestureDetector(
                  onTap: onSize,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${item.colorName} • ${item.size}',
                          style: const TextStyle(
                              color: AppColors.sub, fontSize: 12)),
                      const Icon(Icons.keyboard_arrow_down,
                          size: 16, color: AppColors.sub),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(rupiah(product.price * item.qty),
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 15)),
                      ),
                    ),
                    const SizedBox(width: 6),
                    QtyStepper(
                      value: item.qty,
                      max: product.stock > 0 ? product.stock : 99,
                      onChanged: (v) =>
                          app.updateCartItem(item.copyWith(qty: v)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
