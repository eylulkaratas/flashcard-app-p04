import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/deck.dart';
import '../app_theme.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deckBox = Hive.box<Deck>('decks');
    final decks = deckBox.values.toList();

    final totalDecks = decks.length;
    final totalCards = decks.fold(0, (sum, d) => sum + d.cards.length);
    final totalMastered = decks.fold(0, (sum, d) =>
        sum + d.cards.where((c) => c.difficulty == CardDifficulty.easy).length);
    final totalHard = decks.fold(0, (sum, d) =>
        sum + d.cards.where((c) => c.difficulty == CardDifficulty.hard).length);
    final totalAgain = decks.fold(0, (sum, d) =>
        sum + d.cards.where((c) => c.difficulty == CardDifficulty.again).length);
    final overallProgress = totalCards > 0 ? totalMastered / totalCards : 0.0;
    final totalSessions = decks.fold(0, (sum, d) => sum + d.sessionCount);

    int streak = 0;
    final today = DateTime.now();
    final studiedDates = decks
        .where((d) => d.lastStudiedDate.isNotEmpty)
        .map((d) => DateTime.parse(d.lastStudiedDate))
        .toList();
    if (studiedDates.isNotEmpty) {
      studiedDates.sort((a, b) => b.compareTo(a));
      final lastStudied = studiedDates.first;
      final diff = today.difference(lastStudied).inDays;
      if (diff <= 1) streak = 1;
    }

    // Decks that have mastered cards
    final decksWithMastered = decks
        .where((d) => d.cards.any((c) => c.difficulty == CardDifficulty.easy))
        .toList();

    // Decks that have review cards
    final decksWithReview = decks
        .where((d) => d.cards.any((c) => c.difficulty == CardDifficulty.again))
        .toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Statistics')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Overall progress card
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
              child: Column(
                children: [
                  Text('Overall Progress',
                      style: GoogleFonts.poppins(
                          fontSize: 16, color: Colors.white.withOpacity(0.8))),
                  const SizedBox(height: 8),
                  Text('${(overallProgress * 100).toInt()}%',
                      style: GoogleFonts.poppins(
                          fontSize: 48, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: overallProgress,
                      backgroundColor: Colors.white.withOpacity(0.3),
                      color: Colors.white,
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('$totalMastered of $totalCards cards mastered',
                      style: GoogleFonts.poppins(
                          fontSize: 13, color: Colors.white.withOpacity(0.8))),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: _statCard('🔥 Streak', '$streak days',
                      Icons.local_fire_department, Colors.deepOrange),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _statCard('Total Sessions', '$totalSessions',
                      Icons.play_circle, AppTheme.primary),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Text('Summary',
                style: GoogleFonts.poppins(
                    fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textDark)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _statCard('Total Decks', '$totalDecks', Icons.style, AppTheme.primary)),
                const SizedBox(width: 12),
                Expanded(child: _statCard('Total Cards', '$totalCards', Icons.credit_card, AppTheme.secondary)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _showDeckList(
                      context,
                      'Mastered Cards ✅',
                      decksWithMastered,
                      CardDifficulty.easy,
                      AppTheme.success,
                    ),
                    child: _statCard('Mastered', '$totalMastered', Icons.check_circle, AppTheme.success),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _showDeckList(
                      context,
                      'Need Review 🔄',
                      decksWithReview,
                      CardDifficulty.again,
                      AppTheme.error,
                    ),
                    child: _statCard('Need Review', '$totalAgain', Icons.replay, AppTheme.error),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            Text('Difficulty Breakdown',
                style: GoogleFonts.poppins(
                    fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textDark)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withOpacity(0.08),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _difficultyRow('Easy', totalMastered, totalCards, AppTheme.success),
                  const SizedBox(height: 12),
                  _difficultyRow('Hard', totalHard, totalCards, AppTheme.warning),
                  const SizedBox(height: 12),
                  _difficultyRow('Again', totalAgain, totalCards, AppTheme.error),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Text('Deck Progress',
                style: GoogleFonts.poppins(
                    fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textDark)),
            const SizedBox(height: 12),
            ...decks.map((deck) {
              final mastered = deck.cards
                  .where((c) => c.difficulty == CardDifficulty.easy).length;
              final total = deck.cards.length;
              final progress = total > 0 ? mastered / total : 0.0;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primary.withOpacity(0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(deck.title,
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600, color: AppTheme.textDark)),
                        ),
                        Text('$mastered/$total mastered',
                            style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: AppTheme.success,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.play_circle, size: 14, color: AppTheme.textMedium),
                        const SizedBox(width: 4),
                        Text('${deck.sessionCount} sessions',
                            style: GoogleFonts.poppins(
                                fontSize: 12, color: AppTheme.textMedium)),
                        if (deck.lastStudiedDate.isNotEmpty) ...[
                          const SizedBox(width: 12),
                          Icon(Icons.access_time, size: 14, color: AppTheme.textMedium),
                          const SizedBox(width: 4),
                          Text(
                            _formatDate(deck.lastStudiedDate),
                            style: GoogleFonts.poppins(
                                fontSize: 12, color: AppTheme.textMedium),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: Colors.grey.shade200,
                        color: AppTheme.success,
                        minHeight: 6,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  String _formatDate(String isoDate) {
    final date = DateTime.parse(isoDate);
    final now = DateTime.now();
    final diff = now.difference(date).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return '${diff}d ago';
  }

  // ── Step 1: Show paginated deck list ──────────────────────────────────────
  void _showDeckList(
    BuildContext context,
    String title,
    List<Deck> decks,
    CardDifficulty difficulty,
    Color color,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _DeckListSheet(
        title: title,
        decks: decks,
        difficulty: difficulty,
        color: color,
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: GoogleFonts.poppins(
                      fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.textDark)),
              Text(label,
                  style: GoogleFonts.poppins(fontSize: 12, color: AppTheme.textMedium)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _difficultyRow(String label, int count, int total, Color color) {
    final ratio = total > 0 ? count / total : 0.0;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: GoogleFonts.poppins(
                    fontSize: 14, fontWeight: FontWeight.w500, color: AppTheme.textDark)),
            Text('$count cards',
                style: GoogleFonts.poppins(fontSize: 13, color: AppTheme.textMedium)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: ratio,
            backgroundColor: Colors.grey.shade200,
            color: color,
            minHeight: 8,
          ),
        ),
      ],
    );
  }
}

// ── Paginated Deck List Sheet ─────────────────────────────────────────────────
class _DeckListSheet extends StatefulWidget {
  final String title;
  final List<Deck> decks;
  final CardDifficulty difficulty;
  final Color color;

  const _DeckListSheet({
    required this.title,
    required this.decks,
    required this.difficulty,
    required this.color,
  });

  @override
  State<_DeckListSheet> createState() => _DeckListSheetState();
}

class _DeckListSheetState extends State<_DeckListSheet> {
  int _currentPage = 0;
  static const int _pageSize = 3;

  @override
  Widget build(BuildContext context) {
    final totalDecks = widget.decks.length;
    final totalPages = (totalDecks / _pageSize).ceil();
    final startIndex = _currentPage * _pageSize;
    final endIndex = (startIndex + _pageSize).clamp(0, totalDecks);
    final pagedDecks = totalDecks > 0 ? widget.decks.sublist(startIndex, endIndex) : <Deck>[];

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(widget.title,
                      style: GoogleFonts.poppins(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: widget.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('${widget.decks.length} decks',
                      style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w700, color: widget.color)),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Deck list
          Expanded(
            child: widget.decks.isEmpty
                ? Center(
                    child: Text('No decks here yet',
                        style: GoogleFonts.poppins(color: AppTheme.textMedium)),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: pagedDecks.length,
                    itemBuilder: (context, index) {
                      final deck = pagedDecks[index];
                      final cards = deck.cards
                          .where((c) => c.difficulty == widget.difficulty)
                          .toList();
                      return GestureDetector(
                        onTap: () => _showCardsOfDeck(context, deck, cards),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: widget.color.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: widget.color.withOpacity(0.2), width: 1),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: widget.color.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(Icons.style,
                                    color: widget.color, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(deck.title,
                                        style: GoogleFonts.poppins(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 15,
                                            color: AppTheme.textDark)),
                                    Text('${cards.length} cards',
                                        style: GoogleFonts.poppins(
                                            fontSize: 12,
                                            color: AppTheme.textMedium)),
                                  ],
                                ),
                              ),
                              Icon(Icons.chevron_right,
                                  color: widget.color),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Pagination bar
          if (totalPages > 1)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: _currentPage > 0
                        ? () => setState(() => _currentPage--)
                        : null,
                    icon: const Icon(Icons.chevron_left),
                    color: AppTheme.primary,
                    disabledColor: Colors.grey.shade300,
                  ),
                  Row(
                    children: List.generate(totalPages, (i) {
                      final isActive = i == _currentPage;
                      return GestureDetector(
                        onTap: () => setState(() => _currentPage = i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: isActive ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppTheme.primary
                                : Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      );
                    }),
                  ),
                  Row(
                    children: [
                      Text(
                        '${_currentPage + 1} / $totalPages',
                        style: GoogleFonts.poppins(
                            fontSize: 13, color: AppTheme.textMedium),
                      ),
                      IconButton(
                        onPressed: _currentPage < totalPages - 1
                            ? () => setState(() => _currentPage++)
                            : null,
                        icon: const Icon(Icons.chevron_right),
                        color: AppTheme.primary,
                        disabledColor: Colors.grey.shade300,
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ── Step 2: Show cards of selected deck ──────────────────────────────────
  void _showCardsOfDeck(
      BuildContext context, Deck deck, List<CardItem> cards) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios, size: 18),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(deck.title,
                        style: GoogleFonts.poppins(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: widget.color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('${cards.length}',
                        style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w700,
                            color: widget.color)),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: cards.isEmpty
                  ? Center(
                      child: Text('No cards',
                          style: GoogleFonts.poppins(
                              color: AppTheme.textMedium)),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: cards.length,
                      itemBuilder: (_, i) {
                        final card = cards[i];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: widget.color.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: widget.color.withOpacity(0.2), width: 1),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(card.question,
                                  style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                      color: AppTheme.textDark)),
                              const SizedBox(height: 4),
                              Text(card.answer,
                                  style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      color: AppTheme.textMedium)),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}