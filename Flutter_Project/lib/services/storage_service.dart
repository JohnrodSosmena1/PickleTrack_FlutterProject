import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/supabase_config.dart';

/// Handles media uploads to Supabase Storage (`avatars` bucket),
/// falling back cleanly to the local picked path in offline/demo environments.
class StorageService {
  SupabaseClient? supabaseClient;

  StorageService({this.supabaseClient});

  void setSupabaseClient(SupabaseClient client) {
    supabaseClient = client;
  }

  /// Uploads a profile image for [userId] and returns its public URL,
  /// or [file.path] locally if storage is unavailable or offline.
  Future<String?> uploadProfilePicture(String userId, XFile file) async {
    if (supabaseClient != null && SupabaseConfig.isConfigured) {
      try {
        final bytes = await file.readAsBytes();
        final ext = file.name.contains('.')
            ? file.name.split('.').last.toLowerCase()
            : 'jpg';
        final mimeType = ext == 'png' ? 'image/png' : 'image/jpeg';
        final path =
            'avatars/$userId/profile_${DateTime.now().millisecondsSinceEpoch}.$ext';

        await supabaseClient!.storage.from('avatars').uploadBinary(
              path,
              bytes,
              fileOptions: FileOptions(contentType: mimeType, upsert: true),
            );

        return supabaseClient!.storage.from('avatars').getPublicUrl(path);
      } catch (e) {
        debugPrint('Supabase Storage error: $e. Using local image path.');
      }
    }

    return file.path;
  }
}
