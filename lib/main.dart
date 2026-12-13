import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:opfan/features/one_piece/bloc/search_cubit.dart';
import 'package:opfan/core/services/index.dart';
import 'package:opfan/app/di/injection.dart';
import 'package:opfan/core/theme/bloc/theme_cubit.dart';
import 'package:opfan/core/theme/bloc/theme_state.dart';
import 'package:opfan/core/locale/bloc/locale_cubit.dart';
import 'package:opfan/core/locale/bloc/locale_state.dart';
import 'l10n/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'firebase_options.dart';

import 'package:opfan/features/one_piece/bloc/characters_cubit.dart';
import 'package:opfan/core/auth/app_wrapper.dart';
import 'package:opfan/core/auth/signed_out_redirect.dart';
import 'package:opfan/core/auth/blocs/index.dart';
import 'package:opfan/shared/widgets/organisms/offline_banner.dart';

import 'package:opfan/shared/utils/app_routes.dart';

import 'package:opfan/shared/utils/theme.dart';

import 'package:opfan/app/app_bloc_observer.dart';
import 'package:opfan/shared/widgets/global_error_boundary.dart';
import 'package:flutter_gemma/flutter_gemma.dart';
import 'package:flutter_gemma_litertlm/flutter_gemma_litertlm.dart';
import 'package:flutter_gemma_embeddings/flutter_gemma_embeddings.dart';
import 'package:flutter_gemma_rag_sqlite/flutter_gemma_rag_sqlite.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Bloc.observer = AppBlocObserver();

  await setupDependencies();
  await getIt<IStorageService>().initialize();

  await getIt<ILocaleService>().loadLocale();

  try {
    debugPrint('MAIN: Starting Firebase and Theme initialize...');
    await Future.wait([
      Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform),
      getIt<IThemeService>().initialize(),
    ]);
    debugPrint('MAIN: Firebase and Theme initialized.');

    // Attaches App Check tokens to Cloud Functions calls. Debug builds use the
    // debug provider (register the printed token in the console); the
    // functions only reject calls without a token once REQUIRE_APP_CHECK is on.
    await FirebaseAppCheck.instance
        .activate(
          androidProvider: kDebugMode
              ? AndroidProvider.debug
              : AndroidProvider.playIntegrity,
          appleProvider: kDebugMode
              ? AppleProvider.debug
              : AppleProvider.deviceCheck,
        )
        .catchError((Object e) {
          debugPrint('MAIN: App Check activation failed: $e');
        });

    // Needs Firebase (current user) and must run before any feature opens
    // its local data. A failure here is retried on the first box opened.
    await getIt<IUserStorageService>().initialize().catchError((Object e) {
      debugPrint('MAIN: user storage initialization failed: $e');
    });

    // Permissions and the FCM token can take seconds; the app does not wait.
    unawaited(
      getIt<INotificationService>().initialize().catchError((Object e) {
        debugPrint('MAIN: Erro ao inicializar NotificationService: $e');
      }),
    );
  } catch (e, stackTrace) {
    debugPrint('MAIN: Initialization error: $e');
    debugPrint('MAIN: Stack trace: $stackTrace');
    rethrow;
  }

  await _initializeOnDeviceAi();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );

  runApp(
    GlobalErrorBoundary(
      onGoHome: () => getIt<INavigationService>().popToFirst(),
      child: const MyApp(),
    ),
  );
}

/// On-device AI is optional: when the plugin fails to start, the app still
/// runs and the AI screens report the failure through `GemmaServiceStatus`
/// (`GemmaService.initialize` turns the plugin's "not initialized" error into
/// a `GemmaError`; `RagService` and `NamiRagService` swallow it and stay
/// uninitialized) instead of the whole app never reaching `runApp`.
Future<void> _initializeOnDeviceAi() async {
  try {
    debugPrint('MAIN: Initializing FlutterGemma...');
    await FlutterGemma.initialize(
      huggingFaceToken: getIt<IEnvironmentService>().huggingFaceApiKey,
      inferenceEngines: [LiteRtLmEngine()],
      embeddingBackends: [LiteRtEmbeddingBackend()],
      vectorStore: SqliteVectorStore(),
    );
    debugPrint('MAIN: FlutterGemma initialized.');
  } catch (e, stackTrace) {
    debugPrint('MAIN: FlutterGemma initialization failed, AI unavailable: $e');
    debugPrint('MAIN: Stack trace: $stackTrace');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider<ThemeCubit>(create: (_) => getIt<ThemeCubit>()),
      BlocProvider<LocaleCubit>(create: (_) => getIt<LocaleCubit>()),
      BlocProvider<AuthBloc>(create: (_) => getIt<AuthBloc>(), lazy: false),
      BlocProvider<CharactersCubit>(
        create: (_) => getIt<CharactersCubit>(),
        lazy: false,
      ),
      BlocProvider<SearchCubit>(
        create: (_) => getIt<SearchCubit>(),
        lazy: true,
      ),
    ],
    child: BlocBuilder<ThemeCubit, ThemeState>(
      builder: (context, themeState) => BlocBuilder<LocaleCubit, LocaleState>(
        builder: (context, localeState) => MaterialApp(
          title: getIt<IEnvironmentService>().appName,
          locale: localeState.locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: const <Locale>[Locale('en', ''), Locale('pt', '')],
          theme: getLightTheme(),
          darkTheme: getDarkTheme(),
          themeMode: themeState.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          navigatorKey: getIt<INavigationService>().navigatorKey,
          home: const OfflineBannerWrapper(child: AppWrapper()),
          builder: (context, child) => SignedOutRedirect(
            navigationService: getIt<INavigationService>(),
            child: child!,
          ),
          // Read at navigation time: login resumes `returnRoute` from a
          // listener that runs before a rebuild could hand over the new state.
          onGenerateRoute: (settings) => AuthRouteMiddleware.onGenerateRoute(
            settings,
            context.read<AuthBloc>().state,
          ),
        ),
      ),
    ),
  );
}
