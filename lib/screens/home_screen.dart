import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'main_shell.dart';
import 'notifications_screen.dart';
import 'product_detail_screen.dart';
import 'product_form_screen.dart';
import 'product_list_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _brand;

  void _open(Product product) => Navigator.push(context,
      MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: product.id!)));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final trending = app.query(
            brand: _brand, trendingOnly: _brand == null, sort: SortMode.newest);
        final newest = app.query(sort: SortMode.newest).take(6).toList();
        return Scaffold(
          floatingActionButton: FloatingActionButton(
            heroTag: 'fab-home',
            backgroundColor: AppColors.black,
            foregroundColor: Colors.white,
            shape: const CircleBorder(),
            tooltip: 'Tambah Produk',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ProductFormScreen())),
            child: const Icon(Icons.add),
          ),
          body: SafeArea(
            bottom: false,
            child: RefreshIndicator(
              color: AppColors.black,
              onRefresh: () async {
                final err = await app.syncFromCloud();
                if (err != null && context.mounted) {
                  toast(context, 'Sinkronisasi gagal (mode offline)');
                }
              },
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _header(context)),
                  SliverToBoxAdapter(child: _search(context)),
                  SliverToBoxAdapter(child: _banner(context)),
                  SliverToBoxAdapter(child: _brands()),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                      child: SectionTitle(
                        _brand == null ? 'Trending Now' : '$_brand Collection',
                        action: 'See All',
                        onAction: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => ProductListScreen(
                                    title: _brand ?? 'All Sneakers',
                                    brand: _brand))),
                      ),
                    ),
                  ),
                  if (app.loading)
                    const SliverToBoxAdapter(
                        child: Padding(
                            padding: EdgeInsets.all(40),
                            child: Center(child: CircularProgressIndicator())))
                  else if (trending.isEmpty)
                    const SliverToBoxAdapter(
                      child: EmptyState(
                          icon: Icons.search_off,
                          title: 'Belum ada produk',
                          subtitle: 'Tambahkan produk baru dengan tombol +'),
                    )
                  else
                    SliverToBoxAdapter(
                      child: ProductGrid(
                        products: trending,
                        shrink: true,
                        onTap: _open,
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
                      child: SectionTitle('New Arrivals',
                          action: 'See All',
                          onAction: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const ProductListScreen(
                                      title: 'New Arrivals')))),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 236,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        scrollDirection: Axis.horizontal,
                        itemCount: newest.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 14),
                        itemBuilder: (c, i) => SizedBox(
                          width: 168,
                          child: ProductCard(
                              product: newest[i],
                              onTap: () => _open(newest[i])),
                        ),
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 100)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _header(BuildContext context) {
    final initial =
        app.userName.isNotEmpty ? app.userName[0].toUpperCase() : 'A';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 14, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const AtLogo(size: 38),
          const Spacer(),
          Stack(
            children: [
              IconButton(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const NotificationsScreen())),
                icon: const Icon(Icons.notifications_none_rounded, size: 26),
              ),
              if (app.unreadCount > 0)
                Positioned(
                  right: 11,
                  top: 11,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                        color: AppColors.danger, shape: BoxShape.circle),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: () => MainShell.of(context)?.goTab(4),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                    colors: [Color(0xFF3A3A3A), Color(0xFF111111)]),
                border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
              ),
              alignment: Alignment.center,
              child: Text(initial,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _search(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const ProductListScreen(
                          title: 'Search', autofocusSearch: true))),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.field,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.search, size: 20, color: AppColors.sub),
                    SizedBox(width: 8),
                    Text('Search for sneakers, brands...',
                        style: TextStyle(color: AppColors.muted, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const ProductListScreen(
                        title: 'Filter', openFilter: true))),
            child: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                  color: AppColors.field, shape: BoxShape.circle),
              child: const Icon(Icons.tune_rounded, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _banner(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) =>
                    const ProductListScreen(title: 'New Season'))),
        child: Container(
          height: 160,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF3B3B3B), Color(0xFF6E6E6E), Color(0xFF9A9A9A)],
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(
                right: -6,
                top: 0,
                bottom: 0,
                width: 160,
                child: ShaderMask(
                  shaderCallback: (r) => const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Colors.transparent, Colors.black, Colors.black],
                    stops: [0, 0.25, 1],
                  ).createShader(r),
                  blendMode: BlendMode.dstIn,
                  child: Image.asset('assets/images/banner.jpg',
                      fit: BoxFit.cover),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('New Season\nNew Energy',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            height: 1.15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.3)),
                    const SizedBox(height: 8),
                    const Text('Discover the latest\nsneaker collection.',
                        style: TextStyle(
                            color: Colors.white70, fontSize: 11.5, height: 1.35)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.black,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Shop Now',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500)),
                          SizedBox(width: 6),
                          Icon(Icons.arrow_forward,
                              size: 14, color: Colors.white),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _brands() {
    final brands = app.brands;
    Widget tile(String? b) {
      final sel = _brand == b;
      Widget mark;
      if (b == null) {
        mark = const Icon(Icons.grid_view_rounded, size: 24);
      } else {
        mark = _BrandMark(b);
      }
      return GestureDetector(
        onTap: () => setState(() => _brand = b),
        child: SizedBox(
          width: 62,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: sel ? const Color(0xFFEAEAEA) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: sel ? AppColors.black : const Color(0xFFEBEBEB),
                      width: sel ? 1.4 : 1),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x0A000000),
                        blurRadius: 8,
                        offset: Offset(0, 2))
                  ],
                ),
                child: mark,
              ),
              const SizedBox(height: 6),
              Text(b ?? 'All',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: sel ? FontWeight.w600 : FontWeight.w400)),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: SizedBox(
        height: 82,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          children: [
            tile(null),
            for (final b in brands)
              Padding(padding: const EdgeInsets.only(left: 8), child: tile(b)),
          ],
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  final String brand;
  const _BrandMark(this.brand);
  @override
  Widget build(BuildContext context) {
    switch (brand) {
      case 'Nike':
        return const Text('NIKE',
            style: TextStyle(
                fontWeight: FontWeight.w700,
                fontStyle: FontStyle.italic,
                fontSize: 13,
                letterSpacing: -0.5));
      case 'Adidas':
        return const Text('adidas',
            style: TextStyle(
                fontWeight: FontWeight.w700, fontSize: 12, letterSpacing: -0.4));
      case 'New Balance':
        return const Text('NB',
            style: TextStyle(
                fontWeight: FontWeight.w700,
                fontStyle: FontStyle.italic,
                fontSize: 17,
                letterSpacing: -1));
      default:
        final s = brand.length <= 5 ? brand.toUpperCase() : brand.substring(0, 2).toUpperCase();
        return Text(s,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12));
    }
  }
}
