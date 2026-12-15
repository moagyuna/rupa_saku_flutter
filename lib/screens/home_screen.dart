import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../state/providers.dart';
import '../theme.dart';
import '../widgets/app_shell.dart' show WhatsAppIcon;
import '../widgets/product_card.dart';
import '../widgets/responsive.dart';
import '../widgets/clay_animations.dart';

final howToOrderKey = GlobalKey();

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final products = ref.watch(productsProvider);
    final displayImages = ref.watch(displayImagesProvider);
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
          label: const Text(
            'Custom Clay Craft',
            style: TextStyle(
              color: Color(0xFF6B49B8),
              fontWeight: FontWeight.w700,
            ),
          ),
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
          ClaySpringCard(
            child: FilledButton(
                onPressed: () => context.go('/katalog'),
                child: const Text('Lihat Katalog')),
          ),
          ClaySpringCard(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: rs.wa,
                  foregroundColor: const Color(0xFF08331B)),
              onPressed: () => context.go('/custom'),
              icon: const WhatsAppIcon(size: 18),
              label: const Text('Pesan Custom'),
            ),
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
          vertical: isWide(context) ? 36 : 24,
          child: isWide(context)
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 6, child: heroText),
                    const SizedBox(width: 28),
                    Expanded(
                        flex: 5,
                        child: _HeroCollage(displayImages: displayImages)),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    heroText,
                    const SizedBox(height: 24),
                    Center(child: _HeroCollage(displayImages: displayImages)),
                  ],
                ),
        ),
      ),
      PageWrap(
        vertical: 28,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Belanja per Kategori',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (_, c) {
              final cols = c.maxWidth >= 768 ? 4 : 2;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisExtent: 108,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: _categoryCards.length,
                itemBuilder: (_, i) {
                  final cat = _categoryCards[i];
                  return ClaySpringCard(
                    child: _CategoryCard(
                      title: cat.$1,
                      subtitle: cat.$2,
                      color: cat.$3,
                      imageAsset: displayImageAssets['cat$i']!,
                      customBytes: displayImages['cat$i'],
                      onTap: () => context
                          .go('/katalog?cat=${Uri.encodeComponent(cat.$1)}'),
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 32),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(best.isNotEmpty ? 'Produk Terlaris' : 'Produk Pilihan',
                  style: Theme.of(context).textTheme.headlineSmall),
              OutlinedButton(
                  onPressed: () => context.go('/katalog'),
                  child: const Text('Lihat semua')),
            ],
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: productGridDelegate(),
            itemCount: shown.length,
            itemBuilder: (_, i) =>
                ProductCard(shown[i], showSold: best.isNotEmpty),
          ),
          const SizedBox(height: 36),
          Container(
            key: howToOrderKey,
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cara Pesan Custom',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 16),
                const _CustomSteps(),
                const SizedBox(height: 32),
                const _StoreValues(),
              ],
            ),
          ),
        ]),
      ),
    ]);
  }
}

const _categoryCards = [
  ('Phone Strap', 'Lucu & Estetik', Color(0xFFFFE3D3)),
  ('Ganci', 'Keychain Custom', Color(0xFFBDF3DA)),
  ('Hippers', 'Tempel di HP/Laptop', Color(0xFFEEE6FB)),
  ('Bag Charm', 'Gantungan Tas', Color(0xFFD8E8FB)),
];

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.imageAsset,
    this.customBytes,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final Color color;
  final String imageAsset;
  final Uint8List? customBytes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Material(
        color: color,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                bottom: -6,
                right: -6,
                child: Transform.rotate(
                  angle: -0.2,
                  child: SizedBox(
                    width: 68,
                    height: 68,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: customBytes != null
                          ? RepaintBoundary(
                              child: Image.memory(
                                customBytes!,
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                              ),
                            )
                          : RepaintBoundary(
                              child: Image.asset(
                                imageAsset,
                                fit: BoxFit.cover,
                                cacheWidth: 420,
                                gaplessPlayback: true,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.pets,
                                  size: 40,
                                  color: const Color(0xFF2B2350)
                                      .withValues(alpha: 0.25),
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: const Color(0xFF2B2350),
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF2B2350).withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroCollage extends StatelessWidget {
  const _HeroCollage({required this.displayImages});
  final Map<String, Uint8List> displayImages;

  @override
  Widget build(BuildContext context) {
    Widget frame(String key, double angle, double width, double height) {
      final bytes = displayImages[key];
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
          child: bytes != null
              ? RepaintBoundary(
                  child: Image.memory(
                    bytes,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  ),
                )
              : RepaintBoundary(
                  child: Image.asset(
                    displayImageAssets[key]!,
                    fit: BoxFit.cover,
                    cacheWidth: 420,
                    gaplessPlayback: true,
                    errorBuilder: (_, __, ___) => Container(
                      color: context.rs.surface2,
                      child: Icon(
                        Icons.pets,
                        size: 40,
                        color: context.cs.primary,
                      ),
                    ),
                  ),
                ),
        ),
      );
    }

    return SizedBox(
      height: 320,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(left: 0, top: 20, child: frame('hero1', -0.10, 150, 200)),
        Positioned(left: 130, top: 0, child: frame('hero2', 0.07, 170, 225)),
        Positioned(left: 70, top: 150, child: frame('hero3', -0.03, 150, 150)),
      ]),
    );
  }
}

class _CustomSteps extends StatelessWidget {
  const _CustomSteps();

  static const _steps = [
    (
      'Kirim referensi',
      'Pilih dari katalog atau kirim gambar karakter / anabul / OC kamu.'
    ),
    (
      'Diskusi via WhatsApp',
      'Tentukan warna, ukuran, dan harga bersama admin.'
    ),
    ('Dibuat handmade', 'Clay dibuat satu per satu dari awal.'),
    (
      'Dikirim ke kamu',
      'Ongkir sesuai tujuan, bisa gratis dengan kode atau minimal belanja.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, c) {
      final cols = c.maxWidth >= 820 ? 4 : (c.maxWidth >= 500 ? 2 : 1);
      final w = ((c.maxWidth - (cols - 1) * 14) / cols).floorToDouble();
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
                    mainAxisSize: MainAxisSize.min,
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
    (
      'Made with love',
      'Setiap karya dibuat satu per satu, dengan sedikit chaos.'
    ),
    (
      'Bisa custom',
      'Karakter anime, anabul, hingga OC. Kirim referensi, kami wujudkan.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, c) {
      final cols = c.maxWidth >= 768 ? 3 : 1;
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
                  gradient: LinearGradient(
                    colors: [context.rs.purpleSoft, context.rs.mintSoft],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: context.rs.line),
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
