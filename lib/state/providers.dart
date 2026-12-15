import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/seed.dart';
import '../logic/pricing.dart';
import '../models/models.dart';
import 'display_image_storage.dart';

// ---------------------------------------------------------------------------
// DATA TOKO. Sekarang memakai data contoh (seed). Untuk Firestore, ganti
// Provider ini menjadi StreamProvider yang membaca koleksi products, promos,
// shipping, dan dokumen settings/main.
// ---------------------------------------------------------------------------
final settingsProvider =
    StateProvider<StoreSettings>((_) => const StoreSettings());

final allProductsProvider =
    StateProvider<List<Product>>((_) => List.of(seedProducts));

final productsProvider = Provider<List<Product>>(
    (ref) => ref.watch(allProductsProvider).where((p) => p.show).toList());

final promosProvider = StateProvider<List<Promo>>((_) => List.of(seedPromos));

final allZonesProvider =
    StateProvider<List<ShippingZone>>((_) => List.of(seedZones));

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
  List<CartItem> build() => const [];

  void add(Product p) {
    if (p.outOfStock) return;
    final i = state.indexWhere((x) => x.productId == p.id);
    if (i < 0) {
      state = [...state, CartItem(p.id, 1)];
    } else {
      _setQty(p.id, state[i].qty + 1);
    }
  }

  void change(String id, int delta) {
    final i = state.indexWhere((x) => x.productId == id);
    if (i >= 0) _setQty(id, state[i].qty + delta);
  }

  void remove(String id) =>
      state = state.where((x) => x.productId != id).toList();

  void clear() => state = const [];

  void _setQty(String id, int qty) {
    final p = productById(ref.read(productsProvider), id);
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
  final products = ref.watch(productsProvider);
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
    this.quote,
    this.loc = '',
    this.locAt = '',
    this.dest = '',
    this.eta = '',
    this.log = const [],
    this.referenceImageBytes,
    this.referenceImageAsset,
    this.promoCode,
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
  final int? quote;
  final List<OrderLogEntry> log;
  final Uint8List? referenceImageBytes;
  final String? referenceImageAsset;
  final String? promoCode;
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
  List<LocalOrder> build() => _seedOrders;

  void add(LocalOrder order) => state = [...state, order];

  void updateStatus(String id, String status) {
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
          )
        else
          order,
    ];
  }

  LocalOrder? findById(String id) {
    final q = id.trim().toUpperCase();
    return state.where((o) => o.id.toUpperCase() == q).firstOrNull;
  }
}

final ordersProvider =
    NotifierProvider<OrdersNotifier, List<LocalOrder>>(OrdersNotifier.new);
