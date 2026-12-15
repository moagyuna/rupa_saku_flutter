import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/seed.dart';
import '../logic/pricing.dart';
import '../models/models.dart';
import '../state/providers.dart';
import '../theme.dart';
import '../widgets/app_shell.dart' show WhatsAppIcon;
import '../widgets/product_card.dart';
import '../widgets/top_mode_bar.dart';
import 'home_screen.dart' show openWhatsApp;

const _statuses = [
  'Baru',
  'Dikonfirmasi',
  'Dikerjakan',
  'Dikirim',
  'Selesai',
  'Batal',
];

class _ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');
    final formatted = digits.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

int? _parseDigits(String s) {
  final d = s.replaceAll(RegExp(r'[^0-9]'), '');
  return d.isEmpty ? null : int.tryParse(d);
}

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(ordersProvider);
    final activeOrders = orders
        .where((o) => o.status != 'Selesai' && o.status != 'Batal')
        .length;
    final newCustom = orders
        .where((o) => o.kind == 'custom' && (o.total == null || o.status == 'Baru'))
        .length;
    final wide = MediaQuery.sizeOf(context).width >= 820;

    final menuItems = [
      (Icons.dashboard_outlined, 'Dashboard', 0),
      (Icons.receipt_long_outlined, 'Pesanan', activeOrders),
      (Icons.brush_outlined, 'Custom Request', newCustom),
      (Icons.inventory_2_outlined, 'Produk', 0),
      (Icons.confirmation_number_outlined, 'Kode Promo', 0),
      (Icons.local_shipping_outlined, 'Ongkir', 0),
      (Icons.settings_outlined, 'Pengaturan', 0),
    ];

    Widget sidebar() => Container(
          width: 230,
          color: context.cs.surface,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/images/logo.png',
                      width: 34,
                      height: 34,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 10),
                    Text('Admin',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(color: context.rs.purpleInk)),
                  ],
                ),
              ),
              Divider(height: 1, color: context.rs.line),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(10),
                  children: [
                    for (var i = 0; i < menuItems.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          selected: _tab == i,
                          selectedTileColor: Theme.of(context).brightness ==
                                  Brightness.dark
                              ? context.rs.purpleSoft
                              : const Color(0xFFF0EBFA),
                          leading: Icon(
                            menuItems[i].$1,
                            color: _tab == i
                                ? context.rs.purpleInk
                                : context.rs.muted,
                          ),
                          title: Text(
                            menuItems[i].$2,
                            style: TextStyle(
                              fontWeight:
                                  _tab == i ? FontWeight.w800 : FontWeight.w600,
                              color: _tab == i
                                  ? context.rs.purpleInk
                                  : context.cs.onSurface,
                            ),
                          ),
                          trailing: menuItems[i].$3 > 0
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: context.cs.primary,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    '${menuItems[i].$3}',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800),
                                  ),
                                )
                              : null,
                          onTap: () {
                            setState(() => _tab = i);
                            if (!wide) Navigator.of(context).pop();
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );

    final body = switch (_tab) {
      0 => _DashboardTab(onSeeAllOrders: () => setState(() => _tab = 1)),
      1 => const _OrdersTab(),
      2 => const _CustomTab(),
      3 => const _ProductsTab(),
      4 => const _PromosTab(),
      5 => const _ShippingTab(),
      _ => const _SettingsTab(),
    };

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(wide ? 44 : 96),
        child: Column(
          children: [
            const TopModeBar(),
            if (!wide)
              Expanded(
                child: AppBar(
                  title: Text(menuItems[_tab].$2),
                  backgroundColor: context.cs.surface,
                  elevation: 0,
                ),
              ),
          ],
        ),
      ),
      drawer: wide ? null : Drawer(child: sidebar()),
      body: Row(
        children: [
          if (wide) ...[
            sidebar(),
            VerticalDivider(width: 1, color: context.rs.line),
          ],
          Expanded(
            child: Align(
              alignment: Alignment.topLeft,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: body,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 1. DASHBOARD
// ---------------------------------------------------------------------------
class _DashboardTab extends ConsumerWidget {
  const _DashboardTab({required this.onSeeAllOrders});
  final VoidCallback onSeeAllOrders;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersProvider);
    final products = ref.watch(allProductsProvider);

    final newCount = orders.where((o) => o.status == 'Baru').length;
    final procCount = orders
        .where((o) => o.status == 'Dikonfirmasi' || o.status == 'Dikerjakan')
        .length;
    final totalVal = orders
        .where((o) => o.status != 'Batal')
        .fold<int>(0, (s, o) => s + (o.total ?? 0));
    final lowStock =
        products.where((p) => p.isReady && (p.stock ?? 0) <= 5).length;

    final stats = [
      ('Pesanan baru', '$newCount', context.rs.purpleSoft, context.rs.purpleInk),
      ('Sedang diproses', '$procCount', context.rs.mintSoft, context.rs.greenInk),
      (
        'Nilai pesanan (tidak batal)',
        rupiah(totalVal),
        context.rs.purpleSoft,
        context.rs.purpleInk
      ),
      (
        'Stok menipis (<=5)',
        '$lowStock',
        context.rs.dangerSoft,
        context.rs.danger
      ),
    ];

    final best = List.of(products)..sort((a, b) => b.sold.compareTo(a.sold));
    final top4 = best.take(4).toList();
    final maxSold = top4.isEmpty ? 1 : (top4.first.sold == 0 ? 1 : top4.first.sold);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Dashboard', style: Theme.of(context).textTheme.displaySmall),
        const SizedBox(height: 16),
        LayoutBuilder(builder: (_, c) {
          final cols = c.maxWidth >= 760 ? 4 : 2;
          final w = ((c.maxWidth - (cols - 1) * 12) / cols).floorToDouble();
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final s in stats)
                SizedBox(
                  width: w,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.$1,
                              style: TextStyle(
                                  fontSize: 12.5,
                                  color: context.rs.muted,
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          Text(s.$2,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(color: s.$4)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        }),
        const SizedBox(height: 20),
        LayoutBuilder(builder: (_, c) {
          final wide = c.maxWidth >= 800;
          final recent = Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Pesanan terbaru',
                          style: Theme.of(context).textTheme.titleLarge),
                      TextButton(
                          onPressed: onSeeAllOrders,
                          child: const Text('Lihat semua')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final o in orders.take(6))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Row(children: [
                        Text(o.id,
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(o.name, overflow: TextOverflow.ellipsis),
                        ),
                        if (o.kind == 'custom')
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: context.rs.purpleSoft,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text('Custom',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: context.rs.purpleInk)),
                          ),
                      ]),
                      subtitle: Text(
                          o.total == null ? 'Belum dihargai' : rupiah(o.total!)),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: context.rs.mintSoft,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(o.status,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: context.rs.greenInk)),
                      ),
                    ),
                ],
              ),
            ),
          );

          final rightCol = Column(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pesanan per status',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 10),
                      for (final st in _statuses) ...[
                        Builder(builder: (_) {
                          final cnt =
                              orders.where((o) => o.status == st).length;
                          final frac =
                              orders.isEmpty ? 0.0 : cnt / orders.length;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(st,
                                        style: const TextStyle(fontSize: 12.5)),
                                    Text('$cnt',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                LinearProgressIndicator(
                                  value: frac,
                                  minHeight: 7,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Produk terlaris',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 10),
                      for (final p in top4) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                                child: Text(p.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12.5))),
                            Text('${p.sold} terjual',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 12)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                          value: p.sold / maxSold,
                          color: context.rs.green,
                          backgroundColor: context.rs.mintSoft,
                          minHeight: 7,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pemakaian kode promo',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Text(
                        '${ref.watch(promosProvider).where((p) => p.active).length} kode promo aktif saat ini.',
                        style: TextStyle(color: context.rs.muted),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );

          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: recent),
                const SizedBox(width: 16),
                Expanded(flex: 2, child: rightCol),
              ],
            );
          }
          return Column(children: [recent, const SizedBox(height: 16), rightCol]);
        }),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 2. PESANAN
