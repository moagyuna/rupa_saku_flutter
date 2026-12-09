import 'package:flutter/material.dart';

/// Titik pindah HP -> desktop (sama dengan @media (min-width:700px) di HTML).
const kWideBreakpoint = 700.0;

/// Lebar maksimal konten (setara .wrap di HTML).
const kMaxContentWidth = 1160.0;

bool isWide(BuildContext c) => MediaQuery.sizeOf(c).width >= kWideBreakpoint;

/// Membatasi lebar konten dan memberi jarak samping, seperti .wrap.pad.
class PageWrap extends StatelessWidget {
  const PageWrap({super.key, required this.child, this.vertical = 0});
  final Widget child;
  final double vertical;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
          child: Padding(
            padding: EdgeInsets.symmetric(
                horizontal: isWide(context) ? 28 : 16, vertical: vertical),
            child: child,
          ),
        ),
      );
}
