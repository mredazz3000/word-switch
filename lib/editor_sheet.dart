import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'word_switch_logic.dart';

/// شاشة تغيير الكلمتين وتصفير العدادات.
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
                style: const TextStyle(color: Color(0xFFFF4D5E), fontSize: 13),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton(
                  onPressed: _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF35E08F),
                    foregroundColor: const Color(0xFF070B09),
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
