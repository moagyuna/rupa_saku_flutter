import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/seed.dart';
import '../models/models.dart';
import '../state/providers.dart';
import '../widgets/product_card.dart';
import '../widgets/responsive.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key, this.category});
  final String? category;

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final _search = TextEditingController();
  String? _typeFilter; // null = semua, 'ready', 'custom'

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(productsProvider);
    final q = _search.text.trim().toLowerCase();
    final list = all.where((p) {
      if (widget.category != null && p.cat != widget.category) return false;
      if (_typeFilter == 'ready' && p.type != ProductType.ready) return false;
      if (_typeFilter == 'custom' && p.type != ProductType.custom) return false;
      if (q.isNotEmpty && !p.name.toLowerCase().contains(q)) return false;
      return true;
    }).toList();

    return PageWrap(
      vertical: 28,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Katalog', style: Theme.of(context).textTheme.displayMedium),
        const SizedBox(height: 14),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Cari produk',
            hintText: 'strap, ganci, hippers...',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: const Text('Semua'),
                selected: widget.category == null && _typeFilter == null,
                onSelected: (_) {
                  setState(() => _typeFilter = null);
                  context.go('/katalog');
                },
              ),
            ),
            for (final c in categories)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(c),
                  selected: widget.category == c,
                  onSelected: (_) =>
                      context.go('/katalog?cat=${Uri.encodeComponent(c)}'),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: const Text('Ready'),
                selected: _typeFilter == 'ready',
                onSelected: (v) =>
                    setState(() => _typeFilter = v ? 'ready' : null),
              ),
            ),
            ChoiceChip(
              label: const Text('Custom'),
              selected: _typeFilter == 'custom',
              onSelected: (v) =>
                  setState(() => _typeFilter = v ? 'custom' : null),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        if (list.isEmpty)
          const Padding(
              padding: EdgeInsets.all(32),
              child: Text('Produk tidak ditemukan.'))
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
