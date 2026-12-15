import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../logic/pricing.dart';
import '../models/models.dart';
import '../state/providers.dart';
import '../theme.dart';
import '../widgets/product_card.dart';
import '../widgets/responsive.dart';
import '../widgets/clay_animations.dart';
import 'home_screen.dart' show openWhatsApp;

class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({super.key, required this.productId});
  final String productId;

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int _qty = 1;
  final _notes = TextEditingController();

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    final promos = ref.watch(promosProvider);
    final settings = ref.watch(settingsProvider);
    final p = productById(products, widget.productId);

    if (p == null || !p.show) {
      return PageWrap(
        vertical: 40,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Produk tidak tersedia.'),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => context.go('/katalog'),
            child: const Text('Kembali ke katalog'),
          ),
        ]),
      );
    }

    final out = p.outOfStock;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final pPromos = promos
        .where((x) =>
            x.active &&
            (x.expires == null || !x.expires!.isBefore(today)) &&
            x.badgeProductIds.contains(p.id))
        .toList();
    final wide = isWide(context);

    final image = InkWell(
      onTap: () => showProductImageLightbox(context, p),
      borderRadius: BorderRadius.circular(24),
      child: AspectRatio(
        aspectRatio: 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: ProductImage(p),
        ),
      ),
    );

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: p.type == ProductType.ready
                ? (out ? context.cs.errorContainer : context.rs.mintSoft)
                : context.rs.purpleSoft,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            p.type == ProductType.ready
                ? (out ? 'Stok habis' : 'Ready · stok ${p.stock}')
                : 'Custom · dibuat sesuai pesanan',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: p.type == ProductType.ready
                  ? (out ? context.cs.onErrorContainer : context.rs.greenInk)
                  : context.rs.purpleInk,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(p.name, style: Theme.of(context).textTheme.displaySmall),
        const SizedBox(height: 8),
        Text(
          rupiah(p.price),
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(color: context.rs.purpleInk),
        ),
        if (pPromos.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final x in pPromos)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: context.rs.purpleSoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  _promoBadgeText(x),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: context.rs.purpleInk,
                  ),
                ),
              ),
          ]),
        ],
        const SizedBox(height: 14),
        Text(p.desc, style: TextStyle(color: context.rs.muted, height: 1.5)),
        const SizedBox(height: 20),
        Row(children: [
          IconButton.outlined(
            onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
            icon: const Icon(Icons.remove),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('$_qty', style: Theme.of(context).textTheme.titleLarge),
          ),
          IconButton.outlined(
            onPressed: () => setState(() => _qty++),
            icon: const Icon(Icons.add),
          ),
        ]),
        const SizedBox(height: 18),
        TextField(
          controller: _notes,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Catatan / Request Warna & Karakter',
            hintText: 'Contoh: warna pastel pink, tambah lonceng...',
          ),
        ),
        const SizedBox(height: 18),
        Wrap(spacing: 12, runSpacing: 12, children: [
          ClaySpringCard(
            child: FilledButton.icon(
              onPressed: out
                  ? null
                  : () {
                      for (var i = 0; i < _qty; i++) {
                        ref.read(cartProvider.notifier).add(p);
                      }
                      showClayToast(context, '${p.name} masuk keranjang');
                    },
              icon: const Icon(Icons.shopping_bag_outlined, size: 18),
              label: const Text('Tambah ke Keranjang'),
            ),
          ),
          OutlinedButton.icon(
            onPressed: () {
              final noteText = _notes.text.trim();
              final msg = 'Halo Rupa Saku, saya mau pesan: ${p.name} x$_qty'
                  '${noteText.isNotEmpty ? ' (Catatan: $noteText)' : ''}';
              openWhatsApp(normalizeWaNumber(settings.wa), msg);
            },
            icon: const Icon(Icons.chat_bubble_outline, size: 18),
            label: const Text('Pesan via WhatsApp'),
          ),
        ]),
      ],
    );

    return PageWrap(
      vertical: 24,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        OutlinedButton.icon(
          onPressed: () => context.go('/katalog'),
          icon: const Icon(Icons.arrow_back, size: 18),
          label: const Text('Katalog'),
        ),
        const SizedBox(height: 20),
        if (wide)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              flex: 5,
              child: Hero(tag: 'product-${p.id}', child: image),
            ),
            const SizedBox(width: 28),
            Expanded(flex: 6, child: info),
          ])
        else ...[
          Hero(tag: 'product-${p.id}', child: image),
          const SizedBox(height: 20),
          info,
        ],
      ]),
    );
  }

  String _promoBadgeText(Promo x) {
    final kind = switch (x.type) {
      PromoType.percent => 'Diskon ${x.value}%',
      PromoType.nominal => 'Potong ${rupiah(x.value)}',
      PromoType.ongkir => 'Gratis ongkir',
    };
    final min = x.minSpend > 0 ? ' · min. ${rupiah(x.minSpend)}' : '';
    return '${x.code} · $kind$min';
  }
}
