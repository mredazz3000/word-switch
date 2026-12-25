import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'editor_sheet.dart';
import 'word_switch_logic.dart';

const Color kGreen = Color(0xFF35E08F);
const Color kRed = Color(0xFFFF4D5E);
const Color kBackground = Color(0xFF070B09);
const Color kMuted = Color(0xFF4A4F4C);
const Color kCaption = Color(0xFF56645C);

const double kGlowSize = 330;
const double kToggleHeight = 80;
const double kToggleWidth = 156;

/// الكلمة في نص الجزء بتاعها، والعدّاد تحتها، فالمركز الحقيقي للكلمة
/// أعلى من نص الجزء بحوالي نص ارتفاع العدّاد.
const double kWordCounterOffset = 12;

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
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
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
            child: SafeArea(
              child: Column(
                children: <Widget>[
                  _Header(onEdit: _openEditor),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints box) {
                        final double paneHeight =
                            (box.maxHeight - kToggleHeight) / 2;
                        // مركز كل كلمة محسوب من نفس تقسيم الأعمدة، عشان الهالة
                        // تقع على الكلمة نفسها على أي مقاس شاشة.
                        final double centerFirst =
                            paneHeight / 2 - kWordCounterOffset;
                        final double centerSecond =
                            paneHeight + kToggleHeight + paneHeight / 2 -
                                kWordCounterOffset;
                        return Stack(
                          children: <Widget>[
                            // الهالة بتتحرك بين الكلمتين بدل ما تنور وتطفي.
                            // IgnorePointer عشان ماتبلعش الضغط على المفتاح.
                            IgnorePointer(
                              child: AnimatedPositioned(
                                duration: const Duration(milliseconds: 520),
                                curve: Curves.easeInOutCubic,
                                left: (box.maxWidth - kGlowSize) / 2,
                                top: (firstActive ? centerFirst : centerSecond) -
                                    kGlowSize / 2,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 520),
                                  curve: Curves.easeInOutCubic,
                                  width: kGlowSize,
                                  height: kGlowSize,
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
                            ),
                            Column(
                              children: <Widget>[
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
                              ],
                            ),
                          ],
                        );
                      },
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
                        color: kCaption,
                      ),
                    ),
                  ),
                ],
              ),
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
      padding: const EdgeInsets.fromLTRB(8, 6, 20, 0),
      child: Row(
        children: <Widget>[
          const Text(
            'تبديل',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF7D8F86),
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: onEdit,
            tooltip: 'تغيير الكلمتين',
            icon: const Icon(Icons.tune_rounded, color: Color(0xFF7D8F86)),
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
    final Color wordColor = active ? color : kMuted;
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
                padding: const EdgeInsets.symmetric(horizontal: 20),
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
                  color: active ? color.withValues(alpha: 0.80) : kMuted,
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
          width: kToggleWidth,
          height: kToggleHeight,
          decoration: BoxDecoration(
            color: const Color(0xFF101815),
            borderRadius: BorderRadius.circular(kToggleHeight / 2),
            border: Border.all(color: const Color(0xFF22302A), width: 1.5),
          ),
          child: AnimatedAlign(
            alignment:
                firstActive ? Alignment.centerRight : Alignment.centerLeft,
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
