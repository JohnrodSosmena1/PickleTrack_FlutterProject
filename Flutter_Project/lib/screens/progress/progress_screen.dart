import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/skill_bar.dart';
import '../../core/widgets/status_badge.dart';
import '../../core/widgets/empty_state.dart';
import '../../models/coaching_room.dart';
import '../../models/drill_result.dart';
import '../../models/match_record.dart';
import '../../providers/auth_provider.dart';
import '../../providers/coaching_provider.dart';
import '../rooms/rooms_screen.dart';
import '../shared/drill_library_screen.dart';
import 'widgets/log_match_modal.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  int _selectedTab = 0; // 0 = Skills, 1 = Drill Accuracy, 2 = Goals, 3 = Matches
  String? _selectedRoomId;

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
    final isCoach = context.watch<AuthProvider>().isCoach;
    final coaching = context.watch<CoachingProvider>();
    final rooms = coaching.analyticsRooms.isNotEmpty
        ? coaching.analyticsRooms
        : coaching.allUserRooms;
    final selectedRoom = _resolveRoom(rooms);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Progress'),
        actions: [
          if (_selectedTab == 3)
            TextButton.icon(
              onPressed: () => showLogMatchModal(context),
              icon: const Icon(Icons.add_circle_outline, size: 18, color: AppColors.primaryGreen),
              label: const Text(
                'Log Match',
                style: TextStyle(
                  color: AppColors.primaryGreen,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Segmented Tabs: Skills | Drill Accuracy | Goals | Matches
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Container(
              height: 46,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  _tabButton(0, 'Skills'),
                  _tabButton(1, 'Drill Accuracy'),
                  _tabButton(2, 'Goals'),
                  _tabButton(3, 'Matches'),
                ],
              ),
            ),
          ),

          // Multi-room selector (useful for coaches with multiple students or players in multiple rooms)
          if (rooms.length > 1 && _selectedTab != 3)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: rooms.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final room = rooms[index];
                    final isSelected = selectedRoom?.id == room.id;
                    final label = isCoach ? room.playerName : room.programName;
                    return ChoiceChip(
                      selected: isSelected,
                      label: Text(label),
                      labelStyle: TextStyle(
                        color: isSelected ? AppColors.deepNavy : AppColors.textSecondary,
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        fontSize: 12,
                      ),
                      backgroundColor: AppColors.surface,
                      selectedColor: AppColors.neonLimeCard,
                      side: BorderSide(
                        color: isSelected ? AppColors.neonLimeCard : AppColors.border,
                      ),
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _selectedRoomId = room.id),
                    );
                  },
                ),
              ),
            ),

          Expanded(
            child: RefreshIndicator(
              color: AppColors.primaryGreen,
              backgroundColor: AppColors.surface,
              onRefresh: () => coaching.refreshData(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
                child: _selectedTab == 0
                    ? _buildSkillsTab(coaching, selectedRoom?.id)
                    : _selectedTab == 1
                        ? _buildAccuracyTab(coaching, selectedRoom?.id)
                        : _selectedTab == 2
                            ? _buildGoalsTab(selectedRoom)
                            : _buildMatchesTab(coaching),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabButton(int index, String title) {
    final isSelected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.neonLimeCard : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 11.5,
                color: isSelected ? AppColors.deepNavy : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSkillsTab(CoachingProvider coaching, String? roomId) {
    if (roomId == null) {
      return EmptyState(
        icon: Icons.insights_rounded,
        title: 'No Coaching Room Yet',
        description: 'Join a coaching room for skill assessments, or track solo drills and match scores in the other tabs.',
        buttonText: 'View Rooms',
        onButtonPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const RoomsScreen()),
          );
        },
      );
    }

    final latestEval = coaching.getLatestEvaluation(roomId);
    final initialEval = coaching.getInitialEvaluation(roomId);

    if (latestEval == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: Text(
            'No skill evaluation recorded yet.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Overall Score Card (Sleek dark navy card with neon lime score)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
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
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            latestEval.overallScore.toStringAsFixed(1),
                            style: const TextStyle(
                              color: AppColors.neonLimeCard,
                              fontSize: 38,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            '/ 10',
                            style: TextStyle(
                              color: AppColors.textTertiary,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (initialEval != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Started at ${initialEval.overallScore.toStringAsFixed(1)} (+${(latestEval.overallScore - initialEval.overallScore).toStringAsFixed(1)})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.primaryGreen,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                flex: 2,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: StatusBadge.forPlayerLevel(latestEval.assignedLevel),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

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
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            children: latestEval.skillRatings.entries.map((entry) {
              final initialRating = initialEval?.skillRatings[entry.key];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: SkillBar(
                  skillName: entry.key,
                  currentRating: entry.value,
                  previousRating: initialRating,
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildAccuracyTab(CoachingProvider coaching, String? roomId) {
    final Map<String, DrillResult> byId = {};
    if (roomId != null) {
      for (final r in coaching.getDrillResultsForRoom(roomId)) {
        byId[r.id] = r;
      }
    }
    for (final r in coaching.userDrillResults) {
      byId[r.id] = r;
    }
    final results = byId.values.toList();

    if (results.isEmpty) {
      return Column(
        children: [
          EmptyState(
            icon: Icons.track_changes_rounded,
            title: 'No Drill Results Yet',
            description: 'Log solo drill reps from the Drill Library or wait for your coach to record session accuracy.',
            buttonText: 'Practice Drill Solo',
            onButtonPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DrillLibraryScreen()),
              );
            },
          ),
        ],
      );
    }

    final Map<String, List<DrillResult>> grouped = {};
    for (final r in results) {
      grouped.putIfAbsent(r.drillName, () => []).add(r);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'Average Drill Accuracy',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const DrillLibraryScreen()),
                );
              },
              icon: const Icon(Icons.fitness_center_rounded, size: 16, color: AppColors.primaryGreen),
              label: const Text(
                'Practice Drill Solo',
                style: TextStyle(
                  color: AppColors.primaryGreen,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            children: grouped.entries.map((entry) {
              final logs = entry.value;
              final avg = logs.map((r) => r.accuracy).reduce((a, b) => a + b) / logs.length;
              final soloCount = logs.where((r) => r.isSolo).length;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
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
                              Text(
                                entry.key,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                soloCount > 0
                                    ? '${logs.length} ${logs.length == 1 ? 'log' : 'logs'} · $soloCount solo'
                                    : '${logs.length} ${logs.length == 1 ? 'session' : 'sessions'}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${avg.toInt()}%',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: (avg / 100).clamp(0.0, 1.0),
                        minHeight: 8,
                        backgroundColor: AppColors.surfaceVariant,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryGreen),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildGoalsTab(CoachingRoom? room) {
    if (room == null) {
      return EmptyState(
        icon: Icons.flag_rounded,
        title: 'No Coaching Goals Yet',
        description: 'Join or create a coaching room to track structured training milestones and goals.',
        buttonText: 'View Rooms',
        onButtonPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const RoomsScreen()),
          );
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Program Goals',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),

        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _goalItem(room.mainGoal, isPrimary: true),
              const SizedBox(height: 10),
              Container(height: 1, color: AppColors.border),
              const SizedBox(height: 10),
              ...room.secondaryGoals.map((g) => _goalItem(g)),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildMatchesTab(CoachingProvider coaching) {
    final matches = coaching.userMatches;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ESTIMATED RATING',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      coaching.estimatedRating.toStringAsFixed(2),
                      style: const TextStyle(
                        color: AppColors.neonLimeCard,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Record: ${coaching.totalWins}W - ${coaching.totalLosses}L',
                      style: const TextStyle(
                        color: AppColors.primaryGreen,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.neonLimeCard,
                  foregroundColor: AppColors.deepNavy,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                onPressed: () => showLogMatchModal(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text(
                  'Log Match',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Match History',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        if (matches.isEmpty)
          EmptyState(
            icon: Icons.scoreboard_outlined,
            title: 'No Matches Logged Yet',
            description: 'Log singles or doubles matches to track win rate and your estimated DUPR-style skill rating.',
            buttonText: 'Log Your First Match',
            onButtonPressed: () => showLogMatchModal(context),
          )
        else
          ...matches.map((match) => _buildMatchCard(coaching, match)),
      ],
    );
  }

  Widget _buildMatchCard(CoachingProvider coaching, MatchRecord match) {
    final isWin = match.won;
    final deltaPrefix = match.ratingDelta >= 0 ? '+' : '';
    final opponentsText = match.opponentNames.isNotEmpty
        ? 'vs ${match.opponentNames.join(', ')}'
        : 'Opponent recorded';

    return Container(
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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isWin
                      ? AppColors.primaryGreen.withValues(alpha: 0.16)
                      : const Color(0xFF3B1D24),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isWin ? 'WON' : 'LOST',
                  style: TextStyle(
                    color: isWin ? AppColors.primaryGreen : const Color(0xFFF87171),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    match.matchType,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  match.scoreSummary,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                padding: const EdgeInsets.only(left: 8),
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.textTertiary),
                tooltip: 'Delete match',
                onPressed: () async {
                  await coaching.deleteMatch(match.id);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Match removed.')),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            match.partnerName != null && match.partnerName!.isNotEmpty
                ? 'Partner: ${match.partnerName} · $opponentsText'
                : opponentsText,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${DateFormat('MMM d, yyyy').format(match.playedAt)}${match.venue.isNotEmpty ? ' · ${match.venue}' : ''}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '$deltaPrefix${match.ratingDelta.toStringAsFixed(2)} est.',
                style: TextStyle(
                  color: match.ratingDelta >= 0
                      ? AppColors.primaryGreen
                      : const Color(0xFFF87171),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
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
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _goalItem(String text, {bool isPrimary = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isPrimary ? Icons.stars_rounded : Icons.check_circle_rounded,
            color: isPrimary ? AppColors.primaryGreen : AppColors.textSecondary,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isPrimary ? FontWeight.w700 : FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
