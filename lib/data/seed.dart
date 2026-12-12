import '../models/models.dart';

/// Data contoh (sama dengan SEED di HTML). Nanti diganti Firestore.
const seedProducts = <Product>[
  Product(id: 'p1', name: 'Strap HP Anabul', cat: 'Phone Strap', type: ProductType.ready, price: 15000, stock: 24, imageUrl: 'assets/images/strap_anabul.jpg', desc: 'Phone strap clay bentuk anabul lucu. 100% homemade from scratch, ringan dan kuat.', sold: 2),
  Product(id: 'p2', name: 'Little Fishies Strapphone', cat: 'Phone Strap', type: ProductType.ready, price: 18000, stock: 12, imageUrl: 'assets/images/fishies.jpg', desc: 'Strap HP ikan-ikan kecil warna ceria, dibuat satu per satu.', sold: 1),
  Product(id: 'p3', name: 'Cute Cat Phonestrap', cat: 'Phone Strap', type: ProductType.ready, price: 17000, stock: 9, imageUrl: 'assets/images/phonestrap.jpg', desc: 'Kucing mungil untuk menemani HP kamu.'),
  Product(id: 'p4', name: 'Ghibli Edition Strap', cat: 'Phone Strap', type: ProductType.ready, price: 20000, stock: 6, imageUrl: 'assets/images/ghibli.jpg', desc: 'Koleksi baru edisi Ghibli: karakter kecil yang hangat.', sold: 2),
  Product(id: 'p5', name: 'Anabul Bag Charm', cat: 'Bag Charm', type: ProductType.ready, price: 25000, stock: 10, imageUrl: 'assets/images/bagcharm.jpg', desc: 'Rangkaian anabul dan manik untuk gantungan tas.', sold: 1),
  Product(id: 'p6', name: 'Hipper Kucing Merah', cat: 'Hippers', type: ProductType.custom, price: 30000, imageUrl: 'assets/images/kucing_merah.jpg', desc: 'Hipper kucing dengan detail merah. Dibuat sesuai pesanan.'),
  Product(id: 'p7', name: 'Balon Anabul Charm', cat: 'Ganci', type: ProductType.custom, price: 22000, imageUrl: 'assets/images/anabul_balon.jpg', desc: 'Anabul putih membawa balon biru. Dibuat sesuai pesanan.'),
  Product(id: 'p8', name: 'Chibi Hero Charm', cat: 'Ganci', type: ProductType.custom, price: 35000, imageUrl: 'assets/images/himmel_hero.jpg', desc: 'Karakter chibi favoritmu jadi ganci. Kirim referensi lewat WhatsApp.'),
];

const seedPromos = <Promo>[
  Promo(code: 'PAWSOME10', type: PromoType.percent, value: 10, minSpend: 30000, badgeProductIds: ['p1', 'p2']),
  Promo(code: 'HEMAT5K', type: PromoType.nominal, value: 5000, minSpend: 40000, badgeProductIds: ['p3', 'p5']),
  Promo(code: 'GRATISONGKIR', type: PromoType.ongkir, value: 0, minSpend: 60000, badgeProductIds: ['p4']),
];

// Hanya wilayah Indonesia. Tambahkan provinsi lain sesuai tarifmu
// (lihat REGIONS dan TIER di file HTML).
const seedZones = <ShippingZone>[
  ShippingZone(id: 'kalimantan-selatan', name: 'Kalimantan Selatan', cost: 10000, eta: '1-2 hari',
      cities: ['Banjarmasin', 'Banjarbaru', 'Martapura', 'Kota lain (tulis di alamat)'],
      cityRates: {'Banjarmasin': 8000, 'Banjarbaru': 8000, 'Martapura': 9000}),
  ShippingZone(id: 'kalimantan-tengah', name: 'Kalimantan Tengah', cost: 15000, eta: '2-3 hari',
      cities: ['Palangka Raya', 'Sampit', 'Kota lain (tulis di alamat)']),
  ShippingZone(id: 'dki-jakarta', name: 'DKI Jakarta', cost: 25000, eta: '3-5 hari',
      cities: ['Jakarta Pusat', 'Jakarta Utara', 'Jakarta Barat', 'Jakarta Selatan', 'Jakarta Timur']),
  ShippingZone(id: 'jawa-timur', name: 'Jawa Timur', cost: 20000, eta: '2-4 hari',
      cities: ['Surabaya', 'Malang', 'Sidoarjo', 'Kota lain (tulis di alamat)']),
];

const categories = ['Phone Strap', 'Ganci', 'Hippers', 'Bag Charm'];
