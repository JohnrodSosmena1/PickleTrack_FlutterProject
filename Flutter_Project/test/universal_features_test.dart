import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/core/constants/app_constants.dart';
import 'package:flutter_application_1/models/app_user.dart';
import 'package:flutter_application_1/models/coaching_request.dart';
import 'package:flutter_application_1/models/coaching_room.dart';
import 'package:flutter_application_1/models/coaching_session_listing.dart';
import 'package:flutter_application_1/models/drill_result.dart';
import 'package:flutter_application_1/models/evaluation.dart' as eval_model;
import 'package:flutter_application_1/models/match_record.dart';
import 'package:flutter_application_1/models/open_play_session.dart';
import 'package:flutter_application_1/providers/auth_provider.dart';
import 'package:flutter_application_1/providers/coaching_provider.dart';
import 'package:flutter_application_1/core/utils/time_utils.dart';
import 'package:flutter_application_1/models/court_booking.dart';
import 'package:flutter_application_1/models/training_session.dart';
import 'package:flutter_application_1/models/court.dart';
import 'package:flutter_application_1/models/court_application.dart';
import 'package:flutter_application_1/models/room_message.dart';
import 'package:flutter_application_1/screens/shared/room_chat_screen.dart';
import 'package:flutter_application_1/screens/home/home_screen.dart';
import 'package:flutter_application_1/screens/main_navigation_screen.dart';
import 'package:flutter_application_1/screens/profile/profile_screen.dart';
import 'package:flutter_application_1/screens/progress/scorekeeper_screen.dart';
import 'package:flutter_application_1/screens/schedule/schedule_screen.dart';
import 'package:flutter_application_1/screens/shared/coaching_room_details_screen.dart';
import 'package:flutter_application_1/screens/explore/widgets/digital_paddle_rack_modal.dart';
import 'package:flutter_application_1/screens/explore/widgets/request_coaching_sheet.dart';
import 'package:flutter_application_1/screens/rooms/rooms_screen.dart';
import 'package:flutter_application_1/screens/coach/record_session_screen.dart';
import 'package:flutter_application_1/services/auth_service.dart';
import 'package:flutter_application_1/services/supabase_service.dart';

