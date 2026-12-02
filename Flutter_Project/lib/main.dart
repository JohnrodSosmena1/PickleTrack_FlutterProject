import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config/supabase_config.dart';
import 'app.dart';
import 'services/auth_service.dart';
import 'services/storage_service.dart';
import 'services/supabase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final authService = AuthService();
  final supabaseService = SupabaseService();
  await supabaseService.restoreLocalState();
  final storageService = StorageService();

  if (SupabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.supabaseUrl,
        // ignore: deprecated_member_use
        anonKey: SupabaseConfig.supabaseAnonKey,
      );
      final client = Supabase.instance.client;
      authService.setSupabaseClient(client);
      supabaseService.setClient(client);
      storageService.setSupabaseClient(client);
      debugPrint(
        'PickleTrack: Supabase initialized successfully and connected to ${SupabaseConfig.supabaseUrl}',
      );
    } catch (e) {
      debugPrint(
        'PickleTrack: Error initializing Supabase ($e). Running in Local Demo Mode.',
      );
    }
  } else {
    debugPrint(
      'PickleTrack Notice: Running in local demo mode because SupabaseConfig is empty.',
    );
  }

  runApp(
    PickleTrackApp(
      authService: authService,
      supabaseService: supabaseService,
      storageService: storageService,
    ),
  );
}
