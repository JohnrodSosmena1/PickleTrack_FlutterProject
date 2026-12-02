import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/time_utils.dart';
import '../../models/coach_profile.dart';
import '../../models/coaching_session_listing.dart';
import '../../models/court.dart';
import '../../models/court_booking.dart';
import '../../models/open_play_session.dart';
import '../../models/training_session.dart';
import '../../providers/auth_provider.dart';
import '../../providers/coaching_provider.dart';
import '../explore/court_details_screen.dart';
import '../explore/widgets/digital_paddle_rack_modal.dart';
import '../shared/coaching_room_details_screen.dart';

enum _ScheduleEventType {
  clientSession, // Coach: Private Coaching (1-on-1 for specific client)
  groupCoaching, // Coach: Group Coaching (group clinic / workshop)
  courtTeam, // Coach: Team Assignments (official coaching team at court)
  coaching, // Player: My Coaching Sessions (with coach)
  openPlay, // Player & Coach: open play pickup / joined / hosted
  court, // Player: court reservation
}

class _ScheduleEvent {
  final String id;
  final _ScheduleEventType type;
  final DateTime start;
  final DateTime end;
  final String timeRange;
  final String title;
  final String subtitle;
  final String badgeLabel;
  final String? location;
  final List<String> tags;
  final TrainingSession? session;
  final CourtBooking? booking;
  final OpenPlaySession? openPlay;
  final CoachingSessionListing? listing;
  final Court? court;
  final bool isPast;

