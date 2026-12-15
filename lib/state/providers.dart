import 'dart:math';
import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/seed.dart';
import '../logic/pricing.dart';
import '../models/models.dart';
import 'display_image_storage.dart';
import 'app_storage.dart';

const _cartStorageKey = 'rupa_saku_cart';
const _ordersStorageKey = 'rupa_saku_orders';
const _productsStorageKey = 'rupa_saku_products';
const _promosStorageKey = 'rupa_saku_promos';
const _zonesStorageKey = 'rupa_saku_zones';
const _settingsStorageKey = 'rupa_saku_settings';

List<Map<String, dynamic>> _readMaps(String key) {
  final raw = readAppStorage(key);
  if (raw == null || raw.isEmpty) return const [];
  final value = jsonDecode(raw);
  return value is List
      ? value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : const [];
}

void persistStoreData(dynamic ref) {
  writeAppStorage(
    _settingsStorageKey,
    jsonEncode(ref.read(settingsProvider).toJson()),
  );
  writeAppStorage(
    _cartStorageKey,
    jsonEncode([
      for (final item in ref.read(cartProvider))
        {'productId': item.productId, 'qty': item.qty},
    ]),
  );
  writeAppStorage(
    _ordersStorageKey,
    jsonEncode([
      for (final order in ref.read(ordersProvider))
        {
          'id': order.id,
          'kind': order.kind,
          'name': order.name,
          'phone': order.phone,
          'status': order.status,
          'date': order.date,
          'summary': order.summary,
          'total': order.total,
          'subtotal': order.subtotal,
          'discount': order.discount,
          'shipping': order.shipping,
          'address': order.address,
          'province': order.province,
          'quote': order.quote,
          'loc': order.loc,
          'locAt': order.locAt,
          'dest': order.dest,
          'eta': order.eta,
          'log': [
            for (final entry in order.log)
              {'status': entry.status, 'loc': entry.loc, 'at': entry.at},
          ],
          'referenceImageBytes': order.referenceImageBytes == null
              ? null
              : base64Encode(order.referenceImageBytes!),
          'referenceImageAsset': order.referenceImageAsset,
          'promoCode': order.promoCode,
          'notes': order.notes,
          'courier': order.courier,
          'trackingNumber': order.trackingNumber,
        },
    ]),
  );
  writeAppStorage(
    _productsStorageKey,
    jsonEncode([
      for (final product in ref.read(allProductsProvider))
        {
          'id': product.id,
          'name': product.name,
          'cat': product.cat,
          'type': product.type.name,
          'price': product.price,
          'stock': product.stock,
          'imageUrl': product.imageUrl,
          'imageBytes': product.imageBytes == null
              ? null
              : base64Encode(product.imageBytes!),
          'show': product.show,
          'desc': product.desc,
          'sold': product.sold,
        },
    ]),
  );
  writeAppStorage(
    _promosStorageKey,
    jsonEncode([
      for (final promo in ref.read(promosProvider))
        {
          'code': promo.code,
          'type': promo.type.name,
          'value': promo.value,
          'minSpend': promo.minSpend,
          'active': promo.active,
          'expires': promo.expires?.toIso8601String(),
          'badgeProductIds': promo.badgeProductIds,
        },
    ]),
  );
  writeAppStorage(
    _zonesStorageKey,
    jsonEncode([
      for (final zone in ref.read(allZonesProvider))
        {
          'id': zone.id,
          'name': zone.name,
          'cost': zone.cost,
          'eta': zone.eta,
          'active': zone.active,
          'cityRates': zone.cityRates,
          'cities': zone.cities,
        },
    ]),
  );
}

void resetPersistedStore() {
  removeAppStorage(_cartStorageKey);
  removeAppStorage(_ordersStorageKey);
  removeAppStorage(_productsStorageKey);
  removeAppStorage(_promosStorageKey);
  removeAppStorage(_zonesStorageKey);
  removeAppStorage(_settingsStorageKey);
}

