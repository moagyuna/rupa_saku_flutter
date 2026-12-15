import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../logic/pricing.dart';
import '../state/providers.dart';
import '../theme.dart';
import '../widgets/app_shell.dart' show WhatsAppIcon;
import '../widgets/responsive.dart';
import 'home_screen.dart' show openWhatsApp;

const _infoPages = [
  ('faq', 'FAQ'),
  ('shipping', 'Shipping Policy'),
  ('return', 'Return Policy'),
  ('terms', 'Terms & Conditions'),
  ('policy', 'Terms & Policy'),
];

class InfoScreen extends ConsumerWidget {
  const InfoScreen({super.key, required this.page});
  final String page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final k = _infoPages.any((e) => e.$1 == page) ? page : 'policy';
    final title = _infoPages.firstWhere((e) => e.$1 == k).$2;
    final fm = settings.freeShipMin;
    final mail = settings.email;

    return PageWrap(
      vertical: 28,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        OutlinedButton.icon(
          onPressed: () => context.go('/'),
          icon: const Icon(Icons.arrow_back, size: 18),
          label: const Text('Beranda'),
        ),
        const SizedBox(height: 16),
        Text(title, style: Theme.of(context).textTheme.displayMedium),
        const SizedBox(height: 4),
        Text('Diperbarui Desember 2026',
            style: TextStyle(
                color: context.rs.muted, fontWeight: FontWeight.w600)),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final (id, label) in _infoPages)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  onTap: () => context.go('/info/$id'),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: id == k ? const Color(0xFF9F7BDD) : Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: id == k
                            ? const Color(0xFF9F7BDD)
                            : const Color(0xFFE6DFF5),
                      ),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: id == k ? Colors.white : const Color(0xFF2B2350),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 20),
        SelectionArea(
          child: k == 'faq'
              ? _FaqList(fm: fm)
              : Column(
                  children: [
                    for (final sec in _sectionsFor(k, fm, mail))
                      _FaqAccordionCard(
                        question: sec.$1,
                        answer: [
                          ...sec.$2,
                          for (final li in sec.$3) '• $li',
                        ].join('\n'),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Masih ada pertanyaan?',
                style: TextStyle(
                    color: context.rs.muted, fontWeight: FontWeight.w600)),
            OutlinedButton.icon(
              onPressed: () =>
                  openWhatsApp(settings.wa, 'Halo Rupa Saku, saya mau tanya.'),
              icon: const WhatsAppIcon(size: 18),
              label: const Text('Chat WhatsApp'),
            ),
          ],
        ),
      ]),
    );
  }
}

class _FaqList extends StatelessWidget {
  const _FaqList({required this.fm});
  final int fm;