  const _ScheduleEvent({
    required this.id,
    required this.type,
    required this.start,
    required this.end,
    required this.timeRange,
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    this.location,
    this.tags = const [],
    this.session,
    this.booking,
    this.openPlay,
    this.listing,
    this.court,
    this.isPast = false,
  });
}

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  late DateTime _selectedDate;
  late DateTime _weekStart;
  bool _filterToSelectedDay = false;
  bool _showHistory = false;
  String _categoryFilter = 'all';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _weekStart = TimeUtils.startOfWeek(_selectedDate);
  }

  List<_ScheduleEvent> _buildEvents(
    CoachingProvider coaching,
    String userId,
    bool isCoach,
  ) {
    final events = <_ScheduleEvent>[];
    final now = DateTime.now();

    if (isCoach) {
      // =======================================================================
      // COACH PERSPECTIVE (Image 4 Spec):
      // 1. Private Coaching (1-on-1 for specific clients)
      // 2. Group Coaching (Clinics & multi-student workshops)
      // 3. Team Assignments (Official coaching team at specific courts)
      // 4. Hosted Events (Open Play / Tournaments)
      // =======================================================================

      // 1. Private Coaching sessions for specific clients
      final clientSessions = _showHistory
          ? coaching.pastSessionsForUser
          : coaching.scheduledSessionsForUser;

      for (final s in clientSessions) {
        final room = coaching.getRoom(s.roomId);
        final clientName = room?.playerName ?? 'Private Client';

        events.add(
          _ScheduleEvent(
            id: 'client_session_${s.id}',
            type: _ScheduleEventType.clientSession,
            start: s.canonicalStartDateTime,
            end: s.canonicalEndDateTime,
            timeRange: s.formattedTimeRange,
            title: room?.programName ?? '1-on-1 Private Coaching',
            subtitle: 'Client: $clientName • 1-on-1 Training',
            badgeLabel: 'PRIVATE COACHING',
            location: 'Private Coaching Court',
            tags: s.drillsCovered.isNotEmpty
                ? s.drillsCovered.take(3).toList()
                : const ['Private Coaching', '1-on-1 Training'],
            session: s,
            isPast: s.sessionStatus == SessionStatus.completed ||
                s.canonicalStartDateTime.isBefore(now),
          ),
        );
      }

      // 2. Group Coaching (Clinics & Multi-Student Workshops)
      final courtTeamIds =
          coaching.myCourtTeamSessions.map((s) => s.id).toSet();
      for (final listing in coaching.myHostedSessions) {
        if (courtTeamIds.contains(listing.id)) continue;
        final isPast = listing.dateTime
            .isBefore(now.subtract(const Duration(hours: 3)));
        if (_showHistory != isPast) continue;

        final end = listing.dateTime.add(const Duration(minutes: 90));
        events.add(
          _ScheduleEvent(
            id: 'group_clinic_${listing.id}',
            type: _ScheduleEventType.groupCoaching,
            start: listing.dateTime,
            end: end,
            timeRange: TimeUtils.formatTimeRange(listing.dateTime, end),
            title: listing.title,
            subtitle:
                '${listing.venue} • ${listing.bookedSlots}/${listing.totalSlots} Players Booked',
            badgeLabel: 'GROUP COACHING',
            location: '${listing.city} • ₱${listing.price.toInt()}/player',
            tags: [
              'Group Coaching',
              listing.skillLevel,
              '${listing.slotsLeft} Slots Left',
            ],
            listing: listing,
            isPast: isPast,
          ),
        );
      }

      // 3. Team Assignments (Official Coaching Staff at Specific Courts)
      for (final listing in coaching.myCourtTeamSessions) {
        final isPast = listing.dateTime
            .isBefore(now.subtract(const Duration(hours: 3)));
        if (_showHistory != isPast) continue;

        Court? court;
        for (final c in coaching.myCoachingCourts) {
          if (c.name.toLowerCase() == listing.venue.toLowerCase()) {
            court = c;
            break;
          }
        }
        court ??= coaching.allCourts.firstWhere(
          (c) => c.id == 'court_bgc',
          orElse: () => coaching.allCourts.first,
        );

        final end = listing.dateTime.add(const Duration(minutes: 90));
        events.add(
          _ScheduleEvent(
            id: 'court_team_${listing.id}',
            type: _ScheduleEventType.courtTeam,
            start: listing.dateTime,
            end: end,
            timeRange: TimeUtils.formatTimeRange(listing.dateTime, end),
            title: listing.title,
            subtitle: '${court.name} • Official Coaching Team',
            badgeLabel: 'TEAM ASSIGNMENT',
            location: '${court.name}, ${court.address}',
            tags: [
              'Coaching Team',
              listing.skillLevel,
              '${listing.bookedSlots}/${listing.totalSlots} Booked',
            ],
            listing: listing,
            court: court,
            isPast: isPast,
          ),
        );
      }

      // 4. Hosted Open Play events
      for (final op in coaching.myOpenPlaySessions) {
        final opEnd = op.dateTime.add(Duration(minutes: op.durationMinutes));
        final isPast = opEnd.isBefore(now);
        if (_showHistory != isPast) continue;

        events.add(
          _ScheduleEvent(
            id: 'open_${op.id}',
            type: _ScheduleEventType.openPlay,
            start: op.dateTime,
            end: opEnd,
            timeRange: TimeUtils.formatTimeRange(op.dateTime, opEnd),
            title: op.title,
            subtitle:
                '${op.courtName} • ${op.playerCount}/${op.maxPlayers} players',
            badgeLabel: 'HOSTED EVENT',
            location: '${op.city} • ${op.skillBracket}',
            openPlay: op,
            isPast: isPast,
          ),
        );
      }
    } else {
      // =======================================================================
      // PLAYER PERSPECTIVE (Image 4 Spec):
      // 1. My Coaching Sessions (with coach, drills, single source of truth time)
      // 2. My Open Play schedule (sessions joined / RSVP'd)
      // 3. My Court Bookings (court reservations)
      // =======================================================================

      // 1. My Coaching Sessions
      final coachingSessions = _showHistory
          ? coaching.pastSessionsForUser
          : coaching.scheduledSessionsForUser;

      for (final s in coachingSessions) {
        final room = coaching.getRoom(s.roomId);
        final partnerName = room == null ? 'Coach' : 'with ${room.coachName}';

        events.add(
          _ScheduleEvent(
            id: 'session_${s.id}',
            type: _ScheduleEventType.coaching,
            start: s.canonicalStartDateTime,
            end: s.canonicalEndDateTime,
            timeRange: s.formattedTimeRange,
            title: room?.programName ?? 'Coaching Session',
            subtitle: partnerName,
            badgeLabel: 'COACHING',
            location: 'Private Coaching Court',
            tags: s.drillsCovered.take(3).toList(),
            session: s,
            isPast: s.sessionStatus == SessionStatus.completed ||
                s.canonicalStartDateTime.isBefore(now),
          ),
        );
      }

      // 2. My Open Play Schedule
      for (final op in coaching.myOpenPlaySessions) {
        final opEnd = op.dateTime.add(Duration(minutes: op.durationMinutes));
        final isPast = opEnd.isBefore(now);
        if (_showHistory != isPast) continue;

        final isHost = op.hostId == userId;
        events.add(
          _ScheduleEvent(
            id: 'open_${op.id}',
            type: _ScheduleEventType.openPlay,
            start: op.dateTime,
            end: opEnd,
            timeRange: TimeUtils.formatTimeRange(op.dateTime, opEnd),
            title: op.title,
            subtitle:
                '${op.courtName} • ${op.playerCount}/${op.maxPlayers} players',
            badgeLabel: isHost ? 'HOSTING' : 'OPEN PLAY',
            location: '${op.city} • ${op.skillBracket}',
            openPlay: op,
            isPast: isPast,
          ),
        );
      }

      // 3. My Court Bookings
      for (final b in coaching.userCourtBookings) {
        final isPast = b.endDateTime.isBefore(now);
        if (_showHistory != isPast) continue;

        events.add(
          _ScheduleEvent(
            id: 'court_${b.id}',
            type: _ScheduleEventType.court,
            start: b.startDateTime,
            end: b.endDateTime,
            timeRange: b.formattedTimeRange,
            title: b.courtName,
            subtitle:
                '${b.city} • ${b.durationLabel}${b.totalFee > 0 ? ' • ₱${b.totalFee.toInt()}' : ''}',
            badgeLabel: 'COURT BOOKING',
            location: b.notes.isNotEmpty ? b.notes : b.city,
            booking: b,
            isPast: isPast,
          ),
        );
      }
    }

    if (_showHistory) {
      events.sort((a, b) => b.start.compareTo(a.start));
    } else {
      events.sort((a, b) => a.start.compareTo(b.start));
    }

    return events;
  }

  Color _accentFor(_ScheduleEventType type) {
    switch (type) {
      case _ScheduleEventType.clientSession:
        return AppColors.primaryGreen;
      case _ScheduleEventType.groupCoaching:
        return const Color(0xFF8B5CF6); // Vibrant Purple for Group Clinics
      case _ScheduleEventType.courtTeam:
        return const Color(0xFF06B6D4); // Vibrant Cyan for Court Team
      case _ScheduleEventType.coaching:
        return AppColors.primaryGreen;
      case _ScheduleEventType.court:
        return const Color(0xFF60A5FA);
      case _ScheduleEventType.openPlay:
        return const Color(0xFFF59E0B);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final coaching = context.watch<CoachingProvider>();
    final isCoach = user?.role == UserRole.coach;

    final allEvents = _buildEvents(coaching, user?.uid ?? '', isCoach);

    // Counts for filter chips
    final clientCount = allEvents
        .where((e) => e.type == _ScheduleEventType.clientSession)
        .length;
    final groupCount = allEvents
        .where((e) => e.type == _ScheduleEventType.groupCoaching)
        .length;
    final courtTeamCount =
        allEvents.where((e) => e.type == _ScheduleEventType.courtTeam).length;
    final coachingCount =
        allEvents.where((e) => e.type == _ScheduleEventType.coaching).length;
    final courtCount =
        allEvents.where((e) => e.type == _ScheduleEventType.court).length;
    final openPlayCount =
        allEvents.where((e) => e.type == _ScheduleEventType.openPlay).length;

    final filtered = allEvents.where((e) {
      if (_filterToSelectedDay && !TimeUtils.isSameDay(e.start, _selectedDate)) {
        return false;
      }
      if (isCoach) {
        if (_categoryFilter == 'client') {
          return e.type == _ScheduleEventType.clientSession;
        }
        if (_categoryFilter == 'group') {
          return e.type == _ScheduleEventType.groupCoaching;
        }
        if (_categoryFilter == 'court_team') {
          return e.type == _ScheduleEventType.courtTeam;
        }
        if (_categoryFilter == 'hosted') {
          return e.type == _ScheduleEventType.openPlay;
        }
      } else {
        if (_categoryFilter == 'coaching') {
          return e.type == _ScheduleEventType.coaching;
        }
        if (_categoryFilter == 'court') {
          return e.type == _ScheduleEventType.court;
        }
        if (_categoryFilter == 'open_play') {
          return e.type == _ScheduleEventType.openPlay;
        }
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with Role-Specific Actions (Availability & Notifications)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Schedule',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isCoach
                              ? 'Client sessions, court team assignments & hosted events'
                              : 'Your coaching sessions, open play & court bookings',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isCoach) ...[
                    GestureDetector(
                      onTap: () => _showAvailabilityModal(context, coaching),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF06B6D4)
                                .withValues(alpha: 0.5),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 14,
                              color: Color(0xFF06B6D4),
                            ),
                            SizedBox(width: 5),
                            Text(
                              'Availability',
                              style: TextStyle(
                                color: Color(0xFF06B6D4),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  // Today button
                  GestureDetector(
                    onTap: () {
                      final now = DateTime.now();
                      setState(() {
                        _selectedDate = DateTime(now.year, now.month, now.day);
                        _weekStart = TimeUtils.startOfWeek(_selectedDate);
                        _filterToSelectedDay = false;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.today_rounded,
                            size: 14,
                            color: AppColors.primaryGreen,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Today',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Notifications / Schedule Alerts button
                  GestureDetector(
                    onTap: () => _showNotificationsModal(context, allEvents),
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(
                            Icons.notifications_outlined,
                            size: 17,
                            color: Colors.white,
                          ),
                          if (allEvents.isNotEmpty)
                            const Positioned(
                              right: -2,
                              top: -2,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AppColors.primaryGreen,
                                  shape: BoxShape.circle,
                                ),
                                child: SizedBox(width: 6, height: 6),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Horizontal Weekly Calendar Strip
            _buildWeeklyStrip(allEvents),
            const SizedBox(height: 12),

            // Category Filter Chips
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: isCoach
                    ? [
                        _buildFilterChip(
                          id: 'all',
                          label: 'All (${allEvents.length})',
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          id: 'client',
                          label: 'Private Coaching ($clientCount)',
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          id: 'group',
                          label: 'Group Coaching ($groupCount)',
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          id: 'court_team',
                          label: 'Team Assignments ($courtTeamCount)',
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          id: 'hosted',
                          label: 'Hosted Events ($openPlayCount)',
                        ),
                      ]
                    : [
                        _buildFilterChip(
                          id: 'all',
                          label: 'All (${allEvents.length})',
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          id: 'coaching',
                          label: 'Coaching Sessions ($coachingCount)',
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          id: 'open_play',
                          label: 'Open Play ($openPlayCount)',
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          id: 'court',
                          label: 'Court Bookings ($courtCount)',
                        ),
                      ],
              ),
            ),
            const SizedBox(height: 12),

            // Scope Header with Upcoming vs Schedule History Switch
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _filterToSelectedDay
                          ? '${TimeUtils.formatRelativeDayLabel(_selectedDate)} • ${DateFormat('MMM d, yyyy').format(_selectedDate)}'
                          : (_showHistory
                              ? 'Schedule History (${filtered.length})'
                              : 'Upcoming Schedule (${filtered.length})'),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (_filterToSelectedDay) ...[
                    GestureDetector(
                      onTap: () => setState(() => _filterToSelectedDay = false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.primaryGreen.withValues(alpha: 0.4),
                          ),
                        ),
                        child: const Text(
                          'Show All',
                          style: TextStyle(
                            color: AppColors.primaryGreen,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  // Upcoming vs History Segmented Toggle
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildHistoryPill(
                          label: 'Upcoming',
                          isSelected: !_showHistory,
                          onTap: () => setState(() => _showHistory = false),
                        ),
                        _buildHistoryPill(
                          label: 'History',
                          isSelected: _showHistory,
                          onTap: () => setState(() => _showHistory = true),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Chronological Vertical List of Events
            Expanded(
              child: filtered.isEmpty
                  ? _buildEmptySchedule(isCoach)
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 2, 20, 108),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        return _buildEventCard(context, filtered[index]);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryPill({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryGreen.withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
          border: isSelected
              ? Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.5))
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: isSelected ? AppColors.primaryGreen : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildWeeklyStrip(List<_ScheduleEvent> allEvents) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekEnd = _weekStart.add(const Duration(days: 6));
    final rangeLabel = _weekStart.month == weekEnd.month
        ? '${DateFormat('MMM d').format(_weekStart)} – ${DateFormat('d, yyyy').format(weekEnd)}'
        : '${DateFormat('MMM d').format(_weekStart)} – ${DateFormat('MMM d, yyyy').format(weekEnd)}';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 1.2),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () {
                  setState(() {
                    _weekStart = _weekStart.subtract(const Duration(days: 7));
                    _selectedDate = _weekStart;
                  });
                },
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.chevron_left_rounded,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
              ),
              Expanded(
                child: Text(
                  rangeLabel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  setState(() {
                    _weekStart = _weekStart.add(const Duration(days: 7));
                    _selectedDate = _weekStart;
                  });
                },
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: List.generate(7, (i) {
              final day = _weekStart.add(Duration(days: i));
              final isSelected =
                  _filterToSelectedDay && TimeUtils.isSameDay(day, _selectedDate);
              final isToday = TimeUtils.isSameDay(day, today);
              final dayEvents = allEvents
                  .where((e) => TimeUtils.isSameDay(e.start, day))
                  .toList();
              final dotTypes = dayEvents.map((e) => e.type).toSet().take(3);

              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      if (_filterToSelectedDay &&
                          TimeUtils.isSameDay(_selectedDate, day)) {
                        _filterToSelectedDay = false;
                      } else {
                        _selectedDate = day;
                        _filterToSelectedDay = true;
                      }
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryGreen
                          : (isToday
                              ? AppColors.primaryGreen.withValues(alpha: 0.12)
                              : Colors.transparent),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primaryGreen
                            : (isToday
                                ? AppColors.primaryGreen.withValues(alpha: 0.5)
                                : Colors.transparent),
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          DateFormat('E').format(day).substring(0, 3),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? AppColors.textOnNeon
                                : (isToday
                                    ? AppColors.primaryGreen
                                    : AppColors.textSecondary),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${day.day}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: isSelected
                                ? AppColors.textOnNeon
                                : (isToday ? Colors.white : Colors.white70),
                          ),
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 5,
                          child: dotTypes.isEmpty
                              ? const SizedBox(height: 5)
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: dotTypes.map((t) {
                                    return Container(
                                      width: 5,
                                      height: 5,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppColors.textOnNeon
                                            : _accentFor(t),
                                        shape: BoxShape.circle,
                                      ),
                                    );
                                  }).toList(),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({required String id, required String label}) {
    final isSelected = _categoryFilter == id;
    return GestureDetector(
      onTap: () => setState(() => _categoryFilter = id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryGreen : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primaryGreen : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: isSelected ? AppColors.textOnNeon : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildEventCard(BuildContext context, _ScheduleEvent event) {
    final accent = _accentFor(event.type);
    final dayLabel = TimeUtils.formatRelativeDayLabel(event.start);

    return GestureDetector(
      onTap: () {
        if (event.session != null) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  CoachingRoomDetailsScreen(roomId: event.session!.roomId),
            ),
          );
        } else if (event.booking != null) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  CourtDetailsScreen(courtId: event.booking!.courtId),
            ),
          );
        } else if (event.type == _ScheduleEventType.courtTeam &&
            event.listing != null &&
            event.court != null) {
          _showCourtTeamAssignmentDetails(context, event);
        } else if (event.type == _ScheduleEventType.groupCoaching &&
            event.listing != null) {
          _showGroupClinicDetails(context, event);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: accent.withValues(alpha: 0.38),
            width: 1.2,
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
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (event.type == _ScheduleEventType.clientSession) ...[
                        Icon(Icons.person_outline_rounded, size: 12, color: accent),
                        const SizedBox(width: 4),
                      ] else if (event.type == _ScheduleEventType.groupCoaching) ...[
                        Icon(Icons.groups_outlined, size: 12, color: accent),
                        const SizedBox(width: 4),
                      ] else if (event.type == _ScheduleEventType.courtTeam) ...[
                        Icon(Icons.stadium_outlined, size: 12, color: accent),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        event.badgeLabel,
                        style: TextStyle(
                          color: accent,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$dayLabel • ${event.timeRange}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (event.booking != null)
                  IconButton(
                    tooltip: 'Cancel Booking',
                    visualDensity: VisualDensity.compact,
                    onPressed: () =>
                        _confirmCancelBooking(context, event.booking!),
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                  )
                else if (event.session != null ||
                    event.booking != null ||
                    event.listing != null)
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 13,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              event.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              event.subtitle,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (event.location != null && event.location!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    event.type == _ScheduleEventType.court ||
                            event.type == _ScheduleEventType.courtTeam
                        ? Icons.location_on_outlined
                        : Icons.info_outline_rounded,
                    size: 13.5,
                    color: AppColors.textTertiary,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      event.location!,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textTertiary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (event.tags.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: event.tags
                    .map(
                      (tag) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          tag,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
            if (event.type == _ScheduleEventType.openPlay &&
                event.openPlay != null) ...[
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      showDigitalPaddleRackModal(
                        context,
                        session: event.openPlay!,
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryGreen,
                      side: BorderSide(
                        color: AppColors.primaryGreen.withValues(alpha: 0.5),
                      ),
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.sports_tennis_rounded, size: 14),
                    label: const Text(
                      'Paddle Rack',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () {
                      context
                          .read<CoachingProvider>()
                          .toggleJoinOpenPlay(event.openPlay!.id);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      side: const BorderSide(color: AppColors.border),
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Leave Open Play',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showCourtTeamAssignmentDetails(
    BuildContext context,
    _ScheduleEvent event,
  ) {
    final listing = event.listing;
    final court = event.court;
    if (listing == null || court == null) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF06B6D4).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'COURT COACHING TEAM',
                      style: TextStyle(
                        color: Color(0xFF06B6D4),
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    event.timeRange,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                listing.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${court.name} • Official Coaching Staff Assignment',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              if (listing.description.isNotEmpty) ...[
                Text(
                  listing.description,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Close'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                CourtDetailsScreen(courtId: court.id),
                          ),
                        );
                      },
                      icon: const Icon(Icons.stadium_rounded, size: 16),
                      label: const Text('View Court'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF06B6D4),
                        foregroundColor: AppColors.textOnNeon,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showGroupClinicDetails(
    BuildContext context,
    _ScheduleEvent event,
  ) {
    final listing = event.listing;
    if (listing == null) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF8B5CF6).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'GROUP COACHING CLINIC',
                      style: TextStyle(
                        color: Color(0xFF8B5CF6),
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    event.timeRange,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                listing.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${listing.venue} • ${listing.skillLevel} • ₱${listing.price.toInt()} per player',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.people_alt_rounded,
                      size: 20,
                      color: Color(0xFF8B5CF6),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Enrolled Roster: ${listing.bookedSlots} / ${listing.totalSlots} Players',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            listing.isFull
                                ? 'Clinic is fully booked'
                                : '${listing.slotsLeft} slots remaining open for booking',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Close'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Roster announcements sent to clinic participants.',
                            ),
                            backgroundColor: AppColors.surfaceVariant,
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 16,
                      ),
                      label: const Text('Message Roster'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8B5CF6),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAvailabilityModal(
    BuildContext context,
    CoachingProvider coaching,
  ) {
    final profile = coaching.myCoachProfile;
    final currentSchedule =
        profile?.availableSchedule ?? 'Mon - Sat 7:00 AM - 12:00 PM';
    bool isAcceptingBookings = profile?.isActive ?? true;
    final selectedDays = {'Mon', 'Wed', 'Fri', 'Sat'};

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFF06B6D4).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'COACH AVAILABILITY',
                          style: TextStyle(
                            color: Color(0xFF06B6D4),
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.tune_rounded,
                        size: 16,
                        color: Color(0xFF06B6D4),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Manage Coaching Availability',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Configure your weekly teaching schedule, daily time slots, and new booking status.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ACTIVE SCHEDULE SUMMARY',
                          style: TextStyle(
                            color: Color(0xFF06B6D4),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          currentSchedule,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Available Days of the Week',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      'Mon',
                      'Tue',
                      'Wed',
                      'Thu',
                      'Fri',
                      'Sat',
                      'Sun'
                    ].map((day) {
                      final isSelected = selectedDays.contains(day);
                      return FilterChip(
                        label: Text(day),
                        selected: isSelected,
                        onSelected: (val) {
                          setModalState(() {
                            if (val) {
                              selectedDays.add(day);
                            } else {
                              selectedDays.remove(day);
                            }
                          });
                        },
                        selectedColor: const Color(0xFF06B6D4),
                        backgroundColor: AppColors.surfaceVariant,
                        labelStyle: TextStyle(
                          color: isSelected
                              ? AppColors.textOnNeon
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                        checkmarkColor: AppColors.textOnNeon,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(
                            color: isSelected
                                ? const Color(0xFF06B6D4)
                                : AppColors.border,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Operating Hours Range',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 16,
                          color: Color(0xFF06B6D4),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '7:00 AM – 12:00 PM & 4:00 PM – 9:00 PM',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Accepting New Client Bookings',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'Allow students to request 1-on-1 coaching programs & clinics',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    value: isAcceptingBookings,
                    activeThumbColor: AppColors.primaryGreen,
                    onChanged: (val) {
                      setModalState(() => isAcceptingBookings = val);
                    },
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textSecondary,
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            final coach = profile;
                            if (coach != null) {
                              final updated = CoachProfile(
                                userId: coach.userId,
                                displayName: coach.displayName,
                                photoUrl: coach.photoUrl,
                                city: coach.city,
                                yearsExperience: coach.yearsExperience,
                                specialties: coach.specialties,
                                skillLevels: coach.skillLevels,
                                hourlyRate: coach.hourlyRate,
                                bio: coach.bio,
                                availableSchedule:
                                    '${selectedDays.join(', ')} 7:00 AM - 9:00 PM',
                                isActive: isAcceptingBookings,
                              );
                              await coaching.saveMyCoachProfile(updated);
                            }
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Coach availability schedule updated successfully!',
                                  ),
                                  backgroundColor: AppColors.surfaceVariant,
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF06B6D4),
                            foregroundColor: AppColors.textOnNeon,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Save Availability',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showNotificationsModal(
    BuildContext context,
    List<_ScheduleEvent> allEvents,
  ) {
    final upcomingEvents =
        allEvents.where((e) => !e.isPast).take(5).toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Row(
                children: [
                  Icon(
                    Icons.notifications_active_rounded,
                    size: 20,
                    color: AppColors.primaryGreen,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Schedule Notifications & Reminders',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Upcoming session alerts, booking confirmations & game reminders',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 14),
              if (upcomingEvents.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Center(
                    child: Text(
                      'No pending schedule notifications. You are all up to date!',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                )
              else
                ...upcomingEvents.map((e) {
                  IconData iconData = Icons.calendar_today_rounded;
                  Color iconColor = AppColors.primaryGreen;
                  if (e.type == _ScheduleEventType.court) {
                    iconData = Icons.stadium_rounded;
                    iconColor = const Color(0xFF60A5FA);
                  } else if (e.type == _ScheduleEventType.openPlay) {
                    iconData = Icons.sports_tennis_rounded;
                    iconColor = const Color(0xFFF59E0B);
                  } else if (e.type == _ScheduleEventType.courtTeam) {
                    iconData = Icons.business_center_rounded;
                    iconColor = const Color(0xFF06B6D4);
                  } else if (e.type == _ScheduleEventType.groupCoaching) {
                    iconData = Icons.groups_rounded;
                    iconColor = const Color(0xFF8B5CF6);
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: iconColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(iconData, size: 16, color: iconColor),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                e.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${TimeUtils.formatRelativeDayLabel(e.start)} • ${e.timeRange}',
                                style: const TextStyle(
                                  color: AppColors.primaryGreen,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                e.subtitle,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: AppColors.textOnNeon,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Dismiss All',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmCancelBooking(
    BuildContext context,
    CourtBooking booking,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Cancel Court Reservation?',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Cancel your ${booking.durationLabel} court booking at ${booking.courtName} (${TimeUtils.formatRelativeDayLabel(booking.startDateTime)}, ${booking.formattedTimeRange})?',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep Booking'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.dangerRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('Cancel Court'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      await context.read<CoachingProvider>().cancelCourtBooking(booking.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Cancelled ${booking.courtName} reservation.'),
          backgroundColor: AppColors.surfaceVariant,
        ),
      );
    }
  }

  Widget _buildEmptySchedule(bool isCoach) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(
                Icons.event_available_rounded,
                size: 36,
                color: AppColors.primaryGreen,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _filterToSelectedDay
                  ? 'No events on ${DateFormat('EEE, MMM d').format(_selectedDate)}'
                  : (_showHistory ? 'No Past Events' : 'No Upcoming Events'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isCoach
                  ? 'Add student training sessions in Programs, host events in Explore, or check your court coaching staff assignments.'
                  : 'Reserve a court or join Open Play from Explore, or schedule training in Programs.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            if (_filterToSelectedDay) ...[
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: () => setState(() => _filterToSelectedDay = false),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryGreen,
                  side: const BorderSide(color: AppColors.primaryGreen),
                ),
                child: const Text('View All Events'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
