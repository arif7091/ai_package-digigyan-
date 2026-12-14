import 'dart:math';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_riverpod/jaspr_riverpod.dart';
import '../utils/html_stub.dart' if (dart.library.html) '../utils/html_web.dart' as html;
import '../state/activities_provider.dart';
import '../utils/server_navigation.dart' if (dart.library.html) '../utils/web_navigation.dart';

enum _QuestionKind { mcq, tf, fib }

@client
class ExploreActivitiesPage extends StatefulComponent {
  final String? bookId;

  const ExploreActivitiesPage({super.key, this.bookId});

  @override
  State<ExploreActivitiesPage> createState() => _ExploreActivitiesPageState();
}

class _ExploreActivitiesPageState extends State<ExploreActivitiesPage> {
  bool _sidebarOpen = true;

  /// Key format: "${questionIndex}_$blankIndex"
  Map<String, String> _answers = {};
  bool _submitted = false;
  bool _showAnswers = false;
  int _score = 0;

  bool _showResultModal = false;
  String _resultMessage = "";
  String? _toastMessage;
  String? _selectedWord;

  Map<int, int> _mtfMatches = {};
  Map<int, int> _mtfCorrectMatches = {};
  int? _activeMTFQuestion;
  int? _activeMTFOption;
  int? _draggedMTFQuestion;
  int? _draggedMTFOption;
  List _mtfLinePositions = [];

  int _prevChapter = -1;
  int _prevActivity = -1;
  List<String> _wordBox = [];
  List _mtfOptions = [];
  List _mtfQuestions = [];

  bool _hasTFQuestions = false;
  bool _hasFIBQuestions = false;
  List<dynamic> _regularQuestions = [];

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      Future.microtask(() {
        if (component.bookId != null) {
          context.read(activitiesProvider.notifier).fetchActivities(component.bookId!);
        }
      });

      html.window.onResize.listen((_) {
        if (_mtfQuestions.isNotEmpty) _updateMTFLines();
      });

