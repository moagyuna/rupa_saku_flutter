import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../logic/pricing.dart';
import '../models/models.dart';
import '../screens/home_screen.dart' show openWhatsApp;
import '../state/providers.dart';
import '../theme.dart';
import 'responsive.dart';

const _tabs = [
  ('/', 'Beranda', Icons.home_outlined),
  ('/katalog', 'Katalog', Icons.grid_view_rounded),
  ('/custom', 'Custom', Icons.brush_outlined),
  ('/lacak', 'Lacak', Icons.local_shipping_outlined),
  ('/keranjang', 'Keranjang', Icons.shopping_bag_outlined),
];

int _indexFor(String loc) {
  if (loc.startsWith('/katalog') || loc.startsWith('/produk')) return 1;
  if (loc.startsWith('/custom')) return 2;
  if (loc.startsWith('/lacak')) return 3;
  if (loc.startsWith('/keranjang')) return 4;
  return 0;
}

/// Kerangka halaman pelanggan: bar pengumuman + header + isi.
/// HP: menu di bawah (NavigationBar). Desktop: menu di header.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final count = ref.watch(cartCountProvider);
    final loc = GoRouterState.of(context).uri.toString();
    final idx = _indexFor(loc);
    final wide = isWide(context);

    Widget cartIcon() => Badge(
          isLabelVisible: count > 0,
          label: Text('$count'),
          child: const Icon(Icons.shopping_bag_outlined),
        );

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(96),
        child: Column(children: [
          // Bar pengumuman berjalan (marquee)
          _AnnounceMarquee(
            announce: settings.announce,
            promos: ref.watch(promosProvider),
          ),
          Expanded(
            child: Container(
              color: context.cs.surface,
              child: PageWrap(
                child: Row(children: [
                  InkWell(
                    onTap: () => context.go('/'),
                    child: Text(settings.shop,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(color: context.rs.purpleInk)),
                  ),
                  const Spacer(),
                  if (wide)
                    for (var i = 0; i < _tabs.length - 1; i++)
                      TextButton(
                        onPressed: () => context.go(_tabs[i].$1),
                        child: Text(_tabs[i].$2,
                            style: TextStyle(
                                fontWeight:
                                    i == idx ? FontWeight.w800 : FontWeight.w600)),
                      ),
                  IconButton(
                    tooltip: 'Ganti tema',
                    icon: Icon(Theme.of(context).brightness == Brightness.dark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined),
                    onPressed: () => ref.read(themeModeProvider.notifier).state =
                        Theme.of(context).brightness == Brightness.dark
                            ? ThemeMode.light
                            : ThemeMode.dark,
                  ),
                  IconButton(
                    tooltip: 'Keranjang',
                    icon: cartIcon(),
                    onPressed: () => context.go('/keranjang'),
                  ),
                ]),
              ),
            ),
          ),
          Divider(height: 1, color: context.rs.line),
        ]),
      ),
      body: SingleChildScrollView(
        child: Column(children: [
          // TODO: tinggi minimum agar footer tidak naik di halaman pendek.
          child,
          const _Footer(),
        ]),
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: idx,
              onDestinationSelected: (i) => context.go(_tabs[i].$1),
              destinations: [
                for (final t in _tabs)
                  NavigationDestination(icon: Icon(t.$3), label: t.$2),
              ],
            ),
    );
  }
}

class _AnnounceMarquee extends StatefulWidget {
  const _AnnounceMarquee({required this.announce, required this.promos});
  final String announce;
  final List<Promo> promos;

  @override
  State<_AnnounceMarquee> createState() => _AnnounceMarqueeState();
}

