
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

  // level 0 = row scanning
  // level 1 = item scanning inside selected row
  int level = 0;
  int rowIdx = 0;
  int itemIdx = 0;

  bool _active = true;
  bool _handlingEvent = false;

  bool _hasScannedRow = false;
  bool _hasScannedItem = false;

  Timer? _timer;
  StreamSubscription<BlinkEvent>? _sub;

  // Suggestions appear only after at least 2 letters.
  List<String> get _suggestions {
    if (text.isEmpty || text.endsWith(' ')) {
      return [];
    }

    final partial = text.trim().split(RegExp(r'\s+')).last;

    if (partial.length < 2) {
      return [];
    }

    return Predictor.suggest(text);
  }

  // Suggestions are placed AFTER alphabet rows.
  // This prevents the active alphabet row from shifting
  // when suggestions appear.
  List<List<String>> get _rows => [
    ..._letters,
    if (_suggestions.isNotEmpty) _suggestions,
    _controls,
  ];

  int get _suggestionRowIndex => _letters.length;

  bool get _eyesReady => EyeService.I.faceFound;
  bool get _eyeClosed => EyeService.I.closed;

  @override
  void initState() {
    super.initState();

    _sub = EyeService.I.events.listen(_onEvent);
    _restart();
  }

  @override
  void dispose() {
    _active = false;
    _timer?.cancel();
    _sub?.cancel();

    Tts.stop();

    super.dispose();
  }

  // ------------------------------------------------------------
  // SCAN TIMER
  // ------------------------------------------------------------

  void _restart() {
    _timer?.cancel();

    if (!_active || !mounted) return;

    final scanSpeed =
    AppSettings.I.scanMs.clamp(900, 3000).toInt();

    _timer = Timer.periodic(
      Duration(milliseconds: scanSpeed),
          (_) => _tick(),
    );
  }

  void _tick() {
    if (!mounted ||
        !_active ||
        _handlingEvent ||
        !_eyesReady ||
        _eyeClosed) {
      return;
    }

    final rows = _rows;

    if (rows.isEmpty) return;

    setState(() {
      if (rowIdx >= rows.length || rowIdx < 0) {
        rowIdx = 0;
        level = 0;
        itemIdx = 0;
        _hasScannedRow = false;
        _hasScannedItem = false;
        return;
      }

      if (level == 0) {
        if (!_hasScannedRow) {
          _hasScannedRow = true;
        } else {
          rowIdx = (rowIdx + 1) % rows.length;
        }

        itemIdx = 0;
        _hasScannedItem = false;
      } else {
        if (rows[rowIdx].isEmpty) return;

        if (!_hasScannedItem) {
          _hasScannedItem = true;
        } else {
          itemIdx = (itemIdx + 1) % rows[rowIdx].length;
        }
      }
    });
  }

  // ------------------------------------------------------------
  // BLINK EVENT HANDLING
  // ------------------------------------------------------------

  void _onEvent(BlinkEvent event) {
    if (!mounted ||
        !_active ||
        _handlingEvent ||
        !_eyesReady) {
      return;
    }

    unawaited(_handleEvent(event));
  }

  Future<void> _handleEvent(BlinkEvent event) async {
    if (!mounted || _handlingEvent) return;

    _handlingEvent = true;
    _timer?.cancel();

    try {
      switch (event) {
        case BlinkEvent.select:
          await _select();
          break;

        case BlinkEvent.back:
          _handleBack();
          break;

        case BlinkEvent.emergency:
          await _go(const EmergencyScreen());
          break;
      }
    } catch (e) {
      debugPrint('Keyboard blink event error: $e');
    } finally {
      if (mounted) {
        _handlingEvent = false;

        if (_active) {
          _restart();
        }
      }
    }
  }

  // ------------------------------------------------------------
  // LONG BLINK BACK
  // ------------------------------------------------------------

  void _handleBack() {
    if (!mounted) return;

    if (level == 1) {
      // Return to row scanning.
      setState(() {
        level = 0;
        itemIdx = 0;
        _hasScannedItem = false;
        _hasScannedRow = true;
      });
    } else {
      // Delete last character.
      setState(_delete);
    }
  }

  // ------------------------------------------------------------
  // OPEN ANOTHER SCREEN
  // ------------------------------------------------------------

  Future<void> _go(Widget screen) async {
    if (!mounted) return;

    _active = false;
    _timer?.cancel();

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );

    if (!mounted) return;

    _active = true;
  }

  // ------------------------------------------------------------
  // BLINK SELECTION
  // ------------------------------------------------------------

  Future<void> _select() async {
    if (!mounted || !_eyesReady) return;

    final rows = _rows;

    if (rows.isEmpty) return;

    if (rowIdx < 0 || rowIdx >= rows.length) {
      rowIdx = 0;
      level = 0;
      itemIdx = 0;
    }

    // FIRST BLINK: select a row.
    if (level == 0) {
      setState(() {
        rowIdx = rowIdx.clamp(0, rows.length - 1).toInt();
        level = 1;
        itemIdx = 0;
        _hasScannedItem = false;
      });

      return;
    }

    // SECOND / NEXT BLINK: select item.
    final selectedRow =
    rowIdx.clamp(0, rows.length - 1).toInt();

    final selectedItems = rows[selectedRow];

    if (selectedItems.isEmpty) return;

    final selectedIndex =
    itemIdx.clamp(0, selectedItems.length - 1).toInt();

    final selected = selectedItems[selectedIndex];

    final isSuggestion =
        _suggestions.isNotEmpty &&
            selectedRow == _suggestionRowIndex;

    await _activate(
      selected,
      isSuggestion,
      selectedRow,
      selectedIndex,
      selectedItems.length,
    );
  }

  // ------------------------------------------------------------
  // MANUAL TOUCH SELECTION
  // ------------------------------------------------------------

  void _tapItem(int row, int item) {
    if (_handlingEvent || !_active) return;

    final rows = _rows;

    if (row < 0 ||
        row >= rows.length ||
        item < 0 ||
        item >= rows[row].length) {
      return;
    }

    final selected = rows[row][item];

    final isSuggestion =
        _suggestions.isNotEmpty &&
            row == _suggestionRowIndex;

    unawaited(
      _manualActivate(
        selected,
        isSuggestion,
        row,
        item,
        rows[row].length,
      ),
    );
  }

  Future<void> _manualActivate(
      String selected,
      bool isSuggestion,
      int row,
      int item,
      int rowLength,
      ) async {
    if (_handlingEvent || !_active) return;

    _handlingEvent = true;
    _timer?.cancel();

    try {
      await _activate(
        selected,
        isSuggestion,
        row,
        item,
        rowLength,
      );
    } catch (e) {
      debugPrint('Manual keyboard selection error: $e');
    } finally {
      if (mounted) {
        _handlingEvent = false;

        if (_active) {
          _restart();
        }
      }
    }
  }

  // ------------------------------------------------------------
  // DELETE TEXT
  // ------------------------------------------------------------

  void _delete() {
    if (text.isNotEmpty) {
      text = text.substring(0, text.length - 1);
    }
  }

  // ------------------------------------------------------------
  // ACTIVATE LETTER, SUGGESTION OR CONTROL
  // ------------------------------------------------------------

  Future<void> _activate(
      String label,
      bool isSuggestion,
      int selectedRow,
      int selectedIndex,
      int rowLength,
      ) async {
    if (!mounted) return;

    // WORD SUGGESTION SELECTED
    if (isSuggestion) {
      final idx = text.lastIndexOf(' ');

      setState(() {
        text = '${text.substring(0, idx + 1)}$label ';

        // Suggestions disappear after completing a word.
        level = 0;
        rowIdx = 0;
        itemIdx = 0;

        _hasScannedRow = false;
        _hasScannedItem = false;
      });

      return;
    }

    switch (label) {
      case 'SPACE':
        setState(() {
          text += ' ';
          _returnToRowScanning(selectedRow);
        });
        break;

      case 'DEL':
        setState(() {
          _delete();
          _returnToRowScanning(selectedRow);
        });
        break;

      case 'CLEAR':
        setState(() {
          text = '';
          _returnToRowScanning(0);
        });
        break;

      case 'SPEAK':
        setState(() {
          _returnToRowScanning(selectedRow);
        });
        await _speak();
        break;

      case 'PHRASES':
        setState(() {
          _returnToRowScanning(selectedRow);
        });
        await _go(const PhrasesScreen());
        break;

      default:
      // LETTER SELECTED:
      // Stay inside the SAME row and highlight next letter.
        setState(() {
          text += label.toLowerCase();

          level = 1;
          rowIdx = selectedRow;

          itemIdx = (selectedIndex + 1) % rowLength;

          _hasScannedRow = true;
          _hasScannedItem = true;
        });
        break;
    }
  }

  void _returnToRowScanning(int row) {
    level = 0;
    rowIdx = row;
    itemIdx = 0;

    _hasScannedRow = true;
    _hasScannedItem = false;
  }

  // ------------------------------------------------------------
  // SPEAK MESSAGE
  // ------------------------------------------------------------

  Future<void> _speak() async {
    if (text.trim().isEmpty) return;

    final message = text.trim();

    Predictor.learn(message);

    final error = await Tts.speak(message);

    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  // ------------------------------------------------------------
  // PROFESSIONAL KEYBOARD ROW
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
        duration: const Duration(milliseconds: 160),
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: rowHighlight
              ? const Color(0xFFE5F3EF)
              : const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: rowHighlight
                ? C.accent
                : rowActive
                ? C.accent.withValues(alpha: 0.65)
                : C.border,
            width: rowHighlight ? 2 : 1,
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

                      final isControl = _controls.contains(items[j]);
                      final isPrimaryControl = items[j] == 'SPEAK';
                      final isDangerControl = items[j] == 'CLEAR';

                      Color keyColor = Colors.transparent;
                      Color textColor = C.text;

                      if (isSuggestion) {
                        textColor = C.accent;
                      }

                      if (itemHighlight) {
                        keyColor = C.accent;
                        textColor = Colors.white;
                      } else if (isPrimaryControl) {
                        keyColor = const Color(0xFFE1F1EC);
                        textColor = C.accent;
                      } else if (isDangerControl) {
                        keyColor = const Color(0xFFFFEEEE);
                        textColor = C.red;
                      } else if (isControl) {
                        keyColor = const Color(0xFFF0F5F3);
                        textColor = C.text;
                      }

                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 130),
                        margin: const EdgeInsets.all(2),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: keyColor,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: itemHighlight
                                ? C.accent
                                : isControl
                                ? C.border
                                : Colors.transparent,
                            width: 1,
                          ),
                          boxShadow: itemHighlight
                              ? [
                            BoxShadow(
                              color: C.accent.withValues(alpha: 0.18),
                              blurRadius: 5,
                              offset: const Offset(0, 2),
                            ),
                          ]
                              : null,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 3,
                              vertical: 7,
                            ),
                            child: Text(
                              items[j],
                              style: TextStyle(
                                fontSize: isControl
                                    ? 10
                                    : isSuggestion
                                    ? 15
                                    : 22,
                                fontWeight: FontWeight.w700,
                                letterSpacing: isControl ? 0.2 : 0,
                                color: textColor,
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
    final rows = _rows;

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
                  const SizedBox(width: 5),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Blink Keyboard',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: C.text,
                            letterSpacing: -0.4,
                          ),
                        ),
                        Text(
                          'Eye-controlled communication',
                          style: TextStyle(
                            fontSize: 11,
                            color: C.muted,
                            fontWeight: FontWeight.w500,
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

            // SCANNING STATUS
            Container(
              margin: const EdgeInsets.fromLTRB(12, 5, 12, 8),
              padding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F3EF),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: C.border),
              ),
              child: Row(
                children: [
                  Icon(
                    !_eyesReady
                        ? Icons.visibility_off_rounded
                        : _eyeClosed
                        ? Icons.pause_circle_outline
                        : Icons.visibility_rounded,
                    color: !_eyesReady ? C.red : C.accent,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      !_eyesReady
                          ? 'Eyes not found - look at camera'
                          : _eyeClosed
                          ? 'Blink detected - scanning paused'
                          : level == 0
                          ? 'Blink to select a row'
                          : 'Blink to select the next letter',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: C.text,
                      ),
                    ),
                  ),
                  Text(
                    !_eyesReady
                        ? 'PAUSED'
                        : _eyeClosed
                        ? 'HOLD'
                        : level == 0
                        ? 'ROW SCAN'
                        : 'LETTER SCAN',
                    style: TextStyle(
                      color: _eyesReady ? C.accent : C.red,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),

            // MESSAGE DISPLAY
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 105),
              margin: const EdgeInsets.fromLTRB(12, 2, 12, 9),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: C.border),
                boxShadow: [
                  BoxShadow(
                    color: C.text.withValues(alpha: 0.035),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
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
                          fontSize: 10,
                          letterSpacing: 1,
                          fontWeight: FontWeight.w800,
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

            // KEYBOARD
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9),
                child: Column(
                  children: [
                    for (int i = 0; i < rows.length; i++)
                      _keyboardRow(
                        i,
                        rows[i],
                        _suggestions.isNotEmpty &&
                            i == _suggestionRowIndex,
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
  bool _handlingEvent = false;
  bool _hasScannedFirst = false;

  Timer? _timer;
  StreamSubscription<BlinkEvent>? _sub;

  final ScrollController _sc = ScrollController();

  List<String> get items => [
    ...AppSettings.I.phrases,
    '<< Back to keyboard',
  ];

  bool get _eyesReady => EyeService.I.faceFound;
  bool get _eyeClosed => EyeService.I.closed;

  @override
  void initState() {
    super.initState();

    _sub = EyeService.I.events.listen(_onEvent);
    _restart();
  }

  @override
  void dispose() {
    _active = false;

    _timer?.cancel();
    _sub?.cancel();
    _sc.dispose();

    Tts.stop();

    super.dispose();
  }

  // ------------------------------------------------------------
  // SCAN TIMER
  // ------------------------------------------------------------

  void _restart() {
    _timer?.cancel();

    if (!_active || !mounted) return;

    final scanSpeed =
    AppSettings.I.scanMs.clamp(900, 3000).toInt();

    _timer = Timer.periodic(
      Duration(milliseconds: scanSpeed),
          (_) => _tick(),
    );
  }

  // ------------------------------------------------------------
  // PHRASE SCANNING
  // ------------------------------------------------------------

  void _tick() {
    if (!mounted ||
        !_active ||
        _handlingEvent ||
        !_eyesReady ||
        _eyeClosed) {
      return;
    }

    final list = items;

    if (list.isEmpty) return;

    setState(() {
      if (!_hasScannedFirst) {
        idx = 0;
        _hasScannedFirst = true;
      } else {
        idx = (idx + 1) % list.length;
      }
    });

    _scrollToIdx();
  }

  void _scrollToIdx() {
    if (!_sc.hasClients) return;

    final target = (idx * 88.0 - 100)
        .clamp(0.0, _sc.position.maxScrollExtent)
        .toDouble();

    _sc.animateTo(
      target,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  // ------------------------------------------------------------
  // SPEAK SELECTED PHRASE
  // ------------------------------------------------------------

  Future<void> _speakAt(int i) async {
    if (!mounted) return;

    final list = items;

    if (i < 0 || i >= list.length) return;

    if (i == list.length - 1) {
      _active = false;
      _timer?.cancel();

      Navigator.pop(context);
      return;
    }

    // Speak selected phrase.
    final error = await Tts.speak(list[i]);

    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }

    // Keep scanning active. The next timer tick moves
    // the highlight to the next phrase.
  }

  // ------------------------------------------------------------
  // BLINK EVENT HANDLING
  // ------------------------------------------------------------

  void _onEvent(BlinkEvent event) {
    if (!mounted ||
        !_active ||
        _handlingEvent ||
        !_eyesReady) {
      return;
    }

    unawaited(_handleEvent(event));
  }

  Future<void> _handleEvent(BlinkEvent event) async {
    if (!mounted || _handlingEvent) return;

    _handlingEvent = true;
    _timer?.cancel();

    try {
      switch (event) {
        case BlinkEvent.select:
          await _speakAt(idx);
          break;

        case BlinkEvent.back:
          _active = false;
          _timer?.cancel();

          if (mounted) {
            Navigator.pop(context);
          }
          break;

        case BlinkEvent.emergency:
          await _goEmergency();
          break;
      }
    } catch (e) {
      debugPrint('Quick phrases blink error: $e');
    } finally {
      if (mounted) {
        _handlingEvent = false;

        if (_active) {
          _restart();
        }
      }
    }
  }

  // ------------------------------------------------------------
  // EMERGENCY SCREEN
  // ------------------------------------------------------------

  Future<void> _goEmergency() async {
    if (!mounted) return;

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
  }

  // ------------------------------------------------------------
  // MANUAL PHRASE SELECTION
  // ------------------------------------------------------------

  Future<void> _manualSelect(int i) async {
    if (_handlingEvent || !_active) return;

    setState(() {
      idx = i;
      _hasScannedFirst = true;
    });

    _handlingEvent = true;
    _timer?.cancel();

    try {
      await _speakAt(i);
    } catch (e) {
      debugPrint('Manual phrase selection error: $e');
    } finally {
      if (mounted) {
        _handlingEvent = false;

        if (_active) {
          _restart();
        }
      }
    }
  }

  // ------------------------------------------------------------
  // PHRASES UI
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final list = items;

    if (idx >= list.length) {
      idx = list.length - 1;
    }

    if (idx < 0) {
      idx = 0;
    }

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
                    onPressed: () {
                      _active = false;
                      _timer?.cancel();
                      Navigator.pop(context);
                    },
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
                      !_eyesReady
                          ? Icons.visibility_off_rounded
                          : _eyeClosed
                          ? Icons.pause_circle_outline
                          : Icons.record_voice_over_rounded,
                      color: _eyesReady ? C.accent : Colors.red,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        !_eyesReady
                            ? 'Eyes not found - phrase scanning paused'
                            : _eyeClosed
                            ? 'Scanning paused during blink'
                            : 'Blink to speak the highlighted phrase.',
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
                    onTap: () => unawaited(_manualSelect(i)),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: highlighted ? C.accent : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: highlighted ? C.accent : C.border,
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
                            color: highlighted ? Colors.white : C.accent,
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
                                color: highlighted ? Colors.white : C.text,
                              ),
                            ),
                          ),
                          if (!isBack)
                            Icon(
                              Icons.volume_up_rounded,
                              size: 21,
                              color: highlighted ? Colors.white : C.muted,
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
