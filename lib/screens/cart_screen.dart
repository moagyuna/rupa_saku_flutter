import 'dart:convert';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../logic/pricing.dart';
import '../models/models.dart';
import '../state/providers.dart';
import '../theme.dart';
import '../widgets/clay_animations.dart';
import '../widgets/product_card.dart';
import '../widgets/responsive.dart';

@JS('window.open')
external _PrintWindow? _openPrintWindow(
  String url,
  String target,
  String features,
);

@JS()
@staticInterop
class _PrintWindow {}

extension _PrintWindowOperations on _PrintWindow {
  external _PrintDocument get document;
}

@JS()
@staticInterop
class _PrintDocument {}

extension _PrintDocumentOperations on _PrintDocument {
  external void open();
  external void write(String contents);
  external void close();
}

String _formatReceiptDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} '
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

String _normalizeWhatsAppForLink(String raw) {
  var digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return '';
  if (digits.startsWith('0')) digits = '62${digits.substring(1)}';
  if (!digits.startsWith('62')) digits = '62$digits';
  return digits;
}

Future<Uint8List> _loadReceiptLogoBytes() async {
  final data = await rootBundle.load('assets/images/logo.png');
  return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
}

String _escapeHtml(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');

String _thermalReceiptHtml({
  required LocalOrder order,
  required String date,
  required String deliveryText,
  required String shippingLabel,
  required String storeWhatsApp,
  required String logoDataUri,
  required String displaySubtotal,
  required List<CartItem> items,
  required List<Product> products,
  required List<String> detailLines,
  required int totalQty,
}) {
  final itemMarkup = items.isEmpty
      ? [
          for (final line in detailLines)
            () {
              final parts = line.split('\n');
              if (parts.length < 2) {
                return '<div class="item">${_escapeHtml(line)}</div>';
              }
              final values = parts.last.split(RegExp(r'\s{2,}'));
              return '<div class="item">'
                  '<strong>${_escapeHtml(parts.first)}</strong>'
                  '<div class="item-row">'
                  '<span>${_escapeHtml(values.first)}</span>'
                  '${values.length > 1 ? '<strong>${_escapeHtml(values.last)}</strong>' : ''}'
                  '</div></div>';
            }(),
        ].join()
      : [
          for (final item in items)
            () {
              final product = productById(products, item.productId);
              final price = product?.price ?? 0;
              return '<div class="item">'
                  '<strong>${_escapeHtml(product?.name ?? 'Produk')}</strong>'
                  '<div class="item-row">'
                  '<span>${item.qty} x ${_escapeHtml(rupiah(price))}</span>'
                  '<strong>${_escapeHtml(rupiah(price * item.qty))}</strong>'
                  '</div></div>';
            }(),
        ].join();
  final totalLabel = order.kind == 'custom' && order.quote == null
      ? 'Menunggu konfirmasi admin'
      : rupiah(order.total);
  return '''<!doctype html>
<html lang="id">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Struk ${_escapeHtml(order.id)}</title>
<style>
@page { size: 80mm auto; margin: 4mm; }
* { box-sizing: border-box; }
body { margin: 0; color: #000; background: #fff; }
.receipt { width: 280px; margin: 12px auto; font-family: 'Courier New', monospace; font-size: 12px; color: #000; }
h1 { margin: 0; text-align: center; font-size: 15px; font-weight: 800; }
.center { text-align: center; }
.small { font-size: 11px; }
.divider { overflow: hidden; white-space: nowrap; text-align: center; font: 11px monospace; margin: 5px 0; }
.meta, .item-row, .sum { display: flex; justify-content: space-between; gap: 5px; }
.meta span:first-child, .sum span:first-child { flex: 1; }
.meta span:last-child, .sum span:last-child { text-align: right; }
.item { margin: 5px 0; }
.item-row { margin-top: 2px; }
.item-row span { flex: 1; }
.item-row strong { text-align: right; }
.total { font-size: 12px; font-weight: 800; }
.thanks { margin-top: 8px; text-align: center; font-weight: 700; }
</style>
</head>
<body>
<main class="receipt">
<img id="store-logo" src="$logoDataUri" style="width:56px;height:56px;border-radius:50%;object-fit:cover;display:block;margin:0 auto 8px;" alt="Logo Rupa Saku Clay">
<h1>RUPA SAKU CLAY</h1>
<div class="center small">Banjarmasin, Kalimantan Selatan</div>
<div class="center small">WA: ${_escapeHtml(_normalizeWhatsAppForLink(storeWhatsApp))}</div>
<div class="divider">==============================</div>
<div class="meta"><span>No Pesanan</span><strong>${_escapeHtml(order.id)}</strong></div>
<div class="meta"><span>Tanggal</span><span>${_escapeHtml(date)}</span></div>
<div class="meta"><span>Pelanggan</span><span>${_escapeHtml(order.name)} (${_escapeHtml(order.phone)})</span></div>
<div class="meta"><span>Pengiriman</span><span>${_escapeHtml(deliveryText)}</span></div>
${order.address.trim().isEmpty ? '' : '<div>Alamat: ${_escapeHtml(order.address)}</div>'}
${order.notes?.trim().isNotEmpty == true ? '<div>Catatan: ${_escapeHtml(order.notes!)}</div>' : ''}
<div class="divider">------------------------------</div>
$itemMarkup
<div class="divider">------------------------------</div>
${totalQty > 0 ? '<div class="sum"><span>Total Item</span><span>$totalQty Pcs</span></div>' : ''}
<div class="sum"><span>Subtotal</span><span>${_escapeHtml(displaySubtotal)}</span></div>
${order.discount > 0 ? '<div class="sum"><span>Diskon (${_escapeHtml(order.promoCode ?? '')})</span><span>-${_escapeHtml(rupiah(order.discount))}</span></div>' : ''}
<div class="sum"><span>${_escapeHtml(shippingLabel)}</span><span>${_escapeHtml(rupiah(order.shipping))}</span></div>
<div class="sum total"><span>TOTAL TAGIHAN</span><span>${_escapeHtml(totalLabel)}</span></div>
<div class="divider">==============================</div>
<div class="thanks">Terima Kasih Sudah Berbelanja!<br>Made with love &amp; a lil bit of chaos.<br>*** PESANAN TERCATAT ***</div>
</main>
<script>
(function () {
  var logo = document.getElementById('store-logo');
  var printed = false;
  function printReceipt() {
    if (printed) return;
    printed = true;
    window.focus();
    window.print();
  }
  if (logo && logo.complete && logo.naturalWidth > 0) {
    setTimeout(printReceipt, 0);
  } else if (logo) {
    logo.onload = printReceipt;
    logo.onerror = printReceipt;
  }
  setTimeout(printReceipt, 400);
})();
</script>
</body>
</html>''';
}

Future<void> showOrderInvoiceDialog(
  BuildContext context,
  LocalOrder order, {
  List<CartItem> items = const [],
  List<Product> products = const [],
  String storeWhatsApp = '',
  String? whatsappTarget,
  Uint8List? logoBytes,
  String? receiptDate,
  String? receiptText,
  bool openThermalReceiptDirectly = false,
}) {
  final rootContext = Navigator.of(context, rootNavigator: true).context;
  final date = receiptDate ?? order.date;
  final effectiveStoreWhatsApp =
      storeWhatsApp.trim().isEmpty ? '6287749441279' : storeWhatsApp;
  final targetNumber = (whatsappTarget?.trim().isNotEmpty ?? false)
      ? _normalizeWhatsAppForLink(whatsappTarget!.trim())
      : _normalizeWhatsAppForLink(effectiveStoreWhatsApp);
  final destinationParts = [
    order.dest.trim(),
    order.province.trim(),
  ].where((part) => part.isNotEmpty).toList();
  final deliveryText = destinationParts.isEmpty
      ? (order.kind == 'custom' ? 'Custom Order' : 'Belum ditentukan')
      : destinationParts.join(', ');
  final shippingLabel =
      order.dest.trim().isEmpty ? 'Ongkir' : 'Ongkir (${order.dest.trim()})';
  var totalQty = items.fold<int>(0, (sum, item) => sum + item.qty);
  var parsedItemsSubtotal = 0;
  final detailLines = <String>[];
  if (items.isEmpty) {
    var foundProductLine = false;
    for (final part in order.summary.split(', ')) {
      final match = RegExp(r'^(.*)\s×\s*(\d+)$').firstMatch(part.trim());
      if (match == null) continue;
      final name = match.group(1)!.trim();
      final quantity = int.tryParse(match.group(2)!) ?? 0;
      Product? product;
      for (final candidate in products) {
        if (candidate.name.trim().toLowerCase() == name.toLowerCase()) {
          product = candidate;
          break;
        }
      }
      totalQty += quantity;
      final price = product?.price;
      if (price != null) parsedItemsSubtotal += price * quantity;
      detailLines.add(
        price == null
            ? '$name ×$quantity'
            : '$name\n$quantity x ${rupiah(price)}  '
                '${rupiah(price * quantity)}',
      );
      foundProductLine = true;
    }
    if (!foundProductLine) detailLines.add(order.summary);
  } else {
    for (final item in items) {
      final product = productById(products, item.productId);
      final price = product?.price ?? 0;
      parsedItemsSubtotal += price * item.qty;
      detailLines.add(
        '${product?.name ?? 'Produk'}\n'
        '${item.qty} x ${rupiah(price)}  ${rupiah(price * item.qty)}',
      );
    }
  }
  final subtotalFromStoredTotals =
      (order.total - order.shipping + order.discount)
          .clamp(0, 0x7fffffff)
          .toInt();
  final displaySubtotal = order.subtotal > 0
      ? order.subtotal
      : parsedItemsSubtotal > 0
          ? parsedItemsSubtotal
          : subtotalFromStoredTotals;
  final displaySubtotalLabel = order.kind == 'custom' && order.quote == null
      ? 'Menunggu rincian harga'
      : displaySubtotal > 0
          ? rupiah(displaySubtotal)
          : totalQty > 0
              ? 'Menunggu rincian harga'
              : rupiah(0);
  final formattedReceipt = receiptText ??
      [
        'RUPA SAKU CLAY',
        'Banjarmasin, Kalimantan Selatan',
        'WA: ${_normalizeWhatsAppForLink(effectiveStoreWhatsApp)}',
        '==============================',
        'No Pesanan: ${order.id}',
        'Tanggal: $date',
        'Pelanggan: ${order.name} (${order.phone})',
        'Pengiriman: $deliveryText',
        if (order.address.trim().isNotEmpty) 'Alamat: ${order.address}',
        if (order.notes?.trim().isNotEmpty == true) 'Catatan: ${order.notes}',
        '------------------------------',
        ...detailLines,
        '------------------------------',
        if (items.isNotEmpty)
          'Total Item: $totalQty Pcs'
        else if (totalQty > 0)
          'Total Item: $totalQty Pcs'
        else if (order.kind == 'custom')
          'Total Item: 1 Request',
        'Subtotal: $displaySubtotalLabel',
        if (order.discount > 0) 'Diskon: -${rupiah(order.discount)}',
        '$shippingLabel: ${rupiah(order.shipping)}',
        if (order.kind == 'custom' && order.quote == null)
          'TOTAL TAGIHAN: Menunggu konfirmasi admin'
        else
          'TOTAL TAGIHAN: ${rupiah(order.total)}',
        '==============================',
        'Terima Kasih Sudah Berbelanja!',
        '*** PESANAN TERCATAT ***',
        'Made with love & a lil bit of chaos.',
      ].join('\n');

  Future<void> launchReceiptWhatsApp() async {
    final number = targetNumber;
    if (number.isEmpty) {
      if (rootContext.mounted) {
        showClayToast(rootContext, 'Nomor WhatsApp tidak tersedia',
            isError: true);
      }
      return;
    }
    final waUri = Uri.parse(
      'https://wa.me/$number?text=${Uri.encodeComponent(formattedReceipt)}',
    );
    final launchResult = launchUrl(waUri, webOnlyWindowName: '_blank');
    final launched = await launchResult;
    if (!launched && rootContext.mounted) {
      showClayToast(rootContext, 'WhatsApp tidak dapat dibuka', isError: true);
    }
  }

  Future<void> printReceipt() async {
    if (!kIsWeb) {
      if (rootContext.mounted) {
        showClayToast(rootContext, 'Cetak struk tersedia melalui browser.');
      }
      return;
    }

    final printWindow = _openPrintWindow('', '_blank', 'width=420,height=700');
    if (printWindow == null) {
      if (rootContext.mounted) {
        showClayToast(
          rootContext,
          'Pop-up cetak diblokir. Izinkan pop-up lalu coba lagi.',
          isError: true,
        );
      }
      return;
    }
    final printLogoBytes = logoBytes ?? await _loadReceiptLogoBytes();
    final isJpeg = printLogoBytes.length > 3 &&
        printLogoBytes[0] == 0xFF &&
        printLogoBytes[1] == 0xD8;
    final logoDataUri = 'data:${isJpeg ? 'image/jpeg' : 'image/png'};base64,'
        '${base64Encode(printLogoBytes)}';
    final html = _thermalReceiptHtml(
      order: order,
      date: date,
      deliveryText: deliveryText,
      shippingLabel: shippingLabel,
      storeWhatsApp: storeWhatsApp,
      logoDataUri: logoDataUri,
      displaySubtotal: displaySubtotalLabel,
      items: items,
      products: products,
      detailLines: detailLines,
      totalQty: totalQty,
    );
    final document = printWindow.document;
    document.open();
    document.write(html);
    document.close();
  }

  void openThermalReceipt() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!rootContext.mounted) return;
      showDialog<void>(
        context: rootContext,
        useRootNavigator: true,
        builder: (thermalContext) => AlertDialog(
          backgroundColor: const Color(0xFFFFFFFF),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Container(
              width: math.min(
                360.0,
                MediaQuery.sizeOf(thermalContext).width - 80,
              ),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFD8D8D8)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: DefaultTextStyle(
                  style: const TextStyle(
                    color: Color(0xFF1A1A1A),
                    fontSize: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: ClipOval(
                          child: logoBytes != null
                              ? Image.memory(
                                  logoBytes,
                                  width: 56,
                                  height: 56,
                                  fit: BoxFit.cover,
                                )
                              : Image.asset(
                                  'assets/images/logo.png',
                                  width: 56,
                                  height: 56,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const CircleAvatar(
                                    radius: 26,
                                    child: Icon(Icons.pets),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 7),
                      const Text(
                        'RUPA SAKU CLAY',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Text(
                        'Banjarmasin, Kalimantan Selatan',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11),
                      ),
                      Text(
                        'WA: ${_normalizeWhatsAppForLink(effectiveStoreWhatsApp)}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        '==============================',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontFamily: 'monospace', fontSize: 10),
                      ),
                      const SizedBox(height: 6),
                      _ReceiptInfoRow('No Pesanan', order.id),
                      _ReceiptInfoRow('Tanggal', date),
                      _ReceiptInfoRow(
                        'Pelanggan',
                        '${order.name} (${order.phone})',
                      ),
                      _ReceiptInfoRow(
                        'Pengiriman',
                        deliveryText,
                      ),
                      if (order.address.trim().isNotEmpty)
                        Text('Alamat: ${order.address}'),
                      if (order.notes?.trim().isNotEmpty == true)
                        Text('Catatan: ${order.notes}'),
                      const SizedBox(height: 6),
                      const Text(
                        '------------------------------',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontFamily: 'monospace', fontSize: 10),
                      ),
                      const SizedBox(height: 6),
                      if (items.isEmpty)
                        for (final line in detailLines)
                          Builder(builder: (_) {
                            final parts = line.split('\n');
                            if (parts.length < 2) {
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 3),
                                child: Text(line),
                              );
                            }
                            final values = parts.last.split(RegExp(r'\s{2,}'));
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    parts.first,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(values.first),
                                      if (values.length > 1)
                                        Text(
                                          values.last,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          })
                      else
                        for (final item in items)
                          Builder(builder: (_) {
                            final product =
                                productById(products, item.productId);
                            final price = product?.price ?? 0;
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    product?.name ?? 'Produk',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${item.qty} x ${rupiah(price)}',
                                      ),
                                      Text(
                                        rupiah(price * item.qty),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }),
                      const Text(
                        '------------------------------',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontFamily: 'monospace', fontSize: 10),
                      ),
                      if (items.isNotEmpty)
                        _ReceiptInfoRow('Total Item', '$totalQty Pcs')
                      else if (totalQty > 0)
                        _ReceiptInfoRow('Total Item', '$totalQty Pcs')
                      else if (order.kind == 'custom')
                        const _ReceiptInfoRow('Total Item', '1 Request'),
                      _ReceiptInfoRow('Subtotal', displaySubtotalLabel),
                      if (order.discount > 0)
                        _ReceiptInfoRow(
                          'Diskon (${order.promoCode ?? ''})',
                          '-${rupiah(order.discount)}',
                        ),
                      _ReceiptInfoRow(shippingLabel, rupiah(order.shipping)),
                      _ReceiptInfoRow(
                        'TOTAL TAGIHAN',
                        order.kind == 'custom' && order.quote == null
                            ? 'Menunggu konfirmasi admin'
                            : rupiah(order.total),
                        bold: true,
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        '==============================',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontFamily: 'monospace', fontSize: 10),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Terima Kasih Sudah Berbelanja!\n'
                        'Made with love & a lil bit of chaos.\n'
                        '*** PESANAN TERCATAT ***',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF1A1A1A),
                    side: const BorderSide(color: Color(0xFF777777)),
                  ),
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: formattedReceipt),
                    );
                    if (rootContext.mounted) {
                      showClayToast(rootContext, 'Teks struk disalin');
                    }
                  },
                  icon: const Icon(Icons.copy_outlined),
                  label: const Text('Salin Teks'),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFDBF5E5),
                    foregroundColor: const Color(0xFF153522),
                  ),
                  onPressed: launchReceiptWhatsApp,
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text('Teks WA'),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFECE8F5),
                    foregroundColor: const Color(0xFF241D36),
                  ),
                  onPressed: printReceipt,
                  icon: const Icon(Icons.print_outlined),
                  label: const Text('Cetak Struk'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(thermalContext).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF1A1A1A),
                  ),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  if (openThermalReceiptDirectly) {
    openThermalReceipt();
    return Future<void>.value();
  }

  return showDialog<void>(
    context: rootContext,
    useRootNavigator: true,
    builder: (invoiceContext) => AlertDialog(
      title: Text('Detail Pesanan · ${order.id}'),
      content: SizedBox(
        width: math.min(440.0, MediaQuery.sizeOf(invoiceContext).width - 56),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Tanggal: $date'),
              Text('Pelanggan: ${order.name}'),
              Text('WhatsApp: ${order.phone}'),
              if (order.dest.trim().isNotEmpty)
                Text('Pengiriman: ${order.dest}, ${order.province}'),
              if (order.address.trim().isNotEmpty)
                Text('Alamat: ${order.address}'),
              if (order.notes?.trim().isNotEmpty == true)
                Text('Catatan: ${order.notes}'),
              const SizedBox(height: 12),
              const Text(
                'Rincian pesanan',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              for (final line in detailLines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(line),
                ),
              const Divider(),
              _ReceiptInfoRow(
                'Total Tagihan',
                order.kind == 'custom' && order.quote == null
                    ? 'Menunggu harga dari admin'
                    : rupiah(order.total),
                bold: true,
              ),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton.icon(
          onPressed: () {
            Navigator.of(invoiceContext).pop();
            openThermalReceipt();
          },
          icon: const Icon(Icons.receipt_long_outlined),
          label: const Text('Struk Thermal & Kirim WA'),
        ),
        OutlinedButton.icon(
          onPressed: printReceipt,
          icon: const Icon(Icons.print_outlined),
          label: const Text('Simpan PDF / Cetak'),
        ),
        TextButton(
          onPressed: () => Navigator.of(invoiceContext).pop(),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );
}

class ConfirmedOrder {
  const ConfirmedOrder({
    required this.badge,
    required this.orderId,
    required this.customerName,
    required this.itemsSummary,
    required this.totalText,
    required this.waUri,
    required this.whatsappMessage,
    required this.orderSnapshot,
    required this.storeWhatsApp,
    required this.receiptDate,
    this.items = const [],
    this.products = const [],
    this.logoBytes,
  });

  final String badge;
  final String orderId;
  final String customerName;
  final List<String> itemsSummary;
  final String totalText;
  final Uri waUri;
  final String whatsappMessage;
  final LocalOrder orderSnapshot;
  final String storeWhatsApp;
  final String receiptDate;
  final List<CartItem> items;
  final List<Product> products;
  final Uint8List? logoBytes;
}

class OrderConfirmationCard extends StatelessWidget {
  const OrderConfirmationCard({
    super.key,
    required this.confirmedOrder,
    required this.onTrack,
    required this.onHome,
  });

  final ConfirmedOrder confirmedOrder;
  final VoidCallback onTrack;
  final VoidCallback onHome;

  Future<void> _launchWhatsApp(BuildContext context) async {
    final launchResult = launchUrl(
      confirmedOrder.waUri,
      mode: LaunchMode.platformDefault,
      webOnlyWindowName: '_blank',
    );
    if (!await launchResult && context.mounted) {
      showClayToast(context, 'WhatsApp tidak dapat dibuka', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) => PageWrap(
        vertical: 40,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF163832),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        confirmedOrder.badge,
                        style: const TextStyle(
                          color: Color(0xFF55D69B),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Terima kasih, ${confirmedOrder.customerName}!',
                      textAlign: TextAlign.center,
                      style:
                          Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                              ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Nomor pesananmu',
                      style: TextStyle(
                        color: context.rs.muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      confirmedOrder.orderId,
                      textAlign: TextAlign.center,
                      style:
                          Theme.of(context).textTheme.headlineLarge?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: context.rs.purpleInk,
                              ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Simpan nomor ini untuk melacak status. Lanjutkan ke WhatsApp supaya admin cepat memproses.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: context.rs.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2B2647),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final item in confirmedOrder.itemsSummary)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                item,
                                style: const TextStyle(
                                  color: Color(0xFFF3EFFB),
                                ),
                              ),
                            ),
                          const Divider(color: Color(0xFF6D6588)),
                          Text(
                            confirmedOrder.totalText,
                            style: const TextStyle(
                              color: Color(0xFFF3EFFB),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(maxHeight: 210),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF221D42),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: SingleChildScrollView(
                        child: SelectableText(
                          confirmedOrder.whatsappMessage,
                          style: const TextStyle(
                            color: Color(0xFFF3EFFB),
                            height: 1.45,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF25D366),
                            foregroundColor: const Color(0xFF08331B),
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
                          ),
                          onPressed: () => _launchWhatsApp(context),
                          icon: const Icon(Icons.chat_bubble_outline, size: 18),
                          label: const Text('Lanjut ke WhatsApp'),
                        ),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                          ),
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(
                                text: confirmedOrder.whatsappMessage,
                              ),
                            );
                            if (context.mounted) {
                              showClayToast(context, 'Pesan disalin');
                            }
                          },
                          child: const Text('Salin pesan'),
                        ),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                          ),
                          onPressed: () async => showOrderInvoiceDialog(
                            context,
                            confirmedOrder.orderSnapshot,
                            items: confirmedOrder.items,
                            products: confirmedOrder.products,
                            storeWhatsApp: confirmedOrder.storeWhatsApp,
                            whatsappTarget: confirmedOrder.storeWhatsApp,
                            logoBytes: confirmedOrder.logoBytes,
                            receiptDate: confirmedOrder.receiptDate,
                            receiptText: confirmedOrder.whatsappMessage,
                            openThermalReceiptDirectly: true,
                          ),
                          child: const Text('Lihat E-Struk'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                          ),
                          onPressed: onTrack,
                          child: const Text('Lacak pesanan'),
                        ),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                          ),
                          onPressed: onHome,
                          child: const Text('Kembali ke beranda'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class _ReceiptInfoRow extends StatelessWidget {
  const _ReceiptInfoRow(this.label, this.value, {this.bold = false});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(label)),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontWeight: bold ? FontWeight.w900 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
}

class IndoPhoneTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final allDigits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final digits =
        allDigits.length > 14 ? allDigits.substring(0, 14) : allDigits;
    final formatted = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) formatted.write('-');
      formatted.write(digits[i]);
    }
    final text = formatted.toString();

    int formattedOffset(int digitCount) {
      if (digitCount <= 0) return 0;
      var offset = digitCount + (digitCount - 1) ~/ 4;
      if (digitCount < digits.length && digitCount % 4 == 0) offset++;
      return offset;
    }

    int digitCountBefore(int offset) {
      final safeOffset = offset.clamp(0, newValue.text.length).toInt();
      final count = newValue.text
          .substring(0, safeOffset)
          .replaceAll(RegExp(r'[^0-9]'), '')
          .length;
      return count > digits.length ? digits.length : count;
    }

    final selection = newValue.selection;
    if (!selection.isValid ||
        selection.baseOffset < 0 ||
        selection.extentOffset < 0) {
      return TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection(
        baseOffset: formattedOffset(digitCountBefore(selection.baseOffset)),
        extentOffset: formattedOffset(digitCountBefore(selection.extentOffset)),
        affinity: selection.affinity,
        isDirectional: selection.isDirectional,
      ),
    );
  }
}

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});
  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _addr = TextEditingController();
  final _note = TextEditingController();
  final Set<String> _selectedIds = <String>{};
  Map<String, dynamic>? _confirmedData;
  String? _lastNavPath;
  String? _lastTabVisit;
  bool _voucherManuallyCleared = false;
  bool _selectionInitialized = false;
  bool _isEditing = false;
  int? _lastVoucherSubtotal;

  @override
  void dispose() {
    for (final c in [_name, _phone, _addr, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final uri = GoRouterState.of(context).uri;
    final tabVisit = uri.queryParameters['tabVisit'];
    if (_confirmedData != null &&
        (_lastNavPath != uri.path || _lastTabVisit != tabVisit)) {
      _confirmedData = null;
    }
    _lastNavPath = uri.path;
    _lastTabVisit = tabVisit;
  }

  Widget _buildSubmittedConfirmationCard(
    BuildContext context,
    Map<String, dynamic> data,
  ) {
    final orderSnapshot = data['orderSnapshot'] as LocalOrder;
    return OrderConfirmationCard(
      confirmedOrder: ConfirmedOrder(
        badge: data['badge'] as String,
        orderId: data['orderId'] as String,
        customerName: data['customerName'] as String,
        itemsSummary: data['itemsSummary'] as List<String>,
        totalText: data['totalText'] as String,
        waUri: data['waUri'] as Uri,
        whatsappMessage: data['waMessage'] as String,
        orderSnapshot: orderSnapshot,
        storeWhatsApp: data['storeWhatsApp'] as String,
        receiptDate: data['receiptDate'] as String,
        items: data['items'] as List<CartItem>,
        products: data['products'] as List<Product>,
        logoBytes: data['logoBytes'] as Uint8List?,
      ),
      onTrack: () => context.go('/lacak?id=${data['orderId']}'),
      onHome: () {
        setState(() => _confirmedData = null);
        context.go('/');
      },
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_voucherManuallyCleared) _autoApplyBestVoucher();
    });
  }

  void _autoApplyBestVoucher() {
    final selectedItems = ref
        .read(cartProvider)
        .where((item) => _selectedIds.contains(item.productId));
    final subtotal = _selectedSubtotalFor(
      ref.read(cartProvider),
      ref.read(allProductsProvider),
    );
    _lastVoucherSubtotal = subtotal;
    if (selectedItems.isEmpty) {
      if (ref.read(promoCodeProvider).isNotEmpty) {
        ref.read(promoCodeProvider.notifier).state = '';
      }
      return;
    }
    final zones = ref.read(zonesProvider);
    final zoneId = ref.read(zoneIdProvider);
    final zone = zones.where((z) => z.id == zoneId).firstOrNull;
    final city = ref.read(cityProvider);
    final promos = ref.read(promosProvider);
    final settings = ref.read(settingsProvider);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final regularTotal = calcCart(
      subtotal: subtotal,
      zone: zone,
      city: city,
      promoCode: '',
      promos: promos,
      freeShipMin: settings.freeShipMin,
    ).total;

    Promo? bestPromo;
    var bestDiscount = -1;
    for (final promo in promos) {
      if (!promo.active ||
          promo.minSpend > subtotal ||
          (promo.expires != null && promo.expires!.isBefore(today))) {
        continue;
      }
      final candidate = calcCart(
        subtotal: subtotal,
        zone: zone,
        city: city,
        promoCode: promo.code,
        promos: promos,
        freeShipMin: settings.freeShipMin,
      );
      if (candidate.promoError == null &&
          candidate.promo != null &&
          regularTotal - candidate.total > bestDiscount) {
        bestPromo = promo;
        bestDiscount = regularTotal - candidate.total;
      }
    }

    final nextCode = bestPromo?.code ?? '';
    if (ref.read(promoCodeProvider).toUpperCase() != nextCode.toUpperCase()) {
      ref.read(promoCodeProvider.notifier).state = nextCode;
    }
  }

  int _selectedSubtotalFor(List<CartItem> items, List<Product> products) =>
      items.where((item) => _selectedIds.contains(item.productId)).fold<int>(
            0,
            (sum, item) =>
                sum +
                ((productById(products, item.productId)?.price ?? 0) *
                    item.qty),
          );

  Future<void> _openVoucherPicker(List<Promo> promos, int subtotal) async {
    final controller = TextEditingController();
    var selectedCode = ref.read(promoCodeProvider);
    final chosenCode = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Pilih Voucher'),
          content: SizedBox(
            width: 440,
            height: 420,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Kode promo',
                          hintText: 'Masukkan kode voucher',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () {
                        final code = controller.text.trim().toUpperCase();
                        final promo = promos
                            .where((p) => p.code.toUpperCase() == code)
                            .firstOrNull;
                        if (promo == null) {
                          showClayToast(context, 'Kode voucher tidak tersedia',
                              isError: true);
                        } else if (subtotal < promo.minSpend) {
                          showClayToast(
                            context,
                            'Belanja ${rupiah(promo.minSpend - subtotal)} lagi untuk pakai',
                            isError: true,
                          );
                        } else {
                          setDialogState(() => selectedCode = promo.code);
                        }
                      },
                      child: const Text('Pakai'),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Expanded(
                  child: ListView(
                    children: [
                      Card(
                        child: ListTile(
                          onTap: () => setDialogState(() => selectedCode = ''),
                          leading: Icon(selectedCode.isEmpty
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked),
                          title: const Text('Tanpa voucher'),
                        ),
                      ),
                      for (final promo in promos)
                        Builder(builder: (_) {
                          final eligible = subtotal >= promo.minSpend;
                          final selected = selectedCode.toUpperCase() ==
                              promo.code.toUpperCase();
                          final benefit = switch (promo.type) {
                            PromoType.percent => 'Diskon ${promo.value}%',
                            PromoType.nominal =>
                              'Potongan ${rupiah(promo.value)}',
                            PromoType.ongkir => 'Gratis ongkir',
                          };
                          return Card(
                            child: ListTile(
                              enabled: eligible,
                              onTap: eligible
                                  ? () => setDialogState(
                                      () => selectedCode = promo.code)
                                  : null,
                              leading: Icon(
                                selected
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked,
                                color: selected ? context.rs.greenInk : null,
                              ),
                              title: Text(promo.code),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(benefit),
                                  Text(
                                      'Min. belanja ${rupiah(promo.minSpend)}'),
                                  Text(
                                    eligible
                                        ? 'Bisa digunakan'
                                        : 'Belanja ${rupiah(promo.minSpend - subtotal)} lagi untuk pakai',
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
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(selectedCode),
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();

    if (!mounted || chosenCode == null) return;
    final previousCode = ref.read(promoCodeProvider);
    ref.read(promoCodeProvider.notifier).state = chosenCode;
    _voucherManuallyCleared = chosenCode.isEmpty;
    if (chosenCode.isNotEmpty) {
      showClayToast(context, 'Voucher $chosenCode dipakai!');
    } else if (previousCode.isNotEmpty) {
      showClayToast(context, 'Voucher $previousCode dilepas!');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_confirmedData != null) {
      return _buildSubmittedConfirmationCard(context, _confirmedData!);
    }

    ref.listen(cartProvider, (previous, next) {
      final previousIds = (previous ?? const <CartItem>[])
          .map((item) => item.productId)
          .toSet();
      final nextIds = next.map((item) => item.productId).toSet();
      final addedIds = nextIds.difference(previousIds);
      if (addedIds.isEmpty && previousIds.length == nextIds.length) return;
      setState(() {
        _selectedIds.removeWhere((id) => !nextIds.contains(id));
        _selectedIds.addAll(addedIds);
      });
      if (!_voucherManuallyCleared) _autoApplyBestVoucher();
    });

    final items = ref.watch(cartProvider);
    final products = ref.watch(allProductsProvider);
    final itemIds = items.map((item) => item.productId).toSet();
    if (!_selectionInitialized) {
      _selectedIds.addAll(itemIds);
      _selectionInitialized = true;
    } else {
      _selectedIds.removeWhere((id) => !itemIds.contains(id));
    }
    ref.listen(cartTotalsProvider, (previous, next) {
      final subtotal = _selectedSubtotalFor(
          ref.read(cartProvider), ref.read(allProductsProvider));
      if (subtotal == _lastVoucherSubtotal) return;
      _lastVoucherSubtotal = subtotal;
      if (!_voucherManuallyCleared) _autoApplyBestVoucher();
    });

    final selectedItems =
        items.where((item) => _selectedIds.contains(item.productId)).toList();
    final selectedSubtotal = _selectedSubtotalFor(items, products);
    final zones = ref.watch(zonesProvider);
    final zoneId = ref.watch(zoneIdProvider);
    final city = ref.watch(cityProvider);
    final settings = ref.watch(settingsProvider);
    final allPromos = ref.watch(promosProvider);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final promos = allPromos
        .where((p) =>
            p.active && (p.expires == null || !p.expires!.isBefore(today)))
        .toList();
    final zone = zones.where((z) => z.id == zoneId).firstOrNull;
    final totals = calcCart(
      subtotal: selectedSubtotal,
      zone: zone,
      city: city,
      promoCode: ref.watch(promoCodeProvider),
      promos: allPromos,
      freeShipMin: settings.freeShipMin,
    );
    final displayDiscount = selectedItems.isEmpty ? 0 : totals.discount;
    final displayShipping = selectedItems.isEmpty ? 0 : totals.shipping;
    final displayTotal = selectedItems.isEmpty ? 0 : totals.total;
    final wide = isWide(context);

    if (items.isEmpty) {
      return PageWrap(
        vertical: 60,
        child: Column(children: [
          const NaturalEmptyState(
            message: 'Keranjang masih kosong.',
          ),
          const SizedBox(height: 16),
          ClaySpringCard(
            child: FilledButton(
              onPressed: () => context.go('/katalog'),
              child: const Text('Lihat Katalog'),
            ),
          ),
        ]),
      );
    }

    final list = Column(
      children: [
        Row(
          children: [
            Checkbox(
              tristate: true,
              value: selectedItems.length == items.length
                  ? true
                  : selectedItems.isEmpty
                      ? false
                      : null,
              onChanged: (value) {
                setState(() {
                  if (value == true) {
                    _selectedIds.addAll(itemIds);
                  } else {
                    _selectedIds.removeAll(itemIds);
                  }
                });
                if (!_voucherManuallyCleared) _autoApplyBestVoucher();
              },
            ),
            const Text('Pilih Semua'),
            const Spacer(),
            if (_isEditing)
              TextButton.icon(
                onPressed: selectedItems.isEmpty
                    ? null
                    : () {
                        final ids = selectedItems
                            .map((item) => item.productId)
                            .toList();
                        ref.read(cartProvider.notifier).removeItems(ids);
                        _selectedIds.removeAll(ids);
                        showClayToast(context, 'Item terpilih dihapus');
                      },
                icon: const Icon(Icons.delete_outline),
                label: Text('Hapus (${_selectedIds.length})'),
              ),
          ],
        ),
        for (final it in items)
          Builder(builder: (_) {
            final p = productById(products, it.productId);
            if (p == null) return const SizedBox.shrink();
            return Dismissible(
              key: ValueKey(it.productId),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: context.cs.error,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'Hapus',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              onDismissed: (_) {
                ref.read(cartProvider.notifier).remove(p.id);
                showClayToast(context, 'Item dihapus dari keranjang');
              },
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(children: [
                    Checkbox(
                      value: _selectedIds.contains(p.id),
                      onChanged: (value) {
                        setState(() {
                          if (value == true) {
                            _selectedIds.add(p.id);
                          } else {
                            _selectedIds.remove(p.id);
                          }
                        });
                        if (!_voucherManuallyCleared) _autoApplyBestVoucher();
                      },
                    ),
                    SizedBox(
                        width: 68,
                        height: 68,
                        child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: ProductImage(p))),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name,
                                style: Theme.of(context).textTheme.titleMedium),
                            Text(rupiah(p.price),
                                style: TextStyle(color: context.rs.muted)),
                            Row(children: [
                              IconButton(
                                  onPressed: () {
                                    ref
                                        .read(cartProvider.notifier)
                                        .change(p.id, -1);
                                    showClayToast(
                                        context, 'Jumlah keranjang diperbarui');
                                  },
                                  icon:
                                      const Icon(Icons.remove_circle_outline)),
                              Text('${it.qty}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800)),
                              IconButton(
                                  onPressed: () {
                                    ref
                                        .read(cartProvider.notifier)
                                        .change(p.id, 1);
                                    showClayToast(
                                        context, 'Jumlah keranjang diperbarui');
                                  },
                                  icon: const Icon(Icons.add_circle_outline)),
                            ]),
                          ]),
                    ),
                    if (!_isEditing && wide)
                      TextButton(
                        onPressed: () {
                          ref.read(cartProvider.notifier).remove(p.id);
                          showClayToast(context, 'Item dihapus dari keranjang');
                        },
                        child: Text('Hapus',
                            style: TextStyle(color: context.cs.error)),
                      ),
                  ]),
                ),
              ),
            );
          }),
      ].expand((w) => [w, const SizedBox(height: 12)]).toList(),
    );

    final summary = Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Pengiriman', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          TextField(
              controller: _name,
              decoration: const InputDecoration(
                  labelText: 'Nama', hintText: 'Nama kamu')),
          const SizedBox(height: 10),
          TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [IndoPhoneTextFormatter()],
              decoration: const InputDecoration(
                  labelText: 'No. WhatsApp', hintText: '08xx-xxxx-xxxx')),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: zoneId,
            decoration: const InputDecoration(labelText: 'Provinsi'),
            items: [
              for (final z in zones)
                DropdownMenuItem(value: z.id, child: Text(z.name))
            ],
            onChanged: (v) {
              ref.read(zoneIdProvider.notifier).state = v;
              ref.read(cityProvider.notifier).state = null;
            },
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            key: ValueKey(zoneId),
            initialValue: city,
            decoration: const InputDecoration(labelText: 'Kota / Kabupaten'),
            items: [
              for (final c in zone?.cities ?? const <String>[])
                DropdownMenuItem(value: c, child: Text(c))
            ],
            onChanged: zone == null
                ? null
                : (v) => ref.read(cityProvider.notifier).state = v,
          ),
          const SizedBox(height: 10),
          TextField(
              controller: _addr,
              maxLines: 2,
              decoration: const InputDecoration(
                  labelText: 'Alamat lengkap',
                  hintText: 'Jalan, nomor, kecamatan, kode pos')),
          const SizedBox(height: 10),
          TextField(
              controller: _note,
              maxLines: 2,
              decoration: const InputDecoration(
                  labelText: 'Catatan', hintText: 'Warna, bungkus kado, dll.')),
          const SizedBox(height: 14),
          InkWell(
            onTap: () => _openVoucherPicker(promos, totals.subtotal),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: context.cs.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.rs.line),
              ),
              child: Row(
                children: [
                  Icon(Icons.confirmation_number_outlined,
                      size: 20, color: context.rs.purpleInk),
                  const SizedBox(width: 8),
                  const Text(
                    'Voucher',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  Container(
                    constraints: const BoxConstraints(maxWidth: 210),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: selectedItems.isNotEmpty && totals.promo != null
                          ? context.rs.mintSoft
                          : context.rs.purpleSoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      selectedItems.isNotEmpty && totals.promo != null
                          ? '${totals.promo!.code} · −${rupiah(totals.discount)}'
                          : selectedItems.isEmpty
                              ? 'Pilih item terlebih dahulu'
                              : 'Pilih Voucher',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selectedItems.isNotEmpty && totals.promo != null
                            ? context.rs.greenInk
                            : context.rs.purpleInk,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right, color: context.rs.muted),
                ],
              ),
            ),
          ),
          const Divider(height: 28),
          _Row('Subtotal', rupiah(totals.subtotal)),
          if (displayDiscount > 0)
            _Row('Diskon ${totals.promo?.code ?? ''}',
                '− ${rupiah(displayDiscount)}',
                color: context.rs.greenInk),
          _Row(
              'Ongkir${city != null ? ' ($city)' : ''}',
              selectedItems.isEmpty
                  ? 'pilih item'
                  : zone == null || city == null
                      ? 'pilih provinsi & kota'
                      : displayShipping == 0
                          ? 'GRATIS'
                          : rupiah(displayShipping)),
          const Divider(height: 28),
          _Row(
            'Total',
            rupiah(displayTotal),
            big: true,
            rollingValue: displayTotal,
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ClaySpringCard(
              child: FilledButton.icon(
                onPressed: selectedItems.isEmpty
                    ? null
                    : () {
                        final checkedOutItems =
                            List<CartItem>.unmodifiable(selectedItems);
                        final checkedOutIds = checkedOutItems
                            .map((item) => item.productId)
                            .toList(growable: false);
                        _checkout(
                          settings,
                          products,
                          checkedOutItems,
                          totals,
                          zone,
                          city,
                          checkedOutIds,
                        );
                      },
                icon: const Icon(Icons.chat_bubble_outline, size: 18),
                label: const Text('Pesan via WhatsApp'),
              ),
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
        Row(
          children: [
            Expanded(
              child: Text(
                'Keranjang Belanja',
                style: Theme.of(context).textTheme.displayMedium,
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _isEditing = !_isEditing),
              child: Text(_isEditing ? 'Selesai' : 'Ubah'),
            ),
          ],
        ),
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

  Future<void> _checkout(
    StoreSettings settings,
    List<Product> products,
    List<CartItem> items,
    CartTotals totals,
    ShippingZone? zone,
    String? city,
    List<String> checkedOutIds,
  ) async {
    if (items.isEmpty || _confirmedData != null) return;
    if (_name.text.trim().isEmpty ||
        _phone.text.trim().isEmpty ||
        _addr.text.trim().isEmpty) {
      showClayToast(context, 'Lengkapi nama, nomor WhatsApp, dan alamat dulu',
          isError: true);
      return;
    }
    if (_phone.text.replaceAll(RegExp(r'[^0-9]'), '').length < 10) {
      showClayToast(context, 'Nomor WhatsApp minimal 10 digit', isError: true);
      return;
    }
    if (zone == null || city == null) {
      showClayToast(context, 'Pilih provinsi dan kota dulu', isError: true);
      return;
    }
    final outerContext = context;
    final orderId = generateOrderId();
    final receiptItems = List<CartItem>.unmodifiable(items);
    final receiptProducts = List<Product>.unmodifiable(products);
    final subtotal = totals.subtotal;
    final discount = totals.discount;
    final shippingFee = totals.shipping;
    final total = totals.total;
    final customerName = _name.text.trim();
    final customerWhatsApp = _phone.text.trim();
    final province = zone.name;
    final destinationCity = city;
    final address = _addr.text.trim();
    final notes = _note.text.trim();
    final configuredWhatsApp = settings.wa.trim();
    final normalizedStoreWhatsApp = _normalizeWhatsAppForLink(
      configuredWhatsApp.isEmpty ? '6287749441279' : configuredWhatsApp,
    );
    final storeWhatsApp = normalizedStoreWhatsApp.isEmpty
        ? '6287749441279'
        : normalizedStoreWhatsApp;
    final itemsSummary = [
      for (final it in receiptItems)
        '${productById(receiptProducts, it.productId)?.name ?? 'Produk'} ×${it.qty}',
    ];
    final lines = itemsSummary.join(', ');
    final now = DateTime.now();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des'
    ];
    final orderDate = '${now.day} ${months[now.month - 1]} ${now.year} · '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final receiptDate = _formatReceiptDate(now);
    final storeLogoBytes = ref.read(displayImagesProvider)['logo'];
    final order = LocalOrder(
      id: orderId,
      kind: 'katalog',
      name: customerName,
      status: 'Baru',
      phone: customerWhatsApp,
      date: orderDate,
      summary: lines,
      total: total,
      subtotal: subtotal,
      discount: discount,
      shipping: shippingFee,
      address: address,
      province: province,
      dest: destinationCity,
      eta: zone.eta,
      loc: 'Pesanan diterima',
      locAt: 'Baru saja',
      promoCode: totals.promo?.code,
      notes: notes,
      log: const [],
    );
    const shopName = 'Rupa Saku Clay';
    final receipt = _receiptText(
      shopName,
      order,
      receiptItems,
      receiptProducts,
      storeWhatsApp,
      receiptDate,
    );
    final waUri = Uri.parse(
      'https://wa.me/$storeWhatsApp?text=${Uri.encodeComponent(receipt)}',
    );
    var launchResult = Future<bool>.value(false);
    try {
      launchResult = launchUrl(
        waUri,
        mode: LaunchMode.platformDefault,
        webOnlyWindowName: '_blank',
      );
    } on PlatformException {
      launchResult = Future<bool>.value(false);
    }
    ref.read(ordersProvider.notifier).add(order);
    ref.read(cartProvider.notifier).removeItems(checkedOutIds);
    _selectedIds.removeAll(checkedOutIds);
    if (!mounted) return;
    setState(() {
      _confirmedData = {
        'badge': 'Pesanan terkirim',
        'orderId': orderId,
        'customerName': customerName,
        'itemsSummary': itemsSummary,
        'totalText': rupiah(total),
        'waUri': waUri,
        'waMessage': receipt,
        'orderSnapshot': order,
        'storeWhatsApp': storeWhatsApp,
        'receiptDate': receiptDate,
        'items': receiptItems,
        'products': receiptProducts,
        'logoBytes': storeLogoBytes,
      };
    });
    showPastelConfettiOverlay(outerContext);
    var whatsappOpened = false;
    try {
      whatsappOpened = await launchResult;
    } on PlatformException {
      whatsappOpened = false;
    }
    if (!whatsappOpened && outerContext.mounted) {
      showClayToast(
        outerContext,
        'WhatsApp tidak dapat dibuka. Gunakan tombol Buka WhatsApp pada E-Struk.',
        isError: true,
      );
    }
  }

  String _receiptText(
    String shop,
    LocalOrder order,
    List<CartItem> items,
    List<Product> products,
    String whatsapp,
    String receiptDate,
  ) {
    final deliveryParts = [
      order.dest.trim(),
      order.province.trim(),
    ].where((part) => part.isNotEmpty);
    final productLines = [
      for (final item in items)
        () {
          final product = productById(products, item.productId);
          final price = product?.price ?? 0;
          return '${product?.name ?? 'Produk'}\n'
              '${item.qty} x ${rupiah(price)}  ${rupiah(price * item.qty)}';
        }(),
    ];
    final totalQty = items.fold<int>(0, (sum, item) => sum + item.qty);
    return [
      shop.toUpperCase(),
      'Banjarmasin, Kalimantan Selatan',
      'WA: ${_normalizeWhatsAppForLink(whatsapp)}',
      '==============================',
      'No Pesanan: ${order.id}',
      'Tanggal: $receiptDate',
      'Pelanggan: ${order.name} (${order.phone})',
      'Pengiriman: ${deliveryParts.isEmpty ? 'Belum ditentukan' : deliveryParts.join(', ')}',
      'Alamat: ${order.address}',
      if (order.notes?.trim().isNotEmpty == true) 'Catatan: ${order.notes}',
      '------------------------------',
      '',
      ...productLines,
      '------------------------------',
      'Subtotal: ${rupiah(order.subtotal)}',
      if (order.discount > 0)
        'Diskon (${order.promoCode ?? ''}): -${rupiah(order.discount)}',
      'Ongkir (${order.dest}): ${rupiah(order.shipping)}',
      'Total Item: $totalQty Pcs',
      'TOTAL TAGIHAN: ${rupiah(order.total)}',
      '==============================',
      '',
      'Terima Kasih Sudah Berbelanja!',
      '*** PESANAN TERCATAT ***',
      'Made with love & a lil bit of chaos.',
    ].join('\n');
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value,
      {this.big = false, this.color, this.rollingValue});
  final String label, value;
  final bool big;
  final Color? color;
  final int? rollingValue;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child:
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label,
              style: TextStyle(
                  fontSize: big ? 18 : 15,
                  fontWeight: big ? FontWeight.w800 : FontWeight.w600)),
          if (rollingValue != null)
            RollingNumberText(
              value: rollingValue!,
              format: (number) => rupiah(number.toInt()),
              style: TextStyle(
                  fontSize: big ? 18 : 15,
                  fontWeight: FontWeight.w800,
                  color: color),
            )
          else
            Text(value,
                style: TextStyle(
                    fontSize: big ? 18 : 15,
                    fontWeight: FontWeight.w800,
                    color: color)),
        ]),
      );
}
