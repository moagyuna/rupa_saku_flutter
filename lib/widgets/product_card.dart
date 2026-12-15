import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../logic/pricing.dart';
import '../models/models.dart';
import '../state/providers.dart';
import '../theme.dart';
import 'clay_animations.dart';
import '../screens/product_detail_screen.dart';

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
      return RepaintBoundary(
        child: Image.memory(
          product.imageBytes!,
          fit: BoxFit.cover,
          gaplessPlayback: true,
        ),
      );
    }

    final url = product.imageUrl;
    final placeholder = Container(
      color: context.rs.surface2,
      alignment: Alignment.center,
      child: Icon(Icons.pets,
          size: 48, color: context.cs.primary.withValues(alpha: .5)),
    );
    if (url.isEmpty) return placeholder;
    if (url.startsWith('assets/')) {
      return RepaintBoundary(
        child: Image.asset(
          url,
          fit: BoxFit.cover,
          cacheWidth: 420,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => placeholder,
        ),
      );
    }
    return RepaintBoundary(
      child: Image.network(
        url,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => placeholder,
      ),
    );
  }
}

void openProductDetails(BuildContext context, Product product) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ProductDetailScreen(productId: product.id),
    ),
  );
}

Future<void> showProductImageLightbox(
  BuildContext context,
  Product product,
) async {
  await showDialog<void>(
    context: context,
    useSafeArea: false,
    barrierColor: Colors.black87,
    builder: (dialogContext) {
      final size = MediaQuery.sizeOf(dialogContext);
      final padding = MediaQuery.paddingOf(dialogContext);
      final image = product.imageBytes != null
          ? Image.memory(
              product.imageBytes!,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.broken_image_outlined, color: Colors.white),
            )
          : product.imageUrl.startsWith('assets/')
              ? Image.asset(
                  product.imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white,
                  ),
                )
              : product.imageUrl.isNotEmpty
                  ? Image.network(
                      product.imageUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.broken_image_outlined,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.image_outlined, color: Colors.white);

      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: EdgeInsets.zero,
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 5,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: size.width - 32,
                      maxHeight: size.height - 64,
                    ),
                    child: image,
                  ),
                ),
              ),
              Positioned(
                top: (padding.top > 16 ? padding.top : 16) + 12,
                right: 16,
                child: Material(
                  color: Colors.white,
                  shape: const CircleBorder(),
                  elevation: 6,
                  child: IconButton(
                    tooltip: 'Tutup pratinjau',
                    onPressed: () => Navigator.pop(dialogContext),
                    icon: const Icon(Icons.close, size: 28),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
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
    final cartQty = ref
            .watch(cartProvider)
            .where((item) => item.productId == product.id)
            .firstOrNull
            ?.qty ??
        0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => openProductDetails(context, product),
      child: Card(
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
                      onTap: () => openProductDetails(context, product),
                      child: ProductImage(product),
                    ),
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Material(
                        color: Colors.black54,
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: 'Perbesar foto',
                          onPressed: () =>
                              showProductImageLightbox(context, product),
                          color: Colors.white,
                          icon: const Icon(Icons.zoom_in),
                        ),
                      ),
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
                        bg: context.cs.primary,
                        fg: context.cs.onPrimary,
                        small: true),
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
              Text(
                  showSold && product.sold > 0 ? 'Terjual ${product.sold}' : '',
                  style: TextStyle(fontSize: 12, color: rs.muted)),
              const Spacer(),
              // 5. Tombol selalu di dasar kartu
              SizedBox(
                width: double.infinity,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding:
                      EdgeInsets.symmetric(horizontal: cartQty > 0 ? 4 : 0),
                  decoration: BoxDecoration(
                    color: cartQty > 0
                        ? context.cs.surfaceContainerHighest
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: cartQty > 0
                        ? ClaySpringCard(
                            key: const ValueKey('cart-stepper'),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                IconButton(
                                  onPressed: () {
                                    ref
                                        .read(cartProvider.notifier)
                                        .change(product.id, -1);
                                    showClayToast(
                                        context, 'Jumlah keranjang diperbarui');
                                  },
                                  icon: const Icon(Icons.remove_circle_outline),
                                ),
                                Text('$cartQty',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800)),
                                IconButton(
                                  onPressed: () {
                                    ref
                                        .read(cartProvider.notifier)
                                        .change(product.id, 1);
                                    showClayToast(context,
                                        '${product.name} masuk keranjang');
                                  },
                                  icon: const Icon(Icons.add_circle_outline),
                                ),
                              ],
                            ),
                          )
                        : ClaySpringCard(
                            key: const ValueKey('cart-add'),
                            child: FilledButton.icon(
                              onPressed: out
                                  ? null
                                  : () {
                                      ref
                                          .read(cartProvider.notifier)
                                          .add(product);
                                      showClayToast(
                                        context,
                                        '${product.name} masuk keranjang',
                                      );
                                    },
                              icon: const Icon(Icons.shopping_bag_outlined,
                                  size: 18),
                              label: Text(out ? 'Stok habis' : 'Keranjang'),
                            ),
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
}

String _promoText(Promo p) => switch (p.type) {
      PromoType.percent => 'Diskon ${p.value}%',
      PromoType.nominal => 'Potong ${rupiah(p.value)}',
      PromoType.ongkir => 'Gratis ongkir',
    };

class _Chip extends StatelessWidget {
  const _Chip(this.text,
      {required this.bg, required this.fg, this.small = false});
  final String text;
  final Color bg, fg;
  final bool small;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(
            horizontal: small ? 10 : 12, vertical: small ? 3 : 5),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
        child: Text(text,
            style: TextStyle(
                color: fg,
                fontWeight: FontWeight.w800,
                fontSize: small ? 11.5 : 12.5)),
      );
}