// ---------------------------------------------------------------------------
// DATA TOKO. Sekarang memakai data contoh (seed). Untuk Firestore, ganti
// Provider ini menjadi StreamProvider yang membaca koleksi products, promos,
// shipping, dan dokumen settings/main.
// ---------------------------------------------------------------------------
final settingsProvider = StateProvider<StoreSettings>((_) {
  final raw = readAppStorage(_settingsStorageKey);
  if (raw == null || raw.isEmpty) return const StoreSettings();
  try {
    return StoreSettings.fromJson(Map<String, dynamic>.from(jsonDecode(raw)));
  } catch (_) {
    return const StoreSettings();
  }
});

final allProductsProvider = StateProvider<List<Product>>((_) {
  final maps = _readMaps(_productsStorageKey);
  return maps.isEmpty
      ? List.of(seedProducts)
      : [
          for (final map in maps)
            Product(
              id: map['id'] ?? '',
              name: map['name'] ?? '',
              cat: map['cat'] ?? '',
              type: map['type'] == 'custom'
                  ? ProductType.custom
                  : ProductType.ready,
              price: (map['price'] as num?)?.toInt(),
              stock: (map['stock'] as num?)?.toInt(),
              imageUrl: map['imageUrl'] ?? '',
              imageBytes: map['imageBytes'] == null
                  ? null
                  : Uint8List.fromList(
                      base64Decode(map['imageBytes'] as String)),
              show: map['show'] ?? true,
              desc: map['desc'] ?? '',
              sold: (map['sold'] as num?)?.toInt() ?? 0,
            ),
        ];
});

final productsProvider = Provider<List<Product>>(
    (ref) => ref.watch(allProductsProvider).where((p) => p.show).toList());

final promosProvider = StateProvider<List<Promo>>((_) {
  final maps = _readMaps(_promosStorageKey);
  return maps.isEmpty
      ? List.of(seedPromos)
      : [
          for (final map in maps)
            Promo(
              code: map['code'] ?? '',
              type: PromoType.values.firstWhere(
                (e) => e.name == map['type'],
                orElse: () => PromoType.percent,
              ),
              value: (map['value'] as num?)?.toInt() ?? 0,
              minSpend: (map['minSpend'] as num?)?.toInt() ?? 0,
              active: map['active'] ?? true,
              expires: map['expires'] == null
                  ? null
                  : DateTime.tryParse(map['expires'] as String),
              badgeProductIds:
                  List<String>.from(map['badgeProductIds'] ?? const []),
            ),
        ];
});

final allZonesProvider = StateProvider<List<ShippingZone>>((_) {
  final maps = _readMaps(_zonesStorageKey);
  return maps.isEmpty
      ? List.of(seedZones)
      : [
          for (final map in maps)
            ShippingZone(
              id: map['id'] ?? '',
              name: map['name'] ?? '',
              cost: (map['cost'] as num?)?.toInt() ?? 0,
              eta: map['eta'] ?? '',
              active: map['active'] ?? true,
              cityRates: Map<String, int>.from(
                (map['cityRates'] as Map? ?? const {}).map(
                  (key, value) =>
                      MapEntry(key as String, (value as num).toInt()),
                ),
              ),
              cities: List<String>.from(map['cities'] ?? const []),
            ),
        ];
});

final zonesProvider = Provider<List<ShippingZone>>(
    (ref) => ref.watch(allZonesProvider).where((z) => z.active).toList());

Product? productById(List<Product> all, String id) =>
    all.where((p) => p.id == id).firstOrNull;

// ---------------------------------------------------------------------------
// TEMA (terang / gelap / ikut sistem)
// ---------------------------------------------------------------------------
final themeModeProvider = StateProvider<ThemeMode>((_) => ThemeMode.system);
final pawTrailProvider = StateProvider<bool>((_) => true);
const displayImageAssets = <String, String>{
  'logo': 'assets/images/logo.png',
  'hero1': 'assets/images/strap_anabul.jpg',
  'hero2': 'assets/images/ghibli.jpg',
  'hero3': 'assets/images/himmel_hero.jpg',
  'cat0': 'assets/images/strap_anabul.jpg',
  'cat1': 'assets/images/himmel_hero.jpg',
  'cat2': 'assets/images/kucing_merah.jpg',
  'cat3': 'assets/images/bagcharm.jpg',
};
final displayImagesProvider = StateProvider<Map<String, Uint8List>>(
  (_) => loadDisplayImages(),
);

