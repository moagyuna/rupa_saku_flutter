import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../logic/pricing.dart';
import '../models/models.dart';
import '../state/providers.dart';
import '../theme.dart';

/// Tinggi kartu dibuat tetap (mainAxisExtent di grid) supaya semua kartu
/// sama rata, apa pun panjang teksnya. Bagian teks diberi ruang tetap.
const double kProductCardHeight = 392;

SliverGridDelegate productGridDelegate() =>
    const SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 250,
      mainAxisExtent: kProductCardHeight,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
    );

class ProductImage extends StatelessWidget {
  const ProductImage(this.product, {super.key});
  final Product product;

  @override
  Widget build(BuildContext context) {
    if (product.imageBytes != null) {
      return Image.memory(product.imageBytes!, fit: BoxFit.cover);
    }
    final url = product.imageUrl;
    final placeholder = Container(
      color: context.rs.surface2,
      alignment: Alignment.center,
      child: Icon(Icons.pets, size: 48, color: context.cs.primary.withValues(alpha: .5)),
    );
    if (url.isEmpty) return placeholder;
    if (url.startsWith('assets/')) {
      return Image.asset(url,
          fit: BoxFit.cover, errorBuilder: (_, __, ___) => placeholder);
    }
    return Image.network(url,
        fit: BoxFit.cover, errorBuilder: (_, __, ___) => placeholder);
  }
}

class ProductCard extends ConsumerWidget {
  const ProductCard(this.product, {super.key, this.showSold = false});
  final Product product;
  final bool showSold;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rs = context.rs;
    final promos = ref
        .watch(promosProvider)
        .where((x) => x.active && x.badgeProductIds.contains(product.id))
        .take(2)
        .toList();
    final out = product.outOfStock;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Gambar (tetap)
            AspectRatio(
              aspectRatio: 1 / 1.05,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(fit: StackFit.expand, children: [
                  InkWell(
                    onTap: () => context.go('/produk/${product.id}'),
                    child: ProductImage(product),
                  ),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: _Chip(
                      product.isReady ? (out ? 'Habis' : 'Ready') : 'Custom',
                      bg: product.isReady ? rs.mintSoft : rs.purpleSoft,
                      fg: product.isReady ? rs.greenInk : rs.purpleInk,
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 8),
            // 2. Lencana promo (ruang tetap 2 baris)
            SizedBox(
              height: 40,
              child: Wrap(spacing: 4, runSpacing: 4, children: [
                for (final pr in promos)
                  _Chip('${pr.code} · ${_promoText(pr)}',
                      bg: context.cs.primary, fg: context.cs.onPrimary, small: true),
              ]),
            ),
            // 3. Nama (maks 2 baris, ruang tetap)
            SizedBox(
              height: 40,
              child: Text(product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            // 4. Harga + terjual
            Text(rupiah(product.price),
                style: TextStyle(
                    fontWeight: FontWeight.w800, color: rs.purpleInk)),
            Text(showSold && product.sold > 0 ? 'Terjual ${product.sold}' : '',
                style: TextStyle(fontSize: 12, color: rs.muted)),
            const Spacer(),
            // 5. Tombol selalu di dasar kartu
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: out
                    ? null
                    : () {
                        ref.read(cartProvider.notifier).add(product);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text('${product.name} masuk keranjang'),
                              duration: const Duration(seconds: 2)),
                        );
                      },
                icon: const Icon(Icons.add, size: 18),
                label: Text(out ? 'Stok habis' : 'Keranjang'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _promoText(Promo p) => switch (p.type) {
      PromoType.percent => 'Diskon ${p.value}%',
      PromoType.nominal => 'Potong ${rupiah(p.value)}',
      PromoType.ongkir => 'Gratis ongkir',
    };

class _Chip extends StatelessWidget {
  const _Chip(this.text, {required this.bg, required this.fg, this.small = false});
  final String text;
  final Color bg, fg;
  final bool small;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: small ? 10 : 12, vertical: small ? 3 : 5),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
        child: Text(text,
            style: TextStyle(
                color: fg, fontWeight: FontWeight.w800, fontSize: small ? 11.5 : 12.5)),
      );
}
