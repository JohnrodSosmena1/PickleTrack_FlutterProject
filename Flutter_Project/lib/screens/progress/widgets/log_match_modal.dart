import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../providers/coaching_provider.dart';

Future<void> showLogMatchModal(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _LogMatchModal(),
  );
}

class _LogMatchModal extends StatefulWidget {
  const _LogMatchModal();

  @override
  State<_LogMatchModal> createState() => _LogMatchModalState();
}

class _LogMatchModalState extends State<_LogMatchModal> {
  final _formKey = GlobalKey<FormState>();
  String _matchType = 'Doubles';
  final _venueController = TextEditingController(text: 'Pickle Hub BGC');
  final _partnerController = TextEditingController();
  final _opponentsController = TextEditingController();
  final _myScoreController = TextEditingController(text: '11');
  final _oppScoreController = TextEditingController(text: '8');
  final _notesController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final courts = context.read<CoachingProvider>().allCourts;
    if (courts.isNotEmpty) {
      _venueController.text = courts.first.name;
    }
  }

  @override
  void dispose() {
    _venueController.dispose();
    _partnerController.dispose();
    _opponentsController.dispose();
    _myScoreController.dispose();
    _oppScoreController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final myScore = int.tryParse(_myScoreController.text.trim()) ?? 11;
    final oppScore = int.tryParse(_oppScoreController.text.trim()) ?? 0;
    final opponents = _opponentsController.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    await context.read<CoachingProvider>().logMatch(
      matchType: _matchType,
      venue: _venueController.text.trim(),
      partnerName: _matchType == 'Doubles' ? _partnerController.text.trim() : null,
      opponentNames: opponents.isEmpty ? const ['Opponent'] : opponents,
      myScore: myScore,
      opponentScore: oppScore,
      games: [
        {'my': myScore, 'opp': oppScore},
      ],
      notes: _notesController.text.trim(),
    );

    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          myScore >= oppScore
              ? 'Victory logged ($myScore-$oppScore)! Rating updated.'
              : 'Match logged ($myScore-$oppScore)! Keep grinding.',
        ),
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
                    'Log Pickleball Match',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: ['Doubles', 'Singles'].map((type) {
                  final selected = _matchType == type;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: type == 'Doubles' ? 8 : 0),
                      child: ChoiceChip(
                        label: Center(child: Text(type)),
                        selected: selected,
                        selectedColor: AppColors.primaryGreen,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => setState(() => _matchType = type),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _myScoreController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'My Team Score',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          int.tryParse(v ?? '') == null ? 'Required' : null,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Text('vs', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  Expanded(
                    child: TextFormField(
                      controller: _oppScoreController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Opponent Score',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          int.tryParse(v ?? '') == null ? 'Required' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (courts.isNotEmpty) ...[
                Wrap(
                  spacing: 6,
                  children: courts.take(4).map((c) {
                    return ActionChip(
                      label: Text(c.name, style: const TextStyle(fontSize: 11)),
                      onPressed: () =>
                          setState(() => _venueController.text = c.name),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
              ],
              TextFormField(
                controller: _venueController,
                decoration: const InputDecoration(
                  labelText: 'Court / Venue',
                  prefixIcon: Icon(Icons.location_on_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              if (_matchType == 'Doubles') ...[
                TextFormField(
                  controller: _partnerController,
                  decoration: const InputDecoration(
                    labelText: 'Partner Name (Optional)',
                    prefixIcon: Icon(Icons.group_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _opponentsController,
                decoration: const InputDecoration(
                  labelText: 'Opponent Name(s)',
                  hintText: 'e.g. Alex Rivera, James Lee',
                  prefixIcon: Icon(Icons.people_outline),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Match Takeaways (Optional)',
                  hintText: 'What worked well? What to practice next?',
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
                    _isSaving ? 'Saving Match...' : 'Save Match Result',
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
