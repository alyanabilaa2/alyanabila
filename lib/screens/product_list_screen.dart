import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'product_detail_screen.dart';
import 'product_form_screen.dart';

const double kMaxPrice = 5000000;

class ProductListScreen extends StatefulWidget {
  final String title;
  final String? brand;
  final String? category;
  final bool saleOnly;
  final bool autofocusSearch;
  final bool openFilter;
  const ProductListScreen({
    super.key,
    required this.title,
    this.brand,
    this.category,
    this.saleOnly = false,
    this.autofocusSearch = false,
    this.openFilter = false,
  });

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final _search = TextEditingController();
  late String? _brand = widget.brand;
  late String? _category = widget.category;
  late bool _sale = widget.saleOnly;
  SortMode _sort = SortMode.newest;
  RangeValues _price = const RangeValues(0, kMaxPrice);

  @override
  void initState() {
    super.initState();
    if (widget.openFilter) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _filterSheet());
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _sortLabel(SortMode m) => switch (m) {
        SortMode.newest => 'Terbaru',
        SortMode.priceLow => 'Harga Terendah',
        SortMode.priceHigh => 'Harga Tertinggi',
        SortMode.rating => 'Rating Tertinggi',
        SortMode.name => 'Nama A-Z',
      };

  Future<void> _filterSheet() async {
    String? brand = _brand;
    String? category = _category;
    bool sale = _sale;
    SortMode sort = _sort;
    RangeValues price = _price;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) {
          Widget chip(String label, bool sel, VoidCallback onTap) => Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 8),
                child: ChoiceChip(
                  label: Text(label),
                  selected: sel,
                  onSelected: (_) => setS(onTap),
                  showCheckmark: false,
                  selectedColor: AppColors.black,
                  backgroundColor: AppColors.field,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  labelStyle: TextStyle(
                      color: sel ? Colors.white : AppColors.text,
                      fontSize: 12.5),
                ),
              );
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Filter & Urutkan',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 16),
                    const Text('Urutkan',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(children: [
                      for (final m in SortMode.values)
                        chip(_sortLabel(m), sort == m, () => sort = m),
                    ]),
                    const SizedBox(height: 10),
                    const Text('Merek',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(children: [
                      chip('Semua', brand == null, () => brand = null),
                      for (final b in app.brands)
                        chip(b, brand == b, () => brand = b),
                    ]),
                    const SizedBox(height: 10),
                    const Text('Kategori',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(children: [
                      chip('Semua', category == null, () => category = null),
                      for (final k in kCategories)
                        chip(k, category == k, () => category = k),
                    ]),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Text('Harga',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        const Spacer(),
                        Text(
                            '${rupiah(price.start)} - ${rupiah(price.end)}',
                            style: const TextStyle(color: AppColors.sub)),
                      ],
                    ),
                    RangeSlider(
                      values: price,
                      min: 0,
                      max: kMaxPrice,
                      divisions: 50,
                      activeColor: AppColors.black,
                      inactiveColor: const Color(0xFFE0E0E0),
                      onChanged: (v) => setS(() => price = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Hanya produk diskon'),
                      value: sale,
                      onChanged: (v) => setS(() => sale = v),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                              foregroundColor: AppColors.black,
                              side: const BorderSide(color: Color(0xFFDDDDDD)),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14)),
                            ),
                            onPressed: () => setS(() {
                              brand = null;
                              category = null;
                              sale = false;
                              sort = SortMode.newest;
                              price = const RangeValues(0, kMaxPrice);
                            }),
                            child: const Text('Atur Ulang'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: BlackButton(
                            label: 'Terapkan',
                            height: 52,
                            onTap: () {
                              setState(() {
                                _brand = brand;
                                _category = category;
                                _sale = sale;
                                _sort = sort;
                                _price = price;
                              });
                              Navigator.pop(c);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackChevron(),
        title: Text(widget.title),
        actions: [
          IconButton(
              onPressed: _filterSheet, icon: const Icon(Icons.tune_rounded)),
        ],
      ),
      floatingActionButton: !app.isSeller
          ? null
          : FloatingActionButton.extended(
        heroTag: 'fab-list',
        backgroundColor: AppColors.black,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) =>
                    ProductFormScreen(presetCategory: _category))),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final list = app.query(
            text: _search.text,
            brand: _brand,
            category: _category,
            saleOnly: _sale,
            sort: _sort,
            minPrice: _price.start > 0 ? _price.start : null,
            maxPrice: _price.end < kMaxPrice ? _price.end : null,
          );
          final activeFilters = [
            if (_brand != null) _brand!,
            if (_category != null) _category!,
            if (_sale) 'Diskon',
            if (_sort != SortMode.newest) _sortLabel(_sort),
          ];
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: TextField(
                  controller: _search,
                  autofocus: widget.autofocusSearch,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Cari sneakers, merek...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () => setState(_search.clear)),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: AppColors.black)),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Row(
                  children: [
                    Text('${list.length} produk',
                        style: const TextStyle(
                            color: AppColors.sub, fontSize: 12.5)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        reverse: true,
                        child: Row(
                          children: [
                            for (final f in activeFilters)
                              Container(
                                margin: const EdgeInsets.only(left: 6),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                    color: AppColors.field,
                                    borderRadius: BorderRadius.circular(20)),
                                child: Text(f,
                                    style: const TextStyle(fontSize: 11.5)),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'Produk tidak ditemukan',
                        subtitle:
                            'Coba kata kunci lain atau ubah filter pencarian.')
                    : ProductGrid(
                        products: list,
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
                        onTap: (p) => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    ProductDetailScreen(productId: p.id!))),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
