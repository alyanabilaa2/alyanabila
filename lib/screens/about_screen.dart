import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import '../widgets.dart';
import 'contact_screen.dart';
import 'main_shell.dart';
import 'orders_screen.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  void _menu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _item(c, Icons.home_outlined, 'Beranda', () {
              Navigator.of(context).popUntil((r) => r.isFirst);
              shellTab.value = 0;
            }),
            _item(c, Icons.shopping_bag_outlined, 'Belanja', () {
              Navigator.of(context).popUntil((r) => r.isFirst);
              shellTab.value = 1;
            }),
            _item(c, Icons.receipt_long_outlined, 'Pesanan Saya', () {
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const OrdersScreen()));
            }),
            _item(c, Icons.support_agent_outlined, 'Hubungi Kami', () {
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ContactScreen()));
            }),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _item(BuildContext c, IconData i, String t, VoidCallback f) => ListTile(
        leading: Icon(i),
        title: Text(t),
        onTap: () {
          Navigator.pop(c);
          f();
        },
      );

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    const features = [
      (Icons.verified_user_outlined, '100%\nOriginal'),
      (Icons.local_shipping_outlined, 'Kirim ke\nSeluruh Indonesia'),
      (Icons.payments_outlined, 'Bayar di\nTempat'),
      (Icons.support_agent_outlined, 'Layanan\n24/7'),
    ];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            SizedBox(
              height: 300 + top,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset('assets/images/about.jpg', fit: BoxFit.cover),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xCC111111), Color(0x00111111)],
                        stops: [0, 0.55],
                      ),
                    ),
                  ),
                  Positioned(
                    top: top + 6,
                    left: 4,
                    child: const BackChevron(color: Colors.white),
                  ),
                  Positioned(
                    top: top + 6,
                    right: 6,
                    child: IconButton(
                      onPressed: () => _menu(context),
                      icon: const Icon(Icons.menu, color: Colors.white),
                    ),
                  ),
                  Positioned(
                    top: top + 14,
                    left: 0,
                    right: 0,
                    child: const Center(
                      child: AtLogo(
                          size: 44,
                          color: Colors.white,
                          align: CrossAxisAlignment.center),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Lebih dari\nSekadar Toko.',
                      style: TextStyle(
                          fontSize: 26,
                          height: 1.15,
                          fontWeight: FontWeight.w500,
                          letterSpacing: -0.5)),
                  const SizedBox(height: 14),
                  const Text(
                    'ATLETE TREND hadir untuk kamu yang hidup dengan gaya dan cinta sneakers. Kami menghadirkan model-model terbaru, original, dan dipilih dengan teliti, untuk memberimu lebih dari sekadar sepatu — sebuah gaya hidup.',
                    style: TextStyle(
                        color: Color(0xFF555555), fontSize: 13.5, height: 1.6),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      for (int i = 0; i < features.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            height: 92,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(features[i].$1, size: 26),
                                const SizedBox(height: 8),
                                Text(features[i].$2,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 9.5, height: 1.25)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 26),
                  BlackButton(
                    label: 'Pelajari Selengkapnya',
                    trailing: Icons.arrow_forward,
                    height: 50,
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const ContactScreen())),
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