// ---------------------------------------------------------------------------
// KERANJANG
// ---------------------------------------------------------------------------
class CartNotifier extends Notifier<List<CartItem>> {
  @override
  List<CartItem> build() {
    final maps = _readMaps(_cartStorageKey);
    return [
      for (final map in maps)
        CartItem(map['productId'] as String, (map['qty'] as num).toInt()),
    ];
  }

  void add(Product p) {
    if (p.outOfStock) return;
    final i = state.indexWhere((x) => x.productId == p.id);
    if (i < 0) {
      state = [...state, CartItem(p.id, 1)];
    } else {
      _setQty(p.id, state[i].qty + 1);
    }
    persistStoreData(ref);
  }

  void change(String id, int delta) {
    final i = state.indexWhere((x) => x.productId == id);
    if (i >= 0) _setQty(id, state[i].qty + delta);
    persistStoreData(ref);
  }

  void remove(String id) {
    state = state.where((x) => x.productId != id).toList();
    persistStoreData(ref);
  }

  void removeItems(Iterable<String> productIds) {
    final idSet = productIds.toSet();
    if (idSet.isEmpty) return;
    state = state.where((item) => !idSet.contains(item.productId)).toList();
    persistStoreData(ref);
  }

  void clear() {
    state = const [];
    persistStoreData(ref);
  }

  void _setQty(String id, int qty) {
    final p = productById(ref.read(allProductsProvider), id);
    // Produk ready tidak boleh melebihi stok.
    final max = (p != null && p.isReady) ? (p.stock ?? 0) : 99;
    final q = qty.clamp(0, max);
    state = q == 0
        ? state.where((x) => x.productId != id).toList()
        : [for (final x in state) x.productId == id ? x.copyWith(qty: q) : x];
  }
}

final cartProvider =
    NotifierProvider<CartNotifier, List<CartItem>>(CartNotifier.new);

final cartCountProvider = Provider<int>(
    (ref) => ref.watch(cartProvider).fold(0, (s, i) => s + i.qty));

// Pilihan di halaman keranjang
final promoCodeProvider = StateProvider<String>((_) => '');
final zoneIdProvider = StateProvider<String?>((_) => null);
final cityProvider = StateProvider<String?>((_) => null);

/// Total keranjang (setara calc() di HTML).
final cartTotalsProvider = Provider<CartTotals>((ref) {
  final items = ref.watch(cartProvider);
  final products = ref.watch(allProductsProvider);
  final subtotal = items.fold<int>(0, (s, i) {
    final p = productById(products, i.productId);
    return s + (p?.price ?? 0) * i.qty;
  });
  final zoneId = ref.watch(zoneIdProvider);
  final zone =
      ref.watch(zonesProvider).where((z) => z.id == zoneId).firstOrNull;
  return calcCart(
    subtotal: subtotal,
    zone: zone,
    city: ref.watch(cityProvider),
    promoCode: ref.watch(promoCodeProvider),
    promos: ref.watch(promosProvider),
    freeShipMin: ref.watch(settingsProvider).freeShipMin,
  );
});

// ---------------------------------------------------------------------------
// PESANAN LOKAL (untuk Lacak Pesanan & Pesan Custom sebelum Firestore)
// ---------------------------------------------------------------------------
class OrderLogEntry {
  const OrderLogEntry(
      {required this.status, required this.loc, required this.at});
  final String status, loc, at;
}

class LocalOrder {
  const LocalOrder({
    required this.id,
    required this.kind,
    required this.name,
    required this.phone,
    required this.status,
    required this.date,
    required this.summary,
    required this.total,
    this.subtotal = 0,
    this.discount = 0,
    this.shipping = 0,
    this.address = '',
    this.province = '',
    this.quote,
    this.loc = '',
    this.locAt = '',
    this.dest = '',
    this.eta = '',
    this.log = const [],
    this.referenceImageBytes,
    this.referenceImageAsset,
    this.promoCode,
    this.notes,
    this.courier,
    this.trackingNumber,
  });

