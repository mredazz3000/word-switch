import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'word_switch_logic.dart';

const Color kGreen = Color(0xFF35E08F);
const Color kRed = Color(0xFFFF4D5E);
const Color kBackground = Color(0xFF070B09);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final WordSwitchController controller = WordSwitchController(
    store: PrefsWordSwitchStore(),
  );
  controller.load();
  runApp(WordSwitchApp(controller: controller));
}

class WordSwitchApp extends StatelessWidget {
  const WordSwitchApp({super.key, required this.controller});

  final WordSwitchController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'تبديل',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: 'Cairo',
        scaffoldBackgroundColor: kBackground,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kGreen,
          brightness: Brightness.dark,
        ),
      ),
      home: WordSwitchScreen(controller: controller),
    );
  }
}

class WordSwitchScreen extends StatefulWidget {
  const WordSwitchScreen({super.key, required this.controller});

  final WordSwitchController controller;

  @override
  State<WordSwitchScreen> createState() => _WordSwitchScreenState();
}

class _WordSwitchScreenState extends State<WordSwitchScreen>
    with WidgetsBindingObserver {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => widget.controller.tick(),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.resumeCounting();
    } else {
      widget.controller.pauseCounting();
    }
  }

  void _toggle() {
    HapticFeedback.lightImpact();
    widget.controller.toggle();
  }

  Future<void> _openEditor() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0E1512),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext context) =>
          WordEditorSheet(controller: widget.controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (BuildContext context, _) {
        final WordSwitchController c = widget.controller;
        final bool firstActive = c.activeIndex == 0;
        final Color activeColor = firstActive ? kGreen : kRed;

        return Scaffold(
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.15),
                radius: 1.25,
                colors: <Color>[Color(0xFF0D1611), kBackground],
              ),
            ),
            child: Stack(
              children: <Widget>[
                // الهالة بتتحرك بين الكلمتين بدل ما تنور وتطفي.
                AnimatedAlign(
                  alignment: firstActive
                      ? const Alignment(0, -0.46)
                      : const Alignment(0, 0.46),
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.easeInOutCubic,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 520),
                    curve: Curves.easeInOutCubic,
                    width: 330,
                    height: 330,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: <Color>[
                          activeColor.withValues(alpha: 0.30),
                          activeColor.withValues(alpha: 0.06),
                          activeColor.withValues(alpha: 0.0),
                        ],
                        stops: const <double>[0.0, 0.55, 1.0],
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: Column(
                    children: <Widget>[
                      _Header(onEdit: _openEditor),
                      Expanded(
                        child: WordPane(
                          word: c.words[0],
                          active: firstActive,
                          color: kGreen,
                          total: c.elapsedFor(0),
                          onTap: _toggle,
                        ),
                      ),
                      SwitchToggle(
                        activeColor: activeColor,
                        firstActive: firstActive,
                        onTap: _toggle,
                      ),
                      Expanded(
                        child: WordPane(
                          word: c.words[1],
                          active: !firstActive,
                          color: kRed,
                          total: c.elapsedFor(1),
                          onTap: _toggle,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.only(bottom: 18),
                        child: Text(
                          'دوس على أي كلمة أو على المفتاح',
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 12.5,
                            color: Color(0xFF56645C),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onEdit});

  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 20, 0),
      child: Row(
        children: <Widget>[
          IconButton(
            onPressed: onEdit,
            tooltip: 'تغيير الكلمتين',
            icon: const Icon(Icons.tune_rounded, color: Color(0xFF7D8F86)),
          ),
          const Spacer(),
          const Text(
            'تبديل',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF7D8F86),
            ),
          ),
        ],
      ),
    );
  }
}

class WordPane extends StatelessWidget {
  const WordPane({
    super.key,
    required this.word,
    required this.active,
    required this.color,
    required this.total,
    required this.onTap,
  });

