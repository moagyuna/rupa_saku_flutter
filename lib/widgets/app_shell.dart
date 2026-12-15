import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../logic/pricing.dart';
import '../models/models.dart';
import '../screens/home_screen.dart' show howToOrderKey, openWhatsApp;
import '../state/providers.dart';
import '../theme.dart';
import 'responsive.dart';
import 'top_mode_bar.dart';

const _tabs = [
  ('/', 'Beranda', Icons.home_outlined),
  ('/katalog', 'Katalog', Icons.grid_view_rounded),
  ('/custom', 'Custom Order', Icons.brush_outlined),
  ('/lacak', 'Lacak Pesanan', Icons.local_shipping_outlined),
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
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final count = ref.watch(cartCountProvider);
    final loc = GoRouterState.of(context).uri.toString();
    final pagePath = loc.split('?').first;
    final idx = _indexFor(loc);
    final wide = isWide(context);

    Widget cartIcon() => Badge(
          isLabelVisible: count > 0,
          label: Text('$count'),
          child: const Icon(Icons.shopping_bag_outlined),
        );

    return _PawTrailLayer(
      enabled: ref.watch(pawTrailProvider),
      child: Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(140),
        child: Column(children: [
          const TopModeBar(),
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
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (ref.watch(displayImagesProvider)['logo'] != null)
                          Image.memory(
                            ref.watch(displayImagesProvider)['logo']!,
                            width: 34,
                            height: 34,
                            fit: BoxFit.contain,
                          )
                        else
                          Image.asset(
                            displayImageAssets['logo']!,
                            width: 34,
                            height: 34,
                            fit: BoxFit.contain,
                          ),
                        const SizedBox(width: 8),
                        Text(settings.shop,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(color: context.rs.purpleInk)),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (wide)
                    for (var i = 0; i < _tabs.length - 1; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor: i == idx
                                ? context.rs.purpleSoft
                                : Colors.transparent,
                            foregroundColor: i == idx
                                ? context.rs.purpleInk
                                : context.cs.onSurface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                          onPressed: () => context.go(_tabs[i].$1),
                          child: Text(_tabs[i].$2,
                              style: TextStyle(
                                  fontWeight: i == idx
                                      ? FontWeight.w800
                                      : FontWeight.w600)),
                        ),
                      ),
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black12),
                    ),
                    child: IconButton(
                      tooltip: 'Keranjang',
                      icon: cartIcon(),
                      onPressed: () => context.go('/keranjang'),
                    ),
                  ),
                ]),
              ),
            ),
          ),
          Divider(height: 1, color: context.rs.line),
        ]),
      ),
      body: SingleChildScrollView(
        controller: _scrollCtrl,
        child: Column(children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              layoutBuilder: (currentChild, previousChildren) => Stack(
                alignment: Alignment.topCenter,
                children: [
                  for (final previousChild in previousChildren)
                    Positioned.fill(child: previousChild),
                  if (currentChild != null) currentChild,
                ],
              ),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.02),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: KeyedSubtree(
                key: ValueKey(pagePath),
                child: widget.child,
              ),
            ),
          ),
          _Footer(onNavigate: _scrollToTop),
        ]),
      ),
      floatingActionButton: wide
          ? null
          : FloatingActionButton(
              tooltip: 'Chat WhatsApp',
              backgroundColor: context.rs.wa,
              foregroundColor: const Color(0xFF08331B),
              shape: const CircleBorder(),
              onPressed: () => openWhatsApp(
                  settings.wa, 'Halo Rupa Saku, saya mau tanya.'),
              child: const WhatsAppIcon(size: 24),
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
      ),
    );
  }
}

class _PawTrailLayer extends StatefulWidget {
  const _PawTrailLayer({required this.enabled, required this.child});
  final bool enabled;
  final Widget child;

  @override
  State<_PawTrailLayer> createState() => _PawTrailLayerState();
}