  final String id,
      kind,
      name,
      phone,
      status,
      date,
      summary,
      loc,
      locAt,
      dest,
      eta;
  final int total;
  final int subtotal, discount, shipping;
  final int? quote;
  final List<OrderLogEntry> log;
  final Uint8List? referenceImageBytes;
  final String? referenceImageAsset;
  final String? promoCode;
  final String? notes;
  final String address;
  final String province;
  final String? courier, trackingNumber;
}

String generateOrderId() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final rng = Random();
  return 'RS-${List.generate(5, (_) => chars[rng.nextInt(chars.length)]).join()}';
}

const _seedOrders = <LocalOrder>[
  LocalOrder(
    id: 'RS-1001',
    kind: 'katalog',
    name: 'Anisa',
    phone: '0812-1111-2222',
    status: 'Baru',
    date: '7 Des 2026',
    summary: 'Strap HP Anabul ×2',
    total: 38000,
    dest: 'Banjarmasin, Kalimantan Selatan',
    eta: '1-2 hari',
  ),
  LocalOrder(
    id: 'RS-1002',
    kind: 'katalog',
    name: 'Dimas',
    phone: '0813-3333-4444',
    status: 'Dikerjakan',
    date: '6 Des 2026',
    summary: 'Anabul Bag Charm ×1, Little Fishies Strapphone ×1',
    total: 46700,
    promoCode: 'PAWSOME10',
    dest: 'Banjarbaru, Kalimantan Selatan',
    eta: '1-2 hari',
    loc: 'Sedang dikerjakan oleh Rupa Saku Clay, Kalimantan Selatan',
    locAt: '7 Des, 09.30',
    log: [
      OrderLogEntry(
          status: 'Baru',
          loc: 'Pesanan diterima Rupa Saku Clay',
          at: '6 Des, 10.15'),
      OrderLogEntry(
          status: 'Dikonfirmasi',
          loc: 'Pesanan dikonfirmasi admin, menunggu dikerjakan',
          at: '6 Des, 11.00'),
      OrderLogEntry(
          status: 'Dikerjakan',
          loc: 'Sedang dikerjakan oleh Rupa Saku Clay, Kalimantan Selatan',
          at: '7 Des, 09.30'),
    ],
  ),
  LocalOrder(
    id: 'RS-1003',
    kind: 'katalog',
    name: 'Putri',
    phone: '0821-5555-6666',
    status: 'Selesai',
    date: '3 Des 2026',
    summary: 'Ghibli Edition Strap ×2',
    total: 65000,
    dest: 'DKI Jakarta, Jakarta Selatan',
    eta: '3-5 hari',
    loc: 'Paket sampai di tujuan: DKI Jakarta, Jakarta Selatan',
    locAt: '7 Des, 14.05',
    log: [
      OrderLogEntry(
          status: 'Baru',
          loc: 'Pesanan diterima Rupa Saku Clay',
          at: '3 Des, 08.40'),
      OrderLogEntry(
          status: 'Dikonfirmasi',
          loc: 'Pesanan dikonfirmasi admin, menunggu dikerjakan',
          at: '3 Des, 09.10'),
      OrderLogEntry(
          status: 'Dikerjakan',
          loc: 'Sedang dikerjakan oleh Rupa Saku Clay, Kalimantan Selatan',
          at: '4 Des, 13.00'),
      OrderLogEntry(
          status: 'Dikirim',
          loc: 'Paket diserahkan ke kurir di Kalimantan Selatan',
          at: '5 Des, 10.20'),
      OrderLogEntry(
          status: 'Dikirim',
          loc: 'Transit di Hub Banjarmasin',
          at: '5 Des, 18.45'),
      OrderLogEntry(
          status: 'Selesai',
          loc: 'Paket sampai di tujuan: DKI Jakarta, Jakarta Selatan',
          at: '7 Des, 14.05'),
    ],
  ),
  LocalOrder(
    id: 'RS-1004',
    kind: 'custom',
    name: 'Rani',
    phone: '0857-7777-8888',
    status: 'Baru',
    date: '7 Des 2026',
    summary:
        'Ganci: Chibi karakter OC saya, rambut biru, baju putih. Ukuran sekitar 5 cm.',
    total: 0,
    quote: null,
    referenceImageAsset: 'assets/images/himmel_hero.jpg',
  ),
];

