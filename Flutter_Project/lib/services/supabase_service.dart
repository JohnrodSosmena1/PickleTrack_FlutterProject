import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/supabase_config.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/time_utils.dart';
import '../models/activity_item.dart';
import '../models/coach_feedback.dart';
import '../models/coach_profile.dart';
import '../models/coaching_request.dart';
import '../models/coaching_room.dart';
import '../models/coaching_session_listing.dart';
import '../models/court.dart';
import '../models/court_application.dart';
import '../models/court_booking.dart';
import '../models/drill.dart';
import '../models/drill_assignment.dart';
import '../models/drill_result.dart';
import '../models/evaluation.dart';
import '../models/invitation.dart';
import '../models/match_record.dart';
import '../models/open_play_session.dart';
import '../models/room_message.dart';
import '../models/training_program.dart';
import '../models/training_session.dart';
import 'auth_service.dart';
import 'demo_data_seeder.dart';

/// Backend data service powered by Supabase PostgreSQL + Realtime,
/// with clean offline/demo isolation when unconfigured or previewing demo accounts.
class SupabaseService {
  static const String _localStateKey = 'pickletrack_local_state_v1';

  SupabaseClient? _client;
  bool _isDemoSession = true;
  bool _hasLocalSnapshotLoaded = false;
  bool _hasLoadedDemoState = false;
  bool _realtimeAttached = false;
  RealtimeChannel? _realtimeChannel;
  String? _lastSyncError;

  final List<CoachingRoom> _rooms = [];
  final List<Invitation> _invitations = [];
  final List<Evaluation> _evaluations = [];
  final List<Drill> _drills = [];
  final List<TrainingProgram> _programs = [];
  final List<DrillAssignment> _assignments = [];
  final List<TrainingSession> _sessions = [];
  final List<DrillResult> _drillResults = [];
  final List<CoachFeedback> _feedback = [];
  final List<ActivityItem> _activities = [];
  final List<CoachProfile> _coaches = [];
  final List<Court> _courts = [];
  final List<CoachingSessionListing> _sessionListings = [];
  final List<CoachingRequest> _requests = [];
  final List<MatchRecord> _matches = [];
  final List<OpenPlaySession> _openPlaySessions = [];
  final List<CourtBooking> _courtBookings = [];
  final List<CourtApplication> _courtApplications = [];
  final List<RoomMessage> _roomMessages = [];

  final _roomsStream = StreamController<List<CoachingRoom>>.broadcast();
  final _invitationsStream = StreamController<List<Invitation>>.broadcast();
  final _evaluationsStream = StreamController<List<Evaluation>>.broadcast();
  final _sessionsStream = StreamController<List<TrainingSession>>.broadcast();
  final _activitiesStream = StreamController<List<ActivityItem>>.broadcast();
  final _requestsStream = StreamController<List<CoachingRequest>>.broadcast();
  final _syncTickStream = StreamController<void>.broadcast();

  Stream<void> get onSyncUpdated => _syncTickStream.stream;

  SupabaseService({SupabaseClient? client}) {
    _client = client;
    _loadDemoState();
    if (_client != null && SupabaseConfig.isConfigured) {
      unawaited(syncPublicCatalogs(mergeOnly: _isDemoSession));
    }
  }

  void setClient(SupabaseClient client) {
    _client = client;
    if (SupabaseConfig.isConfigured) {
      unawaited(syncPublicCatalogs(mergeOnly: _isDemoSession));
    }
  }

  SupabaseClient? get client => _client;

  bool get isConnected => _client != null && SupabaseConfig.isConfigured;

  bool get _canWriteToRemote => isConnected && !_isDemoSession;

  String? get lastSyncError => _lastSyncError;

  bool get hasSavedLocalState => _hasLocalSnapshotLoaded;

  void clearSyncError() {
    _lastSyncError = null;
    _emitSyncTick();
  }

  void _emitSyncTick() {
    if (!_syncTickStream.isClosed) {
      _syncTickStream.add(null);
    }
  }

  void _notifyStateChanged() {
    _emitSyncTick();
    if (!isConnected || _isDemoSession) {
      unawaited(_persistLocalState());
    }
  }

  Future<void> _runRemoteWrite(
    String actionLabel,
    Future<void> Function() action,
  ) async {
    if (!_canWriteToRemote) return;
    try {
      await action();
      if (_lastSyncError != null) {
        _lastSyncError = null;
        _emitSyncTick();
      }
    } catch (e) {
      debugPrint('Error $actionLabel in Supabase: $e');
      _lastSyncError = 'Could not sync $actionLabel with server: $e';
      _emitSyncTick();
    }
  }

  void _clearPrivateLists() {
    _rooms.clear();
    _invitations.clear();
    _evaluations.clear();
    _programs.clear();
    _assignments.clear();
    _sessions.clear();
    _drillResults.clear();
    _feedback.clear();
    _activities.clear();
    _requests.clear();
    _matches.clear();
    _courtBookings.clear();
    _courtApplications.clear();
    _roomMessages.clear();
  }

  void _clearAllLists() {
    _clearPrivateLists();
    _drills.clear();
    _coaches.clear();
    _courts.clear();
    _sessionListings.clear();
    _openPlaySessions.clear();
  }

  void _loadDemoState() {
    _isDemoSession = true;
    _clearAllLists();
    _drills.addAll(DemoDataSeeder.getSeedDrills());
    _rooms.add(DemoDataSeeder.getSeedRoom());
    _rooms.add(DemoDataSeeder.getPastSeedRoom());
    _invitations.addAll(DemoDataSeeder.getSeedInvitations());
    _evaluations.addAll(DemoDataSeeder.getSeedEvaluations());
    _programs.add(DemoDataSeeder.getSeedProgram());
    _assignments.addAll(DemoDataSeeder.getSeedAssignments());
    _sessions.addAll(DemoDataSeeder.getSeedSessions());
    _drillResults.addAll(DemoDataSeeder.getSeedDrillResults());
    _feedback.addAll(DemoDataSeeder.getSeedFeedback());
    _activities.addAll(DemoDataSeeder.getSeedActivities());
    _coaches.addAll(DemoDataSeeder.getSeedCoaches());
    _courts.addAll(DemoDataSeeder.getSeedCourts());
    _sessionListings.addAll(DemoDataSeeder.getSeedSessionListings());
    _requests.addAll(DemoDataSeeder.getSeedCoachingRequests());
    _matches.addAll(DemoDataSeeder.getSeedMatches());
    _openPlaySessions.addAll(DemoDataSeeder.getSeedOpenPlaySessions());
    _courtBookings.addAll(DemoDataSeeder.getSeedCourtBookings());
    _roomMessages.addAll(DemoDataSeeder.getSeedRoomMessages());
    _hasLoadedDemoState = true;
    _emitStreams();
  }

  Map<String, dynamic> _encodeLocalState() {
    return {
      'rooms': _rooms.map((e) => e.toMap()).toList(),
      'invitations': _invitations.map((e) => e.toMap()).toList(),
      'evaluations': _evaluations.map((e) => e.toMap()).toList(),
      'drills': _drills.map((e) => e.toMap()).toList(),
      'programs': _programs.map((e) => e.toMap()).toList(),
      'assignments': _assignments.map((e) => e.toMap()).toList(),
      'sessions': _sessions.map((e) => e.toMap()).toList(),
      'drillResults': _drillResults.map((e) => e.toMap()).toList(),
      'feedback': _feedback.map((e) => e.toMap()).toList(),
      'activities': _activities.map((e) => e.toMap()).toList(),
      'coaches': _coaches.map((e) => e.toMap()).toList(),
      'courts': _courts.map((e) => e.toMap()).toList(),
      'sessionListings': _sessionListings.map((e) => e.toMap()).toList(),
      'requests': _requests.map((e) => e.toMap()).toList(),
      'matches': _matches.map((e) => e.toMap()).toList(),
      'openPlaySessions': _openPlaySessions.map((e) => e.toMap()).toList(),
      'courtBookings': _courtBookings.map((e) => e.toMap()).toList(),
      'courtApplications': _courtApplications.map((e) => e.toMap()).toList(),
      'roomMessages': _roomMessages.map((e) => e.toMap()).toList(),
    };
  }

