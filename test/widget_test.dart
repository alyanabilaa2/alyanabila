import 'package:atlete_trend/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Product map round-trip', () {
    const p = Product(
      id: 1,
      name: 'Test Sneaker',
      brand: 'Nike',
      category: 'Lifestyle',
      price: 100,
      oldPrice: 120,
      description: 'Deskripsi produk uji',
      sizes: [40, 41],
      colors: [0xFF111111],
      colorName: 'Black',
      images: ['asset:af1'],
      createdAt: 0,
    );
    final back = Product.fromMap({...p.toMap(), 'id': 1});
    expect(back.name, p.name);
    expect(back.sizes, [40, 41]);
    expect(back.onSale, true);
  });
}
