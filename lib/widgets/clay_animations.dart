import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

class ClaySwitch extends StatelessWidget {
  const ClaySwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.tooltip,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final switchWidget = GestureDetector(
      onTap: () => onChanged(!value),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: 46,
          height: 26,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: value
                ? (dark ? const Color(0xFF55D69B) : const Color(0xFF9370DB))
                : (dark ? const Color(0xFF5F6578) : const Color(0xFFAAA3BE)),
            borderRadius: BorderRadius.circular(99),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 20,
              height: 20,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );

    return tooltip == null
        ? switchWidget
        : Tooltip(message: tooltip!, child: switchWidget);
  }
}

void showClayToast(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  if (!context.mounted) return;
  final overlay = Overlay.of(context, rootOverlay: true);
  final previousEntry = _activeClayToastEntry;
  if (previousEntry != null) {
    previousEntry.remove();
    previousEntry.dispose();
    _activeClayToastEntry = null;
  }
  late final OverlayEntry entry;
  var disposed = false;
  entry = OverlayEntry(
    builder: (_) => Material(
      type: MaterialType.transparency,
      child: IgnorePointer(
        ignoring: true,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _ClayToast(
              message: message,
              isError: isError,
              onDismiss: () {
                if (disposed) return;
                disposed = true;
                if (identical(_activeClayToastEntry, entry)) {
                  _activeClayToastEntry = null;
                }
                if (entry.mounted) entry.remove();
                entry.dispose();
              },
              bottom: 28,
            ),
          ],
        ),
      ),
    ),
  );
  _activeClayToastEntry = entry;
  overlay.insert(entry);
}

OverlayEntry? _activeClayToastEntry;

String normalizeWaNumber(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('0')) return '62${digits.substring(1)}';
  return digits;
}

class _ClayToast extends StatefulWidget {
  const _ClayToast({
    required this.message,
    required this.isError,
    required this.onDismiss,
    required this.bottom,
  });

  final String message;
  final bool isError;
  final VoidCallback onDismiss;
  final double bottom;

  @override
  State<_ClayToast> createState() => _ClayToastState();
}

class _ClayToastState extends State<_ClayToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  )..forward();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2200), _dismiss);
  }

  Future<void> _dismiss() async {
    if (!mounted) return;
    await _controller.reverse();
    if (!mounted) return;
    widget.onDismiss();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: widget.bottom,
      left: 16,
      right: 16,
      child: Center(
        child: FadeTransition(
          opacity: _controller,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -0.25),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: _controller,
              curve: Curves.easeOutCubic,
            )),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 520),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF3EFFB),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFFDCD3F2)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.isError) ...[
                    const Icon(
                      Icons.error_outline,
                      size: 19,
                      color: Color(0xFFC34D5A),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      widget.message,
                      style: const TextStyle(
                        color: Color(0xFF141124),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ClaySpringCard extends StatefulWidget {
  const ClaySpringCard({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<ClaySpringCard> createState() => _ClaySpringCardState();
}

class _ClaySpringCardState extends State<ClaySpringCard> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scale = _pressed ? 0.96 : (_hovered ? 1.015 : 1.0);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: Listener(
        onPointerDown: (_) => setState(() => _pressed = true),
        onPointerUp: (_) => setState(() => _pressed = false),
        onPointerCancel: (_) => setState(() => _pressed = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: scale,
            duration: Duration(milliseconds: _pressed ? 100 : 420),
            curve: _pressed ? Curves.easeOut : Curves.elasticOut,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class ClaySkeletonCard extends StatefulWidget {
  const ClaySkeletonCard({super.key});

  @override
  State<ClaySkeletonCard> createState() => _ClaySkeletonCardState();
}

class _ClaySkeletonCardState extends State<ClaySkeletonCard> {
  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF302B46)
        : const Color(0xFFEDE9F4);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1 / 1.05,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: base,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (final width in [0.8, 0.55, 0.68]) ...[
              FractionallySizedBox(
                widthFactor: width,
                child: Container(
                  height: 12,
                  decoration: BoxDecoration(
                    color: base,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 9),
            ],
          ],
        ),
      ),
    );
  }
}

class ClayStaggeredEntrance extends StatefulWidget {
  const ClayStaggeredEntrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
  });

  final Widget child;
  final Duration delay;

  @override
  State<ClayStaggeredEntrance> createState() => _ClayStaggeredEntranceState();
}

class _ClayStaggeredEntranceState extends State<ClayStaggeredEntrance> {
  Timer? _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
        opacity: _visible ? 1 : 0,
        duration: const Duration(milliseconds: 350),
        child: AnimatedSlide(
          offset: _visible ? Offset.zero : const Offset(0, 0.08),
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          child: widget.child,
        ),
      );
}

