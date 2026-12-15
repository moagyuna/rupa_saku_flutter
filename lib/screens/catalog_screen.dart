import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/seed.dart';
import '../models/models.dart';
import '../state/providers.dart';
import '../widgets/product_card.dart';
import '../widgets/responsive.dart';
import '../widgets/clay_animations.dart';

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
          onChanged: (_) {
            setState(() {});
          },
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
              child: _FilterPill(
                label: 'Semua',
                selected: widget.category == null && _typeFilter == null,
                onTap: () {
                  setState(() => _typeFilter = null);
                  context.go('/katalog');
                },
              ),
            ),
            for (final c in categories)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _FilterPill(
                  label: c,
                  selected: widget.category == c,
                  onTap: () =>
                      context.go('/katalog?cat=${Uri.encodeComponent(c)}'),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _FilterPill(
                label: 'Ready',
                selected: _typeFilter == 'ready',
                onTap: () => setState(() =>
                    _typeFilter = _typeFilter == 'ready' ? null : 'ready'),
              ),
            ),
            _FilterPill(
              label: 'Custom',
              selected: _typeFilter == 'custom',
              onTap: () => setState(() =>
                  _typeFilter = _typeFilter == 'custom' ? null : 'custom'),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        list.isEmpty
            ? NaturalEmptyState(
                key: const ValueKey('catalog-empty'),
                message: 'Produk tidak ditemukan.',
                actionLabel: 'Hapus filter',
                onAction: () {
                  _search.clear();
                  setState(() {
                    _typeFilter = null;
                  });
                  context.go('/katalog');
                },
              )
            : GridView.builder(
                key: const ValueKey('catalog-products'),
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

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: selected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              label,
              key: ValueKey(selected),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected
                    ? Theme.of(context).colorScheme.onPrimary
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ),
      );
}
