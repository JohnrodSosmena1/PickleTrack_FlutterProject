import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supa;
import '../core/config/supabase_config.dart';
import '../core/constants/app_constants.dart';
import '../models/app_user.dart';
import '../models/coach_profile.dart';
import 'demo_data_seeder.dart';

/// Authentication and user profile service backed by Supabase Auth & `public.users`,
/// with an isolated offline demo store for preview accounts and widget tests.
class AuthService {
  supa.SupabaseClient? _supabase;
  final Map<String, AppUser> _mockUsers = {};
  final ValueNotifier<AppUser?> currentUserNotifier = ValueNotifier<AppUser?>(
    null,
  );

  static const Set<String> demoUserIds = {
    'user_juan',
    'coach_mark',
    'coach_sarah',
    'coach_rico',
    'coach_alex_smith',
    'player_john',
    'player_alex',
    'player_james',
  };

  static bool isDemoUserId(String? uid) {
    if (uid == null || uid.isEmpty) return false;
    return demoUserIds.contains(uid);
  }

  AuthService({supa.SupabaseClient? supabaseClient})
      : _supabase = supabaseClient {
    for (final user in DemoDataSeeder.getSeedUsers()) {
      _mockUsers[user.email.toLowerCase()] = user;
    }
  }

  void setSupabaseClient(supa.SupabaseClient client) {
    _supabase = client;
  }

  supa.SupabaseClient? get supabaseClient => _supabase;

  bool get isSupabaseAvailable =>
      _supabase != null && SupabaseConfig.isConfigured;

  AppUser? get currentUser => currentUserNotifier.value;

  bool get isUsingDemoUser => isDemoUserId(currentUser?.uid);

  void _setCurrentUser(AppUser? user) {
    currentUserNotifier.value = user;
  }

  Future<AppUser?> _loadOrProvisionSupabaseUser(supa.User user) async {
    if (_supabase == null) return null;
    try {
      final row = await _supabase!
          .from(AppConstants.tableUsers)
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (row != null) {
        final appUser = AppUser.fromMap(row, user.id);
        _mockUsers[appUser.email.toLowerCase()] = appUser;
        return appUser;
      }

      final meta = user.userMetadata ?? const <String, dynamic>{};
      final role = UserRole.fromString(meta['role']?.toString());
      final fullName = (meta['full_name'] ??
              meta['fullName'] ??
              user.email?.split('@').first ??
              'Player')
          .toString();

      final newUser = AppUser(
        uid: user.id,
        fullName: fullName,
        email: user.email ?? '',
        role: role,
        profilePictureUrl: meta['profile_picture_url']?.toString(),
        specialization: meta['specialization']?.toString(),
        bio: meta['bio']?.toString(),
      );

      await _supabase!.from(AppConstants.tableUsers).upsert(newUser.toMap());
      if (role == UserRole.coach) {
        await _ensureCoachProfile(newUser);
      }
      _mockUsers[newUser.email.toLowerCase()] = newUser;
      return newUser;
    } catch (e) {
      debugPrint('Failed to load/provision Supabase user profile: $e');
      final meta = user.userMetadata ?? const <String, dynamic>{};
      return AppUser(
        uid: user.id,
        fullName: (meta['full_name'] ??
                meta['fullName'] ??
                user.email?.split('@').first ??
                'Player')
            .toString(),
        email: user.email ?? '',
        role: UserRole.fromString(meta['role']?.toString()),
        profilePictureUrl: meta['profile_picture_url']?.toString(),
      );
    }
  }

  Future<void> _ensureCoachProfile(AppUser coachUser) async {
    if (_supabase == null) return;
    try {
      final existing = await _supabase!
          .from(AppConstants.tableCoachProfiles)
          .select('user_id')
          .eq('user_id', coachUser.uid)
          .maybeSingle();
      if (existing != null) return;

      final starter = CoachProfile(
        userId: coachUser.uid,
        displayName: coachUser.fullName,
        photoUrl: coachUser.profilePictureUrl,
        city: 'Manila',
        yearsExperience: 1,
        specialties: [
          if (coachUser.specialization != null &&
              coachUser.specialization!.trim().isNotEmpty)
            coachUser.specialization!.trim()
          else
            'Fundamentals & Strategy',
        ],
        skillLevels: const ['Beginner', 'Intermediate'],
        hourlyRate: 600,
        bio: coachUser.bio?.trim().isNotEmpty == true
            ? coachUser.bio!.trim()
            : 'Pickleball coach helping players build confident technique and match IQ.',
        availableSchedule: 'By appointment',
      );
      await _supabase!
          .from(AppConstants.tableCoachProfiles)
          .upsert(starter.toMap());
    } catch (e) {
      debugPrint('Failed to auto-provision coach profile: $e');
    }
  }

  Stream<AppUser?> authStateChanges() async* {
    if (isSupabaseAvailable) {
      await for (final state in _supabase!.auth.onAuthStateChange) {
        final user = state.session?.user;
        if (user == null) {
          // Do not clear a manually signed-in quick demo preview session unless signed out.
          if (!isUsingDemoUser) {
            _setCurrentUser(null);
            yield null;
          }
        } else {
          final appUser = await _loadOrProvisionSupabaseUser(user);
          _setCurrentUser(appUser);
          yield appUser;
        }
      }
    } else {
      yield currentUser;
    }
  }

  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    // 1. Try live Supabase Auth when available
    if (isSupabaseAvailable) {
      try {
        final response = await _supabase!.auth.signInWithPassword(
          email: cleanEmail,
          password: password,
        );
        if (response.user != null) {
          final appUser = await _loadOrProvisionSupabaseUser(response.user!);
          if (appUser != null) {
            _setCurrentUser(appUser);
            return appUser;
          }
        }
      } on supa.AuthException catch (e) {
        // Allow Quick Demo preview emails to enter local demo mode seamlessly.
        if (_mockUsers.containsKey(cleanEmail)) {
          final demoUser = _mockUsers[cleanEmail]!;
          _setCurrentUser(demoUser);
          return demoUser;
        }
        throw Exception(e.message);
      } catch (e) {
        if (_mockUsers.containsKey(cleanEmail)) {
          final demoUser = _mockUsers[cleanEmail]!;
          _setCurrentUser(demoUser);
          return demoUser;
        }
        rethrow;
      }
    }

