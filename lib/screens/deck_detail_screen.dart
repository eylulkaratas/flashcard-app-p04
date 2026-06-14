import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/deck.dart';
import '../app_theme.dart';
import 'study_session_screen.dart';
import 'quiz_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class DeckDetailScreen extends StatefulWidget {
  final Deck deck;

  const DeckDetailScreen({super.key, required this.deck});

  @override
  State<DeckDetailScreen> createState() => _DeckDetailScreenState();
}

class _DeckDetailScreenState extends State<DeckDetailScreen> {

  // ── Dictionary API: fetch all definitions and let user pick ──────────────
  Future<void> _lookupDefinition(
    String word,
    TextEditingController answerController,
    StateSetter setModalState,
  ) async {
    if (word.trim().isEmpty) return;
    setModalState(() {});

    try {
      final response = await http.get(
        Uri.parse('https://api.dictionaryapi.dev/api/v2/entries/en/${word.trim()}'),
      );

      if (response.statusCode != 200) {
        answerController.text = 'Definition not found.';
        return;
      }

      final data = jsonDecode(response.body) as List;

      // Collect all definitions with their part of speech
      final List<Map<String, String>> allDefs = [];
      for (final entry in data) {
        final meanings = entry['meanings'] as List? ?? [];
        for (final meaning in meanings) {
          final partOfSpeech = meaning['partOfSpeech'] as String? ?? '';
          final definitions = meaning['definitions'] as List? ?? [];
          for (final def in definitions) {
            final definition = def['definition'] as String? ?? '';
            if (definition.isNotEmpty) {
              allDefs.add({
                'partOfSpeech': partOfSpeech,
                'definition': definition,
                'example': def['example'] as String? ?? '',
              });
            }
          }
        }
      }

      if (allDefs.isEmpty) {
        answerController.text = 'Definition not found.';
        return;
      }

      // If only one definition, use it directly
      if (allDefs.length == 1) {
        answerController.text = allDefs[0]['definition']!;
        return;
      }

      // Show selection dialog
      if (!mounted) return;
      final selected = await showDialog<String>(
        context: context,
        builder: (_) => _DefinitionPickerDialog(
          word: word.trim(),
          definitions: allDefs,
        ),
      );

      if (selected != null) {
        answerController.text = selected;
      }
    } catch (e) {
      answerController.text = 'Could not fetch definition.';
    }
  }

