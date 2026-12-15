import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../logic/pricing.dart';
import '../state/providers.dart';
import '../theme.dart';
import '../widgets/product_card.dart';
import '../widgets/responsive.dart';
import 'home_screen.dart' show openWhatsApp;

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});
  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  final _promo = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _addr = TextEditingController();

  @override
  void dispose() {
    for (final c in [_promo, _name, _phone, _addr]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(cartProvider);
    final products = ref.watch(productsProvider);
    final totals = ref.watch(cartTotalsProvider);
    final zones = ref.watch(zonesProvider);
    final zoneId = ref.watch(zoneIdProvider);
    final city = ref.watch(cityProvider);
    final settings = ref.watch(settingsProvider);
    final zone = zones.where((z) => z.id == zoneId).firstOrNull;
    final wide = isWide(context);

    if (items.isEmpty) {
      return PageWrap(
        vertical: 60,
        child: Column(children: [
          Text('Keranjang masih kosong',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          FilledButton(
              onPressed: () => context.go('/katalog'),
              child: const Text('Lihat Katalog')),
        ]),
      );
    }

    final list = Column(children: [
      for (final it in items)
        Builder(builder: (_) {
          final p = productById(products, it.productId);
          if (p == null) return const SizedBox.shrink();
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(children: [
                SizedBox(
                    width: 72,
                    height: 72,
                    child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: ProductImage(p))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.name, style: Theme.of(context).textTheme.titleMedium),
                    Text(rupiah(p.price), style: TextStyle(color: context.rs.muted)),
                    Row(children: [
                      IconButton(
                          onPressed: () => ref.read(cartProvider.notifier).change(p.id, -1),
                          icon: const Icon(Icons.remove_circle_outline)),
                      Text('${it.qty}',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      IconButton(
                          onPressed: () => ref.read(cartProvider.notifier).change(p.id, 1),
                          icon: const Icon(Icons.add_circle_outline)),
                    ]),
                  ]),
                ),
                TextButton(
                    onPressed: () => ref.read(cartProvider.notifier).remove(p.id),
                    child: Text('Hapus', style: TextStyle(color: context.cs.error))),
              ]),
            ),
          );
        }),
    ].expand((w) => [w, const SizedBox(height: 12)]).toList());

    final summary = Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Pengiriman', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nama')),
          const SizedBox(height: 10),
          TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'No. WhatsApp')),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: zoneId,
            decoration: const InputDecoration(labelText: 'Provinsi'),
            items: [for (final z in zones) DropdownMenuItem(value: z.id, child: Text(z.name))],
            onChanged: (v) {
              ref.read(zoneIdProvider.notifier).state = v;
              ref.read(cityProvider.notifier).state = null;
            },
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            key: ValueKey(zoneId),
            initialValue: city,
            decoration: const InputDecoration(labelText: 'Kota'),
            items: [for (final c in zone?.cities ?? const <String>[]) DropdownMenuItem(value: c, child: Text(c))],
            onChanged: zone == null ? null : (v) => ref.read(cityProvider.notifier).state = v,
          ),
          const SizedBox(height: 10),
          TextField(
              controller: _addr,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Alamat lengkap')),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _promo,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                    labelText: 'Kode promo', errorText: totals.promoError),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
                onPressed: () =>
                    ref.read(promoCodeProvider.notifier).state = _promo.text,
                child: const Text('Pakai')),
          ]),
          const Divider(height: 28),
          _Row('Subtotal', rupiah(totals.subtotal)),
          if (totals.discount > 0)
            _Row('Diskon ${totals.promo?.code ?? ''}', '− ${rupiah(totals.discount)}',
                color: context.rs.greenInk),
          _Row('Ongkir${city != null ? ' ($city)' : ''}',
              zone == null || city == null
                  ? 'pilih provinsi & kota'
                  : totals.shipping == 0 ? 'GRATIS' : rupiah(totals.shipping)),
          const Divider(height: 28),
          _Row('Total', rupiah(totals.total), big: true),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _checkout(settings.wa, products, items, totals, zone, city),
              icon: const Icon(Icons.chat_bubble_outline, size: 18),
              label: const Text('Pesan via WhatsApp'),
            ),
          ),
          // TODO: simpan pesanan ke koleksi `orders` (Firestore) sebelum membuka WhatsApp,
          // lalu arahkan ke halaman sukses berisi nomor pesanan (RS-xxxxx).
        ]),
      ),
    );

    return PageWrap(
      vertical: 28,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Keranjang', style: Theme.of(context).textTheme.displayMedium),
        const SizedBox(height: 16),
        if (wide)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 3, child: list),
            const SizedBox(width: 20),
            Expanded(flex: 2, child: summary),
          ])
        else ...[list, summary],
      ]),
    );
  }

  void _checkout(String wa, products, items, totals, zone, city) {
    final messenger = ScaffoldMessenger.of(context);
    if (_name.text.trim().isEmpty || _phone.text.trim().isEmpty || _addr.text.trim().isEmpty) {
      messenger.showSnackBar(const SnackBar(content: Text('Lengkapi nama, nomor WhatsApp, dan alamat dulu')));
      return;
    }
    if (zone == null || city == null) {
      messenger.showSnackBar(const SnackBar(content: Text('Pilih provinsi dan kota dulu')));
      return;
    }
    final lines = [
      for (final it in items)
        '${productById(products, it.productId)?.name} x${it.qty}',
    ].join(', ');
    openWhatsApp(
        wa,
        'Halo Rupa Saku, saya mau pesan atas nama ${_name.text.trim()}: $lines. '
        'Total ${rupiah(totals.total)} (ongkir ke $city, ${zone.name}). '
        'Alamat: ${_addr.text.trim()}');
    ref.read(cartProvider.notifier).clear();
    messenger.showSnackBar(
      const SnackBar(content: Text('Pesanan diteruskan ke WhatsApp & keranjang dikosongkan')),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.big = false, this.color});
  final String label, value;
  final bool big;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: TextStyle(fontSize: big ? 18 : 15, fontWeight: big ? FontWeight.w800 : FontWeight.w600)),
          Text(value, style: TextStyle(fontSize: big ? 18 : 15, fontWeight: FontWeight.w800, color: color)),
        ]),
      );
}
