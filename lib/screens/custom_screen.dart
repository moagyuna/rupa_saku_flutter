import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/seed.dart';
import '../models/models.dart';
import '../state/providers.dart';
import '../theme.dart';
import '../widgets/responsive.dart';
import '../widgets/clay_animations.dart';
import 'cart_screen.dart'
    show ConfirmedOrder, IndoPhoneTextFormatter, OrderConfirmationCard;

class CustomScreen extends ConsumerStatefulWidget {
  const CustomScreen({super.key});

  @override
  ConsumerState<CustomScreen> createState() => _CustomScreenState();
}

class _CustomScreenState extends ConsumerState<CustomScreen> {
  final _formKey = GlobalKey<FormState>();
  final _detailCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  String _jenis = categories.first;
  String? _refFileName;
  Uint8List? _selectedImageBytes;
  Map<String, dynamic>? _confirmedData;
  bool _submitting = false;
  String? _lastNavPath;
  String? _lastTabVisit;

  @override
  void dispose() {
    _detailCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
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
        items: const <CartItem>[],
        products: const <Product>[],
        logoBytes: data['logoBytes'] as Uint8List?,
      ),
      onTrack: () => context.go('/lacak?id=${data['orderId']}'),
      onHome: () {
        setState(() => _confirmedData = null);
        context.go('/');
      },
    );
  }

  Future<void> _submit() async {
    if (_submitting || _confirmedData != null) return;
    setState(() => _submitting = true);
    try {
      if (_formKey.currentState?.validate() != true) {
        showClayToast(
          context,
          'Lengkapi jenis request, detail, nama, dan nomor WhatsApp.',
          isError: true,
        );
        return;
      }

      final jenis = _jenis;
      final detail = _detailCtrl.text.trim();
      final customerName = _nameCtrl.text.trim();
      final customerWhatsApp = _phoneCtrl.text.trim();
      final configuredWhatsApp = ref.read(settingsProvider).wa.trim();
      var storeWaNumber = normalizeWaNumber(
        configuredWhatsApp.isEmpty ? '6287749441279' : configuredWhatsApp,
      );
      if (storeWaNumber.isEmpty) {
        storeWaNumber = '6287749441279';
      } else if (!storeWaNumber.startsWith('62')) {
        storeWaNumber = '62$storeWaNumber';
      }
      final storeWhatsApp = storeWaNumber;
      final referenceImageBytes = _selectedImageBytes;
      final referenceFileName = _refFileName;
      final id = generateOrderId();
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
      final dateStr = '${now.day} ${months[now.month - 1]} ${now.year} · '
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      final receiptDate = '${now.day.toString().padLeft(2, '0')}/'
          '${now.month.toString().padLeft(2, '0')}/${now.year} '
          '${now.hour.toString().padLeft(2, '0')}:'
          '${now.minute.toString().padLeft(2, '0')}';
      final order = LocalOrder(
        id: id,
        kind: 'custom',
        name: customerName,
        phone: customerWhatsApp,
        status: 'Baru',
        date: dateStr,
        summary: '$jenis: $detail',
        total: 0,
        quote: null,
        referenceImageBytes: referenceImageBytes,
      );
      final receiptText = [
        'RUPA SAKU CLAY',
        'WA: $storeWaNumber',
        '==============================',
        'No Pesanan: $id',
        'Tanggal: $dateStr',
        'Pelanggan: $customerName ($customerWhatsApp)',
        'Pengiriman: Custom Order',
        '------------------------------',
        'Jenis: $jenis',
        'Detail: $detail',
        if (referenceFileName != null) 'Referensi gambar: $referenceFileName',
        'Total Item: 1 Request',
        'Subtotal: Menunggu rincian harga',
        'Ongkir: Rp 0',
        'TOTAL TAGIHAN: Menunggu konfirmasi admin',
        '==============================',
        'Terima Kasih Sudah Berbelanja!',
        '*** PESANAN TERCATAT ***',
        'Made with love & a lil bit of chaos.',
      ].join('\n');
      final waUri = Uri.parse(
        'https://wa.me/$storeWaNumber?text=${Uri.encodeComponent(receiptText)}',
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
      if (!mounted) return;
      final logoBytes = ref.read(displayImagesProvider)['logo'];
      setState(() {
        _confirmedData = {
          'badge': 'Permintaan custom terkirim',
          'orderId': id,
          'customerName': customerName,
          'itemsSummary': [
            'Jenis: $jenis',
            'Detail: $detail',
            if (referenceFileName != null)
              'Referensi gambar: $referenceFileName',
          ],
          'totalText': 'Estimasi: Menunggu konfirmasi admin',
          'waUri': waUri,
          'waMessage': receiptText,
          'orderSnapshot': order,
          'storeWhatsApp': storeWhatsApp,
          'receiptDate': receiptDate,
          'logoBytes': logoBytes,
        };
        _detailCtrl.clear();
        _nameCtrl.clear();
        _phoneCtrl.clear();
        _jenis = categories.first;
        _refFileName = null;
        _selectedImageBytes = null;
      });
      showPastelConfettiOverlay(context);
      showClayToast(context, 'Permintaan custom berhasil dikirim!');
      var whatsappOpened = false;
      try {
        whatsappOpened = await launchResult;
      } on PlatformException {
        whatsappOpened = false;
      }
      if (!whatsappOpened && mounted) {
        showClayToast(context, 'WhatsApp tidak dapat dibuka', isError: true);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_confirmedData != null) {
      return _buildSubmittedConfirmationCard(context, _confirmedData!);
    }

    final rs = context.rs;
    return PageWrap(
      vertical: 28,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isWide(context) ? 26 : 16,
              vertical: 24,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: LinearGradient(
                colors: [rs.hero1, rs.hero2, rs.hero3],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pesan Custom',
                  style: Theme.of(context)
                      .textTheme
                      .headlineMedium
                      ?.copyWith(fontSize: 34, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Karakter, anabul, atau OC kamu jadi clay mungil.',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '1. Jenis produk',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 13.5),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final c in categories) ...[
                            ChoiceChip(
                              label: Text(c),
                              selected: _jenis == c,
                              onSelected: (_) => setState(() => _jenis = c),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '2. Gambar referensi',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 13.5),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () async {
                        final res = await FilePicker.platform.pickFiles(
                          type: FileType.image,
                          withData: true,
                        );
                        if (res != null && res.files.isNotEmpty) {
                          final f = res.files.first;
                          if (f.bytes != null) {
                            setState(() {
                              _refFileName = f.name;
                              _selectedImageBytes = f.bytes;
                            });
                          }
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: context.cs.primary,
                            width: 2,
                          ),
                        ),
                        child: _selectedImageBytes != null
                            ? Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.memory(
                                      _selectedImageBytes!,
                                      width: 84,
                                      height: 84,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _refFileName ?? 'Foto referensi',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: rs.purpleInk,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 8,
                                          children: [
                                            OutlinedButton.icon(
                                              onPressed: () async {
                                                final res = await FilePicker
                                                    .platform
                                                    .pickFiles(
                                                  type: FileType.image,
                                                  withData: true,
                                                );
                                                if (res != null &&
                                                    res.files.isNotEmpty &&
                                                    res.files.first.bytes !=
                                                        null) {
                                                  setState(() {
                                                    _refFileName =
                                                        res.files.first.name;
                                                    _selectedImageBytes =
                                                        res.files.first.bytes;
                                                  });
                                                }
                                              },
                                              icon: const Icon(
                                                  Icons.upload_outlined,
                                                  size: 16),
                                              label: const Text('Ganti'),
                                            ),
                                            TextButton.icon(
                                              style: TextButton.styleFrom(
                                                foregroundColor: rs.danger,
                                              ),
                                              onPressed: () => setState(() {
                                                _refFileName = null;
                                                _selectedImageBytes = null;
                                              }),
                                              icon: const Icon(
                                                  Icons.delete_outline,
                                                  size: 16),
                                              label: const Text('Hapus'),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                children: [
                                  Icon(Icons.cloud_upload_outlined,
                                      size: 28, color: rs.purpleInk),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Ketuk untuk unggah foto (opsional)',
                                    style: TextStyle(
                                      color: rs.purpleInk,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '3. Detail permintaan',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 13.5),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _detailCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText:
                            'Warna, ukuran, nama karakter, request lain...',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Tulis detail permintaanmu dulu'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Nama',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 13.5),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(hintText: 'Nama kamu'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Nama wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'No. WhatsApp',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 13.5),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [IndoPhoneTextFormatter()],
                      decoration:
                          const InputDecoration(hintText: '08xx-xxxx-xxxx'),
                      validator: (v) {
                        final digits =
                            (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                        return digits.length < 10
                            ? 'Nomor WhatsApp minimal 10 digit'
                            : null;
                      },
                    ),
                    const SizedBox(height: 18),
                    ClaySpringCard(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: rs.wa,
                          foregroundColor: const Color(0xFF08331B),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: _submitting ? null : _submit,
                        icon: const Icon(Icons.chat_bubble_outline),
                        label: Text(
                          _submitting ? 'Mengirim...' : 'Kirim Request',
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Harga dan ongkir custom dikonfirmasi admin lewat WhatsApp.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: rs.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
