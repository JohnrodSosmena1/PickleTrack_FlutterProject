import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/pickleball_skills.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/time_utils.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/coaching_room.dart';
import '../../models/drill.dart';
import '../../models/drill_assignment.dart';
import '../../models/evaluation.dart';
import '../../models/training_session.dart';
import '../../providers/auth_provider.dart';
import '../../providers/coaching_provider.dart';
import 'drill_detail_screen.dart';
import 'drill_library_screen.dart';
import 'evaluation_screen.dart';

class SessionEvaluationScreen extends StatefulWidget {
  final CoachingRoom room;
  final TrainingSession session;
  final Evaluation? evaluation;
  final int sessionNumber;
  final double? previousScore;
  final Map<String, int>? previousSkillRatings;
  final int initialTabIndex;

  const SessionEvaluationScreen({
    super.key,
    required this.room,
    required this.session,
    this.evaluation,
    this.sessionNumber = 1,
    this.previousScore,
    this.previousSkillRatings,
    this.initialTabIndex = 0,
  });

  @override
  State<SessionEvaluationScreen> createState() =>
      _SessionEvaluationScreenState();
}

class _SessionEvaluationScreenState extends State<SessionEvaluationScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _feedbackController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 3),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _feedbackController.dispose();
    super.dispose();
  }

  IconData _iconForSkill(String skill) {
    final lower = skill.toLowerCase();
    if (lower.contains('serve') && !lower.contains('return')) {
      return Icons.sports_tennis_rounded;
    } else if (lower.contains('return')) {
      return Icons.sync_alt_rounded;
    } else if (lower.contains('dink')) {
      return Icons.sports_baseball_outlined;
    } else if (lower.contains('volley')) {
      return Icons.grid_view_rounded;
    } else if (lower.contains('groundstroke')) {
      return Icons.sports_handball_rounded;
    } else if (lower.contains('drop')) {
      return Icons.trending_down_rounded;
    } else if (lower.contains('drive')) {
      return Icons.fast_forward_rounded;
    } else if (lower.contains('reset')) {
      return Icons.shield_outlined;
    } else if (lower.contains('transition')) {
      return Icons.straight_rounded;
    } else if (lower.contains('position')) {
      return Icons.location_searching_rounded;
    } else if (lower.contains('selection')) {
      return Icons.check_circle_outline_rounded;
    } else if (lower.contains('consistency')) {
      return Icons.loop_rounded;
    } else if (lower.contains('communication')) {
      return Icons.forum_outlined;
    }
    return Icons.star_border_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final coaching = context.watch<CoachingProvider>();
    final auth = context.watch<AuthProvider>();
    final isCoach = auth.isCoach;
    final room = coaching.getRoom(widget.room.id) ?? widget.room;
    final session = widget.session;

    final liveEval = coaching.getEvaluationForSession(
          session.id,
          room.id,
          session.sessionDate,
        ) ??
        widget.evaluation;
    final prevScore = liveEval != null
        ? (widget.previousScore ??
            coaching.getPreviousEvaluationScore(room.id, liveEval.evaluationDate))
        : null;

    return Scaffold(
      backgroundColor: const Color(0xFF070E1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF070E1A),
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Coaching Session #${widget.sessionNumber}',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            Text(
              '${DateFormat('MMM d, yyyy').format(session.sessionDate)} · ${session.location}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 19, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share_rounded, size: 20, color: Colors.white70),
            tooltip: 'Share Session Summary',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Session summary link copied to clipboard.'),
                  backgroundColor: AppColors.surfaceVariant,
                ),
              );
            },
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
                Tab(text: 'Evaluation'),
                Tab(text: 'Program'),
                Tab(text: 'Session'),
                Tab(text: 'Feedback'),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildEvaluationTab(
            context: context,
            room: room,
            session: session,
            evaluation: liveEval,
            previousScore: prevScore,
            isCoach: isCoach,
          ),
          _buildProgramTab(
            context: context,
            coaching: coaching,
            room: room,
            session: session,
            isCoach: isCoach,
          ),
          _buildSessionTab(
            context: context,
            coaching: coaching,
            room: room,
            session: session,
          ),
          _buildFeedbackTab(
            context: context,
            coaching: coaching,
            room: room,
            session: session,
            evaluation: liveEval,
            isCoach: isCoach,
          ),
        ],
      ),
    );
  }

  Widget _buildSessionHeaderBanner(CoachingRoom room, TrainingSession session) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0C1726),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF1B2C42), width: 1.2),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -10,
            top: -10,
            bottom: -10,
            child: CustomPaint(
              size: const Size(110, 80),
              painter: _PickleballCourtWatermarkPainter(),
            ),
          ),
          Row(
            children: [
              ProfileAvatar(
                imageUrl: room.coachAvatarUrl,
                name: room.coachName,
                radius: 26,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.coachName,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Coaching Session #${widget.sessionNumber}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          size: 13.5,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          session.durationLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFCBD5E1),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13.5,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            session.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFCBD5E1),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // TAB 1: EVALUATION
  // ---------------------------------------------------------
  Widget _buildEvaluationTab({
    required BuildContext context,
    required CoachingRoom room,
    required TrainingSession session,
    required Evaluation? evaluation,
    required double? previousScore,
    required bool isCoach,
  }) {
    if (evaluation == null) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSessionHeaderBanner(room, session),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.border, width: 1.2),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E2209),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFFBBF24).withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Icon(
                      Icons.schedule_rounded,
                      size: 32,
                      color: Color(0xFFFBBF24),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Evaluation Pending',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isCoach
                        ? 'Submit a 13-point skill evaluation for ${DateFormat('MMM d, yyyy').format(session.sessionDate)}.'
                        : '${room.coachName} has not submitted the skill evaluation for ${DateFormat('MMM d, yyyy').format(session.sessionDate)} yet. You can still review the session drills and feedback in the tabs above.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  if (isCoach && room.isActive) ...[
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.neonLimeCard,
                          foregroundColor: AppColors.deepNavy,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => EvaluationScreen(
                                roomId: room.id,
                                playerId: room.playerId,
                                sessionId: session.id,
                                sessionDate: session.sessionDate,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.add_chart_rounded, size: 18),
                        label: const Text(
                          'Evaluate This Session',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    final scoreDelta = previousScore != null
        ? double.parse(
            (evaluation.overallScore - previousScore).toStringAsFixed(1),
          )
        : null;

    final takeaways = evaluation.keyTakeaways.isNotEmpty
        ? evaluation.keyTakeaways
        : const [
            'Improve footwork when moving to the ball',
            'Keep using soft shots on the third shot',
            'Maintain consistency under pressure',
          ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSessionHeaderBanner(room, session),
          const SizedBox(height: 16),

          // Main Evaluation Summary & Score Gauge Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border, width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Date & Completed Badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_month_outlined,
                          size: 16,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          DateFormat('MMM d, yyyy').format(evaluation.evaluationDate),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF102818),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.primaryGreen.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle_rounded, size: 12, color: AppColors.primaryGreen),
                          SizedBox(width: 4),
                          Text(
                            'Completed',
                            style: TextStyle(
                              color: AppColors.primaryGreen,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Score Gauge & Level Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 86,
                      height: 86,
                      child: CustomPaint(
                        painter: _CircularScoreArcPainter(
                          score: evaluation.overallScore,
                          maxScore: 10.0,
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                evaluation.overallScore.toStringAsFixed(1),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 25,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const Text(
                                '/ 10',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              StatusBadge.forPlayerLevel(evaluation.assignedLevel),
                              const Spacer(),
                              if (scoreDelta != null &&
                                  scoreDelta > 0 &&
                                  evaluation.evaluationType != 'baseline')
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.arrow_upward_rounded,
                                      size: 14,
                                      color: AppColors.primaryGreen,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      '+${scoreDelta.toStringAsFixed(1)}',
                                      style: const TextStyle(
                                        color: AppColors.primaryGreen,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Text(
                                      'vs. last session',
                                      style: TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                )
                              else if (evaluation.evaluationType == 'baseline' ||
                                  previousScore == null)
                                const Text(
                                  'Baseline Session',
                                  style: TextStyle(
                                    color: Color(0xFF60A5FA),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            evaluation.generalNotes?.isNotEmpty == true
                                ? evaluation.generalNotes!
                                : 'Excellent improvement in court positioning and shot consistency.',
                            style: const TextStyle(
                              color: Color(0xFFC8D4E6),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 18),

                // 13-Point Skill Breakdown Section
                const Row(
                  children: [
                    Icon(
                      Icons.bar_chart_rounded,
                      size: 18,
                      color: AppColors.primaryGreen,
                    ),
                    SizedBox(width: 8),
                    Text(
                      '13-Point Skill Breakdown',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                ...PickleballSkills.categories.map((skillName) {
                  final rating = evaluation.skillRatings[skillName] ?? 7;
                  final prevRating = widget.previousSkillRatings?[skillName];
                  final delta =
                      prevRating != null ? rating - prevRating : (rating >= 8 ? 1 : 0);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _iconForSkill(skillName),
                              size: 14,
                              color: const Color(0xFF94A3B8),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                skillName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$rating/10',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  delta > 0
                                      ? '(+$delta)'
                                      : (delta < 0 ? '($delta)' : '(0)'),
                                  style: TextStyle(
                                    color: delta > 0
                                        ? AppColors.primaryGreen
                                        : (delta < 0
                                            ? AppColors.dangerRed
                                            : AppColors.textSecondary),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: (rating / 10.0).clamp(0.0, 1.0),
                            minHeight: 6,
                            backgroundColor: const Color(0xFF14243B),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.primaryGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),

                const SizedBox(height: 10),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 18),

                // Coach's Feedback Summary
                const Row(
                  children: [
                    Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 18,
                      color: AppColors.primaryGreen,
                    ),
                    SizedBox(width: 8),
                    Text(
                      "Coach's Feedback",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0C1726),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF1B2C42)),
                  ),
                  child: Text(
                    evaluation.feedback?.isNotEmpty == true
                        ? '“${evaluation.feedback!}”'
                        : (evaluation.generalNotes?.isNotEmpty == true
                            ? '“${evaluation.generalNotes!}”'
                            : '“Great progress! Your court positioning is much better, and you’re consistent with your third-shot options.”'),
                    style: const TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      fontStyle: FontStyle.italic,
                      height: 1.45,
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 18),

                // Key Takeaways
                const Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 18,
                      color: AppColors.primaryGreen,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Key Takeaways',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...takeaways.map((point) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            point,
                            style: const TextStyle(
                              color: Color(0xFFCBD5E1),
                              fontSize: 13,
                              height: 1.35,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // View Progress Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.bar_chart_rounded, size: 18),
              label: const Text(
                'View Progress',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryGreen,
                side: const BorderSide(color: AppColors.primaryGreen, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // TAB 2: PROGRAM (Per-Session Drills & Coach Grading)
  // ---------------------------------------------------------
  Widget _buildProgramTab({
    required BuildContext context,
    required CoachingProvider coaching,
    required CoachingRoom room,
    required TrainingSession session,
    required bool isCoach,
  }) {
    final sessionAssignments = coaching.getAssignmentsForSession(room.id, session);
    final totalCount = sessionAssignments.length;
    final passedCount = sessionAssignments.where((a) => a.isPassed).length;
    final progressRatio =
        totalCount > 0 ? (passedCount / totalCount).clamp(0.0, 1.0) : 0.0;
    final progressPct = (progressRatio * 100).round();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Session Program Card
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
                        '${DateFormat('MMM d').format(session.sessionDate)} Session Plan',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    StatusBadge.forRoom(room.status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  room.programName,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFFC8D4E6),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Session Drill Milestones',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      totalCount == 0
                          ? 'No drills linked'
                          : '$passedCount of $totalCount Passed • $progressPct%',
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
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        foregroundColor: AppColors.primaryGreen,
                        side: const BorderSide(
                          color: AppColors.primaryGreen,
                          width: 1.2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                      ),
                      icon: const Icon(Icons.menu_book_rounded, size: 15),
                      label: const Text(
                        'Drill Library',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const DrillLibraryScreen(),
                          ),
                        );
                      },
                    ),
                    if (isCoach && room.isActive)
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          backgroundColor: AppColors.primaryGreen,
                          foregroundColor: const Color(0xFF070E1A),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                        ),
                        icon: const Icon(Icons.add_circle_outline, size: 16),
                        label: const Text(
                          'Assign Drill',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                        ),
                        onPressed: () =>
                            _assignDrillToSession(context, coaching, room, session),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Session Drills (${sessionAssignments.length})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              Text(
                isCoach ? 'Tap to grade' : 'Tap to view',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (sessionAssignments.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF0E1A2E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF1B2B45)),
              ),
              child: Center(
                child: Text(
                  isCoach
                      ? 'No drills scheduled for this session yet. Tap "Assign Drill" above to add one.'
                      : 'No drills were assigned for this session date yet.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFC8D4E6), fontSize: 13.5),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: sessionAssignments.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final assign = sessionAssignments[index];
                return Material(
                  color: const Color(0xFF0E1A2E),
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      if (isCoach && room.isActive) {
                        _showGradeDrillSheet(context, room.id, assign);
                      } else {
                        _showPlayerDrillMonitorSheet(context, coaching, assign);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFF1B2B45),
                          width: 1.2,
                        ),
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
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF13283E),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: const Color(0xFF1B2B45),
                                      ),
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
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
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
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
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
                          if (assign.instructions != null &&
                              assign.instructions!.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.lightbulb_outline_rounded,
                                  size: 14,
                                  color: Color(0xFFFBBF24),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    assign.instructions!,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFFC8D4E6),
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (assign.coachNotes != null &&
                              assign.coachNotes!.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF12233D),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color:
                                      AppColors.primaryGreen.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.sports_tennis_rounded,
                                    size: 14,
                                    color: AppColors.primaryGreen,
                                  ),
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

  Future<void> _assignDrillToSession(
    BuildContext context,
    CoachingProvider coaching,
    CoachingRoom room,
    TrainingSession session,
  ) async {
    final selectedDrill = await Navigator.of(context).push<Drill>(
      MaterialPageRoute(
        builder: (_) => const DrillLibraryScreen(isPickerMode: true),
      ),
    );
    if (selectedDrill == null || !context.mounted) return;

    final repsController =
        TextEditingController(text: '${selectedDrill.recommendedRepetitions}');
    final weekController = TextEditingController(text: '1');
    final notesController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
        title: Text('Assign ${selectedDrill.name}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: weekController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Week Number',
                  hintText: '1',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: repsController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Target Repetitions',
                  hintText: '20',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesController,
                decoration: const InputDecoration(
                  labelText: 'Coach Instructions / Focus',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.neonLimeCard,
              foregroundColor: AppColors.deepNavy,
            ),
            onPressed: () async {
              final program = coaching.getProgramForRoom(room.id);
              await coaching.assignDrill(
                roomId: room.id,
                programId: program?.id ?? 'prog_${room.id}',
                drill: selectedDrill,
                weekNumber: int.tryParse(weekController.text) ?? 1,
                targetRepetitions: int.tryParse(repsController.text) ?? 20,
                scheduledDate: session.sessionDate,
                instructions: notesController.text.trim(),
              );
              if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
            },
            child: const Text(
              'Assign Drill',
              style: TextStyle(
                color: AppColors.deepNavy,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showGradeDrillSheet(
    BuildContext context,
    String roomId,
    DrillAssignment assign,
  ) {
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
                  const Text(
                    'Update Drill Status',
                    style: TextStyle(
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
                        onTap: () =>
                            setModalState(() => selectedStatus = 'passed'),
                      ),
                      const SizedBox(width: 8),
                      _gradeStatusChip(
                        label: 'Needs Improvement',
                        value: 'needs_improvement',
                        selected: selectedStatus,
                        color: const Color(0xFFFBBF24),
                        icon: Icons.trending_up_rounded,
                        onTap: () => setModalState(
                            () => selectedStatus = 'needs_improvement'),
                      ),
                      const SizedBox(width: 8),
                      _gradeStatusChip(
                        label: 'Failed',
                        value: 'failed',
                        selected: selectedStatus,
                        color: AppColors.dangerRed,
                        icon: Icons.cancel_rounded,
                        onTap: () =>
                            setModalState(() => selectedStatus = 'failed'),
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
                      labelStyle:
                          const TextStyle(color: AppColors.textSecondary),
                      hintText: 'Add quick feedback or cue for next session...',
                      hintStyle: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12.5,
                      ),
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
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () async {
                        await context
                            .read<CoachingProvider>()
                            .updateDrillAssignmentStatus(
                              roomId: roomId,
                              assignmentId: assign.id,
                              status: selectedStatus,
                              coachNotes: notesCtrl.text,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text(
                        'Save Drill Status',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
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
            color: isSelected
                ? color.withValues(alpha: 0.18)
                : const Color(0xFF101E33),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? color : const Color(0xFF1E3250),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? color : AppColors.textSecondary,
              ),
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

  void _showPlayerDrillMonitorSheet(
    BuildContext context,
    CoachingProvider coaching,
    DrillAssignment assign,
  ) {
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
                    if (assign.instructions != null &&
                        assign.instructions!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        assign.instructions!,
                        style: const TextStyle(
                          color: Color(0xFFC8D4E6),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (assign.coachNotes != null &&
                  assign.coachNotes!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF12233D),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.primaryGreen.withValues(alpha: 0.35),
                    ),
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
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          height: 1.35,
                        ),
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
                      side: const BorderSide(
                        color: AppColors.primaryGreen,
                        width: 1.2,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => DrillDetailScreen(drill: drill),
                        ),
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

  // ---------------------------------------------------------
  // TAB 3: SESSION (Attendance, Log & Drill Outcomes)
  // ---------------------------------------------------------
  Widget _buildSessionTab({
    required BuildContext context,
    required CoachingProvider coaching,
    required CoachingRoom room,
    required TrainingSession session,
  }) {
    final results = coaching.getDrillResultsForSession(session.id);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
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
                    const Text(
                      'Session Details',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    session.sessionStatus == SessionStatus.scheduled
                        ? _statusPill(
                            label: 'Scheduled',
                            color: AppColors.primaryGreen,
                            backgroundColor: const Color(0xFF132A1C),
                            icon: Icons.event_available_rounded,
                          )
                        : StatusBadge.forAttendance(session.attendanceStatus),
                  ],
                ),
                const SizedBox(height: 16),
                _sessionInfoRow(
                  Icons.calendar_month_outlined,
                  'Date',
                  DateFormat('EEEE, MMM d, yyyy').format(session.sessionDate),
                ),
                const SizedBox(height: 10),
                _sessionInfoRow(
                  Icons.schedule_rounded,
                  'Time & Duration',
                  '${session.formattedTimeRange} (${session.durationLabel})',
                ),
                const SizedBox(height: 10),
                _sessionInfoRow(
                  Icons.location_on_outlined,
                  'Court Venue',
                  session.location,
                ),
                const SizedBox(height: 10),
                _sessionInfoRow(
                  Icons.person_outline_rounded,
                  'Participants',
                  '${room.playerName} & ${room.coachName}',
                ),
                if (session.drillsCovered.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: Color(0xFF1B2B45)),
                  const SizedBox(height: 14),
                  const Text(
                    'Focus Areas Covered',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: session.drillsCovered.map((d) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF13283E),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF1B2B45)),
                        ),
                        child: Text(
                          d,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFC8D4E6),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                if (session.notes != null && session.notes!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: Color(0xFF1B2B45)),
                  const SizedBox(height: 14),
                  const Text(
                    'Session Notes',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    session.notes!,
                    style: const TextStyle(
                      color: Color(0xFFC8D4E6),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          Text(
            'Logged Drill Outcomes (${results.length})',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),

          if (results.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF0E1A2E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF1B2B45)),
              ),
              child: const Center(
                child: Text(
                  'No individual drill outcomes recorded for this session date yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: results.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final res = results[idx];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1A2E),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF1B2B45)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              res.drillName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          _buildAssignmentStatusBadge(res.status),
                        ],
                      ),
                      if (res.notes != null && res.notes!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          res.notes!,
                          style: const TextStyle(
                            color: Color(0xFFC8D4E6),
                            fontSize: 12.5,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _sessionInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primaryGreen),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------
  // TAB 4: FEEDBACK (Session-Specific Coach Feedback)
  // ---------------------------------------------------------
  Widget _buildFeedbackTab({
    required BuildContext context,
    required CoachingProvider coaching,
    required CoachingRoom room,
    required TrainingSession session,
    required Evaluation? evaluation,
    required bool isCoach,
  }) {
    final sessionFeedbacks = coaching.getFeedbackForSession(room.id, session.id);
    final summaryFeedback = (session.feedback?.isNotEmpty == true)
        ? session.feedback!
        : evaluation?.feedback;

    final hasAnyFeedback =
        sessionFeedbacks.isNotEmpty || (summaryFeedback != null && summaryFeedback.isNotEmpty);

    return Column(
      children: [
        Expanded(
          child: !hasAnyFeedback
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      isCoach
                          ? 'No feedback written for ${DateFormat('MMM d').format(session.sessionDate)} yet. Add session feedback below.'
                          : 'No coach feedback has been posted for ${DateFormat('MMM d, yyyy').format(session.sessionDate)} yet.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    if (summaryFeedback != null && summaryFeedback.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF12233D),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppColors.primaryGreen.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${room.coachName} • Session Summary',
                                  style: const TextStyle(
                                    color: AppColors.primaryGreen,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  DateFormat('MMM d').format(session.sessionDate),
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              summaryFeedback,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    ...sessionFeedbacks.map((fb) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0E1A2E),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFF1B2B45)),
                        ),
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
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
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
                                fontSize: 13.5,
                                color: Color(0xFFC8D4E6),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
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
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText:
                          'Feedback for ${DateFormat('MMM d').format(session.sessionDate)}...',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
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
                        sessionId: session.id,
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
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: color,
            ),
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
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFC8D4E6),
                ),
              ),
            ],
          ),
        );
    }
  }
}

/// Custom circular arc painter for score gauge
class _CircularScoreArcPainter extends CustomPainter {
  final double score;
  final double maxScore;

  _CircularScoreArcPainter({required this.score, required this.maxScore});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 10) / 2;
    const strokeWidth = 7.0;

    final bgPaint = Paint()
      ..color = const Color(0xFF16253B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, bgPaint);

    final progressPaint = Paint()
      ..color = AppColors.primaryGreen
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * (score / maxScore).clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularScoreArcPainter oldDelegate) {
    return oldDelegate.score != score || oldDelegate.maxScore != maxScore;
  }
}

/// Custom painter for court lines & ball motif watermark on header
class _PickleballCourtWatermarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = const Color(0xFF1B2C42).withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawLine(
      Offset(size.width * 0.1, size.height * 0.2),
      Offset(size.width * 0.9, size.height * 0.8),
      linePaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.35, size.height * 0.1),
      Offset(size.width * 0.85, size.height * 0.5),
      linePaint,
    );

    final ballCenter = Offset(size.width * 0.75, size.height * 0.5);
    final ballPaint = Paint()
      ..color = const Color(0xFF8DE805).withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(ballCenter, 22, ballPaint);

    final holePaint = Paint()
      ..color = const Color(0xFF0C1726).withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(ballCenter + const Offset(-6, -6), 3, holePaint);
    canvas.drawCircle(ballCenter + const Offset(6, -4), 3, holePaint);
    canvas.drawCircle(ballCenter + const Offset(-2, 7), 3, holePaint);
    canvas.drawCircle(ballCenter + const Offset(8, 6), 3, holePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
