import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'data/app_state.dart';
import 'models.dart';
import 'theme.dart';

// ======================= IMAGE =======================
final Map<String, Uint8List> _b64Cache = {};

/// Menampilkan gambar produk dari: asset lokal, base64 (offline),
/// atau URL Supabase Storage. Mendukung variasi tampilan (#flip/#zoom/#top).
class AppImage extends StatelessWidget {
  final String src;
  final BoxFit fit;
  final Alignment alignment;

  /// Lebar decode (px) agar hemat memori di HP; null = ukuran asli.
  final int? cacheWidth;
  const AppImage(this.src,
      {super.key,
      this.fit = BoxFit.contain,
      this.alignment = Alignment.center,
      this.cacheWidth = 700});

  @override
  Widget build(BuildContext context) {
    var s = src;
    String mod = '';
    final hash = s.lastIndexOf('#');
    if (hash > 0 && !s.startsWith('b64:')) {
      mod = s.substring(hash + 1);
      s = s.substring(0, hash);
    }
    Widget img;
    Widget err(BuildContext c, Object e, StackTrace? st) => const Center(
        child: Icon(Icons.image_not_supported_outlined, color: AppColors.muted));
    if (s.startsWith('asset:')) {
      img = Image.asset('assets/images/${s.substring(6)}.jpg',
          fit: fit,
          alignment: alignment,
          cacheWidth: cacheWidth,
          errorBuilder: err);
    } else if (s.startsWith('b64:')) {
      final bytes = _b64Cache.putIfAbsent(s, () {
        try {
          return base64Decode(s.substring(4));
        } catch (_) {
          return Uint8List(0);
        }
      });
      img = Image.memory(bytes,
          fit: fit,
          alignment: alignment,
          cacheWidth: cacheWidth,
          gaplessPlayback: true,
          errorBuilder: err);
    } else if (s.startsWith('http')) {
      img = Image.network(s,
          fit: fit,
          alignment: alignment,
          cacheWidth: cacheWidth,
          errorBuilder: err,
          loadingBuilder: (c, child, p) => p == null
              ? child
              : const Center(
                  child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2))));
    } else {
      img = const Center(
          child: Icon(Icons.image_outlined, color: AppColors.muted, size: 32));
    }
    switch (mod) {
      case 'flip':
        return Transform.flip(flipX: true, child: img);
      case 'zoom':
        return ClipRect(
            child: Transform.scale(
                scale: 1.55, alignment: const Alignment(0.5, 0.2), child: img));
      case 'top':
        return ClipRect(
            child: Transform.scale(
                scale: 1.55, alignment: const Alignment(-0.6, 0.1), child: img));
      default:
        return img;
    }
  }
}

// ======================= LOGO =======================
class AtLogo extends StatelessWidget {
  final double size;
  final Color color;
  final bool showName;
  final CrossAxisAlignment align;
  const AtLogo(
      {super.key,
      this.size = 40,
      this.color = AppColors.black,
      this.showName = true,
      this.align = CrossAxisAlignment.start});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: align,
      children: [
        SizedBox(
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Text('A',
                  style: TextStyle(
                      fontFamily: 'Playfair',
                      fontSize: size,
                      height: 1,
                      color: color,
                      fontWeight: FontWeight.w400)),
              Padding(
                padding: EdgeInsets.only(left: size * 0.52, top: size * 0.08),
                child: Text('T',
                    style: TextStyle(
                        fontFamily: 'Playfair',
                        fontSize: size * 0.92,
                        height: 1,
                        color: color,
                        fontWeight: FontWeight.w400)),
              ),
            ],
          ),
        ),
        if (showName) ...[
          SizedBox(height: size * 0.12),
          Text('ATLETE TREND',
              style: TextStyle(
                  fontSize: (size * 0.2).clamp(7, 14).toDouble(),
                  letterSpacing: size * 0.06,
                  color: color,
                  fontWeight: FontWeight.w500)),
        ],
      ],
    );
  }
}

// ======================= BUTTONS =======================
class BlackButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final IconData? trailing;
  final VoidCallback? onTap;
  final double height;
  final bool busy;
  const BlackButton(
      {super.key,
      required this.label,
      this.icon,
      this.trailing,
      this.onTap,
      this.height = 54,
      this.busy = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: busy ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.black,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFF555555),
          disabledForegroundColor: Colors.white70,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
              fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600),
        ),
        child: busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.2, color: Colors.white))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 21),
                    const SizedBox(width: 10)
                  ],
                  Flexible(
                      child: Text(label, overflow: TextOverflow.ellipsis)),
                  if (trailing != null) ...[
                    const SizedBox(width: 8),
                    Icon(trailing, size: 18)
                  ],
                ],
              ),
      ),
    );
  }
}

class CircleIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final Color bg;
  final Color fg;
  const CircleIconBtn(
      {super.key,
      required this.icon,
      this.onTap,
      this.size = 40,
      this.bg = Colors.transparent,
      this.fg = AppColors.text});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, color: fg, size: size * 0.58)),
      ),
    );
  }
}

