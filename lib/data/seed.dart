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
  ShippingZone(id: 'kalimantan-selatan', name: 'Kalimantan Selatan', cost: 10000, eta: '1-2 hari', cities: ['Banjarmasin', 'Banjarbaru', 'Martapura'], cityRates: {'Banjarmasin': 8000, 'Banjarbaru': 8000, 'Martapura': 9000}),
  ShippingZone(id: 'kalimantan-tengah', name: 'Kalimantan Tengah', cost: 18000, eta: '2-3 hari', cities: ['Palangka Raya', 'Sampit'], cityRates: {'Palangka Raya': 16000, 'Sampit': 17000}),
  ShippingZone(id: 'kalimantan-timur', name: 'Kalimantan Timur', cost: 20000, eta: '2-4 hari', cities: ['Balikpapan', 'Samarinda'], cityRates: {'Balikpapan': 18000, 'Samarinda': 19000}),
  ShippingZone(id: 'kalimantan-barat', name: 'Kalimantan Barat', cost: 22000, eta: '3-4 hari', cities: ['Pontianak', 'Singkawang'], cityRates: {'Pontianak': 20000, 'Singkawang': 21000}),
  ShippingZone(id: 'kalimantan-utara', name: 'Kalimantan Utara', cost: 25000, eta: '3-5 hari', cities: ['Tarakan', 'Tanjung Selor'], cityRates: {'Tarakan': 23000, 'Tanjung Selor': 24000}),
  ShippingZone(id: 'jawa-timur', name: 'Jawa Timur', cost: 22000, eta: '2-4 hari', cities: ['Surabaya', 'Malang'], cityRates: {'Surabaya': 20000, 'Malang': 21000}),
  ShippingZone(id: 'jawa-tengah', name: 'Jawa Tengah', cost: 24000, eta: '3-4 hari', cities: ['Semarang', 'Surakarta'], cityRates: {'Semarang': 22000, 'Surakarta': 23000}),
  ShippingZone(id: 'di-yogyakarta', name: 'DI Yogyakarta', cost: 25000, eta: '3-5 hari', cities: ['Yogyakarta', 'Sleman'], cityRates: {'Yogyakarta': 23000, 'Sleman': 24000}),
  ShippingZone(id: 'dki-jakarta', name: 'DKI Jakarta', cost: 25000, eta: '3-5 hari', cities: ['Jakarta Pusat', 'Jakarta Selatan'], cityRates: {'Jakarta Pusat': 23000, 'Jakarta Selatan': 24000}),
  ShippingZone(id: 'jawa-barat', name: 'Jawa Barat', cost: 25000, eta: '3-5 hari', cities: ['Bandung', 'Bekasi'], cityRates: {'Bandung': 23000, 'Bekasi': 24000}),
  ShippingZone(id: 'banten', name: 'Banten', cost: 25000, eta: '3-5 hari', cities: ['Tangerang', 'Serang'], cityRates: {'Tangerang': 23000, 'Serang': 24000}),
  ShippingZone(id: 'bali', name: 'Bali', cost: 25000, eta: '3-5 hari', cities: ['Denpasar', 'Badung'], cityRates: {'Denpasar': 23000, 'Badung': 24000}),
  ShippingZone(id: 'sulawesi-selatan', name: 'Sulawesi Selatan', cost: 24000, eta: '3-5 hari', cities: ['Makassar', 'Gowa'], cityRates: {'Makassar': 22000, 'Gowa': 23000}),
  ShippingZone(id: 'sulawesi-barat', name: 'Sulawesi Barat', cost: 25000, eta: '3-5 hari', cities: ['Mamuju'], cityRates: {'Mamuju': 23000}),
  ShippingZone(id: 'sulawesi-tengah', name: 'Sulawesi Tengah', cost: 25000, eta: '3-5 hari', cities: ['Palu'], cityRates: {'Palu': 23000}),
  ShippingZone(id: 'gorontalo', name: 'Gorontalo', cost: 25000, eta: '3-5 hari', cities: ['Gorontalo'], cityRates: {'Gorontalo': 23000}),
  ShippingZone(id: 'sulawesi-utara', name: 'Sulawesi Utara', cost: 28000, eta: '4-6 hari', cities: ['Manado'], cityRates: {'Manado': 26000}),
  ShippingZone(id: 'sulawesi-tenggara', name: 'Sulawesi Tenggara', cost: 28000, eta: '4-6 hari', cities: ['Kendari'], cityRates: {'Kendari': 26000}),
  ShippingZone(id: 'lampung', name: 'Lampung', cost: 30000, eta: '4-6 hari', cities: ['Bandar Lampung'], cityRates: {'Bandar Lampung': 28000}),
  ShippingZone(id: 'sumatera-selatan', name: 'Sumatera Selatan', cost: 32000, eta: '4-6 hari', cities: ['Palembang'], cityRates: {'Palembang': 30000}),
  ShippingZone(id: 'jambi', name: 'Jambi', cost: 35000, eta: '4-7 hari', cities: ['Jambi'], cityRates: {'Jambi': 33000}),
  ShippingZone(id: 'bengkulu', name: 'Bengkulu', cost: 35000, eta: '4-7 hari', cities: ['Bengkulu'], cityRates: {'Bengkulu': 33000}),
  ShippingZone(id: 'bangka-belitung', name: 'Bangka Belitung', cost: 35000, eta: '4-7 hari', cities: ['Pangkal Pinang'], cityRates: {'Pangkal Pinang': 33000}),
  ShippingZone(id: 'riau', name: 'Riau', cost: 35000, eta: '4-7 hari', cities: ['Pekanbaru'], cityRates: {'Pekanbaru': 33000}),
  ShippingZone(id: 'kepulauan-riau', name: 'Kepulauan Riau', cost: 36000, eta: '4-7 hari', cities: ['Batam'], cityRates: {'Batam': 34000}),
  ShippingZone(id: 'sumatera-barat', name: 'Sumatera Barat', cost: 36000, eta: '4-7 hari', cities: ['Padang'], cityRates: {'Padang': 34000}),
  ShippingZone(id: 'sumatera-utara', name: 'Sumatera Utara', cost: 38000, eta: '5-7 hari', cities: ['Medan'], cityRates: {'Medan': 36000}),
  ShippingZone(id: 'aceh', name: 'Aceh', cost: 40000, eta: '5-8 hari', cities: ['Banda Aceh'], cityRates: {'Banda Aceh': 38000}),
  ShippingZone(id: 'nusa-tenggara-barat', name: 'Nusa Tenggara Barat', cost: 30000, eta: '4-6 hari', cities: ['Mataram'], cityRates: {'Mataram': 28000}),
  ShippingZone(id: 'nusa-tenggara-timur', name: 'Nusa Tenggara Timur', cost: 38000, eta: '5-7 hari', cities: ['Kupang'], cityRates: {'Kupang': 36000}),
  ShippingZone(id: 'maluku', name: 'Maluku', cost: 45000, eta: '6-9 hari', cities: ['Ambon'], cityRates: {'Ambon': 43000}),
  ShippingZone(id: 'maluku-utara', name: 'Maluku Utara', cost: 45000, eta: '6-9 hari', cities: ['Ternate'], cityRates: {'Ternate': 43000}),
  ShippingZone(id: 'papua-barat', name: 'Papua Barat', cost: 55000, eta: '7-10 hari', cities: ['Manokwari'], cityRates: {'Manokwari': 53000}),
  ShippingZone(id: 'papua-barat-daya', name: 'Papua Barat Daya', cost: 55000, eta: '7-10 hari', cities: ['Sorong'], cityRates: {'Sorong': 53000}),
  ShippingZone(id: 'papua', name: 'Papua', cost: 58000, eta: '7-12 hari', cities: ['Jayapura'], cityRates: {'Jayapura': 56000}),
  ShippingZone(id: 'papua-tengah', name: 'Papua Tengah', cost: 60000, eta: '8-12 hari', cities: ['Nabire'], cityRates: {'Nabire': 58000}),
  ShippingZone(id: 'papua-selatan', name: 'Papua Selatan', cost: 62000, eta: '8-12 hari', cities: ['Merauke'], cityRates: {'Merauke': 60000}),
  ShippingZone(id: 'papua-pegunungan', name: 'Papua Pegunungan', cost: 65000, eta: '8-14 hari', cities: ['Wamena'], cityRates: {'Wamena': 63000}),
];

const categories = ['Phone Strap', 'Ganci', 'Hippers', 'Bag Charm'];
