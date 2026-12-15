import 'dart:typed_data';

enum ProductType { ready, custom }

enum PromoType { percent, nominal, ongkir }

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.cat,
    required this.type,
    required this.price,
    this.stock,
    this.imageUrl = '',
    this.imageBytes,
    this.show = true,
    this.desc = '',
    this.sold = 0,
  });

  final String id, name, cat, imageUrl, desc;
  final Uint8List? imageBytes;
  final ProductType type;
  final int? price; // null = "Tanya via WA"
  final int? stock; // null untuk custom
  final bool show;
  final int sold;

  bool get isReady => type == ProductType.ready;
  bool get outOfStock => isReady && (stock ?? 0) <= 0;

  factory Product.fromMap(String id, Map<String, dynamic> m) => Product(
        id: id,
        name: m['name'] ?? '',
        cat: m['cat'] ?? '',
        type: m['type'] == 'custom' ? ProductType.custom : ProductType.ready,
        price: (m['price'] as num?)?.toInt(),
        stock: (m['stock'] as num?)?.toInt(),
        imageUrl: m['img'] ?? '',
        show: m['show'] ?? true,
        desc: m['desc'] ?? '',
        sold: (m['sold'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'cat': cat,
        'type': type.name,
        'price': price,
        'stock': stock,
        'img': imageUrl,
        'show': show,
        'desc': desc,
        'sold': sold,
      };
}

class Promo {
  const Promo({
    required this.code,
    required this.type,
    required this.value,
    this.minSpend = 0,
    this.active = true,
    this.expires, // null = tanpa batas
    this.badgeProductIds = const [],
  });

  final String code;
  final PromoType type;
  final int value;
  final int minSpend;
  final bool active;
  final DateTime? expires;
  final List<String> badgeProductIds;

  factory Promo.fromMap(Map<String, dynamic> m) => Promo(
        code: m['code'] ?? '',
        type: PromoType.values.firstWhere((t) => t.name == m['type'],
            orElse: () => PromoType.percent),
        value: (m['value'] as num?)?.toInt() ?? 0,
        minSpend: (m['minSpend'] as num?)?.toInt() ?? 0,
        active: m['active'] ?? true,
        expires: (m['expires'] as String?)?.isNotEmpty == true
            ? DateTime.tryParse(m['expires'])
            : null,
        badgeProductIds: List<String>.from(m['badge'] ?? const []),
      );
}

class ShippingZone {
  const ShippingZone({
    required this.id,
    required this.name,
    required this.cost,
    this.eta = '',
    this.active = true,
    this.cityRates = const {},
    this.cities = const [],
  });

  final String id, name, eta;
  final int cost;
  final bool active;
  final Map<String, int> cityRates; // tarif khusus per kota
  final List<String> cities;

  int costFor(String? city) {
    if (city == null) return cost;
    final normalizedCity = city.trim().toLowerCase();
    for (final entry in cityRates.entries) {
      if (entry.key.trim().toLowerCase() == normalizedCity) {
        return entry.value;
      }
    }
    return cost;
  }
}

class StoreSettings {
  const StoreSettings({
    this.shop = 'Rupa Saku Clay',
    this.slogan = 'made with love & a lil bit of chaos',
    this.heroSub =
        'Keychains, hippers & cute things, 100% homemade clay from scratch. '
            'Bisa custom jadi karakter favoritmu!',
    this.announce = 'Ready: Feed / SG  ·  Custom order via DM / WhatsApp',
    this.wa = '6287749441279',
    this.email = 'rupasakuclay@gmail.com',
    this.freeShipMin = 100000,
    this.showAnnouncementBar = true,
  });

  final String shop, slogan, heroSub, announce, wa, email;
  final int freeShipMin; // 0 = nonaktif
  final bool showAnnouncementBar;

  Map<String, dynamic> toJson() => {
        'shop': shop,
        'slogan': slogan,
        'heroSub': heroSub,
        'announce': announce,
        'wa': wa,
        'email': email,
        'freeShipMin': freeShipMin,
        'showAnnouncementBar': showAnnouncementBar,
      };

  factory StoreSettings.fromJson(Map<String, dynamic> json) => StoreSettings(
        shop: json['shop'] ?? 'Rupa Saku Clay',
        slogan: json['slogan'] ?? 'made with love & a lil bit of chaos',
        heroSub: json['heroSub'] ??
            'Keychains, hippers & cute things, 100% homemade clay from scratch. '
                'Bisa custom jadi karakter favoritmu!',
        announce: json['announce'] ??
            'Ready: Feed / SG  ·  Custom order via DM / WhatsApp',
        wa: json['wa'] ?? '6287749441279',
        email: json['email'] ?? 'rupasakuclay@gmail.com',
        freeShipMin: (json['freeShipMin'] as num?)?.toInt() ?? 100000,
        showAnnouncementBar: json['showAnnouncementBar'] ?? true,
      );
}

class CartItem {
  const CartItem(this.productId, this.qty);
  final String productId;
  final int qty;
  CartItem copyWith({int? qty}) => CartItem(productId, qty ?? this.qty);
}
