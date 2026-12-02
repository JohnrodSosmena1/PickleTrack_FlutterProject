import 'dart:async';
import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/time_utils.dart';
import '../models/activity_item.dart';
import '../models/app_user.dart';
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
import '../services/auth_service.dart';
import '../services/supabase_service.dart';

class CoachingProvider extends ChangeNotifier {
  final SupabaseService _databaseService;
  final AuthService _authService;
  StreamSubscription<void>? _syncSub;
  String? _activeUserId;

  CoachingProvider(this._databaseService, this._authService) {
    _authService.currentUserNotifier.addListener(_handleAuthChanged);
    _syncSub = _databaseService.onSyncUpdated.listen((_) {
      notifyListeners();
    });
    _handleAuthChanged();
  }

  void _handleAuthChanged() {
    final user = _authService.currentUser;
    if (user == null) {
      if (_activeUserId != null) {
        _activeUserId = null;
        _databaseService.resetForSignOut();
      }
      return;
    }

    if (_activeUserId != user.uid) {
      _activeUserId = user.uid;
      unawaited(_databaseService.syncForUser(user.uid, email: user.email));
    }
  }

  Future<void> refreshData() async {
    final user = _currentUser;
    if (user == null) {
      await _databaseService.syncPublicCatalogs();
    } else {
      await _databaseService.syncForUser(user.uid, email: user.email);
    }
    notifyListeners();
  }

  String? get lastSyncError => _databaseService.lastSyncError;

  void clearSyncError() {
    _databaseService.clearSyncError();
    notifyListeners();
  }

  Future<void> resetDemoData() async {
    await _databaseService.resetDemoData();
    notifyListeners();
  }

  // Filter states for drills
  String _selectedCategory = 'All';
  DrillDifficulty? _selectedDifficulty;
  String _searchQuery = '';

  String get selectedCategory => _selectedCategory;
  DrillDifficulty? get selectedDifficulty => _selectedDifficulty;
  String get searchQuery => _searchQuery;

  // Filter states for Explore Hub
  String _selectedCity = 'All';
  String _selectedSessionSkill = 'All';

  String get selectedCity => _selectedCity;
  String get selectedSessionSkill => _selectedSessionSkill;

  void setDrillFilters({
    String? category,
    DrillDifficulty? difficulty,
    String? query,
  }) {
    if (category != null) _selectedCategory = category;
    _selectedDifficulty = difficulty;
    if (query != null) _searchQuery = query;
    notifyListeners();
  }

  void clearDrillFilters() {
    _selectedCategory = 'All';
    _selectedDifficulty = null;
    _searchQuery = '';
    notifyListeners();
  }

  AppUser? get _currentUser => _authService.currentUser;
  String get _currentUserId => _currentUser?.uid ?? '';
  String get _currentUserName => _currentUser?.fullName ?? 'User';
  UserRole get _currentRole => _currentUser?.role ?? UserRole.player;
  bool get _isCoach => _currentRole == UserRole.coach;

  // ---------------------------------------------------------
  // COACHING ROOMS
  // ---------------------------------------------------------
  List<CoachingRoom> get allUserRooms =>
      _databaseService.getRoomsForUser(_currentUserId, _currentRole);

  List<CoachingRoom> get activeRooms =>
      allUserRooms.where((r) => r.isActive).toList();

  List<CoachingRoom> get pastRooms =>
      allUserRooms.where((r) => r.isCompleted || r.isArchived).toList();

  CoachingRoom? get activeRoom =>
      activeRooms.isNotEmpty ? activeRooms.first : null;

  CoachingRoom? getRoom(String roomId) =>
      _databaseService.getRoomById(roomId);

  /// Rooms suitable for analytics viewing across roles.
  List<CoachingRoom> get analyticsRooms => allUserRooms;

  // ---------------------------------------------------------
  // INVITATIONS
  // ---------------------------------------------------------
  List<Invitation> get userInvitations => _databaseService.getInvitationsForUser(
        _currentUserId,
        _currentRole,
        _currentUser?.email,
      );

  List<Invitation> get pendingInvitations =>
      userInvitations.where((i) => i.isPending).toList();

  int get pendingInvitationsCount => pendingInvitations.length;

  /// Combined pending action count across invitations and incoming coaching requests.
  int get totalPendingInboxCount =>
      pendingInvitationsCount + (_isCoach ? pendingCoachRequestsCount : 0);

