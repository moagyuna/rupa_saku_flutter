import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../logic/pricing.dart';
import '../state/providers.dart';
import '../theme.dart';
import '../widgets/clay_animations.dart';
import '../widgets/responsive.dart';
import 'cart_screen.dart' show showOrderInvoiceDialog;

class TrackScreen extends ConsumerStatefulWidget {
  const TrackScreen({super.key, this.initialId});
  final String? initialId;

  @override
  ConsumerState<TrackScreen> createState() => _TrackScreenState();
}

class _TrackScreenState extends ConsumerState<TrackScreen> {
  late final TextEditingController _ctrl;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _query = (widget.initialId ?? '').trim().toUpperCase();
    _ctrl = TextEditingController(text: _query);
  }

  @override
  void didUpdateWidget(covariant TrackScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialId != oldWidget.initialId &&
        (widget.initialId ?? '').isNotEmpty) {
      _query = widget.initialId!.trim().toUpperCase();
      _ctrl.text = _query;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _search() {
    setState(() => _query = _ctrl.text.trim().toUpperCase());
  }

  @override
  Widget build(BuildContext context) {
    final rs = context.rs;
    final order = _query.isEmpty
        ? null
        : ref.watch(ordersProvider.notifier).findById(_query);
    final missed = _query.isNotEmpty && order == null;

    const flow = ['Baru', 'Dikonfirmasi', 'Dikerjakan', 'Dikirim', 'Selesai'];

    return PageWrap(
      vertical: 28,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Lacak Pesanan',
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(fontSize: 34),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Nomor pesanan',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 13.5),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _ctrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        hintText: 'contoh: RS-1002',
                      ),
                      onSubmitted: (_) => _search(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: _search,
                child: const Text('Cari'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (order != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        SelectableText(
                          order.id,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        _StatusChip(order.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${order.date} · ${order.kind == 'custom' ? 'Custom order' : 'Pesanan katalog'}',
                      style: TextStyle(
                          color: rs.muted, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 16),
                    if (order.status == 'Batal')
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: rs.dangerSoft,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'Pesanan dibatalkan.',
                          style: TextStyle(
                              color: rs.danger, fontWeight: FontWeight.w700),
                        ),
                      )
                    else
                      Row(
                        children: [
                          for (var i = 0; i < flow.length; i++)
                            Expanded(
                              child: Column(
                                children: [
                                  Container(
                                    height: 8,
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 3),
                                    decoration: BoxDecoration(
                                      color: i <= flow.indexOf(order.status)
                                          ? context.cs.primary
                                          : rs.line,
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    flow[i],
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: i <= flow.indexOf(order.status)
                                          ? rs.purpleInk
                                          : rs.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    if (order.status != 'Batal') ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: rs.mintSoft,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.location_on_outlined,
                                color: rs.greenInk, size: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Lokasi saat ini${order.locAt.isNotEmpty ? ' · diperbarui ${order.locAt}' : ''}',
                                    style: TextStyle(
                                      color: rs.muted,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    order.loc.isNotEmpty
                                        ? order.loc
                                        : _defaultLoc(order.status, order.dest),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontSize: 16),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (order.dest.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text('Kalimantan Selatan',
                                style: TextStyle(
                                    color: rs.muted,
                                    fontWeight: FontWeight.w800)),
                            Icon(Icons.arrow_forward,
                                size: 16, color: rs.muted),
                            Text(order.dest,
                                style: TextStyle(
                                    color: rs.muted,
                                    fontWeight: FontWeight.w800)),
                            if (order.eta.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: rs.surface2,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  'Estimasi ${order.eta}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: rs.muted,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                      if (order.log.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text('Riwayat perjalanan',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 10),
                        for (final entry in order.log.reversed)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  margin: const EdgeInsets.only(top: 5),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: entry == order.log.last
                                        ? context.cs.primary
                                        : rs.line,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(entry.loc,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w800)),
                                      Text('${entry.at} · ${entry.status}',
                                          style: TextStyle(
                                              color: rs.muted,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12.5)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ],
                    if (order.trackingNumber?.trim().isNotEmpty == true) ...[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: rs.purpleSoft,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Informasi pengiriman',
                              style: TextStyle(
                                color: rs.purpleInk,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text('Kurir: ${order.courier ?? 'Kurir'}'),
                            Row(
                              children: [
                                Expanded(
                                  child: SelectableText(
                                    'No. Resi: ${order.trackingNumber}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Salin nomor resi',
                                  onPressed: () async {
                                    await Clipboard.setData(
                                      ClipboardData(
                                        text: order.trackingNumber!,
                                      ),
                                    );
                                    if (context.mounted) {
                                      showClayToast(
                                        context,
                                        'Nomor resi disalin',
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.copy_outlined),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                onPressed: () => showOrderInvoiceDialog(
                                  context,
                                  order,
                                  storeWhatsApp: ref.read(settingsProvider).wa,
                                  whatsappTarget: order.phone,
                                  products: ref.read(productsProvider),
                                  logoBytes:
                                      ref.read(displayImagesProvider)['logo'],
                                ),
                                icon: const Icon(Icons.receipt_long_outlined),
                                label: const Text('Detail / Struk'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    SelectionArea(child: Text(order.summary)),
                    const SizedBox(height: 12),
                    Divider(color: rs.line),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Total',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        Flexible(
                          child: Text(
                            order.kind == 'custom' && order.quote == null
                                ? 'Menunggu harga dari admin'
                                : rupiah(order.total),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: rs.purpleInk),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )
          else if (missed)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: rs.dangerSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Nomor pesanan tidak ditemukan. Cek lagi penulisannya.',
                style: TextStyle(color: rs.danger, fontWeight: FontWeight.w700),
              ),
            )
          else
            Text(
              'Masukkan nomor pesanan yang kamu terima setelah checkout (contoh: RS-1001, RS-1002, RS-1003, RS-1004).',
              style: TextStyle(color: rs.muted, fontWeight: FontWeight.w700),
            ),
        ],
      ),
    );
  }

  String _defaultLoc(String st, String dest) => switch (st) {
        'Baru' => 'Pesanan diterima Rupa Saku Clay',
        'Dikonfirmasi' => 'Pesanan dikonfirmasi admin, menunggu dikerjakan',
        'Dikerjakan' =>
          'Sedang dikerjakan oleh Rupa Saku Clay, Kalimantan Selatan',
        'Dikirim' => 'Paket diserahkan ke kurir di Kalimantan Selatan',
        'Selesai' =>
          'Paket sampai di tujuan${dest.isNotEmpty ? ': $dest' : ''}',
        'Batal' => 'Pesanan dibatalkan',
        _ => '',
      };
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.status);
  final String status;

  @override
  Widget build(BuildContext context) {
    final rs = context.rs;
    final (bg, fg) = switch (status) {
      'Selesai' => (rs.mintSoft, rs.greenInk),
      'Batal' => (rs.dangerSoft, rs.danger),
      'Baru' => (const Color(0xFFFFF1CC), const Color(0xFF9A6500)),
      _ => (rs.purpleSoft, rs.purpleInk),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Text(status,
          style:
              TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: fg)),
    );
  }
}
