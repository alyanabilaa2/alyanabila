import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../theme.dart';
import 'cart_screen.dart';
import 'categories_screen.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

/// Tab aktif pada bottom navigation (bisa diubah dari halaman mana pun).
final ValueNotifier<int> shellTab = ValueNotifier<int>(0);

class MainShell extends StatefulWidget {
  final int initialTab;
  const MainShell({super.key, this.initialTab = 0});

  static _MainShellState? of(BuildContext context) =>
      context.findAncestorStateOfType<_MainShellState>();

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int get _index => shellTab.value;

  void goTab(int i) => shellTab.value = i;

  void _onTab() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    shellTab.value = widget.initialTab;
    shellTab.addListener(_onTab);
  }

  @override
  void dispose() {
    shellTab.removeListener(_onTab);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) goTab(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: const [
            HomeScreen(),
            CategoriesScreen(),
            FavoritesScreen(),
            CartScreen(),
            ProfileScreen(),
          ],
        ),
        bottomNavigationBar: ListenableBuilder(
          listenable: app,
          builder: (context, _) => _BottomBar(
            index: _index,
            cartCount: app.cartCount,
            onTap: goTab,
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final int index;
  final int cartCount;
  final ValueChanged<int> onTap;
  const _BottomBar(
      {required this.index, required this.cartCount, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.home_outlined, Icons.home_rounded, 'Beranda'),
      (Icons.shopping_bag_outlined, Icons.shopping_bag, 'Belanja'),
      (Icons.favorite_border, Icons.favorite, 'Favorit'),
      (Icons.shopping_cart_outlined, Icons.shopping_cart, 'Keranjang'),
      (Icons.person_outline, Icons.person, 'Profil'),
    ];
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFEFEFEF))),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: List.generate(items.length, (i) {
              final sel = i == index;
              final it = items[i];
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(sel ? it.$2 : it.$1,
                              size: 24,
                              color: sel ? AppColors.black : const Color(0xFF6B6B6B)),
                          if (i == 3 && cartCount > 0)
                            Positioned(
                              right: -8,
                              top: -6,
                              child: Container(
                                padding: const EdgeInsets.all(3.5),
                                constraints: const BoxConstraints(
                                    minWidth: 17, minHeight: 17),
                                decoration: const BoxDecoration(
                                    color: AppColors.black,
                                    shape: BoxShape.circle),
                                child: Text('$cartCount',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700)),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(it.$3,
                          style: TextStyle(
                              fontSize: 10.5,
                              fontWeight:
                                  sel ? FontWeight.w700 : FontWeight.w400,
                              color: sel
                                  ? AppColors.black
                                  : const Color(0xFF6B6B6B))),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
