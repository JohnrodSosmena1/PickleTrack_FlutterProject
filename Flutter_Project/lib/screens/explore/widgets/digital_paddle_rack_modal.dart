import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/open_play_session.dart';
import '../../../providers/coaching_provider.dart';

/// Shows the interactive Digital Paddle Rack modal for an Open Play session.
/// Mirrors real-world pickleball court paddle queues ("4 on / 4 off" rotation).
Future<void> showDigitalPaddleRackModal(
  BuildContext context, {
  required OpenPlaySession session,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => DigitalPaddleRackSheet(session: session),
  );
}

class DigitalPaddleRackSheet extends StatefulWidget {
  final OpenPlaySession session;

  const DigitalPaddleRackSheet({super.key, required this.session});

  @override
  State<DigitalPaddleRackSheet> createState() => _DigitalPaddleRackSheetState();
}

class _DigitalPaddleRackSheetState extends State<DigitalPaddleRackSheet> {
  String _selectedPaddle = 'Joola Perseus 16mm';

  final List<String> _availablePaddles = [
    'Joola Perseus 16mm',
    'Selkirk Vanguard Control',
    'CRBN 1X 14mm Power',
    'Paddletek Bantam ALW-C',
    'Engage Pursuit Pro EX',
    'Diadem Warrior Edge',
  ];

  @override
  Widget build(BuildContext context) {
    final coaching = context.watch<CoachingProvider>();
    final queue = coaching.getPaddleQueue(widget.session.id);
    final inQueue = coaching.isUserInPaddleQueue(widget.session.id);
    final queuePos = coaching.getPaddleQueuePosition(widget.session.id);

    final onCourtPlayers = queue.where((p) => p['status'] == 'on_court').toList();
    final nextUpPlayers = queue.where((p) => p['status'] == 'next_up').toList();
    final inRackPlayers = queue.where((p) => p['status'] == 'in_rack').toList();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.sports_tennis_rounded,
                    color: AppColors.primaryGreen,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Digital Paddle Rack',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.session.courtName} • ${widget.session.title}',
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
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(color: AppColors.border, height: 1),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                // Rotation Mode Pill
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.primaryGreen.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.sync_rounded, color: AppColors.primaryGreen, size: 18),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Rotation Mode: 4 On / 4 Off (Games to 11)',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'LIVE QUEUE',
                          style: TextStyle(
                            color: AppColors.primaryGreen,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Section 1: Active On-Court
                _buildSectionHeader(
                  title: 'On Court (Court 1)',
                  count: onCourtPlayers.length,
                  icon: Icons.sports_tennis_rounded,
                  accentColor: AppColors.primaryGreen,
                ),
                const SizedBox(height: 8),
                if (onCourtPlayers.isEmpty)
                  _buildEmptySection('No active match right now. First 4 in rack will start!')
                else
                  ...onCourtPlayers.map((p) => _buildPaddleTile(p, isCurrentCourt: true)),
                const SizedBox(height: 18),

                // Section 2: Next Up on Deck
                _buildSectionHeader(
                  title: 'Next Up On Deck',
                  count: nextUpPlayers.length,
                  icon: Icons.hourglass_top_rounded,
                  accentColor: const Color(0xFF06B6D4),
                ),
                const SizedBox(height: 8),
                if (nextUpPlayers.isEmpty)
                  _buildEmptySection('No players on deck yet. Place paddle in rack below!')
                else
                  ...nextUpPlayers.map((p) => _buildPaddleTile(p, isNextUp: true)),
                const SizedBox(height: 18),

                // Section 3: In Rack Waiting List
                _buildSectionHeader(
                  title: 'In Rack Queue',
                  count: inRackPlayers.length,
                  icon: Icons.format_list_numbered_rounded,
                  accentColor: AppColors.textSecondary,
                ),
                const SizedBox(height: 8),
                if (inRackPlayers.isEmpty)
                  _buildEmptySection('Queue rack is clear.')
                else
                  ...inRackPlayers.map((p) => _buildPaddleTile(p)),
              ],
            ),
          ),

          // Bottom Bar for Player & Host
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (inQueue) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_rounded, color: AppColors.primaryGreen, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            queuePos <= 4
                                ? 'You are on Court 1! Match in progress.'
                                : 'You are in line: Queue position #$queuePos',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => coaching.leavePaddleQueue(widget.session.id),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFEF4444),
                            side: const BorderSide(color: Color(0xFFEF4444)),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('Leave Queue'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => coaching.rotatePaddleQueue(widget.session.id),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.surfaceVariant,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.rotate_right_rounded, size: 16),
                          label: const Text('Rotate Court'),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  // Paddle selection row
                  Row(
                    children: [
                      const Text(
                        'Your Paddle:',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _availablePaddles.contains(_selectedPaddle)
                                  ? _selectedPaddle
                                  : _availablePaddles.first,
                              dropdownColor: AppColors.surface,
                              isDense: true,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                              items: _availablePaddles.toSet().map((p) {
                                return DropdownMenuItem(value: p, child: Text(p));
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) setState(() => _selectedPaddle = val);
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        coaching.joinPaddleQueue(
                          widget.session.id,
                          paddleModel: _selectedPaddle,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: AppColors.textOnNeon,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: const Text(
                        'Place My Paddle in Rack',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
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

  Widget _buildSectionHeader({
    required String title,
    required int count,
    required IconData icon,
    required Color accentColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: accentColor),
        const SizedBox(width: 6),
        Text(
          title,
          style: TextStyle(
            color: accentColor,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              color: accentColor,
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaddleTile(
    Map<String, dynamic> item, {
    bool isCurrentCourt = false,
    bool isNextUp = false,
  }) {
    final name = item['userName'] as String? ?? 'Player';
    final paddle = item['paddleModel'] as String? ?? 'Paddle';
    final rating = (item['rating'] as num?)?.toDouble() ?? 3.5;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCurrentCourt
              ? AppColors.primaryGreen.withValues(alpha: 0.4)
              : (isNextUp ? const Color(0xFF06B6D4).withValues(alpha: 0.4) : AppColors.border),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: isCurrentCourt
                ? AppColors.primaryGreen
                : (isNextUp ? const Color(0xFF06B6D4) : const Color(0xFF1E293B)),
            child: Text(
              name.isNotEmpty ? name[0] : 'P',
              style: TextStyle(
                color: (isCurrentCourt || isNextUp) ? AppColors.textOnNeon : Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  paddle,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${rating.toStringAsFixed(2)} DUPR',
              style: const TextStyle(
                color: AppColors.primaryGreen,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySection(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Text(
          message,
          style: const TextStyle(color: AppColors.textTertiary, fontSize: 11.5),
        ),
      ),
    );
  }
}
