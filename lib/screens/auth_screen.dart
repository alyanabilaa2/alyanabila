import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app_state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'guide_screen.dart';
import 'main_shell.dart';
import 'seller_shell.dart';

/// Halaman utama sesuai peran: panel penjual atau toko pembeli.
Widget homeShell() => app.isSeller ? const SellerShell() : const MainShell();

/// true bila pengguna diminta masuk saat checkout.
bool pendingCheckout = false;

/// Minta tamu masuk/daftar sebelum bayar. Mengembalikan true bila sudah boleh lanjut.
Future<bool> requireAccount(BuildContext context) async {
  if (app.loggedIn && !app.isGuest) return true;
  final go = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.lock_person_outlined, size: 40),
            const SizedBox(height: 12),
            const Text('Masuk Dulu Yuk',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text(
                'Untuk checkout dan membayar, kamu perlu punya akun. Keranjangmu tetap tersimpan.',
                style: TextStyle(color: AppColors.sub, height: 1.4)),
            const SizedBox(height: 20),
            BlackButton(
                label: 'Daftar Akun',
                onTap: () => Navigator.pop(c, 'daftar')),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.black,
                  side: const BorderSide(color: Color(0xFFDDDDDD)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => Navigator.pop(c, 'masuk'),
                child: const Text('Saya Sudah Punya Akun'),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('Nanti Saja',
                    style: TextStyle(color: AppColors.sub)),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (go == null || !context.mounted) return false;
  pendingCheckout = true;
  Navigator.of(context).push(MaterialPageRoute(
      builder: (_) =>
          go == 'daftar' ? const RegisterScreen() : const LoginScreen()));
  return false;
}

/// Masuk ke beranda dan hapus semua halaman sebelumnya.
void goHome(BuildContext context) {
  // Kembali ke keranjang bila masuk karena mau checkout.
  shellTab.value = pendingCheckout ? 3 : 0;
  pendingCheckout = false;
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => homeShell()),
    (_) => false,
  );
}

/// Kerangka halaman Masuk / Daftar: foto di atas, form di kartu putih.
class _AuthScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;
  final bool showBack;
  const _AuthScaffold(
      {required this.title,
      required this.subtitle,
      required this.children,
      this.showBack = false});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.black,
        body: SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(
                height: 230 + top,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset('assets/images/hero.jpg',
                        fit: BoxFit.cover,
                        alignment: const Alignment(0, -0.2),
                        cacheWidth: 900),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x99111111), Color(0xEE111111)],
                        ),
                      ),
                    ),
                    if (showBack)
                      Positioned(
                        top: top + 4,
                        left: 4,
                        child: const BackChevron(color: Colors.white),
                      ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: top + 46,
                      child: const Center(
                        child: AtLogo(
                            size: 58,
                            color: Colors.white,
                            align: CrossAxisAlignment.center),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                constraints: BoxConstraints(
                    minHeight: MediaQuery.of(context).size.height - 230 - top + 24),
                transform: Matrix4.translationValues(0, -24, 0),
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4)),
                    const SizedBox(height: 6),
                    Text(subtitle,
                        style:
                            const TextStyle(color: AppColors.sub, height: 1.4)),
                    const SizedBox(height: 24),
                    ...children,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

InputDecoration _field(String label, IconData icon, {Widget? suffix}) =>
    InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
      suffixIcon: suffix,
    );

final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

// ============================== MASUK ==============================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final err = await app.login(_email.text.trim(), _pass.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      toast(context, err);
      return;
    }
    toast(context, 'Selamat datang, ${app.userName}!');
    goHome(context);
  }

  void _forgot() {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Lupa Password?',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        content: const Text(
            'Hubungi admin Atlete Trend lewat WhatsApp 0812-3456-7890 untuk mengatur ulang password akunmu.',
            style: TextStyle(color: AppColors.sub, height: 1.4)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Mengerti',
                  style: TextStyle(color: AppColors.black))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      title: 'Selamat Datang',
      subtitle: 'Masuk ke akunmu untuk mulai belanja sneakers favorit.',
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: _field('Email', Icons.mail_outline),
                validator: (v) => _emailRe.hasMatch((v ?? '').trim())
                    ? null
                    : 'Masukkan email yang valid',
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _pass,
                obscureText: _hide,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: _field(
                  'Password',
                  Icons.lock_outline,
                  suffix: IconButton(
                    tooltip: _hide ? 'Tampilkan password' : 'Sembunyikan',
                    icon: Icon(_hide
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ),
                validator: (v) =>
                    (v ?? '').length < 6 ? 'Password minimal 6 karakter' : null,
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _forgot,
            child: const Text('Lupa password?',
                style: TextStyle(color: AppColors.text, fontSize: 13)),
          ),
        ),
        const SizedBox(height: 6),
        BlackButton(label: 'Masuk', busy: _busy, onTap: _submit),
        const SizedBox(height: 18),
        const Row(
          children: [
            Expanded(child: Divider()),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('atau',
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
            ),
            Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.black,
              side: const BorderSide(color: Color(0xFFDDDDDD)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () async {
              await app.loginAsGuest();
              if (context.mounted) goHome(context);
            },
            child: const Text('Lanjut sebagai Tamu',
                style: TextStyle(fontWeight: FontWeight.w500)),
          ),
        ),
        const SizedBox(height: 12),
        const DemoSellerButton(),
        const SizedBox(height: 22),
        Center(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Belum punya akun? ',
                  style: TextStyle(color: AppColors.sub)),
              GestureDetector(
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const RegisterScreen())),
                child: const Text('Daftar Sekarang',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const GuideScreen())),
            icon: const Icon(Icons.help_outline_rounded,
                size: 18, color: AppColors.text),
            label: const Text('Panduan Penggunaan',
                style: TextStyle(color: AppColors.text, fontSize: 13)),
          ),
        ),
        Center(
          child: TextButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SellerLoginScreen())),
            icon: const Icon(Icons.storefront_outlined,
                size: 18, color: AppColors.sub),
            label: const Text('Masuk sebagai Penjual',
                style: TextStyle(color: AppColors.sub, fontSize: 13)),
          ),
        ),
      ],
    );
  }
}

