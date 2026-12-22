import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'main_shell.dart';
import 'orders_screen.dart';
import 'tracking_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: app.userName);
  late final _phone = TextEditingController(text: app.userPhone);
  late final _address = TextEditingController(text: app.userAddress);
  String _payment = 'Bayar di Tempat (COD)';
  String _courier = kCouriers.first;
  bool _busy = false;

  static const _payments = [
    ('Bayar di Tempat (COD)', Icons.payments_outlined),
    ('Transfer Bank', Icons.account_balance_outlined),
    ('Dompet Digital', Icons.account_balance_wallet_outlined),
  ];

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _place() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final order = await app.checkout(
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      address: _address.text.trim(),
      payment: _payment,
      courier: _courier,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (order == null) {
      final err = app.lastCheckoutError ?? 'Keranjang kosong';
      await showDialog(
        context: context,
        builder: (c) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Checkout gagal',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          content: Text('$err\n\nStok sudah diperbarui sesuai data penjual. Silakan cek keranjangmu.',
              style: const TextStyle(color: AppColors.sub, height: 1.4)),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('Mengerti',
                    style: TextStyle(color: AppColors.black))),
          ],
        ),
      );
      return;
    }
    Navigator.pushReplacement(context,
        MaterialPageRoute(builder: (_) => OrderSuccessScreen(order: order)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(leading: const BackChevron(), title: const Text('Pembayaran')),
      bottomNavigationBar: ListenableBuilder(
        listenable: app,
        builder: (context, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: BlackButton(
              label: 'Bayar ${rupiah(app.total)}',
              icon: Icons.lock_outline,
              busy: _busy,
              onTap: app.cart.isEmpty ? null : _place,
            ),
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: app,
        builder: (context, _) => Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              const Text('Alamat Pengiriman',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(
                    labelText: 'Nama Penerima',
                    prefixIcon: Icon(Icons.person_outline)),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Nama wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                    labelText: 'No. Telepon',
                    prefixIcon: Icon(Icons.phone_outlined)),
                validator: (v) => (v ?? '').replaceAll(RegExp(r'[^0-9]'), '').length < 8
                    ? 'Nomor telepon tidak valid'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _address,
                maxLines: 2,
                decoration: const InputDecoration(
                    labelText: 'Alamat Lengkap',
                    prefixIcon: Icon(Icons.location_on_outlined)),
                validator: (v) => (v ?? '').trim().length < 8
                    ? 'Alamat terlalu pendek'
                    : null,
              ),
              const SizedBox(height: 22),
              const Text('Pilih Kurir',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              const Text('Layanan reguler. Paket dilacak lewat kurir ini.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.sub)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final k in kCouriers)
                    ChoiceChip(
                      avatar: Icon(Icons.local_shipping_outlined,
                          size: 17,
                          color:
                              k == _courier ? Colors.white : AppColors.black),
                      label: Text(k),
                      selected: k == _courier,
                      showCheckmark: false,
                      selectedColor: AppColors.black,
                      backgroundColor: AppColors.field,
                      side: BorderSide.none,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      labelStyle: TextStyle(
                          fontWeight: FontWeight.w500,
                          color:
                              k == _courier ? Colors.white : AppColors.text),
                      onSelected: (_) => setState(() => _courier = k),
                    ),
                ],
              ),
              const SizedBox(height: 22),
              const Text('Metode Pembayaran',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              for (final p in _payments)
                GestureDetector(
                  onTap: () => setState(() => _payment = p.$1),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: _payment == p.$1
                              ? AppColors.black
                              : const Color(0xFFE6E6E6),
                          width: _payment == p.$1 ? 1.5 : 1),
                    ),
                    child: Row(
                      children: [
                        Icon(p.$2),
                        const SizedBox(width: 12),
                        Expanded(child: Text(p.$1)),
                        Icon(
                            _payment == p.$1
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color: _payment == p.$1
                                ? AppColors.black
                                : AppColors.muted),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              const Text('Ringkasan Pesanan',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              for (final c in app.cart)
                Builder(builder: (_) {
                  final p = app.productById(c.productId);
                  if (p == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                              width: 44,
                              height: 40,
                              color: AppColors.card,
                              child: AppImage(p.cover, fit: BoxFit.cover)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text('${p.name}\nEU ${c.size} • ${c.colorName} • x${c.qty}',
                              style: const TextStyle(fontSize: 12.5, height: 1.35)),
                        ),
                        Text(rupiah(p.price * c.qty),
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ),
                  );
                }),
              const Divider(height: 24),
              _row('Subtotal', rupiah(app.subtotal)),
              _row('Kurir', _courier),
              _row('Ongkos Kirim', app.shipping == 0 ? 'Gratis' : rupiah(app.shipping)),
              const SizedBox(height: 6),
              _row('Total', rupiah(app.total), bold: true),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String a, String b, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Text(a,
              style: TextStyle(
                  fontSize: bold ? 16 : 14,
                  fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                  color: bold ? AppColors.text : const Color(0xFF555555))),
          const Spacer(),
          Text(b,
              style: TextStyle(
                  fontSize: bold ? 18 : 14,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
        ]),
      );
}

class OrderSuccessScreen extends StatelessWidget {
  final ShopOrder order;
  const OrderSuccessScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight - 56),
          child: IntrinsicHeight(
          child: Column(
            children: [
              const Spacer(),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 600),
                curve: Curves.elasticOut,
                builder: (_, v, child) => Transform.scale(scale: v, child: child),
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: const BoxDecoration(
                      color: AppColors.black, shape: BoxShape.circle),
                  child: const Icon(Icons.check_rounded,
                      color: Colors.white, size: 60),
                ),
              ),
              const SizedBox(height: 28),
              const Text('Pesanan Berhasil!',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Text(
                  'Terima kasih, ${order.name}. Pesanan ${order.code} sedang diproses dan akan segera dikirim.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.sub, height: 1.5)),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(16)),
                child: Column(
                  children: [
                    _kv('Kode Pesanan', order.code),
                    _kv('Jumlah Item', '${order.itemCount}'),
                    if ((app.shipments[order.id]?.courier ?? '').isNotEmpty)
                      _kv('Kurir', app.shipments[order.id]!.courier),
                    _kv('Pembayaran', order.payment),
                    _kv('Total', rupiah(order.total)),
                  ],
                ),
              ),
              const Spacer(),
              BlackButton(
                label: 'Lihat Pesanan Saya',
                onTap: () {
                  Navigator.pushReplacement(context,
                      MaterialPageRoute(builder: (_) => const OrdersScreen()));
                },
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                  shellTab.value = 0;
                },
                child: const Text('Kembali ke Beranda',
                    style: TextStyle(color: AppColors.text)),
              ),
            ],
          ),
          ),
          ),
        ),
        ),
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Text(k, style: const TextStyle(color: AppColors.sub)),
          const SizedBox(width: 12),
          Expanded(
              child: Text(v,
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );
}
