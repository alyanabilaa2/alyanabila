import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

const _sampleImages = [
  'af1', 'af1_white', 'nb530', 'nb2002', 'dunk', 'samba', 'am270', 'campus',
  'jordan_high', 'jordan_low', 'lifestyle_beige', 'nb_silver', 'superstar',
  'chunky', 'slides', 'kids_white',
];

/// Form CREATE & UPDATE produk.
class ProductFormScreen extends StatefulWidget {
  final Product? product;
  final String? presetCategory;
  const ProductFormScreen({super.key, this.product, this.presetCategory});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _brand = TextEditingController(text: widget.product?.brand ?? '');
  late final _price = TextEditingController(
      text: widget.product == null ? '' : _num(widget.product!.price));
  late final _oldPrice = TextEditingController(
      text: widget.product?.oldPrice == null
          ? ''
          : _num(widget.product!.oldPrice!));
  late final _stock =
      TextEditingController(text: '${widget.product?.stock ?? 10}');
  late final _desc =
      TextEditingController(text: widget.product?.description ?? '');
  late String _category =
      widget.product?.category ?? widget.presetCategory ?? kCategories.first;
  late double _rating = widget.product?.rating ?? 4.5;
  late final Set<int> _sizes =
      (widget.product?.sizes ?? [38, 39, 40, 41, 42, 43]).toSet();
  late final List<int> _colors =
      List<int>.from(widget.product?.colors ?? [kColorPalette['Hitam']!]);
  late final List<String> _images = List<String>.from(widget.product?.images ?? []);
  late bool _trending = widget.product?.trending ?? false;
  bool _saving = false;
  bool _uploading = false;

  bool get _isEdit => widget.product != null;

  static String _num(double v) => v.round().toString();

