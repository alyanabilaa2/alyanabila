import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../widgets.dart';
import 'main_shell.dart';
import 'product_detail_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final favs = app.favoriteProducts;
        return Scaffold(
          appBar: AppBar(
            leading: BackChevron(onTap: () => MainShell.of(context)?.goTab(0)),
            title: Text('Favorites (${favs.length})'),
          ),
          body: favs.isEmpty
              ? EmptyState(
                  icon: Icons.favorite_border,
                  title: 'Belum ada favorit',
                  subtitle:
                      'Tekan ikon hati pada produk untuk menyimpannya di sini.',
                  action: 'Jelajahi Produk',
                  onAction: () => MainShell.of(context)?.goTab(1),
                )
              : ProductGrid(
                  products: favs,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  onTap: (p) => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              ProductDetailScreen(productId: p.id!))),
                ),
        );
      },
    );
  }
}