  @override
  Widget build(BuildContext context) {
    final faqs = [
      (
        'Bagaimana cara memesan?',
        'Pilih produk, masukkan ke keranjang, isi data pemesan, lalu tekan Kirim Pesanan. '
            'Setelah itu lanjutkan ke WhatsApp supaya admin cepat memproses dan mengonfirmasi pembayaran. '
            'Langkah lengkapnya ada di bagian How to Order.'
      ),
      (
        'Apa bedanya Ready dan Custom?',
        'Ready berarti stok tersedia dan bisa langsung dipesan. Custom dibuat sesuai pesananmu, '
            'dengan harga dan waktu pengerjaan yang disepakati lewat WhatsApp.'
      ),
      (
        'Bagaimana cara pesan custom?',
        'Buka menu Custom Order, pilih jenis produk, unggah gambar referensi (opsional), '
            'tulis detailnya, lalu kirim. Admin akan menghubungi kamu untuk harga penawaran.'
      ),
      (
        'Bagaimana cara membayar?',
        'Pembayaran dikonfirmasi lewat WhatsApp setelah pesanan diterima admin.'
      ),
      (
        'Bagaimana cara melacak pesanan?',
        'Buka menu Lacak Pesanan dan masukkan nomor pesanan (contoh: RS-K7Q2X). '
            'Kamu bisa melihat status, lokasi paket saat ini, dan riwayat perjalanannya.'
      ),
      (
        'Berapa ongkirnya?',
        'Ongkir dihitung otomatis di keranjang setelah kamu memilih provinsi dan kota.'
            '${fm > 0 ? ' Belanja minimal ${rupiah(fm)} gratis ongkir.' : ''}'
      ),
      (
        'Bagaimana memakai kode promo?',
        'Kode promo yang aktif tampil di teks berjalan paling atas, dan lencana promo muncul '
            'di produk yang ikut promo. Masukkan kodenya di kolom Kode promo pada halaman keranjang.'
      ),
      (
        'Boleh retur atau tukar?',
        'Klaim hanya untuk barang rusak atau tidak sesuai pesanan, maksimal 2x24 jam setelah paket '
            'diterima dan dengan video unboxing. Detailnya ada di Return Policy.'
      ),
      (
        'Kenapa produk sedikit berbeda dari foto?',
        'Semua karya dibuat tangan dari awal, jadi tiap karya punya sedikit perbedaan warna dan bentuk. '
            'Itu bagian dari keunikannya.'
      ),
    ];

    return Column(children: [
      for (final (q, a) in faqs) _FaqAccordionCard(question: q, answer: a),
    ]);
  }
}

class _FaqAccordionCard extends StatefulWidget {
  const _FaqAccordionCard({required this.question, required this.answer});
  final String question;
  final String answer;

  @override
  State<_FaqAccordionCard> createState() => _FaqAccordionCardState();
}

