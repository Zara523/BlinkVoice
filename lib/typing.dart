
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
// BLINK KEYBOARD SCREEN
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

  bool _active = true;

  Timer? _timer;
  StreamSubscription<BlinkEvent>? _sub;

  List<String> get _suggestions => Predictor.suggest(text);

  List<List<String>> get _rows => [
    if (_suggestions.isNotEmpty) _suggestions,
    ..._letters,
    _controls,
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

    final rows = _rows;

    if (rows.isEmpty) return;

    setState(() {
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
    if (!mounted || !_active) return;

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
          setState(_delete);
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

    final rows = _rows;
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
      final isSuggestion =
          _suggestions.isNotEmpty && rowIdx == 0;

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
    final rows = _rows;

    if (row >= rows.length || item >= rows[row].length) {
      return;
    }

    final selected = rows[row][item];
    final isSuggestion =
        _suggestions.isNotEmpty && row == 0;

    setState(() {
      level = 0;
      rowIdx = 0;
      itemIdx = 0;
      cycles = 0;
    });

    _activate(selected, isSuggestion);
    _restart();
  }

  void _delete() {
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
        setState(() => text += ' ');
        break;

      case 'DEL':
        setState(_delete);
        break;

      case 'CLEAR':
        setState(() => text = '');
        break;

      case 'SPEAK':
        _speak();
        break;

      case 'PHRASES':
        _go(const PhrasesScreen());
        break;

      default:
        setState(() => text += label.toLowerCase());
        break;
    }
  }

  Future<void> _speak() async {
    if (text.trim().isEmpty) return;

    Predictor.learn(text);

    final error = await Tts.speak(text.trim());

    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  // ------------------------------------------------------------
  // KEYBOARD ROW
  // ------------------------------------------------------------

  Widget _keyboardRow(
      int index,
      List<String> items,
      bool isSuggestion,
      ) {
    final rowActive = index == rowIdx;
    final rowHighlight = rowActive && level == 0;

    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: rowHighlight
              ? const Color(0xFFD8F0E9)
              : C.card,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: rowActive
                ? C.accent
                : const Color(0xFFDCEAE5),
            width: rowActive ? 2.2 : 1,
          ),
        ),
        child: Row(
          children: [
            for (int j = 0; j < items.length; j++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _tapItem(index, j),
                  child: Builder(
                    builder: (context) {
                      final itemHighlight =
                          rowActive && level == 1 && j == itemIdx;

                      final highlighted =
                          rowHighlight || itemHighlight;

                      final isControl =
                      _controls.contains(items[j]);

                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        margin: const EdgeInsets.all(3),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: itemHighlight
                              ? C.accent
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(11),
                          border: itemHighlight
                              ? Border.all(color: C.accent)
                              : null,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 3,
                              vertical: 8,
                            ),
                            child: Text(
                              items[j],
                              style: TextStyle(
                                fontSize: isControl ? 11 : 23,
                                fontWeight: FontWeight.bold,
                                color: highlighted
                                    ? Colors.white
                                    : isSuggestion
                                    ? C.accent
                                    : C.text,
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
  // KEYBOARD SCREEN UI
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final rows = _rows;

    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 5, 14, 5),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: C.text,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Blink Keyboard',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: C.text,
                          ),
                        ),
                        Text(
                          'Communicate with your eyes',
                          style: TextStyle(
                            fontSize: 12,
                            color: C.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const EyeStatus(),
                ],
              ),
            ),

            const DebugOverlay(),

            // Scanning status
            Container(
              margin: const EdgeInsets.fromLTRB(12, 5, 12, 8),
              padding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFE2F4EF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.visibility_rounded,
                    color: C.accent,
                    size: 21,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      level == 0
                          ? 'Blink to select a row'
                          : 'Blink to select a letter',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: C.text,
                      ),
                    ),
                  ),
                  Text(
                    level == 0 ? 'ROW SCAN' : 'LETTER SCAN',
                    style: TextStyle(
                      color: C.accent,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            // Message preview
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 105),
              margin: const EdgeInsets.fromLTRB(12, 2, 12, 9),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: const Color(0xFFDCEAE5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.edit_note_rounded,
                        size: 20,
                        color: C.accent,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'YOUR MESSAGE',
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1,
                          fontWeight: FontWeight.bold,
                          color: C.muted,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${text.length} characters',
                        style: TextStyle(
                          fontSize: 10,
                          color: C.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    text.isEmpty ? 'Start typing with blinks...' : '$text |',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 21,
                      color: text.isEmpty ? C.muted : C.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            // Keyboard
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9),
                child: Column(
                  children: [
                    for (int i = 0; i < rows.length; i++)
                      _keyboardRow(
                        i,
                        rows[i],
                        _suggestions.isNotEmpty && i == 0,
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 5),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------------------
// QUICK PHRASES SCREEN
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

    final target = (idx * 88.0 - 100).clamp(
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
        SnackBar(content: Text(error)),
      );
    }
  }

  void _onEvent(BlinkEvent event) {
    if (!mounted || !_active) return;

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
      backgroundColor: C.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 5, 14, 5),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: C.text,
                  ),
                  Expanded(
                    child: Text(
                      'Quick Phrases',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: C.text,
                      ),
                    ),
                  ),
                  const EyeStatus(),
                ],
              ),
            ),

            const DebugOverlay(),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2F4EF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.record_voice_over_rounded,
                      color: C.accent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Blink or tap a phrase to speak instantly.',
                        style: TextStyle(
                          fontSize: 13,
                          color: C.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Expanded(
              child: ListView.builder(
                controller: _sc,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                itemCount: list.length,
                itemExtent: 82,
                itemBuilder: (context, i) {
                  final highlighted = i == idx;
                  final isBack = i == list.length - 1;

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      setState(() => idx = i);
                      _speakAt(i);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: highlighted
                            ? C.accent
                            : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: highlighted
                              ? C.accent
                              : const Color(0xFFDCEAE5),
                          width: highlighted ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isBack
                                ? Icons.arrow_back_rounded
                                : Icons.chat_bubble_outline_rounded,
                            size: 21,
                            color: highlighted
                                ? Colors.white
                                : C.accent,
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Text(
                              list[i],
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: highlighted
                                    ? Colors.white
                                    : C.text,
                              ),
                            ),
                          ),
                          if (!isBack)
                            Icon(
                              Icons.volume_up_rounded,
                              size: 21,
                              color: highlighted
                                  ? Colors.white
                                  : C.muted,
                            ),
                        ],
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