  Future<void> sendInvitation({
    required String playerEmail,
    required String proposedProgramName,
    required String proposedDuration,
    required DateTime proposedStartDate,
    String? message,
  }) async {
    final cleanEmail = playerEmail.trim().toLowerCase();
    final player = await _authService.findUserByEmail(cleanEmail);

    final invitation = Invitation(
      id: 'inv_${DateTime.now().millisecondsSinceEpoch}',
      coachId: _currentUserId,
      coachName: _currentUserName,
      coachAvatarUrl: _currentUser?.profilePictureUrl,
      playerId: player?.uid ?? '',
      playerName: player?.fullName ?? cleanEmail.split('@').first,
      playerEmail: cleanEmail,
      proposedProgramName: proposedProgramName,
      proposedDuration: proposedDuration,
      proposedStartDate: proposedStartDate,
      message: message,
      status: InvitationStatus.pending,
    );

    await _databaseService.sendInvitation(invitation);
    notifyListeners();
  }

  Future<void> acceptInvitation(String invitationId) async {
    await _databaseService.respondToInvitation(
      invitationId,
      InvitationStatus.accepted,
      acceptingPlayerId: _currentUserId,
    );
    notifyListeners();
  }

  Future<void> declineInvitation(String invitationId) async {
    await _databaseService.respondToInvitation(
      invitationId,
      InvitationStatus.declined,
    );
    notifyListeners();
  }

  // ---------------------------------------------------------
  // EVALUATIONS
  // ---------------------------------------------------------
  List<Evaluation> getEvaluationsForRoom(String roomId) =>
      _databaseService.getEvaluationsForRoom(roomId);

  Evaluation? getLatestEvaluation(String roomId) =>
      _databaseService.getLatestEvaluationForRoom(roomId);

  Evaluation? getInitialEvaluation(String roomId) =>
      _databaseService.getInitialEvaluationForRoom(roomId);

  Evaluation? getEvaluationForSession(
    String sessionId,
    String roomId,
    DateTime sessionDate,
  ) {
    final roomEvals = getEvaluationsForRoom(roomId);
    for (final e in roomEvals) {
      if (e.sessionId == sessionId) return e;
    }
    for (final e in roomEvals) {
      if (TimeUtils.isSameDay(e.evaluationDate, sessionDate)) return e;
    }
    return null;
  }

  double? getPreviousEvaluationScore(String roomId, DateTime beforeDate) {
    final evals = getEvaluationsForRoom(roomId)
        .where((e) => e.evaluationDate
            .isBefore(beforeDate.subtract(const Duration(minutes: 5))))
        .toList();
    if (evals.isEmpty) return null;
    evals.sort((a, b) => b.evaluationDate.compareTo(a.evaluationDate));
    return evals.first.overallScore;
  }

  Future<void> saveEvaluation({
    required String roomId,
    required String playerId,
    String? sessionId,
    DateTime? evaluationDate,
    required Map<String, int> skillRatings,
    Map<String, String> observations = const {},
    String? generalNotes,
    String? feedback,
    List<String> keyTakeaways = const [],
    required PlayerLevel assignedLevel,
    String evaluationType = 'progress',
  }) async {
    final eval = Evaluation(
      id: 'eval_${DateTime.now().millisecondsSinceEpoch}',
      roomId: roomId,
      coachId: _currentUserId,
      playerId: playerId,
      sessionId: sessionId,
      evaluationType: evaluationType,
      evaluationDate: evaluationDate ?? DateTime.now(),
      skillRatings: skillRatings,
      observations: observations,
      generalNotes: generalNotes,
      feedback: feedback,
      keyTakeaways: keyTakeaways,
      assignedLevel: assignedLevel,
    );
    await _databaseService.saveEvaluation(eval);
    notifyListeners();
  }

  // ---------------------------------------------------------
  // DRILLS & SOLO PRACTICE
  // ---------------------------------------------------------
  List<Drill> get filteredDrills => _databaseService.getDrills(
        category: _selectedCategory,
        difficulty: _selectedDifficulty,
        query: _searchQuery,
      );

  Drill? getDrill(String drillId) {
    for (final drill in _databaseService.getDrills()) {
      if (drill.id == drillId) return drill;
    }
    return null;
  }

  Future<void> createDrill({
    required String name,
    required String category,
    required DrillDifficulty difficulty,
    required String objective,
    required String description,
    required List<String> instructions,
    int recommendedRepetitions = 20,
    String equipment = 'Paddle, 4+ Pickleballs, Court',
    String? imageUrl,
  }) async {
    final drill = Drill(
      id: 'drill_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      category: category,
      difficulty: difficulty,
      objective: objective,
      description: description,
      instructions: instructions,
      recommendedRepetitions: recommendedRepetitions,
      equipment: equipment,
      imageUrl: imageUrl,
      creatorId: _currentUserId,
      isPublic: true,
    );
    await _databaseService.saveDrill(drill);
    notifyListeners();
  }

  List<DrillResult> get userDrillResults =>
      _databaseService.getDrillResultsForUser(_currentUserId);

