import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/pickleball_skills.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/coaching_room.dart';
import '../../models/evaluation.dart';
import '../../models/training_session.dart';

class SessionEvaluationScreen extends StatelessWidget {
  final CoachingRoom room;
  final TrainingSession session;
  final Evaluation evaluation;
  final int sessionNumber;
  final double? previousScore;
  final Map<String, int>? previousSkillRatings;

  const SessionEvaluationScreen({
    super.key,
    required this.room,
    required this.session,
    required this.evaluation,
    this.sessionNumber = 2,
    this.previousScore,
    this.previousSkillRatings,
  });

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
    final scoreDelta = previousScore != null
        ? double.parse(
            (evaluation.overallScore - previousScore!).toStringAsFixed(1),
          )
        : null;

    final takeaways = evaluation.keyTakeaways.isNotEmpty
        ? evaluation.keyTakeaways
        : const [
            'Improve footwork when moving to the ball',
            'Keep using soft shots on the third shot',
            'Maintain consistency under pressure',
          ];

    return Scaffold(
      backgroundColor: const Color(0xFF070E1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF070E1A),
        elevation: 0,
        title: const Text(
          'Session Evaluation',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 19, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share_rounded, size: 20, color: Colors.white70),
            tooltip: 'Share Evaluation',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Session evaluation link copied to clipboard.'),
                  backgroundColor: AppColors.surfaceVariant,
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Header Banner with Coach Info & Motif
            Container(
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
                              'Coaching Session #$sessionNumber',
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
            ),
            const SizedBox(height: 16),

            // 2. Main Evaluation Summary & Score Gauge Card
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
                      // Circular Arc Gauge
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
                      // Level Badge & Delta & Summary Quote
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                StatusBadge.forPlayerLevel(evaluation.assignedLevel),
                                const Spacer(),
                                if (scoreDelta != null && scoreDelta > 0)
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
                                else if (evaluation.evaluationType == 'baseline' || previousScore == null)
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

                  // 3. 13-Point Skill Breakdown Section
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
                    final prevRating = previousSkillRatings?[skillName];
                    final delta = prevRating != null ? rating - prevRating : (rating >= 8 ? 1 : 0);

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

                  // 4. Coach's Feedback Section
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

                  // 5. Key Takeaways Section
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
            const SizedBox(height: 24),

            // 6. Bottom View Progress Outlined Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                },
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
      ),
    );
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

    // Background track ring
    final bgPaint = Paint()
      ..color = const Color(0xFF16253B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, bgPaint);

    // Active progress arc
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

    // Court baseline & NVZ line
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

    // Ball with holes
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
