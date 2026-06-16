import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'core/theme/app_theme.dart';
import 'core/localization/app_localizations.dart';
import 'data/models/audit_models.dart';
import 'presentation/screens/splash/splash_screen.dart';
import 'presentation/screens/auth/login_screen.dart';
import 'presentation/screens/auth/email_profile_setup_screen.dart';
import 'presentation/screens/home/home_screen.dart';
import 'presentation/screens/audit/audit_form_screen.dart';
import 'presentation/screens/settings/settings_screen.dart';
import 'presentation/screens/camera/camera_screen.dart';
import 'presentation/screens/profile/edit_profile_screen.dart';
import 'presentation/screens/profile/setup_profile_screen.dart';
import 'presentation/screens/admin/admin_panel_screen.dart';

import 'presentation/screens/auth/change_password_screen.dart';
import 'presentation/screens/settings/notifications_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:workmanager/workmanager.dart';
import 'data/local/database_helper.dart';
import 'data/local/local_data_source.dart';
import 'data/remote/api_service.dart';
import 'core/services/sync_service.dart';
import 'presentation/pages/offline_form_page.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      final dbHelper = DatabaseHelper();
      final localDataSource = LocalDataSource(dbHelper);
      final apiService = ApiService();
      final syncService = SyncService(localDataSource, apiService);

      await syncService.syncUnsyncedForms();
      await syncService.syncUnsyncedAuditSubmissions();
      return Future.value(true);
    } catch (err) {
      return Future.value(false);
    }
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://mhmrheklmxpflhffhttu.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im1obXJoZWtsbXhwZmxoZmZodHR1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3Njg4ODI1MTIsImV4cCI6MjA4NDQ1ODUxMn0.Mmt7kXxJsUC5QR4bvbI-OSfeAUm_MkNtL68MOwv9zNk',
  );

  if (!kIsWeb) {
    Workmanager().initialize(callbackDispatcher);

    Workmanager().registerPeriodicTask(
      "1",
      "syncOfflineForms",
      frequency: const Duration(minutes: 15),
    );
  }
  // Set preferred orientations
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const SciInsitesApp());
}

class SciInsitesApp extends StatelessWidget {
  const SciInsitesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SCI In-Sites',
      debugShowCheckedModeBanner: false,

      // Theme configuration
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,

      // Localization configuration
      localizationsDelegates: const [AppLocalizations.delegate],
      supportedLocales: const [
        Locale('en'), // English
        Locale('es'), // Spanish
        Locale('fr'), // French
        Locale('de'), // German
        Locale('it'), // Italian
        Locale('pt'), // Portuguese
        Locale('ar'), // Arabic
        Locale('zh'), // Chinese
        Locale('ja'), // Japanese
        Locale('hi'), // Hindi
      ],
      locale: const Locale('en'),

      // Routes
      initialRoute: '/',
      onGenerateRoute: _onGenerateRoute,
    );
  }

  Route<dynamic>? _onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case '/':
        return MaterialPageRoute(builder: (_) => const SplashScreen());

      case '/offline-form':
        return MaterialPageRoute(builder: (_) => const OfflineFormPage());

      case '/login':
        return MaterialPageRoute(
          builder: (_) => const LoginScreen(),
          settings: settings,
        );

      case '/email-profile-setup':
        return MaterialPageRoute(
          builder: (_) => const EmailProfileSetupScreen(),
          settings: settings,
        );

      case '/home':
        return MaterialPageRoute(
          builder: (_) => const HomeScreen(),
          settings: settings,
        );

      case '/new-audit':
        final scheme = settings.arguments as AuditScheme?;
        return MaterialPageRoute(
          builder: (_) => AuditFormScreen(scheme: scheme),
          settings: settings,
        );

      case '/settings':
        return MaterialPageRoute(
          builder: (_) => const SettingsScreen(),
          settings: settings,
        );

      case '/edit-profile':
        return MaterialPageRoute(
          builder: (_) => const EditProfileScreen(),
          settings: settings,
        );

      case '/setup-profile':
        return MaterialPageRoute(
          builder: (_) => const SetupProfileScreen(),
          settings: settings,
        );

      case '/admin-panel':
        return MaterialPageRoute(
          builder: (_) => const AdminPanelScreen(),
          settings: settings,
        );

      case '/notifications':
        return MaterialPageRoute(
          builder: (_) => const NotificationsScreen(),
          settings: settings,
        );

      default:
        return MaterialPageRoute(
          builder: (_) =>
              const Scaffold(body: Center(child: Text('Route not found'))),
        );
    }
  }
}
