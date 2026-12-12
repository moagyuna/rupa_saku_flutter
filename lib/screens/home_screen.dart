import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/seed.dart';
import '../state/providers.dart';
import '../theme.dart';
import '../widgets/product_card.dart';
import '../widgets/responsive.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final products = ref.watch(productsProvider);
    final best = (products.where((p) => p.sold > 0).toList()
          ..sort((a, b) => b.sold.compareTo(a.sold)))
        .take(4)
        .toList();
    final shown = best.isNotEmpty ? best : products.take(4).toList();
    final rs = context.rs;

    final heroText = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Chip(
          label: const Text('Custom Clay Craft'),
          backgroundColor: context.cs.surface,
          side: BorderSide.none,
        ),
        const SizedBox(height: 12),
        // Nama usaha di atas, slogan tepat di bawahnya.
        Text(s.shop, style: Theme.of(context).textTheme.displayMedium),
        const SizedBox(height: 6),
        Text(s.slogan,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: rs.purpleInk)),
        const SizedBox(height: 12),
        Text(s.heroSub, style: const TextStyle(fontSize: 17)),
        const SizedBox(height: 22),
        Wrap(spacing: 12, runSpacing: 12, children: [
          FilledButton(
              onPressed: () => context.go('/katalog'),
              child: const Text('Lihat Katalog')),
          FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: rs.wa, foregroundColor: const Color(0xFF08331B)),
            onPressed: () => context.go('/custom'),
            icon: const Icon(Icons.chat_bubble_outline, size: 18),
            label: const Text('Pesan Custom'),
          ),
        ]),
      ],
    );

    return Column(children: [
      // HERO
      Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
              colors: [rs.hero1, rs.hero2, rs.hero3],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight),
        ),
        child: PageWrap(
          vertical: 40,
          child: isWide(context)
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 6, child: heroText),
                    const SizedBox(width: 28),
                    Expanded(flex: 5, child: _HeroCollage(products: products)),
                  ],
                )
              : heroText,
        ),
      ),
      PageWrap(
        vertical: 28,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Belanja per Kategori',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 14),
          Wrap(spacing: 12, runSpacing: 12, children: [
            for (final c in categories)
              ActionChip(
                label: Text(c),
                onPressed: () => context.go('/katalog?cat=${Uri.encodeComponent(c)}'),
              ),
          ]),
          const SizedBox(height: 32),
          Row(children: [
            Text(best.isNotEmpty ? 'Produk Terlaris' : 'Produk Pilihan',
                style: Theme.of(context).textTheme.headlineSmall),
            const Spacer(),
            OutlinedButton(
                onPressed: () => context.go('/katalog'),
                child: const Text('Lihat semua')),
          ]),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: productGridDelegate(),
            itemCount: shown.length,
            itemBuilder: (_, i) => ProductCard(shown[i], showSold: best.isNotEmpty),
          ),
          const SizedBox(height: 36),
          Text('Cara Pesan Custom',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          const _CustomSteps(),
          const SizedBox(height: 32),
          const _StoreValues(),
        ]),
      ),
    ]);
  }
}

class _HeroCollage extends StatelessWidget {
  const _HeroCollage({required this.products});
  final List products;

  @override
  Widget build(BuildContext context) {
    Widget frame(int index, double angle, double width, double height) {
      final p = index < products.length ? products[index] : null;
      return Transform.rotate(
        angle: angle,
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: context.cs.surface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: context.cs.surface, width: 5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .10),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: p != null
              ? ProductImage(p)
              : Container(
                  color: context.rs.surface2,
                  child: Icon(Icons.pets, size: 40, color: context.cs.primary),
                ),
        ),
      );
    }

    return SizedBox(
      height: 320,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(left: 0, top: 20, child: frame(0, -0.10, 150, 200)),
        Positioned(left: 130, top: 0, child: frame(1, 0.07, 170, 225)),
        Positioned(left: 70, top: 150, child: frame(2, -0.03, 150, 150)),
      ]),
    );
  }
}

class _CustomSteps extends StatelessWidget {
  const _CustomSteps();

  static const _steps = [
    ('Kirim referensi', 'Pilih dari katalog atau kirim gambar karakter / anabul / OC kamu.'),
    ('Diskusi via WhatsApp', 'Tentukan warna, ukuran, dan harga bersama admin.'),
    ('Dibuat handmade', 'Clay dibuat satu per satu dari awal.'),
    ('Dikirim ke kamu', 'Ongkir sesuai tujuan, bisa gratis dengan kode atau minimal belanja.'),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, c) {
      final cols = c.maxWidth >= 820 ? 4 : (c.maxWidth >= 500 ? 2 : 1);
      final w = (c.maxWidth - (cols - 1) * 14) / cols;
      return Wrap(
        spacing: 14,
        runSpacing: 14,
        children: [
          for (var i = 0; i < _steps.length; i++)
            SizedBox(
              width: w,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: context.rs.purpleSoft,
                        child: Text('${i + 1}',
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: context.rs.purpleInk)),
                      ),
                      const SizedBox(height: 10),
                      Text(_steps[i].$1,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Text(_steps[i].$2,
                          style: TextStyle(color: context.rs.muted)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }
}

class _StoreValues extends StatelessWidget {
  const _StoreValues();

  static const _values = [
    ('100% Homemade', 'Dibuat dari awal (from scratch), ringan dan kuat.'),
    ('Made with love', 'Setiap karya dibuat satu per satu, dengan sedikit chaos.'),
    ('Bisa custom', 'Karakter anime, anabul, hingga OC. Kirim referensi, kami wujudkan.'),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, c) {
      final cols = c.maxWidth >= 700 ? 3 : 1;
      final w = (c.maxWidth - (cols - 1) * 16) / cols;
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          for (final v in _values)
            SizedBox(
              width: w,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.rs.surface2,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v.$1, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(v.$2, style: TextStyle(color: context.rs.muted)),
                  ],
                ),
              ),
            ),
        ],
      );
    });
  }
}

Future<void> openWhatsApp(String number, String text) => launchUrl(
    Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(text)}'),
    mode: LaunchMode.externalApplication);