// ============================== MASUK PENJUAL ==============================
/// Masuk ke panel penjual (admin). Butuh akun + kode toko rahasia.
class SellerLoginScreen extends StatefulWidget {
  const SellerLoginScreen({super.key});
  @override
  State<SellerLoginScreen> createState() => _SellerLoginScreenState();
}

class _SellerLoginScreenState extends State<SellerLoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _code = TextEditingController();
  bool _hide = true;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final err =
        await app.loginAsSeller(_email.text.trim(), _pass.text, _code.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      toast(context, err);
      return;
    }
    toast(context, 'Masuk sebagai penjual. Selamat bekerja!');
    goHome(context);
  }

  @override
  Widget build(BuildContext context) {
    return _AuthScaffold(
      showBack: true,
      title: 'Panel Penjual',
      subtitle:
          'Khusus admin toko. Masuk dengan akunmu dan kode toko untuk mengelola produk, pesanan, dan chat pembeli.',
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: _field('Email', Icons.mail_outline),
                validator: (v) => _emailRe.hasMatch((v ?? '').trim())
                    ? null
                    : 'Masukkan email yang valid',
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _pass,
                obscureText: _hide,
                textInputAction: TextInputAction.next,
                decoration: _field(
                  'Password',
                  Icons.lock_outline,
                  suffix: IconButton(
                    icon: Icon(_hide
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ),
                validator: (v) =>
                    (v ?? '').length < 6 ? 'Password minimal 6 karakter' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _code,
                obscureText: true,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: _field('Kode Toko', Icons.key_outlined),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Kode toko wajib diisi' : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Text(
            'Belum punya akun? Daftar dulu sebagai pembeli, lalu masuk di sini dengan kode toko untuk mengaktifkan akses penjual.',
            style: TextStyle(color: AppColors.sub, fontSize: 12, height: 1.4)),
        const SizedBox(height: 20),
        BlackButton(
            label: 'Masuk ke Panel Penjual', busy: _busy, onTap: _submit),
      ],
    );
  }
}

// ============================== DAFTAR ==============================
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  bool _hide = true;
  bool _agree = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _pass, _pass2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!_agree) {
      toast(context, 'Centang persetujuan syarat & ketentuan dulu');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final err = await app.register(
      name: _name.text.trim(),
      email: _email.text.trim(),
      phone: _phone.text.trim(),
      password: _pass.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      toast(context, err);
      return;
    }
    toast(context, 'Akun berhasil dibuat. Selamat datang!');
    goHome(context);
  }

  @override
  Widget build(BuildContext context) {
    final eye = IconButton(
      tooltip: _hide ? 'Tampilkan password' : 'Sembunyikan',
      icon: Icon(
          _hide ? Icons.visibility_off_outlined : Icons.visibility_outlined),
      onPressed: () => setState(() => _hide = !_hide),
    );
    return _AuthScaffold(
      showBack: true,
      title: 'Daftar Akun',
      subtitle: 'Buat akun baru untuk menyimpan pesanan dan profilmu.',
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: _field('Nama Lengkap', Icons.person_outline),
                validator: (v) => (v ?? '').trim().length < 3
                    ? 'Nama minimal 3 karakter'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: _field('Email', Icons.mail_outline),
                validator: (v) => _emailRe.hasMatch((v ?? '').trim())
                    ? null
                    : 'Masukkan email yang valid',
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: _field('No. Telepon', Icons.phone_outlined),
                validator: (v) =>
                    (v ?? '').replaceAll(RegExp(r'[^0-9]'), '').length < 9
                        ? 'Nomor telepon tidak valid'
                        : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _pass,
                obscureText: _hide,
                textInputAction: TextInputAction.next,
                decoration: _field('Password', Icons.lock_outline, suffix: eye),
                validator: (v) =>
                    (v ?? '').length < 6 ? 'Password minimal 6 karakter' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _pass2,
                obscureText: _hide,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration:
                    _field('Ulangi Password', Icons.lock_reset_outlined),
                validator: (v) =>
                    v != _pass.text ? 'Password tidak sama' : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Material(
          type: MaterialType.transparency,
          child: CheckboxListTile(
          value: _agree,
          onChanged: (v) => setState(() => _agree = v ?? false),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          activeColor: AppColors.black,
          title: const Text('Saya setuju dengan syarat & ketentuan Atlete Trend',
              style: TextStyle(fontSize: 13)),
        ),
        ),
        const SizedBox(height: 8),
        BlackButton(label: 'Daftar', busy: _busy, onTap: _submit),
        const SizedBox(height: 22),
        Center(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Sudah punya akun? ',
                  style: TextStyle(color: AppColors.sub)),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Text('Masuk',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