  List<T> _decodeList<T>(
    Map<String, dynamic> rawMap,
    String key,
    T Function(Map<String, dynamic> item) fromMap,
    List<T> fallback,
  ) {
    if (!rawMap.containsKey(key) || rawMap[key] is! List) {
      return List<T>.from(fallback);
    }
    final items = rawMap[key] as List;
    return items
        .whereType<Map>()
        .map((e) => fromMap(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> _persistLocalState() async {
    if (isConnected && !_isDemoSession) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_localStateKey, jsonEncode(_encodeLocalState()));
      _hasLocalSnapshotLoaded = true;
    } catch (e) {
      debugPrint('Local persistence skipped: $e');
    }
  }

  /// Restores persisted demo/offline state from SharedPreferences, if present.
  Future<void> restoreLocalState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_localStateKey);
      if (raw == null || raw.isEmpty) {
        if (!_hasLoadedDemoState) {
          _loadDemoState();
        }
        return;
      }

      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        if (!_hasLoadedDemoState) _loadDemoState();
        return;
      }

      final map = Map<String, dynamic>.from(decoded);
      _isDemoSession = true;
      _clearAllLists();
      _drills.addAll(
        _decodeList(
          map,
          'drills',
          (m) => Drill.fromMap(m, m['id']?.toString() ?? ''),
          DemoDataSeeder.getSeedDrills(),
        ),
      );
      _rooms.addAll(
        _decodeList(
          map,
          'rooms',
          (m) => CoachingRoom.fromMap(m, m['id']?.toString() ?? ''),
          [DemoDataSeeder.getSeedRoom(), DemoDataSeeder.getPastSeedRoom()],
        ),
      );
      _invitations.addAll(
        _decodeList(
          map,
          'invitations',
          (m) => Invitation.fromMap(m, m['id']?.toString() ?? ''),
          DemoDataSeeder.getSeedInvitations(),
        ),
      );
      _evaluations.addAll(
        _decodeList(
          map,
          'evaluations',
          (m) => Evaluation.fromMap(m, m['id']?.toString() ?? ''),
          DemoDataSeeder.getSeedEvaluations(),
        ),
      );
      _programs.addAll(
        _decodeList(
          map,
          'programs',
          (m) => TrainingProgram.fromMap(m, m['id']?.toString() ?? ''),
          [DemoDataSeeder.getSeedProgram()],
        ),
      );
      _assignments.addAll(
        _decodeList(
          map,
          'assignments',
          (m) => DrillAssignment.fromMap(m, m['id']?.toString() ?? ''),
          DemoDataSeeder.getSeedAssignments(),
        ),
      );
      _sessions.addAll(
        _decodeList(
          map,
          'sessions',
          (m) => TrainingSession.fromMap(m, m['id']?.toString() ?? ''),
          DemoDataSeeder.getSeedSessions(),
        ),
      );
      _drillResults.addAll(
        _decodeList(
          map,
          'drillResults',
          (m) => DrillResult.fromMap(m, m['id']?.toString() ?? ''),
          DemoDataSeeder.getSeedDrillResults(),
        ),
      );
      _feedback.addAll(
        _decodeList(
          map,
          'feedback',
          (m) => CoachFeedback.fromMap(m, m['id']?.toString() ?? ''),
          DemoDataSeeder.getSeedFeedback(),
        ),
      );
      _activities.addAll(
        _decodeList(
          map,
          'activities',
          (m) => ActivityItem.fromMap(m, m['id']?.toString() ?? ''),
          DemoDataSeeder.getSeedActivities(),
        ),
      );
      _coaches.addAll(
        _decodeList(
          map,
          'coaches',
          (m) => CoachProfile.fromMap(m),
          DemoDataSeeder.getSeedCoaches(),
        ),
      );
      _courts.addAll(
        _decodeList(
          map,
          'courts',
          (m) => Court.fromMap(m),
          DemoDataSeeder.getSeedCourts(),
        ),
      );
      _sessionListings.addAll(
        _decodeList(
          map,
          'sessionListings',
          (m) => CoachingSessionListing.fromMap(m),
          DemoDataSeeder.getSeedSessionListings(),
        ),
      );
      _requests.addAll(
        _decodeList(
          map,
          'requests',
          (m) => CoachingRequest.fromMap(m),
          DemoDataSeeder.getSeedCoachingRequests(),
        ),
      );
      _matches.addAll(
        _decodeList(
          map,
          'matches',
          (m) => MatchRecord.fromMap(m),
          DemoDataSeeder.getSeedMatches(),
        ),
      );
      _openPlaySessions.addAll(
        _decodeList(
          map,
          'openPlaySessions',
          (m) => OpenPlaySession.fromMap(m),
          DemoDataSeeder.getSeedOpenPlaySessions(),
        ),
      );
      _courtBookings.addAll(
        _decodeList(
          map,
          'courtBookings',
          (m) => CourtBooking.fromMap(m),
          DemoDataSeeder.getSeedCourtBookings(),
        ),
      );
      _courtApplications.addAll(
        _decodeList(
          map,
          'courtApplications',
          (m) => CourtApplication.fromMap(m),
          const [],
        ),
      );
      _roomMessages.addAll(
        _decodeList(
          map,
          'roomMessages',
          (m) => RoomMessage.fromMap(m),
          DemoDataSeeder.getSeedRoomMessages(),
        ),
      );

      _hasLocalSnapshotLoaded = true;
      _hasLoadedDemoState = true;
      _emitStreams();
    } catch (e) {
      debugPrint('Error restoring local state: $e');
      if (!_hasLoadedDemoState) {
        _loadDemoState();
      }
    }
  }

  /// Clears saved demo/offline transactions and restores factory seed defaults.
  Future<void> resetDemoData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_localStateKey);
    } catch (e) {
      debugPrint('Error resetting demo data in SharedPreferences: $e');
    }
    _hasLocalSnapshotLoaded = false;
    _loadDemoState();
  }

  void _emitStreams() {
    if (!_roomsStream.isClosed) _roomsStream.add(List.unmodifiable(_rooms));
    if (!_invitationsStream.isClosed) {
      _invitationsStream.add(List.unmodifiable(_invitations));
    }
    if (!_evaluationsStream.isClosed) {
      _evaluationsStream.add(List.unmodifiable(_evaluations));
    }
    if (!_sessionsStream.isClosed) {
      _sessionsStream.add(List.unmodifiable(_sessions));
    }
    if (!_activitiesStream.isClosed) {
      _activitiesStream.add(List.unmodifiable(_activities));
    }
    if (!_requestsStream.isClosed) {
      _requestsStream.add(List.unmodifiable(_requests));
    }
    _emitSyncTick();
  }

  /// Clears session-specific state on logout without wiping persisted demo edits.
  void resetForSignOut() {
    if (!isConnected || _isDemoSession) {
      // Preserve demo/offline edits across sign-out and role switches.
      _isDemoSession = true;
      unawaited(_persistLocalState());
      return;
    }
    _isDemoSession = true;
    _hasLoadedDemoState = false;
    _clearPrivateLists();
    _emitStreams();
    unawaited(restoreLocalState());
  }

  void _mergeMissing<T>(
    List<T> target,
    Iterable<T> incoming,
    String Function(T item) idOf,
  ) {
    final existing = target.map(idOf).toSet();
    for (final item in incoming) {
      if (!existing.contains(idOf(item))) {
        target.add(item);
      }
    }
  }

  /// Syncs public Explore catalogs & drills library from Supabase when available.
  Future<void> syncPublicCatalogs({bool mergeOnly = false}) async {
    if (!isConnected) return;
    try {
      final coachesData =
          await _client!.from(AppConstants.tableCoachProfiles).select();
      if (coachesData.isNotEmpty) {
        final parsed = coachesData.map((r) => CoachProfile.fromMap(r)).toList();
        if (mergeOnly) {
          _mergeMissing(_coaches, parsed, (c) => c.userId);
        } else {
          _coaches
            ..clear()
            ..addAll(parsed);
        }
      }

      final courtsData = await _client!.from(AppConstants.tableCourts).select();
      if (courtsData.isNotEmpty) {
        final parsed = courtsData.map((r) => Court.fromMap(r)).toList();
        if (mergeOnly) {
          _mergeMissing(_courts, parsed, (c) => c.id);
        } else {
          _courts
            ..clear()
            ..addAll(parsed);
        }
      }

      final drillsData = await _client!.from(AppConstants.tableDrills).select();
      if (drillsData.isNotEmpty) {
        final parsed = drillsData
            .map((r) => Drill.fromMap(r, r['id']?.toString() ?? ''))
            .toList();
        if (mergeOnly) {
          _mergeMissing(_drills, parsed, (d) => d.id);
        } else {
          _drills
            ..clear()
            ..addAll(parsed);
        }
      } else if (_drills.isEmpty) {
        _drills.addAll(DemoDataSeeder.getSeedDrills());
      }

      final listingsData = await _client!
          .from(AppConstants.tableCoachingSessionListings)
          .select();
      if (listingsData.isNotEmpty) {
        final parsed = listingsData
            .map((r) => CoachingSessionListing.fromMap(r))
            .toList();
        if (mergeOnly) {
          _mergeMissing(_sessionListings, parsed, (s) => s.id);
        } else {
          _sessionListings
            ..clear()
            ..addAll(parsed);
        }
      }

      try {
        final openPlayData = await _client!
            .from(AppConstants.tableOpenPlaySessions)
            .select()
            .order('date_time');
        if (openPlayData.isNotEmpty) {
          final parsed =
              openPlayData.map((r) => OpenPlaySession.fromMap(r)).toList();
          if (mergeOnly) {
            _mergeMissing(_openPlaySessions, parsed, (s) => s.id);
          } else {
            _openPlaySessions
              ..clear()
              ..addAll(parsed);
          }
        }
      } catch (e) {
        debugPrint('Open play table sync skipped (may not exist yet): $e');
      }

      _emitStreams();
    } catch (e) {
      debugPrint('Supabase public catalog sync warning: $e');
    }
  }

  /// Syncs all user-specific & public data when logging in as a real user or demo user.
  Future<void> syncForUser(String userId, {String? email}) async {
    if (userId.isEmpty) return;

    final isDemo = AuthService.isDemoUserId(userId);
    if (!isConnected || isDemo) {
      _isDemoSession = true;
      if (!_hasLoadedDemoState) {
        await restoreLocalState();
      }
      if (isConnected) {
        await syncPublicCatalogs(mergeOnly: true);
      }
      return;
    }

    _isDemoSession = false;
    _hasLoadedDemoState = false;
    _lastSyncError = null;
    _clearPrivateLists();

    await syncPublicCatalogs();

    try {
      final roomsData = await _client!
          .from(AppConstants.tableCoachingRooms)
          .select()
          .or('coach_id.eq.$userId,player_id.eq.$userId')
          .order('updated_at', ascending: false);
      _rooms.addAll(
        roomsData.map((r) => CoachingRoom.fromMap(r, r['id']?.toString() ?? '')),
      );

      final roomIds = _rooms.map((r) => r.id).toList();

      final emailFilter = (email != null && email.isNotEmpty)
          ? ',player_email.eq.${email.toLowerCase()}'
          : '';
      final invData = await _client!
          .from(AppConstants.tableInvitations)
          .select()
          .or('coach_id.eq.$userId,player_id.eq.$userId$emailFilter')
          .order('created_at', ascending: false);
      _invitations.addAll(
        invData.map((r) => Invitation.fromMap(r, r['id']?.toString() ?? '')),
      );

      final evalData = await _client!
          .from(AppConstants.tableEvaluations)
          .select()
          .or('coach_id.eq.$userId,player_id.eq.$userId')
          .order('evaluation_date', ascending: false);
      _evaluations.addAll(
        evalData.map((r) => Evaluation.fromMap(r, r['id']?.toString() ?? '')),
      );

      if (roomIds.isNotEmpty) {
        final progData = await _client!
            .from(AppConstants.tableTrainingPrograms)
            .select()
            .inFilter('room_id', roomIds);
        _programs.addAll(
          progData.map(
            (r) => TrainingProgram.fromMap(r, r['id']?.toString() ?? ''),
          ),
        );

        final assignData = await _client!
            .from(AppConstants.tableDrillAssignments)
            .select()
            .inFilter('room_id', roomIds);
        _assignments.addAll(
          assignData.map(
            (r) => DrillAssignment.fromMap(r, r['id']?.toString() ?? ''),
          ),
        );
      }

      final sessData = await _client!
          .from(AppConstants.tableTrainingSessions)
          .select()
          .or('coach_id.eq.$userId,player_id.eq.$userId')
          .order('session_date', ascending: false);
      _sessions.addAll(
        sessData.map(
          (r) => TrainingSession.fromMap(r, r['id']?.toString() ?? ''),
        ),
      );

      try {
        final resData = await _client!
            .from(AppConstants.tableDrillResults)
            .select()
            .order('created_at', ascending: false);
        for (final r in resData) {
          final parsed = DrillResult.fromMap(r, r['id']?.toString() ?? '');
          if (parsed.playerId == userId ||
              parsed.recordedBy == userId ||
              roomIds.contains(parsed.roomId)) {
            _drillResults.add(parsed);
          }
        }
      } catch (e) {
        debugPrint('Drill results sync warning: $e');
      }

      final fbData = await _client!
          .from(AppConstants.tableCoachFeedback)
          .select()
          .or('coach_id.eq.$userId,player_id.eq.$userId')
          .order('created_at', ascending: false);
      _feedback.addAll(
        fbData.map((r) => CoachFeedback.fromMap(r, r['id']?.toString() ?? '')),
      );

      final actData = await _client!
          .from(AppConstants.tableActivityItems)
          .select()
          .order('created_at', ascending: false)
          .limit(50);
      _activities.addAll(
        actData.map((r) => ActivityItem.fromMap(r, r['id']?.toString() ?? '')),
      );

      final reqData = await _client!
          .from(AppConstants.tableCoachingRequests)
          .select()
          .or('coach_id.eq.$userId,player_id.eq.$userId')
          .order('created_at', ascending: false);
      _requests.addAll(reqData.map((r) => CoachingRequest.fromMap(r)));

      try {
        final matchData = await _client!
            .from(AppConstants.tableMatches)
            .select()
            .eq('user_id', userId)
            .order('played_at', ascending: false);
        _matches.addAll(matchData.map((r) => MatchRecord.fromMap(r)));
      } catch (e) {
        debugPrint('Matches table sync skipped (may not exist yet): $e');
      }

      try {
        final bookingData = await _client!
            .from(AppConstants.tableCourtBookings)
            .select()
            .eq('user_id', userId)
            .order('start_date_time', ascending: true);
        _courtBookings.addAll(bookingData.map((r) => CourtBooking.fromMap(r)));
      } catch (e) {
        debugPrint('Court bookings sync skipped (may not exist yet): $e');
      }

      try {
        final userRoomIds = _rooms.map((r) => r.id).toList();
        if (userRoomIds.isNotEmpty) {
          final msgData = await _client!
              .from(AppConstants.tableRoomMessages)
              .select()
              .inFilter('room_id', userRoomIds)
              .order('created_at', ascending: true);
          _roomMessages.addAll(
            msgData.map((r) => RoomMessage.fromMap(r, r['id']?.toString())),
          );
        }
      } catch (e) {
        debugPrint('Room messages sync skipped (may not exist yet): $e');
      }

      try {
        final appData = await _client!
            .from(AppConstants.tableCourtApplications)
            .select()
            .eq('coach_id', userId)
            .order('applied_at', ascending: false);
        _courtApplications.addAll(
          appData.map((r) => CourtApplication.fromMap(r)),
        );
      } catch (e) {
        debugPrint('Court applications sync skipped (may not exist yet): $e');
      }

      _setupRealtimeSubscriptions();
      _emitStreams();
    } catch (e) {
      debugPrint('Supabase user data sync warning: $e');
      _lastSyncError = 'Partial sync warning: $e';
      _emitStreams();
    }
  }

  void _setupRealtimeSubscriptions() {
    if (!isConnected || _realtimeAttached) return;
    _realtimeAttached = true;

    _realtimeChannel = _client!
        .channel('public:pickletrack_sync')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: AppConstants.tableCoachingRequests,
          callback: (payload) => _applyRealtimeChange<CoachingRequest>(
            payload,
            list: _requests,
            fromMap: CoachingRequest.fromMap,
            getId: (r) => r.id,
            onChanged: () {
              if (!_requestsStream.isClosed) {
                _requestsStream.add(List.unmodifiable(_requests));
              }
            },
          ),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: AppConstants.tableCoachingRooms,
          callback: (payload) => _applyRealtimeChange<CoachingRoom>(
            payload,
            list: _rooms,
            fromMap: (m) => CoachingRoom.fromMap(m, m['id']?.toString() ?? ''),
            getId: (r) => r.id,
            onChanged: () {
              if (!_roomsStream.isClosed) {
                _roomsStream.add(List.unmodifiable(_rooms));
              }
            },
          ),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: AppConstants.tableOpenPlaySessions,
          callback: (payload) => _applyRealtimeChange<OpenPlaySession>(
            payload,
            list: _openPlaySessions,
            fromMap: OpenPlaySession.fromMap,
            getId: (s) => s.id,
            skipInDemo: false,
          ),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: AppConstants.tableCourtBookings,
          callback: (payload) => _applyRealtimeChange<CourtBooking>(
            payload,
            list: _courtBookings,
            fromMap: CourtBooking.fromMap,
            getId: (b) => b.id,
          ),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: AppConstants.tableCourtApplications,
          callback: (payload) => _applyRealtimeChange<CourtApplication>(
            payload,
            list: _courtApplications,
            fromMap: CourtApplication.fromMap,
            getId: (a) => a.id,
          ),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: AppConstants.tableRoomMessages,
          callback: (payload) => _applyRealtimeChange<RoomMessage>(
            payload,
            list: _roomMessages,
            fromMap: RoomMessage.fromMap,
            getId: (m) => m.id,
            insertAtStart: false,
          ),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: AppConstants.tableEvaluations,
          callback: (payload) => _applyRealtimeChange<Evaluation>(
            payload,
            list: _evaluations,
            fromMap: (m) => Evaluation.fromMap(m, m['id']?.toString() ?? ''),
            getId: (e) => e.id,
            onChanged: () {
              if (!_evaluationsStream.isClosed) {
                _evaluationsStream.add(List.unmodifiable(_evaluations));
              }
            },
          ),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: AppConstants.tableTrainingPrograms,
          callback: (payload) => _applyRealtimeChange<TrainingProgram>(
            payload,
            list: _programs,
            fromMap: (m) =>
                TrainingProgram.fromMap(m, m['id']?.toString() ?? ''),
            getId: (p) => p.id,
            insertAtStart: false,
          ),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: AppConstants.tableDrillAssignments,
          callback: (payload) => _applyRealtimeChange<DrillAssignment>(
            payload,
            list: _assignments,
            fromMap: (m) =>
                DrillAssignment.fromMap(m, m['id']?.toString() ?? ''),
            getId: (a) => a.id,
          ),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: AppConstants.tableTrainingSessions,
          callback: (payload) => _applyRealtimeChange<TrainingSession>(
            payload,
            list: _sessions,
            fromMap: (m) =>
                TrainingSession.fromMap(m, m['id']?.toString() ?? ''),
            getId: (s) => s.id,
            onChanged: () {
              if (!_sessionsStream.isClosed) {
                _sessionsStream.add(List.unmodifiable(_sessions));
              }
            },
          ),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: AppConstants.tableDrillResults,
          callback: (payload) => _applyRealtimeChange<DrillResult>(
            payload,
            list: _drillResults,
            fromMap: (m) => DrillResult.fromMap(m, m['id']?.toString() ?? ''),
            getId: (r) => r.id,
          ),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: AppConstants.tableCoachFeedback,
          callback: (payload) => _applyRealtimeChange<CoachFeedback>(
            payload,
            list: _feedback,
            fromMap: (m) =>
                CoachFeedback.fromMap(m, m['id']?.toString() ?? ''),
            getId: (f) => f.id,
          ),
        )
        .subscribe();
  }

  void _applyRealtimeChange<T>(
    PostgresChangePayload payload, {
    required List<T> list,
    required T Function(Map<String, dynamic> map) fromMap,
    required String Function(T item) getId,
    bool insertAtStart = true,
    bool skipInDemo = true,
    VoidCallback? onChanged,
  }) {
    if (skipInDemo && _isDemoSession) return;
    if (payload.eventType == PostgresChangeEvent.insert ||
        payload.eventType == PostgresChangeEvent.update) {
      final item = fromMap(payload.newRecord);
      final id = getId(item);
      final idx = list.indexWhere((e) => getId(e) == id);
      if (idx != -1) {
        list[idx] = item;
      } else if (insertAtStart) {
        list.insert(0, item);
      } else {
        list.add(item);
      }
      onChanged?.call();
      _emitSyncTick();
    } else if (payload.eventType == PostgresChangeEvent.delete) {
      final oldId = payload.oldRecord['id']?.toString();
      if (oldId != null) {
        list.removeWhere((e) => getId(e) == oldId);
        onChanged?.call();
        _emitSyncTick();
      }
    }
  }

  // ===========================================================================
  // COACHING ROOMS
  // ===========================================================================

  Stream<List<CoachingRoom>> streamRoomsForUser(
    String userId, [
    UserRole? role,
  ]) async* {
    yield getRoomsForUser(userId, role);
    await for (final _ in _roomsStream.stream) {
      yield getRoomsForUser(userId, role);
    }
  }

  List<CoachingRoom> getRoomsForUser(String userId, [UserRole? role]) {
    if (role == UserRole.coach) {
      return _rooms.where((r) => r.coachId == userId).toList();
    }
    if (role == UserRole.player) {
      return _rooms.where((r) => r.playerId == userId).toList();
    }
    return _rooms
        .where((r) => r.coachId == userId || r.playerId == userId)
        .toList();
  }

  CoachingRoom? getActiveRoomForPlayer(String playerId) {
    try {
      return _rooms.firstWhere(
        (r) => r.playerId == playerId && r.isActive,
      );
    } catch (_) {
      return null;
    }
  }

  CoachingRoom? getRoomById(String roomId) {
    try {
      return _rooms.firstWhere((r) => r.id == roomId);
    } catch (_) {
      return null;
    }
  }

  Future<void> createCoachingRoom(CoachingRoom room) async {
    final idx = _rooms.indexWhere((r) => r.id == room.id);
    if (idx != -1) {
      _rooms[idx] = room;
    } else {
      _rooms.insert(0, room);
    }
    _roomsStream.add(List.unmodifiable(_rooms));
    _notifyStateChanged();

    await _runRemoteWrite(
      'coaching room',
      () => _client!.from(AppConstants.tableCoachingRooms).upsert(room.toMap()),
    );
  }

  Future<void> completeCoachingRoom(String roomId, String notes) async {
    final idx = _rooms.indexWhere((r) => r.id == roomId);
    if (idx == -1) return;

    final updated = _rooms[idx].copyWith(
      status: CoachingRoomStatus.completed,
      completedAt: DateTime.now(),
      completionNotes: notes,
    );
    _rooms[idx] = updated;
    _roomsStream.add(List.unmodifiable(_rooms));
    _notifyStateChanged();

    await _runRemoteWrite(
      'room completion',
      () => _client!
          .from(AppConstants.tableCoachingRooms)
          .upsert(updated.toMap()),
    );

    await addActivity(
      ActivityItem(
        id: 'act_${DateTime.now().millisecondsSinceEpoch}',
        actorId: updated.coachId,
        actorName: updated.coachName,
        roomId: roomId,
        recipientId: updated.playerId,
        type: ActivityType.programCompleted,
        description:
            'Marked "${updated.programName}" coaching program as completed',
      ),
    );
  }

  // ===========================================================================
  // INVITATIONS
  // ===========================================================================

  Stream<List<Invitation>> streamInvitationsForUser(
    String userId, [
    UserRole? role,
  ]) async* {
    yield getInvitationsForUser(userId, role);
    await for (final _ in _invitationsStream.stream) {
      yield getInvitationsForUser(userId, role);
    }
  }

  List<Invitation> getInvitationsForUser(
    String userId, [
    UserRole? role,
    String? email,
  ]) {
    final cleanEmail = email?.trim().toLowerCase();
    return _invitations.where((i) {
      final matchesPlayer = i.playerId == userId ||
          (cleanEmail != null &&
              cleanEmail.isNotEmpty &&
              i.playerEmail.trim().toLowerCase() == cleanEmail);
      if (role == UserRole.coach) return i.coachId == userId;
      if (role == UserRole.player) return matchesPlayer;
      return i.coachId == userId || matchesPlayer;
    }).toList();
  }

  Future<void> sendInvitation(Invitation invitation) async {
    _invitations.insert(0, invitation);
    _invitationsStream.add(List.unmodifiable(_invitations));
    _notifyStateChanged();

    await _runRemoteWrite(
      'invitation',
      () => _client!
          .from(AppConstants.tableInvitations)
          .upsert(invitation.toMap()),
    );
  }

  Future<void> respondToInvitation(
    String invitationId,
    InvitationStatus status, {
    String? acceptingPlayerId,
  }) async {
    final idx = _invitations.indexWhere((i) => i.id == invitationId);
    if (idx == -1) return;

    final inv = _invitations[idx];
    final resolvedPlayerId = (inv.playerId.isEmpty && acceptingPlayerId != null)
        ? acceptingPlayerId
        : inv.playerId;

    final updated = inv.copyWith(
      status: status,
      respondedAt: DateTime.now(),
      playerId: resolvedPlayerId,
    );
    _invitations[idx] = updated;
    _invitationsStream.add(List.unmodifiable(_invitations));
    _notifyStateChanged();

    await _runRemoteWrite(
      'invitation response',
      () => _client!.from(AppConstants.tableInvitations).upsert(updated.toMap()),
    );

    if (status == InvitationStatus.accepted) {
      final newRoomId = 'room_${DateTime.now().millisecondsSinceEpoch}';
      final newRoom = CoachingRoom(
        id: newRoomId,
        coachId: inv.coachId,
        coachName: inv.coachName,
        coachAvatarUrl: inv.coachAvatarUrl,
        playerId: resolvedPlayerId,
        playerName: inv.playerName,
        invitationId: inv.id,
        programName: inv.proposedProgramName,
        startDate: inv.proposedStartDate,
        plannedEndDate: inv.proposedStartDate.add(const Duration(days: 90)),
        mainGoal:
            'Master fundamentals and structured ${inv.proposedProgramName} progressions',
        secondaryGoals: const [
          'Build consistent serve & return depth',
          'Reduce unforced kitchen errors',
        ],
      );
      await createCoachingRoom(newRoom);

      final starterProgram = TrainingProgram(
        id: 'prog_${DateTime.now().millisecondsSinceEpoch}',
        roomId: newRoomId,
        name: inv.proposedProgramName,
        description:
            'Custom training roadmap created with ${inv.coachName} (${inv.proposedDuration}).',
        mainGoal: newRoom.mainGoal,
        secondaryGoals: newRoom.secondaryGoals,
        startDate: newRoom.startDate,
        endDate: newRoom.plannedEndDate,
      );
      await saveProgram(starterProgram);

      await addActivity(
        ActivityItem(
          id: 'act_${DateTime.now().millisecondsSinceEpoch}',
          actorId: resolvedPlayerId,
          actorName: inv.playerName,
          roomId: newRoomId,
          recipientId: inv.coachId,
          type: ActivityType.invitationAccepted,
          description:
              'Accepted coaching invitation for ${inv.proposedProgramName}',
        ),
      );
    }
    _notifyStateChanged();
  }

  // ===========================================================================
  // EVALUATIONS
  // ===========================================================================

  List<Evaluation> getEvaluationsForRoom(String roomId) {
    final list = _evaluations.where((e) => e.roomId == roomId).toList();
    list.sort((a, b) => b.evaluationDate.compareTo(a.evaluationDate));
    return list;
  }

  Evaluation? getLatestEvaluationForRoom(String roomId) {
    final list = getEvaluationsForRoom(roomId);
    return list.isEmpty ? null : list.first;
  }

  Evaluation? getInitialEvaluationForRoom(String roomId) {
    final list = getEvaluationsForRoom(roomId);
    return list.isEmpty ? null : list.last;
  }

  Future<void> saveEvaluation(Evaluation eval) async {
    final existingIdx = _evaluations.indexWhere((e) => e.id == eval.id);
    if (existingIdx != -1) {
      _evaluations[existingIdx] = eval;
    } else {
      _evaluations.insert(0, eval);
    }

    final roomIdx = _rooms.indexWhere((r) => r.id == eval.roomId);
    CoachingRoom? updatedRoom;
    if (roomIdx != -1) {
      updatedRoom = _rooms[roomIdx].copyWith(
        latestEvaluationScore: eval.overallScore,
      );
      _rooms[roomIdx] = updatedRoom;
      _roomsStream.add(List.unmodifiable(_rooms));
    }

    _evaluationsStream.add(List.unmodifiable(_evaluations));
    _notifyStateChanged();

    if (updatedRoom != null) {
      await _runRemoteWrite(
        'room score',
        () => _client!
            .from(AppConstants.tableCoachingRooms)
            .upsert(updatedRoom!.toMap()),
      );
    }

    await _runRemoteWrite(
      'evaluation',
      () => _client!.from(AppConstants.tableEvaluations).upsert(eval.toMap()),
    );

    await addActivity(
      ActivityItem(
        id: 'act_${DateTime.now().millisecondsSinceEpoch}',
        actorId: eval.coachId,
        actorName: getRoomById(eval.roomId)?.coachName ?? 'Coach',
        roomId: eval.roomId,
        recipientId: eval.playerId,
        type: ActivityType.evaluationUpdated,
        description:
            'Recorded ${eval.evaluationType} evaluation (${eval.overallScore}/10)',
      ),
    );
  }

  // ===========================================================================
  // DRILLS LIBRARY
  // ===========================================================================

  List<Drill> getDrills({
    String? category,
    DrillDifficulty? difficulty,
    String? query,
  }) {
    return _drills.where((d) {
      if (category != null && category != 'All' && d.category != category) {
        return false;
      }
      if (difficulty != null && d.difficulty != difficulty) return false;
      if (query != null && query.isNotEmpty) {
        final q = query.toLowerCase();
        if (!d.name.toLowerCase().contains(q) &&
            !d.category.toLowerCase().contains(q) &&
            !d.description.toLowerCase().contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  Future<void> saveDrill(Drill drill) async {
    final idx = _drills.indexWhere((d) => d.id == drill.id);
    if (idx != -1) {
      _drills[idx] = drill;
    } else {
      _drills.insert(0, drill);
    }
    _notifyStateChanged();

    await _runRemoteWrite(
      'drill',
      () => _client!.from(AppConstants.tableDrills).upsert(drill.toMap()),
    );
  }

  // ===========================================================================
  // TRAINING PROGRAMS & DRILL ASSIGNMENTS
  // ===========================================================================

  TrainingProgram? getProgramForRoom(String roomId) {
    try {
      return _programs.firstWhere((p) => p.roomId == roomId);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveProgram(TrainingProgram program) async {
    final idx = _programs.indexWhere((p) => p.id == program.id);
    if (idx != -1) {
      _programs[idx] = program;
    } else {
      _programs.add(program);
    }
    _notifyStateChanged();

    await _runRemoteWrite(
      'training program',
      () => _client!
          .from(AppConstants.tableTrainingPrograms)
          .upsert(program.toMap()),
    );
  }

  List<DrillAssignment> getAssignmentsForRoom(String roomId) {
    return _assignments.where((a) => a.roomId == roomId).toList();
  }

  Future<void> saveAssignment(DrillAssignment assignment) async {
    final idx = _assignments.indexWhere((a) => a.id == assignment.id);
    if (idx != -1) {
      _assignments[idx] = assignment;
    } else {
      _assignments.insert(0, assignment);
    }
    _notifyStateChanged();

    await _runRemoteWrite(
      'drill assignment',
      () => _client!
          .from(AppConstants.tableDrillAssignments)
          .upsert(assignment.toMap()),
    );
  }

  // ===========================================================================
  // TRAINING SESSIONS & DRILL RESULTS (COACHING + SOLO DRILLS)
  // ===========================================================================

  List<TrainingSession> getSessionsForRoom(String roomId) {
    final list = _sessions.where((s) => s.roomId == roomId).toList();
    list.sort((a, b) => b.sessionDate.compareTo(a.sessionDate));
    return list;
  }

  List<TrainingSession> getTodaySessionsForCoach(String coachId) {
    final list = _sessions
        .where((s) =>
            s.coachId == coachId && s.sessionStatus == SessionStatus.scheduled)
        .toList();
    list.sort((a, b) => a.sessionDate.compareTo(b.sessionDate));
    return list;
  }

  /// All scheduled coaching sessions for either a coach or player, ordered
  /// chronologically using canonical date + startTime.
  List<TrainingSession> getScheduledSessionsForUser(
    String userId,
    UserRole role,
  ) {
    final list = _sessions.where((s) {
      final matchesUser =
          role == UserRole.coach ? s.coachId == userId : s.playerId == userId;
      return matchesUser && s.sessionStatus == SessionStatus.scheduled;
    }).toList();
    list.sort(
      (a, b) => a.canonicalStartDateTime.compareTo(b.canonicalStartDateTime),
    );
    return list;
  }

  /// Completed and past coaching sessions for either a coach or player.
  List<TrainingSession> getPastSessionsForUser(
    String userId,
    UserRole role,
  ) {
    final list = _sessions.where((s) {
      final matchesUser =
          role == UserRole.coach ? s.coachId == userId : s.playerId == userId;
      return matchesUser &&
          (s.sessionStatus == SessionStatus.completed ||
              s.sessionStatus == SessionStatus.cancelled);
    }).toList();
    list.sort(
      (a, b) => b.canonicalStartDateTime.compareTo(a.canonicalStartDateTime),
    );
    return list;
  }

  /// Next scheduled coaching session for either a coach or player.
  TrainingSession? getNextScheduledSessionForUser(String userId, UserRole role) {
    final cutoff = DateTime.now().subtract(const Duration(hours: 2));
    final list = getScheduledSessionsForUser(userId, role)
        .where((s) => s.canonicalStartDateTime.isAfter(cutoff))
        .toList();
    return list.isEmpty ? null : list.first;
  }

  Future<void> saveSession(
    TrainingSession session,
    List<DrillResult> results,
  ) async {
    final idx = _sessions.indexWhere((s) => s.id == session.id);
    CoachingRoom? updatedRoom;
    if (idx != -1) {
      _sessions[idx] = session;
    } else {
      _sessions.insert(0, session);
      final roomIdx = _rooms.indexWhere((r) => r.id == session.roomId);
      if (roomIdx != -1) {
        updatedRoom = _rooms[roomIdx].copyWith(
          totalSessions: _rooms[roomIdx].totalSessions + 1,
        );
        _rooms[roomIdx] = updatedRoom;
        _roomsStream.add(List.unmodifiable(_rooms));
      }
    }

    _drillResults.insertAll(0, results);
    _sessionsStream.add(List.unmodifiable(_sessions));
    _notifyStateChanged();

    if (updatedRoom != null) {
      await _runRemoteWrite(
        'room session count',
        () => _client!
            .from(AppConstants.tableCoachingRooms)
            .upsert(updatedRoom!.toMap()),
      );
    }

    await _runRemoteWrite('training session', () async {
      await _client!
          .from(AppConstants.tableTrainingSessions)
          .upsert(session.toMap());
      for (final res in results) {
        await _client!.from(AppConstants.tableDrillResults).upsert(res.toMap());
      }
    });
  }

  /// Saves an independent solo drill practice log for any user (even without a coach).
  Future<void> saveSoloDrillResult(DrillResult result) async {
    _drillResults.insert(0, result);
    _notifyStateChanged();

    await _runRemoteWrite(
      'solo drill result',
      () => _client!.from(AppConstants.tableDrillResults).upsert(result.toMap()),
    );

    await addActivity(
      ActivityItem(
        id: 'act_${DateTime.now().millisecondsSinceEpoch}',
        actorId: result.playerId ?? result.recordedBy,
        actorName: 'Solo Practice',
        roomId: 'solo',
        type: ActivityType.soloDrillLogged,
        description:
            'Practiced ${result.drillName}: ${result.successfulAttempts}/${result.attempts} (${result.accuracy.toStringAsFixed(0)}%)',
      ),
    );
  }

  List<DrillResult> getDrillResultsForSession(String sessionId) {
    return _drillResults.where((r) => r.sessionId == sessionId).toList();
  }

  List<DrillResult> getDrillResultsForRoom(String roomId) {
    final list = _drillResults.where((r) => r.roomId == roomId).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<DrillResult> getDrillResultsForUser(String userId) {
    final userRoomIds =
        getRoomsForUser(userId).map((r) => r.id).toSet();
    final list = _drillResults.where((r) {
      return r.playerId == userId ||
          r.recordedBy == userId ||
          userRoomIds.contains(r.roomId);
    }).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  // ===========================================================================
  // COACH FEEDBACK
  // ===========================================================================

  List<CoachFeedback> getFeedbackForRoom(String roomId) {
    final list = _feedback.where((f) => f.roomId == roomId).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> saveFeedback(CoachFeedback feedback) async {
    _feedback.insert(0, feedback);
    _notifyStateChanged();

    await _runRemoteWrite(
      'coaching feedback',
      () => _client!
          .from(AppConstants.tableCoachFeedback)
          .upsert(feedback.toMap()),
    );

    await addActivity(
      ActivityItem(
        id: 'act_${DateTime.now().millisecondsSinceEpoch}',
        actorId: feedback.coachId,
        actorName: feedback.coachName,
        roomId: feedback.roomId,
        recipientId: feedback.playerId,
        type: ActivityType.feedbackAdded,
        description: 'Added coaching feedback: "${feedback.message}"',
      ),
    );
  }

  // ===========================================================================
  // ROOM CHAT MESSAGES (MESSENGER-STYLE 2-WAY INTERACTION)
  // ===========================================================================

  List<RoomMessage> getMessagesForRoom(String roomId) {
    final list = _roomMessages.where((m) => m.roomId == roomId).toList();
    list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  Future<void> sendRoomMessage(RoomMessage message) async {
    _roomMessages.add(message);
    _notifyStateChanged();

    await _runRemoteWrite(
      'room message',
      () => _client!
          .from(AppConstants.tableRoomMessages)
          .upsert(message.toMap()),
    );
  }

  // ===========================================================================
  // ACTIVITY FEED
  // ===========================================================================

  Stream<List<ActivityItem>> streamActivities() => _activitiesStream.stream;

  List<ActivityItem> getRecentActivities({int limit = 5, String? userId}) {
    final filtered = _filterActivitiesForUser(userId);
    return filtered.take(limit).toList();
  }

  List<ActivityItem> getAllActivities({String? userId}) {
    return _filterActivitiesForUser(userId);
  }

  List<ActivityItem> _filterActivitiesForUser(String? userId) {
    if (userId == null || userId.isEmpty) {
      return List.from(_activities);
    }
    final userRoomIds = getRoomsForUser(userId).map((r) => r.id).toSet();
    return _activities.where((a) {
      return a.actorId == userId ||
          a.recipientId == userId ||
          (a.roomId != null && userRoomIds.contains(a.roomId));
    }).toList();
  }

  Future<void> addActivity(ActivityItem activity) async {
    _activities.insert(0, activity);
    _activitiesStream.add(List.unmodifiable(_activities));
    _notifyStateChanged();

    await _runRemoteWrite(
      'activity item',
      () => _client!
          .from(AppConstants.tableActivityItems)
          .upsert(activity.toMap()),
    );
  }

  // ===========================================================================
  // EXPLORE HUB: COACHES, COURTS, SESSIONS, OPEN PLAY, REQUESTS
  // ===========================================================================

  List<CoachProfile> getCoachProfiles({String? city}) {
    return _coaches.where((c) {
      if (!c.isActive) return false;
      if (city != null && city != 'All' && c.city != city) return false;
      return true;
    }).toList();
  }

  CoachProfile? getCoachProfileById(String coachId) {
    try {
      return _coaches.firstWhere((c) => c.userId == coachId);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCoachProfile(CoachProfile profile) async {
    final idx = _coaches.indexWhere((c) => c.userId == profile.userId);
    if (idx != -1) {
      _coaches[idx] = profile;
    } else {
      _coaches.add(profile);
    }
    _notifyStateChanged();

    await _runRemoteWrite(
      'coach profile',
      () => _client!
          .from(AppConstants.tableCoachProfiles)
          .upsert(profile.toMap()),
    );
  }

  List<Court> getCourts({String? city}) {
    return _courts.where((c) {
      if (city != null && city != 'All' && c.city != city) return false;
      return true;
    }).toList();
  }

  Future<void> saveCourt(Court court) async {
    final idx = _courts.indexWhere((c) => c.id == court.id);
    if (idx != -1) {
      _courts[idx] = court;
    } else {
      _courts.add(court);
    }
    _notifyStateChanged();

    await _runRemoteWrite(
      'court',
      () => _client!.from(AppConstants.tableCourts).upsert(court.toMap()),
    );
  }

  List<CoachingSessionListing> getSessionListings({
    String? skillLevel,
    String? city,
  }) {
    return _sessionListings.where((s) {
      if (city != null && city != 'All' && s.city != city) return false;
      if (skillLevel != null &&
          skillLevel != 'All' &&
          s.skillLevel != skillLevel &&
          s.skillLevel != 'All Levels') {
        return false;
      }
      return true;
    }).toList();
  }

  List<CoachingSessionListing> getSessionsForCoach(String coachId) {
    return _sessionListings.where((s) => s.coachId == coachId).toList();
  }

  Future<void> saveSessionListing(CoachingSessionListing listing) async {
    final idx = _sessionListings.indexWhere((s) => s.id == listing.id);
    if (idx != -1) {
      _sessionListings[idx] = listing;
    } else {
      _sessionListings.insert(0, listing);
    }
    _notifyStateChanged();

    await _runRemoteWrite(
      'clinic session listing',
      () => _client!
          .from(AppConstants.tableCoachingSessionListings)
          .upsert(listing.toMap()),
    );
  }

  Future<void> addSessionListing(CoachingSessionListing session) async {
    await saveSessionListing(session);
  }

  // Open Play Pickup Sessions
  List<OpenPlaySession> getOpenPlaySessions({
    String? city,
    String? skillBracket,
  }) {
    final list = _openPlaySessions.where((s) {
      if (city != null && city != 'All' && s.city != city) return false;
      if (skillBracket != null &&
          skillBracket != 'All' &&
          !s.skillBracket.toLowerCase().contains(skillBracket.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();
    list.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    return list;
  }

  Future<void> createOpenPlaySession(OpenPlaySession session) async {
    final idx = _openPlaySessions.indexWhere((s) => s.id == session.id);
    if (idx != -1) {
      _openPlaySessions[idx] = session;
    } else {
      _openPlaySessions.insert(0, session);
    }
    _notifyStateChanged();

    await _runRemoteWrite(
      'open play session',
      () => _client!
          .from(AppConstants.tableOpenPlaySessions)
          .upsert(session.toMap()),
    );
  }

  Future<void> toggleJoinOpenPlay(
    String sessionId,
    String userId,
    String userName,
  ) async {
    final idx = _openPlaySessions.indexWhere((s) => s.id == sessionId);
    if (idx == -1) return;

    final session = _openPlaySessions[idx];
    final updatedIds = List<String>.from(session.participantIds);
    final updatedNames = List<String>.from(session.participantNames);

    final alreadyJoined = updatedIds.contains(userId);
    if (alreadyJoined) {
      final pos = updatedIds.indexOf(userId);
      updatedIds.removeAt(pos);
      if (pos >= 0 && pos < updatedNames.length) {
        updatedNames.removeAt(pos);
      }
    } else {
      if (session.isFull) return;
      updatedIds.add(userId);
      updatedNames.add(userName);
    }

    final updated = session.copyWith(
      participantIds: updatedIds,
      participantNames: updatedNames,
    );
    _openPlaySessions[idx] = updated;
    _notifyStateChanged();

    await _runRemoteWrite(
      'open play RSVP',
      () => _client!
          .from(AppConstants.tableOpenPlaySessions)
          .upsert(updated.toMap()),
    );

    if (!alreadyJoined) {
      await addActivity(
        ActivityItem(
          id: 'act_${DateTime.now().millisecondsSinceEpoch}',
          actorId: userId,
          actorName: userName,
          roomId: 'open_play',
          recipientId: session.hostId,
          type: ActivityType.openPlayJoined,
          description: 'Joined Open Play "${session.title}" at ${session.courtName}',
        ),
      );
    }
  }

  // Coaching Requests
  Stream<List<CoachingRequest>> streamCoachingRequestsForUser(
    String userId, [
    UserRole? role,
  ]) async* {
    yield getCoachingRequestsForUser(userId, role);
    await for (final _ in _requestsStream.stream) {
      yield getCoachingRequestsForUser(userId, role);
    }
  }

  List<CoachingRequest> getCoachingRequestsForUser(
    String userId, [
    UserRole? role,
  ]) {
    if (role == UserRole.coach) {
      return _requests.where((r) => r.coachId == userId).toList();
    }
    if (role == UserRole.player) {
      return _requests.where((r) => r.playerId == userId).toList();
    }
    return _requests
        .where((r) => r.coachId == userId || r.playerId == userId)
        .toList();
  }

  List<CoachingRequest> getPendingRequestsForCoach(String coachId) {
    return _requests
        .where((r) => r.coachId == coachId && r.isPending)
        .toList();
  }

  List<CoachingRequest> getRequestsForPlayer(String playerId) {
    return _requests.where((r) => r.playerId == playerId).toList();
  }

  Future<void> sendCoachingRequest(CoachingRequest request) async {
    await createCoachingRequest(request);
  }

  Future<void> createCoachingRequest(CoachingRequest request) async {
    _requests.insert(0, request);
    _requestsStream.add(List.unmodifiable(_requests));
    _notifyStateChanged();

    await _runRemoteWrite(
      'coaching request',
      () => _client!
          .from(AppConstants.tableCoachingRequests)
          .upsert(request.toMap()),
    );
  }

  Future<void> respondToCoachingRequest(
    String requestId,
    CoachingRequestStatus status,
  ) async {
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;

    final req = _requests[idx];
    final updated = req.copyWith(
      status: status,
      respondedAt: DateTime.now(),
    );
    _requests[idx] = updated;
    _requestsStream.add(List.unmodifiable(_requests));
    _notifyStateChanged();

    await _runRemoteWrite(
      'coaching request response',
      () => _client!
          .from(AppConstants.tableCoachingRequests)
          .upsert(updated.toMap()),
    );

    if (status == CoachingRequestStatus.accepted) {
      if (req.requestType == CoachingRequestType.session) {
        // Increment bookedSlots on the hosted group session listing
        final listIdx = _sessionListings.indexWhere((s) => s.id == req.targetId);
        if (listIdx != -1) {
          final currentListing = _sessionListings[listIdx];
          if (!currentListing.isFull) {
            final incremented = currentListing.copyWith(
              bookedSlots: currentListing.bookedSlots + 1,
            );
            await saveSessionListing(incremented);
          }
        }
      }

      // Avoid duplicating an active room if coach and player already share one
      final hasActiveRoom = _rooms.any(
        (r) =>
            r.coachId == req.coachId &&
            r.playerId == req.playerId &&
            r.isActive,
      );

      if (!hasActiveRoom) {
        final newRoomId = 'room_${DateTime.now().millisecondsSinceEpoch}';
        final newRoom = CoachingRoom(
          id: newRoomId,
          coachId: req.coachId,
          coachName: req.coachName,
          playerId: req.playerId,
          playerName: req.playerName,
          programName: req.targetTitle,
          startDate: DateTime.now(),
          plannedEndDate: DateTime.now().add(const Duration(days: 90)),
          mainGoal:
              'Develop ${req.skillLevel} proficiency with structured coaching.',
          trainingFrequency: req.preferredSchedule.isNotEmpty
              ? req.preferredSchedule
              : 'Flexible schedule',
        );
        await createCoachingRoom(newRoom);
      }

      await addActivity(
        ActivityItem(
          id: 'act_${DateTime.now().millisecondsSinceEpoch}',
          actorId: req.coachId,
          actorName: req.coachName,
          roomId: 'general',
          recipientId: req.playerId,
          type: ActivityType.roomCreated,
          description:
              'Approved ${req.playerName}\'s booking for "${req.targetTitle}".',
        ),
      );
    }

    _notifyStateChanged();
  }

  // ===========================================================================
  // MATCH SCORE TRACKER (UNIVERSAL FOR ALL PICKLEBALL USERS)
  // ===========================================================================

  List<MatchRecord> getMatchesForUser(String userId) {
    final list = _matches.where((m) => m.userId == userId).toList();
    list.sort((a, b) => b.playedAt.compareTo(a.playedAt));
    return list;
  }

  Future<void> saveMatch(MatchRecord match) async {
    final idx = _matches.indexWhere((m) => m.id == match.id);
    if (idx != -1) {
      _matches[idx] = match;
    } else {
      _matches.insert(0, match);
    }
    _notifyStateChanged();

    await _runRemoteWrite(
      'match record',
      () => _client!.from(AppConstants.tableMatches).upsert(match.toMap()),
    );

    await addActivity(
      ActivityItem(
        id: 'act_${DateTime.now().millisecondsSinceEpoch}',
        actorId: match.userId,
        actorName: match.won ? 'Match Victory' : 'Match Logged',
        roomId: 'matches',
        type: ActivityType.matchLogged,
        description:
            '${match.won ? 'Won' : 'Played'} ${match.matchType} (${match.scoreSummary})${match.venue.isNotEmpty ? ' at ${match.venue}' : ''}',
      ),
    );
  }

  Future<void> deleteMatch(String matchId) async {
    _matches.removeWhere((m) => m.id == matchId);
    _notifyStateChanged();

    await _runRemoteWrite(
      'match deletion',
      () => _client!.from(AppConstants.tableMatches).delete().eq('id', matchId),
    );
  }

  double estimateRatingForUser(
    String userId, {
    PlayerLevel level = PlayerLevel.notEvaluated,
    String? matchType,
  }) {
    double base = switch (level) {
      PlayerLevel.beginner => 2.5,
      PlayerLevel.developing => 3.0,
      PlayerLevel.intermediate => 3.5,
      PlayerLevel.advanced => 4.25,
      PlayerLevel.notEvaluated => 3.0,
    };

    final rooms = getRoomsForUser(userId);
    final latestScores = rooms
        .where((r) => r.latestEvaluationScore != null)
        .map((r) => r.latestEvaluationScore!)
        .toList();
    if (latestScores.isNotEmpty) {
      final avgEval = latestScores.reduce((a, b) => a + b) / latestScores.length;
      base = 2.0 + (avgEval / 10.0) * 3.0;
    }

    var userMatches = getMatchesForUser(userId);
    if (matchType != null && matchType.isNotEmpty) {
      userMatches = userMatches
          .where((m) => m.matchType.toLowerCase() == matchType.toLowerCase())
          .toList();
    }
    final deltaSum = userMatches.fold<double>(
      0.0,
      (sum, m) => sum + m.ratingDelta,
    );
    return (base + deltaSum).clamp(2.0, 6.0);
  }

  // ===========================================================================
  // COURT BOOKINGS (Explore -> Schedule Sync)
  // ===========================================================================

  List<CourtBooking> getCourtBookingsForUser(String userId) {
    final list = _courtBookings
        .where((b) => b.userId == userId && b.isConfirmed)
        .toList();
    list.sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
    return list;
  }

  Future<void> saveCourtBooking(CourtBooking booking) async {
    final idx = _courtBookings.indexWhere((b) => b.id == booking.id);
    if (idx != -1) {
      _courtBookings[idx] = booking;
    } else {
      _courtBookings.add(booking);
    }
    _notifyStateChanged();

    await _runRemoteWrite(
      'court booking',
      () => _client!
          .from(AppConstants.tableCourtBookings)
          .upsert(booking.toMap()),
    );
  }

  Future<void> cancelCourtBooking(String bookingId) async {
    final idx = _courtBookings.indexWhere((b) => b.id == bookingId);
    if (idx == -1) return;
    final cancelled = _courtBookings[idx].copyWith(status: 'cancelled');
    _courtBookings[idx] = cancelled;
    _notifyStateChanged();

    await _runRemoteWrite(
      'court booking cancellation',
      () => _client!
          .from(AppConstants.tableCourtBookings)
          .upsert(cancelled.toMap()),
    );
  }

  // ===========================================================================
  // COURT APPLICATIONS (Coaches applying to courts seeking coaching staff)
  // ===========================================================================

  List<CourtApplication> getCourtApplicationsForCoach(String coachId) {
    return _courtApplications.where((a) => a.coachId == coachId).toList();
  }

  bool hasCoachAppliedToCourt(String coachId, String courtId) {
    return _courtApplications.any(
      (a) => a.coachId == coachId && a.courtId == courtId && a.status != 'withdrawn',
    );
  }

  Future<CourtApplication> saveCourtApplication(CourtApplication application) async {
    final idx = _courtApplications.indexWhere((a) => a.id == application.id);
    if (idx != -1) {
      _courtApplications[idx] = application;
    } else {
      _courtApplications.insert(0, application);
    }
    _notifyStateChanged();

    await _runRemoteWrite(
      'court application',
      () => _client!
          .from(AppConstants.tableCourtApplications)
          .upsert(application.toMap()),
    );

    await addActivity(
      ActivityItem(
        id: 'act_${DateTime.now().millisecondsSinceEpoch}',
        actorId: application.coachId,
        actorName: application.coachName,
        roomId: 'courts',
        type: ActivityType.roomCreated,
        description:
            'Applied to coaching staff position at ${application.courtName}.',
      ),
    );

    return application;
  }

  Future<void> withdrawCourtApplication(String applicationId) async {
    final idx = _courtApplications.indexWhere((a) => a.id == applicationId);
    if (idx != -1) {
      final updated = _courtApplications[idx].copyWith(status: 'withdrawn');
      _courtApplications[idx] = updated;
      _notifyStateChanged();

      await _runRemoteWrite(
        'court application withdrawal',
        () => _client!
            .from(AppConstants.tableCourtApplications)
            .upsert(updated.toMap()),
      );
    }
  }

  void dispose() {
    if (_realtimeChannel != null && _client != null) {
      unawaited(_client!.removeChannel(_realtimeChannel!));
    }
    _roomsStream.close();
    _invitationsStream.close();
    _evaluationsStream.close();
    _sessionsStream.close();
    _activitiesStream.close();
    _requestsStream.close();
    _syncTickStream.close();
  }
}
