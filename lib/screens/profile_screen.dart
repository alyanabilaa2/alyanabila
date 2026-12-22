import 'package:flutter/material.dart';

import '../config.dart';
import '../data/app_state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'about_screen.dart';
import 'auth_screen.dart';
import 'chat_screen.dart';
import 'contact_screen.dart';
import 'guide_screen.dart';
import 'main_shell.dart';
import 'manage_products_screen.dart';
import 'notifications_screen.dart';
import 'onboarding_screen.dart';
import 'orders_screen.dart';
import 'seller_shell.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _edit(BuildContext context) async {
    final name = TextEditingController(text: app.userName);
    final email = TextEditingController(text: app.userEmail);
    final phone = TextEditingController(text: app.userPhone);
    final address = TextEditingController(text: app.userAddress);
    final form = GlobalKey<FormState>();
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => Padding(
        padding: EdgeInsets.only(
            left: 20,
            right: 20,
            bottom: MediaQuery.of(c).viewInsets.bottom + 20),
        child: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Ubah Profil',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 14),
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Nama'),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: email,
                  readOnly: app.loggedIn && !app.isGuest,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                      labelText: 'Email',
                      helperText: app.loggedIn && !app.isGuest
                          ? 'Email akun tidak dapat diubah'
                          : null),
                  validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                          .hasMatch((v ?? '').trim())
                      ? null
                      : 'Email tidak valid',
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Telepon'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: address,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Alamat'),
                ),
                const SizedBox(height: 18),
                BlackButton(
                  label: 'Simpan',
                  onTap: () async {
                    if (!form.currentState!.validate()) return;
                    final err = await app.saveProfile(
                      name: name.text.trim(),
                      email: email.text.trim(),
                      phone: phone.text.trim(),
                      address: address.text.trim(),
                    );
                    if (!c.mounted) return;
                    if (err != null) {
                      toast(c, err);
                      return;
                    }
                    Navigator.pop(c);
                    toast(context, 'Profil berhasil disimpan');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        Widget stat(String v, String l, VoidCallback onTap) => Expanded(
              child: GestureDetector(
                onTap: onTap,
                child: Column(
                  children: [
                    Text(v,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(l,
                        style: const TextStyle(
                            color: AppColors.sub, fontSize: 12)),
                  ],
                ),
              ),
            );
        Widget tile(IconData i, String t, VoidCallback f,
                {String? trailing, Color? color}) =>
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    color: AppColors.field,
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(i, size: 20, color: color ?? AppColors.black),
              ),
              title: Text(t,
                  style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: color)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (trailing != null)
                    Text(trailing,
                        style: const TextStyle(
                            color: AppColors.sub, fontSize: 12.5)),
                  const Icon(Icons.chevron_right, color: AppColors.muted),
                ],
              ),
              onTap: f,
            );
        void push(Widget w) =>
            Navigator.push(context, MaterialPageRoute(builder: (_) => w));

        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            leading: app.isSeller
                ? null
                : BackChevron(onTap: () => MainShell.of(context)?.goTab(0)),
            title: const Text('Profil'),
            actions: [
              IconButton(
                  onPressed: () => _edit(context),
                  icon: const Icon(Icons.edit_outlined)),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 30),
            children: [
              Row(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                          colors: [Color(0xFF3A3A3A), Color(0xFF111111)]),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                        app.userName.isEmpty
                            ? 'A'
                            : app.userName[0].toUpperCase(),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(app.isGuest ? 'Tamu' : app.userName,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 3),
                        Text(app.isGuest ? 'Belum masuk akun' : app.userEmail,
                            style: const TextStyle(color: AppColors.sub)),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                              color: app.isSeller
                                  ? AppColors.black
                                  : AppColors.field,
                              borderRadius: BorderRadius.circular(8)),
                          child: Text(
                              app.isSeller
                                  ? 'Penjual (Admin)'
                                  : (app.isGuest ? 'Tamu' : 'Pembeli'),
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: app.isSeller
                                      ? Colors.white
                                      : AppColors.text)),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                              color: app.online
                                  ? const Color(0xFFE8F5E9)
                                  : const Color(0xFFFFF3E0),
                              borderRadius: BorderRadius.circular(8)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                  app.online
                                      ? Icons.cloud_done_outlined
                                      : Icons.cloud_off_outlined,
                                  size: 13,
                                  color: app.online
                                      ? AppColors.success
                                      : const Color(0xFFEF6C00)),
                              const SizedBox(width: 4),
                              Text(
                                  app.online
                                      ? 'Supabase terhubung'
                                      : 'Mode lokal (SQLite)',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: app.online
                                          ? AppColors.success
                                          : const Color(0xFFEF6C00))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    stat('${app.orders.length}', 'Pesanan',
                        () => push(const OrdersScreen())),
                    app.isSeller
                        ? stat('${app.threads.length}', 'Chat',
                            () => sellerTab.value = 3)
                        : stat('${app.favorites.length}', 'Favorit',
                            () => shellTab.value = 2),
                    app.isSeller
                        ? stat('${app.products.length}', 'Produk',
                            () => push(const ManageProductsScreen()))
                        : stat('${app.cartCount}', 'Keranjang',
                            () => shellTab.value = 3),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 4, top: 6),
                child: Text(app.isSeller ? 'Aktivitas' : 'Belanja',
                    style: const TextStyle(
                        color: AppColors.sub, fontSize: 12.5)),
              ),
              if (!app.isSeller)
                tile(Icons.receipt_long_outlined, 'Pesanan Saya',
                    () => push(const OrdersScreen()),
                    trailing: '${app.orders.length}'),
              tile(Icons.chat_bubble_outline_rounded,
                  app.isSeller ? 'Pesan Pembeli' : 'Chat dengan Penjual',
                  () => openChat(context),
                  trailing: app.unreadChat > 0 ? '${app.unreadChat} baru' : null),
              tile(Icons.notifications_none, 'Notifikasi',
                  () => push(const NotificationsScreen()),
                  trailing: app.unreadCount > 0 ? '${app.unreadCount} baru' : null),
              if (app.isSeller) ...[
              const Padding(
                padding: EdgeInsets.only(left: 4, bottom: 4, top: 14),
                child: Text('Menu Penjual (Admin Toko)',
                    style: TextStyle(color: AppColors.sub, fontSize: 12.5)),
              ),
              tile(Icons.inventory_2_outlined, 'Kelola Produk',
                  () => push(const ManageProductsScreen()),
                  trailing: '${app.products.length}'),
              tile(Icons.move_to_inbox_outlined, 'Pesanan Masuk',
                  () => push(const OrdersScreen()),
                  trailing: '${app.orders.length}'),
              ],
              tile(Icons.sync, 'Sinkronkan dengan Supabase', () async {
                if (!AppConfig.cloudConfigured || !app.online) {
                  toast(context, 'Supabase tidak terhubung, memakai data lokal');
                  return;
                }
                final err = await app.syncFromCloud();
                if (context.mounted) {
                  toast(context,
                      err == null ? 'Data berhasil disinkronkan' : 'Gagal: $err');
                }
              }, trailing: app.syncing ? '...' : null),
              const Padding(
                padding: EdgeInsets.only(left: 4, bottom: 4, top: 14),
                child: Text('Tentang',
                    style: TextStyle(color: AppColors.sub, fontSize: 12.5)),
              ),
              tile(Icons.help_outline_rounded, 'Panduan Penggunaan',
                  () => push(const GuideScreen())),
              tile(Icons.storefront_outlined, 'Tentang Atlete Trend',
                  () => push(const AboutScreen())),
              tile(Icons.support_agent_outlined, 'Hubungi Kami',
                  () => push(const ContactScreen())),
              tile(Icons.slideshow_outlined, 'Lihat Onboarding', () {
                Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const OnboardingScreen()));
              }),
              if (app.isGuest)
                tile(Icons.login, 'Masuk / Daftar Akun', () {
                  Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (_) => false);
                }),
              if (!app.isGuest)
                tile(Icons.logout, 'Keluar dari Akun', () async {
                  final ok = await confirmDialog(context,
                      title: 'Keluar dari akun?',
                      message: 'Kamu perlu masuk lagi untuk melanjutkan.',
                      ok: 'Keluar');
                  if (!ok || !context.mounted) return;
                  await app.logout();
                  shellTab.value = 0;
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (_) => false);
                }, color: AppColors.danger),
              tile(Icons.restart_alt, 'Atur Ulang Data Lokal', () async {
                final ok = await confirmDialog(context,
                    title: 'Atur ulang data lokal?',
                    message:
                        'Keranjang, favorit, dan notifikasi akan dikembalikan ke data awal.',
                    ok: 'Atur Ulang');
                if (!ok) return;
                await app.resetLocal();
                if (context.mounted) toast(context, 'Data lokal diatur ulang');
              }, color: AppColors.danger),
              const SizedBox(height: 20),
              Center(
                child: Text('Atlete Trend v1.0.${const String.fromEnvironment('BUILD', defaultValue: '0')} • Flutter + Supabase + SQLite',
                    style: TextStyle(color: AppColors.muted, fontSize: 11.5)),
              ),
            ],
          ),
        );
      },
    );
  }
}
