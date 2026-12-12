import 'package:flutter_test/flutter_test.dart';
import 'package:smart_habit_tracker/models/habit.dart';
import 'package:smart_habit_tracker/models/quote.dart';

void main() {
  group('Habit model', () {
    test('local cache round trip keeps the history', () {
      const habit = Habit(
        id: 'abc123',
        title: 'Read',
        description: '10 pages',
        category: 'Study',
        frequency: 'Daily',
        doneOn: '2026-12-01',
        logs: {'2026-12-01': true, '2026-12-02': true},
      );
      final copy = Habit.fromCacheMap(habit.toCacheMap());
      expect(copy.id, 'abc123');
      expect(copy.title, 'Read');
      expect(copy.description, '10 pages');
      expect(copy.category, 'Study');
      expect(copy.doneOn, '2026-12-01');
      expect(copy.logs.keys, containsAll(['2026-12-01', '2026-12-02']));
    });

    test('Firestore map round trip', () {
      const habit = Habit(
        id: 'doc1',
        title: 'Pray on time',
        category: 'Religion',
        frequency: 'Weekly',
        doneOn: '2026-12-05',
        logs: {'2026-12-05': true},
      );
      final copy = Habit.fromFirestore('doc1', Map<String, dynamic>.from(habit.toFirestore()));
      expect(copy.id, 'doc1');
      expect(copy.frequency, 'Weekly');
      expect(copy.logs, {'2026-12-05': true});
    });

    test('done status is for today only', () {
      const old = Habit(title: 'Walk', category: 'Health', doneOn: '2000-01-01');
      expect(old.isDone, isFalse);
      expect(old.withDone(true).isDone, isTrue);
      expect(old.withDone(true).withDone(false).isDone, isFalse);
    });

    test('ticking a habit records the day in the history', () {
      const habit = Habit(title: 'Stretch', category: 'Sports');
      final done = habit.withDone(true);
      expect(done.logs[Habit.todayKey()], isTrue);
      expect(done.withDone(false).logs.containsKey(Habit.todayKey()), isFalse);
    });

    test('a weekly habit stays done until the week ends', () {
      final monday = DateTime.now().subtract(Duration(days: DateTime.now().weekday - 1));
      final habit = Habit(
        title: 'Call family',
        category: 'Relationships',
        frequency: 'Weekly',
        doneOn: Habit.todayKey(monday),
      );
      expect(habit.isDone, isTrue);
      final lastWeek = monday.subtract(const Duration(days: 8));
      expect(
        Habit(
          title: 'Call family',
          category: 'Relationships',
          frequency: 'Weekly',
          doneOn: Habit.todayKey(lastWeek),
        ).isDone,
        isFalse,
      );
    });
  });

  test('Quote.fromJson converts JSON into a Dart model', () {
    final quote = Quote.fromJson({'id': 7, 'quote': 'Keep going', 'author': 'Me'});
    expect(quote.id, 7);
    expect(quote.text, 'Keep going');
    expect(quote.author, 'Me');
    expect(quote.toJson()['quote'], 'Keep going');
  });
}
