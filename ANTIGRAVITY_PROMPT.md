# Prompt untuk Antigravity

Salin isi di bawah garis ini ke Antigravity, bersama folder proyek ini
(termasuk `html_reference/Rupa_Saku_Clay_Toko.html`).

---

Kamu mengembangkan toko online **Rupa Saku Clay** (clay handmade: phone strap, ganci,
hippers, bag charm) menjadi **Flutter Web** yang bisa dibuka di HP lewat link
(PWA, tanpa unduh) dan tampil lebar di desktop.

## Sumber kebenaran
`html_reference/Rupa_Saku_Clay_Toko.html` adalah desain dan perilaku acuan.
Satu file berisi CSS, data contoh, dan semua halaman (JavaScript). Tiru
tampilan, teks (bahasa Indonesia), warna, bentuk, dan alurnya. Folder `lib/`
sudah berisi kerangka. Lanjutkan di atasnya, jangan mulai ulang.

## Aturan
1. Pertahankan struktur: `models/`, `logic/`, `state/`, `widgets/`, `screens/`, `router.dart`.
2. Jangan ubah rumus di `logic/pricing.dart` kecuali ada bug. Rumusnya port dari `calc()` dan `checkPromo()` di HTML.
3. Responsif: HP < 700px (menu bawah, modal dari bawah), desktop >= 700px (menu di header, modal di tengah, konten maks 1160px).
4. Semua teks UI bahasa Indonesia. Format uang `Rp 20.000`.
5. Hanya wilayah Indonesia untuk ongkir. Jangan tambahkan luar negeri.
6. Teks "SG" di bar pengumuman berarti Story Instagram, jangan diubah.
7. Setelah tiap tahap, jalankan `flutter analyze` dan `flutter run -d chrome`, lalu perbaiki error.

## Tahap pengerjaan (satu per satu, minta konfirmasi di antara tahap)
1. **Cek kerangka**: jalankan, perbaiki error kompilasi bila ada, samakan tampilan Beranda, Katalog, dan Keranjang dengan HTML.
2. **Lengkapi sisi pelanggan**: detail produk (`vDetail`), kolase foto dan bagian "Cara Pesan Custom" di Beranda, footer lengkap, halaman info (`vInfo`: How to Order, FAQ, Shipping, Return, Terms), teks berjalan di bar pengumuman, lencana promo.
3. **Pesan Custom** (`vCustom`) dan **Lacak Pesanan** (`vTrack`), termasuk halaman sukses dengan nomor pesanan `RS-xxxxx`.
4. **Firebase**: ganti data contoh di `state/providers.dart` dengan Firestore (koleksi `products`, `promos`, `shipping`, `orders`, dokumen `settings/main`). Foto produk ke Firebase Storage, simpan hanya URL-nya. Pesanan disimpan sebelum WhatsApp dibuka.
5. **Admin** di `/admin` dengan login (Firebase Auth): Dashboard, Pesanan, Custom Request, Produk, Kode Promo, Ongkir, Pengaturan (lihat `aShell` dan fungsi `a...` di HTML). Form produk: foto di kiri dengan tombol ikon ganti dan hapus di kanan, notifikasi berhasil atau gagal simpan, nama dan harga wajib diisi.
6. **Aturan keamanan Firestore**: pelanggan hanya boleh membuat pesanan dan membaca produk, promo, dan ongkir; hanya admin yang boleh menulis sisanya.
7. **PWA dan deploy**: isi `web/manifest.json`, ikon, lalu `flutter build web --release` dan deploy ke Firebase Hosting.

## Perilaku penting dari HTML yang harus dipertahankan
- Header beranda: nama usaha "Rupa Saku Clay" besar, slogan "made with love & a lil bit of chaos" tepat di bawahnya.
- Kartu produk: tinggi seragam, tombol Keranjang selalu di dasar kartu.
- Stok produk Ready berkurang saat status pesanan berubah dari Baru ke Dikonfirmasi, dan kembali bila dibatalkan.
- Gratis ongkir otomatis di atas batas minimal belanja, atau lewat kode promo jenis ongkir.
