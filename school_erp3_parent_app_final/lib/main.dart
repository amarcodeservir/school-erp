import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/api/api_client.dart';
import 'core/branding/branding_providers.dart';
import 'core/branding/branding_repository.dart';
import 'core/config/app_theme.dart';
import 'core/error/error_handler.dart';
import 'core/routing/app_router.dart';
import 'core/storage/secure_storage_service.dart';
import 'shared/widgets/app_error_fallback.dart';

void main() {
  // Route framework build/layout errors through our handler, and show a
  // friendly fallback (instead of the grey screen) in release builds.
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    ErrorHandler.handle(details.exception, details.stack);
  };
  ErrorWidget.builder = (FlutterErrorDetails details) {
    if (kReleaseMode) return const AppErrorFallback();
    return ErrorWidget(details.exception);
  };

  // runZonedGuarded catches errors that escape the Flutter framework
  // (e.g. async errors with no listener) so the app never dies silently.
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    ApiClient.initialize(AppRouter.router);

    // Load the cached (or compile-time fallback) brand BEFORE the first frame so
    // the app opens instantly and offline, already themed (plan §5.1 N2). This
    // never throws — loadCached() degrades to Branding.fallback().
    BrandingNotifier.seed = (await BrandingRepository().loadCached()).effective;
    AppColors.applyBranding(BrandingNotifier.seed);

    runApp(
      const ProviderScope(
        child: MyApp(),
      ),
    );
  }, (error, stack) {
    ErrorHandler.handle(error, stack);
  });
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  @override
  void initState() {
    super.initState();
    // After the first frame, refresh ONLY the platform brand and ONLY when not
    // logged in (splash/login screens). A logged-in user keeps the per-school
    // brand that was cached at login and seeded at bootstrap — we must not
    // clobber it with the platform brand. A failure here is silently ignored
    // (plan E7); branding is cosmetic.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final token = await SecureStorageService().readToken();
      if (token == null) {
        ref.read(brandingProvider.notifier).refresh();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final branding = ref.watch(brandingProvider);
    return MaterialApp.router(
      title: branding.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(branding),
      routerConfig: AppRouter.router,
    );
  }
}
