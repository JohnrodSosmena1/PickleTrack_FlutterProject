import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../../models/coaching_session_listing.dart';

class ManageClinicModal extends StatefulWidget {
  final CoachingSessionListing session;

  const ManageClinicModal({super.key, required this.session});

  static void show(BuildContext context, {required CoachingSessionListing session}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ManageClinicModal(session: session),
    );
  }

  @override
  State<ManageClinicModal> createState() => _ManageClinicModalState();
}

class _ManageClinicModalState extends State<ManageClinicModal> {
  late int _bookedSlots;
  late final List<Map<String, dynamic>> _roster;

  @override
  void initState() {
    super.initState();
    _bookedSlots = widget.session.bookedSlots;

    // Default pre-seeded demo roster representing enrolled players
    _roster = [
      {
        'id': 'p1',
        'name': 'Juan Dela Cruz',
        'level': 'Intermediate 3.5',
        'avatar': 'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?w=400&auto=format&fit=crop&q=80',
        'checkedIn': true,
        'paid': true,
      },
      {
        'id': 'p2',
        'name': 'Alex Rivera',
        'level': 'Developing 2.8',
        'avatar': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&auto=format&fit=crop&q=80',
        'checkedIn': false,
        'paid': true,
      },
      {
        'id': 'p3',
        'name': 'James Lee',
        'level': 'Intermediate 3.2',
        'avatar': 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400&auto=format&fit=crop&q=80',
        'checkedIn': true,
        'paid': true,
      },
      {
        'id': 'p4',
        'name': 'John Santos',
        'level': 'Intermediate 3.6',
        'avatar': null,
        'checkedIn': false,
        'paid': true,
      },
      {
        'id': 'p5',
        'name': 'Maria Clara',
        'level': 'Intermediate 3.0',
        'avatar': null,
        'checkedIn': false,
        'paid': true,
      },
    ];

    // Align roster length with bookedSlots
    if (_bookedSlots < _roster.length) {
      _roster.removeRange(_bookedSlots, _roster.length);
    }
  }

