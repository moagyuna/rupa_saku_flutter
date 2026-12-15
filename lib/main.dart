import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'router.dart';
import 'state/providers.dart';
import 'theme.dart';
import 'widgets/cat_paw_loader.dart';

void main() {
  usePathUrlStrategy(); // URL bersih: /katalog, bukan /#/katalog
  // TODO (tahap Firebase): WidgetsFlutterBinding.ensureInitialized();
  // await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const ProviderScope(child: RupaSakuApp()));
}

class RupaSakuApp extends ConsumerStatefulWidget {
  const RupaSakuApp({super.key});

  @override
  ConsumerState<RupaSakuApp> createState() => _RupaSakuAppState();
}

class _RupaSakuAppState extends ConsumerState<RupaSakuApp> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Rupa Saku Clay',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: router,
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: _ready
              ? (child ?? const SizedBox.shrink())
              : Scaffold(
                  key: const ValueKey('startup-loader'),
                  backgroundColor: isDark
                      ? const Color(0xFF15122A)
                      : const Color(0xFFFBFAF6),
                  body: const Center(child: CatPawLoader(size: 110)),
                ),
        );
      },
    );
  }
}
