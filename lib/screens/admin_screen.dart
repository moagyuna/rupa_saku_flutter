import 'dart:convert';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/seed.dart';
import '../logic/pricing.dart';
import '../models/models.dart';
import '../state/display_image_storage.dart';
import '../state/app_storage.dart';
import '../state/providers.dart';
import '../theme.dart';
import '../widgets/app_shell.dart' show MobilePreviewToggle, WhatsAppIcon;
import '../widgets/clay_animations.dart';
import '../widgets/product_card.dart';
import '../widgets/top_mode_bar.dart';
import 'cart_screen.dart' show showOrderInvoiceDialog;
import 'home_screen.dart' show openWhatsApp;

@JS('document.createElement')
external _DownloadAnchor _createDownloadAnchor(String tagName);

@JS('document.body.appendChild')
external JSAny? _appendDownloadAnchor(_DownloadAnchor anchor);

@JS('document.body.removeChild')
external JSAny? _removeDownloadAnchor(_DownloadAnchor anchor);

@JS()
@staticInterop
class _DownloadAnchor {}

extension _DownloadAnchorOperations on _DownloadAnchor {
  external set href(String value);
  external set download(String value);
  external void click();
}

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

List<String> _parseCityNames(String value) {
  final cities = <String>[];
  for (final city in value.split(',').map((item) => item.trim())) {
    if (city.isNotEmpty &&
        !cities
            .any((existing) => existing.toLowerCase() == city.toLowerCase())) {
      cities.add(city);
    }
  }
  return cities;
}

String _formatThousands(int value) => value.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );

