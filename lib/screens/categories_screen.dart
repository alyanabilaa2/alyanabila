import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'main_shell.dart';
import 'product_form_screen.dart';
import 'product_list_screen.dart';

class _Cat {
  final String title;
  final String subtitle;
  final String image;
  final String? category;
  final bool sale;
  const _Cat(this.title, this.subtitle, this.image,
      {this.category, this.sale = false});
}

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  static const _cats = [
    _Cat('Semua Sneakers', '', 'jordan_high'),
    _Cat('Gaya Hidup', 'Gaya Sehari-hari', 'lifestyle_beige', category: 'Gaya Hidup'),
    _Cat('Lari', 'Performa Maksimal', 'nb_silver', category: 'Lari'),
    _Cat('Klasik', 'Model Abadi', 'superstar', category: 'Klasik'),
    _Cat('Sol Tebal', 'Tampil Berani', 'chunky', category: 'Sol Tebal'),
    _Cat('Sandal & Slide', 'Nyaman Dipakai', 'slides',
        category: 'Sandal & Slide'),
    _Cat('Anak', 'Tren Si Kecil', 'kids_white', category: 'Anak'),
    _Cat('Diskon', 'Harga Terbaik', 'jordan_low', sale: true),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackChevron(onTap: () => MainShell.of(context)?.goTab(0)),
        title: const Text('Kategori'),
        actions: [
          if (app.isSeller)
          IconButton(
            tooltip: 'Tambah Produk',
            icon: const Icon(Icons.add_box_outlined),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ProductFormScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const ProductListScreen(
                        title: 'Cari Produk', autofocusSearch: true))),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final w = MediaQuery.of(context).size.width;
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: _cats.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: w > 600 ? 3 : 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.98,
            ),
            itemBuilder: (c, i) {
              final cat = _cats[i];
              final count = cat.sale
                  ? app.countCategory(null, sale: true)
                  : app.countCategory(cat.category);
              final sub = cat.subtitle.isEmpty ? '$count Model' : cat.subtitle;
              return GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProductListScreen(
                      title: cat.title,
                      category: cat.category,
                      saleOnly: cat.sale,
                    ),
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: SizedBox(
                          width: double.infinity,
                          child: Image.asset('assets/images/${cat.image}.jpg',
                              fit: BoxFit.cover),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(cat.title,
                                style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600)),
                            const SizedBox(height: 3),
                            Text(
                                cat.subtitle.isEmpty
                                    ? sub
                                    : '$sub • $count',
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.sub)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
