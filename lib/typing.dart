
import 'dart:async';

import 'package:flutter/material.dart';

import 'core.dart';
import 'extras.dart';

// --------------------------------------------------------------
// KEYBOARD DATA
// --------------------------------------------------------------

const _letters = [
  ['A', 'B', 'C', 'D', 'E', 'F'],
  ['G', 'H', 'I', 'J', 'K', 'L'],
  ['M', 'N', 'O', 'P', 'Q', 'R'],
  ['S', 'T', 'U', 'V', 'W', 'X'],
  ['Y', 'Z', '.', ',', '?', '!'],
];

const _controls = [
  'SPACE',
  'DEL',
  'SPEAK',
  'PHRASES',
  'CLEAR',
];

// --------------------------------------------------------------
// KEYBOARD SCREEN
// --------------------------------------------------------------

class KeyboardScreen extends StatefulWidget {
  const KeyboardScreen({super.key});

  @override
  State<KeyboardScreen> createState() => _KeyboardScreenState();
}

class _KeyboardScreenState extends State<KeyboardScreen> {
  String text = '';

  int level = 0;
  int rowIdx = 0;
  int itemIdx = 0;
  int cycles = 0;

  bool _hasSug = false;
  bool _active = true;

  Timer? _timer;
  StreamSubscription<BlinkEvent>? _sub;

  List<List<String>> _rows() {
    final suggestions = Predictor.suggest(text);

    _hasSug = suggestions.isNotEmpty;

    return [
      if (suggestions.isNotEmpty) suggestions,
      ..._letters,
      _controls,
    ];
  }

  @override
  void initState() {
    super.initState();

    _sub = EyeService.I.events.listen(_onEvent);

    _restart();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sub?.cancel();

    Tts.stop();

    super.dispose();
  }

  void _restart() {
    _timer?.cancel();

    _timer = Timer.periodic(
      Duration(milliseconds: AppSettings.I.scanMs),
          (_) => _tick(),
    );
  }

  void _tick() {
    if (!mounted || !_active) return;

    setState(() {
      final rows = _rows();

      if (rows.isEmpty) return;

      rowIdx = rowIdx.clamp(0, rows.length - 1);

      if (level == 0) {
        rowIdx = (rowIdx + 1) % rows.length;
      } else {
        itemIdx++;

        if (itemIdx >= rows[rowIdx].length) {
          itemIdx = 0;
          cycles++;

          if (cycles >= 2) {
            level = 0;
            cycles = 0;
          }
        }
      }
    });
  }

  void _onEvent(BlinkEvent event) {
    if (!_active || !mounted) return;

    switch (event) {
      case BlinkEvent.select:
        _select();
        break;

      case BlinkEvent.back:
        if (level == 1) {
          setState(() {
            level = 0;
            cycles = 0;
            itemIdx = 0;
          });

          _restart();
        } else {
          setState(_del);
        }
        break;

      case BlinkEvent.emergency:
        _go(const EmergencyScreen());
        break;
    }
  }

  Future<void> _go(Widget screen) async {
    _active = false;
    _timer?.cancel();

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );

    if (!mounted) return;

    _active = true;

