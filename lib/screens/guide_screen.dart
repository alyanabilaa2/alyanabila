import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'auth_screen.dart';

/// Panduan singkat: apa isi aplikasi dan di mana fitur CRUD berada.
class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          leading: const BackChevron(),
          title: const Text('Panduan Penggunaan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          const Text(
              'Atlete Trend adalah aplikasi toko sneakers. Penjual mengelola produk (CRUD), lalu pembeli melihat dan membeli produk yang sama.',
              style: TextStyle(color: Color(0xFF555555), height: 1.5)),
          const _Title('Fitur CRUD Produk', 'Ada di akun penjual, tab Produk'),
          const _Step(Icons.add, 'Create: tambah produk',
              'Pencet Produk Baru, isi foto, nama, harga, dan stok, lalu Simpan Produk.'),
          const _Step(Icons.visibility_outlined, 'Read: lihat produk',
              'Semua produk tampil di daftar. Bisa dicari dan disaring per kategori.'),
          const _Step(Icons.edit_outlined, 'Update: ubah produk',
              'Pencet ikon pensil, ganti datanya, lalu Simpan Perubahan.'),
          const _Step(Icons.delete_outline, 'Delete: hapus produk',
              'Pencet ikon tempat sampah, lalu pilih Hapus.'),
          if (!app.isSeller) ...[
            const SizedBox(height: 14),
            const DemoSellerButton(primary: true),
          ],
          const _Title('Sisi Pembeli', 'Daftar akun dulu untuk checkout'),
          const _Step(Icons.shopping_cart_outlined, 'Belanja',
              'Pilih sepatu dan ukuran, masukkan ke keranjang, lalu checkout. Stok penjual langsung berkurang.'),
          const _Step(Icons.receipt_long_outlined, 'Pesanan',
              'Pesanan masuk ke penjual. Penjual mengubah statusnya, pembeli bisa membatalkan.'),
          const _Step(Icons.local_shipping_outlined, 'Lacak paket',
              'Pembeli memilih kurir saat checkout. Penjual mengisi resi dan update perjalanan, lalu pembeli melihatnya di Lacak Paket.'),
          const _Step(Icons.chat_bubble_outline_rounded, 'Chat',
              'Pembeli dan penjual bisa saling kirim pesan langsung.'),
          const _Title('Penyimpanan Data', 'Teknologi yang dipakai'),
          const _Step(Icons.cloud_outlined, 'Supabase',
              'Menyimpan produk, pesanan, akun, dan chat secara online.'),
          const _Step(Icons.storage_outlined, 'SQLite (sqflite)',
              'Menyimpan salinan produk dan keranjang di HP Android.'),
        ],
      ),
    );
  }
}

/// Masuk ke panel penjual memakai akun demo, tanpa daftar dan tanpa password.
class DemoSellerButton extends StatefulWidget {
  final bool primary;
  const DemoSellerButton({super.key, this.primary = false});
  @override
  State<DemoSellerButton> createState() => _DemoSellerButtonState();
}

class _DemoSellerButtonState extends State<DemoSellerButton> {
  bool _busy = false;

  Future<void> _go() async {
    if (_busy) return;
    setState(() => _busy = true);
    final err = await app.loginDemoSeller();
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      toast(context, err);
      return;
    }
    goHome(context);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.primary) {
      return BlackButton(
          label: 'Coba Demo Penjual',
          icon: Icons.storefront_outlined,
          busy: _busy,
          onTap: _go);
    }
    return Material(
      color: const Color(0xFFF6F3EE),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _go,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.storefront_outlined, size: 24),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Coba Demo Penjual',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    SizedBox(height: 2),
                    Text('Langsung ke CRUD produk, tanpa daftar',
                        style: TextStyle(fontSize: 12, color: AppColors.sub)),
                  ],
                ),
              ),
              if (_busy)
                const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.black))
              else
                const Icon(Icons.arrow_forward, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  final String title;
  final String sub;
  const _Title(this.title, this.sub);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 26, bottom: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(sub,
                style: const TextStyle(fontSize: 12.5, color: AppColors.sub)),
          ],
        ),
      );
}

class _Step extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  const _Step(this.icon, this.title, this.body);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                  color: AppColors.field,
                  borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(body,
                      style: const TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: Color(0xFF666666))),
                ],
              ),
            ),
          ],
        ),
      );
}
