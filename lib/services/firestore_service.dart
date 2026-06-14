import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/deck.dart';

class FirestoreService {
  static final _db = FirebaseFirestore.instance;

  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  static Future<void> saveDeck(Deck deck) async {
    if (_uid == null) return;
    await _db
        .collection('users')
        .doc(_uid)
        .collection('decks')
        .doc(deck.id)
        .set({
      'id': deck.id,
      'title': deck.title,
      'subject': deck.subject,
      'sessionCount': deck.sessionCount,
      'lastStudiedDate': deck.lastStudiedDate,
      'cards': deck.cards
          .map((c) => {
                'id': c.id,
                'question': c.question,
                'answer': c.answer,
                'difficultyIndex': c.difficultyIndex,
              })
          .toList(),
    });
  }

  static Future<void> deleteDeck(String deckId) async {
    if (_uid == null) return;
    await _db
        .collection('users')
        .doc(_uid)
        .collection('decks')
        .doc(deckId)
        .delete();
  }

  static Future<List<Deck>> loadDecks() async {
    if (_uid == null) return [];
    final snapshot = await _db
        .collection('users')
        .doc(_uid)
        .collection('decks')
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      final cards = (data['cards'] as List).map((c) {
        final card = CardItem(
          id: c['id'],
          question: c['question'],
          answer: c['answer'],
        );
        card.difficultyIndex = c['difficultyIndex'];
        return card;
      }).toList();

      return Deck(
        id: data['id'],
        title: data['title'],
        subject: data['subject'],
        cards: cards,
        sessionCount: data['sessionCount'] ?? 0,
        lastStudiedDate: data['lastStudiedDate'] ?? '',
      );
    }).toList();
  }
}