class OrdersNotifier extends Notifier<List<LocalOrder>> {
  @override
  List<LocalOrder> build() {
    final maps = _readMaps(_ordersStorageKey);
    if (maps.isEmpty) return _seedOrders;
    return [
      for (final map in maps)
        LocalOrder(
          id: map['id'] ?? '',
          kind: map['kind'] ?? 'katalog',
          name: map['name'] ?? '',
          phone: map['phone'] ?? '',
          status: map['status'] ?? 'Baru',
          date: map['date'] ?? '',
          summary: map['summary'] ?? '',
          total: (map['total'] as num?)?.toInt() ?? 0,
          subtotal: (map['subtotal'] as num?)?.toInt() ?? 0,
          discount: (map['discount'] as num?)?.toInt() ?? 0,
          shipping: (map['shipping'] as num?)?.toInt() ?? 0,
          address: map['address'] ?? '',
          province: map['province'] ?? '',
          quote: (map['quote'] as num?)?.toInt(),
          loc: map['loc'] ?? '',
          locAt: map['locAt'] ?? '',
          dest: map['dest'] ?? '',
          eta: map['eta'] ?? '',
          log: [
            for (final log in (map['log'] as List? ?? const []))
              OrderLogEntry(
                status: (log as Map)['status'] ?? '',
                loc: log['loc'] ?? '',
                at: log['at'] ?? '',
              ),
          ],
          referenceImageBytes: map['referenceImageBytes'] == null
              ? null
              : Uint8List.fromList(
                  base64Decode(map['referenceImageBytes'] as String)),
          referenceImageAsset: map['referenceImageAsset'],
          promoCode: map['promoCode'],
          notes: map['notes'],
          courier: map['courier'],
          trackingNumber: map['trackingNumber'],
        ),
    ];
  }

  void add(LocalOrder order) {
    state = [...state, order];
    persistStoreData(ref);
  }

  void updateStatus(
    String id,
    String status, {
    String? courier,
    String? trackingNumber,
  }) {
    state = [
      for (final order in state)
        if (order.id == id)
          LocalOrder(
            id: order.id,
            kind: order.kind,
            name: order.name,
            phone: order.phone,
            status: status,
            date: order.date,
            summary: order.summary,
            total: order.total,
            subtotal: order.subtotal,
            discount: order.discount,
            shipping: order.shipping,
            address: order.address,
            province: order.province,
            quote: order.quote,
            dest: order.dest,
            eta: order.eta,
            loc: 'Status diperbarui ke $status',
            locAt: 'Baru saja',
            log: [
              ...order.log,
              OrderLogEntry(
                status: status,
                loc: 'Status diperbarui ke $status',
                at: 'Baru saja',
              ),
            ],
            referenceImageBytes: order.referenceImageBytes,
            referenceImageAsset: order.referenceImageAsset,
            promoCode: order.promoCode,
            notes: order.notes,
            courier: courier ?? order.courier,
            trackingNumber: trackingNumber ?? order.trackingNumber,
          )
        else
          order,
    ];
    persistStoreData(ref);
  }

  void updateQuote(String id, int price) {
    state = [
      for (final order in state)
        if (order.id == id)
          LocalOrder(
            id: order.id,
            kind: order.kind,
            name: order.name,
            phone: order.phone,
            status: order.status,
            date: order.date,
            summary: order.summary,
            total: price,
            subtotal: order.subtotal,
            discount: order.discount,
            shipping: order.shipping,
            address: order.address,
            province: order.province,
            quote: price,
            loc: 'Harga penawaran: ${rupiah(price)}',
            locAt: 'Baru saja',
            dest: order.dest,
            eta: order.eta,
            log: order.log,
            referenceImageBytes: order.referenceImageBytes,
            referenceImageAsset: order.referenceImageAsset,
            promoCode: order.promoCode,
            notes: order.notes,
            courier: order.courier,
            trackingNumber: order.trackingNumber,
          )
        else
          order,
    ];
    persistStoreData(ref);
  }

  LocalOrder? findById(String id) {
    final q = id.trim().toUpperCase();
    return state.where((o) => o.id.toUpperCase() == q).firstOrNull;
  }
}

final ordersProvider =
    NotifierProvider<OrdersNotifier, List<LocalOrder>>(OrdersNotifier.new);
