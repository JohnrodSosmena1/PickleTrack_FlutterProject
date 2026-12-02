import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/coaching_provider.dart';

/// Interactive Pickleball In-Game Side-Out Scorekeeper.
/// Implements standard USA Pickleball rules:
/// - Doubles starts at 0 - 0 - 2 (only 1 serve on the opening side out).
/// - Server calls 3 numbers: Serving score, Receiving score, Server number (e.g. 4-2-1).
/// - Scoring side switches courts on points; receiving side remains stationary.
/// - Side out occurs after Server 2 faults, passing serve to the opposing team.
class ScorekeeperScreen extends StatefulWidget {
  final String initialMatchType;
  final String? initialOpponent;
  final String? initialVenue;

  const ScorekeeperScreen({
    super.key,
    this.initialMatchType = 'Doubles',
    this.initialOpponent,
    this.initialVenue,
  });

  @override
  State<ScorekeeperScreen> createState() => _ScorekeeperScreenState();
}

class _ScoreHistoryItem {
  final int teamAScore;
  final int teamBScore;
  final int serverNumber;
  final bool isTeamAServing;
  final bool serverOnRight;
  final String description;

  const _ScoreHistoryItem({
    required this.teamAScore,
    required this.teamBScore,
    required this.serverNumber,
    required this.isTeamAServing,
    required this.serverOnRight,
    required this.description,
  });
}

class _ScorekeeperScreenState extends State<ScorekeeperScreen> {
  late bool _isDoubles;
  int _targetScore = 11;

  int _teamAScore = 0;
  int _teamBScore = 0;
  int _serverNumber = 2; // Doubles begins at 0-0-2
  bool _isTeamAServing = true;
  bool _serverOnRight = true;

  late TextEditingController _opponentController;
  late TextEditingController _partnerController;
  late TextEditingController _venueController;

  final List<_ScoreHistoryItem> _history = [];

  @override
  void initState() {
    super.initState();
    _isDoubles = widget.initialMatchType.toLowerCase() == 'doubles';
    _serverNumber = _isDoubles ? 2 : 1;
    _opponentController = TextEditingController(
      text: widget.initialOpponent ?? 'Opponents',
    );
    _partnerController = TextEditingController(
      text: _isDoubles ? 'Partner' : '',
    );
    _venueController = TextEditingController(
      text: widget.initialVenue ?? 'Pickle Hub BGC',
    );
  }

  @override
  void dispose() {
    _opponentController.dispose();
    _partnerController.dispose();
    _venueController.dispose();
    super.dispose();
  }

  int get _servingScore => _isTeamAServing ? _teamAScore : _teamBScore;
  int get _receivingScore => _isTeamAServing ? _teamBScore : _teamAScore;

  String get _calloutString {
    if (_isDoubles) {
      return '$_servingScore - $_receivingScore - $_serverNumber';
    }
    return '$_servingScore - $_receivingScore';
  }

  bool get _isMatchOver {
    final maxScore = _teamAScore > _teamBScore ? _teamAScore : _teamBScore;
    final minScore = _teamAScore < _teamBScore ? _teamAScore : _teamBScore;
    return maxScore >= _targetScore && (maxScore - minScore) >= 2;
  }

  String get _winnerName {
    if (!_isMatchOver) return '';
    return _teamAScore > _teamBScore ? 'You / Team A' : _opponentController.text;
  }

  void _recordHistory(String description) {
    _history.add(_ScoreHistoryItem(
      teamAScore: _teamAScore,
      teamBScore: _teamBScore,
      serverNumber: _serverNumber,
      isTeamAServing: _isTeamAServing,
      serverOnRight: _serverOnRight,
      description: description,
    ));
  }

  void _handlePoint() {
    if (_isMatchOver) return;

    _recordHistory('Point for ${_isTeamAServing ? "Team A" : "Team B"}');

    setState(() {
      if (_isTeamAServing) {
        _teamAScore++;
      } else {
        _teamBScore++;
      }
      // On a point, the serving team switches sides
      _serverOnRight = !_serverOnRight;
    });

    if (_isMatchOver) {
      _showMatchFinishedDialog();
    }
  }

  void _handleFault() {
    if (_isMatchOver) return;

    _recordHistory('Fault by ${_isTeamAServing ? "Team A" : "Team B"}');

    setState(() {
      if (_isDoubles) {
        if (_serverNumber == 1) {
          // Second server steps up
          _serverNumber = 2;
        } else {
          // Side out! Serve passes to opponents
          _isTeamAServing = !_isTeamAServing;
          _serverNumber = 1;
          // New serving team starts on the right side if their score is even, left if odd
          final newServingScore = _isTeamAServing ? _teamAScore : _teamBScore;
          _serverOnRight = (newServingScore % 2 == 0);
        }
      } else {
        // Singles: Every fault is an immediate side out
        _isTeamAServing = !_isTeamAServing;
        final newServingScore = _isTeamAServing ? _teamAScore : _teamBScore;
        _serverOnRight = (newServingScore % 2 == 0);
      }
    });
  }