/// Stepper kuantitas: [ - 1 + ]
class QtyStepper extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;
  final bool compact;
  const QtyStepper(
      {super.key,
      required this.value,
      required this.onChanged,
      this.min = 1,
      this.max = 99,
      this.compact = true});

  @override
  Widget build(BuildContext context) {
    final s = compact ? 30.0 : 44.0;
    Widget btn(IconData i, VoidCallback? f) => InkWell(
          onTap: f,
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
              width: s,
              height: s,
              child: Icon(i,
                  size: compact ? 16 : 20,
                  color: f == null ? AppColors.muted : AppColors.text)),
        );
    return Container(
      decoration: compact
          ? BoxDecoration(
              border: Border.all(color: const Color(0xFFE6E6E6)),
              borderRadius: BorderRadius.circular(9),
              color: Colors.white)
          : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(Icons.remove, value > min ? () => onChanged(value - 1) : null),
          Container(
            width: compact ? 30 : 36,
            height: s,
            alignment: Alignment.center,
            decoration: compact
                ? const BoxDecoration(
                    border: Border.symmetric(
                        vertical: BorderSide(color: Color(0xFFE6E6E6))))
                : null,
            child: Text('$value',
                style: TextStyle(
                    fontSize: compact ? 13 : 16, fontWeight: FontWeight.w600)),
          ),
          btn(Icons.add, value < max ? () => onChanged(value + 1) : null),
        ],
      ),
    );
  }
}

// ======================= PRODUCT CARD =======================
class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;
  const ProductCard({super.key, required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fav = app.isFav(product.id);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 3))
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                color: AppColors.card,
                width: double.infinity,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(6, 14, 6, 2),
                        child: AppImage(product.cover, fit: BoxFit.contain),
                      ),
                    ),
                    if (product.onSale)
                      Positioned(
                        left: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                              color: AppColors.black,
                              borderRadius: BorderRadius.circular(6)),
                          child: Text(
                              '-${(((product.oldPrice! - product.price) / product.oldPrice!) * 100).round()}%',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ),
                    Positioned(
                      right: 4,
                      top: 4,
                      child: IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => app.toggleFav(product),
                        icon: Icon(
                          fav ? Icons.favorite : Icons.favorite_border,
                          size: 21,
                          color: AppColors.black,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Text(rupiah(product.price),
                          style: const TextStyle(
                              fontSize: 15.5, fontWeight: FontWeight.w700)),
                      if (product.onSale) ...[
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(rupiah(product.oldPrice!),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.muted,
                                  decoration: TextDecoration.lineThrough)),
                        ),
                      ],
                    ],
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

class ProductGrid extends StatelessWidget {
  final List<Product> products;
  final void Function(Product) onTap;
  final EdgeInsets padding;
  final bool shrink;
  const ProductGrid(
      {super.key,
      required this.products,
      required this.onTap,
      this.padding = const EdgeInsets.fromLTRB(20, 4, 20, 24),
      this.shrink = false});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final cols = w > 900 ? 4 : (w > 600 ? 3 : 2);
    return GridView.builder(
      padding: padding,
      shrinkWrap: shrink,
      physics: shrink ? const NeverScrollableScrollPhysics() : null,
      itemCount: products.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.78,
      ),
      itemBuilder: (c, i) => ProductCard(
          product: products[i], onTap: () => onTap(products[i])),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? action;
  final VoidCallback? onAction;
  const EmptyState(
      {super.key,
      required this.icon,
      required this.title,
      required this.subtitle,
      this.action,
      this.onAction});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(
                  color: AppColors.card, shape: BoxShape.circle),
              child: Icon(icon, size: 38, color: AppColors.black),
            ),
            const SizedBox(height: 18),
            Text(title,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.sub, height: 1.4)),
            if (action != null) ...[
              const SizedBox(height: 22),
              SizedBox(
                  width: 200,
                  child: BlackButton(
                      label: action!, height: 48, onTap: onAction)),
            ],
          ],
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionTitle(this.title, {super.key, this.action, this.onAction});
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title,
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2)),
        ),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Text(action!,
                style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    decoration: TextDecoration.underline)),
          ),
      ],
    );
  }
}

Future<bool> confirmDialog(BuildContext context,
    {required String title,
    required String message,
    String ok = 'Hapus',
    bool danger = true}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
      content: Text(message,
          style: const TextStyle(color: AppColors.sub, height: 1.4)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal',
                style: TextStyle(color: AppColors.sub))),
        TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(ok,
                style: TextStyle(
                    color: danger ? AppColors.danger : AppColors.black,
                    fontWeight: FontWeight.w600))),
      ],
    ),
  );
  return r ?? false;
}

void toast(BuildContext context, String msg) {
  debugPrint('TOAST: $msg');
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
        content: Text(msg), duration: const Duration(milliseconds: 1800)));
}

/// Tombol back berbentuk chevron seperti pada desain.
class BackChevron extends StatelessWidget {
  final VoidCallback? onTap;
  final Color color;
  const BackChevron({super.key, this.onTap, this.color = AppColors.text});
  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap ?? () => Navigator.maybePop(context),
      icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: color),
    );
  }
}