  Future<void> recordSoloDrill({
    required Drill drill,
    int attempts = 1,
    int successfulAttempts = 1,
    String? status,
    String? notes,
  }) async {
    final result = DrillResult(
      id: 'res_solo_${DateTime.now().millisecondsSinceEpoch}',
      roomId: 'solo',
      sessionId: 'solo',
      playerId: _currentUserId,
      drillId: drill.id,
      drillName: drill.name,
      attempts: attempts,
      successfulAttempts: successfulAttempts,
      status: status,
      notes: notes,
      recordedBy: _currentUserId,
      isSolo: true,
    );
    await _databaseService.saveSoloDrillResult(result);
    notifyListeners();
  }

  // ---------------------------------------------------------
  // PROGRAMS & ASSIGNMENTS
  // ---------------------------------------------------------
  TrainingProgram? getProgramForRoom(String roomId) =>
      _databaseService.getProgramForRoom(roomId);

  List<DrillAssignment> getAssignmentsForRoom(String roomId) =>
      _databaseService.getAssignmentsForRoom(roomId);

  Future<void> assignDrill({
    required String roomId,
    required String programId,
    required Drill drill,
    int targetRepetitions = 20,
    int targetSuccessfulAttempts = 14,
    double targetAccuracy = 70.0,
    int weekNumber = 1,
    DateTime? scheduledDate,
    String? instructions,
    String? coachNotes,
  }) async {
    final assignment = DrillAssignment(
      id: 'assign_${DateTime.now().millisecondsSinceEpoch}',
      roomId: roomId,
      programId: programId,
      drillId: drill.id,
      drillName: drill.name,
      drillCategory: drill.category,
      targetRepetitions: targetRepetitions,
      targetSuccessfulAttempts: targetSuccessfulAttempts,
      targetAccuracy: targetAccuracy,
      weekNumber: weekNumber,
      scheduledDate: scheduledDate ?? DateTime.now(),
      instructions: instructions,
      coachNotes: coachNotes,
    );
    await _databaseService.saveAssignment(assignment);

    final room = getRoom(roomId);
    await _databaseService.addActivity(
      ActivityItem(
        id: 'act_${DateTime.now().millisecondsSinceEpoch}',
        actorId: _currentUserId,
        actorName: _currentUserName,
        roomId: roomId,
        recipientId: room?.playerId,
        type: ActivityType.programAssigned,
        description: 'Assigned drill "${drill.name}" (Week $weekNumber)',
      ),
    );
    notifyListeners();
  }

  Future<void> updateDrillAssignmentStatus({
    required String roomId,
    required String assignmentId,
    required String status,
    String? coachNotes,
  }) async {
    final assignments = _databaseService.getAssignmentsForRoom(roomId);
    final idx = assignments.indexWhere((a) => a.id == assignmentId);
    if (idx == -1) return;

    final current = assignments[idx];
    final updated = current.copyWith(
      status: status,
      coachNotes: coachNotes != null ? coachNotes.trim() : current.coachNotes,
      updatedAt: DateTime.now(),
    );
    await _databaseService.saveAssignment(updated);

    final room = getRoom(roomId);
    await _databaseService.addActivity(
      ActivityItem(
        id: 'act_${DateTime.now().millisecondsSinceEpoch}',
        actorId: _currentUserId,
        actorName: _currentUserName,
        roomId: roomId,
        recipientId: room?.playerId,
        type: ActivityType.programAssigned,
        description: 'Updated "${current.drillName}" status to ${updated.statusLabel}',
      ),
    );
    notifyListeners();
  }

  // ---------------------------------------------------------
  // SESSIONS & DRILL RESULTS
  // ---------------------------------------------------------
  List<TrainingSession> getSessionsForRoom(String roomId) =>
      _databaseService.getSessionsForRoom(roomId);

  List<TrainingSession> get todayCoachSessions =>
      _databaseService.getTodaySessionsForCoach(_currentUserId);

  List<TrainingSession> get scheduledSessionsForUser => _currentUser == null
      ? []
      : _databaseService.getScheduledSessionsForUser(
          _currentUserId,
          _currentRole,
        );

  TrainingSession? get upcomingSession => _currentUser == null
      ? null
      : _databaseService.getNextScheduledSessionForUser(
          _currentUserId,
          _currentRole,
        );

  List<TrainingSession> get pastSessionsForUser => _currentUser == null
      ? []
      : _databaseService.getPastSessionsForUser(
          _currentUserId,
          _currentRole,
        );

  /// All courts where the current coach is on the official coaching staff/team.
  List<Court> get myCoachingCourts => _currentUser == null
      ? const []
      : allCourts.where((c) => c.coachIds.contains(_currentUserId)).toList();

  /// All coaching sessions where this coach is part of the coaching team of a specific pickleball court.
  List<CoachingSessionListing> get myCourtTeamSessions {
    if (_currentUser == null) return const [];
    final courtNames =
        myCoachingCourts.map((c) => c.name.toLowerCase()).toSet();
    return _databaseService.getSessionListings().where((s) {
      final isMyCoachId = s.coachId == _currentUserId;
      final isMyCourtVenue = courtNames.contains(s.venue.toLowerCase());
      return isMyCoachId && isMyCourtVenue;
    }).toList();
  }