  void _toggleCheckIn(int index) {
    setState(() {
      _roster[index]['checkedIn'] = !(_roster[index]['checkedIn'] as bool);
    });
    final name = _roster[index]['name'];
    final checked = _roster[index]['checkedIn'] as bool;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(checked ? '$name checked in as Present.' : '$name marked as Pending.'),
        duration: const Duration(seconds: 2),
        backgroundColor: checked ? AppColors.primaryGreen : AppColors.surfaceVariant,
      ),
    );
  }

  void _broadcastMessage() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0C1726),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF1B2C42)),
        ),
        title: const Row(
          children: [
            Icon(Icons.campaign_rounded, color: AppColors.primaryGreen, size: 22),
            SizedBox(width: 8),
            Text('Broadcast to Clinic', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Send an update to all ${_roster.length} enrolled players in "${widget.session.title}".',
              style: const TextStyle(color: Color(0xFFC8D4E6), fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 3,
              style: const TextStyle(color: Colors.white, fontSize: 13.5),
              decoration: InputDecoration(
                hintText: 'e.g. Please bring water and wear court shoes. We start promptly on Court 2!',
                hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 12.5),
                filled: true,
                fillColor: const Color(0xFF101E33),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF1E3250)),
                ),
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
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.neonLimeCard,
              foregroundColor: const Color(0xFF070E1A),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Broadcast sent to all ${_roster.length} players.'),
                  backgroundColor: AppColors.primaryGreen,
                ),
              );
            },
            child: const Text('Send Broadcast', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  void _addPlayerManual() {
    final nameController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0C1726),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF1B2C42)),
        ),
        title: const Text('Register Walk-in Player', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Player Full Name',
                labelStyle: TextStyle(color: AppColors.textSecondary),
                border: OutlineInputBorder(),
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
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.neonLimeCard,
              foregroundColor: const Color(0xFF070E1A),
            ),
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isNotEmpty) {
                setState(() {
                  _roster.add({
                    'id': 'p_${DateTime.now().millisecondsSinceEpoch}',
                    'name': name,
                    'level': widget.session.skillLevel,
                    'avatar': null,
                    'checkedIn': true,
                    'paid': true,
                  });
                  _bookedSlots++;
                });
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('$name added to clinic roster.'),
                    backgroundColor: AppColors.primaryGreen,
                  ),
                );
              }
            },
            child: const Text('Add Player', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final totalSlots = session.totalSlots;
    final capacityFraction = (totalSlots > 0) ? (_bookedSlots / totalSlots).clamp(0.0, 1.0) : 0.0;
    final totalRevenue = (_bookedSlots * session.price).toInt();
    final dateStr = DateFormat('EEE, MMM d · h:mm a').format(session.dateTime);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      padding: EdgeInsets.only(
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF091220),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: Color(0xFF1B2C42), width: 1.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFF2A3D58),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Header Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF102818),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.4)),
                            ),
                            child: const Text(
                              'HOSTED CLINIC',
                              style: TextStyle(
                                color: AppColors.primaryGreen,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF14243A),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0xFF223552)),
                            ),
                            child: Text(
                              session.skillLevel,
                              style: const TextStyle(
                                color: Color(0xFFC8D4E6),
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        session.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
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

          const SizedBox(height: 12),

          // Content Scroll
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Venue & Time Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E1A2E),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF1B2C42)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, color: AppColors.primaryGreen, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${session.venue} (${session.city})',
                                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today_outlined, color: AppColors.primaryGreen, size: 15),
                            const SizedBox(width: 8),
                            Text(
                              dateStr,
                              style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                            const Spacer(),
                            Text(
                              '₱${session.price.toInt()} / slot',
                              style: const TextStyle(color: AppColors.primaryGreen, fontSize: 13, fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Metrics Ticker (Capacity, Open Spots, Revenue)
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0E1A2E),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFF1B2C42)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Enrolled', style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Text('$_bookedSlots / $totalSlots', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: capacityFraction,
                                  minHeight: 5,
                                  backgroundColor: const Color(0xFF1B2C42),
                                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryGreen),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0E1A2E),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFF1B2C42)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Booked Revenue', style: TextStyle(color: AppColors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Text('₱$totalRevenue', style: const TextStyle(color: AppColors.primaryGreen, fontSize: 18, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 6),
                              Text(
                                '${totalSlots - _bookedSlots} spots open',
                                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Roster Section Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.people_alt_rounded, size: 18, color: AppColors.primaryGreen),
                          const SizedBox(width: 8),
                          Text(
                            'Enrolled Players (${_roster.length})',
                            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                      TextButton.icon(
                        onPressed: _addPlayerManual,
                        icon: const Icon(Icons.person_add_alt_rounded, size: 15, color: AppColors.primaryGreen),
                        label: const Text('+ Add Walk-in', style: TextStyle(color: AppColors.primaryGreen, fontSize: 12, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Enrolled Players List
                  if (_roster.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      alignment: Alignment.center,
                      child: const Text('No players enrolled yet.', style: TextStyle(color: AppColors.textSecondary)),
                    )
                  else
                    ..._roster.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final player = entry.value;
                      final isCheckedIn = player['checkedIn'] as bool;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0E1A2E),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isCheckedIn ? AppColors.primaryGreen.withValues(alpha: 0.5) : const Color(0xFF1B2C42),
                            width: isCheckedIn ? 1.4 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            ProfileAvatar(
                              imageUrl: player['avatar'] as String?,
                              name: player['name'] as String,
                              radius: 18,
                              showBorder: false,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    player['name'] as String,
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Text(
                                        player['level'] as String,
                                        style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF102818),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: const Text('Paid', style: TextStyle(color: AppColors.primaryGreen, fontSize: 10, fontWeight: FontWeight.w800)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            // Check-in Toggle Button
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                minimumSize: const Size(0, 32),
                                side: BorderSide(
                                  color: isCheckedIn ? AppColors.primaryGreen : const Color(0xFF223552),
                                ),
                                backgroundColor: isCheckedIn ? const Color(0xFF102818) : Colors.transparent,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: () => _toggleCheckIn(idx),
                              icon: Icon(
                                isCheckedIn ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                size: 14,
                                color: isCheckedIn ? AppColors.primaryGreen : AppColors.textSecondary,
                              ),
                              label: Text(
                                isCheckedIn ? 'Present' : 'Check In',
                                style: TextStyle(
                                  color: isCheckedIn ? AppColors.primaryGreen : Colors.white70,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),

                  const SizedBox(height: 18),

                  // Description / Notes
                  if (session.description.isNotEmpty) ...[
                    const Text('Clinic Syllabus & Focus', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A1424),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF18263A)),
                      ),
                      child: Text(
                        session.description,
                        style: const TextStyle(color: Color(0xFFC8D4E6), fontSize: 12.5, height: 1.4),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF13283E),
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Color(0xFF1E3250)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: _broadcastMessage,
                          icon: const Icon(Icons.campaign_rounded, size: 18, color: AppColors.primaryGreen),
                          label: const Text('Broadcast Update', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.neonLimeCard,
                            foregroundColor: const Color(0xFF070E1A),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () {
                            Navigator.of(context).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Session "${session.title}" updated.'),
                                backgroundColor: AppColors.primaryGreen,
                              ),
                            );
                          },
                          icon: const Icon(Icons.check_rounded, size: 18, color: Color(0xFF070E1A)),
                          label: const Text('Save & Done', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
