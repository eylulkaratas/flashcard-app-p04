import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

part 'deck.g.dart';

const _uuid = Uuid();

@HiveType(typeId: 0)
class Deck extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late String title;

  @HiveField(2)
  late String subject;

  @HiveField(3)
  late List<CardItem> cards;

  @HiveField(4)
  late int sessionCount;

  @HiveField(5)
  late String lastStudiedDate;

  Deck({
    String? id,
    required this.title,
    required this.subject,
    List<CardItem>? cards,
    int? sessionCount,
    String? lastStudiedDate,
  }) {
    this.id = id ?? _uuid.v4();
    this.cards = cards ?? [];
    this.sessionCount = sessionCount ?? 0;
    this.lastStudiedDate = lastStudiedDate ?? '';
  }
}

@HiveType(typeId: 1)
class CardItem extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late String question;

  @HiveField(2)
  late String answer;

  @HiveField(3)
  late int difficultyIndex;

  CardItem({
    String? id,
    required this.question,
    required this.answer,
    CardDifficulty difficulty = CardDifficulty.unseen,
  }) {
    this.id = id ?? _uuid.v4();
    this.difficultyIndex = difficulty.index;
  }

  CardDifficulty get difficulty => CardDifficulty.values[difficultyIndex];
  set difficulty(CardDifficulty d) => difficultyIndex = d.index;
}

enum CardDifficulty { unseen, easy, hard, again }