  List<DrillResult> getDrillResultsForSession(String sessionId) =>
      _databaseService.getDrillResultsForSession(sessionId);

  List<DrillResult> getDrillResultsForRoom(String roomId) =>
      _databaseService.getDrillResultsForRoom(roomId);

  Future<void> recordSession({
    required String roomId,
    required String playerId,
    required DateTime sessionDate,
    String startTime = '5:00 PM',
    String endTime = '6:30 PM',
    required AttendanceStatus attendanceStatus,
    required List<String> drillsCovered,
    required List<DrillResult> results,
    String? notes,
    String? feedback,
  }) async {
    final sessionId = 'session_${DateTime.now().millisecondsSinceEpoch}';
    final canonicalDate = TimeUtils.parseTimeOnDate(sessionDate, startTime);
    final session = TrainingSession(
      id: sessionId,
      roomId: roomId,
      coachId: _currentUserId,
      playerId: playerId,
      sessionDate: canonicalDate,
      startTime: startTime,
      endTime: endTime,
      attendanceStatus: attendanceStatus,
      sessionStatus: SessionStatus.completed,
      drillsCovered: drillsCovered,
      notes: notes,
      feedback: feedback,
    );

    final linkedResults = results
        .map(
          (r) => DrillResult(
            id: r.id,
            roomId: roomId,
            sessionId: sessionId,
            playerId: playerId,
            drillId: r.drillId,
            drillName: r.drillName,
            assignmentId: r.assignmentId,
            attempts: r.attempts,
            successfulAttempts: r.successfulAttempts,
            accuracy: r.accuracy,
            status: r.status,
            notes: r.notes,
            recordedBy: _currentUserId,
            isSolo: false,
          ),
        )
        .toList();

    await _databaseService.saveSession(session, linkedResults);

    // Sync matching room drill assignments with the graded session outcomes
    final roomAssignments = _databaseService.getAssignmentsForRoom(roomId);
    for (final r in linkedResults) {
      final matchIdx = roomAssignments.indexWhere(
        (a) =>
            (r.assignmentId != null && a.id == r.assignmentId) ||
            a.drillId == r.drillId,
      );
      if (matchIdx != -1) {
        final match = roomAssignments[matchIdx];
        await _databaseService.saveAssignment(
          match.copyWith(
            status: r.status,
            coachNotes: (r.notes != null && r.notes!.trim().isNotEmpty)
                ? r.notes!.trim()
                : match.coachNotes,
            updatedAt: DateTime.now(),
          ),
        );
      }
    }

    await _databaseService.addActivity(
      ActivityItem(
        id: 'act_${DateTime.now().millisecondsSinceEpoch}',
        actorId: _currentUserId,
        actorName: _currentUserName,
        roomId: roomId,
        recipientId: playerId,
        type: ActivityType.sessionRecorded,
        description:
            'Recorded training session with ${linkedResults.length} drill performance metrics',
      ),
    );

    if (feedback != null && feedback.trim().isNotEmpty) {
      await saveFeedback(
        roomId: roomId,
        playerId: playerId,
        sessionId: sessionId,
        message: feedback.trim(),
      );
    }

    notifyListeners();
  }

  // ---------------------------------------------------------
  // FEEDBACK
  // ---------------------------------------------------------
  List<CoachFeedback> getFeedbackForRoom(String roomId) =>
      _databaseService.getFeedbackForRoom(roomId);

  List<CoachFeedback> getFeedbackForSession(String roomId, String sessionId) =>
      _databaseService
          .getFeedbackForRoom(roomId)
          .where((fb) => fb.sessionId == sessionId)
          .toList();

  // ---------------------------------------------------------
  // ROOM CHAT (MESSENGER-STYLE 2-WAY INTERACTION)
  // ---------------------------------------------------------
  List<RoomMessage> getMessagesForRoom(String roomId) =>
      _databaseService.getMessagesForRoom(roomId);

  RoomMessage? getLastMessageForRoom(String roomId) {
    final msgs = _databaseService.getMessagesForRoom(roomId);
    return msgs.isNotEmpty ? msgs.last : null;
  }

  Future<void> sendRoomMessage({
    required String roomId,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _currentUser == null) return;

    final message = RoomMessage(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      roomId: roomId,
      senderId: _currentUserId,
      senderName: _currentUserName,
      senderRole: _currentRole,
      senderAvatarUrl: _currentUser?.profilePictureUrl,
      text: trimmed,
      createdAt: DateTime.now(),
    );
    await _databaseService.sendRoomMessage(message);
    notifyListeners();
  }