    _restart();
  }

  void _select() {
    if (!mounted) return;

    final rows = _rows();

    if (rows.isEmpty) return;

    if (level == 0) {
      setState(() {
        rowIdx = rowIdx.clamp(0, rows.length - 1);
        level = 1;
        itemIdx = 0;
        cycles = 0;
      });
    } else {
      rowIdx = rowIdx.clamp(0, rows.length - 1);
      itemIdx = itemIdx.clamp(0, rows[rowIdx].length - 1);

      final selected = rows[rowIdx][itemIdx];
      final isSuggestion = _hasSug && rowIdx == 0;

      setState(() {
        level = 0;
        rowIdx = 0;
        itemIdx = 0;
        cycles = 0;
      });

      _activate(selected, isSuggestion);
    }

    _restart();
  }

  void _tapItem(int row, int item) {
    final rows = _rows();

    if (row >= rows.length || item >= rows[row].length) return;

    final selected = rows[row][item];
    final isSuggestion = _hasSug && row == 0;

    setState(() {
      level = 0;
      rowIdx = 0;
      itemIdx = 0;
      cycles = 0;
    });

    _activate(selected, isSuggestion);

    _restart();
  }

  void _del() {
    if (text.isNotEmpty) {
      text = text.substring(0, text.length - 1);
    }
  }

  void _activate(String label, bool isSuggestion) {
    if (isSuggestion) {
      final idx = text.lastIndexOf(' ');

      setState(() {
        text = '${text.substring(0, idx + 1)}$label ';
      });

      return;
    }

    switch (label) {
      case 'SPACE':
        setState(() {
          text += ' ';
        });
        break;

      case 'DEL':
        setState(_del);
        break;

      case 'CLEAR':
        setState(() {
          text = '';
        });
        break;

      case 'SPEAK':
        _speak();
        break;

      case 'PHRASES':
        _go(const PhrasesScreen());
        break;

      default:
        setState(() {
          text += label.toLowerCase();
        });
        break;
    }
  }

  Future<void> _speak() async {
    if (text.trim().isEmpty) return;

    Predictor.learn(text);

    final error = await Tts.speak(text.trim());

    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
        ),
      );
    }
  }

  // ------------------------------------------------------------
  // KEYBOARD ROW
  // ------------------------------------------------------------

  Widget _row(int i, List<String> items, bool isSuggestion) {
    final rowActive = i == rowIdx;
    final rowHighlight = rowActive && level == 0;

    final highlightColor = isSuggestion ? C.accent : C.accent;

    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: rowHighlight ? highlightColor : C.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: rowActive ? highlightColor : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            for (int j = 0; j < items.length; j++)
              Expanded(
                child: GestureDetector(
                  onTap: () => _tapItem(i, j),
                  child: Builder(
                    builder: (context) {
                      final itemHighlight =
                          rowActive && level == 1 && j == itemIdx;

                      final highlighted =
                          rowHighlight || itemHighlight;

                      final big = items[j].length <= 2;

                      return Container(
                        margin: const EdgeInsets.all(2),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: itemHighlight
                              ? highlightColor
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: itemHighlight
                              ? Border.all(
                            color: Colors.white70,
                            width: 1,
                          )
                              : null,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Text(
                              items[j],
                              style: TextStyle(
                                fontSize: big ? 32 : 19,
                                fontWeight: FontWeight.bold,
                                color: highlighted
                                    ? Colors.black
                                    : Colors.white,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // KEYBOARD UI
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final rows = _rows();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 12, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back),
                  ),

                  const EyeStatus(),

                  const Spacer(),

                  Text(
                    level == 0 ? 'SELECT ROW' : 'SELECT LETTER',
                    style: const TextStyle(
                      color: Colors.white60,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            const DebugOverlay(),

            Container(
              width: double.infinity,
              height: 110,
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF080B14),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: C.accent,
                  width: 2,
                ),
              ),
              child: Text(
                text.isEmpty ? 'Type with blinks...' : '$text|',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 28,
                  color: text.isEmpty
                      ? Colors.white30
                      : Colors.white,
                ),
              ),
            ),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  children: [
                    for (int i = 0; i < rows.length; i++)
                      _row(
                        i,
                        rows[i],
                        _hasSug && i == 0,
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------------------
// QUICK PHRASES
// --------------------------------------------------------------

class PhrasesScreen extends StatefulWidget {
  const PhrasesScreen({super.key});

  @override
  State<PhrasesScreen> createState() => _PhrasesScreenState();
}

class _PhrasesScreenState extends State<PhrasesScreen> {
  int idx = 0;

  bool _active = true;

  Timer? _timer;

  StreamSubscription<BlinkEvent>? _sub;

  final ScrollController _sc = ScrollController();

  List<String> get items => [
    ...AppSettings.I.phrases,
    '<< Back to keyboard',
  ];

  @override
  void initState() {
    super.initState();

    _sub = EyeService.I.events.listen(_onEvent);

    _restart();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sub?.cancel();
    _sc.dispose();

    Tts.stop();

    super.dispose();
  }

  void _restart() {
    _timer?.cancel();

    _timer = Timer.periodic(
      Duration(milliseconds: AppSettings.I.scanMs),
          (_) => _tick(),
    );
  }

  void _tick() {
    if (!mounted || !_active) return;

    final list = items;

    if (list.isEmpty) return;

    setState(() {
      idx = (idx + 1) % list.length;
    });

    _scrollToIdx();
  }

  void _scrollToIdx() {
    if (!_sc.hasClients) return;

    final target = (idx * 96.0 - 120).clamp(
      0.0,
      _sc.position.maxScrollExtent,
    );

    _sc.animateTo(
      target,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Future<void> _speakAt(int i) async {
    final list = items;

    if (i < 0 || i >= list.length) return;

    if (i == list.length - 1) {
      Navigator.pop(context);
      return;
    }

    final error = await Tts.speak(list[i]);

    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
        ),
      );
    }
  }

  void _onEvent(BlinkEvent event) {
    if (!_active || !mounted) return;

    switch (event) {
      case BlinkEvent.select:
        _speakAt(idx);
        _restart();
        break;

      case BlinkEvent.back:
        Navigator.pop(context);
        break;

      case BlinkEvent.emergency:
        _goEmergency();
        break;
    }
  }

  Future<void> _goEmergency() async {
    _active = false;
    _timer?.cancel();

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const EmergencyScreen(),
      ),
    );

    if (!mounted) return;

    _active = true;

    _restart();
  }

  // ------------------------------------------------------------
  // PHRASES UI
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final list = items;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 12, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back),
                  ),

                  const Text(
                    'Quick Phrases',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const Spacer(),

                  const EyeStatus(),
                ],
              ),
            ),

            const DebugOverlay(),

            Expanded(
              child: ListView.builder(
                controller: _sc,
                padding: const EdgeInsets.all(12),
                itemCount: list.length,
                itemExtent: 96,
                itemBuilder: (context, i) {
                  final highlighted = i == idx;

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        idx = i;
                      });

                      _speakAt(i);
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: highlighted ? C.accent : C.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: highlighted
                              ? C.accent
                              : Colors.white12,
                          width: 2,
                        ),
                      ),
                      child: Text(
                        list[i],
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                          color: highlighted
                              ? Colors.black
                              : Colors.white,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
