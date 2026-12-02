import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/time_utils.dart';
import '../../models/coach_profile.dart';
import '../../models/court.dart';
import '../../providers/auth_provider.dart';
import '../../providers/coaching_provider.dart';
import 'coach_profile_screen.dart';
import 'widgets/apply_to_court_modal.dart';

class CourtDetailsScreen extends StatelessWidget {
  final String courtId;

  const CourtDetailsScreen({super.key, required this.courtId});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isCoach = auth.isCoach;
    final coaching = context.watch<CoachingProvider>();
    final court = coaching.getCourt(courtId);
    final hasApplied = isCoach && court != null && coaching.hasCoachAppliedToCourt(court.id);

    if (court == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF070E1A),
        appBar: AppBar(
          backgroundColor: const Color(0xFF070E1A),
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: const Center(
          child: Text(
            'Court details not found',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    final affiliatedCoaches = coaching.getCoachesForCourt(court);

    return Scaffold(
      backgroundColor: const Color(0xFF070E1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF070E1A),
        elevation: 0,
        title: const Text(
          'Court Details',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Venue Banner / Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xFF0E1A2E),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFF1B2B45), width: 1.2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF13283E),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.35)),
                        ),
                        child: Text(
                          court.city,
                          style: const TextStyle(
                            color: AppColors.primaryGreen,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        '₱${court.hourlyRate.toInt()} / hr',
                        style: const TextStyle(
                          color: AppColors.primaryGreen,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    court.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.location_on_rounded, size: 14, color: AppColors.primaryGreen),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          court.address,
                          style: const TextStyle(
                            color: Color(0xFFC8D4E6),
                            fontSize: 13,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Court Specs Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF0E1A2E),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF1B2B45), width: 1.2),
              ),
              child: Column(
                children: [
                  _buildSpecRow(
                    Icons.sports_tennis_rounded,
                    'Available Courts',
                    '${court.courtCount} dedicated pickleball courts',
                  ),
                  const Divider(color: Color(0xFF1B2B45), height: 24),
                  _buildSpecRow(
                    Icons.access_time_rounded,
                    'Operating Hours',
                    'Open daily ${court.operatingHours}',
                  ),
                  const Divider(color: Color(0xFF1B2B45), height: 24),
                  _buildSpecRow(
                    Icons.payments_outlined,
                    'Standard Court Rate',
                    '₱${court.hourlyRate.toInt()} per hour (advance reservation)',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Facilities & Amenities
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF0E1A2E),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF1B2B45), width: 1.2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.check_circle_outline_rounded, size: 16, color: AppColors.primaryGreen),
                      SizedBox(width: 6),
                      Text(
                        'Facilities & Amenities',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF101E33),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF06B6D4).withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.layers_rounded, size: 13, color: Color(0xFF06B6D4)),
                            const SizedBox(width: 6),
                            Text(
                              court.surfaceType,
                              style: const TextStyle(
                                color: Color(0xFF06B6D4),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF101E33),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.grid_on_rounded, size: 13, color: Color(0xFFF59E0B)),
                            const SizedBox(width: 6),
                            Text(
                              court.netType,
                              style: const TextStyle(
                                color: Color(0xFFF59E0B),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...court.facilities.map((fac) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF101E33),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFF1E3250)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.done_rounded, size: 13, color: AppColors.primaryGreen),
                              const SizedBox(width: 6),
                              Text(
                                fac,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ],
              ),
            ),
            if (isCoach && court.isHiringCoaches) ...[
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F261C),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.4), width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGreen,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'LOOKING FOR COACHES • ${court.coachOpenings} OPENINGS',
                            style: const TextStyle(
                              color: Color(0xFF070E1A),
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      court.hiringRole,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.payments_outlined, size: 15, color: AppColors.primaryGreen),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            court.coachCompensation,
                            style: const TextStyle(
                              color: Color(0xFFE2E8F0),
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.verified_outlined, size: 15, color: Color(0xFF06B6D4)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            court.hiringRequirements,
                            style: const TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),

            // Affiliated Coaches
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Affiliated Coaches',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${affiliatedCoaches.length} Available',
                  style: const TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (affiliatedCoaches.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF0E1A2E),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF1B2B45)),
                ),
                child: const Text(
                  'No coaches currently affiliated with this court facility.',
                  style: TextStyle(color: Color(0xFFC8D4E6), fontSize: 13),
                ),
              )
            else
              ...affiliatedCoaches.map((c) => _buildCoachItem(context, c)),

            const SizedBox(height: 90),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
          decoration: const BoxDecoration(
            color: Color(0xFF0E1A2E),
            border: Border(top: BorderSide(color: Color(0xFF1B2B45))),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isCoach ? court.hiringRole : '₱${court.hourlyRate.toInt()} / hour',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      isCoach
                          ? court.coachCompensation
                          : '${court.courtCount} courts available',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isCoach ? AppColors.primaryGreen : AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: isCoach ? FontWeight.w700 : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (isCoach)
                hasApplied
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF13283E),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.5)),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle_rounded, color: AppColors.primaryGreen, size: 18),
                            SizedBox(width: 8),
                            Text(
                              'Applied (Reviewing)',
                              style: TextStyle(
                                color: AppColors.primaryGreen,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ElevatedButton.icon(
                        onPressed: () => ApplyToCourtModal.show(context, court),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.neonLimeCard,
                          foregroundColor: const Color(0xFF070E1A),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: const Text(
                          'Apply as Coach',
                          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                        ),
                      )
              else
                ElevatedButton.icon(
                  onPressed: () => _showReserveCourtSheet(context, court),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: AppColors.textOnNeon,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.event_available_rounded, size: 18),
                  label: const Text(
                    'Reserve Court',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showReserveCourtSheet(BuildContext context, Court court) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    int selectedDayOffset = 1; // Default Tomorrow
    String selectedTimeSlot = '6:00 PM';
    int durationMinutes = 60;
    final notesController = TextEditingController();
    final timeSlots = ['7:00 AM', '9:00 AM', '4:00 PM', '6:00 PM', '8:00 PM'];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final targetDay = today.add(Duration(days: selectedDayOffset));
            final totalFee = court.hourlyRate * (durationMinutes / 60.0);

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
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
                    const SizedBox(height: 14),
                    Text(
                      'Reserve ${court.name}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${court.city} • ₱${court.hourlyRate.toInt()}/hr',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Select Date',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: 7,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, index) {
                          final day = today.add(Duration(days: index));
                          final isSelected = selectedDayOffset == index;
                          final label = index == 0
                              ? 'Today'
                              : index == 1
                                  ? 'Tomorrow'
                                  : DateFormat('EEE d').format(day);
                          return ChoiceChip(
                            label: Text(label),
                            selected: isSelected,
                            onSelected: (_) =>
                                setModalState(() => selectedDayOffset = index),
                            selectedColor: AppColors.primaryGreen,
                            backgroundColor: AppColors.surfaceVariant,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? AppColors.textOnNeon
                                  : Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Start Time',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: timeSlots.map((slot) {
                        final isSelected = selectedTimeSlot == slot;
                        return ChoiceChip(
                          label: Text(slot),
                          selected: isSelected,
                          onSelected: (_) =>
                              setModalState(() => selectedTimeSlot = slot),
                          selectedColor: AppColors.primaryGreen,
                          backgroundColor: AppColors.surfaceVariant,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? AppColors.textOnNeon
                                : Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Duration',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final mins in [60, 120]) ...[
                          Expanded(
                            child: ChoiceChip(
                              label: Center(
                                child: Text(mins == 60 ? '1 Hour' : '2 Hours'),
                              ),
                              selected: durationMinutes == mins,
                              onSelected: (_) =>
                                  setModalState(() => durationMinutes = mins),
                              selectedColor: AppColors.primaryGreen,
                              backgroundColor: AppColors.surfaceVariant,
                              labelStyle: TextStyle(
                                color: durationMinutes == mins
                                    ? AppColors.textOnNeon
                                    : Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          if (mins == 60) const SizedBox(width: 10),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesController,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: const InputDecoration(
                        hintText: 'Court preference or notes (optional)',
                        hintStyle: TextStyle(color: AppColors.textTertiary),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final startDateTime = TimeUtils.parseTimeOnDate(
                            targetDay,
                            selectedTimeSlot,
                          );
                          await context.read<CoachingProvider>().bookCourt(
                                court: court,
                                startDateTime: startDateTime,
                                durationMinutes: durationMinutes,
                                notes: notesController.text,
                              );
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Reserved ${court.name} ($selectedTimeSlot) • Added to Schedule',
                              ),
                              backgroundColor: AppColors.primaryGreen,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryGreen,
                          foregroundColor: AppColors.textOnNeon,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'Confirm Booking • ₱${totalFee.toInt()}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(notesController.dispose);
  }

  Widget _buildSpecRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.primaryGreen),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFFC8D4E6),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCoachItem(BuildContext context, CoachProfile coach) {
    final initials = coach.displayName.isNotEmpty
        ? coach.displayName.split(' ').map((n) => n.isNotEmpty ? n[0] : '').take(2).join()
        : 'C';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0E1A2E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1B2B45)),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF15263F),
            border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.4)),
          ),
          child: Center(
            child: Text(
              initials,
              style: const TextStyle(
                color: AppColors.primaryGreen,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
          ),
        ),
        title: Text(
          coach.displayName,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
        subtitle: Text(
          '${coach.specialties.take(2).join(", ")} · ₱${coach.hourlyRate.toInt()}/hr',
          style: const TextStyle(
            color: Color(0xFFC8D4E6),
            fontSize: 12,
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.primaryGreen),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => CoachProfileScreen(coachId: coach.userId),
            ),
          );
        },
      ),
    );
  }
}