class _PawTrailLayerState extends State<_PawTrailLayer> {
  final List<_PawEntry> _paws = [];
  final _rng = math.Random();
  int _nextId = 0;

  static const _colors = [
    Color(0xFF3FB68B),
    Color(0xFF7ED9B5),
    Color(0xFF9F7BDD),
    Color(0xFFB89BF0),
  ];

  void _spawn(Offset pos) {
    if (!widget.enabled) return;
    final id = _nextId++;
    final color = _colors[_rng.nextInt(_colors.length)];
    final isCat = _rng.nextDouble() < 0.2;
    final angle = (_rng.nextDouble() - 0.5) * 0.5;
    setState(() => _paws.add(_PawEntry(
          id: id,
          pos: pos,
          color: color,
          isCat: isCat,
          angle: angle,
        )));
  }

  void _remove(int id) {
    if (!mounted) return;
    setState(() => _paws.removeWhere((e) => e.id == id));
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) => _spawn(e.localPosition),
      child: Stack(
        children: [
          widget.child,
          for (final p in _paws)
            _FloatingPaw(
              key: ValueKey(p.id),
              entry: p,
              onDone: () => _remove(p.id),
            ),
        ],
      ),
    );
  }
}

class _PawEntry {
  const _PawEntry({
    required this.id,
    required this.pos,
    required this.color,
    required this.isCat,
    required this.angle,
  });
  final int id;
  final Offset pos;
  final Color color;
  final bool isCat;
  final double angle;
}

class _FloatingPaw extends StatefulWidget {
  const _FloatingPaw({super.key, required this.entry, required this.onDone});
  final _PawEntry entry;
  final VoidCallback onDone;

  @override
  State<_FloatingPaw> createState() => _FloatingPawState();
}

class _FloatingPawState extends State<_FloatingPaw>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..addStatusListener((s) {
        if (s == AnimationStatus.completed) widget.onDone();
      });
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    return Positioned(
      left: e.pos.dx - 15,
      top: e.pos.dy - 15,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) {
            final t = _c.value;
            return Opacity(
              opacity: (1.0 - t).clamp(0.0, 1.0),
              child: Transform.rotate(
                angle: e.angle + t * 0.25,
                child: Transform.scale(
                  scale: 0.9 + t * 0.7,
                  child: e.isCat
                      ? CustomPaint(
                          size: const Size(30, 30),
                          painter: _CatFacePainter(e.color),
                        )
                      : Icon(
                          Icons.pets,
                          size: 28,
                          color: e.color.withValues(alpha: 0.85),
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CatFacePainter extends CustomPainter {
  const _CatFacePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = color.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(w * 0.18, h * 0.42)
      ..lineTo(w * 0.22, h * 0.14)
      ..lineTo(w * 0.40, h * 0.30)
      ..lineTo(w * 0.60, h * 0.30)
      ..lineTo(w * 0.78, h * 0.14)
      ..lineTo(w * 0.82, h * 0.42)
      ..quadraticBezierTo(w * 0.88, h * 0.85, w * 0.50, h * 0.86)
      ..quadraticBezierTo(w * 0.12, h * 0.85, w * 0.18, h * 0.42)
      ..close();
    canvas.drawPath(path, paint);

    final eye = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(w * 0.38, h * 0.54), w * 0.055, eye);
    canvas.drawCircle(Offset(w * 0.62, h * 0.54), w * 0.055, eye);
  }

  @override
  bool shouldRepaint(covariant _CatFacePainter oldDelegate) =>
      oldDelegate.color != color;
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
  late final AnimationController _anim;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
    _slide = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(-0.5, 0),
    ).animate(_anim);
  }

  @override
  void dispose() {
    _anim.dispose();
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
    final text = '${items.join('     •     ')}     •     ';

    Widget copy() => Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Text(
            text,
            maxLines: 1,
            softWrap: false,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        );

    return Container(
      width: double.infinity,
      height: 30,
      color: const Color(0xFF9F7BDD),
      alignment: Alignment.centerLeft,
      child: ClipRect(
        child: OverflowBox(
          maxWidth: double.infinity,
          alignment: Alignment.centerLeft,
          child: SlideTransition(
            position: _slide,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [copy(), copy()],
            ),
          ),
        ),
      ),
    );
  }
}

