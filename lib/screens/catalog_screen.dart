import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/seed.dart';
import '../state/providers.dart';
import '../widgets/product_card.dart';
import '../widgets/responsive.dart';

class CatalogScreen extends ConsumerWidget {
  const CatalogScreen({super.key, this.category});
  final String? category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(productsProvider);
    final list = category == null ? all : all.where((p) => p.cat == category).toList();

    return PageWrap(
      vertical: 28,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Katalog', style: Theme.of(context).textTheme.displayMedium),
        const SizedBox(height: 14),
        // Filter kategori
        Wrap(spacing: 8, runSpacing: 8, children: [
          ChoiceChip(
            label: const Text('Semua'),
            selected: category == null,
            onSelected: (_) => context.go('/katalog'),
          ),
          for (final c in categories)
            ChoiceChip(
              label: Text(c),
              selected: category == c,
              onSelected: (_) => context.go('/katalog?cat=${Uri.encodeComponent(c)}'),
            ),
        ]),
        // TODO: kotak pencarian, urutkan (terlaris / harga), filter Ready vs Custom.
        const SizedBox(height: 18),
        if (list.isEmpty)
          const Padding(
              padding: EdgeInsets.all(32), child: Text('Belum ada produk di kategori ini.'))
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: productGridDelegate(),
            itemCount: list.length,
            itemBuilder: (_, i) => ProductCard(list[i]),
          ),
      ]),
    );
  }
}