class RollingNumberText extends StatelessWidget {
  const RollingNumberText({
    super.key,
    required this.value,
    this.format,
    this.style,
    this.duration = const Duration(milliseconds: 700),
  });

  final num value;
  final String Function(num value)? format;
  final TextStyle? style;
  final Duration duration;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: value.toDouble()),
        duration: duration,
        curve: Curves.easeOutCubic,
        builder: (context, current, _) => Text(
          format?.call(current.round()) ?? current.round().toString(),
          style: style,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
}

typedef ConfirmDeleteBuilder = Widget Function(
  BuildContext context,
  VoidCallback requestDelete,
);

Future<bool> showDeleteConfirmationDialog(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: const Text('Yakin ingin menghapus item ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFC93B5E),
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    ) ??
    false;

class ConfirmDeleteCard extends StatefulWidget {
  const ConfirmDeleteCard({
    super.key,
    required this.onDelete,
    required this.builder,
  });

  final VoidCallback onDelete;
  final ConfirmDeleteBuilder builder;

  @override
  State<ConfirmDeleteCard> createState() => _ConfirmDeleteCardState();
}

class _ConfirmDeleteCardState extends State<ConfirmDeleteCard> {
  bool _removing = false;

  Future<void> _requestDelete() async {
    if (_removing || !await showDeleteConfirmationDialog(context) || !mounted) {
      return;
    }
    setState(() => _removing = true);
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (mounted) widget.onDelete();
  }

  @override
  Widget build(BuildContext context) => AnimatedSize(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 220),
          opacity: _removing ? 0 : 1,
          child: _removing
              ? const SizedBox.shrink()
              : widget.builder(context, _requestDelete),
        ),
      );
}

class NaturalEmptyState extends StatefulWidget {
  const NaturalEmptyState({
    super.key,
    required this.message,
    this.icon = Icons.pets_outlined,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  State<NaturalEmptyState> createState() => _NaturalEmptyStateState();
}

class _NaturalEmptyStateState extends State<NaturalEmptyState> {
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 500),
        builder: (context, opacity, child) => Opacity(
          opacity: opacity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 52, color: const Color(0xFF9F7BDD)),
              const SizedBox(height: 12),
              Text(widget.message, textAlign: TextAlign.center),
              if (widget.actionLabel != null && widget.onAction != null) ...[
                const SizedBox(height: 14),
                FilledButton(
                    onPressed: widget.onAction,
                    child: Text(widget.actionLabel!)),
              ],
            ],
          ),
        ),
      );
}

void showPastelConfettiOverlay(BuildContext context) {
  final overlay = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _ConfettiLayer(onFinished: () => entry.remove()),
  );
  overlay.insert(entry);
}

class _ConfettiLayer extends StatefulWidget {
  const _ConfettiLayer({required this.onFinished});
  final VoidCallback onFinished;

  @override
  State<_ConfettiLayer> createState() => _ConfettiLayerState();
}

class _ConfettiLayerState extends State<_ConfettiLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onFinished();
    })
    ..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned.fill(
        child: IgnorePointer(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(
              painter: _ConfettiPainter(_controller.value),
            ),
          ),
        ),
      );
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter(this.progress);
  final double progress;

  static const _colors = [
    Color(0xFFBDF3DA),
    Color(0xFFB99AE8),
    Color(0xFFFFB8C8),
    Color(0xFFFFD978),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.38);
    final paint = Paint();
    for (var i = 0; i < 36; i++) {
      final angle = 2 * math.pi * i / 36;
      final distance = progress * (45 + (i % 7) * 13);
      final gravity = progress * progress * size.height * 0.16;
      final point = center +
          Offset(
              math.cos(angle) * distance, math.sin(angle) * distance + gravity);
      paint.color = _colors[i % _colors.length].withValues(
        alpha: (1 - progress).clamp(0, 1),
      );
      final rect = Rect.fromCenter(
        center: point,
        width: 4 + (i % 3).toDouble(),
        height: 7 + (i % 4).toDouble(),
      );
      canvas.save();
      canvas.translate(point.dx, point.dy);
      canvas.rotate(angle + progress * 5);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.shift(-point), const Radius.circular(2)),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
