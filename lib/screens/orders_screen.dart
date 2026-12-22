import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'chat_screen.dart';
import 'tracking_screen.dart';

const kOrderStatuses = ['Diproses', 'Dikirim', 'Selesai', 'Dibatalkan'];

Color statusColor(String s) => switch (s) {
      'Dikirim' => const Color(0xFF1565C0),
      'Selesai' => AppColors.success,
      'Dibatalkan' => AppColors.danger,
      _ => const Color(0xFFEF6C00),
    };

class OrdersScreen extends StatefulWidget {
  final bool embedded;
  const OrdersScreen({super.key, this.embedded = false});
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  String? _filter;

  void _track(ShopOrder o) => Navigator.push(context,
      MaterialPageRoute(builder: (_) => TrackingScreen(order: o)));

  void _detail(ShopOrder o) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (c, sc) => ListView(
          controller: sc,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(o.code,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                _StatusChip(o.status),
              ],
            ),
            const SizedBox(height: 4),
            Text(fmtDate(o.createdAt),
                style: const TextStyle(color: AppColors.sub)),
            const SizedBox(height: 16),
            for (final l in o.lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 56,
                        height: 50,
                        color: AppColors.card,
                        child: l.image.isEmpty
                            ? const Icon(Icons.image_outlined)
                            : AppImage(l.image, fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                          '${l.name}\nEU ${l.size} • ${l.colorName} • x${l.qty}',
                          style: const TextStyle(height: 1.4, fontSize: 13)),
                    ),
                    Text(rupiah(l.price * l.qty),
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            const Divider(height: 24),
            _kv('Penerima', o.name),
            _kv('Telepon', o.phone),
            _kv('Alamat', o.address),
            if ((app.shipments[o.id]?.courier ?? '').isNotEmpty)
              _kv('Kurir', app.shipments[o.id]!.courier),
            _kv('Pembayaran', o.payment),
            _kv('Subtotal', rupiah(o.subtotal)),
            _kv('Ongkir', o.shipping == 0 ? 'Gratis' : rupiah(o.shipping)),
            _kv('Total', rupiah(o.total)),
            if (o.status == 'Dikirim' || o.status == 'Selesai') ...[
              const SizedBox(height: 18),
              BlackButton(
                label: 'Lacak Paket',
                icon: Icons.local_shipping_outlined,
                onTap: () {
                  Navigator.pop(c);
                  _track(o);
                },
              ),
            ],
            if (!app.isSeller) ...[
              const SizedBox(height: 18),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.black,
                  minimumSize: const Size.fromHeight(50),
                  side: const BorderSide(color: Color(0xFFDDDDDD)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  Navigator.pop(c);
                  openChat(context,
                      draft: 'Halo kak, saya mau tanya pesanan ${o.code}. ');
                },
                icon: const Icon(Icons.chat_bubble_outline_rounded),
                label: const Text('Tanya Penjual'),
              ),
            ],
            if (!app.isSeller && o.status == 'Diproses') ...[
              const SizedBox(height: 18),
              BlackButton(
                label: 'Batalkan Pesanan',
                icon: Icons.cancel_outlined,
                onTap: () async {
                  final ok = await confirmDialog(c,
                      title: 'Batalkan pesanan?',
                      message: 'Pesanan ${o.code} akan dibatalkan.',
                      ok: 'Batalkan');
                  if (!ok) return;
                  if (c.mounted) Navigator.pop(c);
                  await app.setOrderStatus(o, 'Dibatalkan');
                  if (mounted) toast(context, 'Pesanan dibatalkan');
                },
              ),
            ],
            if (app.isSeller) ...[
            const SizedBox(height: 18),
            const Text('Ubah Status',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in kOrderStatuses)
                  ChoiceChip(
                    label: Text(s),
                    selected: o.status == s,
                    showCheckmark: false,
                    selectedColor: statusColor(s),
                    backgroundColor: AppColors.field,
                    side: BorderSide.none,
                    labelStyle: TextStyle(
                        color: o.status == s ? Colors.white : AppColors.text),
                    onSelected: (_) async {
                      Navigator.pop(c);
                      if (s == 'Dikirim') {
                        // Isi (atau perbaiki) kurir dan nomor resi.
                        if (await showShipForm(context, o) && mounted) {
                          toast(context, 'Paket dikirim, pembeli bisa melacak');
                          _track(o);
                        }
                        return;
                      }
                      if (s == o.status) return;
                      await app.setOrderStatus(o, s);
                      if (mounted) toast(context, 'Status diubah ke $s');
                    },
                  ),
              ],
            ),
            ],
            const SizedBox(height: 20),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                minimumSize: const Size.fromHeight(50),
                side: const BorderSide(color: AppColors.danger),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () async {
                final ok = await confirmDialog(c,
                    title: 'Hapus pesanan?',
                    message: 'Riwayat pesanan ${o.code} akan dihapus.');
                if (!ok) return;
                if (c.mounted) Navigator.pop(c);
                await app.deleteOrder(o);
                if (mounted) toast(context, 'Pesanan dihapus');
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Hapus Riwayat Pesanan'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
                width: 96,
                child: Text(k, style: const TextStyle(color: AppColors.sub))),
            Expanded(
                child: Text(v,
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontWeight: FontWeight.w500))),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: widget.embedded ? null : const BackChevron(),
          title: Text(app.isSeller ? 'Pesanan Masuk' : 'Pesanan Saya')),
      body: ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final list = app.orders
              .where((o) => _filter == null || o.status == _filter)
              .toList();
          return Column(
            children: [
              SizedBox(
                height: 44,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final s in [null, ...kOrderStatuses])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(s ?? 'Semua'),
                          selected: _filter == s,
                          showCheckmark: false,
                          selectedColor: AppColors.black,
                          backgroundColor: AppColors.field,
                          side: BorderSide.none,
                          labelStyle: TextStyle(
                              color: _filter == s
                                  ? Colors.white
                                  : AppColors.text),
                          onSelected: (_) => setState(() => _filter = s),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'Belum ada pesanan',
                        subtitle:
                            'Pesanan yang kamu checkout akan muncul di sini.')
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: list.length,
                        itemBuilder: (c, i) {
                          final o = list[i];
                          return GestureDetector(
                            onTap: () => _detail(o),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border:
                                    Border.all(color: AppColors.cardBorder),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(o.code,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w600)),
                                      ),
                                      _StatusChip(o.status),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                      app.isSeller
                                          ? '${fmtDate(o.createdAt)} • ${o.name}'
                                          : fmtDate(o.createdAt),
                                      style: const TextStyle(
                                          color: AppColors.sub, fontSize: 12)),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      for (final l in o.lines.take(3))
                                        Container(
                                          margin:
                                              const EdgeInsets.only(right: 6),
                                          width: 46,
                                          height: 40,
                                          decoration: BoxDecoration(
                                              color: AppColors.card,
                                              borderRadius:
                                                  BorderRadius.circular(8)),
                                          clipBehavior: Clip.antiAlias,
                                          child: l.image.isEmpty
                                              ? const Icon(Icons.image_outlined,
                                                  size: 18)
                                              : AppImage(l.image,
                                                  fit: BoxFit.cover),
                                        ),
                                      const Spacer(),
                                      Flexible(
                                        flex: 0,
                                        child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text('${o.itemCount} item',
                                              style: const TextStyle(
                                                  color: AppColors.sub,
                                                  fontSize: 12)),
                                          Text(rupiah(o.total),
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 15)),
                                        ],
                                      ),
                                      ),
                                    ],
                                  ),
                                  if (o.status == 'Dikirim') ...[
                                    const SizedBox(height: 12),
                                    GestureDetector(
                                      onTap: () => _track(o),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 10),
                                        decoration: BoxDecoration(
                                            color: AppColors.field,
                                            borderRadius:
                                                BorderRadius.circular(12)),
                                        child: Row(
                                          children: [
                                            const Icon(
                                                Icons.local_shipping_outlined,
                                                size: 18),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                  app.shipments[o.id]?.events
                                                          .lastOrNull?.title ??
                                                      'Paket sedang dikirim',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      fontSize: 12.5)),
                                            ),
                                            const SizedBox(width: 8),
                                            const Text('Lacak',
                                                style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight:
                                                        FontWeight.w700)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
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

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip(this.status);
  @override
  Widget build(BuildContext context) {
    final c = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: c.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20)),
      child: Text(status,
          style:
              TextStyle(color: c, fontSize: 11.5, fontWeight: FontWeight.w600)),
    );
  }
}
