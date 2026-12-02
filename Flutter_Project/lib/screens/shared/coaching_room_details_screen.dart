import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/time_utils.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/coaching_room.dart';
import '../../models/drill_assignment.dart';
import '../../providers/coaching_provider.dart';
import '../../providers/auth_provider.dart';
import 'evaluation_screen.dart';
import 'session_evaluation_screen.dart';
import 'training_program_screen.dart';
import 'session_results_screen.dart';
import '../coach/record_session_screen.dart';
import 'drill_detail_screen.dart';
import 'drill_library_screen.dart';
import '../../core/constants/app_constants.dart';

class CoachingRoomDetailsScreen extends StatefulWidget {
  final String roomId;

  const CoachingRoomDetailsScreen({super.key, required this.roomId});

  @override
  State<CoachingRoomDetailsScreen> createState() => _CoachingRoomDetailsScreenState();
}

class _CoachingRoomDetailsScreenState extends State<CoachingRoomDetailsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _feedbackController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _feedbackController.dispose();
    super.dispose();
  }

  Future<void> _handleEndProgram(CoachingRoom room) async {
    final notesController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text('End Coaching Program?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This will mark the coaching room as completed and archive all records. The history and evaluations will remain viewable in read-only mode.',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: notesController,
              decoration: const InputDecoration(
                labelText: 'Final Completion Notes',
                hintText: 'e.g. Player showed strong progress on 3rd shot drop.',
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.neonLimeCard,
              foregroundColor: AppColors.deepNavy,
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
            ),
            child: const Text('Complete & Archive'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final coaching = context.read<CoachingProvider>();
      await coaching.endCoachingProgram(room.id, notesController.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Coaching Room completed and archived.'),
            backgroundColor: AppColors.primaryGreen,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final coaching = context.watch<CoachingProvider>();
    final auth = context.watch<AuthProvider>();
    final isCoach = auth.isCoach;

    final room = coaching.getRoom(widget.roomId);
    if (room == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF070E1A),
        appBar: AppBar(
          backgroundColor: const Color(0xFF070E1A),
          foregroundColor: Colors.white,
          title: const Text('Coaching Room'),
        ),
        body: const Center(
          child: Text(
            'Coaching room not found or no longer active.',
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF070E1A),
      appBar: AppBar(
        title: Text(
          '${room.playerName} x ${room.coachName}',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: StatusBadge.forRoom(room.status)),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
            ),
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: AppColors.primaryGreen,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primaryGreen,
              indicatorWeight: 3,
              labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              tabs: const [
                Tab(text: 'Overview'),
                Tab(text: 'Program'),
                Tab(text: 'Sessions'),
                Tab(text: 'Feedback'),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(room, coaching, isCoach),
          _buildProgramTab(room, coaching, isCoach),
          _buildSessionsTab(room, coaching, isCoach),
          _buildFeedbackTab(room, coaching, isCoach),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // OVERVIEW TAB (Image 2: Per-Session Evaluation History)
  // ---------------------------------------------------------
  Widget _buildOverviewTab(CoachingRoom room, CoachingProvider coaching, bool isCoach) {
    final sessions = [...coaching.getSessionsForRoom(room.id)]
      ..sort((a, b) => b.sessionDate.compareTo(a.sessionDate));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Program Header Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                ProfileAvatar(
                  name: isCoach ? room.playerName : room.coachName,
                  imageUrl: isCoach ? room.playerAvatarUrl : room.coachAvatarUrl,
                  radius: 26,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        room.programName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${DateFormatter.formatShort(room.startDate)} – ${DateFormatter.formatShort(room.plannedEndDate)}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Frequency: ${room.trainingFrequency}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.primaryGreenDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 2. Evaluation History Header (Image 2 Approach)
          Row(
            children: [
              const Icon(
                Icons.bar_chart_rounded,
                color: AppColors.primaryGreen,
                size: 22,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Evaluation History',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'View all your past session evaluations',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isCoach && room.isActive)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primaryGreen,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                  icon: const Icon(Icons.add_chart_rounded, size: 16),
                  label: const Text(
                    '+ Evaluate',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EvaluationScreen(
                          roomId: room.id,
                          playerId: room.playerId,
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),

          // 3. Per-Session Evaluation Cards
          if (sessions.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF0C1726),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF1B2C42)),
              ),
              child: const Center(
                child: Column(
                  children: [
                    Icon(Icons.event_note_rounded, size: 36, color: Color(0xFF94A3B8)),
                    SizedBox(height: 10),
                    Text(
                      'No sessions recorded yet.',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Evaluations will appear here after each training session date.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            )
          else
            ...List.generate(sessions.length, (index) {
              final session = sessions[index];
              final eval = coaching.getEvaluationForSession(
                session.id,
                room.id,
                session.sessionDate,
              );
              final sessionNumber = sessions.length - index;
              final prevScore = eval != null
                  ? coaching.getPreviousEvaluationScore(room.id, eval.evaluationDate)
                  : null;
              final isImproved = prevScore != null && eval != null && eval.overallScore > prevScore;
              final isBaseline = eval?.evaluationType == 'baseline' ||
                  (eval != null && prevScore == null && eval.evaluationType != 'progress');
              final isHighlighted = index == 0 && eval != null;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      if (eval != null) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SessionEvaluationScreen(
                              room: room,
                              session: session,
                              evaluation: eval,
                              sessionNumber: sessionNumber,
                              previousScore: prevScore,
                            ),
                          ),
                        );
                      } else if (isCoach && room.isActive) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => EvaluationScreen(
                              roomId: room.id,
                              playerId: room.playerId,
                            ),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Evaluation for ${DateFormat('MMM d').format(session.sessionDate)} has not been submitted by ${room.coachName} yet.',
                            ),
                            backgroundColor: AppColors.surfaceVariant,
                          ),
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0C1726),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isHighlighted
                              ? AppColors.primaryGreen
                              : const Color(0xFF1B2C42),
                          width: isHighlighted ? 1.5 : 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          // Left Column: Date, Duration, Location
                          Expanded(
                            flex: 5,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.calendar_month_outlined,
                                      size: 14,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      DateFormat('MMM d, yyyy').format(session.sessionDate),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.access_time_rounded,
                                      size: 14,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      session.durationLabel,
                                      style: const TextStyle(
                                        color: Color(0xFF94A3B8),
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on_outlined,
                                      size: 14,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        session.location,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFF94A3B8),
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          // Vertical Divider
                          Container(
                            width: 1.2,
                            height: 56,
                            margin: const EdgeInsets.symmetric(horizontal: 12),
                            color: const Color(0xFF1B2C42),
                          ),

                          // Right Column: Score & Level OR Evaluation Pending
                          Expanded(
                            flex: 5,
                            child: eval != null
                                ? Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.baseline,
                                              textBaseline: TextBaseline.alphabetic,
                                              children: [
                                                Text(
                                                  eval.overallScore.toStringAsFixed(1),
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 20,
                                                    fontWeight: FontWeight.w900,
                                                    letterSpacing: -0.5,
                                                  ),
                                                ),
                                                const Text(
                                                  ' / 10',
                                                  style: TextStyle(
                                                    color: AppColors.textSecondary,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 3),
                                            if (isImproved)
                                              const Row(
                                                children: [
                                                  Text(
                                                    'Improved',
                                                    style: TextStyle(
                                                      color: AppColors.primaryGreen,
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.w800,
                                                    ),
                                                  ),
                                                  SizedBox(width: 2),
                                                  Icon(
                                                    Icons.arrow_upward_rounded,
                                                    size: 13,
                                                    color: AppColors.primaryGreen,
                                                  ),
                                                ],
                                              )
                                            else if (isBaseline)
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 1.5,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFF1E3A8A)
                                                      .withValues(alpha: 0.35),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: const Text(
                                                  'Baseline',
                                                  style: TextStyle(
                                                    color: Color(0xFF60A5FA),
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              )
                                            else
                                              const Text(
                                                'Maintained',
                                                style: TextStyle(
                                                  color: Color(0xFF64748B),
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            const SizedBox(height: 2),
                                            Text(
                                              eval.assignedLevel.name.substring(0, 1).toUpperCase() +
                                                  eval.assignedLevel.name.substring(1),
                                              style: const TextStyle(
                                                color: Color(0xFF64748B),
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        color: AppColors.textSecondary,
                                        size: 20,
                                      ),
                                    ],
                                  )
                                : Row(
                                    children: [
                                      const Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Icon(
                                                  Icons.schedule_rounded,
                                                  size: 13,
                                                  color: Color(0xFFF59E0B),
                                                ),
                                                SizedBox(width: 4),
                                                Expanded(
                                                  child: Text(
                                                    'Evaluation Pending',
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      color: Color(0xFFF59E0B),
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.w800,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            SizedBox(height: 4),
                                            Text(
                                              '—',
                                              style: TextStyle(
                                                color: AppColors.textSecondary,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        color: AppColors.textSecondary,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          const SizedBox(height: 20),

          // Actions
          if (room.isActive && isCoach) ...[
            CustomButton(
              text: 'Record Court Session',
              icon: Icons.sports_tennis_rounded,
              borderRadius: 30,
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => RecordSessionScreen(roomId: room.id, playerId: room.playerId),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            CustomButton(
              text: 'End Coaching Program',
              icon: Icons.check_circle_outline,
              isOutlined: true,
              backgroundColor: AppColors.dangerRed,
              textColor: AppColors.dangerRed,
              borderRadius: 30,
              onPressed: () => _handleEndProgram(room),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // PROGRAM TAB
  // ---------------------------------------------------------
  Widget _buildProgramTab(CoachingRoom room, CoachingProvider coaching, bool isCoach) {
    final program = coaching.getProgramForRoom(room.id);
    final assignments = coaching.getAssignmentsForRoom(room.id);
    final totalCount = assignments.length;
    final passedCount = assignments.where((a) => a.isPassed).length;
    final progressRatio = totalCount > 0 ? (passedCount / totalCount).clamp(0.0, 1.0) : 0.0;
    final progressPercent = (progressRatio * 100).round();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Program Header & Milestone Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF0E1A2E),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF1B2B45), width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        program?.name ?? room.programName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    StatusBadge.forRoom(room.status),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  program?.description ??
                      'Personalized pickleball training focused on third-shot execution, soft game control, and court positioning.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFFC8D4E6),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),

                // Duration & Frequency Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.calendar_month_outlined, size: 14, color: Color(0xFFC8D4E6)),
                        const SizedBox(width: 6),
                        Text(
                          '${DateFormatter.formatShort(room.startDate)} – ${DateFormatter.formatShort(room.plannedEndDate)}',
                          style: const TextStyle(fontSize: 12, color: Color(0xFFC8D4E6), fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF13283E),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF1B2B45)),
                      ),
                      child: Text(
                        room.trainingFrequency,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Curriculum Progress Bar (Dynamic)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Curriculum Milestones',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      totalCount == 0
                          ? 'No drills yet'
                          : '$passedCount of $totalCount Passed • $progressPercent%',
                      style: const TextStyle(
                        color: AppColors.primaryGreen,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progressRatio,
                    minHeight: 8,
                    backgroundColor: const Color(0xFF16253B),
                    color: AppColors.primaryGreen,
                  ),
                ),
                const SizedBox(height: 14),

                // Focus Goals Tags
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (room.mainGoal.isNotEmpty) _buildGoalTag('🎯 ${room.mainGoal}'),
                    for (final g in room.secondaryGoals) _buildGoalTag('⚡ $g'),
                  ],
                ),
                const SizedBox(height: 18),

                // Action Buttons Row (Assign Drill strictly for Coach)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        foregroundColor: AppColors.primaryGreen,
                        side: const BorderSide(color: AppColors.primaryGreen, width: 1.2),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      ),
                      icon: const Icon(Icons.menu_book_rounded, size: 15),
                      label: const Text(
                        'Drill Library',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const DrillLibraryScreen()),
                        );
                      },
                    ),
                    if (isCoach && room.isActive)
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          backgroundColor: AppColors.primaryGreen,
                          foregroundColor: const Color(0xFF070E1A),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        ),
                        icon: const Icon(Icons.add_circle_outline, size: 16),
                        label: const Text(
                          'Assign Drill',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => TrainingProgramScreen(roomId: room.id),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Assigned Drills Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Curriculum & Drill Assignments (${assignments.length})',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
                ),
              ),
              Text(
                isCoach ? 'Tap to grade' : 'Tap to view',
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (assignments.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF0E1A2E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF1B2B45)),
              ),
              child: const Center(
                child: Text(
                  'No drills assigned to this program yet.',
                  style: TextStyle(color: Color(0xFFC8D4E6), fontSize: 14),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: assignments.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final assign = assignments[index];
                return Material(
                  color: const Color(0xFF0E1A2E),
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      if (isCoach && room.isActive) {
                        _showGradeDrillSheet(room.id, assign);
                      } else {
                        _showPlayerDrillMonitorSheet(coaching, assign);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFF1B2B45), width: 1.2),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF13283E),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: const Color(0xFF1B2B45)),
                                    ),
                                    child: Text(
                                      'Week ${assign.weekNumber}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF60A5FA),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF12233D),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      assign.drillCategory,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFFC8D4E6),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              _buildAssignmentStatusBadge(assign.status),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            assign.drillName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Target Repetitions & Action Hint
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF13283E),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '🎯 Target: ${assign.targetRepetitions} reps',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                isCoach && room.isActive
                                    ? Icons.edit_note_rounded
                                    : Icons.chevron_right_rounded,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                          if (assign.instructions != null && assign.instructions!.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.lightbulb_outline_rounded, size: 14, color: Color(0xFFFBBF24)),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    assign.instructions!,
                                    style: const TextStyle(fontSize: 12, color: Color(0xFFC8D4E6), height: 1.35),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (assign.coachNotes != null && assign.coachNotes!.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF12233D),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.3)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.sports_tennis_rounded, size: 14, color: AppColors.primaryGreen),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Coach Note: ${assign.coachNotes}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  void _showGradeDrillSheet(String roomId, DrillAssignment assign) {
    String selectedStatus = (assign.status == 'passed' ||
            assign.status == 'completed' ||
            assign.status == 'needs_improvement' ||
            assign.status == 'failed')
        ? (assign.status == 'completed' ? 'passed' : assign.status)
        : 'passed';
    final notesCtrl = TextEditingController(text: assign.coachNotes ?? '');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0C1726),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2A3D58),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Update Drill Status',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    assign.drillName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Evaluation Status',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _gradeStatusChip(
                        label: 'Passed',
                        value: 'passed',
                        selected: selectedStatus,
                        color: AppColors.primaryGreen,
                        icon: Icons.check_circle_rounded,
                        onTap: () => setModalState(() => selectedStatus = 'passed'),
                      ),
                      const SizedBox(width: 8),
                      _gradeStatusChip(
                        label: 'Needs Improvement',
                        value: 'needs_improvement',
                        selected: selectedStatus,
                        color: const Color(0xFFFBBF24),
                        icon: Icons.trending_up_rounded,
                        onTap: () => setModalState(() => selectedStatus = 'needs_improvement'),
                      ),
                      const SizedBox(width: 8),
                      _gradeStatusChip(
                        label: 'Failed',
                        value: 'failed',
                        selected: selectedStatus,
                        color: AppColors.dangerRed,
                        icon: Icons.cancel_rounded,
                        onTap: () => setModalState(() => selectedStatus = 'failed'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    style: const TextStyle(color: Colors.white, fontSize: 13.5),
                    decoration: InputDecoration(
                      labelText: 'Coach Note (Optional)',
                      labelStyle: const TextStyle(color: AppColors.textSecondary),
                      hintText: 'Add quick feedback or cue for next session...',
                      hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 12.5),
                      filled: true,
                      fillColor: const Color(0xFF101E33),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF1E3250)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.neonLimeCard,
                        foregroundColor: AppColors.deepNavy,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () async {
                        await context.read<CoachingProvider>().updateDrillAssignmentStatus(
                              roomId: roomId,
                              assignmentId: assign.id,
                              status: selectedStatus,
                              coachNotes: notesCtrl.text,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text(
                        'Save Drill Status',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _gradeStatusChip({
    required String label,
    required String value,
    required String selected,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final isSelected = selected == value;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: isSelected ? color.withValues(alpha: 0.18) : const Color(0xFF101E33),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? color : const Color(0xFF1E3250),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, size: 18, color: isSelected ? color : AppColors.textSecondary),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isSelected ? color : const Color(0xFFC8D4E6),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPlayerDrillMonitorSheet(CoachingProvider coaching, DrillAssignment assign) {
    final drill = coaching.getDrill(assign.drillId);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0C1726),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2A3D58),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Week ${assign.weekNumber} • ${assign.drillCategory}',
                    style: const TextStyle(
                      color: Color(0xFF60A5FA),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  _buildAssignmentStatusBadge(assign.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                assign.drillName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E1A2E),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF1B2B45)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Target Volume: ${assign.targetRepetitions} reps',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (assign.instructions != null && assign.instructions!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        assign.instructions!,
                        style: const TextStyle(color: Color(0xFFC8D4E6), fontSize: 13, height: 1.4),
                      ),
                    ],
                  ],
                ),
              ),
              if (assign.coachNotes != null && assign.coachNotes!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF12233D),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Coach Feedback',
                        style: TextStyle(
                          color: AppColors.primaryGreen,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        assign.coachNotes!,
                        style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.35),
                      ),
                    ],
                  ),
                ),
              ],
              if (drill != null) ...[
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryGreen,
                      side: const BorderSide(color: AppColors.primaryGreen, width: 1.2),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => DrillDetailScreen(drill: drill)),
                      );
                    },
                    icon: const Icon(Icons.menu_book_rounded, size: 17),
                    label: const Text(
                      'View Step-by-Step Guide',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildGoalTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF12233D),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF1B2B45)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _statusPill({
    required String label,
    required Color color,
    required Color backgroundColor,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildAssignmentStatusBadge(String status) {
    switch (status) {
      case 'passed':
      case 'completed':
        return _statusPill(
          label: 'Passed',
          color: AppColors.primaryGreen,
          backgroundColor: const Color(0xFF132A1C),
          icon: Icons.check_circle_rounded,
        );
      case 'needs_improvement':
        return _statusPill(
          label: 'Needs Improvement',
          color: const Color(0xFFFBBF24),
          backgroundColor: const Color(0xFF2E2209),
          icon: Icons.trending_up_rounded,
        );
      case 'failed':
        return _statusPill(
          label: 'Failed',
          color: AppColors.dangerRed,
          backgroundColor: const Color(0xFF2E151B),
          icon: Icons.cancel_rounded,
        );
      case 'in_progress':
        return _statusPill(
          label: 'In Progress',
          color: const Color(0xFF60A5FA),
          backgroundColor: const Color(0xFF13283E),
          icon: Icons.timelapse_rounded,
        );
      default:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFF16253B),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF1B2B45)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.assignment_outlined, size: 12, color: Color(0xFFC8D4E6)),
              SizedBox(width: 4),
              Text(
                'Assigned',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFFC8D4E6)),
              ),
            ],
          ),
        );
    }
  }

  // ---------------------------------------------------------
  // SESSIONS TAB
  // ---------------------------------------------------------
  Widget _buildSessionsTab(CoachingRoom room, CoachingProvider coaching, bool isCoach) {
    final sessions = [...coaching.getSessionsForRoom(room.id)]
      ..sort((a, b) => a.canonicalStartDateTime.compareTo(b.canonicalStartDateTime));

    final completedSessions = sessions
        .where((s) => s.sessionStatus != SessionStatus.scheduled)
        .toList();
    final attendedCount = completedSessions
        .where((s) =>
            s.attendanceStatus == AttendanceStatus.present ||
            s.attendanceStatus == AttendanceStatus.late)
        .length;
    final attendanceText = completedSessions.isEmpty
        ? '—'
        : '${((attendedCount / completedSessions.length) * 100).round()}%';

    final allResults = coaching.getDrillResultsForRoom(room.id);
    final passedDrills = allResults.where((r) => r.status == 'passed').length;
    final passRateText = allResults.isEmpty
        ? '—'
        : '${((passedDrills / allResults.length) * 100).round()}%';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quick Session Metrics Header (Dynamic)
          Row(
            children: [
              _buildSessionMetricCard(
                icon: Icons.sports_tennis_rounded,
                value: '${sessions.length}',
                label: 'Total Sessions',
                color: AppColors.primaryGreen,
              ),
              const SizedBox(width: 10),
              _buildSessionMetricCard(
                icon: Icons.event_available_rounded,
                value: attendanceText,
                label: 'Attendance',
                color: const Color(0xFF60A5FA),
              ),
              const SizedBox(width: 10),
              _buildSessionMetricCard(
                icon: Icons.check_circle_outline_rounded,
                value: passRateText,
                label: 'Drill Pass Rate',
                color: const Color(0xFFFBBF24),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Action Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Court Sessions (${sessions.length})',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
              ),
              if (room.isActive && isCoach)
                ElevatedButton.icon(
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Record Session'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: const Color(0xFF070E1A),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => RecordSessionScreen(roomId: room.id, playerId: room.playerId),
                      ),
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),

          if (sessions.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF0E1A2E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF1B2B45)),
              ),
              child: const Center(
                child: Text(
                  'No court sessions logged for this program yet.',
                  style: TextStyle(color: Color(0xFFC8D4E6), fontSize: 14),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: sessions.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final session = sessions[index];
                final results = coaching.getDrillResultsForSession(session.id);

                return Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1A2E),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFF1B2B45), width: 1.2),
                  ),
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => SessionResultsScreen(
                            session: session,
                            drillResults: results,
                          ),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(18),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${DateFormatter.formatShort(session.canonicalStartDateTime)} • ${session.formattedTimeRange}',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              session.sessionStatus == SessionStatus.scheduled
                                  ? Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF132A1C),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'Scheduled',
                                        style: TextStyle(
                                          color: AppColors.primaryGreen,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    )
                                  : StatusBadge.forAttendance(session.attendanceStatus),
                            ],
                          ),
                          if (session.drillsCovered.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: session.drillsCovered.map((d) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF13283E),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    d,
                                    style: const TextStyle(fontSize: 11, color: Color(0xFFC8D4E6), fontWeight: FontWeight.w600),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                          if (results.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const Divider(height: 1, color: Color(0xFF1B2B45)),
                            const SizedBox(height: 10),
                            for (final res in results)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        res.drillName,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    _buildAssignmentStatusBadge(res.status),
                                  ],
                                ),
                              ),
                          ],
                          if (session.feedback != null && session.feedback!.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF12233D),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.25)),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.chat_bubble_outline_rounded, size: 14, color: AppColors.primaryGreen),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      session.feedback!,
                                      style: const TextStyle(fontSize: 12, color: Colors.white, height: 1.35),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                'View Detailed Breakdown',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                              SizedBox(width: 4),
                              Icon(Icons.arrow_forward_ios, size: 10, color: AppColors.primaryGreen),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildSessionMetricCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF0E1A2E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF1B2B45)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFFC8D4E6),
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // FEEDBACK TAB
  // ---------------------------------------------------------
  Widget _buildFeedbackTab(CoachingRoom room, CoachingProvider coaching, bool isCoach) {
    final feedbacks = coaching.getFeedbackForRoom(room.id);

    return Column(
      children: [
        Expanded(
          child: feedbacks.isEmpty
              ? const Center(
                  child: Text('No coach feedback messages yet.'),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: feedbacks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final fb = feedbacks[index];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  fb.coachName,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  DateFormatter.formatShort(fb.createdAt),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              fb.message,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textPrimary,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (isCoach && room.isActive)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _feedbackController,
                    decoration: const InputDecoration(
                      hintText: 'Write constructive feedback...',
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filled(
                  icon: const Icon(Icons.send_rounded, size: 20),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.neonLimeCard,
                    foregroundColor: AppColors.deepNavy,
                  ),
                  onPressed: () async {
                    if (_feedbackController.text.trim().isNotEmpty) {
                      await coaching.saveFeedback(
                        roomId: room.id,
                        playerId: room.playerId,
                        message: _feedbackController.text.trim(),
                      );
                      _feedbackController.clear();
                    }
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }
}
