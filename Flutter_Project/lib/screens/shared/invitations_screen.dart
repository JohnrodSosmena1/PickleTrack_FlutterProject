import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/coaching_request.dart';
import '../../models/invitation.dart';
import '../../providers/coaching_provider.dart';
import '../../providers/auth_provider.dart';
import '../rooms/create_room_screen.dart';

class InvitationsScreen extends StatelessWidget {
  const InvitationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final coaching = context.watch<CoachingProvider>();
    final auth = context.watch<AuthProvider>();
    final currentUserId = auth.currentUser?.uid ?? '';
    final isCoach = auth.isCoach;
    final invitations = coaching.userInvitations;
    final requests = isCoach ? coaching.pendingCoachRequests : coaching.playerRequests;
    final isEmpty = invitations.isEmpty && requests.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inbox & Invitations'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt_1_rounded, color: AppColors.primaryGreen),
            tooltip: 'Invite to Room',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CreateRoomScreen()),
              );
            },
          ),
        ],
      ),
      body: isEmpty
          ? EmptyState(
              icon: Icons.mail_outline_rounded,
              title: 'Inbox is Empty',
              description: isCoach
                  ? 'Room invitations and incoming student coaching/clinic requests will appear here.'
                  : 'Room invitations and coaching request updates will appear here.',
              buttonText: 'Create Room / Invite',
              onButtonPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CreateRoomScreen()),
                );
              },
            )
          : RefreshIndicator(
              color: AppColors.primaryGreen,
              backgroundColor: AppColors.surface,
              onRefresh: () => coaching.refreshData(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (requests.isNotEmpty) ...[
                    Text(
                      isCoach ? 'Incoming Coaching & Clinic Requests' : 'My Coaching Requests',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...requests.map(
                      (req) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _CoachingRequestCard(request: req, isCoachView: isCoach),
                      ),
                    ),
                    if (invitations.isNotEmpty) const SizedBox(height: 8),
                  ],
                  if (invitations.isNotEmpty) ...[
                    const Text(
                      'Coaching Room Invitations',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...invitations.map((inv) {
                      final isRecipient =
                          inv.playerId == currentUserId || inv.playerEmail == auth.currentUser?.email;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _InvitationCard(invitation: inv, isRecipient: isRecipient),
                      );
                    }),
                  ],
                ],
              ),
            ),
    );
  }
}

class _InvitationCard extends StatelessWidget {
  final Invitation invitation;
  final bool isRecipient;

  const _InvitationCard({
    required this.invitation,
    required this.isRecipient,
  });

  @override
  Widget build(BuildContext context) {
    final coaching = context.read<CoachingProvider>();
    final isPending = invitation.isPending;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ProfileAvatar(
                  name: isRecipient ? invitation.coachName : invitation.playerName,
                  imageUrl: isRecipient ? invitation.coachAvatarUrl : null,
                  radius: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRecipient ? invitation.coachName : invitation.playerName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isRecipient ? 'Invited You to Train' : 'Invited by You',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge.forInvitation(invitation.status),
              ],
            ),
            const Divider(height: 24),
            _infoRow('Program', invitation.proposedProgramName),
            const SizedBox(height: 6),
            _infoRow('Duration', invitation.proposedDuration),
            const SizedBox(height: 6),
            _infoRow('Proposed Start', DateFormatter.formatShort(invitation.proposedStartDate)),
            if (invitation.message != null && invitation.message!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Text(
                  '"${invitation.message}"',
                  style: const TextStyle(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ),
            ],
            // Accept / Decline Buttons (Mockup Screen 14)
            if (isPending) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        await coaching.declineInvitation(invitation.id);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Invitation declined.')),
                          );
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.dangerRed,
                        side: const BorderSide(color: AppColors.dangerRed),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Decline', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        await coaching.acceptInvitation(invitation.id);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Invitation accepted! Coaching Room is now active.'),
                              backgroundColor: AppColors.primaryGreen,
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.neonLimeCard,
                        foregroundColor: AppColors.deepNavy,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Accept', style: TextStyle(fontWeight: FontWeight.w800)),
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

  Widget _infoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
      ],
    );
  }
}

class _CoachingRequestCard extends StatelessWidget {
  final CoachingRequest request;
  final bool isCoachView;

  const _CoachingRequestCard({
    required this.request,
    required this.isCoachView,
  });

  @override
  Widget build(BuildContext context) {
    final coaching = context.read<CoachingProvider>();
    final Color statusColor;
    final String statusLabel;
    switch (request.status) {
      case CoachingRequestStatus.accepted:
        statusColor = AppColors.primaryGreen;
        statusLabel = 'Accepted';
        break;
      case CoachingRequestStatus.declined:
        statusColor = AppColors.dangerRed;
        statusLabel = 'Declined';
        break;
      case CoachingRequestStatus.pending:
        statusColor = const Color(0xFFFBBF24);
        statusLabel = 'Pending';
        break;
    }

    return Container(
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
              ProfileAvatar(
                name: isCoachView ? request.playerName : request.coachName,
                radius: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.targetTitle,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      isCoachView
                          ? 'From ${request.playerName}'
                          : 'Coach: ${request.coachName}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${request.preferredSchedule} · ${request.skillLevel}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          if (request.message != null && request.message!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '"${request.message}"',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          if (isCoachView && request.isPending) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      await coaching.declineCoachingRequest(request.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Request declined.')),
                        );
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Decline', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      await coaching.acceptCoachingRequest(request.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Request accepted! Coaching Room updated.'),
                            backgroundColor: AppColors.primaryGreen,
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.neonLimeCard,
                      foregroundColor: AppColors.deepNavy,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Accept & Create Room', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
