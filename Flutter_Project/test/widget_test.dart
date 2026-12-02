import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart' hide Evaluation;
import 'package:flutter_application_1/core/utils/validators.dart';
import 'package:flutter_application_1/models/evaluation.dart';
import 'package:flutter_application_1/services/auth_service.dart';
import 'package:flutter_application_1/services/supabase_service.dart';
import 'package:flutter_application_1/core/widgets/pickleball_logo.dart';
import 'package:flutter_application_1/app.dart';

void main() {
  group('PickleTrack Unit Tests', () {
    test('Drill accuracy calculation handles normal, edge, and zero attempts safely', () {
      // 14 out of 20 = 70.0%
      expect(Validators.calculateAccuracy(14, 20), 70.0);

      // Division by zero safe guard
      expect(Validators.calculateAccuracy(0, 0), 0.0);

      // Negative attempts safe guard
      expect(Validators.calculateAccuracy(-5, 10), 0.0);

      // Exceeded attempts capped
      expect(Validators.calculateAccuracy(25, 20), 100.0);
    });

    test('Evaluation overall score calculates correctly from valid 1-10 skill ratings', () {
      final ratings = {
        'Serve': 8,
        'Return of Serve': 7,
        'Dinking': 7,
        'Volley': 6,
        'Groundstrokes': 8,
        'Third-Shot Drop': 7,
      };

      final eval = Evaluation(
        id: 'eval_test',
        roomId: 'room_test',
        coachId: 'coach_1',
        playerId: 'player_1',
        evaluationDate: DateTime.now(),
        skillRatings: ratings,
      );

      // (8+7+7+6+8+7) / 6 = 43 / 6 = 7.166... -> 7.2
      expect(eval.overallScore, 7.2);
    });

    test('Validation functions validate email, password, and drill attempts', () {
      expect(Validators.email('test@pickletrack.com'), isNull);
      expect(Validators.email('invalid-email'), isNotNull);

      expect(Validators.password('123456'), isNull);
      expect(Validators.password('123'), isNotNull);

      expect(Validators.drillAttempts(20, 15), isNull);
      expect(Validators.drillAttempts(10, 15), isNotNull);
    });
  });

  group('PickleTrack Unified Architecture Widget Tests', () {
    testWidgets('Starts directly with LoginScreen (no welcome or role selection screen)', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final authService = AuthService();
      final supabaseService = SupabaseService();

      await tester.pumpWidget(
        PickleTrackApp(
          authService: authService,
          supabaseService: supabaseService,
        ),
      );
      await tester.pumpAndSettle();

      // Starts directly at Login Screen (Mockup Screen 1)
      expect(find.byType(PickleballLogo), findsOneWidget);
      expect(find.text('Email Address or Username'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Log In'), findsOneWidget);
      expect(find.text('Juan Dela Cruz'), findsOneWidget);
      expect(find.text('Coach Mark'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
    });

    testWidgets('RegisterScreen displays selectable Player and Coach role cards', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final authService = AuthService();
      final supabaseService = SupabaseService();

      await tester.pumpWidget(
        PickleTrackApp(
          authService: authService,
          supabaseService: supabaseService,
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Create Account'));
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();

      expect(find.text('SELECT YOUR ROLE'), findsOneWidget);
      expect(find.text('Player'), findsOneWidget);
      expect(find.text('Coach'), findsOneWidget);
      expect(find.text('SELECTED'), findsOneWidget);

      // Tap Coach card
      await tester.tap(find.text('Coach'));
      await tester.pumpAndSettle();
      expect(find.text('SELECTED'), findsOneWidget);
    });

    testWidgets('Logs in via Quick Demo as Juan Dela Cruz into Unified MainNavigationScreen', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final authService = AuthService();
      final supabaseService = SupabaseService();

      await tester.pumpWidget(
        PickleTrackApp(
          authService: authService,
          supabaseService: supabaseService,
        ),
      );
      await tester.pumpAndSettle();

      // Ensure button is visible and tap Quick Demo Login for Juan Dela Cruz
      await tester.ensureVisible(find.text('Juan Dela Cruz'));
      await tester.tap(find.text('Juan Dela Cruz'));
      await tester.pumpAndSettle();

      // Verifies Unified Dashboard loads with greeting and tabs
      expect(find.textContaining('Good morning, Juan!'), findsOneWidget);
      expect(find.text('KEEP IMPROVING'), findsOneWidget);
      expect(find.text('My Programs'), findsOneWidget);
      expect(find.text('Upcoming Session'), findsNothing);
      expect(find.text('Recent Activities'), findsNothing);

      // Verifies the 5 bottom navigation destinations (Home | Programs | Schedule | Explore | Profile)
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Programs'), findsOneWidget);
      expect(find.text('Schedule'), findsOneWidget);
      expect(find.text('Explore'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });

    testWidgets('Navigates across unified tabs: Programs, Schedule, Explore, Profile', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final authService = AuthService();
      final supabaseService = SupabaseService();

      await tester.pumpWidget(
        PickleTrackApp(
          authService: authService,
          supabaseService: supabaseService,
        ),
      );
      await tester.pumpAndSettle();

      // Log in as Juan
      await tester.ensureVisible(find.text('Juan Dela Cruz'));
      await tester.tap(find.text('Juan Dela Cruz'));
      await tester.pumpAndSettle();

      // Tap Programs tab
      await tester.tap(find.text('Programs'));
      await tester.pumpAndSettle();
      expect(find.text('My Programs'), findsOneWidget);
      expect(find.text('Active (1)'), findsOneWidget);
      expect(find.text('Past (1)'), findsOneWidget);
      expect(find.text('Invite / New Program'), findsOneWidget);

      // Tap Schedule tab (Player sees Coaching Sessions & Open Play schedule)
      await tester.tap(find.text('Schedule'));
      await tester.pumpAndSettle();
      expect(find.text('Schedule'), findsWidgets);
      expect(find.textContaining('Your coaching sessions, open play & court bookings'), findsOneWidget);
      expect(find.textContaining('Coaching'), findsWidgets);
      expect(find.textContaining('Open Play'), findsWidgets);
      expect(find.text('Intermediate Development'), findsOneWidget);
      expect(find.text('with Coach Mark'), findsOneWidget);
      expect(find.textContaining('5:00 PM – 6:30 PM'), findsWidgets);

      // Tap Explore tab
      await tester.tap(find.text('Explore'));
      await tester.pumpAndSettle();
      expect(find.text('Coaches'), findsOneWidget);
      expect(find.text('Courts'), findsOneWidget);
      expect(find.text('Sessions'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);

      // Tap Profile tab (Profile absorbs Progress: Skills, Match History, Settings)
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Profile'), findsWidgets);
      expect(find.text('Active Programs'), findsOneWidget);
      expect(find.text('Total Sessions'), findsOneWidget);

      // Sub-tab 1: Skills (Overall Skill Score & 13 Core Skill Ratings)
      expect(find.text('OVERALL SKILL SCORE'), findsOneWidget);
      expect(find.text('8.1'), findsOneWidget);
      expect(find.text('13 Core Skill Ratings'), findsOneWidget);

      // Sub-tab 2: Match History (DUPR / Est. Rating + Log Match)
      await tester.tap(find.text('Match History'));
      await tester.pumpAndSettle();
      expect(find.text('DUPR / EST. RATING'), findsOneWidget);
      expect(find.textContaining(RegExp(r'4\.0[34]')), findsWidgets);
      expect(find.text('Log Match'), findsOneWidget);

      // Sub-tab 3: Settings (Invitations, Edit Profile, Log Out - Coaching History removed)
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Log Out'), findsOneWidget);
      expect(find.text('Coaching History'), findsNothing);
    });

    testWidgets('Coach perspective displays Player Roster in Programs, Client & Court Team in Schedule, and Explore Hub in Explore', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final authService = AuthService();
      final supabaseService = SupabaseService();

      await tester.pumpWidget(
        PickleTrackApp(
          authService: authService,
          supabaseService: supabaseService,
        ),
      );
      await tester.pumpAndSettle();

      // Quick Demo login as Coach Mark
      await tester.ensureVisible(find.text('Coach Mark'));
      await tester.tap(find.text('Coach Mark'));
      await tester.pumpAndSettle();

      // Verify Coach dashboard greeting & hero
      expect(find.textContaining('Good morning, Coach Mark!'), findsOneWidget);
      expect(find.text('COACHING ROSTER'), findsOneWidget);

      // Tap Programs tab (Coach Roster view)
      await tester.tap(find.text('Programs'));
      await tester.pumpAndSettle();
      expect(find.text('Player Roster'), findsOneWidget);
      expect(find.text('+ Add Student / Program'), findsOneWidget);
      expect(find.textContaining('Students'), findsWidgets);
      expect(find.textContaining('Inquiries'), findsWidgets);

      // Tap Schedule tab (Coach sees Private Coaching, Group Coaching, Team Assignments & Hosted Events)
      await tester.tap(find.text('Schedule'));
      await tester.pumpAndSettle();
      expect(find.text('Schedule'), findsWidgets);
      expect(find.textContaining('Client sessions, court team assignments & hosted events'), findsOneWidget);
      expect(find.textContaining('Private Coaching'), findsWidgets);
      expect(find.textContaining('Team Assignments'), findsWidgets);
      expect(find.textContaining('Hosted Events'), findsWidgets);
      expect(find.text('Intermediate Development'), findsOneWidget);
      expect(find.textContaining('Client: Juan Dela Cruz'), findsOneWidget);
      expect(find.textContaining('Pickle Hub BGC • Official Coaching Team'), findsWidgets);

      // Tap Explore tab (Coach Explore Hub view: Hosted Sessions, Court Venues, Coaches; Open Play removed)
      await tester.tap(find.text('Explore'));
      await tester.pumpAndSettle();
      expect(find.text('Explore Hub'), findsOneWidget);
      expect(find.text('Hosted Sessions'), findsOneWidget);
      expect(find.text('Court Venues'), findsOneWidget);
      expect(find.text('Coaches'), findsWidgets);
      expect(find.text('Open Play'), findsNothing);
      expect(find.text('+ Host'), findsOneWidget);

      // Verify Court Venues shows courts looking for coaches with "Apply to Court"
      await tester.tap(find.text('Court Venues'));
      await tester.pumpAndSettle();
      expect(find.textContaining('LOOKING FOR COACHES'), findsWidgets);
      expect(find.text('Apply to Court'), findsWidgets);
    });

    testWidgets('PickleballLogo renders official Logo 1 assets', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                PickleballLogo(height: 100),
                PickleballLogo(height: 80, isDarkBackground: true),
                PickleballLogo(height: 40, compact: true),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PickleballLogo), findsNWidgets(3));
      expect(find.byType(Image), findsNWidgets(3));
      expect(find.text('PickleTrack'), findsOneWidget); // From compact logo
    });
  });
}