class _Footer extends ConsumerWidget {
  const _Footer({required this.onNavigate});
  final VoidCallback onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final wide = isWide(context);
    const infoLinks = [
      ('howto', 'How to Order'),
      ('faq', 'FAQ'),
      ('shipping', 'Shipping Policy'),
      ('return', 'Return Policy'),
      ('terms', 'Terms & Conditions'),
      ('policy', 'Terms & Policy'),
    ];

    final brandCol = SizedBox(
      width: wide ? 280 : double.infinity,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (ref.watch(displayImagesProvider)['logo'] != null)
              Image.memory(
                ref.watch(displayImagesProvider)['logo']!,
                width: 36,
                height: 36,
                fit: BoxFit.contain,
              )
            else
              Image.asset(
                displayImageAssets['logo']!,
                width: 36,
                height: 36,
                fit: BoxFit.contain,
              ),
            const SizedBox(width: 10),
            Text(
              s.shop,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(color: const Color(0xFF2B2350)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
            'Custom clay craft. Keychains, hippers & cute things. '
            '100% homemade from scratch, ${s.slogan}.',
            style: const TextStyle(color: Color(0xFF5A527A))),
      ]),
    );

    final infoCol = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Informasi',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(color: const Color(0xFF2B2350))),
      const SizedBox(height: 8),
      for (final (k, t) in infoLinks)
        _FooterLink(
          label: t,
          onTap: () {
            if (k == 'howto') {
              context.go('/');
              Future.delayed(const Duration(milliseconds: 120), () {
                final ctx = howToOrderKey.currentContext;
                if (ctx != null && ctx.mounted) {
                  Scrollable.ensureVisible(
                    ctx,
                    alignment: 0.08,
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOutCubic,
                  );
                }
              });
            } else {
              context.go('/info/$k');
              onNavigate();
            }
          },
        ),
    ]);

    final contactCol = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Kontak Kami',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(color: const Color(0xFF2B2350))),
      const SizedBox(height: 10),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SocialCircleBtn(
            tooltip: 'WhatsApp',
            onTap: () =>
                openWhatsApp(s.wa, 'Halo Rupa Saku, saya mau tanya.'),
            child: const CustomPaint(
              size: Size(20, 20),
              painter: _WhatsAppPainter(),
            ),
          ),
          const SizedBox(width: 10),
          _SocialCircleBtn(
            tooltip: 'Email (rupasakuclay@gmail.com)',
            onTap: () async {
              final gmail = Uri.parse(
                  'https://mail.google.com/mail/?view=cm&fs=1&to=rupasakuclay@gmail.com');
              if (kIsWeb) {
                await launchUrl(gmail, mode: LaunchMode.externalApplication);
                return;
              }
              final mailto =
                  Uri(scheme: 'mailto', path: 'rupasakuclay@gmail.com');
              if (!await launchUrl(mailto,
                  mode: LaunchMode.externalApplication)) {
                await launchUrl(gmail, mode: LaunchMode.externalApplication);
              }
            },
            child: const Icon(Icons.mail_outline_rounded,
                size: 20, color: Color(0xFF6B49B8)),
          ),
        ],
      ),
    ]);

    final socialCol = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Ikuti Kami',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(color: const Color(0xFF2B2350))),
      const SizedBox(height: 10),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SocialCircleBtn(
            tooltip: 'Instagram',
            onTap: () => launchUrl(
                Uri.parse('https://www.instagram.com/rupasaku_clay/'),
                mode: LaunchMode.externalApplication),
            child: const CustomPaint(
              size: Size(20, 20),
              painter: _InstagramPainter(),
            ),
          ),
          const SizedBox(width: 10),
          _SocialCircleBtn(
            tooltip: 'TikTok',
            onTap: () => launchUrl(
                Uri.parse('https://www.tiktok.com/@rupasaku_clay'),
                mode: LaunchMode.externalApplication),
            child: const CustomPaint(
              size: Size(20, 20),
              painter: _TikTokPainter(),
            ),
          ),
        ],
      ),
    ]);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 40),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFE9FDF4), Color(0xFFEFE8FE)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: PageWrap(
        vertical: 32,
        child: Wrap(
          spacing: 40,
          runSpacing: 24,
          children: [brandCol, infoCol, contactCol, socialCol],
        ),
      ),
    );
  }
}

