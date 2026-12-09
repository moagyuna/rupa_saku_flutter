# Rupa Saku Clay: kerangka Flutter Web

Ini kerangka awal (bukan aplikasi lengkap). Tujuannya memberi Antigravity
gambaran struktur, tema, dan logika inti. Sisanya dikerjakan di sana dengan
mengikuti `html_reference/Rupa_Saku_Clay_Toko.html`.

## Menjalankan
```bash
flutter create . --platforms=web      # membuat folder web/ (sekali saja)
flutter pub get
flutter run -d chrome                 # uji coba
```

## Build dan publish (bisa dibuka di HP tanpa unduh)
```bash
flutter build web --release
firebase init hosting                 # public directory: build/web, single-page app: Yes
firebase deploy
```
Untuk PWA ("Tambahkan ke Layar Utama"), isi `web/manifest.json` dengan
contoh di `web_manifest_example.json` dan taruh ikon 192 dan 512 di `web/icons/`.

## Yang sudah ada
- `lib/theme.dart`: warna, font, dan bentuk tombol/kartu (dari variabel CSS di HTML), mode terang dan gelap.
- `lib/models/models.dart`: Product, Promo, ShippingZone, StoreSettings, CartItem.
- `lib/logic/pricing.dart`: format rupiah, cek kode promo, hitung total keranjang (ongkir per kota, gratis ongkir, diskon).
- `lib/state/providers.dart`: Riverpod untuk data toko (data contoh), keranjang, tema.
- `lib/router.dart`: rute go_router, URL tanpa tanda `#`.
- `lib/widgets/`: kerangka halaman (menu bawah di HP, menu atas di desktop), kartu produk dengan tinggi seragam.
- `lib/screens/`: Beranda, Katalog, Keranjang (jalan); halaman lain masih placeholder.

## Yang belum
Lihat `ANTIGRAVITY_PROMPT.md`.