      if (html.window.innerWidth != null && (html.window.innerWidth as num) <= 768) {
        _sidebarOpen = false;
      }
    }
  }

  void _showToast(String message) {
    setState(() {
      _toastMessage = message;
    });
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _toastMessage = null);
    });
  }

  String _cleanQuestionText(dynamic raw) {
    return (raw ?? '')
        .toString()
        .replaceFirst(RegExp(r'^\s*\|\s*'), '')
        .trim();
  }

  List<String> _splitAnswerWords(dynamic rawAns) {
    if (rawAns == null) return [];
    String str = '';
    if (rawAns is String) {
      str = rawAns;
    } else if (rawAns is Map) {
      str = (rawAns['PR_VALUE'] ?? rawAns['PR_TEXT'] ?? rawAns['value'] ?? '').toString();
    } else {
      str = rawAns.toString();
    }

    return str
        .split(RegExp(r'[,|]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  _QuestionKind _detectQuestionKind(dynamic q, String fallbackActivityType) {
    final options = q['PR_OPTIONS'] as List? ?? [];
    if (options.isNotEmpty) return _QuestionKind.mcq;

    final qText = _cleanQuestionText(q['PR_QUESTION']);
    final hasBlanks = RegExp(r'_{2,}').hasMatch(qText);
    final normAns = _normalizeAnswer(q['PR_ANSWER']);

    if (!hasBlanks && (normAns == 't' || normAns == 'f')) {
      return _QuestionKind.tf;
    }
    if (!hasBlanks &&
        (fallbackActivityType == 'TF' ||
            fallbackActivityType == 'TRUE_FALSE' ||
            fallbackActivityType == 'TRUE AND FALSE' ||
            fallbackActivityType == 'TRUE/FALSE') &&
        (normAns == 't' || normAns == 'f')) {
      return _QuestionKind.tf;
    }
    return _QuestionKind.fib;
  }

  int _getBlankCount(dynamic q) {
    final qText = _cleanQuestionText(q['PR_QUESTION']);
    final matches = RegExp(r'_{2,}').allMatches(qText).length;
    return matches > 0 ? matches : 1;
  }

  List<String> _getExpectedBlanks(dynamic q) {
    final blankCount = _getBlankCount(q);
    final rawAns = (q['PR_ANSWER'] ?? '').toString().trim();
    final parts = _splitAnswerWords(rawAns);

    if (blankCount > 1 && parts.length >= blankCount) {
      return parts.take(blankCount).toList();
    }
    return List.filled(blankCount, rawAns);
  }

  void _checkAndComputeData(ActivitiesState state) {
    if (state.selectedChapterIndex != _prevChapter || state.selectedActivityIndex != _prevActivity) {
      _prevChapter = state.selectedChapterIndex;
      _prevActivity = state.selectedActivityIndex;

      _answers = {};
      _mtfMatches = {};
      _mtfCorrectMatches = {};
      _mtfLinePositions = [];
      _selectedWord = null;
      _draggedMTFQuestion = null;
      _draggedMTFOption = null;
      _activeMTFQuestion = null;
      _activeMTFOption = null;
      _submitted = false;
      _showAnswers = false;
      _score = 0;

      final chapters = state.chapters;
      final currentChapter = chapters.isNotEmpty && _prevChapter < chapters.length ? chapters[_prevChapter] : null;
      final activities = currentChapter?['activities'] as List? ?? [];
      final currentActivity =
      activities.isNotEmpty && _prevActivity < activities.length ? activities[_prevActivity] : null;
      final activityData = currentActivity?['activity_data'];
      final allQuestions = activityData?['PR_QUESTIONS'] as List? ?? [];
      final activityType = (currentActivity?['activity_type'] ?? '').toString().trim().toUpperCase();

      _mtfQuestions = [];
      _regularQuestions = [];
      _hasTFQuestions = false;
      _hasFIBQuestions = false;

      for (final q in allQuestions) {
        final dataList = q['PR_DATA'] as List?;
        if (dataList != null && dataList.isNotEmpty) {
          for (final data in dataList) {
            if (data is! Map) continue;
            final qObj = data['PR_QUESTION'];
            final aObj = data['PR_ANSWER'];
            final qVal = (qObj is Map ? (qObj['PR_VALUE'] ?? '') : (qObj ?? '')).toString().trim();
            final qType = (qObj is Map ? (qObj['PR_TYPE'] ?? 'text') : 'text').toString().trim();
            final aVal = (aObj is Map ? (aObj['PR_VALUE'] ?? '') : (aObj ?? '')).toString().trim();
            final aType = (aObj is Map ? (aObj['PR_TYPE'] ?? 'text') : 'text').toString().trim();

            if (qVal.isNotEmpty || aVal.isNotEmpty) {
              _mtfQuestions.add({
                'question': qVal,
                'questionType': qType,
                'answer': aVal,
                'answerType': aType,
              });
            }
          }
        } else {
          _regularQuestions.add(q);
          final kind = _detectQuestionKind(q, activityType);
          if (kind == _QuestionKind.tf) _hasTFQuestions = true;
          if (kind == _QuestionKind.fib) _hasFIBQuestions = true;
        }
      }

      if (_mtfQuestions.isNotEmpty) {
        _mtfOptions = _mtfQuestions
            .map((q) => {
          'value': q['answer'] ?? '',
          'type': q['answerType'] ?? 'text',
        })
            .toList();
        if (_mtfOptions.length > 1) {
          _mtfOptions.shuffle(Random());
        }

        final Set<int> usedOptions = {};
        for (int i = 0; i < _mtfQuestions.length; i++) {
          final correctAns = _mtfQuestions[i]['answer'] ?? "";
          for (int j = 0; j < _mtfOptions.length; j++) {
            if (!usedOptions.contains(j) &&
                _normalizeAnswer(_mtfOptions[j]['value']) == _normalizeAnswer(correctAns)) {
              _mtfCorrectMatches[i] = j;
              usedOptions.add(j);
              break;
            }
          }
        }
      } else {
        _mtfOptions = [];
        _mtfCorrectMatches = {};
      }

      if (_hasFIBQuestions) {
        final heading = (currentActivity?['activity_heading'] ?? activityData?['PR_HEADING'] ?? '').toString();
        final bracketMatch = RegExp(r'\[([\s\S]*?)\]').firstMatch(heading);
        if (bracketMatch != null) {
          final words = bracketMatch
              .group(1)!
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
          _wordBox = words.toSet().toList()..shuffle(Random());
        } else {
          final List<String> extractedWords = [];
          for (final q in _regularQuestions) {
            if (_detectQuestionKind(q, activityType) == _QuestionKind.fib) {
              extractedWords.addAll(_splitAnswerWords(q['PR_ANSWER']));
            }
          }
          _wordBox = extractedWords.toSet().toList()..shuffle(Random());
        }
      } else {
        _wordBox = [];
      }
    }
  }

  String _normalizeAnswer(dynamic value) {
    if (value == null) return "";
    String str = value.toString().toLowerCase().trim();
    if (str == '✓' || str == '✔' || str == 'true' || str == 'yes') return 't';
    if (str == '✕' || str == '✖' || str == '✗' || str == 'false' || str == 'no') return 'f';
    str = str.replaceAll(RegExp(r'^\s*\(\s*[a-z]+\s*\)\s*', caseSensitive: false), '');
    str = str.replaceAll(RegExp(r'^\s*[a-z]+\.\s*', caseSensitive: false), '');
    str = str.replaceAll(RegExp(r'^\s*[a-z]+\)\s*', caseSensitive: false), '');
    str = str.replaceAll(RegExp(r'\s+'), ' ').trim();
    return str;
  }

  void _resetAnswers() {
    setState(() {
      _answers = {};
      _mtfMatches = {};
      _mtfLinePositions = [];
      _selectedWord = null;
      _draggedMTFQuestion = null;
      _draggedMTFOption = null;
      _activeMTFQuestion = null;
      _activeMTFOption = null;
      _submitted = false;
      _showAnswers = false;
      _score = 0;
    });
  }

  void _setBlankAnswer(int qIndex, int blankIndex, String value) {
    if (_submitted) return;
    setState(() {
      final key = '${qIndex}_$blankIndex';
      if (value.isEmpty) {
        _answers.remove(key);
      } else {
        _answers[key] = value;
      }
    });
  }

  bool _checkMCQ(dynamic question, int index) {
    final selected = _answers['${index}_0'] ?? "";
    final correct = question['PR_ANSWER']?.toString() ?? "";
    return _normalizeAnswer(selected) == _normalizeAnswer(correct);
  }

  bool _checkTF(dynamic question, int index) {
    final selected = _answers['${index}_0'] ?? "";
    final correct = question['PR_ANSWER']?.toString() ?? "";
    return _normalizeAnswer(selected) == _normalizeAnswer(correct);
  }

  bool _checkSingleBlank(dynamic question, int qIndex, int blankIndex) {
    final userVal = _answers['${qIndex}_$blankIndex'] ?? "";
    if (userVal.trim().isEmpty) return false;
    final expectedList = _getExpectedBlanks(question);
    final expected = blankIndex < expectedList.length ? expectedList[blankIndex] : "";
    return _normalizeAnswer(userVal) == _normalizeAnswer(expected);
  }

  bool _checkFIBQuestion(dynamic question, int qIndex) {
    final blankCount = _getBlankCount(question);
    for (int b = 0; b < blankCount; b++) {
      if (!_checkSingleBlank(question, qIndex, b)) return false;
    }
    return true;
  }

  bool _checkMTF(int index) {
    final selectedIndex = _mtfMatches[index];
    if (selectedIndex == null || selectedIndex < 0 || selectedIndex >= _mtfOptions.length) return false;
    final selectedAnswer = _mtfOptions[selectedIndex]['value'] ?? '';
    final correctAnswer = _mtfQuestions[index]['answer'] ?? '';
    return _normalizeAnswer(selectedAnswer) == _normalizeAnswer(correctAnswer);
  }

  void _assignMTFMatch(int qIndex, int aIndex) {
    if (_submitted) return;
    setState(() {
      _mtfMatches.removeWhere((k, v) => v == aIndex);
      _mtfMatches[qIndex] = aIndex;
      _activeMTFQuestion = null;
      _activeMTFOption = null;
      _draggedMTFQuestion = null;
      _draggedMTFOption = null;
    });
    _updateMTFLines();
  }

  void _updateMTFLines() {
    if (_mtfQuestions.isEmpty || !kIsWeb) return;
    Future.delayed(const Duration(milliseconds: 60), () {
      if (!mounted) return;
      final area = html.document.getElementById('mtf-match-area-ref');
      if (area == null) return;
      final areaRect = area.getBoundingClientRect();
      final List lines = [];

      void addLine(int qIndex, int aIndex, String status) {
      final qEl = html.document.getElementById('mtf-q-$qIndex');
      final aEl = html.document.getElementById('mtf-a-$aIndex');
      if (qEl != null && aEl != null) {
      final qRect = qEl.getBoundingClientRect();
      final aRect = aEl.getBoundingClientRect();
      lines.add({
      'qIndex': qIndex,
      'aIndex': aIndex,
      'status': status,
      'x1': (qRect.right - areaRect.left).toDouble(),
      'y1': (qRect.top + (qRect.height / 2) - areaRect.top).toDouble(),
      'x2': (aRect.left - areaRect.left).toDouble(),
      'y2': (aRect.top + (aRect.height / 2) - areaRect.top).toDouble(),
      });
      }
      }

      if (_showAnswers) {
      for (int qIndex = 0; qIndex < _mtfQuestions.length; qIndex++) {
      final userA = _mtfMatches[qIndex];
      final correctA = _mtfCorrectMatches[qIndex];

      if (userA != null && _checkMTF(qIndex)) {
      addLine(qIndex, userA, 'correct');
      } else {
      if (userA != null) {
      addLine(qIndex, userA, 'wrong');
      }
      if (correctA != null) {
      addLine(qIndex, correctA, 'solution');
      }
      }
      }
      } else {
      _mtfMatches.forEach((qIndex, aIndex) {
      final status = !_submitted
      ? 'pending'
          : (_checkMTF(qIndex) ? 'correct' : 'wrong');
      addLine(qIndex, aIndex, status);
      });
      }

      if (mounted) setState(() => _mtfLinePositions = lines);
    });
  }

  void _handleMobileMTFDropFromA(dynamic event, int qIndex) {
    if (_submitted || !kIsWeb) return;
    if (event.changedTouches == null || event.changedTouches.isEmpty) return;

    final touch = event.changedTouches[0];
    final target = html.document.elementFromPoint(touch.client.x.toInt(), touch.client.y.toInt());
    if (target != null) {
      final optionBtn = target.closest('[id^="mtf-a-"]');
      if (optionBtn != null) {
        final idStr = optionBtn.id.toString().replaceFirst('mtf-a-', '');
        final aIndex = int.tryParse(idStr);
        if (aIndex != null) {
          _assignMTFMatch(qIndex, aIndex);
          return;
        }
      }
    }
    setState(() => _draggedMTFQuestion = null);
  }

  void _handleMobileMTFDropFromB(dynamic event, int aIndex) {
    if (_submitted || !kIsWeb) return;
    if (event.changedTouches == null || event.changedTouches.isEmpty) return;

    final touch = event.changedTouches[0];
    final target = html.document.elementFromPoint(touch.client.x.toInt(), touch.client.y.toInt());
    if (target != null) {
      final questionBtn = target.closest('[id^="mtf-q-"]');
      if (questionBtn != null) {
        final idStr = questionBtn.id.toString().replaceFirst('mtf-q-', '');
        final qIndex = int.tryParse(idStr);
        if (qIndex != null) {
          _assignMTFMatch(qIndex, aIndex);
          return;
        }
      }
    }
    setState(() => _draggedMTFOption = null);
  }

  void _handleSubmit(String activityType) {
    final hasRegularAttempt = _answers.values.any((e) => e.trim().isNotEmpty);
    final hasMTFAttempt = _mtfMatches.isNotEmpty;

    if (!hasRegularAttempt && !hasMTFAttempt) {
      _showToast("Please answer or match at least one item before submitting.");
      return;
    }

    int calculatedScore = 0;
    final int totalItems = _regularQuestions.length + _mtfQuestions.length;

    for (int i = 0; i < _regularQuestions.length; i++) {
      final q = _regularQuestions[i];
      final kind = _detectQuestionKind(q, activityType);
      bool correct = false;
      if (kind == _QuestionKind.mcq) {
        correct = _checkMCQ(q, i);
      } else if (kind == _QuestionKind.tf) {
        correct = _checkTF(q, i);
      } else {
        correct = _checkFIBQuestion(q, i);
      }
      if (correct) calculatedScore++;
    }

    for (int i = 0; i < _mtfQuestions.length; i++) {
      if (_checkMTF(i)) calculatedScore++;
    }

    setState(() {
      _score = calculatedScore;
      _submitted = true;
      _showAnswers = false;
      _activeMTFQuestion = null;
      _activeMTFOption = null;
      _selectedWord = null;
      _resultMessage = "You scored $_score out of $totalItems!";
      _showResultModal = true;
    });

    if (_mtfQuestions.isNotEmpty) _updateMTFLines();
  }

  void _handleShowAnswers() {
    setState(() {
      _showAnswers = true;
      _submitted = true;
      _activeMTFQuestion = null;
      _activeMTFOption = null;
      _selectedWord = null;
    });

    if (_mtfQuestions.isNotEmpty) _updateMTFLines();
  }

  void _handleMobileWordDrop(dynamic event, String word) {
    if (_submitted || !kIsWeb) return;
    if (event.changedTouches == null || event.changedTouches.isEmpty) return;

    final touch = event.changedTouches[0];
    final target = html.document.elementFromPoint(touch.client.x.toInt(), touch.client.y.toInt());

    if (target != null) {
      final blank = target.closest('.fib-answer, .tf-answer');
      if (blank != null) {
        final qIdx = int.tryParse(blank.getAttribute('data-q-index') ?? '');
        final bIdx = int.tryParse(blank.getAttribute('data-blank-index') ?? '0') ?? 0;
        if (qIdx != null) {
          _setBlankAnswer(qIdx, bIdx, word);
          setState(() => _selectedWord = null);
        }
      }
    }
  }

  @override
  Component build(BuildContext context) {
    final state = context.watch(activitiesProvider);

    if (state.isLoading) {
      return div(classes: 'flex h-screen items-center justify-center bg-slate-50 px-4', [
        div(classes: 'animate-spin rounded-full h-11 w-11 md:h-14 md:w-14 border-t-4 border-b-4 border-indigo-600', []),
        p(classes: 'ml-4 md:ml-5 text-base md:text-xl font-black text-slate-700 tracking-wide', [
          text('Loading activities...'),
        ]),
      ]);
    }

    if (state.error.isNotEmpty) {
      return div(classes: 'flex flex-col h-screen items-center justify-center bg-slate-50 p-4 text-center', [
        h2(classes: 'text-lg md:text-2xl font-black text-red-500 mb-6', [text(state.error)]),
        button(
          type: ButtonType.button,
          classes:
          'px-8 py-3.5 bg-indigo-600 text-white rounded-2xl font-bold shadow-lg shadow-indigo-200 hover:bg-indigo-700 hover:-translate-y-1 transition-all duration-300 cursor-pointer',
          events: {'click': (e) => redirectTo('/?bookid=${component.bookId}')},
          [text('Go Back')],
        ),
      ]);
    }

    _checkAndComputeData(state);

    final chapters = state.chapters;
    final currentChapter = chapters.isNotEmpty && state.selectedChapterIndex < chapters.length
        ? chapters[state.selectedChapterIndex]
        : null;
    final activities = currentChapter?['activities'] as List? ?? [];
    final currentActivity = activities.isNotEmpty && state.selectedActivityIndex < activities.length
        ? activities[state.selectedActivityIndex]
        : null;
    final activityData = currentActivity?['activity_data'];
    final activityType = (currentActivity?['activity_type'] ?? '').toString().trim().toUpperCase();
    final totalCount = _regularQuestions.length + _mtfQuestions.length;

    return div(classes: 'flex flex-col h-screen max-h-screen bg-slate-50 font-sans overflow-hidden text-slate-800', [
      header(
        classes:
        'flex justify-between items-center px-3.5 md:px-8 py-2.5 md:py-4 bg-white/95 backdrop-blur-md shadow-xs border-b border-slate-200 z-30 shrink-0',
        [
          button(
            type: ButtonType.button,
            classes:
            'w-10 h-10 md:w-11 md:h-11 flex items-center justify-center rounded-xl md:rounded-2xl bg-slate-100 hover:bg-indigo-50 text-slate-700 hover:text-indigo-600 transition-all duration-300 active:scale-95 shrink-0 cursor-pointer',
            events: {'click': (e) => setState(() => _sidebarOpen = !_sidebarOpen)},
            [
              span(classes: 'text-xl md:text-2xl font-black leading-none', [text('☰')]),
            ],
          ),
          h1(
            classes:
            'text-base sm:text-lg md:text-2xl font-black text-slate-800 tracking-tight text-center flex-1 mx-2.5 md:mx-4 truncate',
            [
              text(state.bookData?['bookName'] ?? "Interactive Activities"),
            ],
          ),
          button(
            type: ButtonType.button,
            classes:
            'px-4 py-2 md:px-6 md:py-2.5 text-xs sm:text-sm md:text-base bg-indigo-600 text-white rounded-xl md:rounded-2xl font-bold shadow-md shadow-indigo-200 hover:bg-indigo-700 hover:-translate-y-0.5 transition-all duration-300 shrink-0 cursor-pointer',
            events: {'click': (e) => redirectTo('/?bookid=${component.bookId}')},
            [text('Back')],
          ),
        ],
      ),

      div(classes: 'flex flex-1 overflow-hidden relative min-h-0', [
        if (_sidebarOpen)
          div(
            classes: 'fixed inset-0 bg-slate-900/40 backdrop-blur-xs z-30 md:hidden',
            events: {'click': (e) => setState(() => _sidebarOpen = false)},
            [],
          ),

        aside(
          classes:
          'bg-white border-r border-slate-200 transition-all duration-300 ease-in-out overflow-y-auto shrink-0 flex flex-col ' +
              (_sidebarOpen
                  ? 'fixed md:static inset-y-0 left-0 w-[84%] max-w-[320px] md:max-w-none md:w-[350px] p-4 md:p-5 z-40 shadow-2xl md:shadow-none'
                  : 'w-0 hidden md:hidden'),
          [
            div(classes: 'flex md:hidden items-center justify-between pb-3 mb-3 border-b border-slate-100', [
              span(classes: 'text-xs font-black uppercase tracking-widest text-indigo-600', [
                text('Chapters & Activities'),
              ]),
              button(
                type: ButtonType.button,
                classes: 'w-8 h-8 flex items-center justify-center rounded-xl bg-slate-100 text-slate-600 font-bold',
                events: {'click': (e) => setState(() => _sidebarOpen = false)},
                [text('✕')],
              ),
            ]),

            for (int cIndex = 0; cIndex < chapters.length; cIndex++)
              div(classes: 'mb-3 md:mb-4', [
                button(
                  type: ButtonType.button,
                  classes:
                  'w-full text-left px-4 py-3 md:px-5 md:py-4 rounded-xl md:rounded-2xl font-black text-sm md:text-[15px] transition-all duration-300 cursor-pointer ${state.selectedChapterIndex == cIndex ? "bg-gradient-to-r from-indigo-600 to-indigo-500 text-white shadow-md shadow-indigo-200" : "bg-slate-50 text-slate-600 hover:bg-slate-100"}',
                  events: {
                    'click': (e) {
                      context.read(activitiesProvider.notifier).selectChapter(cIndex);
                    },
                  },
                  [text(chapters[cIndex]['chapterName'] ?? '')],
                ),
                if (state.selectedChapterIndex == cIndex)
                  div(classes: 'mt-2 md:mt-3 pl-2 flex flex-col gap-1.5 md:gap-2 border-l-2 border-indigo-100 ml-3 md:ml-4', [
                    for (int aIndex = 0; aIndex < (chapters[cIndex]['activities'] as List? ?? []).length; aIndex++)
                      button(
                        type: ButtonType.button,
                        classes:
                        'w-full text-left px-3.5 py-2.5 md:px-4 md:py-3 rounded-xl text-xs md:text-sm font-bold transition-all duration-200 relative overflow-hidden cursor-pointer ${state.selectedChapterIndex == cIndex && state.selectedActivityIndex == aIndex ? "bg-indigo-50 text-indigo-700" : "bg-transparent text-slate-500 hover:bg-slate-50 hover:text-slate-700"}',
                        events: {
                          'click': (e) {
                            context.read(activitiesProvider.notifier).selectActivity(cIndex, aIndex);
                            if (kIsWeb && html.window.innerWidth != null && (html.window.innerWidth as num) <= 768) {
                              setState(() => _sidebarOpen = false);
                            }
                          },
                        },
                        [
                          if (state.selectedChapterIndex == cIndex && state.selectedActivityIndex == aIndex)
                            div(classes: 'absolute left-0 top-0 bottom-0 w-1 bg-indigo-500 rounded-r-md', []),
                          text(chapters[cIndex]['activities'][aIndex]['activity_name'] ?? ''),
                        ],
                      ),
                  ]),
              ]),
          ],
        ),

        main_(classes: 'flex-1 overflow-y-auto p-3 sm:p-4 md:p-10 relative scroll-smooth bg-slate-50/50', [
          div(classes: 'max-w-4xl mx-auto', [
            div(
              classes:
              'bg-white p-4 sm:p-5 md:p-10 rounded-2xl md:rounded-[2rem] shadow-[0_6px_24px_rgb(0,0,0,0.04)] border border-slate-100 mb-3.5 md:mb-8 transform transition-all',
              [
                div(classes: 'flex items-center justify-between gap-2 mb-1 md:mb-3', [
                  h2(classes: 'text-lg sm:text-xl md:text-3xl font-black text-slate-800 tracking-tight leading-snug', [
                    text(activityData?['PR_TITLE'] ?? currentActivity?['chapterName'] ?? ''),
                  ]),
                  if (totalCount > 0)
                    span(
                      classes:
                      'shrink-0 px-2.5 py-1 rounded-full bg-indigo-50 text-indigo-600 text-[11px] md:text-xs font-black uppercase tracking-wider',
                      [
                        text('$totalCount Qs'),
                      ],
                    ),
                ]),
                if ((activityData?['PR_HEADING'] ?? currentActivity?['activity_heading']) != null)
                  p(classes: 'text-slate-500 font-semibold text-xs sm:text-sm md:text-lg leading-relaxed', [
                    text(activityData?['PR_HEADING'] ?? currentActivity?['activity_heading'] ?? ''),
                  ]),
              ],
            ),

            // Word Bank for Fill in the Blanks
            if (_hasFIBQuestions && _wordBox.isNotEmpty)
              div(
                classes:
                'sticky top-0 z-20 md:static bg-indigo-50/95 backdrop-blur-md md:bg-indigo-50/70 p-3.5 sm:p-4 md:p-6 rounded-2xl md:rounded-[2rem] border-2 border-dashed border-indigo-200 mb-4 md:mb-8 max-h-36 md:max-h-none overflow-y-auto shadow-sm md:shadow-none',
                [
                  div(classes: 'flex flex-wrap gap-2 md:gap-3 items-center', [
                    span(
                      classes:
                      'w-full md:w-auto text-indigo-600 font-black text-[11px] md:text-sm uppercase tracking-widest md:mr-2 flex items-center gap-1.5',
                      [
                        span(classes: 'text-sm md:text-lg', [text('✋')]),
                        text('Tap or Drag Words:'),
                      ],
                    ),
                    for (int wIdx = 0; wIdx < _wordBox.length; wIdx++)
                      Builder(
                        builder: (context) {
                          final word = _wordBox[wIdx];
                          final isSelected = _selectedWord == word;
                          return button(
                            type: ButtonType.button,
                            attributes: {'draggable': (!_submitted).toString()},
                            classes:
                            'px-3.5 py-1.5 md:px-5 md:py-2.5 text-xs sm:text-sm md:text-base border-2 font-bold rounded-xl shadow-xs transition-all duration-200 cursor-pointer ${isSelected ? "bg-indigo-600 text-white border-indigo-600 ring-3 ring-indigo-200 scale-105" : "bg-white text-indigo-700 border-indigo-200 hover:border-indigo-400 hover:shadow-md md:hover:-translate-y-0.5"}',
                            events: {
                              'click': (e) {
                                if (_submitted) return;
                                setState(() => _selectedWord = isSelected ? null : word);
                              },
                              'dragstart': (e) {
                                if (_submitted) return;
                                dynamic ev = e;
                                ev.dataTransfer.setData('text/plain', word);
                                ev.dataTransfer.effectAllowed = 'copy';
                                setState(() => _selectedWord = word);
                              },
                              'dragend': (e) => setState(() => _selectedWord = null),
                              'touchstart': (e) {
                                if (!_submitted) setState(() => _selectedWord = word);
                              },
                              'touchend': (e) {
                                _handleMobileWordDrop(e, word);
                              },
                            },
                            [text(word)],
                          );
                        },
                      ),
                  ]),
                ],
              ),

            // True / False Word Bank
            if (_hasTFQuestions)
              div(
                classes:
                'sticky top-0 z-20 md:static bg-indigo-50/95 backdrop-blur-md md:bg-indigo-50/70 p-3.5 sm:p-4 md:p-6 rounded-2xl md:rounded-[2rem] border-2 border-dashed border-indigo-200 mb-4 md:mb-8 flex flex-wrap gap-3 md:gap-4 items-center justify-center shadow-sm md:shadow-none',
                [
                  span(
                    classes: 'text-indigo-600 font-black text-xs md:text-sm uppercase tracking-widest flex items-center gap-1.5',
                    [
                      span(classes: 'text-base md:text-lg', [text('✋')]),
                      text('Tap or Drag True/False:'),
                    ],
                  ),
                  for (var word in ['T', 'F'])
                    Builder(
                      builder: (context) {
                        final isSelected = _selectedWord == word;
                        return button(
                          type: ButtonType.button,
                          attributes: {'draggable': (!_submitted).toString()},
                          classes:
                          'w-11 h-11 md:w-14 md:h-14 flex items-center justify-center border-2 text-lg md:text-2xl font-black rounded-xl md:rounded-2xl shadow-xs transition-all duration-200 cursor-pointer ${isSelected ? "bg-indigo-600 text-white border-indigo-600 ring-3 ring-indigo-200 scale-105" : "bg-white text-indigo-700 border-indigo-200 hover:border-indigo-400 hover:shadow-md md:hover:-translate-y-0.5"}',
                          events: {
                            'click': (e) {
                              if (_submitted) return;
                              setState(() => _selectedWord = isSelected ? null : word);
                            },
                            'dragstart': (e) {
                              if (_submitted) return;
                              dynamic ev = e;
                              ev.dataTransfer.setData('text/plain', word);
                              ev.dataTransfer.effectAllowed = 'copy';
                              setState(() => _selectedWord = word);
                            },
                            'dragend': (e) => setState(() => _selectedWord = null),
                            'touchstart': (e) {
                              if (!_submitted) setState(() => _selectedWord = word);
                            },
                            'touchend': (e) {
                              _handleMobileWordDrop(e, word);
                            },
                          },
                          [text(word)],
                        );
                      },
                    ),
                ],
              ),

            // Regular Questions (MCQ / TF / FIB)
            if (_regularQuestions.isNotEmpty)
              div(classes: 'flex flex-col gap-3.5 sm:gap-5 md:gap-8 mb-6 md:mb-8', [
                for (int i = 0; i < _regularQuestions.length; i++)
                  _buildQuestionCard(_regularQuestions[i], i, activityType),
              ]),

            // Match The Following Section
            if (_mtfQuestions.isNotEmpty)
              Builder(
                builder: (context) {
                  final hasAttemptedMTF = _mtfMatches.isNotEmpty;

                  return div(
                    classes:
                    'bg-white p-3.5 sm:p-5 md:p-10 rounded-2xl md:rounded-[2.5rem] shadow-[0_8px_30px_rgb(0,0,0,0.04)] border border-slate-100 mb-6 md:mb-8 relative',
                    [
                      if (!_submitted)
                        p(
                          classes:
                          'text-center text-[11px] sm:text-xs md:text-sm font-bold text-indigo-500 mb-4 md:mb-6 bg-indigo-50/70 py-2 px-3 rounded-xl',
                          [
                            text(
                              'Tap an item in Column A or Column B, then tap its match on the other side (or drag & drop from either side). Tap any matched item to clear.',
                            ),
                          ],
                        ),

                      if (_submitted && hasAttemptedMTF)
                        div(
                          classes:
                          'flex flex-wrap items-center justify-center gap-3 md:gap-6 text-[11px] md:text-xs font-bold mb-4 md:mb-6 bg-slate-50 py-2 px-3 rounded-xl border border-slate-100',
                          [
                            span(classes: 'flex items-center gap-1.5 text-green-700', [
                              span(classes: 'w-2.5 h-2.5 rounded-full bg-green-500 inline-block', []),
                              text('Correct'),
                            ]),
                            span(classes: 'flex items-center gap-1.5 text-red-700', [
                              span(classes: 'w-2.5 h-2.5 rounded-full bg-red-500 inline-block', []),
                              text('Your Wrong Match'),
                            ]),
                            span(classes: 'flex items-center gap-1.5 text-yellow-700', [
                              span(classes: 'w-2.5 h-2.5 rounded-full bg-yellow-400 inline-block', []),
                              text('Not Selected'),
                            ]),
                          ],
                        ),

                      div(id: 'mtf-match-area-ref', classes: 'relative w-full', [
                        // Native Jaspr SVG Connection Lines
                        if (_mtfLinePositions.isNotEmpty)
                          svg(
                            attributes: {
                              'width': '100%',
                              'height': '100%',
                              'style':
                              'position: absolute; top: 0; left: 0; width: 100%; height: 100%; pointer-events: none; z-index: 5; overflow: visible;',
                            },
                            [
                              for (final linePos in _mtfLinePositions)
                                Builder(
                                  builder: (context) {
                                    final status = linePos['status'] as String;
                                    final isWrong = status == 'wrong';
                                    final isPending = status == 'pending';
                                    final strokeColor = isPending
                                        ? '#6366f1'
                                        : (isWrong ? '#ef4444' : '#10b981');

                                    return line(
                                      attributes: {
                                        'x1': '${linePos['x1']}',
                                        'y1': '${linePos['y1']}',
                                        'x2': '${linePos['x2']}',
                                        'y2': '${linePos['y2']}',
                                        'stroke': strokeColor,
                                        'stroke-width': isWrong && _showAnswers ? '2.5' : '3',
                                        'stroke-linecap': 'round',
                                        if (isWrong && _showAnswers) 'stroke-opacity': '0.7',
                                        if (isPending || (isWrong && _showAnswers))
                                          'stroke-dasharray': '6,5',
                                      },
                                      [],
                                    );
                                  },
                                ),
                            ],
                          ),

                        div(classes: 'flex flex-row justify-between gap-6 sm:gap-12 md:gap-28 relative z-10', [
                          // Column A
                          div(classes: 'flex-1 flex flex-col gap-3 md:gap-5 min-w-0', [
                            h3(
                              classes:
                              'text-xs sm:text-sm md:text-base font-black text-center text-slate-400 uppercase tracking-widest mb-1',
                              [text('Column A')],
                            ),
                            for (int i = 0; i < _mtfQuestions.length; i++)
                              Builder(
                                builder: (context) {
                                  final matchedOptIdx = _mtfMatches[i];
                                  final matched = matchedOptIdx != null;
                                  final correct = _submitted && matched && _checkMTF(i);
                                  final wrong = _submitted && matched && !correct;
                                  final missed = _submitted && !matched && hasAttemptedMTF;
                                  final correctOptIdx = _mtfCorrectMatches[i];
                                  final isImg = _mtfQuestions[i]['questionType'] == 'img';
                                  final qVal = _mtfQuestions[i]['question'] ?? '';

                                  String borderClass = 'border-slate-200';
                                  String bgClass = 'bg-white';
                                  String textClass = 'text-slate-700';

                                  if (wrong) {
                                    borderClass = 'border-red-400 border-solid';
                                    bgClass = 'bg-red-50';
                                    textClass = 'text-red-700';
                                  } else if (correct || (_showAnswers && !hasAttemptedMTF)) {
                                    borderClass = 'border-green-400 border-solid';
                                    bgClass = 'bg-green-50';
                                    textClass = 'text-green-800';
                                  } else if (missed) {
                                    borderClass = 'border-yellow-400 border-solid';
                                    bgClass = 'bg-yellow-50';
                                    textClass = 'text-yellow-900';
                                  } else if (_activeMTFQuestion == i) {
                                    borderClass = 'border-indigo-600 ring-3 md:ring-4 ring-indigo-100';
                                    bgClass = 'bg-indigo-50';
                                    textClass = 'text-indigo-800';
                                  } else if (matched) {
                                    borderClass = 'border-indigo-400 border-solid';
                                    bgClass = 'bg-indigo-50/40';
                                    textClass = 'text-indigo-900';
                                  } else if (_activeMTFOption != null) {
                                    borderClass = 'border-indigo-300 border-dashed';
                                    bgClass = 'bg-indigo-50/20';
                                  }

                                  return button(
                                    id: 'mtf-q-$i',
                                    type: ButtonType.button,
                                    attributes: {'draggable': (!_submitted).toString()},
                                    classes:
                                    'w-full p-3 sm:p-4 md:p-5 rounded-xl md:rounded-2xl border-2 shadow-xs font-bold text-xs sm:text-sm md:text-base transition-all duration-200 cursor-pointer text-left break-words flex items-center justify-between gap-2 $borderClass $bgClass $textClass ${_draggedMTFQuestion == i ? "opacity-50 scale-95" : "hover:border-indigo-400 hover:shadow-md"}',
                                    events: {
                                      'click': (e) {
                                        if (_submitted) return;
                                        if (_activeMTFOption != null) {
                                          _assignMTFMatch(i, _activeMTFOption!);
                                        } else if (matched) {
                                          setState(() {
                                            _mtfMatches.remove(i);
                                            _activeMTFQuestion = null;
                                          });
                                          _updateMTFLines();
                                        } else {
                                          setState(() {
                                            _activeMTFQuestion = (_activeMTFQuestion == i) ? null : i;
                                            _activeMTFOption = null;
                                          });
                                        }
                                      },
                                      'dragstart': (e) {
                                        if (_submitted) return;
                                        dynamic ev = e;
                                        ev.dataTransfer.setData('text/plain', 'q:$i');
                                        ev.dataTransfer.effectAllowed = 'move';
                                        setState(() {
                                          _draggedMTFQuestion = i;
                                          _draggedMTFOption = null;
                                        });
                                      },
                                      'dragend': (e) => setState(() => _draggedMTFQuestion = null),
                                      'dragover': (e) {
                                        if (_submitted) return;
                                        dynamic ev = e;
                                        ev.preventDefault();
                                        ev.dataTransfer.dropEffect = 'move';
                                      },
                                      'drop': (e) {
                                        if (_submitted) return;
                                        dynamic ev = e;
                                        ev.preventDefault();
                                        final val = ev.dataTransfer.getData('text/plain').toString();
                                        int? aIndex;
                                        if (val.startsWith('a:')) {
                                          aIndex = int.tryParse(val.substring(2));
                                        } else {
                                          aIndex = _draggedMTFOption;
                                        }
                                        if (aIndex != null) {
                                          _assignMTFMatch(i, aIndex);
                                        }
                                      },
                                      'touchstart': (e) {
                                        if (!_submitted) {
                                          setState(() {
                                            _draggedMTFQuestion = i;
                                            _draggedMTFOption = null;
                                          });
                                        }
                                      },
                                      'touchend': (e) => _handleMobileMTFDropFromA(e, i),
                                    },
                                    [
                                      div(classes: 'flex items-center gap-2 min-w-0 flex-1', [
                                        span(
                                          classes:
                                          'w-6 h-6 rounded-lg bg-slate-100 text-slate-600 text-xs font-black flex items-center justify-center shrink-0',
                                          [text('${i + 1}')],
                                        ),
                                        if (isImg && qVal.isNotEmpty)
                                          img(
                                            src: qVal,
                                            alt: 'Match item ${i + 1}',
                                            classes: 'max-h-36 md:max-h-48 w-auto object-contain mx-auto rounded-lg',
                                          )
                                        else
                                          span(classes: 'break-words', [text(qVal)]),
                                      ]),
                                      div(classes: 'flex items-center gap-1.5 shrink-0', [
                                        if (matchedOptIdx != null)
                                          span(
                                            classes:
                                            'px-2 py-0.5 rounded-md text-[11px] font-black uppercase ${wrong ? "bg-red-200 text-red-800 line-through" : (correct ? "bg-green-200 text-green-800" : "bg-indigo-600 text-white")}',
                                            [
                                              text(
                                                '${wrong ? "✗ " : (correct ? "✓ " : "")}${String.fromCharCode(65 + matchedOptIdx)}',
                                              ),
                                            ],
                                          ),
                                        if (missed && !_showAnswers)
                                          span(
                                            classes:
                                            'px-2 py-0.5 rounded-md text-[11px] font-black bg-yellow-200 text-yellow-900',
                                            [text('Skipped')],
                                          ),
                                        if (_showAnswers && !correct && correctOptIdx != null)
                                          span(
                                            classes:
                                            'px-2 py-0.5 rounded-md text-[11px] font-black uppercase bg-green-600 text-white',
                                            [text('✓ ${String.fromCharCode(65 + correctOptIdx)}')],
                                          ),
                                      ]),
                                    ],
                                  );
                                },
                              ),
                          ]),

                          // Column B
                          div(classes: 'flex-1 flex flex-col gap-3 md:gap-5 min-w-0', [
                            h3(
                              classes:
                              'text-xs sm:text-sm md:text-base font-black text-center text-slate-400 uppercase tracking-widest mb-1',
                              [text('Column B')],
                            ),
                            for (int i = 0; i < _mtfOptions.length; i++)
                              Builder(
                                builder: (context) {
                                  final selectedBy = _mtfMatches.entries
                                      .where((e) => e.value == i)
                                      .map((e) => e.key)
                                      .firstOrNull;
                                  final correctQuestionIdx = _mtfCorrectMatches.entries
                                      .where((e) => e.value == i)
                                      .map((e) => e.key)
                                      .firstOrNull;

                                  final isSelected = selectedBy != null;
                                  final isCorrect = _submitted && selectedBy != null && _checkMTF(selectedBy);
                                  final isWrong = _submitted && isSelected && !isCorrect;
                                  final missed = _submitted && !isSelected && hasAttemptedMTF;
                                  final isOptImg = _mtfOptions[i]['type'] == 'img';
                                  final optVal = _mtfOptions[i]['value'] ?? '';

                                  String borderClass = 'border-slate-200';
                                  String bgClass = 'bg-white';
                                  String textClass = 'text-slate-700';

                                  if (isWrong) {
                                    borderClass = 'border-red-400 border-solid';
                                    bgClass = 'bg-red-50';
                                    textClass = 'text-red-700';
                                  } else if (isCorrect || (_showAnswers && !hasAttemptedMTF)) {
                                    borderClass = 'border-green-400 border-solid';
                                    bgClass = 'bg-green-50';
                                    textClass = 'text-green-800';
                                  } else if (missed) {
                                    borderClass = 'border-yellow-400 border-solid';
                                    bgClass = 'bg-yellow-50';
                                    textClass = 'text-yellow-900';
                                  } else if (_activeMTFOption == i) {
                                    borderClass = 'border-indigo-600 ring-3 md:ring-4 ring-indigo-100';
                                    bgClass = 'bg-indigo-50';
                                    textClass = 'text-indigo-800';
                                  } else if (isSelected) {
                                    borderClass = 'border-indigo-400 border-solid';
                                    bgClass = 'bg-indigo-50/40';
                                    textClass = 'text-indigo-900';
                                  } else if (_activeMTFQuestion != null) {
                                    borderClass = 'border-indigo-300 border-dashed';
                                    bgClass = 'bg-indigo-50/20';
                                  }

                                  return button(
                                    id: 'mtf-a-$i',
                                    type: ButtonType.button,
                                    attributes: {'draggable': (!_submitted).toString()},
                                    classes:
                                    'w-full p-3 sm:p-4 md:p-5 rounded-xl md:rounded-2xl border-2 shadow-xs font-bold text-xs sm:text-sm md:text-base transition-all duration-200 cursor-pointer text-left break-words flex items-center justify-between gap-2 $borderClass $bgClass $textClass ${_draggedMTFOption == i ? "opacity-50 scale-95" : "hover:border-indigo-400 hover:shadow-md"}',
                                    events: {
                                      'click': (e) {
                                        if (_submitted) return;
                                        if (_activeMTFQuestion != null) {
                                          _assignMTFMatch(_activeMTFQuestion!, i);
                                        } else if (isSelected) {
                                          setState(() {
                                            _mtfMatches.removeWhere((k, v) => v == i);
                                            _activeMTFOption = null;
                                          });
                                          _updateMTFLines();
                                        } else {
                                          setState(() {
                                            _activeMTFOption = (_activeMTFOption == i) ? null : i;
                                            _activeMTFQuestion = null;
                                          });
                                        }
                                      },
                                      'dragstart': (e) {
                                        if (_submitted) return;
                                        dynamic ev = e;
                                        ev.dataTransfer.setData('text/plain', 'a:$i');
                                        ev.dataTransfer.effectAllowed = 'move';
                                        setState(() {
                                          _draggedMTFOption = i;
                                          _draggedMTFQuestion = null;
                                        });
                                      },
                                      'dragend': (e) => setState(() => _draggedMTFOption = null),
                                      'dragover': (e) {
                                        if (_submitted) return;
                                        dynamic ev = e;
                                        ev.preventDefault();
                                        ev.dataTransfer.dropEffect = 'move';
                                      },
                                      'drop': (e) {
                                        if (_submitted) return;
                                        dynamic ev = e;
                                        ev.preventDefault();
                                        final val = ev.dataTransfer.getData('text/plain').toString();
                                        int? qIndex;
                                        if (val.startsWith('q:')) {
                                          qIndex = int.tryParse(val.substring(2));
                                        } else {
                                          qIndex = _draggedMTFQuestion;
                                        }
                                        if (qIndex != null) {
                                          _assignMTFMatch(qIndex, i);
                                        }
                                      },
                                      'touchstart': (e) {
                                        if (!_submitted) {
                                          setState(() {
                                            _draggedMTFOption = i;
                                            _draggedMTFQuestion = null;
                                          });
                                        }
                                      },
                                      'touchend': (e) => _handleMobileMTFDropFromB(e, i),
                                    },
                                    [
                                      div(classes: 'flex items-center gap-2 min-w-0 flex-1', [
                                        span(
                                          classes:
                                          'w-6 h-6 rounded-lg bg-indigo-50 text-indigo-600 text-xs font-black flex items-center justify-center shrink-0',
                                          [text(String.fromCharCode(65 + i))],
                                        ),
                                        if (isOptImg && optVal.isNotEmpty)
                                          img(
                                            src: optVal,
                                            alt: 'Option ${String.fromCharCode(65 + i)}',
                                            classes: 'max-h-36 md:max-h-48 w-auto object-contain mx-auto rounded-lg',
                                          )
                                        else
                                          span(classes: 'break-words', [text(optVal)]),
                                      ]),
                                      div(classes: 'flex items-center gap-1.5 shrink-0', [
                                        if (selectedBy != null)
                                          span(
                                            classes:
                                            'px-2 py-0.5 rounded-md text-[11px] font-black ${isWrong ? "bg-red-200 text-red-800 line-through" : (isCorrect ? "bg-green-200 text-green-800" : "bg-indigo-100 text-indigo-700")}',
                                            [
                                              text('${isWrong ? "✗ " : (isCorrect ? "✓ " : "")}#${selectedBy + 1}'),
                                            ],
                                          ),
                                        if (missed && !_showAnswers)
                                          span(
                                            classes:
                                            'px-2 py-0.5 rounded-md text-[11px] font-black bg-yellow-200 text-yellow-900',
                                            [text('Skipped')],
                                          ),
                                        if (_showAnswers && !isCorrect && correctQuestionIdx != null)
                                          span(
                                            classes:
                                            'px-2 py-0.5 rounded-md text-[11px] font-black bg-green-600 text-white',
                                            [text('✓ #${correctQuestionIdx + 1}')],
                                          ),
                                      ]),
                                    ],
                                  );
                                },
                              ),
                          ]),
                        ]),
                      ]),
                    ],
                  );
                },
              ),

            // Bottom Action Bar: Submit, Reset, Show Answer
            if (totalCount > 0)
              div(
                classes:
                'flex flex-wrap items-center justify-center md:justify-end gap-3 md:gap-4 mt-6 md:mt-10 mb-16 md:mb-24',
                [
                  button(
                    type: ButtonType.button,
                    disabled: _submitted,
                    classes:
                    'flex-1 sm:flex-none justify-center px-6 md:px-9 py-3.5 md:py-4 bg-indigo-600 text-white rounded-2xl font-black text-sm md:text-lg shadow-lg shadow-indigo-200 hover:bg-indigo-700 hover:-translate-y-0.5 transition-all duration-200 flex items-center gap-2 cursor-pointer disabled:opacity-50 disabled:cursor-not-allowed disabled:hover:translate-y-0',
                    events: {'click': (e) => _handleSubmit(activityType)},
                    [
                      span([text('✨')]),
                      text('Submit'),
                    ],
                  ),
                  button(
                    type: ButtonType.button,
                    classes:
                    'flex-1 sm:flex-none justify-center px-6 md:px-9 py-3.5 md:py-4 bg-slate-800 text-white rounded-2xl font-black text-sm md:text-lg shadow-lg shadow-slate-200 hover:bg-slate-900 hover:-translate-y-0.5 transition-all duration-200 flex items-center gap-2 cursor-pointer',
                    events: {'click': (e) => _resetAnswers()},
                    [
                      span([text('🔄')]),
                      text('Reset'),
                    ],
                  ),
                  button(
                    type: ButtonType.button,
                    classes:
                    'flex-1 sm:flex-none justify-center px-6 md:px-9 py-3.5 md:py-4 bg-emerald-600 text-white rounded-2xl font-black text-sm md:text-lg shadow-lg shadow-emerald-200 hover:bg-emerald-700 hover:-translate-y-0.5 transition-all duration-200 flex items-center gap-2 cursor-pointer',
                    events: {'click': (e) => _handleShowAnswers()},
                    [
                      span([text('💡')]),
                      text('Show Answer'),
                    ],
                  ),
                ],
              ),
          ]),
        ]),
      ]),

      if (_toastMessage != null)
        div(
          classes:
          'fixed top-4 right-4 left-4 md:left-auto md:top-6 md:right-6 bg-slate-800 text-white px-4 py-3 md:px-6 md:py-4 rounded-2xl font-bold text-sm md:text-base shadow-2xl z-[9999] animate-bounce flex items-center justify-center md:justify-start gap-3 border border-slate-700',
          [
            span(classes: 'text-xl md:text-2xl', [text('👀')]),
            text(_toastMessage!),
          ],
        ),

      if (_showResultModal)
        div(classes: 'fixed inset-0 bg-slate-900/40 backdrop-blur-sm z-[9999] flex items-center justify-center p-4', [
          div(
            classes:
            'bg-white rounded-3xl md:rounded-[2.5rem] p-7 md:p-12 w-full max-w-sm flex flex-col items-center shadow-2xl animate-fade-in-up border border-slate-100',
            [
              div(
                classes:
                'w-20 h-20 md:w-28 md:h-28 rounded-full bg-green-50 flex items-center justify-center mb-5 md:mb-8 shadow-inner border-6 md:border-8 border-green-100',
                [
                  span(classes: 'text-green-500 text-4xl md:text-6xl font-black', [text('✓')]),
                ],
              ),
              h2(classes: 'text-2xl md:text-3xl font-black text-slate-800 mb-2 md:mb-3 tracking-tight', [
                text('Great Job!'),
              ]),
              p(classes: 'text-base md:text-lg font-bold text-slate-500 mb-7 md:mb-10 text-center', [
                text(_resultMessage),
              ]),
              div(classes: 'flex gap-3 w-full', [
                button(
                  type: ButtonType.button,
                  classes:
                  'flex-1 py-3.5 bg-slate-100 text-slate-700 rounded-2xl font-black text-sm md:text-base hover:bg-slate-200 transition-all cursor-pointer',
                  events: {
                    'click': (e) => setState(() => _showResultModal = false),
                  },
                  [text('Close')],
                ),
                button(
                  type: ButtonType.button,
                  classes:
                  'flex-1 py-3.5 bg-emerald-600 text-white rounded-2xl font-black text-sm md:text-base shadow-lg shadow-emerald-200 hover:bg-emerald-700 transition-all cursor-pointer',
                  events: {
                    'click': (e) {
                      setState(() => _showResultModal = false);
                      _handleShowAnswers();
                    },
                  },
                  [text('Show Answer')],
                ),
              ]),
            ],
          ),
        ]),
    ]);
  }

  Component _buildQuestionCard(dynamic question, int index, String activityType) {
    final kind = _detectQuestionKind(question, activityType);
    final qText = _cleanQuestionText(question['PR_QUESTION']);
    final imgUrl = question['PR_QUESTION_IMG']?.toString().trim() ?? '';
    final hasImg = imgUrl.isNotEmpty && imgUrl != 'null';
    final hasAttemptedRegular = _answers.values.any((e) => e.trim().isNotEmpty);

    if (kind == _QuestionKind.mcq) {
      final userAnswer = _answers['${index}_0'] ?? "";
      final isCorrect = _checkMCQ(question, index);
      final options = question['PR_OPTIONS'] as List? ?? [];

      return div(
        classes:
        'bg-white p-4 sm:p-6 md:p-10 rounded-2xl md:rounded-[2.5rem] shadow-[0_6px_24px_rgb(0,0,0,0.04)] border border-slate-100 question-card transition-all duration-300 hover:shadow-[0_8px_30px_rgb(0,0,0,0.08)]',
        [
          div(classes: 'flex flex-col', [
            div(classes: 'flex gap-2.5 md:gap-4 mb-4 md:mb-8', [
              span(classes: 'text-base sm:text-lg md:text-2xl font-black text-indigo-400 shrink-0 mt-0.5', [
                text('${index + 1}.'),
              ]),
              span(
                classes:
                'text-[15px] sm:text-base md:text-xl font-bold text-slate-800 leading-snug md:leading-relaxed tracking-wide',
                [
                  text(qText),
                ],
              ),
            ]),

            if (hasImg)
              img(
                src: imgUrl,
                classes:
                'max-h-44 md:max-h-64 rounded-2xl md:rounded-3xl mb-4 md:mb-8 object-contain w-full md:w-auto md:max-w-md self-start border border-slate-100 shadow-xs',
              ),

            div(classes: 'flex flex-col gap-2.5 md:gap-4', [
              for (int optIdx = 0; optIdx < options.length; optIdx++)
                Builder(
                  builder: (context) {
                    final textVal = options[optIdx]['PR_TEXT'] ??
                        options[optIdx]['PR_VALUE'] ??
                        options[optIdx]['PR_OPTION'] ??
                        '';
                    final isSelected = _normalizeAnswer(userAnswer) == _normalizeAnswer(textVal);
                    final isCorrectOption = _normalizeAnswer(textVal) == _normalizeAnswer(question['PR_ANSWER']);

                    final showCorrect = _showAnswers && isCorrectOption;
                    final showWrongSelected = _showAnswers && isSelected && !isCorrectOption;
                    final submittedCorrect = _submitted && !_showAnswers && isSelected && isCorrect;
                    final submittedWrong = _submitted && !_showAnswers && isSelected && !isCorrect;

                    String borderClass = 'border-slate-200 hover:border-indigo-300';
                    String bgClass = 'bg-white';
                    String textClass = 'text-slate-700';
                    String dotClass = 'border-slate-300 bg-white';

                    if (showWrongSelected || submittedWrong) {
                      borderClass = 'border-red-400';
                      bgClass = 'bg-red-50';
                      textClass = 'text-red-700 font-bold';
                      dotClass = 'border-red-500 bg-red-500';
                    } else if (showCorrect || submittedCorrect) {
                      borderClass = 'border-green-400';
                      bgClass = 'bg-green-50';
                      textClass = 'text-green-800 font-bold';
                      dotClass = 'border-green-500 bg-green-500';
                    } else if (isSelected && !_submitted) {
                      borderClass = 'border-indigo-500 ring-2 md:ring-4 ring-indigo-50';
                      bgClass = 'bg-indigo-50/50';
                      textClass = 'text-indigo-900 font-bold';
                      dotClass = 'border-indigo-500 bg-indigo-500 ring-2 md:ring-4 ring-indigo-200';
                    }

                    return label(
                      classes:
                      'group flex items-center gap-3 md:gap-5 p-3.5 sm:p-4 md:p-6 rounded-xl md:rounded-2xl border-2 cursor-pointer transition-all duration-200 $borderClass $bgClass',
                      [
                        div(classes: 'relative flex items-center justify-center shrink-0', [
                          input(
                            type: InputType.radio,
                            name: 'question-$index',
                            classes: 'peer absolute opacity-0 w-full h-full cursor-pointer',
                            attributes: (_showAnswers ? isCorrectOption : isSelected) ? {'checked': 'true'} : {},
                            events: {
                              'change': (e) {
                                if (!_submitted) _setBlankAnswer(index, 0, textVal);
                              },
                            },
                          ),
                          div(
                            classes:
                            'w-5 h-5 md:w-6 md:h-6 rounded-full border-2 transition-all duration-300 group-hover:border-indigo-400 $dotClass flex items-center justify-center',
                            [
                              if (isSelected || showCorrect || showWrongSelected)
                                div(classes: 'w-2 h-2 md:w-2.5 md:h-2.5 rounded-full bg-white', []),
                            ],
                          ),
                        ]),
                        span(classes: 'text-sm sm:text-base md:text-lg tracking-wide leading-snug $textClass', [
                          text(textVal),
                        ]),
                      ],
                    );
                  },
                ),
            ]),
          ]),
        ],
      );
    }

    if (kind == _QuestionKind.tf) {
      final userAnswer = _answers['${index}_0'] ?? "";
      final isCorrect = _checkTF(question, index);
      final normalizedCorrect = _normalizeAnswer(question['PR_ANSWER']) == 't' ? 'T' : 'F';
      final isUserWrong = _submitted && userAnswer.isNotEmpty && !isCorrect;
      final isSkipped = _submitted && userAnswer.isEmpty && hasAttemptedRegular;

      String blankBorder = 'border-slate-300 border-dashed';
      String blankBg = 'bg-slate-50';
      String blankText = 'text-slate-400';

      if ((_submitted && isCorrect) || (_showAnswers && !hasAttemptedRegular)) {
        blankBorder = 'border-green-400 border-solid';
        blankBg = 'bg-green-50';
        blankText = 'text-green-700';
      } else if (isUserWrong) {
        blankBorder = 'border-red-400 border-solid';
        blankBg = 'bg-red-50';
        blankText = 'text-red-700 line-through';
      } else if (isSkipped) {
        blankBorder = 'border-yellow-400 border-solid';
        blankBg = 'bg-yellow-50';
        blankText = 'text-yellow-900';
      } else if (userAnswer.isNotEmpty) {
        blankBorder = 'border-indigo-400 border-solid';
        blankBg = 'bg-indigo-50';
        blankText = 'text-indigo-800';
      }

      return div(
        classes:
        'bg-white p-4 sm:p-6 md:p-10 rounded-2xl md:rounded-[2.5rem] shadow-[0_6px_24px_rgb(0,0,0,0.04)] border border-slate-100 question-card tf-question-card transition-all duration-300 hover:shadow-[0_8px_30px_rgb(0,0,0,0.08)]',
        [
          div(classes: 'flex flex-row items-center justify-between gap-3 md:gap-6', [
            div(classes: 'flex flex-1 gap-2.5 md:gap-4 min-w-0', [
              span(classes: 'text-base sm:text-lg md:text-2xl font-black text-indigo-400 shrink-0 mt-0.5', [
                text('${index + 1}.'),
              ]),
              span(
                classes:
                'text-[15px] sm:text-base md:text-xl font-bold text-slate-800 leading-snug md:leading-relaxed tracking-wide',
                [
                  text(qText),
                ],
              ),
            ]),
            div(classes: 'flex items-center gap-2 shrink-0', [
              span(
                attributes: {
                  'data-q-index': '$index',
                  'data-blank-index': '0',
                },
                classes:
                'inline-flex items-center justify-center min-w-[72px] md:min-w-[90px] h-[44px] md:h-[54px] px-3 md:px-4 border-2 rounded-xl md:rounded-2xl font-black text-base md:text-2xl transition-all shadow-xs tf-answer cursor-pointer $blankBorder $blankBg $blankText',
                events: {
                  'click': (e) {
                    if (_submitted) return;
                    if (_selectedWord != null && (_selectedWord == 'T' || _selectedWord == 'F')) {
                      _setBlankAnswer(index, 0, _selectedWord!);
                      setState(() => _selectedWord = null);
                    } else if (userAnswer.isNotEmpty) {
                      _setBlankAnswer(index, 0, '');
                    }
                  },
                  'dragover': (e) {
                    if (_submitted) return;
                    dynamic ev = e;
                    ev.preventDefault();
                    ev.dataTransfer.dropEffect = 'copy';
                  },
                  'drop': (e) {
                    if (_submitted) return;
                    dynamic ev = e;
                    ev.preventDefault();
                    final val = ev.dataTransfer.getData('text/plain').toString();
                    final wordToSet = val.isNotEmpty ? val : _selectedWord;
                    if (wordToSet != null && wordToSet.isNotEmpty) {
                      _setBlankAnswer(index, 0, wordToSet);
                    }
                    setState(() => _selectedWord = null);
                  },
                },
                [
                  text(
                    (_showAnswers && !hasAttemptedRegular)
                        ? normalizedCorrect
                        : (userAnswer.isNotEmpty ? userAnswer : (isSkipped ? '—' : 'Drop')),
                  ),
                ],
              ),
              if (_showAnswers && hasAttemptedRegular && !isCorrect)
                span(
                  classes:
                  'inline-flex items-center justify-center h-[44px] md:h-[54px] px-3 md:px-4 rounded-xl md:rounded-2xl font-black text-base md:text-2xl bg-green-600 text-white shadow-xs',
                  [text('✓ $normalizedCorrect')],
                ),
            ]),
          ]),
        ],
      );
    }

    // Fill in the Blanks (Supports single & multiple independent blanks)
    final hasExplicitBlanks = RegExp(r'_{2,}').hasMatch(qText);
    final parts = hasExplicitBlanks ? qText.split(RegExp(r'_{2,}')) : [qText, ''];
    final expectedBlanks = _getExpectedBlanks(question);

    return div(
      classes:
      'bg-white p-4 sm:p-6 md:p-10 rounded-2xl md:rounded-[2.5rem] shadow-[0_6px_24px_rgb(0,0,0,0.04)] border border-slate-100 question-card transition-all duration-300 hover:shadow-[0_8px_30px_rgb(0,0,0,0.08)]',
      [
        div(classes: 'flex flex-col', [
          if (hasImg)
            img(
              src: imgUrl,
              classes:
              'max-h-44 md:max-h-64 rounded-2xl md:rounded-3xl mb-4 md:mb-8 object-contain w-full md:w-auto md:max-w-md self-start border border-slate-100 shadow-xs',
            ),

          p(
            classes:
            'text-[15px] sm:text-base md:text-xl font-bold text-slate-800 leading-[2.2] md:leading-[2.5] flex flex-wrap items-center tracking-wide',
            [
              span(classes: 'text-indigo-400 font-black mr-2.5 md:mr-4 text-base sm:text-lg md:text-2xl', [
                text('${index + 1}.'),
              ]),
              for (int pIndex = 0; pIndex < parts.length; pIndex++)
                Builder(
                  builder: (context) {
                    final int blankIndex = pIndex;
                    final String userAnswer = _answers['${index}_$blankIndex'] ?? "";
                    final String expectedAnswer =
                    blankIndex < expectedBlanks.length ? expectedBlanks[blankIndex] : "";
                    final bool isBlankCorrect = _checkSingleBlank(question, index, blankIndex);
                    final bool isUserWrong = _submitted && userAnswer.isNotEmpty && !isBlankCorrect;
                    final bool isSkipped = _submitted && userAnswer.isEmpty && hasAttemptedRegular;

                    String blankBorder = 'border-slate-300 border-dashed';
                    String blankBg = 'bg-slate-50';
                    String blankText = 'text-slate-400';

                    if ((_submitted && isBlankCorrect) || (_showAnswers && !hasAttemptedRegular)) {
                      blankBorder = 'border-green-400 border-solid';
                      blankBg = 'bg-green-50';
                      blankText = 'text-green-700';
                    } else if (isUserWrong) {
                      blankBorder = 'border-red-400 border-solid';
                      blankBg = 'bg-red-50';
                      blankText = 'text-red-700 line-through';
                    } else if (isSkipped) {
                      blankBorder = 'border-yellow-400 border-solid';
                      blankBg = 'bg-yellow-50';
                      blankText = 'text-yellow-900';
                    } else if (userAnswer.isNotEmpty) {
                      blankBorder = 'border-indigo-400 border-solid';
                      blankBg = 'bg-indigo-50';
                      blankText = 'text-indigo-800';
                    }

                    return span(classes: 'inline', [
                      if (parts[pIndex].isNotEmpty) text(parts[pIndex]),
                      if (pIndex < parts.length - 1)
                        span(
                          attributes: {
                            'data-q-index': '$index',
                            'data-blank-index': '$blankIndex',
                          },
                          classes:
                          'inline-flex items-center justify-center min-w-[105px] md:min-w-[140px] min-h-[38px] md:min-h-[48px] mx-1.5 md:mx-3 my-1 px-3 md:px-5 border-2 rounded-xl md:rounded-2xl text-xs sm:text-sm md:text-base font-bold transition-all shadow-xs fib-answer cursor-pointer align-middle $blankBorder $blankBg $blankText',
                          events: {
                            'click': (e) {
                              if (_submitted) return;
                              if (_selectedWord != null && _selectedWord!.isNotEmpty) {
                                _setBlankAnswer(index, blankIndex, _selectedWord!);
                                setState(() => _selectedWord = null);
                              } else if (userAnswer.isNotEmpty) {
                                _setBlankAnswer(index, blankIndex, '');
                              }
                            },
                            'dragover': (e) {
                              if (_submitted) return;
                              dynamic ev = e;
                              ev.preventDefault();
                              ev.dataTransfer.dropEffect = 'copy';
                            },
                            'drop': (e) {
                              if (_submitted) return;
                              dynamic ev = e;
                              ev.preventDefault();
                              final val = ev.dataTransfer.getData('text/plain').toString();
                              final wordToSet = val.isNotEmpty ? val : _selectedWord;
                              if (wordToSet != null && wordToSet.isNotEmpty) {
                                _setBlankAnswer(index, blankIndex, wordToSet);
                              }
                              setState(() => _selectedWord = null);
                            },
                          },
                          [
                            text(
                              (_showAnswers && !hasAttemptedRegular)
                                  ? expectedAnswer
                                  : (userAnswer.isNotEmpty ? userAnswer : (isSkipped ? 'Skipped' : 'Drop word')),
                            ),
                          ],
                        ),
                      if (pIndex < parts.length - 1 && _showAnswers && hasAttemptedRegular && !isBlankCorrect)
                        span(
                          classes:
                          'inline-flex items-center px-2.5 py-1 mr-2 my-1 rounded-xl text-xs sm:text-sm md:text-base font-black bg-green-600 text-white align-middle',
                          [text('✓ $expectedAnswer')],
                        ),
                    ]);
                  },
                ),
            ],
          ),
        ]),
      ],
    );
  }
}