  /// "1.729.000" / "1729000" -> 1729000
  static double? _parse(String v) {
    final clean = v.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.isEmpty) return null;
    return double.tryParse(clean);
  }

  @override
  void dispose() {
    for (final c in [_name, _brand, _price, _oldPrice, _stock, _desc]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final picker = ImagePicker();
    try {
      List<XFile> files = [];
      if (source == ImageSource.gallery) {
        files = await picker.pickMultiImage(
            maxWidth: 900, maxHeight: 900, imageQuality: 75);
      } else {
        final f = await picker.pickImage(
            source: source, maxWidth: 900, maxHeight: 900, imageQuality: 75);
        if (f != null) files = [f];
      }
      if (files.isEmpty) return;
      setState(() => _uploading = true);
      for (final f in files.take(6 - _images.length)) {
        final bytes = await f.readAsBytes();
        final stored = await app.storeImage(bytes);
        _images.add(stored);
      }
    } catch (e) {
      if (mounted) toast(context, 'Gagal memuat gambar: $e');
    }
    if (mounted) setState(() => _uploading = false);
  }

  void _imageSheet() {
    if (_images.length >= 6) {
      toast(context, 'Maksimal 6 foto per produk');
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Tambah Foto',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                    backgroundColor: AppColors.field,
                    child: Icon(Icons.photo_library_outlined,
                        color: AppColors.black)),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.pop(c);
                  _pick(ImageSource.gallery);
                },
              ),
              if (!kIsWeb)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                      backgroundColor: AppColors.field,
                      child: Icon(Icons.photo_camera_outlined,
                          color: AppColors.black)),
                  title: const Text('Ambil dari Kamera'),
                  onTap: () {
                    Navigator.pop(c);
                    _pick(ImageSource.camera);
                  },
                ),
              const SizedBox(height: 8),
              const Text('Atau pilih contoh gambar',
                  style: TextStyle(color: AppColors.sub)),
              const SizedBox(height: 10),
              SizedBox(
                height: 200,
                child: GridView.builder(
                  itemCount: _sampleImages.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 1.25),
                  itemBuilder: (_, i) => GestureDetector(
                    key: Key('sample-$i'),
                    onTap: () {
                      setState(() => _images.add('asset:${_sampleImages[i]}'));
                      Navigator.pop(c);
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                          'assets/images/${_sampleImages[i]}.jpg',
                          fit: BoxFit.cover),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _colorSheet() async {
    await showModalBottomSheet(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Pilih Warna',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                const Text('Warna pertama menjadi warna utama',
                    style: TextStyle(color: AppColors.sub)),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 14,
                  children: [
                    for (final e in kColorPalette.entries)
                      GestureDetector(
                        onTap: () {
                          setS(() {
                            if (_colors.contains(e.value)) {
                              if (_colors.length > 1) _colors.remove(e.value);
                            } else {
                              _colors.add(e.value);
                            }
                          });
                          setState(() {});
                        },
                        child: SizedBox(
                          width: 64,
                          child: Column(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: Color(e.value),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: _colors.contains(e.value)
                                          ? AppColors.black
                                          : const Color(0x22000000),
                                      width:
                                          _colors.contains(e.value) ? 2.5 : 1),
                                ),
                                child: _colors.contains(e.value)
                                    ? Icon(Icons.check,
                                        size: 18,
                                        color: e.value == 0xFFF2F2F2 ||
                                                e.value == 0xFFE8DFCF ||
                                                e.value == 0xFFC0C0C0
                                            ? Colors.black
                                            : Colors.white)
                                    : null,
                              ),
                              const SizedBox(height: 4),
                              Text(e.key,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 10.5)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_images.isEmpty) {
      toast(context, 'Tambahkan minimal 1 foto produk');
      return;
    }
    if (_sizes.isEmpty) {
      toast(context, 'Pilih minimal 1 ukuran');
      return;
    }
    setState(() => _saving = true);
    final price = _parse(_price.text)!;
    final oldPrice = _parse(_oldPrice.text);
    final sizes = _sizes.toList()..sort();
    final base = Product(
      id: widget.product?.id,
      name: _name.text.trim(),
      brand: _brand.text.trim(),
      category: _category,
      price: price,
      oldPrice: oldPrice,
      description: _desc.text.trim(),
      rating: double.parse(_rating.toStringAsFixed(1)),
      reviews: widget.product?.reviews ?? 0,
      sizes: sizes,
      colors: _colors,
      colorName: colorNameOf(_colors.first),
      images: _images,
      stock: int.tryParse(_stock.text.trim()) ?? 0,
      trending: _trending,
      createdAt: widget.product?.createdAt ??
          DateTime.now().millisecondsSinceEpoch,
    );
    final err =
        _isEdit ? await app.updateProduct(base) : await app.addProduct(base);
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      toast(context, 'Gagal menyimpan: $err');
      return;
    }
    toast(context,
        _isEdit ? 'Produk berhasil diperbarui' : 'Produk berhasil ditambahkan');
    Navigator.pop(context, true);
  }

  InputDecoration _dec(String label, {String? hint, String? prefix}) =>
      InputDecoration(labelText: label, hintText: hint, prefixText: prefix);

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Text(t,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      );

  @override
  Widget build(BuildContext context) {
    final brands = app.brands;
    return Scaffold(
      appBar: AppBar(
        leading: const BackChevron(),
        title: Text(_isEdit ? 'Ubah Produk' : 'Tambah Produk'),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: BlackButton(
            label: _isEdit ? 'Simpan Perubahan' : 'Simpan Produk',
            icon: Icons.check,
            busy: _saving,
            onTap: _uploading ? null : _save,
          ),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            // ---------- Photos ----------
            Row(
              children: [
                const Text('Foto Produk',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const Spacer(),
                Text('${_images.length}/6',
                    style: const TextStyle(color: AppColors.sub)),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 92,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (int i = 0; i < _images.length; i++)
                    GestureDetector(
                      key: ValueKey('img-$i-${_images[i].hashCode}'),
                      onTap: i == 0
                          ? null
                          : () => setState(() {
                                final x = _images.removeAt(i);
                                _images.insert(0, x);
                              }),
                      child: Container(
                        width: 92,
                        margin: const EdgeInsets.only(right: 10),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                    color: AppColors.card,
                                    child: AppImage(_images[i],
                                        fit: BoxFit.contain)),
                              ),
                            ),
                            if (i == 0)
                              Positioned(
                                left: 6,
                                bottom: 6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                      color: AppColors.black,
                                      borderRadius: BorderRadius.circular(6)),
                                  child: const Text('Sampul',
                                      style: TextStyle(
                                          color: Colors.white, fontSize: 9.5)),
                                ),
                              ),
                            Positioned(
                              right: 4,
                              top: 4,
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _images.removeAt(i)),
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle),
                                  child: const Icon(Icons.close, size: 14),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (_images.length < 6)
                    GestureDetector(
                      onTap: _uploading ? null : _imageSheet,
                      child: Container(
                        width: 92,
                        decoration: BoxDecoration(
                          color: AppColors.field,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFDDDDDD)),
                        ),
                        child: _uploading
                            ? const Center(
                                child: SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2)))
                            : const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_a_photo_outlined),
                                  SizedBox(height: 4),
                                  Text('Tambah',
                                      style: TextStyle(fontSize: 11)),
                                ],
                              ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            const Text('Ketuk foto untuk menjadikannya sampul.',
                style: TextStyle(fontSize: 11, color: AppColors.muted)),

            _label('Informasi Produk'),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: _dec('Nama Produk', hint: 'cth. Nike Air Force 1'),
              validator: (v) => (v == null || v.trim().length < 3)
                  ? 'Nama minimal 3 karakter'
                  : null,
            ),
            const SizedBox(height: 12),
            Autocomplete<String>(
              initialValue: TextEditingValue(text: _brand.text),
              optionsBuilder: (v) => brands.where((b) =>
                  b.toLowerCase().contains(v.text.toLowerCase())),
              onSelected: (v) => _brand.text = v,
              fieldViewBuilder: (c, ctrl, focus, onSubmit) {
                return TextFormField(
                  controller: ctrl,
                  focusNode: focus,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (v) => _brand.text = v,
                  decoration: _dec('Merek', hint: 'Nike, Adidas, New Balance...'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Merek wajib diisi'
                      : null,
                );
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: _dec('Kategori'),
              borderRadius: BorderRadius.circular(14),
              dropdownColor: Colors.white,
              items: [
                for (final k in kCategories)
                  DropdownMenuItem(value: k, child: Text(k)),
              ],
              onChanged: (v) => setState(() => _category = v ?? _category),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _price,
                    keyboardType:
                        TextInputType.number,
                    decoration: _dec('Harga', prefix: 'Rp '),
                    validator: (v) {
                      final d = _parse(v ?? '');
                      if (d == null || d < 1000) return 'Harga tidak valid';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _oldPrice,
                    keyboardType:
                        TextInputType.number,
                    decoration: _dec('Harga Coret', prefix: 'Rp ', hint: 'opsional'),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final d = _parse(v);
                      final p = _parse(_price.text);
                      if (d == null) return 'Tidak valid';
                      if (p != null && d <= p) return 'Harus > harga';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _stock,
              keyboardType: TextInputType.number,
              decoration: _dec('Stok'),
              validator: (v) {
                final i = int.tryParse((v ?? '').trim());
                if (i == null || i < 0) return 'Stok tidak valid';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _desc,
              maxLines: 4,
              minLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: _dec('Deskripsi'),
              validator: (v) => (v == null || v.trim().length < 10)
                  ? 'Deskripsi minimal 10 karakter'
                  : null,
            ),

            _label('Ukuran Tersedia (EU)'),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final s in kAllSizes)
                  GestureDetector(
                    onTap: () => setState(() =>
                        _sizes.contains(s) ? _sizes.remove(s) : _sizes.add(s)),
                    child: Container(
                      width: 42,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _sizes.contains(s)
                            ? AppColors.black
                            : AppColors.field,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text('$s',
                          style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: _sizes.contains(s)
                                  ? Colors.white
                                  : AppColors.text)),
                    ),
                  ),
              ],
            ),

            _label('Warna'),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in _colors)
                        Chip(
                          avatar: CircleAvatar(backgroundColor: Color(c)),
                          label: Text(colorNameOf(c),
                              style: const TextStyle(fontSize: 12)),
                          backgroundColor: AppColors.field,
                          side: BorderSide.none,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20)),
                        ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  onPressed: _colorSheet,
                  icon: const Icon(Icons.palette_outlined),
                ),
              ],
            ),

            _label('Rating: ${_rating.toStringAsFixed(1)} ★'),
            Slider(
              value: _rating,
              min: 0,
              max: 5,
              divisions: 50,
              activeColor: AppColors.black,
              inactiveColor: const Color(0xFFE0E0E0),
              onChanged: (v) => setState(() => _rating = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tampilkan di Sedang Tren',
                  style: TextStyle(fontWeight: FontWeight.w500)),
              subtitle: const Text('Produk muncul di halaman Beranda'),
              value: _trending,
              onChanged: (v) => setState(() => _trending = v),
            ),
          ],
        ),
      ),
    );
  }
}