  List<DrillAssignment> getAssignmentsForSession(
    String roomId,
    TrainingSession session,
  ) {
    final all = getAssignmentsForRoom(roomId);
    final results = getDrillResultsForSession(session.id);
    final resultAssignmentIds =
        results.map((r) => r.assignmentId).whereType<String>().toSet();
    final resultDrillIds = results.map((r) => r.drillId).toSet();
    final coveredLower =
        session.drillsCovered.map((d) => d.toLowerCase()).toSet();

    final matched = all.where((a) {
      if (resultAssignmentIds.contains(a.id) ||
          resultDrillIds.contains(a.drillId)) {
        return true;
      }
      if (a.scheduledDate != null &&
          a.scheduledDate!.year == session.sessionDate.year &&
          a.scheduledDate!.month == session.sessionDate.month &&
          a.scheduledDate!.day == session.sessionDate.day) {
        return true;
      }
      return coveredLower.any((c) =>
          a.drillName.toLowerCase().contains(c) ||
          a.drillCategory.toLowerCase() == c);
    }).toList();

    return matched;
  }

  Future<void> saveFeedback({
    required String roomId,
    required String playerId,
    String? sessionId,
    String? assignmentId,
    required String message,
  }) async {
    final fb = CoachFeedback(
      id: 'fb_${DateTime.now().millisecondsSinceEpoch}',
      roomId: roomId,
      coachId: _currentUserId,
      coachName: _currentUserName,
      playerId: playerId,
      sessionId: sessionId,
      assignmentId: assignmentId,
      message: message,
    );
    await _databaseService.saveFeedback(fb);
    notifyListeners();
  }

  // ---------------------------------------------------------
  // RECENT ACTIVITIES
  // ---------------------------------------------------------
  List<ActivityItem> get recentActivities =>
      _databaseService.getRecentActivities(limit: 5, userId: _currentUserId);

  List<ActivityItem> get allActivities =>
      _databaseService.getAllActivities(userId: _currentUserId);

  // ---------------------------------------------------------
  // COMPLETE PROGRAM
  // ---------------------------------------------------------
  Future<void> endCoachingProgram(String roomId, String notes) async {
    await _databaseService.completeCoachingRoom(roomId, notes);
    notifyListeners();
  }

  // ---------------------------------------------------------
  // MATCH SCORE TRACKER (UNIVERSAL)
  // ---------------------------------------------------------
  List<MatchRecord> get userMatches =>
      _databaseService.getMatchesForUser(_currentUserId);

  List<MatchRecord> get userDoublesMatches => userMatches
      .where((m) => m.matchType.toLowerCase() == 'doubles')
      .toList();

  List<MatchRecord> get userSinglesMatches => userMatches
      .where((m) => m.matchType.toLowerCase() == 'singles')
      .toList();

  double get estimatedRating => _databaseService.estimateRatingForUser(
        _currentUserId,
        level: _currentUser?.playerLevel ?? PlayerLevel.notEvaluated,
      );

  double get doublesRating => _databaseService.estimateRatingForUser(
        _currentUserId,
        level: _currentUser?.playerLevel ?? PlayerLevel.notEvaluated,
        matchType: 'Doubles',
      );

  double get singlesRating => _databaseService.estimateRatingForUser(
        _currentUserId,
        level: _currentUser?.playerLevel ?? PlayerLevel.notEvaluated,
        matchType: 'Singles',
      );

  int get totalWins => userMatches.where((m) => m.won).length;
  int get totalLosses => userMatches.where((m) => !m.won).length;

  int get doublesWins => userDoublesMatches.where((m) => m.won).length;
  int get doublesLosses => userDoublesMatches.where((m) => !m.won).length;

  int get singlesWins => userSinglesMatches.where((m) => m.won).length;
  int get singlesLosses => userSinglesMatches.where((m) => !m.won).length;

  // ---------------------------------------------------------
  // DIGITAL PADDLE RACK (OPEN PLAY ROTATIONAL QUEUE)
  // ---------------------------------------------------------
  final Map<String, List<Map<String, dynamic>>> _paddleQueues = {};