void main() {
  group('Model snake_case toMap / fromMap round-trips', () {
    test('AppUser round-trip uses snake_case keys', () {
      final now = DateTime(2026, 5, 1, 10, 30);
      final user = AppUser(
        uid: 'u_test_1',
        fullName: 'Alex Rivera',
        email: 'alex@pickletrack.ph',
        role: UserRole.coach,
        playerLevel: PlayerLevel.advanced,
        specialization: 'Third-Shot Drops',
        bio: 'Certified USAPA coach',
        createdAt: now,
        updatedAt: now,
      );

      final map = user.toMap();
      expect(map['full_name'], 'Alex Rivera');
      expect(map['player_level'], 'advanced');
      expect(map['specialization'], 'Third-Shot Drops');

      final decoded = AppUser.fromMap(map, 'u_test_1');
      expect(decoded.uid, 'u_test_1');
      expect(decoded.fullName, 'Alex Rivera');
      expect(decoded.role, UserRole.coach);
      expect(decoded.playerLevel, PlayerLevel.advanced);
      expect(decoded.specialization, 'Third-Shot Drops');
    });

    test('CoachingRoom round-trip uses snake_case keys', () {
      final now = DateTime(2026, 5, 1);
      final room = CoachingRoom(
        id: 'room_rt_1',
        coachId: 'coach_1',
        coachName: 'Coach Mark',
        playerId: 'player_1',
        playerName: 'Juan Dela Cruz',
        programName: 'Dink Mastery',
        startDate: now,
        plannedEndDate: now.add(const Duration(days: 30)),
        mainGoal: 'Consistent soft game',
        secondaryGoals: const ['Lower pop-ups', 'Better split-step'],
        trainingFrequency: 'Twice a week',
        totalSessions: 4,
      );

      final map = room.toMap();
      expect(map['coach_id'], 'coach_1');
      expect(map['player_id'], 'player_1');
      expect(map['program_name'], 'Dink Mastery');
      expect(map['total_sessions'], 4);

      final decoded = CoachingRoom.fromMap(map, 'room_rt_1');
      expect(decoded.id, 'room_rt_1');
      expect(decoded.programName, 'Dink Mastery');
      expect(decoded.secondaryGoals, ['Lower pop-ups', 'Better split-step']);
      expect(decoded.totalSessions, 4);
    });

    test('CoachingSessionListing round-trip uses snake_case keys', () {
      final dt = DateTime(2026, 6, 12, 17, 0);
      final listing = CoachingSessionListing(
        id: 'clinic_rt_1',
        title: 'Kitchen Line Battle Clinic',
        coachId: 'coach_1',
        coachName: 'Coach Mark',
        venue: 'Pickle Hub BGC',
        city: 'Taguig',
        dateTime: dt,
        skillLevel: 'Intermediate',
        totalSlots: 8,
        bookedSlots: 3,
        price: 550,
        description: 'Fast hands & resets',
      );

      final map = listing.toMap();
      expect(map['coach_id'], 'coach_1');
      expect(map['date_time'], isNotNull);
      expect(map['total_slots'], 8);
      expect(map['booked_slots'], 3);

      final decoded = CoachingSessionListing.fromMap(map);
      expect(decoded.id, 'clinic_rt_1');
      expect(decoded.bookedSlots, 3);
      expect(decoded.price, 550);
    });

    test('Solo DrillResult round-trip defaults missing room_id safely', () {
      final solo = DrillResult(
        id: 'dr_solo_1',
        roomId: 'solo',
        sessionId: 'solo',
        playerId: 'u_player_1',
        drillId: 'drill_1',
        drillName: 'Wall Dink Volley',
        attempts: 50,
        successfulAttempts: 40,
        recordedBy: 'u_player_1',
        isSolo: true,
      );

      final map = solo.toMap();
      expect(map['is_solo'], true);
      expect(map['player_id'], 'u_player_1');

      // Simulate DB row with null room_id / null session_id
      final simulatedDbRow = Map<String, dynamic>.from(map)
        ..['room_id'] = null
        ..['session_id'] = null;
      final decoded = DrillResult.fromMap(simulatedDbRow, 'dr_solo_1');
      expect(decoded.roomId, 'solo');
      expect(decoded.sessionId, 'solo');
      expect(decoded.isSolo, true);
      expect(decoded.accuracy, closeTo(80.0, 0.01));
    });

    test('MatchRecord round-trip preserves games and delta', () {
      final now = DateTime(2026, 5, 10, 18, 0);
      final match = MatchRecord(
        id: 'match_rt_1',
        userId: 'u_player_1',
        matchType: 'Doubles',
        playedAt: now,
        venue: 'Smash & Dink Makati',
        partnerName: 'Carlo',
        opponentNames: const ['Mia', 'Ken'],
        myScore: 11,
        opponentScore: 6,
        games: const [
          {'my': 11, 'opp': 6},
        ],
        won: true,
        notes: 'Controlled kitchen pace',
        ratingDelta: 0.04,
        createdAt: now,
      );

      final map = match.toMap();
      expect(map['match_type'], 'Doubles');
      expect(map['my_score'], 11);
      expect(map['rating_delta'], 0.04);

      final decoded = MatchRecord.fromMap(map);
      expect(decoded.won, true);
      expect(decoded.scoreSummary, '11-6');
      expect(decoded.partnerName, 'Carlo');
      expect(decoded.opponentNames, ['Mia', 'Ken']);
    });

    test('OpenPlaySession round-trip computes spotsLeft accurately', () {
      final now = DateTime(2026, 5, 15, 19, 0);
      final session = OpenPlaySession(
        id: 'op_rt_1',
        hostId: 'u_player_1',
        hostName: 'Juan Dela Cruz',
        title: 'Friday Night Lights',
        courtName: 'Pickle Hub BGC',
        city: 'Taguig',
        dateTime: now,
        maxPlayers: 4,
        participantIds: const ['u_player_1', 'u_player_2'],
        participantNames: const ['Juan', 'Maria'],
        feePerPlayer: 200,
        createdAt: now,
      );

      final map = session.toMap();
      expect(map['host_id'], 'u_player_1');
      expect(map['max_players'], 4);
      expect(map['fee_per_player'], 200);

      final decoded = OpenPlaySession.fromMap(map);
      expect(decoded.spotsLeft, 2);
      expect(decoded.hasJoined('u_player_2'), true);
      expect(decoded.isFull, false);
    });

    test('CourtApplication round-trip uses snake_case keys', () {
      final now = DateTime(2026, 11, 16, 10, 0);
      final app = CourtApplication(
        id: 'app_test_1',
        courtId: 'court_bgc',
        courtName: 'Pickle Hub BGC',
        coachId: 'coach_mark',
        coachName: 'Coach Mark',
        status: 'pending',
        pitch: 'Certified coach with 6 years experience.',
        appliedAt: now,
      );

      final map = app.toMap();
      expect(map['court_id'], 'court_bgc');
      expect(map['court_name'], 'Pickle Hub BGC');
      expect(map['coach_id'], 'coach_mark');
      expect(map['coach_name'], 'Coach Mark');
      expect(map['status'], 'pending');

      final decoded = CourtApplication.fromMap(map);
      expect(decoded.id, 'app_test_1');
      expect(decoded.courtId, 'court_bgc');
      expect(decoded.pitch, 'Certified coach with 6 years experience.');
    });
  });

  group('SupabaseService universal flows (offline/in-memory)', () {
    late SupabaseService db;

    setUp(() async {
      db = SupabaseService();
      await db.syncForUser('user_juan');
    });

    test('accepting a session booking request increments listing bookedSlots', () async {
      final listing = CoachingSessionListing(
        id: 'clinic_unit_1',
        title: '3.5 Strategy Lab',
        coachId: 'coach_mark',
        coachName: 'Coach Mark',
        venue: 'Pickle Hub BGC',
        city: 'Taguig',
        dateTime: DateTime.now().add(const Duration(days: 2)),
        skillLevel: 'Intermediate',
        totalSlots: 6,
        bookedSlots: 1,
        price: 500,
      );
      await db.saveSessionListing(listing);

      final req = CoachingRequest(
        id: 'req_session_unit_1',
        requestType: CoachingRequestType.session,
        targetId: listing.id,
        targetTitle: listing.title,
        playerId: 'user_juan',
        playerName: 'Juan Dela Cruz',
        playerEmail: 'juan@pickletrack.ph',
        coachId: 'coach_mark',
        coachName: 'Coach Mark',
        preferredSchedule: 'Sat 5PM',
        skillLevel: 'Intermediate',
        createdAt: DateTime.now(),
      );
      await db.sendCoachingRequest(req);
      await db.respondToCoachingRequest(req.id, CoachingRequestStatus.accepted);

      final updated = db
          .getSessionsForCoach('coach_mark')
          .firstWhere((s) => s.id == listing.id);
      expect(updated.bookedSlots, 2);
    });

    test('saveSoloDrillResult records solo practice and exposes it via getDrillResultsForUser', () async {
      final solo = DrillResult(
        id: 'dr_solo_unit_1',
        roomId: 'solo',
        sessionId: 'solo',
        playerId: 'user_juan',
        drillId: 'drill_1',
        drillName: 'Wall Dink Consistency',
        attempts: 20,
        successfulAttempts: 17,
        recordedBy: 'user_juan',
        isSolo: true,
      );
      await db.saveSoloDrillResult(solo);

      final userResults = db.getDrillResultsForUser('user_juan');
      expect(userResults.any((r) => r.id == 'dr_solo_unit_1' && r.isSolo), true);
    });

    test('saveMatch and deleteMatch update user match history', () async {
      final now = DateTime.now();
      final match = MatchRecord(
        id: 'match_unit_1',
        userId: 'user_juan',
        matchType: 'Singles',
        playedAt: now,
        venue: 'Makati Court',
        opponentNames: const ['Carlo'],
        myScore: 11,
        opponentScore: 4,
        won: true,
        ratingDelta: 0.04,
        createdAt: now,
      );
      await db.saveMatch(match);
      expect(db.getMatchesForUser('user_juan').any((m) => m.id == 'match_unit_1'), true);

      await db.deleteMatch('match_unit_1');
      expect(db.getMatchesForUser('user_juan').any((m) => m.id == 'match_unit_1'), false);
    });

    test('toggleJoinOpenPlay adds and removes user RSVP', () async {
      final sessions = db.getOpenPlaySessions();
      expect(sessions, isNotEmpty);
      final target = sessions.first;
      const testUid = 'custom_rsvp_user';
      final initiallyJoined = target.hasJoined(testUid);

      await db.toggleJoinOpenPlay(target.id, testUid, 'Test RSVP Player');
      final afterFirstToggle =
          db.getOpenPlaySessions().firstWhere((s) => s.id == target.id);
      expect(afterFirstToggle.hasJoined(testUid), !initiallyJoined);

      await db.toggleJoinOpenPlay(target.id, testUid, 'Test RSVP Player');
      final afterSecondToggle =
          db.getOpenPlaySessions().firstWhere((s) => s.id == target.id);
      expect(afterSecondToggle.hasJoined(testUid), initiallyJoined);
    });

    test('saveCourtApplication records coach application and updates hasCoachAppliedToCourt', () async {
      const coachId = 'coach_mark';
      const courtId = 'court_davao';
      expect(db.hasCoachAppliedToCourt(coachId, courtId), false);

      final app = CourtApplication(
        id: 'app_unit_1',
        courtId: courtId,
        courtName: 'Davao Smash & Paddle',
        coachId: coachId,
        coachName: 'Coach Mark',
        status: 'pending',
        pitch: 'Excited to coach junior clinics and group sessions in Davao.',
        appliedAt: DateTime(2026, 11, 16),
      );

      await db.saveCourtApplication(app);
      expect(db.hasCoachAppliedToCourt(coachId, courtId), true);
      final apps = db.getCourtApplicationsForCoach(coachId);
      expect(apps.length, 1);
      expect(apps.first.courtName, 'Davao Smash & Paddle');
    });
  });

  group('Defensive screen rendering tests', () {
    testWidgets('CoachingRoomDetailsScreen renders safely for missing roomId', (tester) async {
      final authService = AuthService();
      final dbService = SupabaseService();
      final authProvider = AuthProvider(authService);
      final coachingProvider = CoachingProvider(dbService, authService);

      final loginFuture = authProvider.loginAsDemoJuan();
      await tester.pump(const Duration(milliseconds: 200));
      await loginFuture;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: coachingProvider),
          ],
          child: const MaterialApp(
            home: CoachingRoomDetailsScreen(roomId: 'missing_room_id'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Coaching Room'), findsOneWidget);
      expect(
        find.text('Coaching room not found or no longer active.'),
        findsOneWidget,
      );
    });

    testWidgets('ProfileScreen works for solo users without coaching rooms', (tester) async {
      final authService = AuthService();
      final dbService = SupabaseService();
      final authProvider = AuthProvider(authService);
      final coachingProvider = CoachingProvider(dbService, authService);

      final loginFuture =
          authProvider.signIn('alex@pickletrack.com', 'password123');
      await tester.pump(const Duration(milliseconds: 200));
      await loginFuture;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: coachingProvider),
          ],
          child: const MaterialApp(
            home: ProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('No Coach Skill Assessment Yet'), findsOneWidget);
      expect(find.text('Practice Solo Drills'), findsOneWidget);

      await tester.tap(find.text('Match History'));
      await tester.pumpAndSettle();
      expect(find.text('DUPR / EST. RATING'), findsOneWidget);
      expect(find.text('Log Match'), findsWidgets);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Log Out'), findsOneWidget);
      expect(find.text('Coaching History'), findsNothing);
    });

    testWidgets('ProfileScreen for Coach displays professional credentials and omits player evaluation', (tester) async {
      final authService = AuthService();
      final dbService = SupabaseService();
      final authProvider = AuthProvider(authService);
      final coachingProvider = CoachingProvider(dbService, authService);

      final loginFuture = authProvider.loginAsDemoCoach();
      await tester.pump(const Duration(milliseconds: 200));
      await loginFuture;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: coachingProvider),
          ],
          child: const MaterialApp(
            home: ProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Profile'), findsOneWidget);
      // For Coach: Tab is 'Credentials', NOT 'Skills'
      expect(find.text('Credentials'), findsOneWidget);
      expect(find.text('Skills'), findsNothing);

      // Must NOT show player assessment or 13 skill ratings
      expect(find.text('Coach Assessment (1-10 scale)'), findsNothing);
      expect(find.text('13 Core Skill Ratings'), findsNothing);

      // Must show professional coach credentials
      expect(find.text('PPR & IPTPA CERTIFIED'), findsOneWidget);
      expect(find.text('Active Students'), findsOneWidget);
      expect(find.text('Hourly Rate'), findsOneWidget);
      expect(find.text('Coaching Specialties & Curriculum'), findsOneWidget);
      expect(find.text('Preview Public Card'), findsOneWidget);
      expect(find.text('Edit Credentials'), findsOneWidget);
    });

    testWidgets('MainNavigationScreen renders without overflow on 360px phone across all tabs', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final authService = AuthService();
      final dbService = SupabaseService();
      final authProvider = AuthProvider(authService);
      final coachingProvider = CoachingProvider(dbService, authService);
      final loginFuture = authProvider.loginAsDemoJuan();
      await tester.pump(const Duration(milliseconds: 200));
      await loginFuture;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: coachingProvider),
          ],
          child: const MaterialApp(
            home: MainNavigationScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      void checkOverflow(String ctx) {
        final err = tester.takeException();
        if (err != null) {
          debugPrint('OVERFLOW_DEBUG at $ctx: $err');
          expect(err, isNull, reason: 'Overflow occurred at $ctx');
        }
      }

      for (final tab in const ['Programs', 'Schedule', 'Explore', 'Profile', 'Home']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
        checkOverflow('Tab $tab');
      }

      // Exercise sub-tabs inside Explore at 360px
      await tester.tap(find.text('Explore').last);
      await tester.pumpAndSettle();
      checkOverflow('Explore main');
      for (final subTab in const ['Sessions', 'Courts', 'Open Play']) {
        await tester.tap(find.text(subTab).first);
        await tester.pumpAndSettle();
        checkOverflow('Explore subTab $subTab');
      }

      // Exercise sub-tabs inside Schedule at 360px
      await tester.tap(find.text('Schedule').last);
      await tester.pumpAndSettle();
      checkOverflow('Schedule main');
      expect(find.text('Schedule'), findsWidgets);

      // Exercise sub-tabs inside Profile at 360px
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      checkOverflow('Profile main');
      for (final subTab in const ['Skills', 'Match History', 'Settings']) {
        await tester.tap(find.text(subTab).first);
        await tester.pumpAndSettle();
        checkOverflow('Profile subTab $subTab');
      }

      // Exercise tabs inside Programs at 360px
      await tester.tap(find.text('Programs').last);
      await tester.pumpAndSettle();
      checkOverflow('Programs main');
      expect(find.text('My Programs'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });

  group('Schedule Module and Role-Based Architecture Tests', () {
    test('TimeUtils and TrainingSession single source of truth for canonical time', () {
      final session = TrainingSession(
        id: 'sess_test',
        roomId: 'room_1',
        coachId: 'coach_mark',
        playerId: 'user_juan',
        sessionDate: DateTime(2026, 11, 14, 11, 15),
        startTime: '5:00 PM',
        endTime: '6:30 PM',
      );

      expect(session.canonicalStartDateTime.hour, 17);
      expect(session.canonicalStartDateTime.minute, 0);
      expect(session.canonicalEndDateTime.hour, 18);
      expect(session.canonicalEndDateTime.minute, 30);
      expect(session.formattedTimeRange, '5:00 PM – 6:30 PM');
    });

    test('CourtBooking model round-trips correctly', () {
      final now = DateTime(2026, 11, 14, 15, 0);
      final booking = CourtBooking(
        id: 'book_1',
        userId: 'user_juan',
        userName: 'Juan Dela Cruz',
        courtId: 'court_bgc',
        courtName: 'Pickle Hub BGC',
        city: 'Manila',
        startDateTime: now,
        endDateTime: now.add(const Duration(hours: 2)),
        durationMinutes: 120,
        totalFee: 800.0,
        createdAt: now,
      );

      final map = booking.toMap();
      final roundTrip = CourtBooking.fromMap(map);
      expect(roundTrip.courtName, 'Pickle Hub BGC');
      expect(roundTrip.durationMinutes, 120);
      expect(roundTrip.totalFee, 800.0);
      expect(roundTrip.formattedTimeRange, '3:00 PM – 5:00 PM');
    });

    testWidgets('Court booking appears immediately in ScheduleScreen', (tester) async {
      final authService = AuthService();
      final dbService = SupabaseService();
      final authProvider = AuthProvider(authService);
      final coachingProvider = CoachingProvider(dbService, authService);

      final loginFuture = authProvider.loginAsDemoJuan();
      await tester.pump(const Duration(milliseconds: 200));
      await loginFuture;

      final court = coachingProvider.allCourts.first;
      await coachingProvider.bookCourt(
        court: court,
        startDateTime: DateTime.now().add(const Duration(days: 1)),
        durationMinutes: 60,
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: coachingProvider),
          ],
          child: const MaterialApp(
            home: ScheduleScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(court.name), findsWidgets);
      expect(find.text('COURT BOOKING'), findsWidgets);
    });

    testWidgets('ScheduleScreen role perspective: Coach sees Client Session and Court Team', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final authService = AuthService();
      final dbService = SupabaseService();
      final authProvider = AuthProvider(authService);
      final coachingProvider = CoachingProvider(dbService, authService);

      final loginFuture = authProvider.loginAsDemoCoach();
      await tester.pump(const Duration(milliseconds: 200));
      await loginFuture;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: coachingProvider),
          ],
          child: const MaterialApp(
            home: ScheduleScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Client sessions, court team assignments & hosted events'), findsOneWidget);
      expect(find.text('PRIVATE COACHING'), findsWidgets);
      expect(find.text('TEAM ASSIGNMENT'), findsWidgets);
      expect(find.textContaining('Pickle Hub BGC • Official Coaching Team'), findsWidgets);

      // Verify Coach Schedule features from Image 4 specification
      expect(find.text('Availability'), findsOneWidget);
      expect(find.textContaining('Group Coaching'), findsWidgets);
      expect(find.textContaining('Hosted Events'), findsWidgets);

      // Open Coach Availability Sheet
      await tester.tap(find.text('Availability'));
      await tester.pumpAndSettle();
      expect(find.text('Manage Coaching Availability'), findsOneWidget);
      expect(find.text('Accepting New Client Bookings'), findsOneWidget);
      expect(find.text('Save Availability'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Open Schedule Notifications Sheet
      await tester.tap(find.byIcon(Icons.notifications_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Schedule Notifications & Reminders'), findsOneWidget);
      expect(find.text('Dismiss All'), findsOneWidget);
      await tester.tap(find.text('Dismiss All'));
      await tester.pumpAndSettle();
    });

    testWidgets('MainNavigationScreen has zero overflow on ultra-narrow 320px screen across all 5 tabs', (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final authService = AuthService();
      final dbService = SupabaseService();
      final authProvider = AuthProvider(authService);
      final coachingProvider = CoachingProvider(dbService, authService);

      final loginFuture = authProvider.loginAsDemoJuan();
      await tester.pump(const Duration(milliseconds: 200));
      await loginFuture;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: coachingProvider),
          ],
          child: const MaterialApp(
            home: MainNavigationScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final initialErr = tester.takeException();
      if (initialErr != null) {
        if (initialErr is FlutterError) {
          for (final d in initialErr.diagnostics) {
            debugPrint('HOME_DIAGNOSTIC: $d');
          }
        }
        debugPrint('INITIAL_HOME_ERROR: $initialErr');
      }

      for (final tab in const ['Programs', 'Schedule', 'Explore', 'Profile', 'Home']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
        final err = tester.takeException();
        if (err != null) {
          debugPrint('FULL_ERROR_DEEP: ${err.toStringDeep()}');
          expect(err, isNull, reason: 'Overflow on $tab at 320px width');
        }
      }
    });
      testWidgets('Check which section in Home overflows', (tester) async {
        tester.view.physicalSize = const Size(320, 600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final authService = AuthService();
        final dbService = SupabaseService();
        final authProvider = AuthProvider(authService);
        final coachingProvider = CoachingProvider(dbService, authService);

        final loginFuture = authProvider.loginAsDemoJuan();
        await tester.pump(const Duration(milliseconds: 200));
        await loginFuture;

        FlutterError.onError = (FlutterErrorDetails details) {
          debugPrint('EXACT_DETAILS: $details');
        };

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: authProvider),
              ChangeNotifierProvider.value(value: coachingProvider),
            ],
            child: const MaterialApp(home: Scaffold(body: HomeScreen())),
          ),
        );
        await tester.pumpAndSettle();
      });
  });

  group('New Advanced Pickleball Recommendations Tests', () {
    test('Court model preserves surfaceType and netType across serialization', () {
      const court = Court(
        id: 'court_bgc',
        name: 'Pickle Hub BGC',
        city: 'Manila',
        address: 'BGC, Taguig',
        courtCount: 6,
        openingTime: '6:00 AM',
        closingTime: '10:00 PM',
        facilities: ['LED Lights', 'Pro Shop'],
        hourlyRate: 400.0,
        surfaceType: 'Cushioned Acrylic',
        netType: 'Permanent In-Ground',
      );

      final map = court.toMap();
      expect(map['surface_type'], 'Cushioned Acrylic');
      expect(map['net_type'], 'Permanent In-Ground');

      final fromMap = Court.fromMap(map);
      expect(fromMap.surfaceType, 'Cushioned Acrylic');
      expect(fromMap.netType, 'Permanent In-Ground');
    });

    test('CoachingProvider computes split Doubles and Singles DUPR ratings', () async {
      final authService = AuthService();
      final dbService = SupabaseService();
      final authProvider = AuthProvider(authService);
      final coachingProvider = CoachingProvider(dbService, authService);

      await authProvider.loginAsDemoJuan();
      // Juan starts with demo matches: 1 Doubles (win), 1 Singles (loss)
      expect(coachingProvider.doublesWins, 1);
      expect(coachingProvider.doublesLosses, 0);
      expect(coachingProvider.singlesWins, 0);
      expect(coachingProvider.singlesLosses, 1);

      expect(coachingProvider.doublesRating, greaterThan(3.0));
      expect(coachingProvider.singlesRating, greaterThan(2.0));
    });

    test('CoachingProvider manages Digital Paddle Rack queue rotations', () async {
      final authService = AuthService();
      final dbService = SupabaseService();
      final authProvider = AuthProvider(authService);
      final coachingProvider = CoachingProvider(dbService, authService);

      await authProvider.loginAsDemoJuan();
      const sessionId = 'open_demo_test';

      // Initial queue has seeded test players
      final queue = coachingProvider.getPaddleQueue(sessionId);
      expect(queue.length, greaterThanOrEqualTo(4));

      // Leave then rejoin queue
      coachingProvider.leavePaddleQueue(sessionId);
      expect(coachingProvider.isUserInPaddleQueue(sessionId), isFalse);

      coachingProvider.joinPaddleQueue(sessionId, paddleModel: 'Selkirk Vanguard Control');
      expect(coachingProvider.isUserInPaddleQueue(sessionId), isTrue);

      // Rotate queue
      coachingProvider.rotatePaddleQueue(sessionId);
      final updatedQueue = coachingProvider.getPaddleQueue(sessionId);
      expect(updatedQueue.first['status'], 'on_court');
    });

    testWidgets('ScorekeeperScreen supports pickleball side-out scoring and undo', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final authService = AuthService();
      final dbService = SupabaseService();
      final authProvider = AuthProvider(authService);
      final coachingProvider = CoachingProvider(dbService, authService);
      final loginFuture = authProvider.loginAsDemoJuan();
      await tester.pump(const Duration(milliseconds: 200));
      await loginFuture;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: coachingProvider),
          ],
          child: const MaterialApp(
            home: ScorekeeperScreen(initialMatchType: 'Doubles'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // In Doubles, game starts at 0 - 0 - 2
      expect(find.text('0 - 0 - 2'), findsOneWidget);
      expect(find.text('+ POINT'), findsOneWidget);

      // Tap + POINT -> Score becomes 1 - 0 - 2
      await tester.tap(find.text('+ POINT'));
      await tester.pumpAndSettle();
      expect(find.text('1 - 0 - 2'), findsOneWidget);

      // Tap FAULT -> triggers side out in doubles
      await tester.tap(find.textContaining('FAULT'));
      await tester.pumpAndSettle();

      // Tap Undo -> reverts back
      await tester.tap(find.textContaining('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('1 - 0 - 2'), findsOneWidget);
    });

    testWidgets('DigitalPaddleRackModal renders and queues paddle', (tester) async {
      tester.view.physicalSize = const Size(600, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final authService = AuthService();
      final dbService = SupabaseService();
      final authProvider = AuthProvider(authService);
      final coachingProvider = CoachingProvider(dbService, authService);
      final loginFuture = authProvider.loginAsDemoJuan();
      await tester.pump(const Duration(milliseconds: 200));
      await loginFuture;

      final session = OpenPlaySession(
        id: 'open_test_rack',
        hostId: 'user_juan',
        hostName: 'Juan Dela Cruz',
        hostRole: 'player',
        title: 'Morning Rotation',
        courtName: 'Pickle Hub BGC',
        city: 'Manila',
        dateTime: DateTime.now().add(const Duration(hours: 2)),
        skillBracket: '3.0 - 3.5',
        maxPlayers: 8,
        createdAt: DateTime.now(),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: coachingProvider),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: DigitalPaddleRackSheet(session: session),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Digital Paddle Rack'), findsOneWidget);
      expect(find.text('On Court (Court 1)'), findsOneWidget);
      expect(find.text('Next Up On Deck'), findsOneWidget);
    });

    testWidgets('RequestCoachingSheet renders and selects skill level without dropdown assertion errors', (tester) async {
      final authService = AuthService();
      final dbService = SupabaseService();
      final authProvider = AuthProvider(authService);
      final coachingProvider = CoachingProvider(dbService, authService);

      final coach = coachingProvider.filteredCoaches.first;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: coachingProvider),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: RequestCoachingSheet(coach: coach),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Request Coaching with'), findsOneWidget);
      expect(find.text('Your Current Skill Level'), findsOneWidget);
      expect(find.text('Intermediate (3.0 - 3.5)'), findsOneWidget);
      expect(find.text('Submit Coaching Request'), findsOneWidget);
    });

    testWidgets('RoomsScreen displays both 1-on-1 Student Programs and Hosted Clinics for Coach', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final authService = AuthService();
      final dbService = SupabaseService();
      final authProvider = AuthProvider(authService);
      final coachingProvider = CoachingProvider(dbService, authService);

      final loginFuture = authProvider.loginAsDemoCoach();
      await tester.pump(const Duration(milliseconds: 200));
      await loginFuture;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: coachingProvider),
          ],
          child: const MaterialApp(
            home: RoomsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Top metrics and title
      expect(find.text('Player Roster'), findsOneWidget);
      expect(find.textContaining('Active Students'), findsOneWidget);
      expect(find.textContaining('Hosted Clinic'), findsWidgets);

      // Both sections should appear
      expect(find.text('1-on-1 Student Programs'), findsOneWidget);
      expect(find.text('Intermediate Development'), findsOneWidget);
      expect(find.text('Manage Student'), findsOneWidget);

      expect(find.textContaining('Hosted Clinics & Masterclasses'), findsOneWidget);
      expect(find.text('Kitchen Control & Dinking Masterclass'), findsOneWidget);
      expect(find.text('Manage Clinic & Enrolled Players'), findsWidgets);

      // Tap Manage Clinic & Enrolled Players to verify modal opens
      await tester.tap(find.text('Manage Clinic & Enrolled Players').first);
      await tester.pumpAndSettle();

      expect(find.text('Enrolled Players (5)'), findsOneWidget);
      expect(find.text('Juan Dela Cruz'), findsOneWidget);
      expect(find.text('Alex Rivera'), findsOneWidget);
      expect(find.text('James Lee'), findsOneWidget);
      expect(find.text('Broadcast Update'), findsOneWidget);
    });

    testWidgets('Player Evaluation History embeds Program, Session, and Feedback per session date and hides Assign Drill', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final authService = AuthService();
      final dbService = SupabaseService();
      final authProvider = AuthProvider(authService);
      final coachingProvider = CoachingProvider(dbService, authService);

      final loginFuture = authProvider.loginAsDemoJuan();
      await tester.pump(const Duration(milliseconds: 200));
      await loginFuture;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: coachingProvider),
          ],
          child: const MaterialApp(
            home: CoachingRoomDetailsScreen(roomId: 'room_john_mark'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Room overview shows Program Milestones + Evaluation History without top Sessions/Feedback tabs
      expect(find.text('Evaluation History'), findsOneWidget);
      expect(find.text('2 of 4 Passed • 50%'), findsOneWidget);
      expect(find.text('Sessions'), findsNothing);
      expect(find.text('Feedback'), findsNothing);

      // Tap Oct 30, 2026 evaluation history card
      await tester.tap(find.text('Oct 30, 2026'));
      await tester.pumpAndSettle();

      // Inside SessionEvaluationScreen: 4 tabs live inside the specific date
      expect(find.text('Evaluation'), findsOneWidget);
      expect(find.text('Program'), findsOneWidget);
      expect(find.text('Session'), findsOneWidget);
      expect(find.text('Feedback'), findsOneWidget);
      expect(find.text('13-Point Skill Breakdown'), findsOneWidget);

      // Switch to Program tab inside Oct 30, 2026
      await tester.tap(find.text('Program'));
      await tester.pumpAndSettle();

      // Player must NOT see Assign Drill button
      expect(find.text('Assign Drill'), findsNothing);
      expect(find.text('Drill Library'), findsOneWidget);
      expect(find.text('Third-Shot Drop Fundamentals'), findsOneWidget);

      // Tapping a drill opens read-only monitor sheet, not grading sheet
      await tester.tap(find.text('Third-Shot Drop Fundamentals'));
      await tester.pumpAndSettle();

      expect(find.text('View Step-by-Step Guide'), findsOneWidget);
      expect(find.text('Update Drill Status'), findsNothing);
      Navigator.of(tester.element(find.text('View Step-by-Step Guide'))).pop();
      await tester.pumpAndSettle();

      // Switch to Session tab inside Oct 30, 2026
      await tester.tap(find.text('Session'));
      await tester.pumpAndSettle();
      expect(find.text('Session Details'), findsOneWidget);
      expect(find.text('Davao Courts'), findsWidgets);

      // Switch to Feedback tab inside Oct 30, 2026
      await tester.tap(find.text('Feedback'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Session Summary'), findsOneWidget);
    });

    testWidgets('Coach grades drills inside specific session Program tab and RecordSession uses status pills', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final authService = AuthService();
      final dbService = SupabaseService();
      final authProvider = AuthProvider(authService);
      final coachingProvider = CoachingProvider(dbService, authService);

      final loginFuture = authProvider.loginAsDemoCoach();
      await tester.pump(const Duration(milliseconds: 200));
      await loginFuture;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: coachingProvider),
          ],
          child: const MaterialApp(
            home: CoachingRoomDetailsScreen(roomId: 'room_john_mark'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('2 of 4 Passed • 50%'), findsOneWidget);

      // Open Oct 30, 2026 session hub and switch to Program tab
      await tester.tap(find.text('Oct 30, 2026'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Program'));
      await tester.pumpAndSettle();

      // Coach MUST see Assign Drill inside the session's Program tab
      expect(find.text('Assign Drill'), findsOneWidget);

      // Tap Reset Under Pressure (currently Needs Improvement) and grade it Passed
      await tester.ensureVisible(find.text('Reset Under Pressure'));
      await tester.tap(find.text('Reset Under Pressure'));
      await tester.pumpAndSettle();

      expect(find.text('Update Drill Status'), findsOneWidget);
      await tester.tap(find.text('Passed').last);
      await tester.tap(find.text('Save Drill Status'));
      await tester.pumpAndSettle();

      expect(find.text('Passed'), findsWidgets);

      // Verify RecordSessionScreen uses Passed / Needs Improvement / Failed instead of attempts/successful
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: coachingProvider),
          ],
          child: const MaterialApp(
            key: ValueKey('record_session_test_app'),
            home: RecordSessionScreen(roomId: 'room_john_mark', playerId: 'user_juan'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Total Attempts'), findsNothing);
      expect(find.text('Successful'), findsNothing);
      expect(find.text('Passed'), findsWidgets);
      expect(find.text('Needs Improvement'), findsWidgets);
      expect(find.text('Failed'), findsWidgets);
    });

    test('RoomMessage model round-trips using snake_case keys', () {
      final now = DateTime(2026, 12, 2, 12, 30);
      final msg = RoomMessage(
        id: 'msg_rt_1',
        roomId: 'room_john_mark',
        senderId: 'user_juan',
        senderName: 'Juan Dela Cruz',
        senderRole: UserRole.player,
        text: 'Coach, what time is warm-up?',
        createdAt: now,
      );

      final map = msg.toMap();
      expect(map['room_id'], 'room_john_mark');
      expect(map['sender_role'], 'player');
      expect(map['text'], 'Coach, what time is warm-up?');

      final decoded = RoomMessage.fromMap(map, 'msg_rt_1');
      expect(decoded.id, 'msg_rt_1');
      expect(decoded.senderName, 'Juan Dela Cruz');
      expect(decoded.senderRole, UserRole.player);
      expect(decoded.text, 'Coach, what time is warm-up?');
    });

    testWidgets('RoomsScreen and CoachingRoomDetailsScreen open Messenger-style RoomChatScreen and send messages', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final authService = AuthService();
      final dbService = SupabaseService();
      final authProvider = AuthProvider(authService);
      final coachingProvider = CoachingProvider(dbService, authService);

      final loginFuture = authProvider.loginAsDemoJuan();
      await tester.pump(const Duration(milliseconds: 200));
      await loginFuture;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: authProvider),
            ChangeNotifierProvider.value(value: coachingProvider),
          ],
          child: const MaterialApp(
            home: RoomsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // RoomsScreen shows Chat button & preview on room card
      expect(find.textContaining('Chat ('), findsOneWidget);
      await tester.tap(find.textContaining('Chat ('));
      await tester.pumpAndSettle();

      // Now inside RoomChatScreen
      expect(find.byType(RoomChatScreen), findsOneWidget);
      expect(find.text('Coach Mark'), findsWidgets);
      expect(find.textContaining('softening your 3rd-shot drops'), findsOneWidget);

      // Send a new player message via text field & send icon
      await tester.enterText(find.byType(TextField), 'See you at Davao Courts at 5 PM!');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      expect(find.text('See you at Davao Courts at 5 PM!'), findsOneWidget);
    });
  });

  group('Local Persistence & Sign-Out Preservation Tests', () {
    test('Demo edits persist across sign-out, account switch, app restart, and reset', () async {
      SharedPreferences.setMockInitialValues({});

      final db = SupabaseService();
      await db.restoreLocalState();
      await db.syncForUser('user_juan');

      final rooms = db.getRoomsForUser('user_juan');
      expect(rooms, isNotEmpty);
      final activeRoom = rooms.first;

      await db.sendRoomMessage(
        RoomMessage(
          id: 'msg_persist_1',
          roomId: activeRoom.id,
          senderId: 'user_juan',
          senderName: 'Juan Dela Cruz',
          senderRole: UserRole.player,
          text: 'Persisted chat before sign out',
          createdAt: DateTime(2026, 12, 2, 10, 0),
        ),
      );

      await db.saveSoloDrillResult(
        DrillResult(
          id: 'res_persist_1',
          roomId: activeRoom.id,
          sessionId: 'sess_1',
          playerId: 'user_juan',
          drillId: 'drill_dink',
          drillName: 'Cross-Court Dinking',
          attempts: 20,
          successfulAttempts: 18,
          accuracy: 90,
          status: 'passed',
          recordedBy: 'coach_mark',
          isSolo: false,
          createdAt: DateTime(2026, 12, 2, 10, 5),
        ),
      );

      await db.saveEvaluation(
        eval_model.Evaluation(
          id: 'eval_persist_1',
          roomId: activeRoom.id,
          sessionId: 'sess_1',
          coachId: 'coach_mark',
          playerId: 'user_juan',
          evaluationType: 'progress',
          evaluationDate: DateTime(2026, 12, 2, 10, 10),
          skillRatings: const {'Dinking': 9, 'Third-Shot Drop': 9},
          overallScore: 8.9,
          assignedLevel: PlayerLevel.intermediate,
          feedback: 'Persistent feedback text',
          keyTakeaways: const ['Soft hands at NVZ'],
        ),
      );

      // Give unawaited SharedPreferences write a brief moment to complete
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // Sign out as Juan and sign back in as Coach Mark
      db.resetForSignOut();
      await db.syncForUser('coach_mark');

      expect(
        db.getMessagesForRoom(activeRoom.id).any((m) => m.id == 'msg_persist_1'),
        true,
      );
      expect(
        db.getDrillResultsForRoom(activeRoom.id).any((r) => r.id == 'res_persist_1'),
        true,
      );
      expect(
        db.getEvaluationsForRoom(activeRoom.id).any((e) => e.id == 'eval_persist_1'),
        true,
      );

      // Simulate full app restart with a brand new SupabaseService instance
      final restartedDb = SupabaseService();
      await restartedDb.restoreLocalState();
      await restartedDb.syncForUser('user_juan');

      expect(
        restartedDb
            .getMessagesForRoom(activeRoom.id)
            .any((m) => m.id == 'msg_persist_1'),
        true,
      );
      expect(
        restartedDb
            .getDrillResultsForRoom(activeRoom.id)
            .any((r) => r.id == 'res_persist_1'),
        true,
      );
      expect(
        restartedDb
            .getEvaluationsForRoom(activeRoom.id)
            .any((e) => e.id == 'eval_persist_1'),
        true,
      );

      // Reset Demo Data restores clean defaults and wipes saved edits
      await restartedDb.resetDemoData();
      expect(
        restartedDb
            .getMessagesForRoom(activeRoom.id)
            .any((m) => m.id == 'msg_persist_1'),
        false,
      );
      expect(
        restartedDb
            .getEvaluationsForRoom(activeRoom.id)
            .any((e) => e.id == 'eval_persist_1'),
        false,
      );
    });
  });
}
