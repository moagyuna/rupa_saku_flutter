import 'package:intl/intl.dart';
import '../models/models.dart';

/// Setara fungsi fmt() di HTML: "Rp 20.000" atau "Tanya via WA".
String rupiah(int? n) => n == null
    ? 'Tanya via WA'
    : 'Rp ${NumberFormat.decimalPattern('id_ID').format(n)}';

class PromoCheck {
  const PromoCheck.ok(this.promo) : error = null;
  const PromoCheck.err(this.error) : promo = null;
  final Promo? promo;
  final String? error;
}

/// Setara checkPromo() di HTML.
PromoCheck checkPromo(String input, int subtotal, List<Promo> promos,
    {DateTime? now}) {
  final code = input.trim().toUpperCase();
  final today = now ?? DateTime.now();
  final p = promos.where((x) => x.code == code).firstOrNull;
  if (p == null || !p.active) {
    return const PromoCheck.err('Kode promo tidak ditemukan');
  }
  if (p.expires != null &&
      DateTime(today.year, today.month, today.day).isAfter(p.expires!)) {
    return const PromoCheck.err('Kode promo sudah kedaluwarsa');
  }
  if (subtotal < p.minSpend) {
    return PromoCheck.err('Minimal belanja ${rupiah(p.minSpend)}');
  }
  return PromoCheck.ok(p);
}

class CartTotals {
  const CartTotals({
    required this.subtotal,
    required this.shipping,
    required this.discount,
    required this.promo,
    required this.promoError,
    required this.freeShipping,
  });
  final int subtotal, shipping, discount;
  final Promo? promo;
  final String? promoError;
  final bool freeShipping;
  int get total => (subtotal - discount + shipping).clamp(0, 1 << 31);
}

/// Setara calc() di HTML: subtotal, ongkir (per provinsi / kota), gratis
/// ongkir karena minimal belanja atau kode promo, dan diskon.
CartTotals calcCart({
  required int subtotal,
  required ShippingZone? zone,
  required String? city,
  required String promoCode,
  required List<Promo> promos,
  required int freeShipMin,
}) {
  var ship = zone?.costFor(city) ?? 0;
  var free = false;
  if (zone != null && freeShipMin > 0 && subtotal >= freeShipMin) {
    ship = 0;
    free = true;
  }

  var disc = 0;
  Promo? promo;
  String? err;
  if (promoCode.trim().isNotEmpty) {
    final r = checkPromo(promoCode, subtotal, promos);
    if (r.error != null) {
      err = r.error;
    } else {
      promo = r.promo;
      switch (promo!.type) {
        case PromoType.percent:
          disc = (subtotal * promo.value / 100).round();
        case PromoType.nominal:
          disc = promo.value > subtotal ? subtotal : promo.value;
        case PromoType.ongkir:
          ship = 0;
          free = true;
      }
    }
  }
  return CartTotals(
    subtotal: subtotal,
    shipping: ship,
    discount: disc,
    promo: promo,
    promoError: err,
    freeShipping: free,
  );
}
