import 'package:go_router/go_router.dart';
import 'screens/cart_screen.dart';
import 'screens/catalog_screen.dart';
import 'screens/home_screen.dart';
import 'screens/info_screen.dart';
import 'screens/placeholder_screen.dart';
import 'screens/product_detail_screen.dart';
import 'widgets/app_shell.dart';

final router = GoRouter(
  routes: [
    // Halaman pelanggan, dibungkus kerangka (header, menu bawah, footer).
    ShellRoute(
      builder: (context, state, child) => AppShell(child: child),
      routes: [
        GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
        GoRoute(
          path: '/katalog',
          builder: (_, s) => CatalogScreen(category: s.uri.queryParameters['cat']),
        ),
        GoRoute(
          path: '/produk/:id',
          builder: (_, s) => ProductDetailScreen(
              productId: s.pathParameters['id'] ?? ''),
        ),
        GoRoute(path: '/keranjang', builder: (_, __) => const CartScreen()),
        GoRoute(
            path: '/custom',
            builder: (_, __) => const PlaceholderScreen('Pesan Custom', 'vCustom()')),
        GoRoute(
            path: '/lacak',
            builder: (_, __) => const PlaceholderScreen('Lacak Pesanan', 'vTrack()')),
        GoRoute(
            path: '/info/:page',
            builder: (_, s) => InfoScreen(
                page: s.pathParameters['page'] ?? 'policy')),
      ],
    ),
    // Admin: di luar kerangka pelanggan, punya sidebar sendiri.
    GoRoute(
      path: '/admin',
      builder: (_, __) => const PlaceholderScreen(
          'Admin', 'aShell(), aDash(), aProd(), aOrders(), aPromo(), aShip(), aSet()'),
    ),
  ],
);
