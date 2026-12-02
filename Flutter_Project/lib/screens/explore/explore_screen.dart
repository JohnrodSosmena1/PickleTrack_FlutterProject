import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/open_play_session.dart';
import '../../providers/auth_provider.dart';
import '../../providers/coaching_provider.dart';
import 'widgets/coach_card.dart';
import 'widgets/court_card.dart';
import 'widgets/session_card.dart';
import 'widgets/hosted_session_card.dart';
import 'widgets/manage_clinic_modal.dart';
import 'widgets/host_session_modal.dart';
import 'widgets/host_open_play_modal.dart';
import 'widgets/open_play_card.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  int _activeSegmentIndex = 0;

  final List<String> _sessionSkillFilters = [
    'All levels',
    'Beginner',
    'Intermediate',
    'Advanced',
  ];

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isCoach = auth.isCoach;
    final currentUserId = auth.currentUser?.uid ?? '';
    final coaching = context.watch<CoachingProvider>();

    final cities = coaching.availableCities;
    final selectedCity = coaching.selectedCity;
    final selectedSkill = coaching.selectedSessionSkill;

    final coaches = coaching.filteredCoaches;
    final courts = coaching.filteredCourts;
    final sessions = coaching.filteredSessions;
    final hostedSessions = coaching.myHostedSessions;
    final openPlaySessions = coaching.filteredOpenPlaySessions;
    final isOpenPlayTab = !isCoach && _activeSegmentIndex == 3;

    return Scaffold(
      backgroundColor: const Color(0xFF070E1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF070E1A),
        elevation: 0,
        title: Text(
          isCoach ? 'Explore Hub' : 'Explore',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          if (isCoach && _activeSegmentIndex == 0)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryGreen,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                icon: const Icon(Icons.add_circle_outline, size: 18),
                label: const Text(
                  'Host Clinic',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
                onPressed: () => HostSessionModal.show(context),
              ),
            )
          else if (isOpenPlayTab)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryGreen,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                icon: const Icon(Icons.add_circle_outline, size: 18),
                label: const Text(
                  'Host Game',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
                onPressed: () => showHostOpenPlayModal(context),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.tune_rounded, color: AppColors.primaryGreen, size: 20),
              tooltip: 'Filter Options',
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Use the filter chips below to quickly sort coaches, courts, and sessions.'),
                    backgroundColor: Color(0xFF0E1A2E),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Segmented Pill Control (Role-Specific)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Container(
              height: 48,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFF0C1726),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFF1B2C42), width: 1.2),
              ),
              child: Row(
                children: isCoach
                    ? [
                        _buildSegmentButton('Hosted Sessions', 0),
                        _buildSegmentButton('Court Venues', 1),
                        _buildSegmentButton('Coaches', 2),
                      ]
                    : [
                        _buildSegmentButton('Coaches', 0),
                        _buildSegmentButton('Courts', 1),
                        _buildSegmentButton('Sessions', 2),
                        _buildSegmentButton('Open Play', 3),
                      ],
              ),
            ),
          ),

          // For Coach on Hosted Sessions: Quick Host Banner
          if (isCoach && _activeSegmentIndex == 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF102818),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.groups_rounded, color: AppColors.primaryGreen, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Host Pickleball Clinics',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Create group clinics and masterclasses for players.',
                            style: TextStyle(color: Color(0xFFC8D4E6), fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        backgroundColor: AppColors.neonLimeCard,
                        foregroundColor: const Color(0xFF070E1A),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => HostSessionModal.show(context),
                      child: const Text(
                        '+ Host',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // For Coach on Court Venues: Hiring Opportunities Banner
          if (isCoach && _activeSegmentIndex == 1)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF102818),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.handshake_rounded, color: AppColors.primaryGreen, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Courts Seeking Coaches',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Pickleball venues actively hiring certified coaches. Tap "Apply to Court" to join their coaching staff.',
                            style: TextStyle(color: Color(0xFFC8D4E6), fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // For Coach on Coaches Tab: Peer Coach Directory Banner
          if (isCoach && _activeSegmentIndex == 2)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F1E32),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF223A5E)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.badge_outlined, color: AppColors.primaryGreen, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Certified Coaches Directory',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Explore coaches, certifications, teaching schedules, and hourly rates.',
                            style: TextStyle(color: Color(0xFFC8D4E6), fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Community Open Play Banner (Player only)
          if (isOpenPlayTab)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF102818),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.sports_tennis_rounded, color: AppColors.primaryGreen, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Community Open Play',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Join pickup games near you or organize your own court session.',
                            style: TextStyle(color: Color(0xFFC8D4E6), fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        backgroundColor: AppColors.neonLimeCard,
                        foregroundColor: const Color(0xFF070E1A),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => showHostOpenPlayModal(context),
                      child: const Text(
                        '+ Host Game',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Horizontal Filter Chips (Location / Skill)
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 10),
            child: SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  // Location Filter Chips
                  ...cities.map((city) {
                    final isSelected = selectedCity.toLowerCase() == city.toLowerCase();
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        selected: isSelected,
                        label: Text(city),
                        labelStyle: TextStyle(
                          color: isSelected ? const Color(0xFF070E1A) : const Color(0xFFC8D4E6),
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                          fontSize: 12,
                        ),
                        backgroundColor: const Color(0xFF0E1A2E),
                        selectedColor: AppColors.neonLimeCard,
                        side: BorderSide(
                          color: isSelected ? AppColors.neonLimeCard : const Color(0xFF1B2B45),
                          width: 1,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        showCheckmark: false,
                        onSelected: (_) {
                          coaching.setCityFilter(city);
                        },
                      ),
                    );
                  }),

                  // Extra Skill Level Filter Chips when on Sessions Tab (Player view)
                  if (!isCoach && _activeSegmentIndex == 2) ...[
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      height: 20,
                      width: 1,
                      color: const Color(0xFF1E3250),
                    ),
                    ..._sessionSkillFilters.map((skill) {
                      final isSelected = selectedSkill.toLowerCase() == skill.toLowerCase();
                      return Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: FilterChip(
                          selected: isSelected,
                          label: Text(skill),
                          labelStyle: TextStyle(
                            color: isSelected ? const Color(0xFF070E1A) : const Color(0xFFC8D4E6),
                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                            fontSize: 12,
                          ),
                          backgroundColor: const Color(0xFF0E1A2E),
                          selectedColor: AppColors.neonLimeCard,
                          side: BorderSide(
                            color: isSelected ? AppColors.neonLimeCard : const Color(0xFF1B2B45),
                            width: 1,
                          ),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          showCheckmark: false,
                          onSelected: (_) {
                            coaching.setSessionSkillFilter(skill);
                          },
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),

          // Main Tab List View
          Expanded(
            child: isCoach
                ? _buildCoachTabContent(
                    coaching,
                    hostedSessions,
                    sessions,
                    courts,
                    coaches,
                    currentUserId,
                  )
                : _buildPlayerTabContent(
                    coaching,
                    coaches,
                    courts,
                    sessions,
                    openPlaySessions,
                    currentUserId,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentButton(String label, int index) {
    final isSelected = _activeSegmentIndex == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _activeSegmentIndex = index);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.neonLimeCard : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isSelected ? const Color(0xFF070E1A) : const Color(0xFFC8D4E6),
              fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
              fontSize: 11.5,
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // PLAYER EXPERIENCE TABS
  // ---------------------------------------------------------

  Widget _buildPlayerTabContent(
    CoachingProvider coaching,
    List coaches,
    List courts,
    List sessions,
    List<OpenPlaySession> openPlaySessions,
    String currentUserId,
  ) {
    switch (_activeSegmentIndex) {
      case 0:
        if (coaches.isEmpty) {
          return _buildEmptyState(
            icon: Icons.person_search_rounded,
            title: 'No coaches found in this area',
            subtitle: 'Try selecting "All" or a different city to find active pickleball coaches.',
          );
        }
        return _buildRefreshList(
          key: const ValueKey('coaches_list'),
          coaching: coaching,
          itemCount: coaches.length,
          itemBuilder: (context, i) => CoachCard(coach: coaches[i]),
        );

      case 1:
        if (courts.isEmpty) {
          return _buildEmptyState(
            icon: Icons.stadium_outlined,
            title: 'No courts found in this area',
            subtitle: 'Try selecting "All" or a different city to discover pickleball facilities.',
          );
        }
        return _buildRefreshList(
          key: const ValueKey('courts_list'),
          coaching: coaching,
          itemCount: courts.length,
          itemBuilder: (context, i) => CourtCard(court: courts[i]),
        );

      case 2:
        if (sessions.isEmpty) {
          return _buildEmptyState(
            icon: Icons.event_busy_rounded,
            title: 'No sessions found in this area',
            subtitle: 'Try adjusting the city or skill level filter to view upcoming masterclasses.',
          );
        }
        return _buildRefreshList(
          key: const ValueKey('sessions_list'),
          coaching: coaching,
          itemCount: sessions.length,
          itemBuilder: (context, i) => SessionCard(session: sessions[i]),
        );

      case 3:
        return _buildOpenPlayTab(coaching, openPlaySessions, currentUserId);

      default:
        return const SizedBox.shrink();
    }
  }

  // ---------------------------------------------------------
  // COACH EXPERIENCE TABS
  // ---------------------------------------------------------

  Widget _buildCoachTabContent(
    CoachingProvider coaching,
    List hostedSessions,
    List allSessions,
    List courts,
    List coaches,
    String currentUserId,
  ) {
    switch (_activeSegmentIndex) {
      case 0:
        // Hosted Sessions & Group Clinics
        final sessionsToShow = hostedSessions.isNotEmpty ? hostedSessions : allSessions;
        if (sessionsToShow.isEmpty) {
          return _buildEmptyState(
            icon: Icons.groups_rounded,
            title: 'No hosted clinics yet',
            subtitle: 'Host your first group clinic or workshop to attract pickleball players.',
            actionButtonText: '+ Host New Clinic',
            onAction: () => HostSessionModal.show(context),
          );
        }
        return _buildRefreshList(
          key: const ValueKey('coach_hosted_sessions'),
          coaching: coaching,
          itemCount: sessionsToShow.length,
          itemBuilder: (context, i) => HostedSessionCard(
            session: sessionsToShow[i],
            onManage: () => ManageClinicModal.show(context, session: sessionsToShow[i]),
          ),
        );

      case 1:
        // Court Venues (Courts looking for coaches & coach applications)
        if (courts.isEmpty) {
          return _buildEmptyState(
            icon: Icons.stadium_outlined,
            title: 'No court venues found',
            subtitle: 'Try selecting "All" to browse venues looking for coaches.',
          );
        }
        return _buildRefreshList(
          key: const ValueKey('coach_courts_list'),
          coaching: coaching,
          itemCount: courts.length,
          itemBuilder: (context, i) => CourtCard(court: courts[i]),
        );

      case 2:
        // Coaches Directory (Credentials, Availability, Schedule, Levels)
        if (coaches.isEmpty) {
          return _buildEmptyState(
            icon: Icons.person_search_rounded,
            title: 'No coaches found in this area',
            subtitle: 'Try selecting "All" or a different city to view coaches.',
          );
        }
        return _buildRefreshList(
          key: const ValueKey('coach_peer_coaches_list'),
          coaching: coaching,
          itemCount: coaches.length,
          itemBuilder: (context, i) => CoachCard(coach: coaches[i]),
        );

      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildOpenPlayTab(
    CoachingProvider coaching,
    List<OpenPlaySession> sessions,
    String currentUserId,
  ) {
    if (sessions.isEmpty) {
      return _buildEmptyState(
        icon: Icons.sports_tennis_rounded,
        title: 'No open play sessions in this city',
        subtitle: 'Host a casual pickup game or try switching city filters above.',
        actionButtonText: '+ Host Open Play',
        onAction: () => showHostOpenPlayModal(context),
      );
    }
    return _buildRefreshList(
      key: const ValueKey('open_play_list'),
      coaching: coaching,
      itemCount: sessions.length,
      itemBuilder: (context, i) {
        final session = sessions[i];
        return OpenPlayCard(
          session: session,
          currentUserId: currentUserId,
          onToggleJoin: () async {
            final messenger = ScaffoldMessenger.of(context);
            final wasJoined = session.hasJoined(currentUserId);
            await coaching.toggleJoinOpenPlay(session.id);
            if (!mounted) return;
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  wasJoined ? 'Left "${session.title}".' : 'RSVP confirmed for "${session.title}"!',
                ),
                backgroundColor: wasJoined ? const Color(0xFF1E293B) : AppColors.primaryGreen,
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRefreshList({
    required Key key,
    required CoachingProvider coaching,
    required int itemCount,
    required IndexedWidgetBuilder itemBuilder,
  }) {
    return RefreshIndicator(
      color: AppColors.primaryGreen,
      backgroundColor: const Color(0xFF0E1A2E),
      onRefresh: () => coaching.refreshData(),
      child: ListView.builder(
        key: key,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        itemCount: itemCount,
        itemBuilder: itemBuilder,
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    String? actionButtonText,
    VoidCallback? onAction,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFF0E1A2E),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF1B2B45)),
              ),
              child: Icon(icon, color: AppColors.primaryGreen, size: 28),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFC8D4E6),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            if (actionButtonText != null && onAction != null) ...[
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.neonLimeCard,
                  foregroundColor: const Color(0xFF070E1A),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                ),
                onPressed: onAction,
                child: Text(
                  actionButtonText,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