// ---------------------------------------------------------------------------
class _OrdersTab extends ConsumerStatefulWidget {
  const _OrdersTab();

  @override
  ConsumerState<_OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends ConsumerState<_OrdersTab> {
  String _filter = 'Semua';

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(ordersProvider);
    final filtered = _filter == 'Semua'
        ? orders
        : orders.where((o) => o.status == _filter).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Text('Pesanan',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(
          'Klik baris untuk detail. Stok berkurang saat status berubah dari Baru ke Dikonfirmasi, dan kembali bila dibatalkan.',
          style: TextStyle(fontSize: 13.5, color: context.rs.muted),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final tab in ['Semua', ..._statuses]) ...[
                Builder(builder: (_) {
                  final cnt = tab == 'Semua'
                      ? orders.length
                      : orders.where((o) => o.status == tab).length;
                  final active = _filter == tab;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: () => setState(() => _filter = tab),
                      borderRadius: BorderRadius.circular(99),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: active
                              ? const Color(0xFF9F7BDD)
                              : context.cs.surface,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: active
                                ? const Color(0xFF9F7BDD)
                                : context.rs.line,
                          ),
                        ),
                        child: Text(
                          tab == 'Semua' ? 'Semua' : '$tab ($cnt)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: active ? Colors.white : context.cs.onSurface,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: LayoutBuilder(builder: (_, c) {
            if (c.maxWidth < 720) {
              return Column(
                children: [
                  for (final o in filtered)
                    ListTile(
                      title: Text('${o.id} Â· ${o.name}',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text(
                          '${o.date} Â· ${o.summary}\n${o.total == null ? 'Belum dihargai' : rupiah(o.total!)}'),
                      isThreeLine: true,
                      trailing: DropdownButton<String>(
                        value: o.status,
                        underline: const SizedBox.shrink(),
                        items: [
                          for (final s in _statuses)
                            DropdownMenuItem(value: s, child: Text(s))
                        ],
                        onChanged: (v) {
                          if (v == null) return;
                          ref.read(ordersProvider.notifier).state = [
                            for (final x in orders)
                              x.id == o.id
                                  ? LocalOrder(
                                      id: x.id,
                                      kind: x.kind,
                                      name: x.name,
                                      phone: x.phone,
                                      status: v,
                                      date: x.date,
                                      summary: x.summary,
                                      total: x.total,
                                      dest: x.dest,
                                      eta: x.eta,
                                      loc: 'Status diperbarui ke $v',
                                      locAt: 'Baru saja',
                                      log: [
                                        ...x.log,
                                        OrderLogEntry(
                                            status: v,
                                            loc: 'Status diperbarui ke $v',
                                            at: 'Baru saja')
                                      ],
                                    )
                                  : x
                          ];
                        },
                      ),
                    ),
                ],
              );
            }
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: c.maxWidth),
                child: DataTable(
                  columnSpacing: 16,
                  columns: const [
                    DataColumn(label: Text('NO.')),
                    DataColumn(label: Text('TANGGAL')),
                    DataColumn(label: Text('PELANGGAN')),
                    DataColumn(label: Text('ISI')),
                    DataColumn(label: Text('PROMO')),
                    DataColumn(label: Text('TOTAL')),
                    DataColumn(label: Text('STATUS')),
                  ],
                  rows: [
                    for (final o in filtered)
                      DataRow(
                        onSelectChanged: (_) => showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text('${o.id} Â· ${o.name}'),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Tanggal: ${o.date}'),
                                Text('No. WA: ${o.phone}'),
                                Text('Tujuan: ${o.dest}'),
                                const SizedBox(height: 8),
                                Text('Isi: ${o.summary}'),
                                const SizedBox(height: 8),
                                Text(
                                    'Total: ${o.total == null ? 'Belum dihargai' : rupiah(o.total!)}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                            actions: [
                              TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text('Tutup')),
                            ],
                          ),
                        ),
                        cells: [
                        DataCell(Text(o.id,
                            style:
                                const TextStyle(fontWeight: FontWeight.w800))),
                        DataCell(Text(o.date)),
                        DataCell(Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(o.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            Text(o.phone,
                                style: TextStyle(
                                    fontSize: 12, color: context.rs.muted)),
                          ],
                        )),
                        DataCell(Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (o.kind == 'custom')
                              Container(
                                margin: const EdgeInsets.only(right: 6),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: context.rs.purpleSoft,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text('Custom',
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: context.rs.purpleInk)),
                              ),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 180),
                              child: Text(o.summary,
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        )),
                        const DataCell(Text('-')),
                        DataCell(Text(
                            o.total == null
                                ? 'Belum dihargai'
                                : rupiah(o.total!),
                            style:
                                const TextStyle(fontWeight: FontWeight.w600))),
                        DataCell(
                          Container(
                            height: 34,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: const Color(0xFFD8D2EC), width: 1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: DropdownButton<String>(
                              value: o.status,
                              underline: const SizedBox.shrink(),
                              items: [
                                for (final s in _statuses)
                                  DropdownMenuItem(value: s, child: Text(s))
                              ],
                              onChanged: (v) {
                                if (v == null) return;
                                ref.read(ordersProvider.notifier).state = [
                                  for (final x in orders)
                                    x.id == o.id
                                        ? LocalOrder(
                                            id: x.id,
                                            kind: x.kind,
                                            name: x.name,
                                            phone: x.phone,
                                            status: v,
                                            date: x.date,
                                            summary: x.summary,
                                            total: x.total,
                                            dest: x.dest,
                                            eta: x.eta,
                                            loc: 'Status diperbarui ke $v',
                                            locAt: 'Baru saja',
                                            log: [
                                              ...x.log,
                                              OrderLogEntry(
                                                  status: v,
                                                  loc:
                                                      'Status diperbarui ke $v',
                                                  at: 'Baru saja')
                                            ],
                                          )
                                        : x
                                ];
                              },
                            ),
                          ),
                        ),
                      ]),
                  ],
                ),
              ),
            );
          }),
        ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 3. CUSTOM REQUEST
