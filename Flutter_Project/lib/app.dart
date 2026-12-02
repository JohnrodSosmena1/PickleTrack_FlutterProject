import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'services/auth_service.dart';
import 'services/storage_service.dart';
import 'services/supabase_service.dart';
import 'providers/auth_provider.dart';
import 'providers/coaching_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/main_navigation_screen.dart';

class PickleTrackApp extends StatelessWidget {
  final AuthService authService;
  final SupabaseService supabaseService;
  final StorageService? storageService;

  const PickleTrackApp({
    super.key,
    required this.authService,
    required this.supabaseService,
    this.storageService,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedStorage =
        storageService ?? StorageService(supabaseClient: supabaseService.client);

    return MultiProvider(
      providers: [
        Provider<AuthService>.value(value: authService),
        Provider<SupabaseService>.value(value: supabaseService),
        Provider<StorageService>.value(value: resolvedStorage),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(authService),
        ),
        ChangeNotifierProvider<CoachingProvider>(
          create: (_) => CoachingProvider(supabaseService, authService),
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isAuthenticated) {
      return const LoginScreen();
    }

    return const MainNavigationScreen();
  }
}