class _FaqAccordionCardState extends State<_FaqAccordionCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF1E1B3A) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: dark ? const Color(0xFF342E5C) : const Color(0xFFE6DFF5),
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          colorScheme: Theme.of(context).colorScheme.copyWith(
                surface: dark ? const Color(0xFF1E1B3A) : Colors.white,
              ),
        ),
        child: ExpansionTile(
          shape: const Border(),
          collapsedShape: const Border(),
          onExpansionChanged: (v) => setState(() => _expanded = v),
          trailing: Icon(
            _expanded ? Icons.remove : Icons.add,
            color: const Color(0xFF6B49B8),
          ),
          title: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: dark ? Colors.white : const Color(0xFF2B2350),
            ),
            child: Text(widget.question),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              child: _expanded
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 300),
                        style: TextStyle(
                          height: 1.5,
                          color: dark
                              ? const Color(0xFFD5D0EA)
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                        child: Text(widget.answer),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

List<(String, List<String>, List<String>)> _sectionsFor(
    String k, int fm, String mail) {
  switch (k) {
    case 'howto':
      return const [
        (
          '1. Pilih produk atau custom',
          [
            'Jelajahi Katalog untuk produk Ready, atau buka menu Custom Order jika ingin membuat desain karakter/anabul sendiri.'
          ],
          []
        ),
        (
          '2. Masukkan ke keranjang & isi alamat',
          [
            'Pilih provinsi dan kota tujuan agar ongkos kirim terhitung otomatis. Kamu juga bisa memasukkan kode promo di keranjang.'
          ],
          []
        ),
        (
          '3. Kirim pesanan & konfirmasi WhatsApp',
          [
            'Setelah menekan Kirim Pesanan, kamu akan mendapat nomor pesanan (RS-xxxxx) dan diarahkan ke WhatsApp untuk konfirmasi pembayaran.'
          ],
          []
        ),
      ];
    case 'shipping':
      return [
        (
          'Asal kirim dan ekspedisi',
          [
            'Pesanan dikirim dari Pekanbaru, Riau menggunakan ekspedisi JNE, J&T Express, SiCepat, AnterAja, atau Pos Indonesia. Kalau ingin ekspedisi tertentu, tulis di catatan pesanan atau sampaikan lewat WhatsApp.'
          ],
          []
        ),
        (
          'Ongkos kirim',
          [
            'Ongkir dihitung otomatis di keranjang berdasarkan provinsi dan kota tujuan. Beberapa kota punya tarif khusus.',
            'Kota yang tidak ada di daftar dikonfirmasi admin lewat WhatsApp.'
          ],
          []
        ),
        (
          'Gratis ongkir',
          [
            fm > 0
                ? 'Belanja minimal ${rupiah(fm)} otomatis gratis ongkir. Kode promo gratis ongkir juga bisa dipakai di keranjang sesuai syarat minimal belanjanya.'
                : 'Gratis ongkir mengikuti kode promo yang sedang aktif. Lihat teks berjalan di bagian atas halaman.'
          ],
          []
        ),
        (
          'Estimasi tiba',
          [
            'Pengiriman ke luar daerah memakan waktu lebih lama, bisa sampai sekitar 7-12 hari untuk wilayah yang jauh. Estimasi untuk pesananmu tampil di menu Lacak Pesanan.'
          ],
          []
        ),
      ];
    case 'return':
      return const [
        (
          'Produk handmade',
          [
            'Setiap karya dibuat tangan satu per satu, jadi warna, ukuran, dan detail bisa sedikit berbeda dari foto. Perbedaan kecil ini wajar dan bukan cacat.'
          ],
          []
        ),
        (
          'Klaim yang bisa diajukan',
          [],
          [
            'Barang rusak saat diterima',
            'Barang yang diterima tidak sesuai pesanan (produk, jumlah, atau pilihan yang tertulis di catatan)'
          ]
        ),
        (
          'Cara mengajukan',
          [
            'Hubungi kami lewat WhatsApp maksimal 2x24 jam setelah paket diterima. Sertakan nomor pesanan, foto produk, dan video unboxing yang tidak terputus.'
          ],
          []
        ),
        (
          'Tidak bisa dikembalikan',
          [],
          [
            'Berubah pikiran atau salah pilih',
            'Custom order yang sudah dikerjakan sesuai detail yang disepakati',
            'Kerusakan akibat pemakaian, tarikan, atau perawatan yang kurang tepat',
            'Klaim tanpa video unboxing atau diajukan lewat batas waktu'
          ]
        ),
      ];
    case 'terms':
      return [
        (
          'Pemesanan',
          [
            'Dengan memesan di Rupa Saku Clay, kamu setuju dengan syarat ini. Pesanan dianggap masuk setelah kamu menekan Kirim Pesanan dan mendapat nomor pesanan.'
          ],
          []
        ),
        (
          'Harga dan pembayaran',
          [
            'Harga tertera dalam Rupiah dan dapat berubah sewaktu-waktu. Pembayaran dikonfirmasi lewat WhatsApp setelah pesanan diterima admin, dan pesanan diproses setelah pembayaran dikonfirmasi.'
          ],
          []
        ),
        (
          'Keamanan produk',
          [
            'Produk clay adalah barang dekorasi dan aksesori, bukan mainan. Jauhkan dari anak kecil yang bisa memasukkannya ke mulut.'
          ],
          []
        ),
        (
          'Kontak',
          ['Ada pertanyaan? Hubungi kami lewat WhatsApp atau email $mail.'],
          []
        ),
      ];
    default: // policy
      return [
        (
          'Data yang kami kumpulkan',
          [],
          [
            'Nama dan nomor WhatsApp',
            'Provinsi, kota, dan alamat lengkap pengiriman',
            'Catatan pesanan dan foto referensi (khusus custom order, opsional)'
          ]
        ),
        (
          'Untuk apa data dipakai',
          [
            'Data hanya dipakai untuk memproses pesanan, menghubungi kamu lewat WhatsApp, mengirim paket, dan menampilkan status di menu Lacak Pesanan.'
          ],
          []
        ),
        (
          'Hak kamu',
          [
            'Ingin data dikoreksi atau dihapus? Hubungi kami lewat WhatsApp atau email $mail.'
          ],
          []
        ),
      ];
  }
}
