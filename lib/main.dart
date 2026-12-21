import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/app_state.dart';
import 'screens/about_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/contact_screen.dart';
import 'screens/main_shell.dart';
import 'screens/manage_products_screen.dart';
import 'screens/orders_screen.dart';
import 'screens/product_detail_screen.dart';
import 'screens/product_form_screen.dart';
import 'screens/onboarding_screen.dart';
import 'theme.dart';
import 'widgets.dart';

void main() {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  // Web: aktifkan pohon aksesibilitas (pembaca layar & pengujian otomatis).
  if (kIsWeb) binding.ensureSemantics();
  // Tampilkan pesan yang jelas (bukan layar abu-abu) bila ada error tampilan.
  ErrorWidget.builder = (details) => Material(
        color: Colors.white,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Terjadi kesalahan:\n${details.exceptionAsString()}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black87, fontSize: 13)),
          ),
        ),
      );
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.white,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  runApp(const AtleteApp());
}

class AtleteApp extends StatelessWidget {
  const AtleteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Atlete Trend',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (context, child) {
        // Pada layar lebar (web/desktop) tampilkan seperti bingkai ponsel.
        final w = MediaQuery.of(context).size.width;
        if (w <= 560) return child!;
        return ColoredBox(
          color: const Color(0xFFE9E7E4),
          child: Center(
            child: Container(
              width: 430,
              margin: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(36),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 40,
                      offset: Offset(0, 12))
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(size: Size(430, MediaQuery.of(context).size.height - 32)),
                child: child!,
              ),
            ),
          ),
        );
      },
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String? error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      await Future.wait([
        app.init(),
        Future.delayed(const Duration(milliseconds: 1200)),
      ]);
      if (!mounted) return;
      // Deep link versi web, cth: /app/?tab=1  /app/?p=3  /app/?screen=about
      final q = kIsWeb ? Uri.base.queryParameters : const <String, String>{};
      if (q.containsKey('tab') || q.containsKey('p') || q.containsKey('screen')) {
        final nav = Navigator.of(context);
        nav.pushReplacement(MaterialPageRoute(
            builder: (_) =>
                MainShell(initialTab: int.tryParse(q['tab'] ?? '') ?? 0)));
        final pid = int.tryParse(q['p'] ?? '');
        Widget? extra;
        if (pid != null) extra = ProductDetailScreen(productId: pid);
        switch (q['screen']) {
          case 'about':
            extra = const AboutScreen();
            break;
          case 'contact':
            extra = const ContactScreen();
            break;
          case 'orders':
            extra = const OrdersScreen();
            break;
          case 'manage':
            extra = const ManageProductsScreen();
            break;
          case 'add':
            extra = const ProductFormScreen();
            break;
        }
        if (extra != null) {
          final w = extra;
          nav.push(MaterialPageRoute(builder: (_) => w));
        }
        return;
      }
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) =>
            !app.onboarded
            ? const OnboardingScreen()
            : (app.loggedIn ? const MainShell() : const LoginScreen()),
        transitionsBuilder: (_, a, __, c) =>
            FadeTransition(opacity: a, child: c),
      ));
    } catch (e) {
      setState(() => error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AtLogo(
                size: 74,
                color: Colors.white,
                align: CrossAxisAlignment.center),
            const SizedBox(height: 40),
            if (error == null)
              const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white54))
            else
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Gagal memuat: $error',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70)),
              ),
          ],
        ),
      ),
    );
  }
}
