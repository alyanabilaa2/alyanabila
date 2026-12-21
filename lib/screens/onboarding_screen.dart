import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app_state.dart';
import '../widgets.dart';
import 'auth_screen.dart';
import 'main_shell.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int _page = 0;

  static const _pages = [
    _OBPage(
      image: 'hero',
      title: 'Lebih dari\nSekadar Sneakers.\nGaya Hidup.',
      body: 'Merek original. Tren terbaru.\nPasangan favoritmu berikutnya.',
      align: Alignment(0, -0.35),
    ),
    _OBPage(
      image: 'about',
      title: 'Dijamin\n100% Original.\nSelalu.',
      body: 'Setiap pasang dicek satu per satu.\nTanpa barang palsu.',
      align: Alignment(0, -0.2),
    ),
    _OBPage(
      image: 'banner',
      title: 'Kirim Cepat.\nRetur Mudah.',
      body: 'Pengiriman ke seluruh Indonesia\ndan bisa bayar di tempat.',
      align: Alignment(0.4, -0.2),
    ),
  ];

  Future<void> _finish() async {
    await app.setOnboarded(true);
    if (!mounted) return;
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) =>
            app.loggedIn ? const MainShell() : const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).padding;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            PageView.builder(
              controller: _pc,
              itemCount: _pages.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (c, i) => _pages[i],
            ),
            // Logo
            Positioned(
              top: pad.top + 44,
              left: 0,
              right: 0,
              child: const IgnorePointer(
                child: Center(
                  child: AtLogo(
                      size: 64,
                      color: Colors.black,
                      align: CrossAxisAlignment.center),
                ),
              ),
            ),
            // Skip
            Positioned(
              top: pad.top + 10,
              right: 16,
              child: GestureDetector(
                onTap: _finish,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    border: Border.all(color: Colors.white70),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('LEWATI',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.8)),
                ),
              ),
            ),
            // Bottom
            Positioned(
              left: 24,
              right: 24,
              bottom: pad.bottom + 24,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Column(
                      key: ValueKey(_page),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_pages[_page].title,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                height: 1.12,
                                fontWeight: FontWeight.w500,
                                letterSpacing: -0.6)),
                        const SizedBox(height: 16),
                        Text(_pages[_page].body,
                            style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                                height: 1.5)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_page < _pages.length - 1) {
                          _pc.nextPage(
                              duration: const Duration(milliseconds: 350),
                              curve: Curves.easeOut);
                        } else {
                          _finish();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                              _page == _pages.length - 1
                                  ? 'Mulai Sekarang'
                                  : 'Jelajahi',
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w500)),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward, size: 18),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _pages.length,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _page ? 14 : 7,
                        height: 5,
                        decoration: BoxDecoration(
                          color: i == _page ? Colors.white : Colors.white38,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OBPage extends StatelessWidget {
  final String image;
  final String title;
  final String body;
  final Alignment align;
  const _OBPage(
      {required this.image,
      required this.title,
      required this.body,
      required this.align});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFD9D3CB), Color(0xFFA79C90), Color(0xFF3A3632)],
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.of(context).padding.top + 150,
          left: -20,
          right: -20,
          child: Image.asset('assets/images/$image.jpg',
              fit: BoxFit.fitWidth, alignment: align, cacheWidth: 1100),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.2, 0.3, 0.55, 0.68, 1],
              colors: [
                Color(0xFFD9D3CB),
                Color(0xFFD9D3CB),
                Color(0x00D9D3CB),
                Color(0x00000000),
                Color(0xEE1A1715),
                Color(0xFF0E0D0C),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
