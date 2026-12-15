import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../router.dart';
import '../state/providers.dart';

/// Bar paling atas (#2B2350) untuk beralih mode Pelanggan / Admin dan tema.
class TopModeBar extends ConsumerStatefulWidget {
  const TopModeBar({super.key});

  @override
  ConsumerState<TopModeBar> createState() => _TopModeBarState();
}

class _TopModeBarState extends ConsumerState<TopModeBar> {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pawOn = ref.watch(pawTrailProvider);
    final loc = router.routerDelegate.currentConfiguration.uri.toString();
    final isAdmin = loc.startsWith('/admin');

    return Material(
      color: const Color(0xFF2B2350),
      child: SafeArea(
        bottom: false,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Rupa Saku Clay',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.fredoka(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  tooltip: 'Efek tapak kucing',
                  icon: CustomPaint(
                    size: const Size(18, 18),
                    painter: _SymmetricalPawPainter(
                      pawOn
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.45),
                    ),
                  ),
                  onPressed: () =>
                      ref.read(pawTrailProvider.notifier).state = !pawOn,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  tooltip: 'Ganti tema',
                  iconSize: 18,
                  color: Colors.white,
                  icon: Icon(
                    isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
                  onPressed: () => ref.read(themeModeProvider.notifier).state =
                      isDark ? ThemeMode.light : ThemeMode.dark,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ModePill(
                      label: 'Pelanggan',
                      active: !isAdmin,
                      onTap: () => router.go('/'),
                    ),
                    _ModePill(
                      label: 'Admin',
                      active: isAdmin,
                      onTap: () => router.go('/admin'),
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

class _SymmetricalPawPainter extends CustomPainter {
  const _SymmetricalPawPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    final w = size.width;
    final h = size.height;
    // Central pad
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.65),
        width: w * 0.48,
        height: h * 0.38,
      ),
      p,
    );
    // 4 balanced toe pads
    final toes = [
      Offset(w * 0.20, h * 0.40),
      Offset(w * 0.40, h * 0.24),
      Offset(w * 0.60, h * 0.24),
      Offset(w * 0.80, h * 0.40),
    ];
    for (final t in toes) {
      canvas.drawCircle(t, w * 0.105, p);
    }
  }

  @override
  bool shouldRepaint(covariant _SymmetricalPawPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFBDF3DA) : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Text(
            label,
            key: ValueKey(active),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: active ? const Color(0xFF2B2350) : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
