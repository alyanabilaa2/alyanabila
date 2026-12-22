import 'dart:convert';

/// Kategori yang tersedia untuk produk.
const List<String> kCategories = [
  'Gaya Hidup',
  'Lari',
  'Klasik',
  'Sol Tebal',
  'Sandal & Slide',
  'Anak',
];

const List<int> kAllSizes = [
  30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46
];

/// Palet warna yang bisa dipilih saat menambah / mengubah produk.
const Map<String, int> kColorPalette = {
  'Krem Tulang': 0xFFA89F91,
  'Hitam': 0xFF1C1C1C,
  'Abu-abu': 0xFF8E8E93,
  'Abu Tua': 0xFF4A4A4A,
  'Putih': 0xFFF2F2F2,
  'Cokelat': 0xFF7A6248,
  'Krem': 0xFFE8DFCF,
  'Merah Muda': 0xFFE59AAE,
  'Merah': 0xFFC62828,
  'Biru Dongker': 0xFF1F2A44,
  'Hijau': 0xFF3E6B48,
  'Perak': 0xFFC0C0C0,
};

String colorNameOf(int value) {
  for (final e in kColorPalette.entries) {
    if (e.value == value) return e.key;
  }
  return 'Lainnya';
}

class Product {
  final int? id;
  final String name;
  final String brand;
  final String category;
  final double price;
  final double? oldPrice;
  final String description;
  final double rating;
  final int reviews;
  final List<int> sizes;
  final List<int> colors;
  final String colorName;
  final List<String> images;
  final int stock;
  final bool trending;
  final int createdAt;

  const Product({
    this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.price,
    this.oldPrice,
    required this.description,
    this.rating = 0,
    this.reviews = 0,
    required this.sizes,
    required this.colors,
    required this.colorName,
    required this.images,
    this.stock = 10,
    this.trending = false,
    required this.createdAt,
  });

  bool get onSale => oldPrice != null && oldPrice! > price;
  String get cover => images.isNotEmpty ? images.first : 'asset:af1';

