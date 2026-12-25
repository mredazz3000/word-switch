import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:word_switch/main.dart';
import 'package:word_switch/word_switch_logic.dart';

class MemoryStore implements WordSwitchStore {
  WordSwitchData? data;

  @override
  Future<WordSwitchData?> load() async => data;

  @override
  Future<void> save(WordSwitchData value) async {
    data = value;
  }
}

/// بنحمّل الخطوط الحقيقية، لأن الخط الافتراضي في الاختبارات بيرسم مربعات.
Future<void> loadAppFonts() async {
  const Map<String, String> fonts = <String, String>{
    'SpaceGrotesk': 'assets/fonts/SpaceGrotesk.ttf',
    'Cairo': 'assets/fonts/Cairo.ttf',
    'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
  };
  for (final MapEntry<String, String> entry in fonts.entries) {
    final FontLoader loader = FontLoader(entry.key);
    loader.addFont(rootBundle.load(entry.value));
    await loader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;
  late WordSwitchController controller;

  setUpAll(() async {
    await loadAppFonts();
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    Size logicalSize = const Size(360, 800),
    double pixelRatio = 3,
    List<String>? words,
  }) async {
    tester.view.physicalSize = logicalSize * pixelRatio;
    tester.view.devicePixelRatio = pixelRatio;
    addTearDown(tester.view.reset);

    now = DateTime(2026, 1, 1, 9);
    controller = WordSwitchController(
      store: MemoryStore(),
      clock: () => now,
    );
    if (words != null) {
      controller.setWords(words[0], words[1]);
    }
    await tester.pumpWidget(WordSwitchApp(controller: controller));
    await tester.pump(const Duration(milliseconds: 60));
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
  }

  testWidgets('الضغط على المفتاح بيبدّل الكلمة فعلاً',
      (WidgetTester tester) async {
    await pumpApp(tester);
    expect(controller.activeIndex, 0);
    await tester.tap(find.byType(SwitchToggle));
    await tester.pump(const Duration(milliseconds: 50));
    expect(controller.activeIndex, 1, reason: 'المفتاح مش بيبدّل');
    await tester.tap(find.byType(WordPane).first);
    await tester.pump(const Duration(milliseconds: 50));
    expect(controller.activeIndex, 0, reason: 'الضغط على الكلمة مش بيبدّل');
    await finish(tester);
  });

  testWidgets('غلاف: Focus شغالة فوق باللون الأخضر', (WidgetTester tester) async {
    await pumpApp(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/01_focus_active.png'),
    );
    await finish(tester);
  });

  testWidgets('منتصف الحركة: الهالة بين الكلمتين', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.byType(SwitchToggle));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));
    expect(controller.activeIndex, 1);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/02_mid_switch.png'),
    );
    await finish(tester);
  });

  testWidgets('بعد التبديل: Rest شغالة تحت باللون الأحمر',
      (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.byType(SwitchToggle));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(controller.activeIndex, 1);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/03_rest_active.png'),
    );
    await finish(tester);
  });

  testWidgets('العدادات بتمشي على الكلمة الشغالة', (WidgetTester tester) async {
    await pumpApp(tester);
    now = now.add(const Duration(seconds: 95));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byType(SwitchToggle));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    now = now.add(const Duration(seconds: 42));
    await tester.pump(const Duration(seconds: 1));
    expect(controller.elapsedFor(0), const Duration(seconds: 95));
    expect(controller.elapsedFor(1), const Duration(seconds: 42));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/04_counters.png'),
    );
    await finish(tester);
  });

  testWidgets('شاشة تغيير الكلمتين', (WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/05_editor.png'),
    );
    await finish(tester);
  });

  testWidgets('أطول كلمتين مسموحين على أصغر شاشة',
      (WidgetTester tester) async {
    await pumpApp(
      tester,
      logicalSize: const Size(320, 640),
      pixelRatio: 2,
      words: <String>['Concentration', 'Procrastination'],
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/06_long_words_small_screen.png'),
    );
    await finish(tester);
  });
}
