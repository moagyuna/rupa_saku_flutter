import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/seed.dart';
import '../logic/pricing.dart';
import '../models/models.dart';

// ---------------------------------------------------------------------------
// DATA TOKO. Sekarang memakai data contoh (seed). Untuk Firestore, ganti
// Provider ini menjadi StreamProvider yang membaca koleksi products, promos,
// shipping, dan dokumen settings/main.
// ---------------------------------------------------------------------------
final settingsProvider = Provider<StoreSettings>((_) => const StoreSettings());

final productsProvider = Provider<List<Product>>(
    (_) => seedProducts.where((p) => p.show).toList());

final promosProvider = Provider<List<Promo>>((_) => seedPromos);

final zonesProvider = Provider<List<ShippingZone>>(
    (_) => seedZones.where((z) => z.active).toList());

Product? productById(List<Product> all, String id) =>
    all.where((p) => p.id == id).firstOrNull;

// ---------------------------------------------------------------------------
// TEMA (terang / gelap / ikut sistem)
// ---------------------------------------------------------------------------
final themeModeProvider = StateProvider<ThemeMode>((_) => ThemeMode.system);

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