String _orderTotalLabel(LocalOrder order) =>
    order.kind == 'custom' && order.total == 0
        ? 'Belum dihargai'
        : rupiah(order.total);

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  int _tab = 0;
  bool _sidebarOpen = true;
  bool _settingsDirty = false;
  bool _mobilePreviewEnabled = false;
  final GlobalKey<_SettingsTabState> _settingsKey =
      GlobalKey<_SettingsTabState>();

  Future<void> _openMoreTabs() async {
    final selectedTab = await showModalBottomSheet<int>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Lainnya',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 4, label: Text('Promo')),
                  ButtonSegment(value: 5, label: Text('Ongkir')),
                  ButtonSegment(value: 6, label: Text('Pengaturan')),
                ],
                selected: {_tab >= 4 ? _tab : 4},
                onSelectionChanged: (selection) =>
                    Navigator.of(sheetContext).pop(selection.first),
              ),
            ],
          ),
        ),
      ),
    );
    if (selectedTab != null) await _requestTab(selectedTab);
  }

  Future<void> _requestTab(int nextTab) async {
    if (nextTab == _tab) return;
    if (_tab == 6 && _settingsDirty) {
      final result = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Simpan perubahan pengaturan?'),
          content: const Text('Ada perubahan yang belum disimpan.'),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(
                shape: const StadiumBorder(),
              ),
              onPressed: () => Navigator.pop(ctx, 'save'),
              child: const Text('Simpan'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'cancel'),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'discard'),
              child: const Text('Buang'),
            ),
          ],
        ),
      );
      if (result == null || result == 'cancel') return;
      if (result == 'save') {
        await _settingsKey.currentState?.saveDraft();
      }
    }
    setState(() {
      _settingsDirty = false;
      _tab = nextTab;
    });
  }

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(ordersProvider);
    final displayImages = ref.watch(displayImagesProvider);
    final pendingOrders = orders.where((o) => o.status == 'Baru').length;
    final newCustom = orders
        .where(
            (o) => o.kind == 'custom' && (o.total == 0 || o.status == 'Baru'))
        .length;
    final viewportWidth = MediaQuery.sizeOf(context).width;
    final wide = viewportWidth >= 720 && !_mobilePreviewEnabled;
    final previewPhone = viewportWidth >= 900 && _mobilePreviewEnabled;

    final menuItems = [
      (Icons.dashboard_outlined, 'Dashboard', 0),
      (Icons.receipt_long_outlined, 'Pesanan', pendingOrders),
      (Icons.brush_outlined, 'Custom Request', newCustom),
      (Icons.inventory_2_outlined, 'Produk', 0),
      (Icons.confirmation_number_outlined, 'Kode Promo', 0),
      (Icons.local_shipping_outlined, 'Ongkir', 0),
      (Icons.settings_outlined, 'Pengaturan', 0),
    ];

    Widget sidebar() => AnimatedContainer(
          width: _sidebarOpen ? 220 : 68,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          color: context.cs.surface,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                    _sidebarOpen ? 16 : 4, 18, _sidebarOpen ? 8 : 4, 14),
                child: Row(
                  mainAxisAlignment: _sidebarOpen
                      ? MainAxisAlignment.start
                      : MainAxisAlignment.center,
                  children: [
                    if (_sidebarOpen) ...[
                      displayImages['logo'] != null
                          ? Image.memory(
                              displayImages['logo']!,
                              width: 34,
                              height: 34,
                              fit: BoxFit.contain,
                            )
                          : Image.asset(
                              displayImageAssets['logo']!,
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
                      const Spacer(),
                    ],
                    IconButton(
                      tooltip: _sidebarOpen ? 'Ciutkan menu' : 'Buka menu',
                      onPressed: () =>
                          setState(() => _sidebarOpen = !_sidebarOpen),
                      icon: Icon(
                        _sidebarOpen ? Icons.menu_open : Icons.menu,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: context.rs.line),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.all(_sidebarOpen ? 10 : 4),
                  children: [
                    for (var i = 0; i < menuItems.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: ListTile(
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: _sidebarOpen ? 12 : 0),
                          minLeadingWidth: _sidebarOpen ? 40 : 0,
                          horizontalTitleGap: _sidebarOpen ? 12 : 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          selected: _tab == i,
                          selectedTileColor: _sidebarOpen
                              ? (Theme.of(context).brightness == Brightness.dark
                                  ? context.rs.purpleSoft
                                  : const Color(0xFFF0EBFA))
                              : Colors.transparent,
                          leading: _sidebarOpen
                              ? Icon(
                                  menuItems[i].$1,
                                  color: _tab == i
                                      ? context.rs.purpleInk
                                      : context.rs.muted,
                                )
                              : Tooltip(
                                  message: menuItems[i].$2,
                                  child: SizedBox(
                                    width: 60,
                                    height: 48,
                                    child: Center(
                                      child: SizedBox(
                                        width: 44,
                                        height: 44,
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            Positioned.fill(
                                              child: AnimatedContainer(
                                                duration: const Duration(
                                                    milliseconds: 220),
                                                decoration: BoxDecoration(
                                                  color: _tab != i
                                                      ? Colors.transparent
                                                      : Theme.of(context)
                                                                  .brightness ==
                                                              Brightness.dark
                                                          ? const Color(
                                                              0xFF2A234E)
                                                          : const Color(
                                                              0xFFEFE8FE),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                              ),
                                            ),
                                            Icon(
                                              menuItems[i].$1,
                                              color: _tab == i
                                                  ? context.rs.purpleInk
                                                  : context.rs.muted,
                                            ),
                                            if ((i == 1 && pendingOrders > 0) ||
                                                (i == 2 && newCustom > 0))
                                              Positioned(
                                                top: 5,
                                                right: 5,
                                                child: Container(
                                                  width: 8,
                                                  height: 8,
                                                  decoration: BoxDecoration(
                                                    color: context.cs.error,
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      color: context.cs.surface,
                                                      width: 1.5,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                          title: _sidebarOpen
                              ? Text(
                                  menuItems[i].$2,
                                  style: TextStyle(
                                    fontWeight: _tab == i
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: _tab == i
                                        ? context.rs.purpleInk
                                        : context.cs.onSurface,
                                  ),
                                )
                              : null,
                          trailing: _sidebarOpen && menuItems[i].$3 > 0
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
                            _requestTab(i);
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
      0 => _DashboardTab(onSeeAllOrders: () => _requestTab(1)),
      1 => const _OrdersTab(),
      2 => const _CustomTab(),
      3 => const _ProductsTab(),
      4 => const _PromosTab(),
      5 => const _ShippingTab(),
      _ => _SettingsTab(
          key: _settingsKey,
          onDirtyChanged: (dirty) => setState(() => _settingsDirty = dirty),
        ),
    };

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            fit: StackFit.expand,
            children: [
              const TopModeBar(),
              if (constraints.maxWidth >= 900)
                Positioned(
                  right: math.min(400, constraints.maxWidth * 0.4),
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: MobilePreviewToggle(
                      mobilePreview: _mobilePreviewEnabled,
                      onChanged: (enabled) => setState(
                        () => _mobilePreviewEnabled = enabled,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      drawer: wide || previewPhone ? null : Drawer(child: sidebar()),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final frameWidth = previewPhone
              ? math.min(390.0, constraints.maxWidth)
              : constraints.maxWidth;
          final media = MediaQuery.of(context);
          final frame = Container(
            width: frameWidth,
            height: constraints.maxHeight,
            clipBehavior: previewPhone ? Clip.antiAlias : Clip.none,
            decoration: previewPhone
                ? BoxDecoration(
                    color: context.cs.surface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: context.rs.line, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  )
                : null,
            child: MediaQuery(
              data: previewPhone
                  ? media.copyWith(
                      size: Size(frameWidth, media.size.height),
                    )
                  : media,
              child: Column(
                children: [
                  if (!wide)
                    SizedBox(
                      height: 56,
                      child: Material(
                        color: context.cs.surface,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: previewPhone ? 16 : 4,
                          ),
                          child: Row(
                            children: [
                              if (!previewPhone)
                                Builder(
                                  builder: (context) => IconButton(
                                    tooltip: 'Buka menu admin',
                                    onPressed: () =>
                                        Scaffold.of(context).openDrawer(),
                                    icon: const Icon(Icons.menu),
                                  ),
                                ),
                              Expanded(
                                child: Text(
                                  menuItems[_tab].$2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                              const SizedBox(width: 16),
                            ],
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Row(
                      children: [
                        if (wide) ...[
                          sidebar(),
                          VerticalDivider(width: 1, color: context.rs.line),
                        ],
                        Expanded(
                          child: Align(
                            alignment: Alignment.topLeft,
                            child: SingleChildScrollView(
                              padding: EdgeInsets.fromLTRB(
                                wide ? 20 : 16,
                                _tab == 1 ? 32 : 20,
                                wide ? 20 : 16,
                                20,
                              ),
                              child: body,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!wide)
                    _AdminBottomNavigationBar(
                      selectedTab: _tab,
                      onTabSelected: _requestTab,
                      onMoreSelected: _openMoreTabs,
                    ),
                ],
              ),
            ),
          );
          return Center(child: frame);
        },
      ),
    );
  }
}

class _AdminBottomNavigationBar extends StatelessWidget {
  const _AdminBottomNavigationBar({
    required this.selectedTab,
    required this.onTabSelected,
    required this.onMoreSelected,
  });

  final int selectedTab;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onMoreSelected;

  @override
  Widget build(BuildContext context) {
    const destinations = [
      ('Ringkasan', Icons.dashboard_rounded),
      ('Pesanan', Icons.receipt_long_rounded),
      ('Custom', Icons.auto_awesome_rounded),
      ('Produk', Icons.inventory_2_rounded),
      ('Lainnya', Icons.tune_rounded),
    ];
    final selectedIndex = selectedTab >= 4 ? 4 : selectedTab;

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: context.cs.surface,
          border: Border(top: BorderSide(color: context.rs.line)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            for (var i = 0; i < destinations.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  button: true,
                  selected: selectedIndex == i,
                  label: destinations[i].$1,
                  child: InkWell(
                    onTap: i == 4 ? onMoreSelected : () => onTabSelected(i),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: selectedIndex == i
                            ? context.rs.purpleSoft
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            destinations[i].$2,
                            size: 19,
                            color: selectedIndex == i
                                ? context.rs.purpleInk
                                : context.rs.muted,
                          ),
                          const SizedBox(height: 1),
                          Text(
                            destinations[i].$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              height: 1.1,
                              fontWeight: selectedIndex == i
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: selectedIndex == i
                                  ? context.rs.purpleInk
                                  : context.rs.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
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
        .fold<int>(0, (s, o) => s + o.total);
    final lowStock =
        products.where((p) => p.isReady && (p.stock ?? 0) <= 5).length;

    final stats = [
      (
        'Pesanan baru',
        newCount,
        false,
        context.rs.purpleSoft,
        context.rs.purpleInk
      ),
      (
        'Sedang diproses',
        procCount,
        false,
        context.rs.mintSoft,
        context.rs.greenInk
      ),
      (
        'Nilai pesanan (tidak batal)',
        totalVal,
        true,
        context.rs.purpleSoft,
        context.rs.purpleInk
      ),
      (
        'Stok menipis (<=5)',
        lowStock,
        false,
        context.rs.dangerSoft,
        context.rs.danger
      ),
    ];

    final best = List.of(products)..sort((a, b) => b.sold.compareTo(a.sold));
    final top4 = best.take(4).toList();
    final maxSold =
        top4.isEmpty ? 1 : (top4.first.sold == 0 ? 1 : top4.first.sold);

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
              for (var i = 0; i < stats.length; i++)
                Builder(builder: (_) {
                  final s = stats[i];
                  return SizedBox(
                    width: w,
                    child: ClayStaggeredEntrance(
                      delay: Duration(milliseconds: 45 * i),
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
                              RollingNumberText(
                                value: s.$2,
                                format: (value) => s.$3
                                    ? rupiah(value.toInt())
                                    : value.toString(),
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall
                                    ?.copyWith(color: s.$5),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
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
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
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
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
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
                      subtitle: Text(_orderTotalLabel(o)),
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
          return Column(
              children: [recent, const SizedBox(height: 16), rightCol]);
        }),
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

Future<void> _adminChangeOrderStatus(
  BuildContext context,
  WidgetRef ref,
  LocalOrder order,
  String status,
) async {
  String? courier;
  String? trackingNumber;
  if (status == 'Dikirim') {
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (dialogContext) => _ShippingDetailsDialog(
        initialCourier: order.courier,
        initialTrackingNumber: order.trackingNumber,
        onCancel: () => Navigator.of(dialogContext).pop(),
        onSave: (selectedCourier, selectedTrackingNumber) =>
            Navigator.of(dialogContext)
                .pop((selectedCourier, selectedTrackingNumber)),
      ),
    );
    if (!context.mounted || result == null) return;
    courier = result.$1;
    trackingNumber = result.$2;
  }
  ref.read(ordersProvider.notifier).updateStatus(
        order.id,
        status,
        courier: courier,
        trackingNumber: trackingNumber,
      );
  showClayToast(context, 'Status pesanan ${order.id} diperbarui');
}

class _OrdersTabState extends ConsumerState<_OrdersTab> {
  String _filter = 'Semua';

  void _exportOrders(List<LocalOrder> orders, {required bool excel}) {
    String csvCell(Object? value) =>
        '"${(value?.toString() ?? '').replaceAll('"', '""')}"';
    String htmlCell(String value) => value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');

    final rows = <List<String>>[
      [
        'No. Pesanan',
        'Tanggal',
        'Pelanggan',
        'No. WhatsApp',
        'Produk',
        'Subtotal',
        'Diskon',
        'Ongkir',
        'Total',
        'Kota',
        'Alamat',
        'Catatan',
        'Status',
        'Kurir',
        'No. Resi',
      ],
      for (final order in orders)
        [
          order.id,
          order.date,
          order.name,
          order.phone,
          order.summary,
          '${order.subtotal}',
          '${order.discount}',
          '${order.shipping}',
          '${order.total}',
          order.dest,
          order.address,
          order.notes ?? '',
          order.status,
          order.courier ?? '',
          order.trackingNumber ?? '',
        ],
    ];
    final date = DateTime.now().toIso8601String().substring(0, 10);
    final extension = excel ? 'xls' : 'csv';
    final filename = 'rekap-pesanan-$date.$extension';
    bool downloaded;
    if (excel) {
      final html = '<!doctype html><html><head><meta charset="utf-8">'
          '<style>table{border-collapse:collapse;font-family:Arial,sans-serif}'
          'th{background:#5b3e92;color:#fff;font-weight:bold}'
          'th,td{border:1px solid #999;padding:6px}</style></head><body>'
          '<table><thead><tr>${[
        for (final heading in rows.first) '<th>${htmlCell(heading)}</th>',
      ].join()}</tr></thead><tbody>${[
        for (final row in rows.skip(1))
          '<tr>${[
            for (var column = 0; column < row.length; column++)
              column >= 5 && column <= 8
                  ? '<td style="mso-number-format:\'0\';">${htmlCell(row[column])}</td>'
                  : '<td>${htmlCell(row[column])}</td>',
          ].join()}</tr>',
      ].join()}</tbody></table></body></html>';
      if (kIsWeb) {
        final anchor = _createDownloadAnchor('a');
        anchor.href = 'data:application/vnd.ms-excel;charset=utf-8;base64,'
            '${base64Encode(utf8.encode(html))}';
        anchor.download = filename;
        _appendDownloadAnchor(anchor);
        anchor.click();
        _removeDownloadAnchor(anchor);
        downloaded = true;
      } else {
        downloaded = downloadAppFile(filename, html);
      }
    } else {
      final csv =
          '\uFEFFsep=,\r\n${rows.map((row) => row.map(csvCell).join(',')).join('\r\n')}';
      downloaded = downloadAppFile(filename, csv);
    }

    if (downloaded) {
      showClayToast(
        context,
        excel ? 'Rekap Excel berhasil diunduh!' : 'Rekap CSV berhasil diunduh!',
      );
    } else {
      showClayToast(context, 'Unduhan hanya tersedia di browser',
          isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(ordersProvider);
    final filtered = orders
        .where((o) => _filter == 'Semua' || o.status == _filter)
        .toList()
      ..sort((a, b) => b.id.compareTo(a.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Pesanan',
              style: GoogleFonts.fredoka(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: context.cs.onSurface,
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (format) =>
                  _exportOrders(orders, excel: format == 'xls'),
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'csv',
                  child: Text('Export CSV (.csv)'),
                ),
                PopupMenuItem(
                  value: 'xls',
                  child: Text('Export Excel (.xls)'),
                ),
              ],
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  border: Border.all(color: context.rs.line),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.download_outlined, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Export Data',
                      style: TextStyle(
                        color: context.cs.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_drop_down, size: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Klik baris untuk detail. Stok berkurang saat status berubah dari Baru ke Dikonfirmasi, dan kembali bila dibatalkan.',
          style: TextStyle(fontSize: 13.5, color: context.rs.muted),
        ),
        const SizedBox(height: 16),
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
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOut,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 9),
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
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: Text(
                            tab == 'Semua' ? 'Semua' : '$tab ($cnt)',
                            key: ValueKey(active),
                            style: GoogleFonts.nunito(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color:
                                  active ? Colors.white : context.cs.onSurface,
                            ),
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
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF231F36)
                : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white.withValues(alpha: 0.08)
                  : context.rs.line,
            ),
          ),
          padding: const EdgeInsets.all(20),
          child: LayoutBuilder(builder: (_, c) {
            if (filtered.isEmpty) {
              return NaturalEmptyState(
                message: orders.isEmpty
                    ? 'Belum ada pesanan.'
                    : 'Tidak ada pesanan dengan status $_filter.',
                actionLabel: orders.isNotEmpty && _filter != 'Semua'
                    ? 'Tampilkan semua'
                    : null,
                onAction: () => setState(() => _filter = 'Semua'),
              );
            }
            if (c.maxWidth < 900) {
              return Column(
                children: [
                  for (final o in filtered) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFF2B2642)
                            : const Color(0xFFFAF8FD),
                        border: Border.all(color: context.rs.line),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              SelectableText(
                                o.id,
                                maxLines: 1,
                                style: GoogleFonts.nunito(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: context.cs.onSurface,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  o.date,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.nunito(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: context.cs.onSurface,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 124,
                                height: 34,
                                child: DropdownButton<String>(
                                  value: o.status,
                                  isExpanded: true,
                                  isDense: true,
                                  iconSize: 16,
                                  underline: const SizedBox.shrink(),
                                  style: GoogleFonts.nunito(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: context.cs.onSurface,
                                  ),
                                  items: [
                                    for (final s in _statuses)
                                      DropdownMenuItem(
                                        value: s,
                                        child: Text(
                                          s,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) {
                                      _adminChangeOrderStatus(
                                          context, ref, o, v);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            o.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.nunito(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: context.cs.onSurface,
                            ),
                          ),
                          Text(
                            o.phone,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              color: context.rs.muted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              if (o.kind == 'custom') ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.rs.purpleSoft,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    'Custom',
                                    style: GoogleFonts.nunito(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: context.rs.purpleInk,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                              Expanded(
                                child: Text(
                                  o.kind == 'custom' && o.summary.contains(':')
                                      ? o.summary.split(':').first.trim()
                                      : o.summary,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.nunito(
                                    fontSize: 12.5,
                                    color: context.cs.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (o.promoCode?.trim().isNotEmpty == true) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: context.rs.purpleSoft,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                o.promoCode!.trim(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.nunito(
                                  color: context.rs.purpleInk,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Text(
                                'TOTAL',
                                style: GoogleFonts.nunito(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: context.rs.muted,
                                ),
                              ),
                              const Spacer(),
                              Flexible(
                                child: Text(
                                  _orderTotalLabel(o),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.right,
                                  style: GoogleFonts.nunito(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: context.cs.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => showOrderInvoiceDialog(
                                context,
                                o,
                                storeWhatsApp: ref.read(settingsProvider).wa,
                                whatsappTarget: o.phone,
                                products: ref.read(productsProvider),
                                logoBytes:
                                    ref.read(displayImagesProvider)['logo'],
                              ),
                              icon: const Icon(
                                Icons.receipt_long_outlined,
                                size: 18,
                              ),
                              label: const Text('Detail / Struk'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (o != filtered.last) const SizedBox(height: 12),
                  ],
                ],
              );
            }
            const columnFlex = [14, 14, 18, 24, 12, 14, 18, 18];
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final cellStyle = GoogleFonts.nunito(
              fontSize: 13.5,
              color: context.cs.onSurface,
            );
            Widget tableRow(List<Widget> cells) => Row(
                  children: [
                    for (var i = 0; i < cells.length; i++)
                      Expanded(
                        flex: columnFlex[i],
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: i == cells.length - 1 ? 0 : 8,
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: cells[i],
                          ),
                        ),
                      ),
                  ],
                );
            Widget divider() => Container(
                  height: 1,
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : context.rs.line,
                );
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints.tightFor(width: c.maxWidth),
                child: Column(
                  children: [
                    SizedBox(
                      height: 32,
                      child: tableRow([
                        for (final label in [
                          'NO.',
                          'TANGGAL',
                          'PELANGGAN',
                          'ISI',
                          'PROMO',
                          'TOTAL',
                          'STATUS',
                          'AKSI',
                        ])
                          Text(
                            label,
                            style: GoogleFonts.nunito(
                              color: context.rs.muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                      ]),
                    ),
                    divider(),
                    for (final o in filtered) ...[
                      InkWell(
                        onTap: () => showOrderInvoiceDialog(
                          context,
                          o,
                          storeWhatsApp: ref.read(settingsProvider).wa,
                          whatsappTarget: o.phone,
                          products: ref.read(productsProvider),
                          logoBytes: ref.read(displayImagesProvider)['logo'],
                        ),
                        child: SizedBox(
                          height: 58,
                          child: tableRow([
                            SelectableText(
                              o.id,
                              maxLines: 1,
                              style: cellStyle.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(o.date, style: cellStyle, softWrap: false),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  o.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: cellStyle.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  o.phone,
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.nunito(
                                    fontSize: 11.5,
                                    color: context.rs.muted,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                if (o.kind == 'custom') ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.rs.purpleSoft,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      'Custom',
                                      style: GoogleFonts.nunito(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: context.rs.purpleInk,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Flexible(
                                  child: Text(
                                    o.kind == 'custom' &&
                                            o.summary.contains(':')
                                        ? o.summary.split(':').first.trim()
                                        : o.summary,
                                    style: cellStyle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            o.promoCode?.trim().isNotEmpty == true
                                ? Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.rs.purpleSoft,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      o.promoCode!.trim(),
                                      style: GoogleFonts.nunito(
                                        color: context.rs.purpleInk,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 11,
                                      ),
                                    ),
                                  )
                                : Text('-', style: cellStyle),
                            Text(
                              _orderTotalLabel(o),
                              style: cellStyle.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Container(
                              width: 125,
                              height: 34,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF2B2642)
                                    : Colors.white,
                                border: Border.all(
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.15)
                                      : context.rs.line,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: DropdownButton<String>(
                                value: o.status,
                                isExpanded: true,
                                isDense: true,
                                iconSize: 16,
                                dropdownColor: isDark
                                    ? const Color(0xFF2B2642)
                                    : Colors.white,
                                style: GoogleFonts.nunito(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: context.cs.onSurface,
                                ),
                                underline: const SizedBox.shrink(),
                                items: [
                                  for (final s in _statuses)
                                    DropdownMenuItem(
                                      value: s,
                                      child: Text(
                                        s,
                                        style: GoogleFonts.nunito(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                ],
                                onChanged: (v) {
                                  if (v != null) {
                                    _adminChangeOrderStatus(context, ref, o, v);
                                  }
                                },
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => showOrderInvoiceDialog(
                                context,
                                o,
                                storeWhatsApp: ref.read(settingsProvider).wa,
                                whatsappTarget: o.phone,
                                products: ref.read(productsProvider),
                                logoBytes:
                                    ref.read(displayImagesProvider)['logo'],
                              ),
                              icon: const Icon(
                                Icons.receipt_long_rounded,
                                size: 18,
                              ),
                              label: const Text('Detail / Struk'),
                            ),
                          ]),
                        ),
                      ),
                      divider(),
                    ],
                  ],
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _ShippingDetailsDialog extends StatefulWidget {
  const _ShippingDetailsDialog({
    required this.initialCourier,
    required this.initialTrackingNumber,
    required this.onCancel,
    required this.onSave,
  });

  final String? initialCourier;
  final String? initialTrackingNumber;
  final VoidCallback onCancel;
  final void Function(String courier, String trackingNumber) onSave;

  @override
  State<_ShippingDetailsDialog> createState() => _ShippingDetailsDialogState();
}

class _ShippingDetailsDialogState extends State<_ShippingDetailsDialog> {
  static const _couriers = [
    'J&T Express',
    'JNE',
    'SPX Express',
    'SiCepat',
    'Kurir Lokal / COD',
  ];

  late String _courier = _couriers.contains(widget.initialCourier)
      ? widget.initialCourier!
      : _couriers.first;
  late final TextEditingController _tracking = TextEditingController(
    text: widget.initialTrackingNumber?.trim().isNotEmpty == true
        ? widget.initialTrackingNumber
        : _generateTrackingNumber(_courier),
  );

  String _generateTrackingNumber(String courier) {
    final random = math.Random.secure();
    String digits(int count) =>
        List.generate(count, (_) => random.nextInt(10)).join();
    return switch (courier) {
      'J&T Express' => 'JP${digits(10)}',
      'JNE' => 'JNE${digits(10)}',
      'SPX Express' => 'SPXID${digits(9)}',
      'SiCepat' => 'SC${digits(10)}',
      _ => 'COD${digits(8)}',
    };
  }

  @override
  void dispose() {
    _tracking.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Detail pengiriman'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _courier,
                decoration: const InputDecoration(labelText: 'Kurir'),
                items: [
                  for (final courier in _couriers)
                    DropdownMenuItem(value: courier, child: Text(courier)),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _courier = value;
                    _tracking.text = _generateTrackingNumber(value);
                  });
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _tracking,
                decoration: InputDecoration(
                  labelText: 'No. Resi',
                  suffixIcon: IconButton(
                    tooltip: 'Buat ulang nomor resi',
                    onPressed: () => setState(
                      () => _tracking.text = _generateTrackingNumber(_courier),
                    ),
                    icon: const Icon(Icons.refresh),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: widget.onCancel, child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              if (_tracking.text.trim().isEmpty) {
                showClayToast(context, 'Nomor resi wajib diisi', isError: true);
                return;
              }
              widget.onSave(_courier, _tracking.text.trim());
            },
            child: const Text('Simpan & tandai dikirim'),
          ),
        ],
      );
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
          const NaturalEmptyState(
            message: 'Belum ada custom request.',
          )
        else
          for (final o in customs) ...[
            Builder(builder: (_) {
              final ctrl = _ctrls.putIfAbsent(
                o.id,
                () => TextEditingController(text: '${o.total}'),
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
                        child: SizedBox(
                          width: 80,
                          height: 80,
                          child: o.referenceImageBytes != null
                              ? Image.memory(
                                  o.referenceImageBytes!,
                                  fit: BoxFit.cover,
                                )
                              : o.referenceImageAsset != null
                                  ? Image.asset(
                                      o.referenceImageAsset!,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      color: context.rs.surface2,
                                      child: const Icon(
                                        Icons.image_outlined,
                                        size: 32,
                                      ),
                                    ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LayoutBuilder(builder: (_, constraints) {
                              final heading = SelectableText(
                                '${o.id} · ${o.name}',
                                maxLines: 1,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800),
                              );
                              final metadata = Text(
                                '${o.date} · ${o.phone}',
                                style: TextStyle(
                                    fontSize: 12.5, color: context.rs.muted),
                              );
                              return constraints.maxWidth < 420
                                  ? Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [heading, metadata],
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [heading, metadata],
                                    );
                            }),
                            const SizedBox(height: 6),
                            Text(o.summary),
                            if (o.notes?.trim().isNotEmpty == true)
                              Text('Catatan: ${o.notes}',
                                  style: TextStyle(
                                      color: context.rs.muted,
                                      fontWeight: FontWeight.w700)),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                SizedBox(
                                  width: 150,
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
                                    ref
                                        .read(ordersProvider.notifier)
                                        .updateQuote(o.id, price);
                                    showClayToast(
                                      context,
                                      'Harga ${o.id} disimpan (${rupiah(price)})',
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
                                    _adminChangeOrderStatus(context, ref, o, v);
                                  },
                                ),
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                      backgroundColor: context.rs.wa,
                                      foregroundColor: const Color(0xFF08331B)),
                                  onPressed: () => openWhatsApp(
                                    normalizeWaNumber(o.phone),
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
        Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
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
          ConfirmDeleteCard(
            onDelete: () {
              ref.read(allProductsProvider.notifier).state = ref
                  .read(allProductsProvider)
                  .where((x) => x.id != p.id)
                  .toList();
              persistStoreData(ref);
              showClayToast(context, 'Produk dihapus');
            },
            builder: (context, requestDelete) => LayoutBuilder(
              builder: (context, constraints) {
                final leading = SizedBox(
                  width: 48,
                  height: 48,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: ProductImage(p),
                  ),
                );
                final title = Text(p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800));
                final subtitle = Text(
                    '${p.cat} · ${p.price != null ? rupiah(p.price!) : 'Custom'} · ${p.isReady ? 'Stok ${p.stock ?? 0}' : 'sesuai pesanan'}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis);
                final actions = Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ClaySwitch(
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
                        persistStoreData(ref);
                        showClayToast(
                          context,
                          v
                              ? 'Produk ditampilkan di katalog'
                              : 'Produk disembunyikan',
                        );
                      },
                      tooltip: 'Tampil di katalog',
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _openForm(context, ref, p),
                    ),
                    TextButton(
                      onPressed: requestDelete,
                      child: const Text('Hapus'),
                    ),
                  ],
                );
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: constraints.maxWidth < 768
                      ? Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  leading,
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [title, subtitle],
                                    ),
                                  ),
                                ],
                              ),
                              Align(
                                alignment: Alignment.centerRight,
                                child: actions,
                              ),
                            ],
                          ),
                        )
                      : ListTile(
                          leading: leading,
                          title: title,
                          subtitle: subtitle,
                          trailing: actions,
                        ),
                );
              },
            ),
          ),
      ],
    );
  }

  void _openForm(BuildContext context, WidgetRef ref, Product? existing) {
    final parentContext = context;
    final rootNav = Navigator.of(parentContext, rootNavigator: true);
    final name = TextEditingController(text: existing?.name ?? '');
    final price = TextEditingController(
        text: existing?.price != null
            ? existing!.price.toString().replaceAllMapped(
                RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')
            : '');
    final stock = TextEditingController(
        text: existing?.stock != null ? '${existing!.stock}' : '5');
    final desc = TextEditingController(text: existing?.desc ?? '');
    String cat = existing?.cat ?? categories.first;
    ProductType type = existing?.type ?? ProductType.ready;
    Uint8List? pickedBytes;
    bool photoCleared = false;
    bool saving = false;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (dialogContext, setS) => Dialog(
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
                        onPressed: () => Navigator.of(dialogContext).pop(),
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
                    child: LayoutBuilder(builder: (context, constraints) {
                      final hasPhoto = pickedBytes != null ||
                          (!photoCleared &&
                              existing != null &&
                              (existing.imageBytes != null ||
                                  existing.imageUrl.isNotEmpty));
                      final preview = pickedBytes != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.memory(
                                pickedBytes!,
                                width: 48,
                                height: 48,
                                fit: BoxFit.cover,
                              ),
                            )
                          : hasPhoto && existing != null
                              ? SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: ProductImage(existing),
                                  ),
                                )
                              : const Icon(Icons.image_outlined,
                                  size: 32, color: Color(0xFF6B49B8));
                      final actions = Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () async {
                              final res = await FilePicker.platform.pickFiles(
                                type: FileType.image,
                                withData: true,
                              );
                              if (res != null &&
                                  res.files.single.bytes != null) {
                                setS(() {
                                  pickedBytes = res.files.single.bytes;
                                  photoCleared = false;
                                });
                              }
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF6B49B8),
                              side: const BorderSide(color: Color(0xFFD8B4FE)),
                              shape: const StadiumBorder(),
                            ),
                            icon: const Icon(Icons.upload_outlined, size: 16),
                            label: const Text('Ganti'),
                          ),
                          if (hasPhoto)
                            TextButton.icon(
                              onPressed: () => setS(() {
                                pickedBytes = null;
                                photoCleared = true;
                              }),
                              style: TextButton.styleFrom(
                                foregroundColor: context.cs.error,
                              ),
                              icon: const Icon(Icons.delete_outline, size: 18),
                              label: const Text('Hapus'),
                            ),
                        ],
                      );
                      final photoLabel = Text(
                        pickedBytes != null
                            ? 'Foto baru dipilih'
                            : hasPhoto
                                ? 'Foto produk'
                                : 'Belum ada foto',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      );
                      if (constraints.maxWidth < 420) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                preview,
                                const SizedBox(width: 12),
                                Expanded(child: photoLabel),
                              ],
                            ),
                            const SizedBox(height: 8),
                            actions,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          preview,
                          const SizedBox(width: 12),
                          Expanded(child: photoLabel),
                          actions,
                        ],
                      );
                    }),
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
                        if (saving) return;
                        if (name.text.trim().isEmpty) return;
                        setS(() => saving = true);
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
                          imageUrl:
                              photoCleared ? '' : existing?.imageUrl ?? '',
                          imageBytes: photoCleared
                              ? null
                              : pickedBytes ?? existing?.imageBytes,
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
                        rootNav.pop();
                        persistStoreData(ref);
                        if (parentContext.mounted) {
                          showClayToast(
                            parentContext,
                            existing == null
                                ? 'Produk baru ditambahkan'
                                : 'Produk disimpan',
                          );
                        }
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
        Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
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
          ConfirmDeleteCard(
            onDelete: () {
              ref.read(promosProvider.notifier).state = ref
                  .read(promosProvider)
                  .where((x) => x.code != p.code)
                  .toList();
              persistStoreData(ref);
              showClayToast(context, 'Kode promo dihapus');
            },
            builder: (context, requestDelete) => LayoutBuilder(
              builder: (context, constraints) {
                final title = Text(p.code,
                    style: const TextStyle(fontWeight: FontWeight.w800));
                final subtitle = Text('${switch (p.type) {
                  PromoType.percent => '${p.value}% (Persen)',
                  PromoType.nominal => '${rupiah(p.value)} (Potongan Rp)',
                  PromoType.ongkir => 'Gratis Ongkir',
                }} · min. ${rupiah(p.minSpend)}');
                final actions = Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ClaySwitch(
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
                        persistStoreData(ref);
                        showClayToast(
                          context,
                          v
                              ? 'Kode promo diaktifkan'
                              : 'Kode promo dinonaktifkan',
                        );
                      },
                      tooltip: 'Aktifkan kode promo',
                    ),
                    OutlinedButton(
                      onPressed: () => _openForm(context, ref, p),
                      child: const Text('Edit'),
                    ),
                    TextButton(
                      onPressed: requestDelete,
                      child: const Text('Hapus'),
                    ),
                  ],
                );
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: constraints.maxWidth < 768
                      ? Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              title,
                              subtitle,
                              Align(
                                alignment: Alignment.centerRight,
                                child: actions,
                              ),
                            ],
                          ),
                        )
                      : ListTile(
                          title: title,
                          subtitle: subtitle,
                          trailing: actions,
                        ),
                );
              },
            ),
          ),
      ],
    );
  }

  void _openForm(BuildContext context, WidgetRef ref, Promo? existing) {
    final parentContext = context;
    final rootNav = Navigator.of(parentContext, rootNavigator: true);
    final code = TextEditingController(text: existing?.code ?? '');
    final initialType = existing?.type ?? PromoType.percent;
    final val = TextEditingController(
      text: initialType == PromoType.nominal
          ? _formatThousands(existing?.value ?? 10)
          : '${existing?.value ?? 10}',
    );
    final min = TextEditingController(
      text: _formatThousands(existing?.minSpend ?? 0),
    );
    PromoType type = initialType;
    bool saving = false;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (dialogContext, setS) => AlertDialog(
          title:
              Text(existing == null ? 'Tambah Kode Promo' : 'Edit Kode Promo'),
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
                onChanged: (v) {
                  final nextType = v ?? type;
                  final parsed = _parseDigits(val.text) ?? 0;
                  setS(() => type = nextType);
                  val.text = nextType == PromoType.nominal
                      ? _formatThousands(parsed)
                      : '$parsed';
                },
              ),
              const SizedBox(height: 10),
              TextField(
                  controller: val,
                  keyboardType: TextInputType.number,
                  inputFormatters: type == PromoType.nominal
                      ? [_ThousandsFormatter()]
                      : const [],
                  decoration: InputDecoration(
                    labelText:
                        type == PromoType.nominal ? 'Nilai (Rp)' : 'Nilai',
                  )),
              const SizedBox(height: 10),
              TextField(
                  controller: min,
                  keyboardType: TextInputType.number,
                  inputFormatters: [_ThousandsFormatter()],
                  decoration: const InputDecoration(labelText: 'Min. belanja')),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Batal')),
            FilledButton(
              onPressed: () {
                if (saving) return;
                if (code.text.trim().isEmpty) return;
                setS(() => saving = true);
                final list = ref.read(promosProvider);
                final item = Promo(
                  code: code.text.trim().toUpperCase(),
                  type: type,
                  value: _parseDigits(val.text) ?? 0,
                  minSpend: _parseDigits(min.text) ?? 0,
                  active: existing?.active ?? true,
                  expires: existing?.expires,
                  badgeProductIds: existing?.badgeProductIds ?? const [],
                );
                ref.read(promosProvider.notifier).state = existing == null
                    ? [item, ...list]
                    : [
                        for (final p in list) p.code == existing.code ? item : p
                      ];
                rootNav.pop();
                persistStoreData(ref);
                if (parentContext.mounted) {
                  showClayToast(
                    parentContext,
                    existing == null
                        ? 'Kode promo ditambahkan'
                        : 'Kode promo diperbarui',
                  );
                }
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
        text: '${ref.read(settingsProvider).freeShipMin}'.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    ));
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
        Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Ongkir', style: Theme.of(context).textTheme.displaySmall),
            FilledButton.icon(
              onPressed: () => _openZoneForm(ref),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah Wilayah'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: LayoutBuilder(builder: (context, constraints) {
              final field = TextField(
                controller: _freeMin,
                keyboardType: TextInputType.number,
                inputFormatters: [_ThousandsFormatter()],
                decoration: const InputDecoration(
                  labelText:
                      'Gratis ongkir untuk belanja minimal (Rp, 0 = mati)',
                ),
              );
              final saveButton = FilledButton(
                onPressed: () {
                  final v = _parseDigits(_freeMin.text) ?? 0;
                  ref.read(settingsProvider.notifier).state = StoreSettings(
                    shop: s.shop,
                    slogan: s.slogan,
                    heroSub: s.heroSub,
                    announce: s.announce,
                    wa: s.wa,
                    email: s.email,
                    freeShipMin: v,
                    showAnnouncementBar: s.showAnnouncementBar,
                  );
                  persistStoreData(ref);
                  showClayToast(context, 'Batas gratis ongkir disimpan');
                },
                child: const Text('Simpan'),
              );
              return constraints.maxWidth < 768
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        field,
                        const SizedBox(height: 10),
                        saveButton,
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(child: field),
                        const SizedBox(width: 10),
                        saveButton,
                      ],
                    );
            }),
          ),
        ),
        const SizedBox(height: 14),
        for (final z in zones)
          ConfirmDeleteCard(
            onDelete: () {
              ref.read(allZonesProvider.notifier).state = ref
                  .read(allZonesProvider)
                  .where((x) => x.id != z.id)
                  .toList();
              persistStoreData(ref);
              showClayToast(context, 'Wilayah ongkir dihapus');
            },
            builder: (context, requestDelete) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(builder: (context, constraints) {
                      final details = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(z.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                          Text('${rupiah(z.cost)} · Estimasi ${z.eta}',
                              style: TextStyle(
                                  fontSize: 12.5, color: context.rs.muted)),
                        ],
                      );
                      final actions = Wrap(
                        spacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ClaySwitch(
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
                              persistStoreData(ref);
                              showClayToast(
                                context,
                                v
                                    ? 'Ongkir diaktifkan'
                                    : 'Ongkir dinonaktifkan',
                              );
                            },
                            tooltip: 'Aktifkan ongkir',
                          ),
                          OutlinedButton(
                            onPressed: () => _openZoneForm(ref, z),
                            child: const Text('Edit'),
                          ),
                          TextButton(
                            onPressed: requestDelete,
                            child: const Text('Hapus'),
                          ),
                        ],
                      );
                      return constraints.maxWidth < 768
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                details,
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: actions,
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                Expanded(child: details),
                                actions,
                              ],
                            );
                    }),
                    if (z.cities.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final city in z.cities)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: context.rs.purpleSoft,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                '$city ${rupiah(z.costFor(city))}',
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
          ),
      ],
    );
  }

  Future<void> _openZoneForm(WidgetRef ref, [ShippingZone? existing]) {
    final parentContext = context;
    return showDialog<void>(
      context: parentContext,
      builder: (dialogContext) => _ShippingZoneDialog(
        existing: existing,
        onSave: (zone) {
          final list = ref.read(allZonesProvider);
          ref.read(allZonesProvider.notifier).state = existing == null
              ? [zone, ...list]
              : [for (final item in list) item.id == zone.id ? zone : item];
          Navigator.of(dialogContext).pop();
          persistStoreData(ref);
          if (parentContext.mounted) {
            showClayToast(
              parentContext,
              existing == null
                  ? 'Wilayah ongkir ditambahkan'
                  : 'Wilayah ongkir diperbarui',
            );
          }
        },
      ),
    );
  }
}

class _ShippingZoneDialog extends StatefulWidget {
  const _ShippingZoneDialog({required this.existing, required this.onSave});

  final ShippingZone? existing;
  final ValueChanged<ShippingZone> onSave;

  @override
  State<_ShippingZoneDialog> createState() => _ShippingZoneDialogState();
}

class _ShippingZoneDialogState extends State<_ShippingZoneDialog> {
  late final TextEditingController _name;
  late final TextEditingController _cost;
  late final TextEditingController _eta;
  late final TextEditingController _cities;
  late final Map<String, int> _oldRatesByCity;
  late final Set<String> _customizedCityRates;
  final Map<String, TextEditingController> _cityRateControllers = {};
  late List<String> _cityList;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _name = TextEditingController(text: existing?.name ?? '');
    _cost =
        TextEditingController(text: _formatThousands(existing?.cost ?? 25000));
    _eta = TextEditingController(text: existing?.eta ?? '3-5 hari');
    _cities = TextEditingController(text: existing?.cities.join(', ') ?? '');
    _cityList = List<String>.of(existing?.cities ?? const []);
    _oldRatesByCity = {
      for (final entry
          in existing?.cityRates.entries ?? const <MapEntry<String, int>>[])
        entry.key.trim().toLowerCase(): entry.value,
    };
    _customizedCityRates = {
      for (final entry in _oldRatesByCity.entries)
        if (entry.value != existing?.cost) entry.key,
    };
  }

  TextEditingController _cityRateController(String city, int baseRate) {
    final key = city.trim().toLowerCase();
    return _cityRateControllers.putIfAbsent(key, () {
      final oldRate = _oldRatesByCity[key];
      final initialRate = oldRate != null && oldRate != widget.existing?.cost
          ? oldRate
          : baseRate;
      if (oldRate != null && oldRate != widget.existing?.cost) {
        _customizedCityRates.add(key);
      }
      return TextEditingController(text: _formatThousands(initialRate));
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _cost.dispose();
    _eta.dispose();
    _cities.dispose();
    for (final controller in _cityRateControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (_saving || _name.text.trim().isEmpty) return;
    _saving = true;
    final existing = widget.existing;
    final baseRate = _parseDigits(_cost.text) ?? 25000;
    final cityRates = {
      for (final city in _cityList)
        city: _parseDigits(
              _cityRateControllers[city.trim().toLowerCase()]?.text ?? '',
            ) ??
            baseRate,
    };
    widget.onSave(
      ShippingZone(
        id: existing?.id ?? 'z-${DateTime.now().millisecondsSinceEpoch}',
        name: _name.text.trim(),
        cost: baseRate,
        eta: _eta.text.trim(),
        active: existing?.active ?? true,
        cities: _cityList,
        cityRates: cityRates,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dialogWidth = math.min(440.0, MediaQuery.sizeOf(context).width - 56);
    return SizedBox(
      width: dialogWidth,
      child: AlertDialog(
        title:
            Text(widget.existing == null ? 'Tambah Wilayah' : 'Edit Wilayah'),
        content: SizedBox(
          width: dialogWidth,
          height: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Nama provinsi'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _cost,
                  keyboardType: TextInputType.number,
                  inputFormatters: [_ThousandsFormatter()],
                  onChanged: (_) {
                    final baseRate = _parseDigits(_cost.text) ?? 0;
                    setState(() {
                      for (final entry in _cityRateControllers.entries) {
                        if (!_customizedCityRates.contains(entry.key)) {
                          entry.value.text = _formatThousands(baseRate);
                        }
                      }
                    });
                  },
                  decoration:
                      const InputDecoration(labelText: 'Tarif dasar (Rp)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _eta,
                  decoration: const InputDecoration(labelText: 'Estimasi tiba'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _cities,
                  minLines: 1,
                  maxLines: 3,
                  keyboardType: TextInputType.multiline,
                  onChanged: (value) =>
                      setState(() => _cityList = _parseCityNames(value)),
                  decoration: const InputDecoration(
                    labelText: 'Kota (pisahkan dengan koma)',
                  ),
                ),
                for (final city in _cityList) ...[
                  const SizedBox(height: 8),
                  TextField(
                    key: ValueKey(city.trim().toLowerCase()),
                    controller: _cityRateController(
                      city,
                      _parseDigits(_cost.text) ?? 0,
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [_ThousandsFormatter()],
                    onChanged: (_) => setState(
                      () => _customizedCityRates.add(city.trim().toLowerCase()),
                    ),
                    decoration: InputDecoration(
                      labelText: 'Tarif $city (Rp)',
                      helperText: _customizedCityRates
                              .contains(city.trim().toLowerCase())
                          ? 'Tarif khusus untuk kota ini'
                          : 'Otomatis mengikuti tarif dasar',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: _save,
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
  const _SettingsTab({super.key, required this.onDirtyChanged});
  final ValueChanged<bool> onDirtyChanged;

  @override
  ConsumerState<_SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends ConsumerState<_SettingsTab> {
  late final TextEditingController _shop, _ann, _slogan, _sub, _wa, _email;
  late Map<String, Uint8List> _draftImages;
  late bool _draftShowAnnouncement;
  bool _isDirty = false;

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
    _draftShowAnnouncement = s.showAnnouncementBar;
    _draftImages = Map.of(ref.read(displayImagesProvider));
    for (final controller in [_shop, _ann, _slogan, _sub, _wa, _email]) {
      controller.addListener(_markDirty);
    }
  }

  @override
  void dispose() {
    for (final c in [_shop, _ann, _slogan, _sub, _wa, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  void _markDirty() {
    if (_isDirty) return;
    _isDirty = true;
    widget.onDirtyChanged(true);
  }

  Future<void> saveDraft() async {
    ref.read(settingsProvider.notifier).state = StoreSettings(
      shop: _shop.text.trim(),
      announce: _ann.text.trim(),
      slogan: _slogan.text.trim(),
      heroSub: _sub.text.trim(),
      wa: _wa.text.trim(),
      email: _email.text.trim(),
      freeShipMin: ref.read(settingsProvider).freeShipMin,
      showAnnouncementBar: _draftShowAnnouncement,
    );
    persistDisplayImages(_draftImages);
    ref.read(displayImagesProvider.notifier).state =
        Map<String, Uint8List>.of(_draftImages);
    persistStoreData(ref);
    _isDirty = false;
    widget.onDirtyChanged(false);
    if (mounted) showClayToast(context, 'Pengaturan berhasil disimpan');
  }

  @override
  Widget build(BuildContext context) {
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
                Row(
                  children: [
                    ClaySwitch(
                      value: _draftShowAnnouncement,
                      onChanged: (v) {
                        setState(() {
                          _draftShowAnnouncement = v;
                        });
                        _markDirty();
                      },
                      tooltip: 'Tampilkan bar pengumuman berjalan',
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Tampilkan bar pengumuman berjalan',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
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
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton(
                      onPressed: saveDraft,
                      child: const Text('Simpan'),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: context.rs.dangerSoft,
                        foregroundColor: context.rs.danger,
                      ),
                      onPressed: () async {
                        if (!await showDeleteConfirmationDialog(context) ||
                            !context.mounted) {
                          return;
                        }
                        ref.read(settingsProvider.notifier).state =
                            const StoreSettings();
                        ref.read(allProductsProvider.notifier).state =
                            List.of(seedProducts);
                        persistDisplayImages(const {});
                        ref.read(displayImagesProvider.notifier).state = {};
                        ref.read(promosProvider.notifier).state =
                            List.of(seedPromos);
                        ref.read(allZonesProvider.notifier).state =
                            List.of(seedZones);
                        resetPersistedStore();
                        persistStoreData(ref);
                        showClayToast(context, 'Data contoh direset ulang');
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
                  final cols = c.maxWidth >= 768 ? 3 : 2;
                  final w =
                      ((c.maxWidth - (cols - 1) * 12) / cols).floorToDouble();
                  final imgs = _draftImages;
                  final isDark =
                      Theme.of(context).brightness == Brightness.dark;
                  const slots = [
                    ('logo', 'Logo toko', 'Header, footer, dan menu admin'),
                    ('hero1', 'Foto hero 1', 'Beranda, foto kiri'),
                    ('hero2', 'Foto hero 2', 'Beranda, foto besar'),
                    ('hero3', 'Foto hero 3', 'Beranda, foto bawah'),
                    (
                      'cat0',
                      'Kategori: Phone Strap',
                      'Kartu kategori di beranda'
                    ),
                    ('cat1', 'Kategori: Ganci', 'Kartu kategori di beranda'),
                    ('cat2', 'Kategori: Hippers', 'Kartu kategori di beranda'),
                    (
                      'cat3',
                      'Kategori: Bag Charm',
                      'Kartu kategori di beranda'
                    ),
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
                              color: isDark
                                  ? const Color(0xFF221D42)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isDark
                                    ? const Color(0xFF352E61)
                                    : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 52,
                                      height: 52,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: Colors.white),
                                      ),
                                      child: AnimatedSwitcher(
                                        duration:
                                            const Duration(milliseconds: 220),
                                        child: ClipRRect(
                                          key: ValueKey(imgs[slot.$1] != null),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          child: imgs[slot.$1] != null
                                              ? Image.memory(
                                                  imgs[slot.$1]!,
                                                  width: 52,
                                                  height: 52,
                                                  fit: BoxFit.cover,
                                                )
                                              : Image.asset(
                                                  displayImageAssets[slot.$1]!,
                                                  width: 52,
                                                  height: 52,
                                                  fit: BoxFit.cover,
                                                ),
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
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: isDark
                                                    ? Colors.white
                                                    : const Color(0xFF2B2350),
                                              )),
                                          Text(slot.$3,
                                              style: TextStyle(
                                                  fontSize: 11.5,
                                                  color: isDark
                                                      ? const Color(0xFFB8B0D8)
                                                      : const Color(
                                                          0xFF5A527A))),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    OutlinedButton(
                                      onPressed: () async {
                                        final res =
                                            await FilePicker.platform.pickFiles(
                                          type: FileType.image,
                                          withData: true,
                                        );
                                        if (res != null &&
                                            res.files.single.bytes != null) {
                                          final updatedImages = {
                                            ...imgs,
                                            slot.$1: res.files.single.bytes!,
                                          };
                                          setState(() {
                                            _draftImages = updatedImages;
                                          });
                                          _markDirty();
                                        }
                                      },
                                      style: OutlinedButton.styleFrom(
                                        backgroundColor: isDark
                                            ? const Color(0xFF2B2452)
                                            : Colors.white,
                                        foregroundColor: isDark
                                            ? const Color(0xFFCFC6FF)
                                            : const Color(0xFF6B49B8),
                                        side: BorderSide(
                                          color: isDark
                                              ? const Color(0xFF473D7A)
                                              : const Color(0xFFD8B4FE),
                                        ),
                                        shape: const StadiumBorder(),
                                      ),
                                      child: const Text('Ganti foto'),
                                    ),
                                    if (imgs[slot.$1] != null)
                                      TextButton(
                                        onPressed: () async {
                                          if (!await showDeleteConfirmationDialog(
                                                  context) ||
                                              !context.mounted) {
                                            return;
                                          }
                                          final updatedImages =
                                              Map.of(_draftImages)
                                                ..remove(slot.$1);
                                          setState(() {
                                            _draftImages = updatedImages;
                                          });
                                          _markDirty();
                                        },
                                        child: const Text('Hapus'),
                                      ),
                                  ],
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