// ---------------------------------------------------------------------------
class _CustomTab extends ConsumerStatefulWidget {
  const _CustomTab();

  @override
  ConsumerState<_CustomTab> createState() => _CustomTabState();
}

class _CustomTabState extends ConsumerState<_CustomTab> {
  final Map<String, TextEditingController> _ctrls = {};

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(ordersProvider);
    final customs = orders.where((o) => o.kind == 'custom').toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Custom Request', style: Theme.of(context).textTheme.displaySmall),
        const SizedBox(height: 14),
        if (customs.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('Belum ada custom request.'),
            ),
          )
        else
          for (final o in customs) ...[
            Builder(builder: (_) {
              final ctrl = _ctrls.putIfAbsent(
                o.id,
                () => TextEditingController(
                    text: o.total != null ? '${o.total}' : ''),
              );
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset(
                          'assets/images/himmel.png',
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 80,
                            height: 80,
                            color: context.rs.surface2,
                            child: const Icon(Icons.image_outlined, size: 32),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('${o.id} Â· ${o.name}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                          Text('${o.date} Â· ${o.phone}',
                              style: TextStyle(
                                  fontSize: 12.5, color: context.rs.muted)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(o.summary),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: 190,
                            child: TextField(
                              controller: ctrl,
                              keyboardType: TextInputType.number,
                              inputFormatters: [_ThousandsFormatter()],
                              decoration: const InputDecoration(
                                labelText: 'Harga penawaran (Rp)',
                              ),
                            ),
                          ),
                          FilledButton(
                            onPressed: () {
                              final price = _parseDigits(ctrl.text);
                              if (price == null) return;
                              ref.read(ordersProvider.notifier).state = [
                                for (final x in orders)
                                  x.id == o.id
                                      ? LocalOrder(
                                          id: x.id,
                                          kind: x.kind,
                                          name: x.name,
                                          phone: x.phone,
                                          status: x.status,
                                          date: x.date,
                                          summary: x.summary,
                                          total: price,
                                          dest: x.dest,
                                          eta: x.eta,
                                          loc: 'Harga penawaran: ${rupiah(price)}',
                                          locAt: 'Baru saja',
                                          log: x.log,
                                        )
                                      : x
                              ];
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text(
                                        'Harga ${o.id} disimpan (${rupiah(price)})')),
                              );
                            },
                            child: const Text('Simpan harga'),
                          ),
                          DropdownButton<String>(
                            value: o.status,
                            items: [
                              for (final s in _statuses)
                                DropdownMenuItem(value: s, child: Text(s))
                            ],
                            onChanged: (v) {
                              if (v == null) return;
                              ref.read(ordersProvider.notifier).state = [
                                for (final x in orders)
                                  x.id == o.id
                                      ? LocalOrder(
                                          id: x.id,
                                          kind: x.kind,
                                          name: x.name,
                                          phone: x.phone,
                                          status: v,
                                          date: x.date,
                                          summary: x.summary,
                                          total: x.total,
                                          dest: x.dest,
                                          eta: x.eta,
                                          loc: x.loc,
                                          locAt: x.locAt,
                                          log: x.log,
                                        )
                                      : x
                              ];
                            },
                          ),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                                backgroundColor: context.rs.wa,
                                foregroundColor: const Color(0xFF08331B)),
                            onPressed: () => openWhatsApp(
                              o.phone.replaceAll(RegExp(r'[^0-9]'), ''),
                              'Halo ${o.name}, penawaran custom ${o.id}: ${ctrl.text.isNotEmpty ? rupiah(int.tryParse(ctrl.text) ?? 0) : ''}',
                            ),
                            icon: const WhatsAppIcon(size: 16),
                            label: const Text('WA pelanggan'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
            }),
          ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 4. PRODUK
