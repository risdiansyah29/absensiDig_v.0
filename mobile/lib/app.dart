import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'state/auth_provider.dart';
import 'state/school_provider.dart';
import 'state/theme_provider.dart';

class BinekasMobileApp extends StatefulWidget {
  const BinekasMobileApp({super.key});

  @override
  State<BinekasMobileApp> createState() => _BinekasMobileAppState();
}

class _BinekasMobileAppState extends State<BinekasMobileApp> {
  late final AuthProvider _authProvider;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authProvider = AuthProvider();
    _router = createAppRouter(_authProvider);
  }

  @override
  void dispose() {
    _router.dispose();
    _authProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
        ChangeNotifierProvider<AuthProvider>.value(value: _authProvider),
        ChangeNotifierProxyProvider<AuthProvider, SchoolProvider>(
          create: (_) => SchoolProvider(),
          update: (_, auth, school) {
            final target = school ?? SchoolProvider();
            target.syncWithAuth(auth.profile);
            return target;
          },
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp.router(
            title: 'Absensi Digital Sekolah Binekas',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeProvider.mode,
            themeAnimationDuration: Duration.zero,
            routerConfig: _router,
          );
        },
      ),
    );
  }
}
