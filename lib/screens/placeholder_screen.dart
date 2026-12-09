import 'package:flutter/material.dart';
import '../widgets/responsive.dart';

/// Halaman yang belum dikerjakan. Antigravity mengganti satu per satu
/// dengan mengikuti bagian yang sesuai di file HTML (lihat ANTIGRAVITY_PROMPT.md).
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen(this.title, this.htmlRef, {super.key});
  final String title, htmlRef;

  @override
  Widget build(BuildContext context) => PageWrap(
        vertical: 60,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: 12),
          Text('Belum dikerjakan. Referensi di HTML: $htmlRef'),
        ]),
      );
}
