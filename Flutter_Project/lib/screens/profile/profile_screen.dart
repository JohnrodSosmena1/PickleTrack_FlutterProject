import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/skill_bar.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/app_user.dart';
import '../../models/coach_profile.dart';
import '../../models/coaching_room.dart';
import '../../models/match_record.dart';
import '../../providers/auth_provider.dart';
import '../../providers/coaching_provider.dart';
import '../auth/login_screen.dart';
import '../explore/coach_profile_screen.dart';
import '../progress/scorekeeper_screen.dart';
import '../progress/widgets/log_match_modal.dart';
import '../shared/drill_library_screen.dart';
import '../shared/edit_profile_screen.dart';
import '../shared/invitations_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _selectedSubTab = 0; // 0 = Skills, 1 = Match History, 2 = Settings
  String? _selectedRoomId;
  String _matchTypeFilter = 'All'; // 'All' | 'Doubles' | 'Singles'
  String _duprId = '#PKL-94812';

  CoachingRoom? _resolveRoom(List<CoachingRoom> rooms) {
    if (rooms.isEmpty) return null;
    if (_selectedRoomId != null) {
      for (final room in rooms) {
        if (room.id == _selectedRoomId) return room;
      }
    }
    return rooms.first;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final coaching = context.watch<CoachingProvider>();
    final user = auth.currentUser;

    if (user == null) return const SizedBox.shrink();

    final isCoach = auth.isCoach;
    final coachProfile = isCoach
        ? (coaching.myCoachProfile ??
            coaching.getCoachProfile(user.uid) ??
            CoachProfile(
              userId: user.uid,
              displayName: user.fullName,
              photoUrl: user.profilePictureUrl,
              city: 'Manila',
              yearsExperience: 5,
              specialties: const [
                '3rd Shot Drop Mastery',
                'Dinking & NVZ Control',
                'Tournament Strategy & IQ',
                'Transition Zone Resets',
              ],
              skillLevels: const ['Beginner', 'Intermediate', 'Advanced'],
              hourlyRate: 800.0,
              bio: user.bio?.isNotEmpty == true
                  ? user.bio!
                  : 'Certified IPTPA & PPR Pickleball Instructor. Dedicated to advancing student mechanics, third shot consistency, and high-percentage court positioning.',
              availableSchedule: 'Mon-Sat 7:00 AM - 6:00 PM',
              isActive: true,
            ))
        : null;

    final rooms = coaching.allUserRooms;
    final selectedRoom = _resolveRoom(rooms);
    final totalSessions = rooms.fold<int>(0, (sum, r) => sum + r.totalSessions);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Profile',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const EditProfileScreen()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Avatar & User Details
            Center(
              child: Column(
                children: [
                  Stack(
                    children: [
                      ProfileAvatar(
                        imageUrl: user.profilePictureUrl,
                        name: user.fullName,
                        radius: 44,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const EditProfileScreen(),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: AppColors.primaryGreen,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.edit,
                              size: 16,
                              color: AppColors.textOnPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user.fullName,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user.email,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  isCoach
                      ? const StatusBadge(
                          label: 'IPTPA / PPR Verified Coach',
                          textColor: AppColors.primaryGreen,
                          backgroundColor: AppColors.activeGreenBg,
                          icon: Icons.verified_rounded,
                        )
                      : StatusBadge.forPlayerLevel(user.playerLevel),
                  if (isCoach && coachProfile != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          size: 13,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${coachProfile.city} • ${coachProfile.yearsExperience} yrs instruction',
                          style: const TextStyle(
                            color: Color(0xFFCBD5E1),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (user.bio != null && user.bio!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        user.bio!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Quick Stats Row (Tailored to Player vs Coach)
            Row(
              children: isCoach
                  ? [
                      _statCard('${rooms.length}', 'Active Students'),
                      const SizedBox(width: 10),
                      _statCard(
                        '₱${(coachProfile?.hourlyRate ?? 800).toInt()}/hr',
                        'Hourly Rate',
                      ),
                      const SizedBox(width: 10),
                      _statCard(
                        '${coachProfile?.yearsExperience ?? 5}+ Yrs',
                        'Experience',
                      ),
                    ]
                  : [
                      _statCard('${rooms.length}', 'Active Programs'),
                      const SizedBox(width: 10),
                      _statCard('$totalSessions', 'Total Sessions'),
                      const SizedBox(width: 10),
                      _statCard(
                        DateFormatter.formatMonthYear(user.createdAt),
                        'Member Since',
                      ),
                    ],
            ),
            const SizedBox(height: 20),

            // Horizontal Sub-Navigation Tabs: Skills (or Credentials) | Match History | Settings
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  _buildSubTabPill(0, isCoach ? 'Credentials' : 'Skills'),
                  _buildSubTabPill(1, 'Match History'),
                  _buildSubTabPill(2, 'Settings'),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (_selectedSubTab == 0)
              isCoach
                  ? _buildCoachCredentialsTab(
                      context,
                      coaching,
                      coachProfile!,
                      user,
                      totalSessions,
                    )
                  : _buildSkillsTab(context, auth, coaching, rooms, selectedRoom)
            else if (_selectedSubTab == 1)
              _buildMatchHistoryTab(context, coaching)
            else
              _buildSettingsTab(context, auth, coaching, coachProfile: coachProfile),

            const SizedBox(height: 90),
          ],
        ),
      ),
    );
  }

  Widget _buildSubTabPill(int index, String label) {
    final isSelected = _selectedSubTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedSubTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryGreen : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: isSelected
                    ? AppColors.textOnNeon
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SUB-TAB 1 (FOR COACH): CREDENTIALS & CURRICULUM
  // Replaces the player evaluation and 13-skill ratings with professional
  // coach credentials, specialties, hourly rate, and public card preview.
  // ---------------------------------------------------------------------------
  Widget _buildCoachCredentialsTab(
    BuildContext context,
    CoachingProvider coaching,
    CoachProfile coach,
    AppUser user,
    int totalSessions,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Coach Professional Certification & Credentials Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.surface,
                AppColors.primaryGreen.withValues(alpha: 0.10),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.primaryGreen.withValues(alpha: 0.4),
              width: 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.primaryGreen.withValues(alpha: 0.5),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified_rounded,
                          size: 14,
                          color: AppColors.primaryGreen,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'PPR & IPTPA CERTIFIED',
                          style: TextStyle(
                            color: AppColors.primaryGreen,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF13283E),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '₱${coach.hourlyRate.toInt()} / hr',
                      style: const TextStyle(
                        color: AppColors.primaryGreen,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                coach.displayName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    size: 14,
                    color: AppColors.primaryGreen,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      '${coach.city} • Head Coaching Staff',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFCBD5E1),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text('•', style: TextStyle(color: Color(0xFF23354E))),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '${coach.yearsExperience} yrs instruction',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFCBD5E1),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                coach.bio.isNotEmpty
                    ? coach.bio
                    : 'Professional pickleball coach focused on high-percentage shot selection, mechanical consistency, third shot drops, and progressive tournament preparation.',
                style: const TextStyle(
                  color: Color(0xFFCBD5E1),
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // 2. Coaching Specialties & Key Curriculum
        const Text(
          'Coaching Specialties & Curriculum',
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: (coach.specialties.isNotEmpty
                        ? coach.specialties
                        : const [
                            '3rd Shot Drop Mastery',
                            'Dinking & NVZ Control',
                            'Transition Zone Resets',
                            'Tournament Match IQ',
                            'Serve Mechanics & Depth',
                            'Fast Hands & Firefights',
                          ])
                    .map(
                      (spec) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF13283E),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color:
                                AppColors.primaryGreen.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 13,
                              color: AppColors.primaryGreen,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              spec,
                              style: const TextStyle(
                                color: AppColors.primaryGreen,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 14),
              const Divider(color: AppColors.border, height: 1),
              const SizedBox(height: 12),
              const Text(
                'Student Levels Taught',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: (coach.skillLevels.isNotEmpty
                        ? coach.skillLevels
                        : const ['Beginner', 'Intermediate', 'Advanced'])
                    .map(
                      (lvl) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          lvl,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // 3. Teaching Schedule & Facility Availability
        const Text(
          'Teaching Schedule & Facility Availability',
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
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
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF06B6D4).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.calendar_month_rounded,
                      size: 18,
                      color: Color(0xFF06B6D4),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Standard Coaching Windows',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          coach.availableSchedule.isNotEmpty
                              ? coach.availableSchedule
                              : 'Mon, Wed, Fri 6:00 PM - 9:00 PM | Sat 8:00 AM - 12:00 PM',
                          style: const TextStyle(
                            color: Color(0xFFCBD5E1),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.stadium_rounded,
                      size: 18,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Primary Facility Affiliation',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Pickle Hub BGC (Cushioned Acrylic) & The Kitchen Manila',
                          style: TextStyle(
                            color: Color(0xFFCBD5E1),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 4. Action Buttons (Preview Public Profile & Edit Credentials)
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CoachProfileScreen(coachId: coach.userId),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.visibility_rounded, size: 16),
                label: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Preview Public Card',
                    style:
                        TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const EditProfileScreen(),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.neonLimeCard,
                  foregroundColor: const Color(0xFF070E1A),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.edit_rounded, size: 16),
                label: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Edit Credentials',
                    style:
                        TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // SUB-TAB 1: SKILLS (Absorbs Overall Skill Score & 13 Core Skill Ratings)
  // ---------------------------------------------------------------------------
  Widget _buildSkillsTab(
    BuildContext context,
    AuthProvider auth,
    CoachingProvider coaching,
    List<CoachingRoom> rooms,
    CoachingRoom? selectedRoom,
  ) {
    final initialEval = selectedRoom != null
        ? coaching.getInitialEvaluation(selectedRoom.id)
        : null;
    final latestEval = selectedRoom != null
        ? coaching.getLatestEvaluation(selectedRoom.id)
        : null;

    if (latestEval == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.insights_rounded,
              color: AppColors.primaryGreen,
              size: 38,
            ),
            const SizedBox(height: 12),
            const Text(
              'No Coach Skill Assessment Yet',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Once your coach evaluates your 13 core pickleball fundamentals, your Overall Skill Score and skill bars will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            CustomButton(
              text: auth.isCoach ? 'Browse Drill Library' : 'Practice Solo Drills',
              icon: Icons.fitness_center_rounded,
              height: 44,
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const DrillLibraryScreen()),
                );
              },
            ),
          ],
        ),
      );
    }

    final scoreDiff = initialEval != null
        ? (latestEval.overallScore - initialEval.overallScore)
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (rooms.length > 1) ...[
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: rooms.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final r = rooms[idx];
                final isSelected = selectedRoom?.id == r.id;
                return ChoiceChip(
                  label: Text(r.programName),
                  selected: isSelected,
                  showCheckmark: false,
                  selectedColor: AppColors.primaryGreen,
                  backgroundColor: AppColors.surface,
                  labelStyle: TextStyle(
                    color: isSelected
                        ? AppColors.textOnNeon
                        : AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                  onSelected: (_) => setState(() => _selectedRoomId = r.id),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Overall Skill Score Hero Card (distinct from 2.0-6.0 DUPR Rating)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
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
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'OVERALL SKILL SCORE',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Coach Assessment (1–10 scale)',
                          style: TextStyle(
                            color: AppColors.textTertiary,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  StatusBadge.forPlayerLevel(latestEval.assignedLevel),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        latestEval.overallScore.toStringAsFixed(1),
                        style: const TextStyle(
                          color: AppColors.primaryGreen,
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          height: 1,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.only(bottom: 4, left: 4),
                        child: Text(
                          '/ 10',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (initialEval != null && scoreDiff != 0)
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${scoreDiff > 0 ? '+' : ''}${scoreDiff.toStringAsFixed(1)} since initial',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.primaryGreen,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (latestEval.generalNotes != null &&
                  latestEval.generalNotes!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  latestEval.generalNotes!,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),

        const Text(
          '13 Core Skill Ratings',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: latestEval.skillRatings.entries.map((entry) {
              final initialScore = initialEval?.skillRatings[entry.key];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: SkillBar(
                  skillName: entry.key,
                  currentRating: entry.value,
                  previousRating: initialScore,
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // SUB-TAB 2: MATCH HISTORY (DUPR / Est. Rating + Past Logged Matches)
  // ---------------------------------------------------------------------------
  Widget _buildMatchHistoryTab(
    BuildContext context,
    CoachingProvider coaching,
  ) {
    final allMatches = coaching.userMatches;
    final doublesMatches = coaching.userDoublesMatches;
    final singlesMatches = coaching.userSinglesMatches;

    final filteredMatches = switch (_matchTypeFilter) {
      'Doubles' => doublesMatches,
      'Singles' => singlesMatches,
      _ => allMatches,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Distinct DUPR / Est. Rating Summary Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'DUPR / EST. RATING',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              coaching.estimatedRating.toStringAsFixed(2),
                              style: const TextStyle(
                                color: AppColors.primaryGreen,
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '• ${coaching.totalWins}W-${coaching.totalLosses}L Matches',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () => showLogMatchModal(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: AppColors.textOnNeon,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text(
                      'Log Match',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Performance rating (2.00 – 6.00 DUPR scale) updated automatically from Singles & Doubles results.',
                style: TextStyle(
                  color: AppColors.textTertiary,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Official DUPR Verified Header Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF0F1B2E),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.primaryGreen.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_rounded,
                  color: AppColors.primaryGreen,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'DUPR ID: $_duprId',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGreen.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'VERIFIED',
                            style: TextStyle(
                              color: AppColors.primaryGreen,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Official Dynamic Universal Pickleball Rating sync active',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.textSecondary),
                tooltip: 'Edit DUPR ID',
                onPressed: () => _showEditDuprDialog(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Split DUPR Statistics Cards (Doubles vs Singles)
        Row(
          children: [
            // Doubles DUPR Card
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.primaryGreen.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'DOUBLES DUPR',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.group_rounded, size: 14, color: AppColors.primaryGreen),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      coaching.doublesRating.toStringAsFixed(2),
                      style: const TextStyle(
                        color: AppColors.primaryGreen,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${coaching.doublesWins}W-${coaching.doublesLosses}L • ${doublesMatches.length} Matches',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Singles DUPR Card
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFF06B6D4).withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'SINGLES DUPR',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.person_rounded, size: 14, color: Color(0xFF06B6D4)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      coaching.singlesRating.toStringAsFixed(2),
                      style: const TextStyle(
                        color: Color(0xFF06B6D4),
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${coaching.singlesWins}W-${coaching.singlesLosses}L • ${singlesMatches.length} Matches',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Action Button: Live Scorekeeper
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ScorekeeperScreen(),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.surfaceVariant,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: AppColors.primaryGreen.withValues(alpha: 0.4),
                ),
              ),
            ),
            icon: const Icon(Icons.sports_tennis_rounded, size: 18, color: AppColors.primaryGreen),
            label: const Text(
              'Launch Live Side-Out Scorekeeper',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Filter Bar & Header
        Text(
          'Match Logs (${filteredMatches.length})',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        // Filter Pills: All | Doubles | Singles (Proportional 3-column row)
        Row(
          children: [
            _buildMatchFilterPill('All', allMatches.length),
            const SizedBox(width: 6),
            _buildMatchFilterPill('Doubles', doublesMatches.length),
            const SizedBox(width: 6),
            _buildMatchFilterPill('Singles', singlesMatches.length),
          ],
        ),
        const SizedBox(height: 12),

        if (filteredMatches.isEmpty)
          EmptyState(
            icon: Icons.scoreboard_outlined,
            title: 'No $_matchTypeFilter Matches Logged Yet',
            description:
                'Record live matches using the Side-Out Scorekeeper or log completed games to build your official rating.',
            buttonText: 'Log Match',
            onButtonPressed: () => showLogMatchModal(context),
          )
        else
          ...filteredMatches.map((match) => _buildMatchCard(context, coaching, match)),
      ],
    );
  }

  Widget _buildMatchFilterPill(String filter, int count) {
    final isSelected = _matchTypeFilter == filter;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _matchTypeFilter = filter),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryGreen : AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? AppColors.primaryGreen : AppColors.border,
            ),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$filter ($count)',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: isSelected ? AppColors.textOnNeon : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showEditDuprDialog(BuildContext context) {
    final controller = TextEditingController(text: _duprId);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Link Official DUPR Account',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your official DUPR Player ID to synchronize match ratings and verify your profile.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
              decoration: InputDecoration(
                labelText: 'DUPR ID',
                labelStyle: const TextStyle(color: AppColors.primaryGreen),
                hintText: '#PKL-XXXXX',
                hintStyle: const TextStyle(color: AppColors.textTertiary),
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                setState(() => _duprId = controller.text.trim());
              }
              Navigator.of(ctx).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: AppColors.textOnNeon,
            ),
            child: const Text('Save DUPR ID'),
          ),
        ],
      ),
    );
  }

  void _showMatchDetailsModal(BuildContext context, MatchRecord match) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${match.matchType} Match Breakdown',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: match.won
                        ? AppColors.primaryGreen.withValues(alpha: 0.2)
                        : const Color(0xFFEF4444).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    match.won ? 'VICTORY' : 'DEFEAT',
                    style: TextStyle(
                      color: match.won ? AppColors.primaryGreen : const Color(0xFFEF4444),
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Final Score: ${match.scoreSummary}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Played at ${match.venue.isNotEmpty ? match.venue : "Local Court"} • ${DateFormat('MMM d, yyyy').format(match.playedAt)}',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            ),
            if (match.partnerName != null) ...[
              const SizedBox(height: 8),
              Text(
                'Partner: ${match.partnerName}',
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
            if (match.opponentNames.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Opponents: ${match.opponentNames.join(', ')}',
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
            if (match.notes.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Notes: ${match.notes}',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: AppColors.textOnNeon,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMatchCard(
    BuildContext context,
    CoachingProvider coaching,
    MatchRecord match,
  ) {
    final isWin = match.won;
    final deltaPrefix = match.ratingDelta >= 0 ? '+' : '';
    final opponentsText = match.opponentNames.isNotEmpty
        ? 'vs ${match.opponentNames.join(', ')}'
        : 'Opponent recorded';

    return GestureDetector(
      onTap: () => _showMatchDetailsModal(context, match),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isWin
                ? AppColors.primaryGreen.withValues(alpha: 0.35)
                : AppColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isWin
                        ? AppColors.primaryGreen.withValues(alpha: 0.16)
                        : const Color(0xFF3B1D24),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    isWin ? 'WON' : 'LOST',
                    style: TextStyle(
                      color: isWin
                          ? AppColors.primaryGreen
                          : const Color(0xFFF87171),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      match.matchType,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    match.scoreSummary,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  tooltip: 'Delete Match',
                  onPressed: () => coaching.deleteMatch(match.id),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 16,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              match.partnerName != null && match.partnerName!.isNotEmpty
                  ? 'With ${match.partnerName} $opponentsText'
                  : opponentsText,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${match.venue.isNotEmpty ? '${match.venue} • ' : ''}${DateFormat('MMM d, yyyy').format(match.playedAt)}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  '$deltaPrefix${match.ratingDelta.toStringAsFixed(2)} DUPR',
                  style: TextStyle(
                    color: match.ratingDelta >= 0
                        ? AppColors.primaryGreen
                        : const Color(0xFFF87171),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            if (match.notes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                match.notes,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SUB-TAB 3: SETTINGS ("Coaching History" removed; Invitations, Edit, Logout)
  // ---------------------------------------------------------------------------
  Widget _buildSettingsTab(
    BuildContext context,
    AuthProvider auth,
    CoachingProvider coaching, {
    CoachProfile? coachProfile,
  }) {
    return Column(
      children: [
        Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
              _menuTile(
                icon: Icons.mail_outline_rounded,
                title: 'Invitations & Notifications',
                subtitle: auth.isCoach
                    ? 'Check program invitations & student inquiries'
                    : 'Check pending invitations to programs',
                badgeCount: coaching.totalPendingInboxCount,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const InvitationsScreen(),
                    ),
                  );
                },
              ),
              const Divider(height: 1, color: AppColors.border),
              _menuTile(
                icon: Icons.person_outline_rounded,
                title: auth.isCoach
                    ? 'Edit Coaching Profile'
                    : 'Edit Profile Details',
                subtitle: auth.isCoach
                    ? 'Update bio, coaching specialty, hourly rate, and avatar'
                    : 'Update name, skill level, and avatar',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const EditProfileScreen(),
                    ),
                  );
                },
              ),
              if (auth.isCoach) ...[
                const Divider(height: 1, color: AppColors.border),
                _menuTile(
                  icon: Icons.calendar_month_rounded,
                  title: 'Weekly Teaching Availability',
                  subtitle: coachProfile?.availableSchedule.isNotEmpty == true
                      ? coachProfile!.availableSchedule
                      : 'Set weekly coaching days & hours',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const EditProfileScreen(),
                      ),
                    );
                  },
                ),
              ],
              if (auth.isDemoMode) ...[
                const Divider(height: 1, color: AppColors.border),
                _menuTile(
                  icon: Icons.restore_rounded,
                  title: 'Reset Demo Data',
                  subtitle:
                      'Restore factory sample chats, evaluations, and sessions',
                  onTap: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        title: const Text(
                          'Reset Demo Data?',
                          style: TextStyle(color: AppColors.textPrimary),
                        ),
                        content: const Text(
                          'All local demo messages, drill grades, evaluations, and bookings will be reset to their original sample data.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(true),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.dangerRed,
                            ),
                            child: const Text('Reset'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await coaching.resetDemoData();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Demo data restored to defaults.'),
                        ),
                      );
                    }
                  },
                ),
              ],
            ],
          ),
        ),
      ),
        const SizedBox(height: 20),

        CustomButton(
          text: 'Log Out',
          icon: Icons.logout_rounded,
          isOutlined: true,
          backgroundColor: AppColors.dangerRed,
          textColor: AppColors.dangerRed,
          onPressed: () async {
            await auth.signOut();
            if (!context.mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          },
        ),
      ],
    );
  }

  Widget _statCard(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    int badgeCount = 0,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.primaryGreen, size: 22),
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (badgeCount > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.dangerRed,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$badgeCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.textSecondary,
        ),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios_rounded,
        size: 16,
        color: AppColors.textSecondary,
      ),
    );
  }
}