class _FooterLink extends StatefulWidget {
  const _FooterLink({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  State<_FooterLink> createState() => _FooterLinkState();
}

class _FooterLinkState extends State<_FooterLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: InkWell(
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 150),
            style: TextStyle(
              color: _hover ? const Color(0xFF6B49B8) : const Color(0xFF2B2350),
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
            child: Text(widget.label),
          ),
        ),
      ),
    );
  }
}

class _SocialCircleBtn extends StatelessWidget {
  const _SocialCircleBtn({
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 2,
        shadowColor: const Color(0xFF9F7BDD).withValues(alpha: 0.28),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(width: 40, height: 40, child: Center(child: child)),
        ),
      ),
    );
  }
}

class WhatsAppIcon extends StatelessWidget {
  const WhatsAppIcon({super.key, this.size = 20});
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(size, size),
        painter: const _WhatsAppPainter(),
      );
}

class _WhatsAppPainter extends CustomPainter {
  const _WhatsAppPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = const Color(0xFF6B49B8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Outer speech bubble with bottom-left tail
    final bubble = Path()
      ..moveTo(w * 0.24, h * 0.72)
      ..lineTo(w * 0.14, h * 0.88)
      ..lineTo(w * 0.34, h * 0.80)
      ..arcToPoint(
        Offset(w * 0.24, h * 0.72),
        radius: Radius.circular(w * 0.39),
        largeArc: true,
        clockwise: false,
      );
    canvas.drawPath(bubble, stroke);

    // Crisp phone handset inside
    final handset = Path()
      ..moveTo(w * 0.38, h * 0.35)
      ..quadraticBezierTo(w * 0.35, h * 0.56, w * 0.63, h * 0.64)
      ..lineTo(w * 0.68, h * 0.57)
      ..lineTo(w * 0.59, h * 0.52)
      ..lineTo(w * 0.56, h * 0.55)
      ..quadraticBezierTo(w * 0.46, h * 0.50, w * 0.44, h * 0.41)
      ..lineTo(w * 0.47, h * 0.38)
      ..close();
    canvas.drawPath(handset, Paint()..color = const Color(0xFF6B49B8));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _InstagramPainter extends CustomPainter {
  const _InstagramPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final p = Paint()
      ..color = const Color(0xFF6B49B8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.15, h * 0.15, w * 0.7, h * 0.7),
          const Radius.circular(5)),
      p,
    );
    canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.17, p);
    canvas.drawCircle(
      Offset(w * 0.7, h * 0.3),
      w * 0.04,
      Paint()..color = const Color(0xFF6B49B8),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TikTokPainter extends CustomPainter {
  const _TikTokPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final p = Paint()
      ..color = const Color(0xFF6B49B8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(w * 0.56, h * 0.18)
      ..lineTo(w * 0.56, h * 0.64)
      ..arcToPoint(Offset(w * 0.26, h * 0.64),
          radius: Radius.circular(w * 0.15), clockwise: true)
      ..arcToPoint(Offset(w * 0.56, h * 0.64),
          radius: Radius.circular(w * 0.15), clockwise: true)
      ..moveTo(w * 0.56, h * 0.22)
      ..quadraticBezierTo(w * 0.68, h * 0.36, w * 0.78, h * 0.34);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
