import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/time_utils.dart';
import '../../core/widgets/custom_button.dart';
import '../../providers/auth_provider.dart';
import '../../providers/coaching_provider.dart';
import '../shared/coaching_room_details_screen.dart';
import '../shared/drill_library_screen.dart';
import '../shared/invitations_screen.dart';
import '../rooms/create_room_screen.dart';
import '../coach/record_session_screen.dart';
import '../schedule/schedule_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'PT';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final coaching = context.watch<CoachingProvider>();
    final user = auth.currentUser;
    final activeRoom = coaching.activeRoom;
    final pendingCount = coaching.totalPendingInboxCount;
    final isCoach = auth.isCoach;

    final displayName = user?.fullName.split(' ').first ?? (isCoach ? 'Mark' : 'Juan');
    final upcomingSession = coaching.upcomingSession;
    final now = DateTime.now();
    final upcomingOpenPlays = coaching.myOpenPlaySessions
        .where((s) => s.dateTime.isAfter(now.subtract(const Duration(hours: 2))))
        .toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    final nextOpenPlay = upcomingOpenPlays.isNotEmpty ? upcomingOpenPlays.first : null;

    final String heroBadge = isCoach ? 'COACHING ROSTER' : 'KEEP IMPROVING';
    final String heroSubtitle;
    final String heroButtonText;
    final VoidCallback onHeroButtonTap;

    if (isCoach) {
      final coachNextLine = upcomingSession != null
          ? 'Next: ${activeRoom?.playerName ?? "Student"} (${DateFormat('MMM d').format(upcomingSession.canonicalStartDateTime)}, ${upcomingSession.formattedStartTime})'
          : (activeRoom != null ? 'Next: ${activeRoom.playerName}' : 'Ready for next session');
      heroSubtitle = 'Active Players: ${coaching.activeRooms.length}\n$coachNextLine';
      heroButtonText = activeRoom != null ? '+ Record Session' : '+ Create Program';
      onHeroButtonTap = () {
        if (activeRoom != null) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => RecordSessionScreen(
                roomId: activeRoom.id,
                playerId: activeRoom.playerId,
              ),
            ),
          );
        } else {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CreateRoomScreen()),
          );
        }
      };
    } else if (upcomingSession != null) {
      heroSubtitle =
          '${TimeUtils.formatRelativeDayLabel(upcomingSession.canonicalStartDateTime)}, ${DateFormat('MMM d').format(upcomingSession.canonicalStartDateTime)}\nat ${upcomingSession.formattedTimeRange}';
      heroButtonText = 'View Session';
      onHeroButtonTap = () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CoachingRoomDetailsScreen(roomId: upcomingSession.roomId),
          ),
        );
      };
    } else if (nextOpenPlay != null) {
      heroSubtitle =
          'Open Play: ${DateFormat('EEE, MMM d').format(nextOpenPlay.dateTime)}\n${nextOpenPlay.courtName}';
      heroButtonText = 'View Schedule';
      onHeroButtonTap = () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ScheduleScreen()),
        );
      };
    } else if (activeRoom != null) {
      heroSubtitle = '${activeRoom.programName}\n${activeRoom.totalSessions} sessions logged';
      heroButtonText = 'View Program';
      onHeroButtonTap = () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CoachingRoomDetailsScreen(roomId: activeRoom.id),
          ),
        );
      };
    } else {
      heroSubtitle = 'Track drills & matches\nat your own pace';
      heroButtonText = 'Practice Solo Drill';
      onHeroButtonTap = () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const DrillLibraryScreen()),
        );
      };
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background subtle curved lines
          Positioned.fill(
            child: CustomPaint(
              painter: _HomeAccentsPainter(),
            ),
          ),
          SafeArea(
            child: RefreshIndicator(
              color: AppColors.primaryGreen,
              backgroundColor: AppColors.surface,
              onRefresh: () => coaching.refreshData(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Top Greeting & Notification Header (Mockup Screen)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF0F1D17),
                                  border: Border.all(color: AppColors.primaryGreen, width: 2),
                                ),
                                child: Center(
                                  child: Text(
                                    _initials(user?.fullName ?? (isCoach ? 'CM' : 'PL')),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isCoach
                                          ? (user != null && user.fullName.startsWith('Coach ')
                                              ? 'Good morning, ${user.fullName}!'
                                              : 'Good morning, Coach ${user?.fullName.split(' ').first ?? 'Mark'}!')
                                          : 'Good morning, $displayName!',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      user?.fullName ?? (isCoach ? 'Coach Mark' : 'Juan Dela Cruz'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 24),
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const InvitationsScreen()),
                                );
                              },
                            ),
                          ),
                          if (pendingCount > 0)
                            Positioned(
                              right: -4,
                              top: -4,
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryGreen,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '$pendingCount',
                                  style: const TextStyle(
                                    color: AppColors.deepNavy,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isCoach
                        ? 'Ready to coach today\'s pickleball sessions?'
                        : 'Ready for today\'s pickleball training?',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 2. Hero Banner (Coach vs Player)
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.neonLimeCard,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.neonLimeCard.withValues(alpha: 0.25),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      children: [
                        Positioned(
                          right: -30,
                          bottom: -30,
                          child: CustomPaint(
                            size: const Size(180, 180),
                            painter: _HeroWatermarkPainter(),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppColors.deepNavy,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  heroBadge,
                                  style: const TextStyle(
                                    color: AppColors.primaryGreen,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                heroSubtitle,
                                style: const TextStyle(
                                  color: AppColors.deepNavy,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                  height: 1.25,
                                ),
                              ),
                              const SizedBox(height: 16),
                              GestureDetector(
                                onTap: onHeroButtonTap,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                                  decoration: BoxDecoration(
                                    color: AppColors.deepNavy,
                                    borderRadius: BorderRadius.circular(24),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.25),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        heroButtonText,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 16,
                                        color: AppColors.primaryGreen,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 3. Programs Section (Coach: Active Coaching Roster, Player: My Programs)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          isCoach ? 'Active Coaching Roster' : 'My Programs',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const CreateRoomScreen()),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.deepNavy,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.primaryGreen, width: 1.2),
                          ),
                          child: Text(
                            isCoach ? '+ New Student' : '+ Invite / New',
                            style: const TextStyle(
                              color: AppColors.primaryGreen,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (activeRoom != null)
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => CoachingRoomDetailsScreen(roomId: activeRoom.id),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      activeRoom.programName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0D2319),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: const Color(0xFF143825)),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.circle, size: 7, color: AppColors.primaryGreen),
                                        SizedBox(width: 5),
                                        Text(
                                          'Active',
                                          style: TextStyle(
                                            color: AppColors.primaryGreen,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  // Overlapping Avatars
                                  SizedBox(
                                    width: 56,
                                    height: 34,
                                    child: Stack(
                                      children: [
                                        Positioned(
                                          left: 0,
                                          child: Container(
                                            width: 34,
                                            height: 34,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF1E3A8A),
                                              shape: BoxShape.circle,
                                              border: Border.all(color: AppColors.surface, width: 2),
                                            ),
                                            child: Center(
                                              child: Text(
                                                _initials(activeRoom.coachName),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 11.5,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          left: 22,
                                          child: Container(
                                            width: 34,
                                            height: 34,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF3F6212),
                                              shape: BoxShape.circle,
                                              border: Border.all(color: AppColors.surface, width: 2),
                                            ),
                                            child: Center(
                                              child: Text(
                                                _initials(activeRoom.playerName),
                                                style: const TextStyle(
                                                  color: AppColors.primaryGreen,
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 11.5,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${activeRoom.coachName.split(' ').first} & ${activeRoom.playerName.split(' ').first}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFCBD5E1),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'View',
                                        style: TextStyle(
                                          color: AppColors.primaryGreen,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        size: 16,
                                        color: AppColors.primaryGreen,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const Divider(height: 24, color: AppColors.border),
                              Text(
                                '${activeRoom.totalSessions} Sessions Recorded',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    Card(
                      color: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isCoach ? 'No Active Coaching Roster' : 'No Active Program',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isCoach
                                  ? 'Invite a student to start a structured training program and track evaluations.'
                                  : 'Connect with a coach or create a program to track your skills and evaluations.',
                              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 14),
                            CustomButton(
                              text: isCoach ? '+ Invite Student' : '+ Create Program / Invite',
                              height: 42,
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const CreateRoomScreen()),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 90),
                ],
              ),
            ),
          ),
          ),
        ],
      ),
    );
  }
}

/// Concentric court watermark circles painter for the Keep Improving hero card
class _HeroWatermarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = const Color(0xFF070E1A).withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    canvas.drawCircle(Offset(size.width * 0.7, size.height * 0.7), 40, strokePaint);
    canvas.drawCircle(Offset(size.width * 0.7, size.height * 0.7), 75, strokePaint);
    canvas.drawCircle(Offset(size.width * 0.7, size.height * 0.7), 115, strokePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Subtle curved accents painter for dark navy background
class _HomeAccentsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final neonPaint = Paint()
      ..color = const Color(0xFF84CC16).withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    // Top-right background curve
    final pathTop = Path();
    pathTop.moveTo(size.width * 0.40, -10);
    pathTop.quadraticBezierTo(
      size.width * 0.70,
      size.height * 0.08,
      size.width + 10,
      size.height * 0.12,
    );
    canvas.drawPath(pathTop, neonPaint);

    // Mid-left subtle curve
    final pathMid = Path();
    pathMid.moveTo(-10, size.height * 0.35);
    pathMid.quadraticBezierTo(
      size.width * 0.15,
      size.height * 0.48,
      size.width * 0.02,
      size.height * 0.65,
    );
    canvas.drawPath(pathMid, neonPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