  void _addCard() {
    final questionController = TextEditingController();
    final answerController = TextEditingController();
    bool isLoading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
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
              Text('Add New Card',
                  style: GoogleFonts.poppins(
                      fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 20),
              TextField(
                controller: questionController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Question / Word',
                  prefixIcon: Icon(Icons.help_outline),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.secondary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: isLoading
                      ? null
                      : () async {
                          setModalState(() => isLoading = true);
                          await _lookupDefinition(
                            questionController.text,
                            answerController,
                            setModalState,
                          );
                          setModalState(() => isLoading = false);
                        },
                  icon: isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.search, size: 18),
                  label: Text(
                    isLoading ? 'Looking up...' : 'Lookup Definition',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: answerController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Answer / Definition',
                  prefixIcon: Icon(Icons.lightbulb_outline),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (questionController.text.isNotEmpty &&
                        answerController.text.isNotEmpty) {
                      setState(() {
                        widget.deck.cards.add(CardItem(
                          question: questionController.text,
                          answer: answerController.text,
                        ));
                        widget.deck.save();
                      });
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Add Card'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _deleteCard(int index) {
    setState(() {
      widget.deck.cards.removeAt(index);
      widget.deck.save();
    });
  }

  void _editCard(int index) {
    final card = widget.deck.cards[index];
    final questionController = TextEditingController(text: card.question);
    final answerController = TextEditingController(text: card.answer);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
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
            Text('Edit Card',
                style: GoogleFonts.poppins(
                    fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 20),
            TextField(
              controller: questionController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Question',
                prefixIcon: Icon(Icons.help_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: answerController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Answer',
                prefixIcon: Icon(Icons.lightbulb_outline),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (questionController.text.isNotEmpty &&
                      answerController.text.isNotEmpty) {
                    setState(() {
                      widget.deck.cards[index].question =
                          questionController.text;
                      widget.deck.cards[index].answer = answerController.text;
                      widget.deck.save();
                    });
                    Navigator.pop(context);
                  }
                },
                child: const Text('Save Changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _difficultyColor(CardDifficulty d) {
    switch (d) {
      case CardDifficulty.easy:
        return AppTheme.cardEasy;
      case CardDifficulty.hard:
        return AppTheme.cardHard;
      case CardDifficulty.again:
        return AppTheme.cardAgain;
      default:
        return Colors.white;
    }
  }

  Icon _difficultyIcon(CardDifficulty d) {
    switch (d) {
      case CardDifficulty.easy:
        return const Icon(Icons.check_circle, color: Colors.green, size: 18);
      case CardDifficulty.hard:
        return const Icon(Icons.warning_amber, color: Colors.orange, size: 18);
      case CardDifficulty.again:
        return const Icon(Icons.replay, color: Colors.red, size: 18);
      default:
        return const Icon(Icons.radio_button_unchecked,
            color: Colors.grey, size: 18);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cards = widget.deck.cards;
    final mastered =
        cards.where((c) => c.difficulty == CardDifficulty.easy).length;
    final total = cards.length;
    final progress = total > 0 ? mastered / total : 0.0;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.deck.title),
        actions: [
          if (cards.length >= 4) ...[
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.warning,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => QuizScreen(deck: widget.deck),
                ),
              ),
              icon: const Icon(Icons.quiz, size: 18),
              label: Text('Quiz',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: 8),
          ],
          IconButton(
            icon: const Icon(Icons.ios_share, color: Colors.white),
            onPressed: () {
              final jsonData = {
                'title': widget.deck.title,
                'subject': widget.deck.subject,
                'cards': widget.deck.cards.map((c) => {
                  'question': c.question,
                  'answer': c.answer,
                }).toList(),
              };
              final jsonString = const JsonEncoder.withIndent('  ').convert(jsonData);
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: Text('Export Deck',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
                  content: SingleChildScrollView(
                    child: SelectableText(
                      jsonString,
                      style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              );
            },
          ),
          if (cards.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.primary,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StudySessionScreen(deck: widget.deck),
                  ),
                ).then((_) => setState(() {})),
                icon: const Icon(Icons.play_arrow, size: 18),
                label: Text('Study',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          if (total > 0)
            Container(
              margin: const EdgeInsets.all(16),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _statChip('Total', '$total', AppTheme.primary),
                      _statChip('Mastered', '$mastered', AppTheme.success),
                      _statChip('Remaining', '${total - mastered}', AppTheme.warning),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.grey.shade200,
                      color: AppTheme.success,
                      minHeight: 10,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${(progress * 100).toInt()}% Complete',
                    style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: AppTheme.textMedium,
                        fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          Expanded(
            child: cards.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.credit_card_outlined,
                            size: 80,
                            color: AppTheme.primary.withOpacity(0.3)),
                        const SizedBox(height: 16),
                        Text('No cards yet!',
                            style: GoogleFonts.poppins(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textDark)),
                        const SizedBox(height: 8),
                        Text('Tap + to add your first card',
                            style: GoogleFonts.poppins(
                                fontSize: 14, color: AppTheme.textMedium)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: cards.length,
                    itemBuilder: (context, index) {
                      final card = cards[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: _difficultyColor(card.difficulty),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200, width: 1),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          leading: _difficultyIcon(card.difficulty),
                          title: Text(card.question,
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: AppTheme.textDark)),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(card.answer,
                                style: GoogleFonts.poppins(
                                    fontSize: 13, color: AppTheme.textMedium)),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined,
                                    color: Colors.blue),
                                onPressed: () => _editCard(index),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.redAccent),
                                onPressed: () => _deleteCard(index),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCard,
        icon: const Icon(Icons.add),
        label: Text('Add Card',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _statChip(String label, String value, Color color) {
    return Column(
      children: [
        Text(value,
            style: GoogleFonts.poppins(
                fontSize: 24, fontWeight: FontWeight.w700, color: color)),
        Text(label,
            style: GoogleFonts.poppins(fontSize: 12, color: AppTheme.textMedium)),
      ],
    );
  }
}

// ── Definition Picker Dialog ─────────────────────────────────────────────────
class _DefinitionPickerDialog extends StatelessWidget {
  final String word;
  final List<Map<String, String>> definitions;

  const _DefinitionPickerDialog({
    required this.word,
    required this.definitions,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.menu_book, color: AppTheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Definitions for "$word"',
                    style: GoogleFonts.poppins(
                        fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Text(
              'Tap a definition to use it',
              style: GoogleFonts.poppins(
                  fontSize: 12, color: AppTheme.textMedium),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.5,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: definitions.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final def = definitions[index];
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.pop(context, def['definition']),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Part of speech badge
                          if (def['partOfSpeech']!.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              margin: const EdgeInsets.only(bottom: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                def['partOfSpeech']!,
                                style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    color: AppTheme.primary,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          // Definition text
                          Text(
                            def['definition']!,
                            style: GoogleFonts.poppins(
                                fontSize: 13, color: AppTheme.textDark),
                          ),
                          // Example if available
                          if (def['example']!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                '"${def['example']}"',
                                style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: AppTheme.textMedium,
                                    fontStyle: FontStyle.italic),
                              ),
                            ),
                        ],
                      ),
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