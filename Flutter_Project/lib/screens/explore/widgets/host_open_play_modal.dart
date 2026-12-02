import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../models/court.dart';
import '../../../providers/coaching_provider.dart';

Future<void> showHostOpenPlayModal(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _HostOpenPlayModal(),
  );
}

class _HostOpenPlayModal extends StatefulWidget {
  const _HostOpenPlayModal();

  @override
  State<_HostOpenPlayModal> createState() => _HostOpenPlayModalState();
}

class _HostOpenPlayModalState extends State<_HostOpenPlayModal> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _venueController = TextEditingController();
  final _cityController = TextEditingController(text: 'Manila');
  final _maxPlayersController = TextEditingController(text: '8');
  final _feeController = TextEditingController(text: '200');
  final _notesController = TextEditingController();

  Court? _selectedCourt;
  String _skillBracket = 'All Levels';
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 18, minute: 0);
  bool _isSaving = false;

  static const _brackets = [
    'All Levels',
    'Beginner–Intermediate',
    '3.0–3.5 Intermediate',
    '3.5–4.0+ Advanced',
  ];

  @override
  void initState() {
    super.initState();
    final courts = context.read<CoachingProvider>().allCourts;
    if (courts.isNotEmpty) {
      _selectedCourt = courts.first;
      _venueController.text = courts.first.name;
      _cityController.text = courts.first.city;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _venueController.dispose();
    _cityController.dispose();
    _maxPlayersController.dispose();
    _feeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final scheduled = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    await context.read<CoachingProvider>().hostOpenPlaySession(
      title: _titleController.text.trim(),
      courtId: _selectedCourt?.id,
      courtName: _venueController.text.trim(),
      city: _cityController.text.trim().isEmpty
          ? 'Manila'
          : _cityController.text.trim(),
      dateTime: scheduled,
      skillBracket: _skillBracket,
      maxPlayers: int.tryParse(_maxPlayersController.text.trim()) ?? 8,
      feePerPlayer: double.tryParse(_feeController.text.trim()) ?? 0,
      notes: _notesController.text.trim(),
    );

    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Open Play game posted! Players can now RSVP.'),
        backgroundColor: AppColors.primaryGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final courts = context.watch<CoachingProvider>().allCourts;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Host Open Play Game',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Session Title',
                  hintText: 'e.g. Evening Rotational Doubles',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Please enter a session title'
                    : null,
              ),
              const SizedBox(height: 12),
              if (courts.isNotEmpty) ...[
                DropdownButtonFormField<Court>(
                  initialValue: _selectedCourt,
                  decoration: const InputDecoration(
                    labelText: 'Select Registered Court',
                    border: OutlineInputBorder(),
                  ),
                  items: courts
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text('${c.name} (${c.city})'),
                        ),
                      )
                      .toList(),
                  onChanged: (c) {
                    if (c == null) return;
                    setState(() {
                      _selectedCourt = c;
                      _venueController.text = c.name;
                      _cityController.text = c.city;
                    });
                  },
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _venueController,
                      decoration: const InputDecoration(
                        labelText: 'Court Venue',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _cityController,
                      decoration: const InputDecoration(
                        labelText: 'City',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today, size: 16),
                      label: Text(DateFormat('MMM d, y').format(_selectedDate)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickTime,
                      icon: const Icon(Icons.access_time, size: 16),
                      label: Text(_selectedTime.format(context)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _skillBracket,
                decoration: const InputDecoration(
                  labelText: 'Skill Bracket',
                  border: OutlineInputBorder(),
                ),
                items: _brackets
                    .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _skillBracket = v);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _maxPlayersController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Max Players',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _feeController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Court Share (₱)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Format & Notes',
                  hintText: 'Paddle stack, win-by-2, bring balls...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    _isSaving ? 'Posting...' : 'Post Open Play Session',
                    style: const TextStyle(fontWeight: FontWeight.bold),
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
