import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/time_utils.dart';
import '../../core/widgets/custom_button.dart';
import '../../models/drill_result.dart';
import '../../models/drill.dart';
import '../../providers/coaching_provider.dart';
import '../../providers/auth_provider.dart';
import '../shared/drill_library_screen.dart';

class RecordSessionScreen extends StatefulWidget {
  final String roomId;
  final String playerId;

  const RecordSessionScreen({
    super.key,
    required this.roomId,
    required this.playerId,
  });

  @override
  State<RecordSessionScreen> createState() => _RecordSessionScreenState();
}

class _DrillEntry {
  final String drillId;
  final String drillName;
  final String? assignmentId;
  final int targetReps;
  String status; // 'passed', 'needs_improvement', 'failed'
  final TextEditingController notesCtrl;

  _DrillEntry({
    required this.drillId,
    required this.drillName,
    this.assignmentId,
    this.targetReps = 20,
    this.status = 'passed',
  }) : notesCtrl = TextEditingController();

  void dispose() {
    notesCtrl.dispose();
  }
}

class _RecordSessionScreenState extends State<RecordSessionScreen> {
  DateTime _sessionDate = DateTime.now();
  TimeOfDay _startTime = const TimeOfDay(hour: 17, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 18, minute: 30);
  AttendanceStatus _attendance = AttendanceStatus.present;
  final _notesController = TextEditingController();
  final _feedbackController = TextEditingController();
  final List<_DrillEntry> _drillEntries = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final coaching = context.read<CoachingProvider>();
    final assignments = coaching.getAssignmentsForRoom(widget.roomId);
    if (assignments.isNotEmpty) {
      for (final a in assignments.take(3)) {
        _drillEntries.add(
          _DrillEntry(
            drillId: a.drillId,
            drillName: a.drillName,
            assignmentId: a.id,
            targetReps: a.targetRepetitions,
            status: (a.status == 'needs_improvement' || a.status == 'failed')
                ? a.status
                : 'passed',
          ),
        );
      }
    } else {
      for (final d in coaching.filteredDrills.take(2)) {
        _drillEntries.add(
          _DrillEntry(
            drillId: d.id,
            drillName: d.name,
            targetReps: d.recommendedRepetitions,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    _feedbackController.dispose();
    for (final e in _drillEntries) {
      e.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _sessionDate,
      firstDate: DateTime(2025),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() {
        _sessionDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _startTime.hour,
          _startTime.minute,
        );
      });
    }
  }

  String _formatTod(TimeOfDay tod) {
    final dt = DateTime(2026, 1, 1, tod.hour, tod.minute);
    return TimeUtils.formatTime(dt);
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTime = picked;
          final endTotal = (picked.hour * 60 + picked.minute + 90).clamp(0, 23 * 60 + 45);
          _endTime = TimeOfDay(hour: endTotal ~/ 60, minute: endTotal % 60);
          _sessionDate = DateTime(
            _sessionDate.year,
            _sessionDate.month,
            _sessionDate.day,
            picked.hour,
            picked.minute,
          );
        } else {
          _endTime = picked;
        }
      });
    }
  }

  void _addDrillEntry() async {
    final selectedDrill = await Navigator.of(context).push<Drill>(
      MaterialPageRoute(builder: (_) => const DrillLibraryScreen(isPickerMode: true)),
    );
    if (selectedDrill != null && mounted) {
      setState(() {
        _drillEntries.add(
          _DrillEntry(
            drillId: selectedDrill.id,
            drillName: selectedDrill.name,
            targetReps: selectedDrill.recommendedRepetitions,
          ),
        );
      });
    }
  }

  Future<void> _handleSaveSession() async {
    setState(() => _isSaving = true);
    final coaching = context.read<CoachingProvider>();
    final recordedByName =
        context.read<AuthProvider>().currentUser?.fullName ?? 'Coach Mark';

    final results = _drillEntries.map((e) {
      final acc = DrillResult.defaultAccuracyForStatus(e.status);
      final succ = ((e.targetReps * acc) / 100).round();
      return DrillResult(
        id: 'res_${DateTime.now().millisecondsSinceEpoch}_${e.drillId}',
        roomId: widget.roomId,
        sessionId: '',
        drillId: e.drillId,
        drillName: e.drillName,
        assignmentId: e.assignmentId,
        attempts: e.targetReps,
        successfulAttempts: succ,
        accuracy: acc,
        status: e.status,
        notes: e.notesCtrl.text.trim().isNotEmpty ? e.notesCtrl.text.trim() : null,
        recordedBy: recordedByName,
      );
    }).toList();

    await coaching.recordSession(
      roomId: widget.roomId,
      playerId: widget.playerId,
      sessionDate: _sessionDate,
      startTime: _formatTod(_startTime),
      endTime: _formatTod(_endTime),
      attendanceStatus: _attendance,
      drillsCovered: _drillEntries.map((e) => e.drillName).toList(),
      results: results,
      notes: _notesController.text.trim(),
      feedback: _feedbackController.text.trim(),
    );

    setState(() => _isSaving = false);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Session and drill results recorded successfully!'),
        backgroundColor: AppColors.primaryGreen,
      ),
    );

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Record Session'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date Row
              InkWell(
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_month_outlined, color: AppColors.primaryGreen, size: 22),
                      const SizedBox(width: 12),
                      Text(
                        DateFormatter.formatShort(_sessionDate),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.edit_outlined, size: 18, color: AppColors.textSecondary),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickTime(isStart: true),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.schedule_rounded, color: AppColors.primaryGreen, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Start: ${_formatTod(_startTime)}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickTime(isStart: false),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.timer_outlined, color: AppColors.textSecondary, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'End: ${_formatTod(_endTime)}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Attendance Selector
              const Text(
                'Attendance',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _attendancePill(AttendanceStatus.present, 'Present'),
                  const SizedBox(width: 10),
                  _attendancePill(AttendanceStatus.absent, 'Absent'),
                  const SizedBox(width: 10),
                  _attendancePill(AttendanceStatus.late, 'Late'),
                ],
              ),
              const SizedBox(height: 24),

              // Drill Results Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Drill Results',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Drill'),
                    onPressed: _addDrillEntry,
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Drill input rows
              for (int i = 0; i < _drillEntries.length; i++) ...[
                _buildDrillResultCard(_drillEntries[i], i),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 16),

              // Session Notes
              const Text(
                'Session Notes',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Courtside observations, adjustments, movement notes...',
                ),
              ),
              const SizedBox(height: 16),

              // Feedback to Player
              const Text(
                'Feedback for Player',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _feedbackController,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Constructive feedback and encouragement...',
                ),
              ),
              const SizedBox(height: 28),

              // Save Session Button
              CustomButton(
                text: 'Save Session',
                borderRadius: 30,
                isLoading: _isSaving,
                onPressed: _handleSaveSession,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _attendancePill(AttendanceStatus status, String label) {
    final isSelected = _attendance == status;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _attendance = status),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.neonLimeCard : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.primaryGreen : AppColors.border,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: isSelected ? AppColors.deepNavy : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDrillResultCard(_DrillEntry entry, int index) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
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
                        entry.drillName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Target: ${entry.targetReps} reps',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_drillEntries.length > 1)
                  IconButton(
                    icon: const Icon(Icons.close, size: 18, color: AppColors.textTertiary),
                    onPressed: () {
                      setState(() {
                        _drillEntries.removeAt(index);
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _drillStatusPill(
                  entry: entry,
                  value: 'passed',
                  label: 'Passed',
                  color: AppColors.primaryGreen,
                  icon: Icons.check_circle_rounded,
                ),
                const SizedBox(width: 8),
                _drillStatusPill(
                  entry: entry,
                  value: 'needs_improvement',
                  label: 'Needs Improvement',
                  color: const Color(0xFFFBBF24),
                  icon: Icons.trending_up_rounded,
                ),
                const SizedBox(width: 8),
                _drillStatusPill(
                  entry: entry,
                  value: 'failed',
                  label: 'Failed',
                  color: AppColors.dangerRed,
                  icon: Icons.cancel_rounded,
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: entry.notesCtrl,
              decoration: const InputDecoration(
                hintText: 'Optional drill cue or coach note...',
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drillStatusPill({
    required _DrillEntry entry,
    required String value,
    required String label,
    required Color color,
    required IconData icon,
  }) {
    final isSelected = entry.status == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => entry.status = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? color.withValues(alpha: 0.16)
                : AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? color : AppColors.border,
              width: isSelected ? 1.4 : 1.0,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, size: 16, color: isSelected ? color : AppColors.textSecondary),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                    color: isSelected ? color : AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
