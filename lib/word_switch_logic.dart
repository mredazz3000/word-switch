import 'package:flutter/foundation.dart';

/// الكلمتين الافتراضيتين.
const List<String> kDefaultWords = <String>['Focus', 'Rest'];

/// أقصى طول للكلمة الواحدة، عشان الكلمة تفضل جوه الشاشة على أي موبايل.
const int kMaxWordLength = 16;

/// بتنسيق الوقت: mm:ss، ولو عدّى ساعة بقت h:mm:ss.
String formatDuration(Duration d) {
  final int totalSeconds = d.inSeconds < 0 ? 0 : d.inSeconds;
  final int hours = totalSeconds ~/ 3600;
  final int minutes = (totalSeconds % 3600) ~/ 60;
  final int seconds = totalSeconds % 60;
  final String mm = minutes.toString().padLeft(2, '0');
  final String ss = seconds.toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$mm:$ss' : '$mm:$ss';
}

/// الحالة اللي بتتحفظ على الجهاز.
@immutable
class WordSwitchData {
  const WordSwitchData({
    required this.words,
    required this.activeIndex,
    required this.totalMilliseconds,
  });

  final List<String> words;
  final int activeIndex;
  final List<int> totalMilliseconds;
}

/// مكان التخزين. في التطبيق بيبقى SharedPreferences، وفي الاختبارات بيبقى في الذاكرة.
abstract class WordSwitchStore {
  Future<WordSwitchData?> load();
  Future<void> save(WordSwitchData data);
}

/// المنطق كله: مين الكلمة الشغالة، وكل كلمة قعدت قد إيه في الإجمالي.
///
/// العدّاد بيشتغل بس والتطبيق قدام المستخدم. لو التطبيق راح للخلفية
/// الوقت ده مش بيتحسب، عشان الرقم يبقى معناه حقيقي.
class WordSwitchController extends ChangeNotifier {
  WordSwitchController({
    required this.store,
    DateTime Function()? clock,
  })  : _clock = clock ?? DateTime.now {
    _segmentStart = _clock();
  }

  final WordSwitchStore store;
  final DateTime Function() _clock;

  List<String> _words = List<String>.of(kDefaultWords);
  int _activeIndex = 0;
  List<Duration> _totals = <Duration>[Duration.zero, Duration.zero];
  Duration _segmentElapsed = Duration.zero;
  DateTime _segmentStart = DateTime.fromMillisecondsSinceEpoch(0);
  bool _running = true;
  bool _loaded = false;
  int _savesDone = 0;

  List<String> get words => List<String>.unmodifiable(_words);
  int get activeIndex => _activeIndex;
  bool get loaded => _loaded;
  bool get running => _running;

  /// إجمالي الوقت اللي الكلمة قعدته شغالة، شامل الجزء اللي بيعدّي دلوقتي.
  Duration elapsedFor(int index) {
    final Duration base = _totals[index];
    if (_running && index == _activeIndex) return base + _segmentElapsed;
    return base;
  }

  /// عدد مرات الحفظ اللي خلصت، بيتستخدم في الاختبارات.
  int get savesDone => _savesDone;

  Future<void> load() async {
    final WordSwitchData? data = await store.load();
    if (data != null) {
      _words = List<String>.of(data.words);
      _activeIndex = data.activeIndex.clamp(0, 1);
      _totals = <Duration>[
        Duration(milliseconds: data.totalMilliseconds[0]),
        Duration(milliseconds: data.totalMilliseconds[1]),
      ];
    }
    _segmentElapsed = Duration.zero;
    _segmentStart = _clock();
    _running = true;
    _loaded = true;
    notifyListeners();
  }

  /// بينقل الشغل من الكلمة الحالية للتانية.
  void toggle() {
    if (_running) {
      // بنحسب الوقت من الساعة نفسها مش من آخر tick، عشان أي جزء من الثانية
      // عدّى بين آخر تحديث للشاشة والضغطة مايضيعش.
      _totals[_activeIndex] =
          _totals[_activeIndex] + _clock().difference(_segmentStart);
    }
    _activeIndex = _activeIndex == 0 ? 1 : 0;
    _segmentElapsed = Duration.zero;
    _segmentStart = _clock();
    _running = true;
    notifyListeners();
    _save();
  }

  /// بيتنادى كل ثانية من الواجهة، بيحدّث عدّاد الكلمة الشغالة.
  void tick() {
    if (!_running) return;
    final Duration next = _clock().difference(_segmentStart);
    if (next.inSeconds == _segmentElapsed.inSeconds) return;
    _segmentElapsed = next;
    notifyListeners();
  }

  /// التطبيق راح للخلفية: الوقت اللي عدّى بيتحسب، وبعد كده العدّاد بيقف.
  void pauseCounting() {
    if (!_running) return;
    _totals[_activeIndex] = _totals[_activeIndex] + _clock().difference(_segmentStart);
    _segmentElapsed = Duration.zero;
    _running = false;
    notifyListeners();
    _save();
  }

  /// التطبيق رجع قدام المستخدم.
  void resumeCounting() {
    if (_running) return;
    _segmentStart = _clock();
    _segmentElapsed = Duration.zero;
    _running = true;
    notifyListeners();
  }

  /// بتغيّر الكلمتين. بترجع false لو فيه كلمة فاضية بعد التشذيب.
  bool setWords(String first, String second) {
    final String a = first.trim();
    final String b = second.trim();
    if (a.isEmpty || b.isEmpty) return false;
    if (a.length > kMaxWordLength || b.length > kMaxWordLength) return false;
    _words = <String>[a, b];
    notifyListeners();
    _save();
    return true;
  }

  /// تصفير عدادات الكلمتين.
  void resetTotals() {
    _totals = <Duration>[Duration.zero, Duration.zero];
    _segmentElapsed = Duration.zero;
    _segmentStart = _clock();
    notifyListeners();
    _save();
  }

  void _save() {
    final WordSwitchData snapshot = WordSwitchData(
      words: List<String>.of(_words),
      activeIndex: _activeIndex,
      totalMilliseconds: <int>[
        elapsedFor(0).inMilliseconds,
        elapsedFor(1).inMilliseconds,
      ],
    );
    store.save(snapshot).whenComplete(() {
      _savesDone++;
    });
  }
}