class _AnnounceMarqueeState extends State<_AnnounceMarquee>
    with SingleTickerProviderStateMixin {
  late final ScrollController _ctrl;
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = ScrollController();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 25),
    )..addListener(() {
        if (_ctrl.hasClients && _ctrl.position.maxScrollExtent > 0) {
          final max = _ctrl.position.maxScrollExtent / 2;
          _ctrl.jumpTo((_anim.value * max) % max);
        }
      });
    _anim.repeat();
  }

  @override
  void dispose() {
    _anim.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  String _promoText(Promo p) {
    final label = switch (p.type) {
      PromoType.percent => 'diskon ${p.value}%',
      PromoType.nominal => 'potongan ${rupiah(p.value)}',
      PromoType.ongkir => 'gratis ongkir',
    };
    final min = p.minSpend > 0 ? ' (min. belanja ${rupiah(p.minSpend)})' : '';
    return 'Kode ${p.code}: $label$min';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final active = widget.promos
        .where((p) => p.active && (p.expires == null || !p.expires!.isBefore(today)))
        .toList();
    final items = [
      widget.announce,
      for (final p in active) _promoText(p),
    ];
    final text = items.join('     •     ');

    return Container(
      width: double.infinity,
      height: 30,
      color: context.rs.purpleSoft,
      alignment: Alignment.centerLeft,
      child: ListView.builder(
        controller: _ctrl,
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (_, __) => Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: context.rs.purpleInk,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Footer extends ConsumerWidget {
  const _Footer();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final wide = isWide(context);
    const infoLinks = [
      ('howto', 'How to Order'),
      ('policy', 'Privacy Policy'),
      ('faq', 'FAQ'),
      ('shipping', 'Shipping'),
      ('return', 'Return Policy'),
      ('terms', 'Terms'),
    ];

    Widget linkBtn(String label, VoidCallback onTap) => InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(label,
                style: TextStyle(
                    color: context.rs.muted, fontWeight: FontWeight.w600)),
          ),
        );

    final brandCol = SizedBox(
      width: wide ? 280 : double.infinity,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(s.shop, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
            'Custom clay craft. Keychains, hippers & cute things. '
            '100% homemade from scratch, ${s.slogan}.',
            style: TextStyle(color: context.rs.muted)),
      ]),
    );

    final infoCol = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Informasi', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      for (final (k, t) in infoLinks)
        linkBtn(t, () => context.go('/info/$k')),
    ]);

    Widget iconLinkBtn(IconData icon, String label, VoidCallback onTap) =>
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 20, color: context.cs.onSurface),
                const SizedBox(width: 10),
                Text(label,
                    style: TextStyle(
                        color: context.cs.onSurface,
                        fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        );

    Widget socialCircle(IconData icon, String tooltip, String url) => Tooltip(
          message: tooltip,
          child: InkWell(
            onTap: () => launchUrl(Uri.parse(url),
                mode: LaunchMode.externalApplication),
            borderRadius: BorderRadius.circular(99),
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: context.cs.surface,
                shape: BoxShape.circle,
                border: Border.all(color: context.rs.line, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(icon, size: 22, color: context.rs.purpleInk),
            ),
          ),
        );

    final contactCol = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Kontak Kami', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      iconLinkBtn(Icons.chat_bubble_outline, 'WhatsApp',
          () => openWhatsApp(s.wa, 'Halo Rupa Saku, saya mau tanya.')),
      iconLinkBtn(Icons.mail_outline, 'Email',
          () => launchUrl(Uri.parse('mailto:${s.email}'))),
    ]);

    final socialCol = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Ikuti Kami', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Row(mainAxisSize: MainAxisSize.min, children: [
        socialCircle(Icons.camera_alt_outlined, 'Instagram Rupa Saku Clay',
            'https://www.instagram.com/rupasaku_clay/'),
        const SizedBox(width: 12),
        socialCircle(Icons.music_note_rounded, 'TikTok Rupa Saku Clay',
            'https://www.tiktok.com/@rupasaku_clay'),
      ]),
    ]);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 40),
      color: context.rs.surface2,
      child: PageWrap(
        vertical: 32,
        child: Wrap(
          spacing: 36,
          runSpacing: 24,
          children: [brandCol, infoCol, contactCol, socialCol],
        ),
      ),
    );
  }
}