// ---------------------------------------------------------------------------
class _ProductsTab extends ConsumerWidget {
  const _ProductsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(allProductsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Produk', style: Theme.of(context).textTheme.displaySmall),
            FilledButton.icon(
              onPressed: () => _openForm(context, ref, null),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah Produk'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        for (final p in products)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: SizedBox(
                width: 48,
                height: 48,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: ProductImage(p),
                ),
              ),
              title: Text(p.name,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(
                  '${p.cat} Â· ${p.price != null ? rupiah(p.price!) : 'Custom'} Â· ${p.isReady ? 'Stok ${p.stock ?? 0}' : 'sesuai pesanan'}'),
              trailing: Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Switch(
                    value: p.show,
                    onChanged: (v) {
                      ref.read(allProductsProvider.notifier).state = [
                        for (final x in products)
                          x.id == p.id
                              ? Product(
                                  id: x.id,
                                  name: x.name,
                                  cat: x.cat,
                                  type: x.type,
                                  price: x.price,
                                  stock: x.stock,
                                  imageUrl: x.imageUrl,
                                  show: v,
                                  desc: x.desc,
                                  sold: x.sold,
                                )
                              : x
                      ];
                    },
                  ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _openForm(context, ref, p),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFFCE8EC),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: TextButton(
                        onPressed: () {
                          ref.read(allProductsProvider.notifier).state =
                              products.where((x) => x.id != p.id).toList();
                        },
                        child: const Text('Hapus',
                            style: TextStyle(
                                color: Color(0xFFC93B5E),
                                fontWeight: FontWeight.w700)),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _openForm(BuildContext context, WidgetRef ref, Product? existing) {
    final name = TextEditingController(text: existing?.name ?? '');
    final price = TextEditingController(
        text: existing?.price != null
            ? existing!.price
                .toString()
                .replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
                    (m) => '${m[1]}.')
            : '');
    final stock = TextEditingController(
        text: existing?.stock != null ? '${existing!.stock}' : '5');
    final desc = TextEditingController(text: existing?.desc ?? '');
    String cat = existing?.cat ?? categories.first;
    ProductType type = existing?.type ?? ProductType.ready;
    Uint8List? pickedBytes;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        existing == null ? 'Produk baru' : 'Edit produk',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Nama produk'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: cat,
                          decoration:
                              const InputDecoration(labelText: 'Kategori'),
                          items: [
                            for (final c in categories)
                              DropdownMenuItem(value: c, child: Text(c))
                          ],
                          onChanged: (v) => setS(() => cat = v ?? cat),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<ProductType>(
                          initialValue: type,
                          decoration: const InputDecoration(labelText: 'Tipe'),
                          items: const [
                            DropdownMenuItem(
                                value: ProductType.ready,
                                child: Text('Ready stock')),
                            DropdownMenuItem(
                                value: ProductType.custom,
                                child: Text('Custom')),
                          ],
                          onChanged: (v) => setS(() => type = v ?? type),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: price,
                          keyboardType: TextInputType.number,
                          inputFormatters: [_ThousandsFormatter()],
                          decoration:
                              const InputDecoration(labelText: 'Harga (Rp)'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: stock,
                          enabled: type == ProductType.ready,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Stok (tipe Ready)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: context.rs.purpleSoft.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: const Color(0xFF9F7BDD), width: 1.5),
                    ),
                    child: Row(
                      children: [
                        if (pickedBytes != null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.memory(
                              pickedBytes!,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                            ),
                          )
                        else if (existing != null)
                          SizedBox(
                            width: 48,
                            height: 48,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: ProductImage(existing),
                            ),
                          )
                        else
                          const Icon(Icons.image_outlined,
                              size: 32, color: Color(0xFF6B49B8)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            pickedBytes != null
                                ? 'Foto baru dipilih'
                                : 'Foto produk',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final res = await FilePicker.platform.pickFiles(
                              type: FileType.image,
                              withData: true,
                            );
                            if (res != null && res.files.single.bytes != null) {
                              setS(() => pickedBytes = res.files.single.bytes);
                            }
                          },
                          icon: const Icon(Icons.upload_outlined, size: 16),
                          label: const Text('Pilih foto'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: desc,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Deskripsi'),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        if (name.text.trim().isEmpty) return;
                        final list = ref.read(allProductsProvider);
                        final item = Product(
                          id: existing?.id ??
                              'p-${DateTime.now().millisecondsSinceEpoch}',
                          name: name.text.trim(),
                          cat: cat,
                          type: type,
                          price: _parseDigits(price.text),
                          stock: type == ProductType.ready
                              ? int.tryParse(stock.text.trim()) ?? 0
                              : null,
                          imageUrl: existing?.imageUrl ?? '',
                          imageBytes: pickedBytes ?? existing?.imageBytes,
                          show: existing?.show ?? true,
                          desc: desc.text.trim(),
                          sold: existing?.sold ?? 0,
                        );
                        ref.read(allProductsProvider.notifier).state =
                            existing == null
                                ? [item, ...list]
                                : [
                                    for (final x in list)
                                      x.id == item.id ? item : x
                                  ];
                        Navigator.pop(ctx);
                      },
                      child: const Text('Simpan produk'),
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

// ---------------------------------------------------------------------------
// 5. KODE PROMO
// ---------------------------------------------------------------------------
class _PromosTab extends ConsumerWidget {
  const _PromosTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final promos = ref.watch(promosProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Kode Promo', style: Theme.of(context).textTheme.displaySmall),
            FilledButton.icon(
              onPressed: () => _openForm(context, ref, null),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah Kode'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        for (final p in promos)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              title: Text(p.code,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(
                  '${switch (p.type) {
                    PromoType.percent => '${p.value}% (Persen)',
                    PromoType.nominal => '${rupiah(p.value)} (Potongan Rp)',
                    PromoType.ongkir => 'Gratis Ongkir',
                  }} Â· min. ${rupiah(p.minSpend)}'),
              trailing: Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Switch(
                    value: p.active,
                    onChanged: (v) {
                      ref.read(promosProvider.notifier).state = [
                        for (final x in promos)
                          x.code == p.code
                              ? Promo(
                                  code: x.code,
                                  type: x.type,
                                  value: x.value,
                                  minSpend: x.minSpend,
                                  active: v,
                                  expires: x.expires,
                                  badgeProductIds: x.badgeProductIds,
                                )
                              : x
                      ];
                    },
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline, color: context.cs.error),
                    onPressed: () {
                      ref.read(promosProvider.notifier).state =
                          promos.where((x) => x.code != p.code).toList();
                    },
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _openForm(BuildContext context, WidgetRef ref, Promo? existing) {
    final code = TextEditingController(text: existing?.code ?? '');
    final val = TextEditingController(text: '${existing?.value ?? 10}');
    final min = TextEditingController(text: '${existing?.minSpend ?? 0}');
    PromoType type = existing?.type ?? PromoType.percent;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Tambah Kode Promo'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: code,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Kode')),
              const SizedBox(height: 10),
              DropdownButtonFormField<PromoType>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Jenis'),
                items: const [
                  DropdownMenuItem(
                      value: PromoType.percent, child: Text('Persen (%)')),
                  DropdownMenuItem(
                      value: PromoType.nominal, child: Text('Potongan Rp')),
                  DropdownMenuItem(
                      value: PromoType.ongkir, child: Text('Gratis ongkir')),
                ],
                onChanged: (v) => setS(() => type = v ?? type),
              ),
              const SizedBox(height: 10),
              TextField(
                  controller: val,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Nilai')),
              const SizedBox(height: 10),
              TextField(
                  controller: min,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Min. belanja')),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal')),
            FilledButton(
              onPressed: () {
                if (code.text.trim().isEmpty) return;
                final list = ref.read(promosProvider);
                final item = Promo(
                  code: code.text.trim().toUpperCase(),
                  type: type,
                  value: int.tryParse(val.text.trim()) ?? 0,
                  minSpend: int.tryParse(min.text.trim()) ?? 0,
                  active: true,
                );
                ref.read(promosProvider.notifier).state = [item, ...list];
                Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 6. ONGKIR
// ---------------------------------------------------------------------------
class _ShippingTab extends ConsumerStatefulWidget {
  const _ShippingTab();

  @override
  ConsumerState<_ShippingTab> createState() => _ShippingTabState();
}

class _ShippingTabState extends ConsumerState<_ShippingTab> {
  late final TextEditingController _freeMin;

  @override
  void initState() {
    super.initState();
    _freeMin = TextEditingController(
        text: '${ref.read(settingsProvider).freeShipMin}');
  }

  @override
  void dispose() {
    _freeMin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final zones = ref.watch(allZonesProvider);
    final s = ref.watch(settingsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Ongkir', style: Theme.of(context).textTheme.displaySmall),
            FilledButton.icon(
              onPressed: () => _openZoneForm(context, ref),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah Wilayah'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _freeMin,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText:
                          'Gratis ongkir untuk belanja minimal (Rp, 0 = mati)',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: () {
                    final v = int.tryParse(_freeMin.text.trim()) ?? 0;
                    ref.read(settingsProvider.notifier).state = StoreSettings(
                      shop: s.shop,
                      slogan: s.slogan,
                      heroSub: s.heroSub,
                      announce: s.announce,
                      wa: s.wa,
                      email: s.email,
                      freeShipMin: v,
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Batas gratis ongkir disimpan')),
                    );
                  },
                  child: const Text('Simpan'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        for (final z in zones)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(z.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                            Text('${rupiah(z.cost)} Â· Estimasi ${z.eta}',
                                style: TextStyle(
                                    fontSize: 12.5, color: context.rs.muted)),
                          ],
                        ),
                      ),
                      Switch(
                        value: z.active,
                        onChanged: (v) {
                          ref.read(allZonesProvider.notifier).state = [
                            for (final x in zones)
                              x.id == z.id
                                  ? ShippingZone(
                                      id: x.id,
                                      name: x.name,
                                      cost: x.cost,
                                      eta: x.eta,
                                      active: v,
                                      cityRates: x.cityRates,
                                      cities: x.cities,
                                    )
                                  : x
                          ];
                        },
                      ),
                      OutlinedButton(
                        onPressed: () => _openZoneForm(context, ref),
                        child: const Text('Edit'),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFFCE8EC),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: TextButton(
                          onPressed: () {
                            ref.read(allZonesProvider.notifier).state =
                                zones.where((x) => x.id != z.id).toList();
                          },
                          child: const Text('Hapus',
                              style: TextStyle(
                                  color: Color(0xFFC93B5E),
                                  fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                  if (z.cityRates.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final e in z.cityRates.entries)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: context.rs.purpleSoft,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              '${e.key} ${rupiah(e.value)}',
                              style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: context.rs.purpleInk),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _openZoneForm(BuildContext context, WidgetRef ref) {
    final name = TextEditingController();
    final cost = TextEditingController(text: '25000');
    final eta = TextEditingController(text: '3-5 hari');
    final cities = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Tambah Wilayah'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Nama provinsi')),
            const SizedBox(height: 10),
            TextField(
                controller: cost,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Tarif dasar (Rp)')),
            const SizedBox(height: 10),
            TextField(
                controller: eta,
                decoration: const InputDecoration(labelText: 'Estimasi tiba')),
            const SizedBox(height: 10),
            TextField(
                controller: cities,
                decoration: const InputDecoration(
                    labelText: 'Kota (pisahkan dengan koma)')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              if (name.text.trim().isEmpty) return;
              final list = ref.read(allZonesProvider);
              final cityList = cities.text
                  .split(',')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              final z = ShippingZone(
                id: 'z-${DateTime.now().millisecondsSinceEpoch}',
                name: name.text.trim(),
                cost: int.tryParse(cost.text.trim()) ?? 25000,
                eta: eta.text.trim(),
                active: true,
                cities: cityList,
              );
              ref.read(allZonesProvider.notifier).state = [z, ...list];
              Navigator.pop(context);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 7. PENGATURAN
// ---------------------------------------------------------------------------
class _SettingsTab extends ConsumerStatefulWidget {
  const _SettingsTab();

  @override
  ConsumerState<_SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends ConsumerState<_SettingsTab> {
  late final TextEditingController _shop, _ann, _slogan, _sub, _wa, _email;

  @override
  void initState() {
    super.initState();
    final s = ref.read(settingsProvider);
    _shop = TextEditingController(text: s.shop);
    _ann = TextEditingController(text: s.announce);
    _slogan = TextEditingController(text: s.slogan);
    _sub = TextEditingController(text: s.heroSub);
    _wa = TextEditingController(text: s.wa);
    _email = TextEditingController(text: s.email);
  }

  @override
  void dispose() {
    for (final c in [_shop, _ann, _slogan, _sub, _wa, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(settingsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Pengaturan', style: Theme.of(context).textTheme.displaySmall),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                    controller: _shop,
                    decoration: const InputDecoration(labelText: 'Nama toko')),
                const SizedBox(height: 10),
                TextField(
                    controller: _ann,
                    decoration: const InputDecoration(
                        labelText: 'Teks pengumuman (bar ungu paling atas)')),
                const SizedBox(height: 10),
                TextField(
                    controller: _slogan,
                    decoration: const InputDecoration(
                        labelText: 'Slogan di bawah nama toko')),
                const SizedBox(height: 10),
                TextField(
                    controller: _sub,
                    maxLines: 2,
                    decoration:
                        const InputDecoration(labelText: 'Subjudul hero')),
                const SizedBox(height: 10),
                TextField(
                    controller: _wa,
                    decoration: const InputDecoration(
                        labelText: 'Nomor WhatsApp (format 62...)')),
                const SizedBox(height: 10),
                TextField(
                    controller: _email,
                    decoration: const InputDecoration(labelText: 'Email toko')),
                const SizedBox(height: 16),
                Row(
                  children: [
                    FilledButton(
                      onPressed: () {
                        ref.read(settingsProvider.notifier).state =
                            StoreSettings(
                          shop: _shop.text.trim(),
                          announce: _ann.text.trim(),
                          slogan: _slogan.text.trim(),
                          heroSub: _sub.text.trim(),
                          wa: _wa.text.trim(),
                          email: _email.text.trim(),
                          freeShipMin: s.freeShipMin,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Pengaturan disimpan')),
                        );
                      },
                      child: const Text('Simpan'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: context.rs.dangerSoft,
                        foregroundColor: context.rs.danger,
                      ),
                      onPressed: () {
                        ref.read(settingsProvider.notifier).state =
                            const StoreSettings();
                        ref.read(allProductsProvider.notifier).state =
                            List.of(seedProducts);
                        ref.read(promosProvider.notifier).state =
                            List.of(seedPromos);
                        ref.read(allZonesProvider.notifier).state =
                            List.of(seedZones);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Data contoh direset ulang')),
                        );
                      },
                      child: const Text('Reset data contoh'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Gambar tampilan',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'Ganti logo, foto hero, dan gambar kategori yang tampil di beranda pelanggan.',
                  style: TextStyle(color: context.rs.muted),
                ),
                const SizedBox(height: 14),
                LayoutBuilder(builder: (_, c) {
                  final cols = c.maxWidth >= 700 ? 3 : 2;
                  final w =
                      ((c.maxWidth - (cols - 1) * 12) / cols).floorToDouble();
                  final imgs = ref.watch(displayImagesProvider);
                  const slots = [
                    ('logo', 'Logo toko', 'Header, footer, dan menu admin',
                        Color(0xFFE4FAF0), 'assets/images/logo.png'),
                    ('hero1', 'Foto hero 1', 'Beranda, foto kiri',
                        Color(0xFFEEE6FB), 'assets/images/gantung.png'),
                    ('hero2', 'Foto hero 2', 'Beranda, foto besar',
                        Color(0xFFD8E8FB), 'assets/images/himmel.png'),
                    ('hero3', 'Foto hero 3', 'Beranda, foto bawah',
                        Color(0xFFFFE3D3), 'assets/images/anabul_balon.png'),
                    ('cat0', 'Kategori: Phone Strap',
                        'Kartu kategori di beranda', Color(0xFFFFE3D3),
                        'assets/images/gantung.png'),
                    ('cat1', 'Kategori: Ganci', 'Kartu kategori di beranda',
                        Color(0xFFBDF3DA), 'assets/images/himmel.png'),
                    ('cat2', 'Kategori: Hippers', 'Kartu kategori di beranda',
                        Color(0xFFEEE6FB), 'assets/images/anabul_balon.png'),
                    ('cat3', 'Kategori: Bag Charm', 'Kartu kategori di beranda',
                        Color(0xFFD8E8FB), 'assets/images/bagcharm.png'),
                  ];
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final slot in slots)
                        SizedBox(
                          width: w,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: slot.$4,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: context.rs.line),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: imgs[slot.$1] != null
                                          ? Image.memory(
                                              imgs[slot.$1]!,
                                              width: 44,
                                              height: 44,
                                              fit: BoxFit.cover,
                                            )
                                          : Image.asset(
                                              slot.$5,
                                              width: 44,
                                              height: 44,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) =>
                                                  Container(
                                                width: 44,
                                                height: 44,
                                                color: Colors.white,
                                                child: const Icon(
                                                    Icons.image_outlined,
                                                    color: Color(0xFF6B49B8)),
                                              ),
                                            ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(slot.$2,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF2B2350))),
                                          Text(slot.$3,
                                              style: const TextStyle(
                                                  fontSize: 11.5,
                                                  color: Color(0xFF5A527A))),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton(
                                    onPressed: () async {
                                      final res =
                                          await FilePicker.platform.pickFiles(
                                        type: FileType.image,
                                        withData: true,
                                      );
                                      if (res != null &&
                                          res.files.single.bytes != null) {
                                        ref
                                            .read(
                                                displayImagesProvider.notifier)
                                            .state = {
                                          ...imgs,
                                          slot.$1: res.files.single.bytes!,
                                        };
                                      }
                                    },
                                    child: const Text('Ganti foto'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
