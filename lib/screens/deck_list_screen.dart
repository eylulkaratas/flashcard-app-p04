import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/deck.dart';
import '../app_theme.dart';
import '../main.dart';
import 'deck_detail_screen.dart';
import 'stats_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firestore_service.dart';
import 'auth/login_screen.dart';

class DeckListScreen extends StatefulWidget {
  const DeckListScreen({super.key});

  @override
  State<DeckListScreen> createState() => _DeckListScreenState();
}

class _DeckListScreenState extends State<DeckListScreen> {
  late Box<Deck> _deckBox;
  String _searchQuery = '';
  int _currentPage = 0;
  static const int _pageSize = 3;

  @override
  void initState() {
    super.initState();
    _deckBox = Hive.box<Deck>('decks');
    _syncFromFirestore();
  }

  Future<void> _syncFromFirestore() async {
  if (FirebaseAuth.instance.currentUser == null) return;
  final cloudDecks = await FirestoreService.loadDecks();
  for (final deck in cloudDecks) {
    final existingIndex = _deckBox.values.toList().indexWhere((d) => d.id == deck.id);
    if (existingIndex == -1) {
      await _deckBox.add(deck);
    } else {
      await _deckBox.putAt(existingIndex, deck);
    }
  }
  setState(() {});
}

  void _addDeck() {
    final titleController = TextEditingController();
    final subjectController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Create New Deck',
                style: GoogleFonts.poppins(
                    fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 20),
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Deck Title',
                prefixIcon: Icon(Icons.style),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: subjectController,
              decoration: const InputDecoration(
                labelText: 'Subject (e.g. Math, History)',
                prefixIcon: Icon(Icons.subject),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (titleController.text.isNotEmpty) {
                    final deck = Deck(
                      title: titleController.text,
                      subject: subjectController.text,
                    );
                    _deckBox.add(deck);
                    FirestoreService.saveDeck(deck);
                    setState(() {});
                    Navigator.pop(context);
                  }
                },
                child: const Text('Create Deck'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _deleteDeck(int index) {
    final allDecks = _deckBox.values.toList();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Deck'),
        content: const Text('Are you sure you want to delete this deck?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () {
              FirestoreService.deleteDeck(allDecks[index].id);
              _deckBox.deleteAt(index);
              setState(() {});
              Navigator.pop(context);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, themeMode, _) {
        final isDark = themeMode == ThemeMode.dark;
        final allDecks = _deckBox.values.toList();
        final filteredDecks = _searchQuery.isEmpty
            ? allDecks
            : allDecks
                .where((d) =>
                    d.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                    d.subject.toLowerCase().contains(_searchQuery.toLowerCase()))
                .toList();

        // Pagination
        final totalDecks = filteredDecks.length;
        final totalPages = (totalDecks / _pageSize).ceil();
        final startIndex = _currentPage * _pageSize;
        final endIndex = (startIndex + _pageSize).clamp(0, totalDecks);
        final pagedDecks = totalDecks > 0 ? filteredDecks.sublist(startIndex, endIndex) : [];

        return Scaffold(
          backgroundColor: isDark ? AppTheme.darkBackground : AppTheme.background,
          appBar: AppBar(
            title: const Text('My Flashcard Decks'),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(56),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  onChanged: (val) => setState(() {
                    _searchQuery = val;
                    _currentPage = 0; // reset to first page on search
                  }),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Search decks...',
                    hintStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
                    prefixIcon: Icon(Icons.search,
                        color: Colors.white.withOpacity(0.7)),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.2),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: Icon(
                  isDark ? Icons.light_mode : Icons.dark_mode,
                  color: Colors.white,
                ),
                onPressed: () {
                  themeNotifier.value = themeNotifier.value == ThemeMode.light
                      ? ThemeMode.dark
                      : ThemeMode.light;
                },
              ),
              IconButton(
                icon: const Icon(Icons.bar_chart, color: Colors.white),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StatsScreen()),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.logout, color: Colors.white),
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  if (context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  }
                },
              ),
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: CircleAvatar(
                  backgroundColor: Colors.white.withOpacity(0.3),
                  child: Text(
                    '${totalDecks}',
                    style: GoogleFonts.poppins(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
          body: filteredDecks.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.style_outlined,
                          size: 80,
                          color: AppTheme.primary.withOpacity(0.3)),
                      const SizedBox(height: 16),
                      Text(
                        _searchQuery.isEmpty ? 'No decks yet!' : 'No results found',
                        style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: isDark ? AppTheme.darkTextDark : AppTheme.textDark),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _searchQuery.isEmpty
                            ? 'Tap + to create your first deck'
                            : 'Try a different search term',
                        style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: isDark ? AppTheme.darkTextMedium : AppTheme.textMedium),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                        itemCount: pagedDecks.length,
                        itemBuilder: (context, index) {
                          final deck = pagedDecks[index] as Deck;
                          final globalIndex = filteredDecks.indexOf(deck);
                          final mastered = deck.cards
                              .where((c) => c.difficulty == CardDifficulty.easy)
                              .length;
                          final total = deck.cards.length;
                          final progress = total > 0 ? mastered / total : 0.0;

                          return GestureDetector(
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DeckDetailScreen(deck: deck),
                                ),
                              );
                              setState(() {});
                            },
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              decoration: BoxDecoration(
                                color: isDark ? AppTheme.darkCard : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.primary.withOpacity(0.08),
                                    blurRadius: 15,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(20),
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
                                              Text(deck.title,
                                                  style: GoogleFonts.poppins(
                                                      fontSize: 18,
                                                      fontWeight: FontWeight.w700,
                                                      color: isDark
                                                          ? AppTheme.darkTextDark
                                                          : AppTheme.textDark)),
                                              const SizedBox(height: 4),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 10, vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: AppTheme.primary.withOpacity(0.1),
                                                  borderRadius: BorderRadius.circular(20),
                                                ),
                                                child: Text(
                                                  deck.subject.isEmpty
                                                      ? 'General'
                                                      : deck.subject,
                                                  style: GoogleFonts.poppins(
                                                      fontSize: 12,
                                                      color: AppTheme.primary,
                                                      fontWeight: FontWeight.w500),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline,
                                              color: Colors.redAccent),
                                          onPressed: () => _deleteDeck(globalIndex),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    Row(
                                      children: [
                                        Icon(Icons.credit_card,
                                            size: 16,
                                            color: isDark
                                                ? AppTheme.darkTextMedium
                                                : AppTheme.textMedium),
                                        const SizedBox(width: 4),
                                        Text('$total cards',
                                            style: GoogleFonts.poppins(
                                                fontSize: 13,
                                                color: isDark
                                                    ? AppTheme.darkTextMedium
                                                    : AppTheme.textMedium)),
                                        const SizedBox(width: 16),
                                        Icon(Icons.check_circle_outline,
                                            size: 16, color: AppTheme.success),
                                        const SizedBox(width: 4),
                                        Text('$mastered mastered',
                                            style: GoogleFonts.poppins(
                                                fontSize: 13, color: AppTheme.success)),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: LinearProgressIndicator(
                                        value: progress,
                                        backgroundColor: Colors.grey.shade200,
                                        color: AppTheme.success,
                                        minHeight: 8,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    // ── PAGINATION BAR ──────────────────────────────────────
                    if (totalPages > 1)
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 12, 80, 12),
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.darkCard : Colors.white,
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
                            // Previous button
                            IconButton(
                              onPressed: _currentPage > 0
                                  ? () => setState(() => _currentPage--)
                                  : null,
                              icon: const Icon(Icons.chevron_left),
                              color: AppTheme.primary,
                              disabledColor: Colors.grey.shade300,
                            ),

                            // Page indicators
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

                            // Page info + next button
                            Row(
                              children: [
                                Text(
                                  '${_currentPage + 1} / $totalPages',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    color: isDark ? AppTheme.darkTextMedium : AppTheme.textMedium,
                                  ),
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
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _addDeck,
            icon: const Icon(Icons.add),
            label: Text('New Deck',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          ),
        );
      },
    );
  }
}