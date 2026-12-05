import 'package:flutter_test/flutter_test.dart';
import 'package:smart_habit_tracker/models/habit.dart';
import 'package:smart_habit_tracker/models/quote.dart';

void main() {
  group('Habit model', () {
    test('toMap / fromMap round trip', () {
      const habit = Habit(
        id: 3,
        title: 'Read',
        description: '10 pages',
        category: 'Study',
        frequency: 'Daily',
        doneOn: '2026-12-01',
      );
      final copy = Habit.fromMap(habit.toMap());
      expect(copy.id, 3);
      expect(copy.title, 'Read');
      expect(copy.description, '10 pages');
      expect(copy.category, 'Study');
      expect(copy.doneOn, '2026-12-01');
    });

    test('done status is for today only', () {
      const old = Habit(title: 'Walk', category: 'Health', doneOn: '2000-01-01');
      expect(old.isDone, isFalse);
      expect(old.withDone(true).isDone, isTrue);
      expect(old.withDone(true).withDone(false).isDone, isFalse);
    });
  });

  test('Quote.fromJson converts JSON into a Dart model', () {
    final quote = Quote.fromJson({'id': 7, 'quote': 'Keep going', 'author': 'Me'});
    expect(quote.id, 7);
    expect(quote.text, 'Keep going');
    expect(quote.author, 'Me');
  });
}