  void _handleUndo() {
    if (_history.isEmpty) return;
    final last = _history.removeLast();
    setState(() {
      _teamAScore = last.teamAScore;
      _teamBScore = last.teamBScore;
      _serverNumber = last.serverNumber;
      _isTeamAServing = last.isTeamAServing;
      _serverOnRight = last.serverOnRight;
    });
  }

  void _handleReset() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Reset Current Match?',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'This will reset the score to 0-0 and clear match rally history.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              setState(() {
                _teamAScore = 0;
                _teamBScore = 0;
                _serverNumber = _isDoubles ? 2 : 1;
                _isTeamAServing = true;
                _serverOnRight = true;
                _history.clear();
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            child: const Text('Reset Score'),
          ),
        ],
      ),
    );
  }

  void _showMatchFinishedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: const [
            Icon(Icons.emoji_events_rounded, color: AppColors.primaryGreen, size: 28),
            SizedBox(width: 8),
            Text(
              'Match Finished!',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$_winnerName wins with a final score of $_teamAScore - $_teamBScore.',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      const Text(
                        'YOU',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$_teamAScore',
                        style: const TextStyle(
                          color: AppColors.primaryGreen,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const Text('—', style: TextStyle(color: Colors.white, fontSize: 20)),
                  Column(
                    children: [
                      const Text(
                        'OPPONENT',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$_teamBScore',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Review Score', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _saveAndLogMatch();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: AppColors.textOnNeon,
            ),
            child: const Text('Save to Match History'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveAndLogMatch() async {
    final coaching = context.read<CoachingProvider>();
    final opponent = _opponentController.text.trim().isNotEmpty
        ? _opponentController.text.trim()
        : 'Opponent';
    final partner = _isDoubles && _partnerController.text.trim().isNotEmpty
        ? _partnerController.text.trim()
        : null;
    final venue = _venueController.text.trim().isNotEmpty
        ? _venueController.text.trim()
        : 'Pickle Hub BGC';

    await coaching.logMatch(
      matchType: _isDoubles ? 'Doubles' : 'Singles',
      venue: venue,
      partnerName: partner,
      opponentNames: [opponent],
      myScore: _teamAScore,
      opponentScore: _teamBScore,
      games: [
        {'my': _teamAScore, 'opp': _teamBScore},
      ],
      notes: 'Logged live via In-Game Side-Out Scorekeeper.',
    );

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.primaryGreen,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: Row(
            children: const [
              Icon(Icons.check_circle_rounded, color: Color(0xFF070E1A)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Match saved to your Match History! DUPR rating updated.',
                  style: TextStyle(
                    color: Color(0xFF070E1A),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTeamAServing = _isTeamAServing;
    final serverSideName = isTeamAServing ? 'You' : (_opponentController.text.isEmpty ? 'Opponent' : _opponentController.text);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () {
            if (_history.isNotEmpty) {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: AppColors.surface,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  title: const Text('Exit Match?', style: TextStyle(color: Colors.white)),
                  content: const Text(
                    'You have an active match in progress. Do you want to discard or save?',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).pop();
                      },
                      child: const Text('Discard & Exit', style: TextStyle(color: Color(0xFFEF4444))),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _saveAndLogMatch();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: AppColors.textOnNeon,
                      ),
                      child: const Text('Save & Exit'),
                    ),
                  ],
                ),
              );
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
        title: const Text(
          'In-Game Scorekeeper',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          IconButton(
            tooltip: 'Reset Score',
            icon: const Icon(Icons.refresh_rounded, color: AppColors.textSecondary),
            onPressed: _handleReset,
          ),
          IconButton(
            tooltip: 'Save Match',
            icon: const Icon(Icons.check_circle_outline_rounded, color: AppColors.primaryGreen),
            onPressed: _saveAndLogMatch,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Settings Bar: Doubles/Singles & Target Score
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildModeChip('Doubles', _isDoubles, () {
                          if (!_isDoubles) {
                            setState(() {
                              _isDoubles = true;
                              _serverNumber = 2;
                            });
                          }
                        }),
                        _buildModeChip('Singles', !_isDoubles, () {
                          if (_isDoubles) {
                            setState(() {
                              _isDoubles = false;
                              _serverNumber = 1;
                            });
                          }
                        }),
                      ],
                    ),
                  ),
                  // Target score chip (toggle 11 -> 15 -> 21)
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        if (_targetScore == 11) {
                          _targetScore = 15;
                        } else if (_targetScore == 15) {
                          _targetScore = 21;
                        } else {
                          _targetScore = 11;
                        }
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.flag_rounded, color: AppColors.primaryGreen, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            'Play to $_targetScore',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Giant Score Callout Card
              Container(
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.surface,
                      AppColors.primaryGreen.withValues(alpha: 0.12),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: AppColors.primaryGreen.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'OFFICIAL PICKLEBALL CALLOUT',
                        style: const TextStyle(
                          color: AppColors.primaryGreen,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _calloutString,
                        style: const TextStyle(
                          fontSize: 54,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primaryGreen,
                          letterSpacing: -1.0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${isTeamAServing ? "YOU" : "OPPONENT"} SERVING • ${_serverOnRight ? "RIGHT (EVEN)" : "LEFT (ODD)"} COURT',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Interactive Court Visualizer
              _buildCourtVisualizer(),
              const SizedBox(height: 16),

              // Team vs Team Scoreboard
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    // Team A
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (isTeamAServing)
                                Container(
                                  width: 8,
                                  height: 8,
                                  margin: const EdgeInsets.only(right: 6),
                                  decoration: const BoxDecoration(
                                    color: AppColors.primaryGreen,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              const Flexible(
                                child: Text(
                                  'You & Partner',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$_teamAScore',
                            style: TextStyle(
                              color: isTeamAServing ? AppColors.primaryGreen : Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 44, color: AppColors.border),
                    // Team B
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Flexible(
                                child: Text(
                                  _opponentController.text.isNotEmpty
                                      ? _opponentController.text
                                      : 'Opponents',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.end,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (!isTeamAServing)
                                Container(
                                  width: 8,
                                  height: 8,
                                  margin: const EdgeInsets.only(left: 6),
                                  decoration: const BoxDecoration(
                                    color: AppColors.primaryGreen,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$_teamBScore',
                            style: TextStyle(
                              color: !isTeamAServing ? AppColors.primaryGreen : Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Primary Action Buttons: Point vs Fault
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 64,
                      child: ElevatedButton(
                        onPressed: _isMatchOver ? null : _handlePoint,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryGreen,
                          foregroundColor: AppColors.textOnNeon,
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              '+ POINT',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                            Text(
                              '$serverSideName Scores',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 64,
                      child: ElevatedButton(
                        onPressed: _isMatchOver ? null : _handleFault,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.surfaceVariant,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: const BorderSide(color: AppColors.border),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _isDoubles && _serverNumber == 1
                                  ? 'FAULT (Server 2)'
                                  : 'FAULT (Side Out)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.2,
                              ),
                            ),
                            Text(
                              _isDoubles && _serverNumber == 1
                                  ? 'Pass to 2nd Server'
                                  : 'Opponents Serve',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Bottom Actions: Undo & Quick Save
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _history.isEmpty ? null : _handleUndo,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.undo_rounded, size: 16),
                      label: Text('Undo (${_history.length})'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _saveAndLogMatch,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: AppColors.primaryGreen.withValues(alpha: 0.4)),
                        ),
                      ),
                      icon: const Icon(Icons.save_rounded, size: 16, color: AppColors.primaryGreen),
                      label: const Text(
                        'Finish & Save',
                        style: TextStyle(fontWeight: FontWeight.w800),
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

  Widget _buildModeChip(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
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

  Widget _buildCourtVisualizer() {
    final activeServerOnRight = _serverOnRight;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1A2C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Flexible(
                child: Text(
                  'Court Layout & Serving',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'NET • Kitchen (NVZ)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textTertiary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Court diagram boxes
          AspectRatio(
            aspectRatio: 2.5,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF0A1322),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF2E3F59), width: 1.5),
              ),
              child: Column(
                children: [
                  // Kitchen (NVZ)
                  Expanded(
                    flex: 4,
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen.withValues(alpha: 0.12),
                        border: const Border(
                          bottom: BorderSide(color: Color(0xFF2E3F59), width: 1.5),
                        ),
                      ),
                      child: const Center(
                        child: Text(
                          'KITCHEN / NON-VOLLEY ZONE (7 FT)',
                          style: TextStyle(
                            color: AppColors.primaryGreen,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Service Courts (Left vs Right)
                  Expanded(
                    flex: 6,
                    child: Row(
                      children: [
                        // Left Court (Odd)
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: (!activeServerOnRight && _isTeamAServing)
                                  ? AppColors.primaryGreen.withValues(alpha: 0.28)
                                  : Colors.transparent,
                              border: const Border(
                                right: BorderSide(color: Color(0xFF2E3F59), width: 1.5),
                              ),
                            ),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'LEFT COURT (ODD)',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: (!activeServerOnRight && _isTeamAServing)
                                          ? AppColors.primaryGreen
                                          : AppColors.textTertiary,
                                    ),
                                  ),
                                  if (!activeServerOnRight && _isTeamAServing)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 2),
                                      child: Icon(
                                        Icons.sports_tennis_rounded,
                                        size: 14,
                                        color: AppColors.primaryGreen,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        // Right Court (Even)
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: (activeServerOnRight && _isTeamAServing)
                                  ? AppColors.primaryGreen.withValues(alpha: 0.28)
                                  : Colors.transparent,
                            ),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'RIGHT COURT (EVEN)',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: (activeServerOnRight && _isTeamAServing)
                                          ? AppColors.primaryGreen
                                          : AppColors.textTertiary,
                                    ),
                                  ),
                                  if (activeServerOnRight && _isTeamAServing)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 2),
                                      child: Icon(
                                        Icons.sports_tennis_rounded,
                                        size: 14,
                                        color: AppColors.primaryGreen,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