  List<Map<String, dynamic>> getPaddleQueue(String sessionId) {
    if (!_paddleQueues.containsKey(sessionId)) {
      _paddleQueues[sessionId] = [
        {
          'id': 'pad_1',
          'userId': 'user_juan',
          'userName': 'Juan Dela Cruz',
          'paddleModel': 'Joola Perseus 16mm',
          'rating': 3.90,
          'status': 'on_court',
          'courtNumber': 1,
          'joinedAt': DateTime.now().subtract(const Duration(minutes: 18)),
        },
        {
          'id': 'pad_2',
          'userId': 'player_alex',
          'userName': 'Alex Rivera',
          'paddleModel': 'Selkirk Vanguard Control',
          'rating': 3.85,
          'status': 'on_court',
          'courtNumber': 1,
          'joinedAt': DateTime.now().subtract(const Duration(minutes: 18)),
        },
        {
          'id': 'pad_3',
          'userId': 'player_james',
          'userName': 'James Lee',
          'paddleModel': 'CRBN 1X 14mm',
          'rating': 3.75,
          'status': 'on_court',
          'courtNumber': 1,
          'joinedAt': DateTime.now().subtract(const Duration(minutes: 18)),
        },
        {
          'id': 'pad_4',
          'userId': 'player_sarah_m',
          'userName': 'Sarah Mendoza',
          'paddleModel': 'Diadem Warrior Edge',
          'rating': 3.60,
          'status': 'on_court',
          'courtNumber': 1,
          'joinedAt': DateTime.now().subtract(const Duration(minutes: 18)),
        },
        {
          'id': 'pad_5',
          'userId': 'player_carlo',
          'userName': 'Carlo Gomez',
          'paddleModel': 'Paddletek Bantam ALW-C',
          'rating': 3.70,
          'status': 'next_up',
          'courtNumber': null,
          'joinedAt': DateTime.now().subtract(const Duration(minutes: 10)),
        },
        {
          'id': 'pad_6',
          'userId': 'player_elena',
          'userName': 'Elena Santos',
          'paddleModel': 'Engage Pursuit Pro EX',
          'rating': 3.55,
          'status': 'next_up',
          'courtNumber': null,
          'joinedAt': DateTime.now().subtract(const Duration(minutes: 8)),
        },
      ];
    }
    return List.unmodifiable(_paddleQueues[sessionId]!);
  }

  bool isUserInPaddleQueue(String sessionId) {
    final list = _paddleQueues[sessionId] ?? [];
    return list.any((p) => p['userId'] == _currentUserId);
  }

  int getPaddleQueuePosition(String sessionId) {
    final list = _paddleQueues[sessionId] ?? [];
    final idx = list.indexWhere((p) => p['userId'] == _currentUserId);
    return idx != -1 ? idx + 1 : 0;
  }

  void joinPaddleQueue(String sessionId, {String paddleModel = 'Joola Perseus 16mm'}) {
    final queue = _paddleQueues.putIfAbsent(sessionId, () => []);
    if (!queue.any((p) => p['userId'] == _currentUserId)) {
      final onCourtCount = queue.where((p) => p['status'] == 'on_court').length;
      final status = onCourtCount < 4
          ? 'on_court'
          : (queue.length < 8 ? 'next_up' : 'in_rack');
      queue.add({
        'id': 'pad_${DateTime.now().millisecondsSinceEpoch}',
        'userId': _currentUserId,
        'userName': _currentUserName,
        'paddleModel': paddleModel,
        'rating': estimatedRating,
        'status': status,
        'courtNumber': status == 'on_court' ? 1 : null,
        'joinedAt': DateTime.now(),
      });
      notifyListeners();
    }
  }

  void leavePaddleQueue(String sessionId) {
    if (_paddleQueues.containsKey(sessionId)) {
      _paddleQueues[sessionId]!.removeWhere((p) => p['userId'] == _currentUserId);
      notifyListeners();
    }
  }

  void rotatePaddleQueue(String sessionId) {
    final queue = _paddleQueues[sessionId];
    if (queue == null || queue.length < 4) return;
    final completed = queue.take(4).toList();
    final remaining = queue.skip(4).toList();
    for (final p in remaining.take(4)) {
      p['status'] = 'on_court';
      p['courtNumber'] = 1;
    }
    for (final p in completed) {
      p['status'] = 'in_rack';
      p['courtNumber'] = null;
    }
    _paddleQueues[sessionId] = [...remaining, ...completed];
    notifyListeners();
  }

  Future<void> logMatch({
    required String matchType,
    required String venue,
    String? partnerName,
    required List<String> opponentNames,
    required int myScore,
    required int opponentScore,
    List<Map<String, int>> games = const [],
    String notes = '',
  }) async {
    final won = myScore >= opponentScore;
    final diff = (myScore - opponentScore).abs().clamp(1, 11);
    final ratingDelta = won ? (0.02 + diff * 0.005) : -(0.02 + diff * 0.004);

    final match = MatchRecord(
      id: 'match_${DateTime.now().millisecondsSinceEpoch}',
      userId: _currentUserId,
      matchType: matchType,
      playedAt: DateTime.now(),
      venue: venue.trim(),
      partnerName: partnerName?.trim().isEmpty == true ? null : partnerName?.trim(),
      opponentNames: opponentNames,
      myScore: myScore,
      opponentScore: opponentScore,
      games: games,
      won: won,
      notes: notes.trim(),
      ratingDelta: double.parse(ratingDelta.toStringAsFixed(2)),
      createdAt: DateTime.now(),
    );

    await _databaseService.saveMatch(match);
    notifyListeners();
  }