  Product copyWith({
    int? id,
    String? name,
    String? brand,
    String? category,
    double? price,
    double? oldPrice,
    bool clearOldPrice = false,
    String? description,
    double? rating,
    int? reviews,
    List<int>? sizes,
    List<int>? colors,
    String? colorName,
    List<String>? images,
    int? stock,
    bool? trending,
    int? createdAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      category: category ?? this.category,
      price: price ?? this.price,
      oldPrice: clearOldPrice ? null : (oldPrice ?? this.oldPrice),
      description: description ?? this.description,
      rating: rating ?? this.rating,
      reviews: reviews ?? this.reviews,
      sizes: sizes ?? this.sizes,
      colors: colors ?? this.colors,
      colorName: colorName ?? this.colorName,
      images: images ?? this.images,
      stock: stock ?? this.stock,
      trending: trending ?? this.trending,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'brand': brand,
        'category': category,
        'price': price,
        'old_price': oldPrice,
        'description': description,
        'rating': rating,
        'reviews': reviews,
        'sizes': sizes.join(','),
        'colors': colors.join(','),
        'color_name': colorName,
        'images': jsonEncode(images),
        'stock': stock,
        'trending': trending ? 1 : 0,
        'created_at': createdAt,
      };

  static List<int> _ints(dynamic v) {
    final s = (v ?? '').toString();
    if (s.isEmpty) return [];
    return s
        .split(',')
        .map((e) => int.tryParse(e.trim()))
        .whereType<int>()
        .toList();
  }

  static double? _dbl(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  factory Product.fromMap(Map<String, dynamic> m) {
    List<String> imgs = [];
    final raw = m['images'];
    if (raw is String && raw.isNotEmpty) {
      try {
        imgs = (jsonDecode(raw) as List).map((e) => e.toString()).toList();
      } catch (_) {
        imgs = [raw];
      }
    }
    return Product(
      id: m['id'] as int?,
      name: (m['name'] ?? '').toString(),
      brand: (m['brand'] ?? '').toString(),
      category: (m['category'] ?? 'Gaya Hidup').toString(),
      price: _dbl(m['price']) ?? 0,
      oldPrice: _dbl(m['old_price']),
      description: (m['description'] ?? '').toString(),
      rating: _dbl(m['rating']) ?? 0,
      reviews: (m['reviews'] as num?)?.toInt() ?? 0,
      sizes: _ints(m['sizes']),
      colors: _ints(m['colors']),
      colorName: (m['color_name'] ?? '').toString(),
      images: imgs,
      stock: (m['stock'] as num?)?.toInt() ?? 0,
      trending: ((m['trending'] as num?)?.toInt() ?? 0) == 1,
      createdAt: (m['created_at'] as num?)?.toInt() ?? 0,
    );
  }
}

class CartItem {
  final int? id;
  final int productId;
  final int size;
  final int color;
  final String colorName;
  final int qty;

  const CartItem({
    this.id,
    required this.productId,
    required this.size,
    required this.color,
    required this.colorName,
    required this.qty,
  });

  CartItem copyWith({int? id, int? size, int? qty, int? color, String? colorName}) =>
      CartItem(
        id: id ?? this.id,
        productId: productId,
        size: size ?? this.size,
        color: color ?? this.color,
        colorName: colorName ?? this.colorName,
        qty: qty ?? this.qty,
      );

  Map<String, dynamic> toMap() => {
        'product_id': productId,
        'size': size,
        'color': color,
        'color_name': colorName,
        'qty': qty,
      };

  factory CartItem.fromMap(Map<String, dynamic> m) => CartItem(
        id: m['id'] as int?,
        productId: (m['product_id'] as num).toInt(),
        size: (m['size'] as num?)?.toInt() ?? 0,
        color: (m['color'] as num?)?.toInt() ?? 0,
        colorName: (m['color_name'] ?? '').toString(),
        qty: (m['qty'] as num?)?.toInt() ?? 1,
      );
}

class OrderLine {
  final int productId;
  final String name;
  final String image;
  final int size;
  final String colorName;
  final int qty;
  final double price;

  const OrderLine({
    required this.productId,
    required this.name,
    required this.image,
    required this.size,
    required this.colorName,
    required this.qty,
    required this.price,
  });

  Map<String, dynamic> toJson() => {
        'pid': productId,
        'name': name,
        'image': image.startsWith('b64:') ? '' : image,
        'size': size,
        'color': colorName,
        'qty': qty,
        'price': price,
      };

  factory OrderLine.fromJson(Map<String, dynamic> j) => OrderLine(
        productId: (j['pid'] as num?)?.toInt() ?? 0,
        name: (j['name'] ?? '').toString(),
        image: (j['image'] ?? '').toString(),
        size: (j['size'] as num?)?.toInt() ?? 0,
        colorName: (j['color'] ?? '').toString(),
        qty: (j['qty'] as num?)?.toInt() ?? 1,
        price: (j['price'] as num?)?.toDouble() ?? 0,
      );
}

class ShopOrder {
  final int? id;
  final String code;
  final List<OrderLine> lines;
  final double subtotal;
  final double shipping;
  final double total;
  final String name;
  final String phone;
  final String address;
  final String payment;
  final String status;
  final int createdAt;

  const ShopOrder({
    this.id,
    required this.code,
    required this.lines,
    required this.subtotal,
    required this.shipping,
    required this.total,
    required this.name,
    required this.phone,
    required this.address,
    required this.payment,
    required this.status,
    required this.createdAt,
  });

  int get itemCount => lines.fold(0, (a, b) => a + b.qty);

  ShopOrder copyWith({String? status}) => ShopOrder(
        id: id,
        code: code,
        lines: lines,
        subtotal: subtotal,
        shipping: shipping,
        total: total,
        name: name,
        phone: phone,
        address: address,
        payment: payment,
        status: status ?? this.status,
        createdAt: createdAt,
      );

  Map<String, dynamic> toMap() => {
        'code': code,
        'items': jsonEncode(lines.map((e) => e.toJson()).toList()),
        'subtotal': subtotal,
        'shipping': shipping,
        'total': total,
        'name': name,
        'phone': phone,
        'address': address,
        'payment': payment,
        'status': status,
        'created_at': createdAt,
      };

  factory ShopOrder.fromMap(Map<String, dynamic> m) {
    List<OrderLine> lines = [];
    try {
      lines = (jsonDecode((m['items'] ?? '[]').toString()) as List)
          .map((e) => OrderLine.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {}
    return ShopOrder(
      id: m['id'] as int?,
      code: (m['code'] ?? '').toString(),
      lines: lines,
      subtotal: (m['subtotal'] as num?)?.toDouble() ?? 0,
      shipping: (m['shipping'] as num?)?.toDouble() ?? 0,
      total: (m['total'] as num?)?.toDouble() ?? 0,
      name: (m['name'] ?? '').toString(),
      phone: (m['phone'] ?? '').toString(),
      address: (m['address'] ?? '').toString(),
      payment: (m['payment'] ?? '').toString(),
      status: (m['status'] ?? 'Diproses').toString(),
      createdAt: (m['created_at'] as num?)?.toInt() ?? 0,
    );
  }
}

class AppNotification {
  final int? id;
  final String title;
  final String body;
  final int createdAt;
  final bool read;

  const AppNotification({
    this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.read = false,
  });

  Map<String, dynamic> toMap() => {
        'title': title,
        'body': body,
        'created_at': createdAt,
        'is_read': read ? 1 : 0,
      };

  factory AppNotification.fromMap(Map<String, dynamic> m) => AppNotification(
        id: m['id'] as int?,
        title: (m['title'] ?? '').toString(),
        body: (m['body'] ?? '').toString(),
        createdAt: (m['created_at'] as num?)?.toInt() ?? 0,
        read: ((m['is_read'] as num?)?.toInt() ?? 0) == 1,
      );
}

class ChatMessage {
  final int id;
  final String thread;
  final String buyerName;
  final String sender; // 'pembeli' | 'penjual'
  final String body;
  final int createdAt;
  final bool readBySeller;
  final bool readByBuyer;

  const ChatMessage({
    required this.id,
    required this.thread,
    required this.buyerName,
    required this.sender,
    required this.body,
    required this.createdAt,
    required this.readBySeller,
    required this.readByBuyer,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> m) => ChatMessage(
        id: (m['id'] as num?)?.toInt() ?? 0,
        thread: (m['thread'] ?? '').toString(),
        buyerName: (m['buyer_name'] ?? '').toString(),
        sender: (m['sender'] ?? 'pembeli').toString(),
        body: (m['body'] ?? '').toString(),
        createdAt: (m['created_at'] as num?)?.toInt() ?? 0,
        readBySeller: m['read_by_seller'] == true,
        readByBuyer: m['read_by_buyer'] == true,
      );
}

class ChatThread {
  final String thread;
  final String buyerName;
  final ChatMessage last;
  final int unread;
  const ChatThread(this.thread, this.buyerName, this.last, this.unread);
}

/// Satu titik perjalanan paket.
class TrackEvent {
  final int time;
  final String title;
  final String note;
  const TrackEvent(this.time, this.title, this.note);
}

/// Data pengiriman sebuah pesanan.
class Shipment {
  final int orderId;
  final String courier;
  final String resi;
  final List<TrackEvent> events;
  const Shipment(this.orderId, this.courier, this.resi, this.events);

  factory Shipment.fromMap(Map<String, dynamic> m) => Shipment(
        (m['order_id'] as num).toInt(),
        (m['courier'] ?? '').toString(),
        (m['resi'] ?? '').toString(),
        [
          for (final e in (m['events'] as List? ?? const []))
            TrackEvent(((e as Map)['t'] as num?)?.toInt() ?? 0,
                (e['title'] ?? '').toString(), (e['note'] ?? '').toString()),
        ],
      );
}
