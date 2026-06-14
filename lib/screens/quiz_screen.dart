import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math';
import '../models/deck.dart';
import '../app_theme.dart';

class QuizScreen extends StatefulWidget {
  final Deck deck;

  const QuizScreen({super.key, required this.deck});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late List<CardItem> _cards;
  int _currentIndex = 0;
  int _score = 0;
  String? _selectedAnswer;
  bool _answered = false;
  late List<String> _options;

  @override
  void initState() {
    super.initState();
    _cards = List.from(widget.deck.cards)..shuffle();
    _generateOptions();
  }

  void _generateOptions() {
    final correct = _cards[_currentIndex].answer;
    final allAnswers = _cards.map((c) => c.answer).toList();
    allAnswers.remove(correct);
    allAnswers.shuffle();

    final wrong = allAnswers.take(3).toList();
    _options = [...wrong, correct]..shuffle();
  }

  void _selectAnswer(String answer) {
    if (_answered) return;
    setState(() {
      _selectedAnswer = answer;
      _answered = true;
      if (answer == _cards[_currentIndex].answer) _score++;
    });
  }

  void _next() {
    if (_currentIndex < _cards.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedAnswer = null;
        _answered = false;
        _generateOptions();
      });
    } else {
      _showResult();
    }
  }

  void _showResult() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Quiz Complete! 🎯',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$_score / ${_cards.length}',
              style: GoogleFonts.poppins(
                  fontSize: 48,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primary),
            ),
            Text(
              _score == _cards.length
                  ? 'Perfect score! 🏆'
                  : _score >= _cards.length / 2
                      ? 'Good job! 👍'
                      : 'Keep practicing! 💪',
              style: GoogleFonts.poppins(
                  fontSize: 16, color: AppTheme.textMedium),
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

  Color _optionColor(String option) {
    if (!_answered) return Colors.white;
    if (option == _cards[_currentIndex].answer) return AppTheme.cardEasy;
    if (option == _selectedAnswer) return AppTheme.cardAgain;
    return Colors.white;
  }

  Color _optionBorderColor(String option) {
    if (!_answered) return Colors.grey.shade200;
    if (option == _cards[_currentIndex].answer) return AppTheme.success;
    if (option == _selectedAnswer) return AppTheme.error;
    return Colors.grey.shade200;
  }

  IconData? _optionIcon(String option) {
    if (!_answered) return null;
    if (option == _cards[_currentIndex].answer) return Icons.check_circle;
    if (option == _selectedAnswer) return Icons.cancel;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final card = _cards[_currentIndex];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Quiz — ${widget.deck.title}'),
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
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Question ${_currentIndex + 1} of ${_cards.length}',
                  style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: AppTheme.textMedium,
                      fontWeight: FontWeight.w500),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '⭐ $_score',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primary, Color(0xFF9C93FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Text(
                card.question,
                style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.4),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'Choose the correct answer:',
              style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: AppTheme.textMedium,
                  fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 16),
            ...List.generate(_options.length, (i) {
              final option = _options[i];
              final icon = _optionIcon(option);
              return GestureDetector(
                onTap: () => _selectAnswer(option),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _optionColor(option),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: _optionBorderColor(option), width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            ['A', 'B', 'C', 'D'][i],
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primary),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          option,
                          style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textDark),
                        ),
                      ),
                      if (icon != null)
                        Icon(
                          icon,
                          color: option == _cards[_currentIndex].answer
                              ? AppTheme.success
                              : AppTheme.error,
                        ),
                    ],
                  ),
                ),
              );
            }),
            const Spacer(),
            if (_answered)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _next,
                  child: Text(
                    _currentIndex < _cards.length - 1
                        ? 'Next Question →'
                        : 'See Results',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}