  final String word;
  final bool active;
  final Color color;
  final Duration total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color wordColor = active ? color : const Color(0xFF4A4F4C);
    return Semantics(
      button: true,
      label: word,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOut,
                    style: TextStyle(
                      fontFamily: 'SpaceGrotesk',
                      fontSize: active ? 66 : 50,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      letterSpacing: 1.5,
                      color: wordColor,
                      shadows: active
                          ? <Shadow>[
                              Shadow(
                                color: color.withValues(alpha: 0.85),
                                blurRadius: 26,
                              ),
                              Shadow(
                                color: color.withValues(alpha: 0.45),
                                blurRadius: 60,
                              ),
                            ]
                          : const <Shadow>[],
                    ),
                    child: Text(word, textDirection: TextDirection.ltr),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 380),
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: active
                      ? color.withValues(alpha: 0.80)
                      : const Color(0xFF4A4F4C),
                ),
                child: Text(
                  'الإجمالي ${formatDuration(total)}',
                  textDirection: TextDirection.rtl,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SwitchToggle extends StatelessWidget {
  const SwitchToggle({
    super.key,
    required this.activeColor,
    required this.firstActive,
    required this.onTap,
  });

  final Color activeColor;
  final bool firstActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'تبديل الكلمة',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 156,
          height: 80,
          decoration: BoxDecoration(
            color: const Color(0xFF101815),
            borderRadius: BorderRadius.circular(40),
            border: Border.all(color: const Color(0xFF22302A), width: 1.5),
          ),
          child: AnimatedAlign(
            alignment: firstActive ? Alignment.centerRight : Alignment.centerLeft,
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeInOutCubic,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeInOutCubic,
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: activeColor,
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: activeColor.withValues(alpha: 0.55),
                      blurRadius: 22,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.swap_vert_rounded,
                  color: Color(0xFF07100C),
                  size: 30,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class WordEditorSheet extends StatefulWidget {
  const WordEditorSheet({super.key, required this.controller});

  final WordSwitchController controller;

  @override
  State<WordEditorSheet> createState() => _WordEditorSheetState();
}

class _WordEditorSheetState extends State<WordEditorSheet> {
  late final TextEditingController _first =
      TextEditingController(text: widget.controller.words[0]);
  late final TextEditingController _second =
      TextEditingController(text: widget.controller.words[1]);
  String? _error;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  void _save() {
    final bool ok = widget.controller.setWords(_first.text, _second.text);
    if (!ok) {
      setState(() {
        _error = 'اكتب كلمتين، كل واحدة من ١ لـ $kMaxWordLength حرف';
      });
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _confirmReset() async {
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        backgroundColor: const Color(0xFF0E1512),
        title: const Text('تصفير العدادات', textDirection: TextDirection.rtl),
        content: const Text(
          'هيرجع عدّاد الكلمتين لصفر. الكلمتين نفسهم مش هيتغيّروا.',
          textDirection: TextDirection.rtl,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('صفّر'),
          ),
        ],
      ),
    );
    if (yes == true) {
      widget.controller.resetTotals();
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Text(
            'الكلمتين',
            textDirection: TextDirection.rtl,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _first,
            textDirection: TextDirection.ltr,
            maxLength: kMaxWordLength,
            style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 20),
            decoration: const InputDecoration(
              labelText: 'الكلمة اللي فوق',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _second,
            textDirection: TextDirection.ltr,
            maxLength: kMaxWordLength,
            style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 20),
            decoration: const InputDecoration(
              labelText: 'الكلمة اللي تحت',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _error!,
                textDirection: TextDirection.rtl,
                style: const TextStyle(color: kRed, fontSize: 13),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton(
                  onPressed: _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: kGreen,
                    foregroundColor: kBackground,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('حفظ'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('إلغاء'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: _confirmReset,
            child: const Text('تصفير العدادات'),
          ),
          const Text(
            'العدّاد بيعدّ بس والتطبيق مفتوح قدامك.',
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Color(0xFF56645C)),
          ),
        ],
      ),
    );
  }
}

/// التخزين على الجهاز.
class PrefsWordSwitchStore implements WordSwitchStore {
  static const String _wordsKey = 'words';
  static const String _activeKey = 'activeIndex';
  static const String _totalsKey = 'totalsMs';

  @override
  Future<WordSwitchData?> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String>? words = prefs.getStringList(_wordsKey);
    if (words == null || words.length != 2) return null;
    final List<String>? totals = prefs.getStringList(_totalsKey);
    final List<int> totalsMs = <int>[0, 0];
    if (totals != null && totals.length == 2) {
      for (int i = 0; i < 2; i++) {
        totalsMs[i] = int.tryParse(totals[i]) ?? 0;
      }
    }
    return WordSwitchData(
      words: words,
      activeIndex: prefs.getInt(_activeKey) ?? 0,
      totalMilliseconds: totalsMs,
    );
  }

  @override
  Future<void> save(WordSwitchData data) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_wordsKey, data.words);
    await prefs.setInt(_activeKey, data.activeIndex);
    await prefs.setStringList(
      _totalsKey,
      data.totalMilliseconds.map((int ms) => ms.toString()).toList(),
    );
  }
}
