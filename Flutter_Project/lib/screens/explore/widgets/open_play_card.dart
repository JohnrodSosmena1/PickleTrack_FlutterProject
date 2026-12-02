import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/open_play_session.dart';
import 'digital_paddle_rack_modal.dart';

class OpenPlayCard extends StatelessWidget {
  final OpenPlaySession session;
  final String currentUserId;
  final VoidCallback onToggleJoin;

  const OpenPlayCard({
    super.key,
    required this.session,
    required this.currentUserId,
    required this.onToggleJoin,
  });

  @override
  Widget build(BuildContext context) {
    final isJoined = session.hasJoined(currentUserId);
    final isHost = session.hostId == currentUserId;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.deepNavySurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isJoined
              ? AppColors.neonLimeCard.withValues(alpha: 0.6)
              : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.neonLimeCard,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      session.skillBracket.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppColors.deepNavy,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                session.feePerPlayer <= 0
                    ? 'FREE'
                    : '₱${session.feePerPlayer.toStringAsFixed(0)}/player',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            session.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.location_on_outlined,
                  size: 14, color: Colors.white70),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${session.courtName} • ${session.city}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.schedule, size: 14, color: Colors.white70),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  DateFormat('EEE, MMM d • h:mm a').format(session.dateTime),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Hosted by ${isHost ? 'You' : session.hostName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.neonLimeCard.withValues(alpha: 0.9),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (session.notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              session.notes,
              style: const TextStyle(color: Color(0xFFD6E0EC), fontSize: 12),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.groups_2_outlined,
                size: 16,
                color: session.isFull ? Colors.orangeAccent : AppColors.neonLimeCard,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${session.playerCount}/${session.maxPlayers} players • ${session.spotsLeft} left',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => showDigitalPaddleRackModal(context, session: session),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryGreen,
                    side: BorderSide(
                      color: AppColors.primaryGreen.withValues(alpha: 0.5),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.sports_tennis_rounded, size: 14),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Paddle Rack',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: (!isJoined && session.isFull) ? null : onToggleJoin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isJoined
                        ? Colors.white.withValues(alpha: 0.14)
                        : AppColors.neonLimeCard,
                    foregroundColor:
                        isJoined ? Colors.white : AppColors.deepNavy,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      isJoined
                          ? (isHost ? 'Joined (Host)' : 'Leave')
                          : session.isFull
                              ? 'Full'
                              : 'Join Game',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
