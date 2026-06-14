import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:confetti/confetti.dart';
import 'dart:async';
import 'dart:math';
import '../models/deck.dart';
import '../app_theme.dart';
import '../widgets/flashcard_widget.dart';

class StudySessionScreen extends StatefulWidget {
  final Deck deck;

  const StudySessionScreen({super.key, required this.deck});

  @override
  State<StudySessionScreen> createState() => _StudySessionScreenState();
}

class _StudySessionScreenState extends State<StudySessionScreen> {
  late List<CardItem> _cards;
  int _currentIndex = 0;
  int _easyCount = 0;
  int _hardCount = 0;
  int _againCount = 0;
  bool _isShuffled = false;

  int _secondsElapsed = 0;
  Timer? _timer;

  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _cards = List.from(widget.deck.cards);
    _startTimer();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _confettiController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _secondsElapsed++);
    });
  }

  String get _formattedTime {
    final m = (_secondsElapsed ~/ 60).toString().padLeft(2, '0');
    final s = (_secondsElapsed % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _next(CardDifficulty difficulty) {
    setState(() {
      widget.deck.cards[_currentIndex].difficulty = difficulty;
      widget.deck.save();

      if (difficulty == CardDifficulty.easy) _easyCount++;
      if (difficulty == CardDifficulty.hard) _hardCount++;
      if (difficulty == CardDifficulty.again) _againCount++;

      if (_currentIndex < _cards.length - 1) {
        _currentIndex++;
      } else {
        _timer?.cancel();
        widget.deck.sessionCount++;
        widget.deck.lastStudiedDate = DateTime.now().toIso8601String();
        widget.deck.save();
        _confettiController.play();
        Future.delayed(const Duration(milliseconds: 500), _showFinishDialog);
      }
    });
  }

  void _showFinishDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Session Complete! 🎉',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _resultRow('Easy', '$_easyCount', AppTheme.success),
            const SizedBox(height: 8),
            _resultRow('Hard', '$_hardCount', AppTheme.warning),
            const SizedBox(height: 8),
            _resultRow('Again', '$_againCount', AppTheme.error),
            const SizedBox(height: 8),
            _resultRow('Time', _formattedTime, AppTheme.primary),
            const Divider(height: 24),
            Text(
              'Total: ${_cards.length} cards',
              style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600, color: AppTheme.textDark),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: const Text('Back to Deck'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: GoogleFonts.poppins(fontSize: 15, color: AppTheme.textMedium)),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(value,
              style: GoogleFonts.poppins(
                  fontSize: 15, fontWeight: FontWeight.w700, color: color)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.deck.title),
        actions: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(Icons.timer, color: Colors.white, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    _formattedTime,
                    style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.shuffle,
              color: _isShuffled ? Colors.yellow : Colors.white,
            ),
            onPressed: () {
              setState(() {
                _isShuffled = !_isShuffled;
                if (_isShuffled) {
                  _cards.shuffle();
                } else {
                  _cards = List.from(widget.deck.cards);
                }
                _currentIndex = 0;
                _easyCount = 0;
                _hardCount = 0;
                _againCount = 0;
                _secondsElapsed = 0;
              });
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_currentIndex + 1) / _cards.length,
            backgroundColor: Colors.white.withOpacity(0.3),
            color: Colors.white,
            minHeight: 4,
          ),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Card ${_currentIndex + 1} of ${_cards.length}',
                      style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: AppTheme.textMedium,
                          fontWeight: FontWeight.w500),
                    ),
                    Row(
                      children: [
                        _miniStat(Icons.check_circle, '$_easyCount', AppTheme.success),
                        const SizedBox(width: 12),
                        _miniStat(Icons.warning_amber, '$_hardCount', AppTheme.warning),
                        const SizedBox(width: 12),
                        _miniStat(Icons.replay, '$_againCount', AppTheme.error),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: FlashcardWidget(
                  key: ValueKey(_currentIndex),
                  card: _cards[_currentIndex],
                  onEasy: () => _next(CardDifficulty.easy),
                  onHard: () => _next(CardDifficulty.hard),
                  onAgain: () => _next(CardDifficulty.again),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirection: pi / 2,
              maxBlastForce: 5,
              minBlastForce: 2,
              emissionFrequency: 0.05,
              numberOfParticles: 20,
              gravity: 0.1,
              colors: const [
                Colors.red,
                Colors.blue,
                Colors.green,
                Colors.yellow,
                Colors.purple,
                Colors.orange,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(IconData icon, String value, Color color) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(value,
            style: GoogleFonts.poppins(
                fontSize: 13, fontWeight: FontWeight.w600, color: color)),
      ],
    );
  }
}