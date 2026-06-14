import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/deck.dart';
import '../app_theme.dart';

class FlashcardWidget extends StatefulWidget {
  final CardItem card;
  final VoidCallback onEasy;
  final VoidCallback onHard;
  final VoidCallback onAgain;

  const FlashcardWidget({
    super.key,
    required this.card,
    required this.onEasy,
    required this.onHard,
    required this.onAgain,
  });

  @override
  State<FlashcardWidget> createState() => _FlashcardWidgetState();
}

class _FlashcardWidgetState extends State<FlashcardWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _showAnswer = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _flip() {
    if (_showAnswer) {
      _controller.reverse();
    } else {
      _controller.forward();
    }
    setState(() => _showAnswer = !_showAnswer);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: _flip,
            child: AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                final angle = _animation.value * 3.14159;
                final isBack = angle > 1.5708;
                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY(angle),
                  child: Container(
                    width: double.infinity,
                    height: 260,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isBack
                            ? [
                                const Color(0xFFE8F5E9),
                                const Color(0xFFC8E6C9),
                              ]
                            : [
                                AppTheme.primary,
                                const Color(0xFF9C93FF),
                              ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: (isBack ? AppTheme.success : AppTheme.primary)
                              .withOpacity(0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Positioned(
  top: 16,
  right: 16,
  child: Transform(
    alignment: Alignment.center,
    transform: Matrix4.identity()..rotateY(isBack ? 3.14159 : 0),
    child: Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isBack ? 'Answer' : 'Question',
        style: GoogleFonts.poppins(
          fontSize: 12,
          color: isBack ? AppTheme.success : Colors.white,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
  ),
),
                        Center(
                          child: Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()
                              ..rotateY(isBack ? 3.14159 : 0),
                            child: Padding(
                              padding: const EdgeInsets.all(28),
                              child: Text(
                                isBack
                                    ? widget.card.answer
                                    : widget.card.question,
                                style: GoogleFonts.poppins(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: isBack
                                      ? AppTheme.textDark
                                      : Colors.white,
                                  height: 1.4,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.touch_app,
                  size: 16, color: AppTheme.textMedium.withOpacity(0.6)),
              const SizedBox(width: 6),
              Text(
                _showAnswer ? 'How did you do?' : 'Tap card to reveal answer',
                style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: AppTheme.textMedium.withOpacity(0.6)),
              ),
            ],
          ),
          if (_showAnswer) ...[
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: _ratingButton(
                    'Again',
                    Icons.replay,
                    AppTheme.error,
                    widget.onAgain,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ratingButton(
                    'Hard',
                    Icons.warning_amber,
                    AppTheme.warning,
                    widget.onHard,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ratingButton(
                    'Easy',
                    Icons.check_circle,
                    AppTheme.success,
                    widget.onEasy,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _ratingButton(
      String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3), width: 1.5),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}