    // 2. Offline demo / widget-test store
    await Future.delayed(const Duration(milliseconds: 120));
    if (_mockUsers.containsKey(cleanEmail)) {
      final demoUser = _mockUsers[cleanEmail]!;
      _setCurrentUser(demoUser);
      return demoUser;
    }

    final newUser = AppUser(
      uid: 'user_${DateTime.now().millisecondsSinceEpoch}',
      fullName: cleanEmail.split('@').first,
      email: cleanEmail,
      role: cleanEmail.contains('coach') ? UserRole.coach : UserRole.player,
    );
    _mockUsers[cleanEmail] = newUser;
    _setCurrentUser(newUser);
    return newUser;
  }

  Future<AppUser> registerWithEmailAndPassword({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
    String? profilePictureUrl,
    String? specialization,
    String? bio,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final trimmedName = fullName.trim();

    if (isSupabaseAvailable) {
      final metadata = <String, dynamic>{
        'full_name': trimmedName,
        'role': role.name,
      };
      if (profilePictureUrl != null) {
        metadata['profile_picture_url'] = profilePictureUrl;
      }
      if (specialization != null) {
        metadata['specialization'] = specialization;
      }
      if (bio != null) {
        metadata['bio'] = bio;
      }

      final response = await _supabase!.auth.signUp(
        email: cleanEmail,
        password: password,
        data: metadata,
      );

      final supaUser = response.user;
      if (supaUser == null) {
        throw Exception(
          'Registration did not return a user. Please verify your email settings.',
        );
      }

      final newUser = AppUser(
        uid: supaUser.id,
        fullName: trimmedName,
        email: cleanEmail,
        role: role,
        profilePictureUrl: profilePictureUrl,
        specialization: specialization,
        bio: bio,
      );

      // Write profile immediately when an active session is issued.
      if (response.session != null) {
        try {
          await _supabase!.from(AppConstants.tableUsers).upsert(newUser.toMap());
          if (role == UserRole.coach) {
            await _ensureCoachProfile(newUser);
          }
        } catch (e) {
          debugPrint('Error writing Supabase user row on signup: $e');
        }
      }

      _mockUsers[cleanEmail] = newUser;
      _setCurrentUser(newUser);
      return newUser;
    }

    // Offline demo / widget test path
    await Future.delayed(const Duration(milliseconds: 120));
    final newUser = AppUser(
      uid: 'user_${DateTime.now().millisecondsSinceEpoch}',
      fullName: trimmedName,
      email: cleanEmail,
      role: role,
      profilePictureUrl: profilePictureUrl,
      specialization: specialization,
      bio: bio,
    );
    _mockUsers[cleanEmail] = newUser;
    _setCurrentUser(newUser);
    return newUser;
  }

  Future<void> sendPasswordResetEmail(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (isSupabaseAvailable) {
      await _supabase!.auth.resetPasswordForEmail(cleanEmail);
      return;
    }
    await Future.delayed(const Duration(milliseconds: 120));
  }

  Future<AppUser> updateProfile({
    String? fullName,
    String? profilePictureUrl,
    String? specialization,
    String? bio,
    PlayerLevel? playerLevel,
  }) async {
    final active = currentUser;
    if (active == null) {
      throw Exception('No user logged in');
    }

    final updated = active.copyWith(
      fullName: fullName,
      profilePictureUrl: profilePictureUrl,
      specialization: specialization,
      bio: bio,
      playerLevel: playerLevel,
      updatedAt: DateTime.now(),
    );

    _mockUsers[updated.email.toLowerCase()] = updated;
    _setCurrentUser(updated);

    if (isSupabaseAvailable && !isDemoUserId(updated.uid)) {
      try {
        await _supabase!.from(AppConstants.tableUsers).upsert(updated.toMap());
      } catch (e) {
        debugPrint('Error updating user profile in Supabase: $e');
      }
    }

    return updated;
  }

  Future<void> signOut() async {
    if (isSupabaseAvailable) {
      try {
        await _supabase!.auth.signOut();
      } catch (e) {
        debugPrint('Supabase sign out error: $e');
      }
    }
    _setCurrentUser(null);
  }

  /// Synchronous lookup against loaded local/demo users.
  AppUser? getUserByEmail(String email) {
    return _mockUsers[email.trim().toLowerCase()];
  }

  /// Resolves an existing user by email from Supabase `public.users` (if connected)
  /// or falls back to local/demo users.
  Future<AppUser?> findUserByEmail(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty) return null;

    if (isSupabaseAvailable) {
      try {
        final row = await _supabase!
            .from(AppConstants.tableUsers)
            .select()
            .ilike('email', cleanEmail)
            .maybeSingle();
        if (row != null) {
          final user = AppUser.fromMap(row, row['id']?.toString() ?? '');
          _mockUsers[cleanEmail] = user;
          return user;
        }
      } catch (e) {
        debugPrint('Error querying user by email in Supabase: $e');
      }
    }

    return _mockUsers[cleanEmail];
  }

  void dispose() {
    currentUserNotifier.dispose();
  }
}