  Future<void> deleteMatch(String matchId) async {
    await _databaseService.deleteMatch(matchId);
    notifyListeners();
  }

  // ---------------------------------------------------------
  // EXPLORE MODULE (COACHES, COURTS, SESSIONS, OPEN PLAY, REQUESTS)
  // ---------------------------------------------------------
  List<String> get availableCities {
    final cities = <String>{'All'};
    for (final c in _databaseService.getCoachProfiles()) {
      if (c.city.isNotEmpty) cities.add(c.city);
    }
    for (final court in _databaseService.getCourts()) {
      if (court.city.isNotEmpty) cities.add(court.city);
    }
    for (final s in _databaseService.getSessionListings()) {
      if (s.city.isNotEmpty) cities.add(s.city);
    }
    for (final op in _databaseService.getOpenPlaySessions()) {
      if (op.city.isNotEmpty) cities.add(op.city);
    }
    return cities.toList();
  }

  void setCityFilter(String city) {
    _selectedCity = city;
    notifyListeners();
  }

  void setSessionSkillFilter(String skill) {
    _selectedSessionSkill = skill;
    notifyListeners();
  }

  List<CoachProfile> get filteredCoaches =>
      _databaseService.getCoachProfiles(city: _selectedCity);

  List<Court> get filteredCourts =>
      _databaseService.getCourts(city: _selectedCity);

  List<Court> get allCourts => _databaseService.getCourts();

  Court? getCourt(String courtId) {
    for (final court in allCourts) {
      if (court.id == courtId) return court;
    }
    return null;
  }

  List<CoachingSessionListing> get filteredSessions =>
      _databaseService.getSessionListings(
        city: _selectedCity,
        skillLevel: _selectedSessionSkill,
      );

  List<OpenPlaySession> get filteredOpenPlaySessions =>
      _databaseService.getOpenPlaySessions(
        city: _selectedCity,
        skillBracket: _selectedSessionSkill,
      );

  List<OpenPlaySession> get myOpenPlaySessions => _databaseService
      .getOpenPlaySessions()
      .where((s) => s.hasJoined(_currentUserId) || s.hostId == _currentUserId)
      .toList();

  List<CourtBooking> get userCourtBookings => _currentUser == null
      ? []
      : _databaseService.getCourtBookingsForUser(_currentUserId);

  Future<CourtBooking> bookCourt({
    required Court court,
    required DateTime startDateTime,
    int durationMinutes = 60,
    String notes = '',
  }) async {
    final booking = CourtBooking(
      id: 'booking_${DateTime.now().millisecondsSinceEpoch}',
      userId: _currentUserId,
      userName: _currentUserName,
      courtId: court.id,
      courtName: court.name,
      city: court.city,
      startDateTime: startDateTime,
      endDateTime: startDateTime.add(Duration(minutes: durationMinutes)),
      durationMinutes: durationMinutes,
      totalFee: court.hourlyRate * (durationMinutes / 60.0),
      status: 'confirmed',
      notes: notes.trim(),
      createdAt: DateTime.now(),
    );
    await _databaseService.saveCourtBooking(booking);
    notifyListeners();
    return booking;
  }

  Future<void> cancelCourtBooking(String bookingId) async {
    await _databaseService.cancelCourtBooking(bookingId);
    notifyListeners();
  }

  List<CourtApplication> get myCourtApplications =>
      _databaseService.getCourtApplicationsForCoach(_currentUserId);

  bool hasCoachAppliedToCourt(String courtId) =>
      _databaseService.hasCoachAppliedToCourt(_currentUserId, courtId);

  Future<CourtApplication> applyToCourt({
    required Court court,
    required String pitch,
  }) async {
    final application = CourtApplication(
      id: 'app_${DateTime.now().millisecondsSinceEpoch}',
      courtId: court.id,
      courtName: court.name,
      coachId: _currentUserId,
      coachName: _currentUserName.isNotEmpty ? _currentUserName : 'Coach Mark',
      status: 'pending',
      pitch: pitch.trim(),
      appliedAt: DateTime.now(),
    );
    await _databaseService.saveCourtApplication(application);
    notifyListeners();
    return application;
  }

  Future<void> withdrawCourtApplication(String applicationId) async {
    await _databaseService.withdrawCourtApplication(applicationId);
    notifyListeners();
  }

  CoachProfile? get myCoachProfile =>
      _databaseService.getCoachProfileById(_currentUserId);

  Future<void> saveMyCoachProfile(CoachProfile profile) async {
    await _databaseService.saveCoachProfile(profile);
    notifyListeners();
  }

  CoachProfile? getCoachProfile(String userId) =>
      _databaseService.getCoachProfileById(userId);

  List<CoachProfile> getCoachesForCourt(Court court) {
    return court.coachIds
        .map((id) => _databaseService.getCoachProfileById(id))
        .whereType<CoachProfile>()
        .toList();
  }

