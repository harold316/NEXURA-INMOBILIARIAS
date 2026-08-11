import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/constants/app_constants.dart';
import 'core/firebase/firebase_bootstrap.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'providers/providers.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final options = DefaultFirebaseOptions.currentPlatform;
    final isPlaceholder =
        options.apiKey.startsWith('REPLACE_') ||
        options.appId.contains('000000000000');

    if (isPlaceholder) {
      debugPrint(
        'NEXURA: Firebase no configurado aún. '
        'Ejecuta `flutterfire configure` para habilitar Auth/Firestore. '
        'Arrancando en modo UI.',
      );
      firebaseReady = false;
    } else {
      await Firebase.initializeApp(options: options);
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      firebaseReady = true;
    }
  } catch (e, st) {
    debugPrint('NEXURA: Firebase init falló ($e). Continuando sin Firebase.');
    debugPrint('$st');
    firebaseReady = false;
  }

  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const NexuraApp(),
    ),
  );
}

class NexuraApp extends ConsumerStatefulWidget {
  const NexuraApp({super.key});

  @override
  ConsumerState<NexuraApp> createState() => _NexuraAppState();
}

class _NexuraAppState extends ConsumerState<NexuraApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!firebaseReady) return;
      final user = ref.read(currentUserProvider);
      await ref.read(notificationServiceProvider).initialize(userId: user?.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(goRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    if (firebaseReady) {
      ref.listen(currentUserProvider, (prev, next) {
        if (next != null) {
          ref.read(notificationServiceProvider).initialize(userId: next.id);
        }
      });
    }

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
      locale: const Locale('es'),
      supportedLocales: const [Locale('es'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
