import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/seed.dart';
import '../state/providers.dart';
import '../theme.dart';
import '../widgets/responsive.dart';
import 'home_screen.dart' show openWhatsApp;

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
  LocalOrder? _submitted;

  @override
  void dispose() {
    _detailCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final id = generateOrderId();
    final now = DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    final dateStr = '${now.day} ${months[now.month - 1]} ${now.year}';
    final order = LocalOrder(
      id: id,
      kind: 'custom',
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      status: 'Baru',
      date: dateStr,
      summary: '$_jenis: ${_detailCtrl.text.trim()}',
      total: 0,
      quote: null,
      referenceImageBytes: _selectedImageBytes,
    );
    ref.read(ordersProvider.notifier).add(order);
    setState(() => _submitted = order);
  }

  @override
  Widget build(BuildContext context) {
    if (_submitted != null) {
      return _CustomSuccess(
        order: _submitted!,
        jenis: _jenis,
        detail: _detailCtrl.text.trim(),
        wa: ref.watch(settingsProvider).wa,
        onReset: () {
          _detailCtrl.clear();
          _nameCtrl.clear();
          _phoneCtrl.clear();
          setState(() {
            _submitted = null;
            _refFileName = null;
            _selectedImageBytes = null;
          });
        },
      );
    }

    final rs = context.rs;
    return PageWrap(
      vertical: 28,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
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
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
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
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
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
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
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
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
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
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration:
                          const InputDecoration(hintText: '08xx-xxxx-xxxx'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Nomor WhatsApp wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: rs.wa,
                        foregroundColor: const Color(0xFF08331B),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _submit,
                      icon: const Icon(Icons.chat_bubble_outline),
                      label: const Text('Kirim Request'),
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

class _CustomSuccess extends StatelessWidget {
  const _CustomSuccess({
    required this.order,
    required this.jenis,
    required this.detail,
    required this.wa,
    required this.onReset,
  });

  final LocalOrder order;
  final String jenis, detail, wa;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final rs = context.rs;
    final msg =
        'Halo Rupa Saku, saya request custom (${order.id}): $jenis. $detail';

    return PageWrap(
      vertical: 40,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: rs.mintSoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  'Pesanan terkirim',
                  style: TextStyle(
                    color: rs.greenInk,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Terima kasih, ${order.name}!',
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontSize: 30),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Nomor pesananmu',
                style: TextStyle(color: rs.muted, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              SelectableText(
                order.id,
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      fontSize: 34,
                      color: rs.purpleInk,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Simpan nomor ini untuk melacak status. Lanjutkan ke WhatsApp supaya admin cepat memproses.',
                textAlign: TextAlign.center,
                style: TextStyle(color: rs.muted, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: rs.surface2,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: rs.line),
                ),
                child: SelectableText(msg),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: rs.wa,
                      foregroundColor: const Color(0xFF08331B),
                    ),
                    onPressed: () => openWhatsApp(wa, msg),
                    icon: const Icon(Icons.chat_bubble_outline, size: 18),
                    label: const Text('Lanjut ke WhatsApp'),
                  ),
                  OutlinedButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: msg));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Pesan disalin')),
                      );
                    },
                    child: const Text('Salin pesan'),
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
                    onPressed: () => context.go('/lacak?id=${order.id}'),
                    child: const Text('Lacak pesanan'),
                  ),
                  OutlinedButton(
                    onPressed: onReset,
                    child: const Text('Buat request lagi'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
