import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme.dart';
import '../widgets.dart';

class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  static const double lat = -6.2297, lng = 106.8095;

  Future<void> _open(BuildContext context, String url) async {
    try {
      final ok =
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) toast(context, 'Tidak bisa membuka: $url');
    } catch (_) {
      if (context.mounted) toast(context, 'Tidak bisa membuka: $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget card(IconData icon, String title, String sub, String url) =>
        GestureDetector(
          onTap: () => _open(context, url),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.cardBorder),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x08000000),
                    blurRadius: 8,
                    offset: Offset(0, 2))
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                      color: AppColors.black, shape: BoxShape.circle),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 14)),
                      const SizedBox(height: 3),
                      Text(sub,
                          style: const TextStyle(
                              color: AppColors.sub, fontSize: 11.5)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(
          leading: const BackChevron(), title: const Text('Hubungi Kami')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
        children: [
          card(Icons.phone_outlined, '0812-3456-7890',
              'Senin - Sabtu, 09:00 - 20:00', 'tel:+6281234567890'),
          card(Icons.chat_outlined, 'WhatsApp',
              'Chat langsung dengan admin', 'https://wa.me/6281234567890'),
          card(Icons.camera_alt_outlined, '@atlete_trend',
              'Ikuti kami di Instagram', 'https://instagram.com/atlete_trend'),
          card(Icons.mail_outline, 'info@atletetrend.id',
              'Untuk pertanyaan dan kerja sama',
              'mailto:info@atletetrend.id?subject=Pertanyaan%20dari%20aplikasi'),
          const SizedBox(height: 14),
          const Text('Lokasi Kami',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => _open(context,
                'https://www.google.com/maps/search/?api=1&query=$lat,$lng'),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 150,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(painter: _MapPainter()),
                    const Positioned(
                      left: 26,
                      bottom: 18,
                      child: Text('Jakarta',
                          style: TextStyle(
                              fontSize: 17,
                              color: Color(0xFF8A8A8A),
                              fontWeight: FontWeight.w500)),
                    ),
                    const Align(
                      alignment: Alignment(0.0, -0.25),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.location_on, size: 40, color: AppColors.black),
                          SizedBox(width: 2),
                          Text('Atlete Trend',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Row(
            children: [
              Icon(Icons.location_on_outlined, size: 18),
              SizedBox(width: 8),
              Expanded(
                  child: Text('Jl. Senopati No. 12, Kebayoran Baru, Jakarta Selatan',
                      style: TextStyle(fontSize: 13))),
            ],
          ),
          const SizedBox(height: 8),
          const Row(
            children: [
              Icon(Icons.access_time, size: 18, color: AppColors.sub),
              SizedBox(width: 8),
              Text('Buka setiap hari: 09:00 - 20:00',
                  style: TextStyle(fontSize: 13, color: AppColors.sub)),
            ],
          ),
          const SizedBox(height: 26),
          BlackButton(
            label: 'Petunjuk Arah',
            trailing: Icons.arrow_forward,
            onTap: () => _open(context,
                'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng'),
          ),
        ],
      ),
    );
  }
}

/// Peta sederhana bergaya minimalis (tanpa API key).
class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFF1F1EF));
    final block = Paint()..color = const Color(0xFFE6E6E3);
    final rnd = [
      Rect.fromLTWH(s.width * 0.05, s.height * 0.08, s.width * 0.22, s.height * 0.25),
      Rect.fromLTWH(s.width * 0.35, s.height * 0.05, s.width * 0.18, s.height * 0.2),
      Rect.fromLTWH(s.width * 0.62, s.height * 0.1, s.width * 0.3, s.height * 0.22),
      Rect.fromLTWH(s.width * 0.08, s.height * 0.45, s.width * 0.2, s.height * 0.22),
      Rect.fromLTWH(s.width * 0.6, s.height * 0.55, s.width * 0.25, s.height * 0.3),
    ];
    for (final r in rnd) {
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(4)), block);
    }
    final park = Paint()..color = const Color(0xFFDCEBD5);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(s.width * 0.68, s.height * 0.62, s.width * 0.12, s.height * 0.18),
            const Radius.circular(4)),
        park);
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke;
    final thin = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(s.width * 0.3, 0), Offset(s.width * 0.45, s.height), road);
    canvas.drawLine(Offset(0, s.height * 0.38), Offset(s.width, s.height * 0.48), road);
    canvas.drawLine(Offset(s.width * 0.55, 0), Offset(s.width * 0.58, s.height), thin);
    canvas.drawLine(Offset(0, s.height * 0.8), Offset(s.width, s.height * 0.72), thin);
    canvas.drawLine(Offset(s.width * 0.9, 0), Offset(s.width * 0.75, s.height), thin);
    final tp = TextPainter(
      text: const TextSpan(
          text: 'Jl. Senopati',
          style: TextStyle(fontSize: 8, color: Color(0xFF9A9A9A))),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(s.width * 0.335, s.height * 0.55);
    canvas.rotate(1.38);
    tp.paint(canvas, Offset.zero);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
