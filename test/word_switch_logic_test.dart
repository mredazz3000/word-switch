import 'package:flutter_test/flutter_test.dart';
import 'package:word_switch/word_switch_logic.dart';

class MemoryStore implements WordSwitchStore {
  WordSwitchData? data;
  int saves = 0;

  @override
  Future<WordSwitchData?> load() async => data;

  @override
  Future<void> save(WordSwitchData value) async {
    data = value;
    saves++;
  }
}

void main() {
  late DateTime now;
  late MemoryStore store;
  late WordSwitchController controller;

  setUp(() {
    now = DateTime(2026, 1, 1, 9);
    store = MemoryStore();
    controller = WordSwitchController(store: store, clock: () => now);
  });

  test('بيبدأ على الكلمة الأولى وعداد صفر', () {
    expect(controller.words, <String>['Focus', 'Rest']);
    expect(controller.activeIndex, 0);
    expect(controller.elapsedFor(0), Duration.zero);
    expect(controller.elapsedFor(1), Duration.zero);
  });

  test('التبديل ينقل الشغل ويثبّت الوقت اللي عدّى', () {
    now = now.add(const Duration(seconds: 90));
    controller.tick();
    expect(controller.elapsedFor(0), const Duration(seconds: 90));

    controller.toggle();
    expect(controller.activeIndex, 1);
    expect(controller.elapsedFor(0), const Duration(seconds: 90));
    expect(controller.elapsedFor(1), Duration.zero);

    now = now.add(const Duration(seconds: 30));
    controller.tick();
    expect(controller.elapsedFor(1), const Duration(seconds: 30));
    expect(controller.elapsedFor(0), const Duration(seconds: 90));
  });

  test('التبديل رجوع بيرجّع الكلمة الأولى والوقت بيتراكم', () {
    now = now.add(const Duration(seconds: 10));
    controller.toggle();
    now = now.add(const Duration(seconds: 20));
    controller.toggle();
    expect(controller.activeIndex, 0);
    expect(controller.elapsedFor(0), const Duration(seconds: 10));
    expect(controller.elapsedFor(1), const Duration(seconds: 20));
  });

  test('وقت الخلفية مش بيتحسب', () {
    now = now.add(const Duration(seconds: 10));
    controller.pauseCounting();
    expect(controller.elapsedFor(0), const Duration(seconds: 10));

    now = now.add(const Duration(minutes: 5));
    controller.tick();
    expect(controller.elapsedFor(0), const Duration(seconds: 10));

    controller.resumeCounting();
    now = now.add(const Duration(seconds: 5));
    controller.tick();
    expect(controller.elapsedFor(0), const Duration(seconds: 15));
  });

  test('تغيير الكلمتين بيرفض الفاضي والطويل', () {
    expect(controller.setWords('', 'Rest'), isFalse);
    expect(controller.setWords('Focus', '   '), isFalse);
    expect(controller.setWords('a' * (kMaxWordLength + 1), 'Rest'), isFalse);
    expect(controller.words, <String>['Focus', 'Rest']);
  });

  test('تغيير الكلمتين بيشذب المسافات ويقبل', () {
    expect(controller.setWords('  Work  ', ' Play '), isTrue);
    expect(controller.words, <String>['Work', 'Play']);
  });

  test('تصفير العدادات', () {
    now = now.add(const Duration(seconds: 45));
    controller.toggle();
    controller.resetTotals();
    expect(controller.elapsedFor(0), Duration.zero);
    expect(controller.elapsedFor(1), Duration.zero);
  });

  test('تنسيق الوقت', () {
    expect(formatDuration(Duration.zero), '00:00');
    expect(formatDuration(const Duration(seconds: 65)), '01:05');
    expect(
      formatDuration(const Duration(hours: 2, minutes: 3, seconds: 4)),
      '2:03:04',
    );
  });

  test('التحميل بيرجّع الحالة المحفوظة', () async {
    store.data = const WordSwitchData(
      words: <String>['Work', 'Play'],
      activeIndex: 1,
      totalMilliseconds: <int>[1000, 2000],
    );
    await controller.load();
    expect(controller.words, <String>['Work', 'Play']);
    expect(controller.activeIndex, 1);
    expect(controller.elapsedFor(0), const Duration(seconds: 1));
    expect(controller.elapsedFor(1), const Duration(seconds: 2));
  });

  test('التبديل بيتحفظ على الجهاز', () async {
    controller.toggle();
    await Future<void>.delayed(Duration.zero);
    expect(store.saves, 1);
    expect(store.data?.activeIndex, 1);
  });
}