  Future<void> hostOpenPlaySession({
    required String title,
    String? courtId,
    required String courtName,
    required String city,
    required DateTime dateTime,
    int durationMinutes = 120,
    required String skillBracket,
    required int maxPlayers,
    double feePerPlayer = 0.0,
    String notes = '',
  }) async {
    final session = OpenPlaySession(
      id: 'open_${DateTime.now().millisecondsSinceEpoch}',
      hostId: _currentUserId,
      hostName: _currentUserName,
      hostRole: _currentRole.name,
      title: title.trim(),
      courtId: courtId,
      courtName: courtName.trim(),
      city: city.trim(),
      dateTime: dateTime,
      durationMinutes: durationMinutes,
      skillBracket: skillBracket,
      maxPlayers: maxPlayers,
      participantIds: [_currentUserId],
      participantNames: [_currentUserName],
      feePerPlayer: feePerPlayer,
      notes: notes.trim(),
      createdAt: DateTime.now(),
    );

    await _databaseService.createOpenPlaySession(session);
    notifyListeners();
  }

  Future<void> toggleJoinOpenPlay(String sessionId) async {
    await _databaseService.toggleJoinOpenPlay(
      sessionId,
      _currentUserId,
      _currentUserName,
    );
    notifyListeners();
  }

  List<CoachingRequest> get userCoachingRequests =>
      _databaseService.getCoachingRequestsForUser(
        _currentUserId,
        _currentRole,
      );

  List<CoachingRequest> get pendingCoachRequests =>
      _databaseService.getPendingRequestsForCoach(_currentUserId);

  int get pendingCoachRequestsCount => pendingCoachRequests.length;

  List<CoachingRequest> get playerRequests =>
      _databaseService.getRequestsForPlayer(_currentUserId);

  Future<void> sendCoachingRequest({
    required CoachProfile coach,
    required String preferredSchedule,
    required String skillLevel,
    String? message,
  }) async {
    final req = CoachingRequest(
      id: 'req_${DateTime.now().millisecondsSinceEpoch}',
      requestType: CoachingRequestType.coaching,
      targetId: coach.userId,
      targetTitle: '1-on-1 Coaching with ${coach.displayName}',
      playerId: _currentUserId,
      playerName: _currentUserName,
      playerEmail: _currentUser?.email ?? '',
      coachId: coach.userId,
      coachName: coach.displayName,
      preferredSchedule: preferredSchedule,
      skillLevel: skillLevel,
      message: message,
      status: CoachingRequestStatus.pending,
      createdAt: DateTime.now(),
    );
    await _databaseService.sendCoachingRequest(req);
    notifyListeners();
  }

  Future<void> sendSessionBookingRequest({
    required CoachingSessionListing session,
    required String preferredSchedule,
    required String skillLevel,
    String? message,
  }) async {
    final req = CoachingRequest(
      id: 'req_${DateTime.now().millisecondsSinceEpoch}',
      requestType: CoachingRequestType.session,
      targetId: session.id,
      targetTitle: session.title,
      playerId: _currentUserId,
      playerName: _currentUserName,
      playerEmail: _currentUser?.email ?? '',
      coachId: session.coachId,
      coachName: session.coachName,
      preferredSchedule: preferredSchedule,
      skillLevel: skillLevel,
      message: message,
      status: CoachingRequestStatus.pending,
      createdAt: DateTime.now(),
    );
    await _databaseService.sendCoachingRequest(req);
    notifyListeners();
  }

  Future<void> acceptCoachingRequest(String requestId) async {
    await _databaseService.respondToCoachingRequest(
      requestId,
      CoachingRequestStatus.accepted,
    );
    notifyListeners();
  }

  Future<void> declineCoachingRequest(String requestId) async {
    await _databaseService.respondToCoachingRequest(
      requestId,
      CoachingRequestStatus.declined,
    );
    notifyListeners();
  }

  List<CoachingSessionListing> get myHostedSessions =>
      _databaseService.getSessionsForCoach(_currentUserId);

  Future<void> createSessionListing({
    required String title,
    required String venue,
    required String city,
    required DateTime dateTime,
    required String skillLevel,
    required int totalSlots,
    required double price,
    String description = '',
  }) async {
    final session = CoachingSessionListing(
      id: 'sess_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      coachId: _currentUserId,
      coachName: _currentUserName,
      coachAvatarUrl: _currentUser?.profilePictureUrl,
      venue: venue,
      city: city,
      dateTime: dateTime,
      skillLevel: skillLevel,
      totalSlots: totalSlots,
      bookedSlots: 0,
      price: price,
      description: description,
    );
    await _databaseService.addSessionListing(session);
    notifyListeners();
  }

  @override
  void dispose() {
    _syncSub?.cancel();
    _authService.currentUserNotifier.removeListener(_handleAuthChanged);
    super.dispose();
  }
}
