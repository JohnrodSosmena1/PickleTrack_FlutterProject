import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/coaching_room.dart';
import '../../providers/auth_provider.dart';
import '../../providers/coaching_provider.dart';
import '../coach/record_session_screen.dart';
import 'drill_library_screen.dart';
import 'evaluation_screen.dart';
import 'room_chat_screen.dart';
import 'session_evaluation_screen.dart';
import 'training_program_screen.dart';

class CoachingRoomDetailsScreen extends StatefulWidget {
  final String roomId;

  const CoachingRoomDetailsScreen({super.key, required this.roomId});

  @override
  State<CoachingRoomDetailsScreen> createState() =>
      _CoachingRoomDetailsScreenState();
}

class _CoachingRoomDetailsScreenState extends State<CoachingRoomDetailsScreen> {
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
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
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

    final sessions = [...coaching.getSessionsForRoom(room.id)]
      ..sort((a, b) => b.sessionDate.compareTo(a.sessionDate));
    final assignments = coaching.getAssignmentsForRoom(room.id);
    final totalAssignments = assignments.length;
    final passedAssignments = assignments.where((a) => a.isPassed).length;
    final progressRatio = totalAssignments > 0
        ? (passedAssignments / totalAssignments).clamp(0.0, 1.0)
        : 0.0;
    final progressPct = (progressRatio * 100).round();

    return Scaffold(
      backgroundColor: const Color(0xFF070E1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF070E1A),
        elevation: 0,
        title: Text(
          '${room.playerName} x ${room.coachName}',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.chat_bubble_outline_rounded,
              color: AppColors.primaryGreen,
              size: 20,
            ),
            tooltip: 'Room Chat',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => RoomChatScreen(roomId: room.id),
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: StatusBadge.forRoom(room.status)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Program Summary & Curriculum Milestones Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ProfileAvatar(
                        name: isCoach ? room.playerName : room.coachName,
                        imageUrl:
                            isCoach ? room.playerAvatarUrl : room.coachAvatarUrl,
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
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Program Milestones',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        totalAssignments == 0
                            ? 'No drills yet'
                            : '$passedAssignments of $totalAssignments Passed • $progressPct%',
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
                      minHeight: 7,
                      backgroundColor: const Color(0xFF16253B),
                      color: AppColors.primaryGreen,
                    ),
                  ),
                  if (room.mainGoal.isNotEmpty ||
                      room.secondaryGoals.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (room.mainGoal.isNotEmpty)
                          _buildGoalTag('🎯 ${room.mainGoal}'),
                        for (final g in room.secondaryGoals)
                          _buildGoalTag('⚡ $g'),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 34),
                          foregroundColor: AppColors.primaryGreen,
                          side: const BorderSide(
                            color: AppColors.primaryGreen,
                            width: 1.2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        ),
                        icon: const Icon(Icons.menu_book_rounded, size: 14),
                        label: const Text(
                          'Drill Library',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 11.5,
                          ),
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
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 34),
                            foregroundColor: const Color(0xFF60A5FA),
                            side: const BorderSide(
                              color: Color(0xFF1E3A5A),
                              width: 1.2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                          ),
                          icon: const Icon(Icons.assignment_add, size: 14),
                          label: const Text(
                            'Manage Curriculum',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 11.5,
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    TrainingProgramScreen(roomId: room.id),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 1.5 Messenger Room Chat Card
            Builder(
              builder: (context) {
                final messages = coaching.getMessagesForRoom(room.id);
                final lastMsg = messages.isNotEmpty ? messages.last : null;
                final peerName = isCoach ? room.playerName : room.coachName;
                final peerAvatar =
                    isCoach ? room.playerAvatarUrl : room.coachAvatarUrl;

                return Material(
                  color: const Color(0xFF0C1726),
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => RoomChatScreen(roomId: room.id),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.primaryGreen.withValues(alpha: 0.35),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Stack(
                            children: [
                              ProfileAvatar(
                                name: peerName,
                                imageUrl: peerAvatar,
                                radius: 20,
                              ),
                              if (room.isActive)
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: 11,
                                    height: 11,
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryGreen,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFF0C1726),
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Text(
                                      'Room Chat',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (messages.isNotEmpty) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 1.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF132A1C),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          '${messages.length}',
                                          style: const TextStyle(
                                            color: AppColors.primaryGreen,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  lastMsg != null
                                      ? '${lastMsg.senderName}: ${lastMsg.text}'
                                      : 'Start a conversation with $peerName',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.neonLimeCard,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.chat_bubble_rounded,
                                  size: 13,
                                  color: AppColors.deepNavy,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Chat',
                                  style: TextStyle(
                                    color: AppColors.deepNavy,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 22),

            // 2. Evaluation History Header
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
                        'Tap any date for evaluation, program, session & feedback',
                        style: TextStyle(
                          fontSize: 12,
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                    ),
                    icon: const Icon(Icons.add_chart_rounded, size: 16),
                    label: const Text(
                      '+ Evaluate',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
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

            // 3. Per-Session Evaluation Cards (Each opens SessionEvaluationScreen Hub)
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
                      Icon(
                        Icons.event_note_rounded,
                        size: 36,
                        color: Color(0xFF94A3B8),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'No sessions recorded yet.',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Session evaluations, drills, and feedback will appear here by session date.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                        ),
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
                    ? coaching.getPreviousEvaluationScore(
                        room.id,
                        eval.evaluationDate,
                      )
                    : null;
                final isBaseline = eval?.evaluationType == 'baseline' ||
                    (eval != null &&
                        prevScore == null &&
                        eval.evaluationType != 'progress');
                final isImproved = !isBaseline &&
                    prevScore != null &&
                    eval != null &&
                    eval.overallScore > prevScore;
                final isHighlighted = eval != null &&
                    sessions
                            .where((s) =>
                                coaching.getEvaluationForSession(
                                  s.id,
                                  room.id,
                                  s.sessionDate,
                                ) !=
                                null)
                            .firstOrNull
                            ?.id ==
                        session.id;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () {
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
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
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
                                        DateFormat('MMM d, yyyy')
                                            .format(session.sessionDate),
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
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.baseline,
                                                textBaseline:
                                                    TextBaseline.alphabetic,
                                                children: [
                                                  Text(
                                                    eval.overallScore
                                                        .toStringAsFixed(1),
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
                                                      color:
                                                          AppColors.textSecondary,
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
                                                        color: AppColors
                                                            .primaryGreen,
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                    ),
                                                    SizedBox(width: 2),
                                                    Icon(
                                                      Icons.arrow_upward_rounded,
                                                      size: 13,
                                                      color:
                                                          AppColors.primaryGreen,
                                                    ),
                                                  ],
                                                )
                                              else if (isBaseline)
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 1.5,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: const Color(0xFF1E3A8A)
                                                        .withValues(alpha: 0.35),
                                                    borderRadius:
                                                        BorderRadius.circular(6),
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
                                                eval.assignedLevel.name
                                                        .substring(0, 1)
                                                        .toUpperCase() +
                                                    eval.assignedLevel.name
                                                        .substring(1),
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
                                  : const Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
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
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: Color(0xFFF59E0B),
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              SizedBox(height: 4),
                                              Text(
                                                'View Drills & Session',
                                                style: TextStyle(
                                                  color: AppColors.textSecondary,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Icon(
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

            // Coach Actions
            if (room.isActive && isCoach) ...[
              CustomButton(
                text: 'Record Court Session',
                icon: Icons.sports_tennis_rounded,
                borderRadius: 30,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => RecordSessionScreen(
                        roomId: room.id,
                        playerId: room.playerId,
                      ),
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
      ),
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
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
