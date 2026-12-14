import 'dart:math';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_riverpod/jaspr_riverpod.dart';

import '../utils/html_stub.dart' if (dart.library.html) '../utils/html_web.dart' as html;

import '../state/test_provider.dart';
import '../utils/server_navigation.dart' if (dart.library.html) '../utils/web_navigation.dart';

@client
class TestGeneratorPage extends StatefulComponent {
  final String? bookId;

  const TestGeneratorPage({super.key, this.bookId});

  @override
  State<TestGeneratorPage> createState() => _TestGeneratorPageState();
}

class _TestGeneratorPageState extends State<TestGeneratorPage> {
  String _appScreen = 'CHAPTER_SELECTION';
  String _appMode = 'manual';
  String _previewMode = 'student';
  bool _showModeConfirm = false;
  String? _pendingAppMode;
  List<String> _activeChapters = [];
  List<String> _activeFilters = [];
  List _selectedQuestions = [];
  bool _isChapterFilterOpen = false;
  bool _isTypeFilterOpen = true;
  Map<String, String> _testDetails = {
    'testName': '',
    'duration': '',
    'schoolName': '',
    'className': '',
    'subject': '',
    'fullMarks': '',
  };

  Map<String, String> _autoDetails = {
    'testName': '',
    'duration': '',
    'fullMarks': '',
    'schoolName': '',
    'className': '',
    'subject': '',
  };
  Map<String, double> _typeMarks = {};
  Map<String, Map<String, dynamic>> _autoConfig = {};

  bool _isScrolled = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (component.bookId != null) {
        context.read(testProvider.notifier).fetchTestData(component.bookId!);
      }
    });

    if (kIsWeb) {
      html.window.onScroll.listen((_) {
        if (html.window.scrollY > 40 && !_isScrolled) {
          setState(() => _isScrolled = true);
        } else if (html.window.scrollY <= 40 && _isScrolled) {
          setState(() => _isScrolled = false);
        }
      });
    }
  }

  Component _renderRichText(dynamic rawContent, {dynamic questionObj, bool isAnswer = false, bool forPrint = false}) {
    final str = (rawContent ?? '').toString().trim();
    final imgMatch = RegExp(r'''<img[^>]+src=["']([^"']+)["']''', caseSensitive: false).firstMatch(str);
    String? imgUrl = imgMatch?.group(1);
    if ((imgUrl == null || imgUrl.isEmpty) && questionObj is Map && !isAnswer) {
      for (final key in ['Image', 'image', 'Question_Image', 'question_image', 'PR_QUESTION_IMG', 'Img', 'img']) {
        final val = questionObj[key]?.toString().trim() ?? '';
        if (val.isNotEmpty && val != 'null' && val != 'Not Available') {
          imgUrl = val;
          break;
        }
      }
    }
    final cleanText = str
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .trim();

    return div(
      classes: forPrint ? '' : 'flex flex-col gap-2.5',
      attributes: forPrint ? {'style': 'margin-bottom: 4px;'} : {},
      [
        if (cleanText.isNotEmpty)
          span(
            classes: forPrint ? '' : 'whitespace-pre-wrap',
            attributes: forPrint ? {'style': 'white-space: pre-wrap;'} : {},
            [text(cleanText)],
          ),
        if (imgUrl != null && imgUrl.isNotEmpty)
          img(
            src: imgUrl,
            classes: forPrint
                ? ''
                : 'max-h-40 w-auto object-contain rounded-xl border border-slate-200 bg-white p-1.5 self-start mt-1',
            attributes: forPrint ? {'style': 'max-height: 120px; width: auto; margin-top: 6px; display: block;'} : {},
          ),
      ],
    );
  }

  Future<void> _handleDownloadWord() async {
    if (!kIsWeb || html.document == null) return;

    dynamic doc = html.document;
    dynamic originalElement = doc.getElementById('paper-content');
    if (originalElement == null) return;

    dynamic elementClone = originalElement.clone(true);
    List origImages = originalElement.querySelectorAll('img');
    List cloneImages = elementClone.querySelectorAll('img');

    for (int i = 0; i < cloneImages.length; i++) {
      try {
        dynamic origImg = i < origImages.length ? origImages[i] : cloneImages[i];
        dynamic cloneImg = cloneImages[i];
        String src = origImg.src ?? '';
        if (src.isEmpty || src.startsWith('data:')) continue;

        var width = origImg.naturalWidth ?? origImg.width;
        var height = origImg.naturalHeight ?? origImg.height;
        if (width == null || width == 0) continue;

        dynamic canvas = doc.createElement('canvas');
        canvas.width = width;
        canvas.height = height;

        dynamic ctx = canvas.getContext('2d');
        ctx.drawImage(origImg, 0, 0, width, height);
        cloneImg.src = canvas.toDataUrl('image/png');
      } catch (e) {
        print('Image conversion failed: $e');
      }
    }

    String content = elementClone.outerHtml ?? '';
    String rawName = _testDetails['testName']?.trim().isNotEmpty == true
        ? _testDetails['testName']!.trim()
        : 'Test_Paper';
    String safeName = rawName.replaceAll(RegExp(r'[^\w\s-]'), '').replaceAll(RegExp(r'\s+'), '_');
    if (safeName.isEmpty) safeName = 'Test_Paper';

    String sourceHTML =
        '''
      <html xmlns:o="urn:schemas-microsoft-com:office:office" xmlns:w="urn:schemas-microsoft-com:office:word" xmlns="http://www.w3.org/TR/REC-html40">
      <head><meta charset="utf-8"><title>$safeName</title>
      <style>body { font-family: Arial, sans-serif; color: black; background: white; } table { border-collapse: collapse; } img { max-width: 100%; height: auto; }</style>
      </head><body>$content</body></html>
    ''';

    String encodedData = Uri.encodeComponent('\uFEFF$sourceHTML');
    String dataUri = 'data:application/vnd.ms-word;charset=utf-8,$encodedData';

    dynamic link = doc.createElement('a');
    link.href = dataUri;
    link.download = '$safeName.doc';
    doc.body.append(link);
    link.click();
    link.remove();
  }

  void _handleModeSwitchRequest(String mode) {
    if (_appMode == mode) return;
    setState(() {
      _pendingAppMode = mode;
      _showModeConfirm = true;
    });
  }

  void _confirmModeSwitch() {
    if (_pendingAppMode == null) return;
    setState(() {
      _appMode = _pendingAppMode!;
      _selectedQuestions = [];
      _autoConfig = _autoConfig.map((key, value) => MapEntry(key, {...value, 'selected': false, 'count': 1}));
      _showModeConfirm = false;
      _pendingAppMode = null;
    });
  }

  void _toggleChapter(String chapter) {
    setState(() {
      if (_activeChapters.contains(chapter)) {
        _activeChapters.remove(chapter);
      } else {
        _activeChapters.add(chapter);
      }
    });
  }

  void _toggleFilter(String type) {
    setState(() {
      if (_activeFilters.contains(type)) {
        _activeFilters.remove(type);
      } else {
        _activeFilters.add(type);
      }
    });
  }

  void _toggleQuestionSelection(dynamic question, String chapterName, String questionType) {
    setState(() {
      final existingIndex = _selectedQuestions.indexWhere((q) => q['question'] == question);
      if (existingIndex >= 0) {
        _selectedQuestions.removeAt(existingIndex);
      } else {
        _selectedQuestions.add({'question': question, 'chapterName': chapterName, 'questionType': questionType});
      }
    });
  }

  void _executeAutoGenerate(Map<String, dynamic> availableQuestionsByType) {
    List newlySelected = [];
    Map<String, double> newTypeMarks = {};

    _autoConfig.forEach((type, config) {
      final typeData = availableQuestionsByType[type];
      if (typeData != null && config['selected'] == true && (config['count'] as num) > 0) {
        List<dynamic> pool = List.from(typeData['questions'] ?? []);
        pool.shuffle(Random());

        final int takeCount = min((config['count'] as num).toInt(), pool.length);
        newlySelected.addAll(pool.take(takeCount).cast());
        newTypeMarks[type] = (config['mark'] as num).toDouble();
      }
    });

    setState(() {
      _selectedQuestions = newlySelected;
      _typeMarks = newTypeMarks;
      _testDetails = {
        'testName': _autoDetails['testName'] ?? '',
        'duration': _autoDetails['duration'] ?? '',
        'schoolName': _autoDetails['schoolName'] ?? '',
        'className': _autoDetails['className'] ?? '',
        'subject': _autoDetails['subject'] ?? '',
        'fullMarks': _autoDetails['fullMarks'] ?? '',
      };
      _appScreen = 'PREVIEW';
    });
  }

  void _handlePrint() {
    if (kIsWeb) {
      html.document.body?.classes.add('print-mode-active');
      html.window.print();
      html.document.body?.classes.remove('print-mode-active');
    }
  }

  @override
  Component build(BuildContext context) {
    final state = context.watch(testProvider);

    if (state.isLoading) {
      return div(classes: 'flex h-screen items-center justify-center bg-slate-50', [
        div(classes: 'animate-spin rounded-full h-12 w-12 md:h-16 md:w-16 border-t-4 border-b-4 border-indigo-600', []),
      ]);
    }

    if (state.error.isNotEmpty) {
      return div(classes: 'flex flex-col h-screen items-center justify-center bg-slate-50 p-4 text-center', [
        h2(classes: 'text-xl md:text-2xl font-black text-red-500 mb-6', [text(state.error)]),
        button(
          type: ButtonType.button,
          classes:
              'px-8 py-3.5 bg-indigo-600 text-white rounded-2xl font-bold shadow-lg shadow-indigo-200 hover:bg-indigo-700 hover:-translate-y-1 transition-all',
          events: {'click': (e) => redirectTo('/?bookid=${component.bookId}')},
          [text('Go Back')],
        ),
      ]);
    }

    final tgData = state.tgData;
    final allChapters = tgData?['PR_TG_DATA']?[0]?['TG_QUESTIONS']?['Chapter_list'] as List ?? [];
    final chapterOptions = allChapters.map((ch) => ch['Chapter_name']?.toString() ?? '').toList();
    final bookName = tgData?['PR_NAME'] ?? "Test Generator";

    final Set<String> typesSet = {};
    for (var ch in allChapters) {
      final qTypes = ch['Questions_type'] as List? ?? [];
      for (var qt in qTypes) {
        if (qt['type'] != null) typesSet.add(qt['type']);
      }
    }
    final allQuestionTypes = typesSet.toList();

    final availableQuestionsByType = <String, dynamic>{};
    final pool = _activeChapters.isEmpty && _appScreen != 'MANUAL_QUESTIONS'
        ? allChapters
        : allChapters.where((ch) => _activeChapters.contains(ch['Chapter_name'])).toList();

    for (var ch in pool) {
      final qTypes = ch['Questions_type'] as List ?? [];
      for (var qt in qTypes) {
        final type = qt['type'];
        final questions = qt['Questions'] as List ?? [];
        if (!availableQuestionsByType.containsKey(type)) {
          availableQuestionsByType[type] = {'total': 0, 'questions': []};
        }
        availableQuestionsByType[type]['total'] += questions.length;
        for (var q in questions) {
          availableQuestionsByType[type]['questions'].add({
            'question': q,
            'chapterName': ch['Chapter_name'],
            'questionType': type,
          });
        }
      }
    }

    _autoConfig.removeWhere((key, _) => !availableQuestionsByType.containsKey(key));
    for (var entry in availableQuestionsByType.entries) {
      final type = entry.key;
      final maxCount = (entry.value['total'] as int?) ?? 1;
      if (!_autoConfig.containsKey(type)) {
        _autoConfig[type] = {'selected': false, 'count': 1, 'mark': 1.0};
      } else if ((_autoConfig[type]!['count'] as int) > maxCount && maxCount > 0) {
        _autoConfig[type]!['count'] = maxCount;
      }
    }

    double calculatedAutoTotal = 0;
    _autoConfig.forEach((key, val) {
      if (availableQuestionsByType.containsKey(key) && val['selected'] == true) {
        calculatedAutoTotal += (val['count'] as num) * (val['mark'] as num);
      }
    });

    bool isAutoValid =
        _autoDetails['testName']!.trim().isNotEmpty &&
        _autoDetails['duration']!.trim().isNotEmpty &&
        _autoDetails['schoolName']!.trim().isNotEmpty &&
        calculatedAutoTotal > 0;

    bool isManualValid =
        _testDetails['testName']!.trim().isNotEmpty &&
        _testDetails['duration']!.trim().isNotEmpty &&
        _testDetails['schoolName']!.trim().isNotEmpty;

    return div(
      classes:
          'h-screen max-h-screen overflow-hidden flex flex-col bg-slate-50 font-sans print:block print:h-auto print:max-h-none print:overflow-visible print:bg-white',
      [
        if (_showModeConfirm)
          div(classes: 'fixed inset-0 bg-slate-900/40 backdrop-blur-sm z-[100] flex items-center justify-center p-4', [
            div(
              classes:
                  'bg-white rounded-3xl md:rounded-[2.5rem] p-6 sm:p-8 md:p-10 w-full max-w-sm flex flex-col items-center shadow-2xl border border-slate-100',
              [
                div(
                  classes:
                      'w-16 h-16 md:w-24 md:h-24 rounded-full bg-amber-50 flex items-center justify-center mb-4 md:mb-6 border-6 md:border-8 border-amber-100',
                  [
                    span(classes: 'text-amber-500 text-3xl md:text-4xl', [text('⚠️')]),
                  ],
                ),
                h2(classes: 'text-xl md:text-2xl font-black text-slate-800 mb-2', [text('Switch Modes?')]),
                p(classes: 'text-sm md:text-base font-bold text-slate-500 mb-6 md:mb-8 text-center leading-relaxed', [
                  text('Switching to '),
                  span(
                    classes: 'text-indigo-600 font-black',
                    [text(_pendingAppMode == 'auto' ? 'Auto Magic' : 'Manual Paper')],
                  ),
                  text(' will clear your current selections.'),
                ]),
                div(classes: 'flex gap-3 md:gap-4 w-full', [
                  button(
                    type: ButtonType.button,
                    classes:
                        'flex-1 py-3 md:py-4 text-sm md:text-base bg-slate-100 text-slate-600 rounded-xl md:rounded-2xl font-black hover:bg-slate-200 transition-colors cursor-pointer',
                    events: {'click': (e) => setState(() => _showModeConfirm = false)},
                    [text('Cancel')],
                  ),
                  button(
                    type: ButtonType.button,
                    classes:
                        'flex-1 py-3 md:py-4 text-sm md:text-base bg-amber-500 text-white rounded-xl md:rounded-2xl font-black shadow-lg shadow-amber-200 hover:bg-amber-600 hover:-translate-y-1 transition-all cursor-pointer',
                    events: {'click': (e) => _confirmModeSwitch()},
                    [text('Switch Mode')],
                  ),
                ]),
              ],
            ),
          ]),

        div(
          classes:
              'print:hidden shrink-0 z-50 shadow-[0_10px_25px_rgba(99,102,241,0.15)] rounded-b-3xl md:rounded-b-[2.5rem] border-b-4 md:border-b-8 border-white bg-gradient-to-b from-indigo-600 to-indigo-800 transition-all duration-300',
          [
            div(
              classes:
                  'max-w-7xl mx-auto px-3.5 sm:px-6 md:px-10 flex flex-col md:flex-row items-center justify-between gap-3 md:gap-6 relative z-20 transition-all duration-300 py-3.5 md:pt-7 md:pb-8',
              [
                div(
                  classes:
                      'flex items-center justify-center md:justify-start gap-3 md:gap-4 cursor-pointer active:scale-95 transition-transform w-full md:w-auto min-w-0',
                  events: {'click': (e) => setState(() => _appScreen = 'CHAPTER_SELECTION')},
                  [
                    img(
                      src: '/images/DigiGyan.png',
                      alt: 'Logo',
                      classes:
                          'w-10 h-10 sm:w-12 sm:h-12 md:w-16 md:h-16 object-contain bg-white rounded-xl md:rounded-2xl p-1.5 shadow-md shrink-0',
                    ),
                    h1(
                      classes:
                          'text-lg sm:text-xl md:text-3xl font-black tracking-tight text-white leading-tight drop-shadow-md truncate',
                      [text(bookName)],
                    ),
                  ],
                ),

                div(
                  classes:
                      'flex flex-wrap justify-center md:justify-end items-center gap-2 sm:gap-3 md:gap-4 w-full md:w-auto',
                  [
                    if (_appScreen == 'CHAPTER_SELECTION') ...[
                      div(
                        classes:
                            'flex flex-1 sm:flex-none justify-center p-1 md:p-1.5 rounded-full bg-white/10 backdrop-blur-md border border-white/20',
                        [
                          button(
                            type: ButtonType.button,
                            classes:
                                'flex-1 sm:flex-none justify-center px-3 sm:px-4 md:px-5 py-1.5 md:py-2.5 rounded-full font-black text-xs md:text-sm transition-all flex items-center gap-1.5 md:gap-2 cursor-pointer ${_appMode == 'auto' ? 'bg-amber-400 text-indigo-900 shadow-md md:scale-105' : 'text-white hover:bg-white/10'}',
                            events: {'click': (e) => _handleModeSwitchRequest('auto')},
                            [text('✨ Auto Magic')],
                          ),
                          button(
                            type: ButtonType.button,
                            classes:
                                'flex-1 sm:flex-none justify-center px-3 sm:px-4 md:px-5 py-1.5 md:py-2.5 rounded-full font-black text-xs md:text-sm transition-all flex items-center gap-1.5 md:gap-2 cursor-pointer ${_appMode == 'manual' ? 'bg-white text-indigo-600 shadow-md md:scale-105' : 'text-white hover:bg-white/10'}',
                            events: {'click': (e) => _handleModeSwitchRequest('manual')},
                            [text('📝 Manual Select')],
                          ),
                        ],
                      ),
                      button(
                        type: ButtonType.button,
                        disabled: _activeChapters.isEmpty,
                        classes:
                            'w-full sm:w-auto px-5 md:px-8 py-2.5 md:py-3 text-xs sm:text-sm md:text-base bg-amber-400 text-indigo-900 rounded-xl md:rounded-2xl font-black shadow-lg hover:bg-amber-300 hover:shadow-xl md:hover:-translate-y-1 transition-all disabled:opacity-50 disabled:hover:translate-y-0 disabled:cursor-not-allowed border-2 border-white cursor-pointer',
                        events: {
                          'click': (e) {
                            if (_activeChapters.isNotEmpty) {
                              setState(() => _appScreen = _appMode == 'auto' ? 'AUTO_CONFIG' : 'MANUAL_QUESTIONS');
                            }
                          },
                        },
                        [text(_appMode == 'auto' ? 'Setup Auto ➔' : 'Select Qs ➔')],
                      ),
                    ],
                    if (_appScreen == 'MANUAL_QUESTIONS')
                      button(
                        type: ButtonType.button,
                        disabled: _selectedQuestions.isEmpty,
                        classes:
                            'w-full sm:w-auto px-5 md:px-8 py-2.5 md:py-3 text-xs sm:text-sm md:text-base bg-amber-400 text-indigo-900 rounded-xl md:rounded-2xl font-black shadow-lg hover:bg-amber-300 md:hover:-translate-y-1 transition-all disabled:opacity-50 border-2 border-white cursor-pointer',
                        events: {
                          'click': (e) {
                            if (_selectedQuestions.isNotEmpty) setState(() => _appScreen = 'PAPER_CONFIG');
                          },
                        },
                        [text('Configure Paper (${_selectedQuestions.length}) ➔')],
                      ),
                    if (_appScreen == 'AUTO_CONFIG')
                      button(
                        type: ButtonType.button,
                        disabled: !isAutoValid,
                        classes:
                            'w-full sm:w-auto px-5 md:px-8 py-2.5 md:py-3 text-xs sm:text-sm md:text-base bg-amber-400 text-indigo-900 rounded-xl md:rounded-2xl font-black shadow-lg hover:bg-amber-300 md:hover:-translate-y-1 transition-all disabled:opacity-50 border-2 border-white cursor-pointer',
                        events: {
                          'click': (e) {
                            if (isAutoValid) _executeAutoGenerate(availableQuestionsByType);
                          },
                        },
                        [text('Create Magic ✨ ➔')],
                      ),
                    if (_appScreen == 'PAPER_CONFIG')
                      button(
                        type: ButtonType.button,
                        disabled: !isManualValid,
                        classes:
                            'w-full sm:w-auto px-5 md:px-8 py-2.5 md:py-3 text-xs sm:text-sm md:text-base bg-amber-400 text-indigo-900 rounded-xl md:rounded-2xl font-black shadow-lg hover:bg-amber-300 md:hover:-translate-y-1 transition-all disabled:opacity-50 border-2 border-white cursor-pointer',
                        events: {
                          'click': (e) {
                            if (isManualValid) setState(() => _appScreen = 'PREVIEW');
                          },
                        },
                        [text('Preview Paper ➔')],
                      ),
                    if (_appScreen == 'PREVIEW')
                      div(classes: 'flex gap-2.5 md:gap-3 w-full sm:w-auto justify-center', [
                        button(
                          type: ButtonType.button,
                          classes:
                              'flex-1 sm:flex-none px-4 md:px-6 py-2 md:py-2.5 text-xs sm:text-sm md:text-base bg-indigo-500 text-white rounded-xl md:rounded-2xl font-black shadow-md border-2 border-white hover:bg-indigo-600 transition-colors cursor-pointer',
                          events: {'click': (e) => _handleDownloadWord()},
                          [text('📄 Word')],
                        ),
                        button(
                          type: ButtonType.button,
                          classes:
                              'flex-1 sm:flex-none px-4 md:px-6 py-2 md:py-2.5 text-xs sm:text-sm md:text-base bg-rose-500 text-white rounded-xl md:rounded-2xl font-black shadow-md border-2 border-white hover:bg-rose-600 transition-colors cursor-pointer',
                          events: {'click': (e) => _handlePrint()},
                          [text('🖨️ PDF')],
                        ),
                      ]),
                  ],
                ),
              ],
            ),
          ],
        ),

        main_(
          classes:
              'flex-1 overflow-y-auto w-full max-w-7xl mx-auto px-3 sm:px-4 md:px-8 pt-4 sm:pt-6 md:pt-10 pb-16 md:pb-20 print:p-0 print:overflow-visible',
          [
            if (_appScreen == 'CHAPTER_SELECTION')
              div(classes: 'animate-fade-in-up', [
                button(
                  type: ButtonType.button,
                  classes:
                      'flex items-center gap-1.5 md:gap-2 text-sm md:text-base font-black text-indigo-500 hover:text-indigo-700 transition-colors mb-3.5 md:mb-6 cursor-pointer',
                  events: {'click': (e) => redirectTo('/?bookid=${component.bookId}')},
                  [text('← Back to Home')],
                ),
                div(
                  classes:
                      'bg-white p-4 sm:p-6 md:p-12 rounded-2xl md:rounded-[2.5rem] shadow-xl border border-slate-100',
                  [
                    div(
                      classes:
                          'flex flex-row items-center justify-between gap-3 md:gap-6 mb-5 md:mb-10 pb-4 md:pb-6 border-b-2 border-dashed border-slate-100',
                      [
                        div(classes: 'min-w-0', [
                          h2(classes: 'text-xl sm:text-2xl md:text-4xl font-black text-slate-800 tracking-tight', [
                            text('Select Chapters 📖'),
                          ]),
                          p(classes: 'font-bold text-slate-500 mt-1 md:mt-2 text-xs sm:text-sm md:text-lg', [
                            text('Choose the chapters to include in your paper.'),
                          ]),
                        ]),
                        button(
                          type: ButtonType.button,
                          classes:
                              'shrink-0 px-3.5 py-2 md:px-6 md:py-3 rounded-xl md:rounded-2xl font-black text-xs md:text-sm transition-all border-2 shadow-xs active:scale-95 cursor-pointer ${_activeChapters.length == chapterOptions.length ? "bg-slate-100 border-slate-200 text-slate-600" : "bg-indigo-50 border-indigo-200 text-indigo-700 hover:bg-indigo-100"}',
                          events: {
                            'click': (e) {
                              setState(() {
                                if (_activeChapters.length == chapterOptions.length) {
                                  _activeChapters.clear();
                                } else {
                                  _activeChapters = List.from(chapterOptions);
                                }
                              });
                            },
                          },
                          [text(_activeChapters.length == chapterOptions.length ? 'Deselect All' : 'Select All')],
                        ),
                      ],
                    ),
                    div(classes: 'grid grid-cols-1 md:grid-cols-2 gap-3 md:gap-5', [
                      for (var chapter in chapterOptions)
                        Builder(
                          builder: (context) {
                            final isSelected = _activeChapters.contains(chapter);
                            return label(
                              classes:
                                  'flex items-center md:items-start gap-3 md:gap-4 p-3.5 sm:p-4 md:p-5 rounded-xl md:rounded-[1.5rem] border-2 cursor-pointer transition-all duration-200 ${isSelected ? "bg-indigo-50 border-indigo-500 shadow-sm md:scale-[1.01]" : "bg-slate-50 border-transparent hover:border-indigo-200 hover:bg-slate-100"}',
                              [
                                div(classes: 'relative flex items-center justify-center shrink-0 md:mt-0.5', [
                                  input(
                                    type: InputType.checkbox,
                                    classes: 'peer absolute w-full h-full opacity-0 cursor-pointer',
                                    attributes: isSelected ? {'checked': 'true'} : {},
                                    events: {'change': (e) => _toggleChapter(chapter)},
                                  ),
                                  div(
                                    classes:
                                        'w-6 h-6 md:w-7 md:h-7 rounded-lg border-2 flex items-center justify-center transition-all ${isSelected ? "border-indigo-500 bg-indigo-500" : "border-slate-300 bg-white"}',
                                    [
                                      if (isSelected)
                                        span(classes: 'text-white text-xs md:text-sm font-black', [text('✓')]),
                                    ],
                                  ),
                                ]),
                                span(
                                  classes:
                                      'text-sm sm:text-base md:text-lg font-black leading-snug ${isSelected ? "text-indigo-900" : "text-slate-600"}',
                                  [text(chapter)],
                                ),
                              ],
                            );
                          },
                        ),
                    ]),
                  ],
                ),
              ]),
            if (_appScreen == 'MANUAL_QUESTIONS')
              div(classes: 'grid grid-cols-1 lg:grid-cols-12 gap-4 md:gap-8 animate-fade-in-up', [
                div(classes: 'lg:col-span-4 space-y-3.5 md:space-y-6', [
                  button(
                    type: ButtonType.button,
                    classes:
                        'flex items-center gap-1.5 md:gap-2 text-sm md:text-base font-black text-indigo-500 hover:text-indigo-700 transition-colors mb-1 md:mb-2 cursor-pointer',
                    events: {'click': (e) => setState(() => _appScreen = 'CHAPTER_SELECTION')},
                    [text('← Back to Chapters')],
                  ),

                  div(classes: 'bg-white rounded-2xl md:rounded-[2rem] shadow-xs border border-slate-100 overflow-hidden', [
                    div(
                      classes:
                          'flex items-center justify-between p-3.5 sm:p-4 md:p-5 cursor-pointer bg-slate-50/50 hover:bg-slate-50 transition-colors',
                      events: {'click': (e) => setState(() => _isChapterFilterOpen = !_isChapterFilterOpen)},
                      [
                        h2(
                          classes: 'text-base sm:text-lg md:text-xl font-black text-slate-800 flex items-center gap-2',
                          [
                            text('Chapters 📖'),
                          ],
                        ),
                        div(classes: 'flex items-center gap-2.5 md:gap-3', [
                          button(
                            type: ButtonType.button,
                            classes:
                                'px-3 py-1 rounded-full text-xs font-black bg-indigo-100 text-indigo-700 cursor-pointer',
                            events: {
                              'click': (e) {
                                e.stopPropagation();
                                setState(() {
                                  if (_activeChapters.length == chapterOptions.length) {
                                    _activeChapters.clear();
                                  } else {
                                    _activeChapters = List.from(chapterOptions);
                                  }
                                });
                              },
                            },
                            [text(_activeChapters.length == chapterOptions.length ? 'Clear' : 'All')],
                          ),
                          span(classes: 'text-slate-400 font-bold text-sm', [text(_isChapterFilterOpen ? '▲' : '▼')]),
                        ]),
                      ],
                    ),
                    if (_isChapterFilterOpen)
                      div(
                        classes:
                            'p-3.5 md:p-5 pt-2 flex flex-col gap-2 md:gap-3 max-h-52 md:max-h-60 overflow-y-auto border-t border-slate-100',
                        [
                          for (var chapter in chapterOptions)
                            label(
                              classes:
                                  'flex items-start gap-2.5 md:gap-3 p-2 md:p-3 rounded-xl md:rounded-2xl cursor-pointer transition-colors hover:bg-slate-50',
                              [
                                input(
                                  type: InputType.checkbox,
                                  classes: 'w-4 h-4 md:w-5 md:h-5 accent-indigo-500 cursor-pointer mt-0.5 shrink-0',
                                  attributes: _activeChapters.contains(chapter) ? {'checked': 'true'} : {},
                                  events: {'change': (e) => _toggleChapter(chapter)},
                                ),
                                span(classes: 'text-xs sm:text-sm font-bold text-slate-700 leading-tight', [
                                  text(chapter),
                                ]),
                              ],
                            ),
                        ],
                      ),
                  ]),

                  div(classes: 'bg-white rounded-2xl md:rounded-[2rem] shadow-xs border border-slate-100 overflow-hidden', [
                    div(
                      classes:
                          'flex items-center justify-between p-3.5 sm:p-4 md:p-5 cursor-pointer bg-slate-50/50 hover:bg-slate-50 transition-colors',
                      events: {'click': (e) => setState(() => _isTypeFilterOpen = !_isTypeFilterOpen)},
                      [
                        h2(
                          classes: 'text-base sm:text-lg md:text-xl font-black text-slate-800 flex items-center gap-2',
                          [
                            text('Types 🧩'),
                          ],
                        ),
                        div(classes: 'flex items-center gap-2.5 md:gap-3', [
                          button(
                            type: ButtonType.button,
                            classes:
                                'px-3 py-1 rounded-full text-xs font-black bg-indigo-100 text-indigo-700 cursor-pointer',
                            events: {
                              'click': (e) {
                                e.stopPropagation();
                                setState(() {
                                  if (_activeFilters.length == allQuestionTypes.length) {
                                    _activeFilters.clear();
                                  } else {
                                    _activeFilters = List.from(allQuestionTypes);
                                  }
                                });
                              },
                            },
                            [text(_activeFilters.length == allQuestionTypes.length ? 'Clear' : 'All')],
                          ),
                          span(classes: 'text-slate-400 font-bold text-sm', [text(_isTypeFilterOpen ? '▲' : '▼')]),
                        ]),
                      ],
                    ),
                    if (_isTypeFilterOpen)
                      div(
                        classes:
                            'p-3.5 md:p-5 pt-2 flex flex-col gap-2 md:gap-3 max-h-52 md:max-h-60 overflow-y-auto border-t border-slate-100',
                        [
                          for (var type in allQuestionTypes)
                            label(
                              classes:
                                  'flex items-center justify-between p-2 md:p-3 rounded-xl md:rounded-2xl cursor-pointer transition-colors hover:bg-slate-50',
                              [
                                div(classes: 'flex items-center gap-2.5 md:gap-3 min-w-0', [
                                  input(
                                    type: InputType.checkbox,
                                    classes: 'w-4 h-4 md:w-5 md:h-5 accent-emerald-500 cursor-pointer shrink-0',
                                    attributes: _activeFilters.contains(type) ? {'checked': 'true'} : {},
                                    events: {'change': (e) => _toggleFilter(type)},
                                  ),
                                  span(classes: 'text-xs sm:text-sm font-bold text-slate-700 leading-tight truncate', [
                                    text(type),
                                  ]),
                                ]),
                                span(
                                  classes:
                                      'px-2 py-0.5 md:py-1 rounded-lg text-[11px] md:text-xs font-black bg-slate-100 text-slate-500 shrink-0 ml-2',
                                  [text('${availableQuestionsByType[type]?['total'] ?? 0}')],
                                ),
                              ],
                            ),
                        ],
                      ),
                  ]),

                  div(
                    classes:
                        'bg-white rounded-2xl md:rounded-[2rem] shadow-lg md:shadow-xl shadow-indigo-100/50 border-2 md:border-4 border-indigo-50 flex flex-col max-h-60 lg:max-h-none lg:h-[500px]',
                    [
                      div(
                        classes:
                            'p-3.5 sm:p-4 md:p-5 border-b-2 border-dashed border-slate-100 flex items-center justify-between bg-indigo-50/30 rounded-t-2xl md:rounded-t-[1.8rem] shrink-0',
                        [
                          h2(classes: 'text-base sm:text-lg md:text-xl font-black text-indigo-900', [
                            text('Cart (${_selectedQuestions.length})'),
                          ]),
                          if (_selectedQuestions.isNotEmpty)
                            button(
                              type: ButtonType.button,
                              classes:
                                  'px-3 py-1 md:py-1.5 rounded-xl text-xs font-black bg-rose-100 text-rose-600 hover:bg-rose-200 transition-colors cursor-pointer',
                              events: {'click': (e) => setState(() => _selectedQuestions.clear())},
                              [text('Clear All')],
                            ),
                        ],
                      ),
                      div(classes: 'flex-1 overflow-y-auto p-3 md:p-4 space-y-2.5 md:space-y-3', [
                        if (_selectedQuestions.isEmpty)
                          div(
                            classes: 'py-6 lg:h-full flex flex-col items-center justify-center text-center opacity-50',
                            [
                              span(classes: 'text-3xl md:text-5xl mb-2 md:mb-4', [text('🛒')]),
                              p(classes: 'text-xs sm:text-sm font-bold text-slate-500', [
                                text('Your question cart is empty.'),
                              ]),
                            ],
                          )
                        else
                          for (var item in _selectedQuestions)
                            div(
                              classes:
                                  'p-3 md:p-4 rounded-xl md:rounded-2xl bg-slate-50 border border-slate-200 relative group pr-9 md:pr-10',
                              [
                                span(
                                  classes:
                                      'inline-block px-2 py-0.5 md:py-1 rounded-md text-[9px] md:text-[10px] font-black uppercase tracking-wider bg-indigo-100 text-indigo-700 mb-1 md:mb-2',
                                  [text('${item['questionType']}')],
                                ),
                                p(
                                  classes: 'text-xs md:text-sm font-bold text-slate-700 line-clamp-2',
                                  [text(item['question']['Title']?.replaceAll(RegExp(r'<[^>]*>'), '') ?? '')],
                                ),
                                button(
                                  type: ButtonType.button,
                                  classes:
                                      'absolute top-3 right-3 md:top-4 md:right-4 w-6 h-6 flex items-center justify-center rounded-full bg-rose-100 text-rose-500 hover:bg-rose-500 hover:text-white transition-colors cursor-pointer',
                                  events: {
                                    'click': (e) => _toggleQuestionSelection(
                                      item['question'],
                                      item['chapterName'],
                                      item['questionType'],
                                    ),
                                  },
                                  [text('×')],
                                ),
                              ],
                            ),
                      ]),
                    ],
                  ),
                ]),
                div(classes: 'lg:col-span-8', [
                  Builder(
                    builder: (context) {
                      final displayedChapters = allChapters
                          .where((ch) => _activeChapters.contains(ch['Chapter_name']))
                          .map((ch) {
                            return {
                              ...ch,
                              'Questions_type': (ch['Questions_type'] as List ?? [])
                                  .where((section) => _activeFilters.contains(section['type']))
                                  .toList(),
                            };
                          })
                          .where((ch) => (ch['Questions_type'] as List).isNotEmpty)
                          .toList();

                      if (displayedChapters.isEmpty) {
                        return div(
                          classes:
                              'bg-white rounded-2xl md:rounded-[2.5rem] p-8 md:p-16 text-center shadow-xs border border-slate-100',
                          [
                            span(classes: 'text-5xl md:text-7xl mb-4 md:mb-6 block', [text('🧐')]),
                            h2(classes: 'text-xl md:text-2xl font-black text-slate-800 mb-2', [
                              text('No Magic Found!'),
                            ]),
                            p(classes: 'text-xs sm:text-sm md:text-base font-bold text-slate-500', [
                              text('Select chapters and types from the sidebar to view questions.'),
                            ]),
                          ],
                        );
                      }

                      return div(classes: 'space-y-6 md:space-y-12', [
                        for (var chapter in displayedChapters)
                          div(
                            classes:
                                'bg-white rounded-2xl md:rounded-[2.5rem] p-4 sm:p-6 md:p-12 shadow-xs border border-slate-100',
                            [
                              div(
                                classes:
                                    'inline-block px-3.5 py-2 md:px-6 md:py-3 rounded-xl md:rounded-2xl bg-indigo-50 border-2 border-indigo-100 mb-4 md:mb-8',
                                [
                                  h2(classes: 'text-base sm:text-lg md:text-2xl font-black text-indigo-900 m-0', [
                                    text('📂 ${chapter['Chapter_name']}'),
                                  ]),
                                ],
                              ),

                              for (var section in chapter['Questions_type'])
                                Builder(
                                  builder: (context) {
                                    final questions = section['Questions'] as List ?? [];
                                    final isMatch = section['type'].toString().toLowerCase().contains('match');

                                    return div(classes: 'mb-6 md:mb-10 pl-2 md:pl-4 border-l-3 md:border-l-4 border-slate-100', [
                                      h3(
                                        classes:
                                            'text-base sm:text-lg md:text-xl font-black text-slate-700 mb-3.5 md:mb-6 flex items-center gap-2',
                                        [
                                          span(classes: 'text-lg md:text-2xl', [text('🧩')]),
                                          text(section['type']),
                                        ],
                                      ),

                                      div(classes: 'space-y-3.5 md:space-y-5', [
                                        for (int qIdx = 0; qIdx < questions.length; qIdx++)
                                          Builder(
                                            builder: (context) {
                                              final q = questions[qIdx];
                                              final isSelected = _selectedQuestions.any(
                                                (item) => item['question'] == q,
                                              );

                                              return div(
                                                classes:
                                                    'relative p-3.5 sm:p-5 md:p-8 rounded-2xl md:rounded-[2rem] border-2 md:border-4 transition-all duration-200 cursor-pointer ${isSelected ? "bg-indigo-50/50 border-indigo-400 shadow-sm md:scale-[1.01]" : "bg-slate-50 border-transparent hover:bg-slate-100 hover:border-slate-200"}',
                                                events: {
                                                  'click': (e) => _toggleQuestionSelection(
                                                    q,
                                                    chapter['Chapter_name'],
                                                    section['type'],
                                                  ),
                                                },
                                                [
                                                  div(classes: 'absolute top-4 left-3.5 md:top-8 md:left-8', [
                                                    div(
                                                      classes:
                                                          'w-5 h-5 md:w-6 md:h-6 flex items-center justify-center rounded-lg border-2 transition-all ${isSelected ? "bg-indigo-600 border-indigo-600" : "bg-white border-slate-300"}',
                                                      [
                                                        if (isSelected)
                                                          span(
                                                            classes: 'text-white text-[10px] md:text-xs font-black',
                                                            [text('✓')],
                                                          ),
                                                      ],
                                                    ),
                                                  ]),
                                                  div(classes: 'pl-7 sm:pl-9 md:pl-12', [
                                                    if (q['Header'] != null && q['Header'].toString().trim().isNotEmpty)
                                                      p(
                                                        classes:
                                                            'text-[10px] md:text-xs font-black uppercase tracking-widest text-slate-400 mb-2 md:mb-3',
                                                        [text(q['Header'])],
                                                      ),

                                                    div(
                                                      classes:
                                                          'text-sm sm:text-base md:text-lg font-bold text-slate-800 leading-relaxed flex items-start gap-2.5 md:gap-4',
                                                      [
                                                        span(
                                                          classes:
                                                              'px-2 py-0.5 md:px-3 md:py-1 rounded-lg md:rounded-xl bg-white border border-slate-200 shadow-xs text-indigo-600 text-xs md:text-base shrink-0 mt-0.5',
                                                          [text('${qIdx + 1}.')],
                                                        ),
                                                        div(classes: 'flex-1 min-w-0 break-words', [
                                                          _renderRichText(q['Title'], questionObj: q),

                                                          if (isMatch && q['Answer'] != 'Not Available')
                                                            div(
                                                              classes:
                                                                  'mt-2 text-indigo-700 bg-indigo-50 p-2.5 md:p-3 rounded-xl border border-indigo-100 text-xs sm:text-sm md:text-base',
                                                              [
                                                                _renderRichText(
                                                                  q['Answer'],
                                                                  questionObj: q,
                                                                  isAnswer: true,
                                                                ),
                                                              ],
                                                            ),
                                                        ]),
                                                      ],
                                                    ),

                                                    if (q['Option'] != null && q['Option'].toString().contains('|'))
                                                      div(
                                                        classes:
                                                            'mt-3.5 md:mt-5 p-3 sm:p-4 md:p-5 rounded-xl md:rounded-2xl bg-white border border-slate-200 grid grid-cols-1 md:grid-cols-2 gap-2 md:gap-3',
                                                        [
                                                          for (var opt in q['Option'].toString().split('|'))
                                                            div(
                                                              classes:
                                                                  'flex items-center gap-2.5 md:gap-3 text-xs sm:text-sm md:text-base font-bold text-slate-600',
                                                              [
                                                                span(
                                                                  classes:
                                                                      'w-2 h-2 rounded-full bg-indigo-400 shrink-0',
                                                                  [],
                                                                ),
                                                                span(classes: 'break-words', [text(opt.trim())]),
                                                              ],
                                                            ),
                                                        ],
                                                      ),

                                                    if (!isMatch &&
                                                        q['Answer'] != null &&
                                                        q['Answer'] != 'Not Available')
                                                      div(
                                                        classes:
                                                            'mt-3.5 md:mt-6 pt-3 md:pt-5 border-t-2 border-dashed border-slate-200 flex items-start gap-2.5 md:gap-4',
                                                        [
                                                          span(
                                                            classes:
                                                                'px-2.5 py-0.5 md:px-3 md:py-1 rounded-lg text-[9px] md:text-[10px] font-black uppercase tracking-wider bg-emerald-100 text-emerald-700 shrink-0 mt-0.5 md:mt-1',
                                                            [text('Answer')],
                                                          ),
                                                          div(
                                                            classes:
                                                                'text-xs sm:text-sm md:text-base font-bold text-emerald-900 break-words flex-1',
                                                            [
                                                              _renderRichText(
                                                                q['Answer'],
                                                                questionObj: q,
                                                                isAnswer: true,
                                                              ),
                                                            ],
                                                          ),
                                                        ],
                                                      ),
                                                  ]),
                                                ],
                                              );
                                            },
                                          ),
                                      ]),
                                    ]);
                                  },
                                ),
                            ],
                          ),
                      ]);
                    },
                  ),
                ]),
              ]),
            if (_appScreen == 'PAPER_CONFIG')
              div(classes: 'max-w-5xl mx-auto animate-fade-in-up', [
                button(
                  type: ButtonType.button,
                  classes:
                      'flex items-center gap-1.5 md:gap-2 text-sm md:text-base font-black text-indigo-500 hover:text-indigo-700 transition-colors mb-4 md:mb-6 cursor-pointer',
                  events: {'click': (e) => setState(() => _appScreen = 'MANUAL_QUESTIONS')},
                  [text('← Back to Questions')],
                ),

                div(classes: 'bg-white rounded-2xl md:rounded-[2.5rem] shadow-xl border border-slate-100 overflow-hidden', [
                  div(
                    classes:
                        'bg-gradient-to-r from-indigo-600 to-indigo-800 p-5 sm:p-6 md:p-10 flex items-center gap-3.5 md:gap-5',
                    [
                      div(
                        classes:
                            'w-12 h-12 md:w-16 md:h-16 bg-white/20 backdrop-blur-md rounded-xl md:rounded-2xl flex items-center justify-center border border-white/30 shrink-0',
                        [
                          span(classes: 'text-2xl md:text-3xl', [text('⚙️')]),
                        ],
                      ),
                      h2(classes: 'text-xl sm:text-2xl md:text-4xl font-black text-white tracking-tight', [
                        text('Configure Paper'),
                      ]),
                    ],
                  ),

                  div(classes: 'p-4 sm:p-6 md:p-12 space-y-6 md:space-y-12', [
                    div(classes: 'grid grid-cols-1 md:grid-cols-2 gap-6 md:gap-10', [
                      div(classes: 'space-y-4 md:space-y-6', [
                        h3(
                          classes:
                              'text-lg md:text-xl font-black text-slate-800 pb-2 md:pb-3 border-b-2 border-slate-100',
                          [
                            text('Test Details 📝'),
                          ],
                        ),
                        input(
                          type: InputType.text,
                          classes:
                              'w-full px-4 py-3 md:px-6 md:py-4 text-sm md:text-base bg-slate-50 border-2 border-slate-200 rounded-xl md:rounded-2xl font-bold text-slate-700 outline-none focus:border-indigo-500 focus:bg-white transition-all',
                          attributes: {'placeholder': 'Test Name (e.g. Mid Term)', 'value': _testDetails['testName']!},
                          events: {
                            'input': (e) => setState(() => _testDetails['testName'] = (e.target as dynamic).value),
                          },
                        ),
                        input(
                          type: InputType.text,
                          classes:
                              'w-full px-4 py-3 md:px-6 md:py-4 text-sm md:text-base bg-slate-50 border-2 border-slate-200 rounded-xl md:rounded-2xl font-bold text-slate-700 outline-none focus:border-indigo-500 focus:bg-white transition-all',
                          attributes: {'placeholder': 'Duration (e.g. 2 Hours)', 'value': _testDetails['duration']!},
                          events: {
                            'input': (e) => setState(() => _testDetails['duration'] = (e.target as dynamic).value),
                          },
                        ),
                        input(
                          type: InputType.text,
                          classes:
                              'w-full px-4 py-3 md:px-6 md:py-4 text-sm md:text-base bg-slate-50 border-2 border-slate-200 rounded-xl md:rounded-2xl font-bold text-slate-700 outline-none focus:border-indigo-500 focus:bg-white transition-all',
                          attributes: {'placeholder': 'School Name', 'value': _testDetails['schoolName']!},
                          events: {
                            'input': (e) => setState(() => _testDetails['schoolName'] = (e.target as dynamic).value),
                          },
                        ),
                      ]),

                      div(classes: 'space-y-4 md:space-y-6', [
                        h3(
                          classes:
                              'text-lg md:text-xl font-black text-slate-800 pb-2 md:pb-3 border-b-2 border-slate-100',
                          [
                            text('Assign Marks 💯'),
                          ],
                        ),

                        div(
                          classes:
                              'bg-white border-2 border-slate-200 rounded-2xl md:rounded-[2rem] overflow-hidden shadow-xs',
                          [
                            table(classes: 'w-full text-left', [
                              thead(classes: 'bg-slate-50 border-b-2 border-slate-200', [
                                tr([
                                  th(
                                    classes:
                                        'p-3 md:p-5 text-[11px] md:text-xs font-black uppercase text-slate-400 tracking-widest',
                                    [
                                      text('Type'),
                                    ],
                                  ),
                                  th(
                                    classes:
                                        'p-3 md:p-5 text-[11px] md:text-xs font-black uppercase text-slate-400 tracking-widest text-center',
                                    [text('Qty')],
                                  ),
                                  th(
                                    classes:
                                        'p-3 md:p-5 text-[11px] md:text-xs font-black uppercase text-slate-400 tracking-widest text-center',
                                    [text('Marks/Q')],
                                  ),
                                ]),
                              ]),
                              tbody([
                                Builder(
                                  builder: (context) {
                                    final summary = <String, int>{};
                                    for (var q in _selectedQuestions) {
                                      final type = q['questionType'] as String;
                                      summary[type] = (summary[type] ?? 0) + 1;
                                    }

                                    double totalM = 0;
                                    summary.forEach((type, count) {
                                      if (!_typeMarks.containsKey(type)) _typeMarks[type] = 1.0;
                                      totalM += count * _typeMarks[type]!;
                                    });

                                    return span([
                                      for (var entry in summary.entries)
                                        tr(classes: 'border-b border-slate-100 last:border-0', [
                                          td(
                                            classes:
                                                'p-3 md:p-5 text-xs sm:text-sm md:text-base font-bold text-slate-700',
                                            [
                                              text(entry.key),
                                            ],
                                          ),
                                          td(classes: 'p-3 md:p-5 text-center', [
                                            span(
                                              classes:
                                                  'px-2.5 py-1 bg-amber-100 text-amber-700 rounded-lg font-black text-xs md:text-sm',
                                              [text('${entry.value}')],
                                            ),
                                          ]),
                                          td(classes: 'p-3 md:p-5 text-center', [
                                            input(
                                              type: InputType.number,
                                              classes:
                                                  'w-16 md:w-20 text-center px-2 py-1.5 md:px-3 md:py-2 text-xs sm:text-sm md:text-base bg-slate-50 border-2 border-slate-200 rounded-xl font-bold text-slate-700 outline-none focus:border-indigo-500',
                                              attributes: {
                                                'min': '0.5',
                                                'step': '0.5',
                                                'value': _typeMarks[entry.key].toString(),
                                              },
                                              events: {
                                                'input': (e) => setState(() {
                                                  final val = double.tryParse((e.target as dynamic).value);
                                                  if (val != null) _typeMarks[entry.key] = val;
                                                }),
                                              },
                                            ),
                                          ]),
                                        ]),
                                    ]);
                                  },
                                ),
                              ]),
                            ]),

                            Builder(
                              builder: (context) {
                                double totalM = 0;
                                for (var q in _selectedQuestions) {
                                  totalM += _typeMarks[q['questionType']] ?? 1.0;
                                }
                                return div(classes: 'bg-slate-800 p-4 md:p-6 flex justify-between items-center', [
                                  span(
                                    classes: 'text-xs md:text-sm font-black text-slate-400 uppercase tracking-widest',
                                    [
                                      text('Total Marks'),
                                    ],
                                  ),
                                  span(classes: 'text-2xl md:text-3xl font-black text-white', [
                                    text(totalM.toStringAsFixed(1).replaceAll('.0', '')),
                                  ]),
                                ]);
                              },
                            ),
                          ],
                        ),
                      ]),
                    ]),
                  ]),
                ]),
              ]),

            if (_appScreen == 'AUTO_CONFIG')
              div(classes: 'max-w-5xl mx-auto animate-fade-in-up', [
                button(
                  type: ButtonType.button,
                  classes:
                      'flex items-center gap-1.5 md:gap-2 text-sm md:text-base font-black text-indigo-500 hover:text-indigo-700 transition-colors mb-4 md:mb-6 cursor-pointer',
                  events: {'click': (e) => setState(() => _appScreen = 'CHAPTER_SELECTION')},
                  [text('← Back to Chapters')],
                ),

                div(classes: 'bg-white rounded-2xl md:rounded-[2.5rem] shadow-xl border border-slate-100 overflow-hidden', [
                  div(
                    classes:
                        'bg-gradient-to-r from-amber-400 to-orange-500 p-5 sm:p-6 md:p-10 flex items-center gap-3.5 md:gap-5',
                    [
                      div(
                        classes:
                            'w-12 h-12 md:w-16 md:h-16 bg-white/20 backdrop-blur-md rounded-xl md:rounded-2xl flex items-center justify-center border border-white/30 shadow-inner shrink-0',
                        [
                          span(classes: 'text-2xl md:text-3xl', [text('🪄')]),
                        ],
                      ),
                      h2(
                        classes: 'text-xl sm:text-2xl md:text-4xl font-black text-white tracking-tight drop-shadow-xs',
                        [
                          text('Auto Magic Blueprint'),
                        ],
                      ),
                    ],
                  ),

                  div(classes: 'p-4 sm:p-6 md:p-12 space-y-6 md:space-y-10', [
                    div(classes: 'grid grid-cols-1 md:grid-cols-3 gap-3.5 md:gap-6', [
                      input(
                        type: InputType.text,
                        classes:
                            'w-full px-4 py-3 md:px-6 md:py-4 text-sm md:text-base bg-slate-50 border-2 border-slate-200 rounded-xl md:rounded-2xl font-bold text-slate-700 outline-none focus:border-amber-400 focus:bg-white transition-all',
                        attributes: {'placeholder': 'Test Name *', 'value': _autoDetails['testName']!},
                        events: {
                          'input': (e) => setState(() => _autoDetails['testName'] = (e.target as dynamic).value),
                        },
                      ),
                      input(
                        type: InputType.text,
                        classes:
                            'w-full px-4 py-3 md:px-6 md:py-4 text-sm md:text-base bg-slate-50 border-2 border-slate-200 rounded-xl md:rounded-2xl font-bold text-slate-700 outline-none focus:border-amber-400 focus:bg-white transition-all',
                        attributes: {'placeholder': 'Duration *', 'value': _autoDetails['duration']!},
                        events: {
                          'input': (e) => setState(() => _autoDetails['duration'] = (e.target as dynamic).value),
                        },
                      ),
                      input(
                        type: InputType.text,
                        classes:
                            'w-full px-4 py-3 md:px-6 md:py-4 text-sm md:text-base bg-slate-50 border-2 border-slate-200 rounded-xl md:rounded-2xl font-bold text-slate-700 outline-none focus:border-amber-400 focus:bg-white transition-all',
                        attributes: {'placeholder': 'School Name *', 'value': _autoDetails['schoolName']!},
                        events: {
                          'input': (e) => setState(() => _autoDetails['schoolName'] = (e.target as dynamic).value),
                        },
                      ),
                    ]),

                    div(
                      classes:
                          'bg-white border-2 border-slate-200 rounded-2xl md:rounded-[2rem] overflow-hidden shadow-xs',
                      [
                        div(
                          classes:
                              'p-4 md:p-6 bg-slate-50 border-b-2 border-slate-200 flex justify-between items-center gap-2',
                          [
                            h3(classes: 'text-base sm:text-lg md:text-xl font-black text-slate-800', [
                              text('Select Question Types'),
                            ]),
                            span(
                              classes:
                                  'px-3 py-1 md:px-4 md:py-1.5 bg-white border-2 border-slate-200 rounded-xl text-xs md:text-sm font-black text-slate-500 shadow-xs shrink-0',
                              [text('${_activeChapters.length} Chapters Active')],
                            ),
                          ],
                        ),

                        table(classes: 'w-full text-left hidden md:table', [
                          thead(classes: 'bg-white border-b-2 border-slate-100', [
                            tr([
                              th(classes: 'p-5 text-center w-20', [
                                input(
                                  type: InputType.checkbox,
                                  classes: 'w-6 h-6 accent-amber-500 cursor-pointer rounded',
                                  attributes:
                                      availableQuestionsByType.isNotEmpty &&
                                          availableQuestionsByType.keys.every(
                                            (k) => _autoConfig[k]?['selected'] == true,
                                          )
                                      ? {'checked': 'true'}
                                      : {},
                                  events: {
                                    'change': (e) => setState(() {
                                      bool isChecked = (e.target as dynamic).checked;
                                      for (var k in availableQuestionsByType.keys) {
                                        _autoConfig[k]?['selected'] = isChecked;
                                      }
                                    }),
                                  },
                                ),
                              ]),
                              th(classes: 'p-5 text-xs font-black uppercase text-slate-400 tracking-widest', [
                                text('Type'),
                              ]),
                              th(
                                classes:
                                    'p-5 text-xs font-black uppercase text-slate-400 tracking-widest text-center w-32',
                                [text('Qty')],
                              ),
                              th(
                                classes:
                                    'p-5 text-xs font-black uppercase text-slate-400 tracking-widest text-center w-32',
                                [text('Marks')],
                              ),
                              th(
                                classes:
                                    'p-5 text-xs font-black uppercase text-slate-400 tracking-widest text-right w-32',
                                [text('Total')],
                              ),
                            ]),
                          ]),
                          tbody([
                            for (var type in availableQuestionsByType.keys)
                              Builder(
                                builder: (context) {
                                  final config = _autoConfig[type]!;
                                  final isSelected = config['selected'] as bool;
                                  final maxCount = availableQuestionsByType[type]['total'] as int;

                                  return tr(
                                    classes:
                                        'border-b border-slate-100 last:border-0 ${isSelected ? "bg-amber-50/30" : "bg-white"}',
                                    [
                                      td(classes: 'p-5 text-center', [
                                        input(
                                          type: InputType.checkbox,
                                          classes: 'w-6 h-6 accent-amber-500 cursor-pointer rounded',
                                          attributes: isSelected ? {'checked': 'true'} : {},
                                          events: {
                                            'change': (e) =>
                                                setState(() => config['selected'] = (e.target as dynamic).checked),
                                          },
                                        ),
                                      ]),
                                      td(classes: 'p-5', [
                                        span(classes: 'font-bold text-slate-700 text-lg mr-3', [text(type)]),
                                        span(
                                          classes:
                                              'px-2 py-1 bg-slate-100 text-slate-500 rounded-lg text-xs font-black',
                                          [text('$maxCount avail')],
                                        ),
                                      ]),
                                      td(classes: 'p-5', [
                                        select(
                                          classes:
                                              'w-full px-3 py-2 bg-white border-2 border-slate-200 rounded-xl font-bold text-slate-700 outline-none disabled:opacity-50 cursor-pointer',
                                          attributes: !isSelected ? {'disabled': 'true'} : {},
                                          events: {
                                            'change': (e) => setState(
                                              () => config['count'] = int.parse((e.target as dynamic).value),
                                            ),
                                          },
                                          [
                                            for (int i = 1; i <= maxCount; i++)
                                              option(
                                                attributes: config['count'] == i
                                                    ? {'selected': 'true', 'value': i.toString()}
                                                    : {'value': i.toString()},
                                                [text('$i')],
                                              ),
                                          ],
                                        ),
                                      ]),
                                      td(classes: 'p-5', [
                                        input(
                                          type: InputType.number,
                                          classes:
                                              'w-full text-center px-3 py-2 bg-white border-2 border-slate-200 rounded-xl font-bold text-slate-700 outline-none disabled:opacity-50',
                                          attributes: {'min': '0.5', 'step': '0.5', 'value': config['mark'].toString()},
                                          events: {
                                            'input': (e) {
                                              final val = double.tryParse((e.target as dynamic).value);
                                              if (val != null) setState(() => config['mark'] = val);
                                            },
                                          },
                                        ),
                                      ]),
                                      td(classes: 'p-5 text-right font-black text-xl text-amber-600', [
                                        text(
                                          isSelected
                                              ? ((config['count'] as num) * (config['mark'] as num))
                                                    .toStringAsFixed(1)
                                                    .replaceAll('.0', '')
                                              : '0',
                                        ),
                                      ]),
                                    ],
                                  );
                                },
                              ),
                          ]),
                        ]),

                        div(classes: 'md:hidden p-3 sm:p-4 space-y-3 bg-slate-50', [
                          for (var type in availableQuestionsByType.keys)
                            Builder(
                              builder: (context) {
                                final config = _autoConfig[type]!;
                                final isSelected = config['selected'] as bool;
                                final maxCount = availableQuestionsByType[type]['total'] as int;

                                return div(
                                  classes:
                                      'bg-white p-3.5 sm:p-4 rounded-xl border-2 ${isSelected ? "border-amber-300 shadow-sm" : "border-slate-200"}',
                                  [
                                    div(classes: 'flex items-center justify-between gap-2 mb-3', [
                                      div(classes: 'flex items-center gap-2.5 min-w-0', [
                                        input(
                                          type: InputType.checkbox,
                                          classes: 'w-5 h-5 accent-amber-500 cursor-pointer rounded shrink-0',
                                          attributes: isSelected ? {'checked': 'true'} : {},
                                          events: {
                                            'change': (e) =>
                                                setState(() => config['selected'] = (e.target as dynamic).checked),
                                          },
                                        ),
                                        span(classes: 'font-bold text-slate-700 text-sm sm:text-base truncate', [
                                          text(type),
                                        ]),
                                      ]),
                                      span(
                                        classes:
                                            'px-2 py-0.5 bg-slate-100 text-slate-500 rounded-lg text-[11px] font-black shrink-0',
                                        [text('$maxCount avail')],
                                      ),
                                    ]),
                                    div(classes: 'grid grid-cols-2 gap-3', [
                                      div([
                                        p(classes: 'text-[10px] font-black text-slate-400 uppercase mb-1', [
                                          text('Quantity'),
                                        ]),
                                        select(
                                          classes:
                                              'w-full px-3 py-2 text-sm bg-slate-50 border-2 border-slate-200 rounded-xl font-bold text-slate-700 outline-none disabled:opacity-50 cursor-pointer',
                                          attributes: !isSelected ? {'disabled': 'true'} : {},
                                          events: {
                                            'change': (e) => setState(
                                              () => config['count'] = int.parse((e.target as dynamic).value),
                                            ),
                                          },
                                          [
                                            for (int i = 1; i <= maxCount; i++)
                                              option(
                                                attributes: config['count'] == i
                                                    ? {'selected': 'true', 'value': i.toString()}
                                                    : {'value': i.toString()},
                                                [text('$i')],
                                              ),
                                          ],
                                        ),
                                      ]),
                                      div([
                                        p(classes: 'text-[10px] font-black text-slate-400 uppercase mb-1', [
                                          text('Marks/Q'),
                                        ]),
                                        input(
                                          type: InputType.number,
                                          classes:
                                              'w-full text-center px-3 py-2 text-sm bg-slate-50 border-2 border-slate-200 rounded-xl font-bold text-slate-700 outline-none disabled:opacity-50',
                                          attributes: {'min': '0.5', 'step': '0.5', 'value': config['mark'].toString()},
                                          events: {
                                            'input': (e) {
                                              final val = double.tryParse((e.target as dynamic).value);
                                              if (val != null) setState(() => config['mark'] = val);
                                            },
                                          },
                                        ),
                                      ]),
                                    ]),
                                  ],
                                );
                              },
                            ),
                        ]),

                        div(classes: 'bg-slate-800 p-4 sm:p-5 md:px-8 flex justify-between items-center', [
                          span(
                            classes:
                                'text-xs sm:text-sm md:text-base font-black text-slate-400 uppercase tracking-widest',
                            [
                              text('Total Paper Marks'),
                            ],
                          ),
                          span(classes: 'text-2xl sm:text-3xl md:text-4xl font-black text-amber-400', [
                            text(calculatedAutoTotal.toStringAsFixed(1).replaceAll('.0', '')),
                          ]),
                        ]),
                      ],
                    ),
                  ]),
                ]),
              ]),

            if (_appScreen == 'PREVIEW')
              div(classes: 'max-w-4xl mx-auto animate-fade-in-up', [
                div(
                  classes:
                      'print:hidden flex flex-col md:flex-row justify-between items-stretch md:items-center gap-3.5 md:gap-6 mb-5 md:mb-8',
                  [
                    button(
                      type: ButtonType.button,
                      classes:
                          'flex items-center gap-1.5 md:gap-2 text-sm md:text-base font-black text-indigo-500 hover:text-indigo-700 transition-colors self-start md:self-center cursor-pointer',
                      events: {
                        'click': (e) =>
                            setState(() => _appScreen = _appMode == 'auto' ? 'AUTO_CONFIG' : 'PAPER_CONFIG'),
                      },
                      [text('← Edit Settings')],
                    ),

                    div(
                      classes:
                          'flex p-1.5 md:p-2 bg-white rounded-2xl shadow-xs border border-slate-200 w-full md:w-auto',
                      [
                        button(
                          type: ButtonType.button,
                          classes:
                              'flex-1 md:flex-none justify-center px-4 md:px-6 py-2 md:py-2.5 text-xs sm:text-sm md:text-base rounded-xl font-black transition-all cursor-pointer ${_previewMode == 'student' ? "bg-indigo-600 text-white shadow-md" : "text-slate-500 hover:bg-slate-50"}',
                          events: {'click': (e) => setState(() => _previewMode = 'student')},
                          [text('🧑‍🎓 Student Paper')],
                        ),
                        button(
                          type: ButtonType.button,
                          classes:
                              'flex-1 md:flex-none justify-center px-4 md:px-6 py-2 md:py-2.5 text-xs sm:text-sm md:text-base rounded-xl font-black transition-all cursor-pointer ${_previewMode == 'teacher' ? "bg-emerald-500 text-white shadow-md" : "text-slate-500 hover:bg-slate-50"}',
                          events: {'click': (e) => setState(() => _previewMode = 'teacher')},
                          [text('👩‍🏫 Teacher Key')],
                        ),
                      ],
                    ),
                  ],
                ),

                div(
                  id: 'paper-content-wrapper',
                  classes:
                      'bg-white rounded-2xl md:rounded-[2rem] p-4 sm:p-6 md:p-16 shadow-[0_20px_50px_rgba(0,0,0,0.08)] border border-slate-200 print:rounded-none print:shadow-none print:border-none print:p-0 relative overflow-x-auto',
                  [
                    div(
                      classes:
                          'print:hidden hidden md:flex absolute -top-4 left-1/2 -translate-x-1/2 w-32 h-6 bg-slate-200 rounded-t-xl justify-center items-center shadow-inner border border-slate-300',
                      [
                        div(classes: 'w-16 h-2 rounded-full bg-slate-400', []),
                      ],
                    ),

                    div(id: 'paper-content', classes: 'text-black print:text-black text-xs sm:text-sm md:text-base', [
                      table(
                        attributes: {
                          'width': '100%',
                          'cellpadding': '0',
                          'cellspacing': '0',
                          'style': 'margin-bottom: 20px; border-bottom: 2px solid black; padding-bottom: 15px;',
                        },
                        [
                          tbody([
                            tr([
                              td(attributes: {'width': '40px', 'valign': 'top'}, []),
                              td(
                                attributes: {'align': 'center', 'valign': 'middle'},
                                [
                                  h1(
                                    attributes: {
                                      'style':
                                          'font-size: 20px; font-weight: 900; text-transform: uppercase; margin: 0 0 5px 0;',
                                    },
                                    [text(_testDetails['schoolName']!)],
                                  ),
                                  h2(
                                    attributes: {'style': 'font-size: 16px; font-weight: 700; margin: 0;'},
                                    [text(_testDetails['testName']!)],
                                  ),
                                ],
                              ),
                              td(attributes: {'width': '40px'}, []),
                            ]),
                            tr([
                              td(
                                attributes: {'colspan': '3', 'style': 'padding-top: 15px;'},
                                [
                                  table(
                                    attributes: {'width': '100%'},
                                    [
                                      tbody([
                                        tr([
                                          td(
                                            attributes: {'style': 'font-weight: bold;'},
                                            [
                                              text('Class: ${tgData?['PR_CLASS'] ?? ""}'),
                                            ],
                                          ),
                                          td(
                                            attributes: {'align': 'right', 'style': 'font-weight: bold;'},
                                            [
                                              text('Time: ${_testDetails['duration']}'),
                                            ],
                                          ),
                                        ]),
                                        tr([
                                          td(
                                            attributes: {'style': 'font-weight: bold; padding-top: 5px;'},
                                            [
                                              text('Subject: ${tgData?['PR_SUBJECT'] ?? ""}'),
                                            ],
                                          ),
                                          td(
                                            attributes: {
                                              'align': 'right',
                                              'style': 'font-weight: bold; padding-top: 5px;',
                                            },
                                            [
                                              Builder(
                                                builder: (context) {
                                                  double m = 0;
                                                  for (var q in _selectedQuestions) {
                                                    m += _typeMarks[q['questionType']] ?? 1.0;
                                                  }
                                                  return text(
                                                    'Max Marks: ${_testDetails['fullMarks']!.isNotEmpty ? _testDetails['fullMarks'] : m.toStringAsFixed(1).replaceAll('.0', '')}',
                                                  );
                                                },
                                              ),
                                            ],
                                          ),
                                        ]),
                                        tr([
                                          td(
                                            attributes: {'style': 'padding-top: 10px;'},
                                            [
                                              text('Student Name: ________________'),
                                            ],
                                          ),
                                          td(
                                            attributes: {'align': 'right', 'style': 'padding-top: 10px;'},
                                            [
                                              text('Obtained Marks: ______'),
                                            ],
                                          ),
                                        ]),
                                      ]),
                                    ],
                                  ),
                                ],
                              ),
                            ]),
                          ]),
                        ],
                      ),

                      Builder(
                        builder: (context) {
                          final Map<String, List> grouped = {};
                          for (var q in _selectedQuestions) {
                            final type = q['questionType'] as String;
                            if (!grouped.containsKey(type)) grouped[type] = [];
                            grouped[type]!.add(q);
                          }

                          return div([
                            for (var entry in grouped.entries)
                              div(
                                attributes: {'style': 'margin-bottom: 25px;'},
                                [
                                  h3(
                                    attributes: {
                                      'style':
                                          'font-size: 15px; font-weight: bold; text-decoration: underline; margin-bottom: 12px; text-transform: uppercase;',
                                    },
                                    [
                                      text(entry.key),
                                    ],
                                  ),

                                  table(
                                    attributes: {'width': '100%', 'cellpadding': '4'},
                                    [
                                      tbody([
                                        for (int i = 0; i < entry.value.length; i++)
                                          Builder(
                                            builder: (context) {
                                              final qData = entry.value[i];
                                              final q = qData['question'];
                                              final isMatch = entry.key.toLowerCase().contains('match');

                                              if (isMatch) {
                                                return tr([
                                                  td(
                                                    attributes: {
                                                      'valign': 'top',
                                                      'width': '26px',
                                                      'style': 'font-weight: bold;',
                                                    },
                                                    [text('${i + 1}.')],
                                                  ),
                                                  td(
                                                    attributes: {'valign': 'top'},
                                                    [
                                                      table(
                                                        attributes: {'width': '100%'},
                                                        [
                                                          tbody([
                                                            tr([
                                                              td(
                                                                attributes: {
                                                                  'width': '50%',
                                                                  'style': 'padding-right: 10px;',
                                                                },
                                                                [
                                                                  _renderRichText(
                                                                    q['Title'],
                                                                    questionObj: q,
                                                                    forPrint: true,
                                                                  ),
                                                                ],
                                                              ),
                                                              td(
                                                                attributes: {'width': '50%'},
                                                                [
                                                                  span(
                                                                    attributes: {
                                                                      'style': 'font-weight: bold; margin-right: 5px;',
                                                                    },
                                                                    [text('(${String.fromCharCode(97 + i)})')],
                                                                  ),
                                                                  _renderRichText(
                                                                    q['Answer'],
                                                                    questionObj: q,
                                                                    isAnswer: true,
                                                                    forPrint: true,
                                                                  ),
                                                                ],
                                                              ),
                                                            ]),
                                                          ]),
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                                  td(
                                                    attributes: {
                                                      'valign': 'top',
                                                      'align': 'right',
                                                      'width': '44px',
                                                      'style': 'font-weight: bold;',
                                                    },
                                                    [
                                                      text('[${_typeMarks[entry.key]}]'),
                                                    ],
                                                  ),
                                                ]);
                                              }

                                              return tr([
                                                td(
                                                  attributes: {
                                                    'valign': 'top',
                                                    'width': '26px',
                                                    'style': 'font-weight: bold;',
                                                  },
                                                  [text('${i + 1}.')],
                                                ),
                                                td(
                                                  attributes: {'valign': 'top'},
                                                  [
                                                    div(
                                                      attributes: {'style': 'margin-bottom: 8px;'},
                                                      [
                                                        _renderRichText(q['Title'], questionObj: q, forPrint: true),
                                                      ],
                                                    ),

                                                    if (q['Option'] != null && q['Option'].toString().contains('|'))
                                                      div(
                                                        attributes: {
                                                          'style': 'margin-left: 10px; margin-bottom: 10px;',
                                                        },
                                                        [
                                                          for (
                                                            int optIdx = 0;
                                                            optIdx < q['Option'].toString().split('|').length;
                                                            optIdx++
                                                          )
                                                            div(
                                                              attributes: {'style': 'margin-bottom: 4px;'},
                                                              [
                                                                span(
                                                                  attributes: {
                                                                    'style': 'font-weight: bold; margin-right: 6px;',
                                                                  },
                                                                  [text('${String.fromCharCode(65 + optIdx)}.')],
                                                                ),
                                                                span([
                                                                  text(
                                                                    q['Option']
                                                                        .toString()
                                                                        .split('|')[optIdx]
                                                                        .trim()
                                                                        .replaceFirst(
                                                                          RegExp(r'^[a-dA-D][\.\)]\s*'),
                                                                          '',
                                                                        ),
                                                                  ),
                                                                ]),
                                                              ],
                                                            ),
                                                        ],
                                                      ),

                                                    if (_previewMode == 'teacher' &&
                                                        q['Answer'] != null &&
                                                        q['Answer'] != 'Not Available')
                                                      div(
                                                        attributes: {
                                                          'style':
                                                              'margin-top: 10px; padding: 8px; background-color: #f0fdf4; border-left: 3px solid #22c55e;',
                                                        },
                                                        [
                                                          strong([text('Answer: ')]),
                                                          _renderRichText(
                                                            q['Answer'],
                                                            questionObj: q,
                                                            isAnswer: true,
                                                            forPrint: true,
                                                          ),
                                                        ],
                                                      ),
                                                  ],
                                                ),
                                                td(
                                                  attributes: {
                                                    'valign': 'top',
                                                    'align': 'right',
                                                    'width': '44px',
                                                    'style': 'font-weight: bold;',
                                                  },
                                                  [
                                                    text('[${_typeMarks[entry.key]}]'),
                                                  ],
                                                ),
                                              ]);
                                            },
                                          ),
                                      ]),
                                    ],
                                  ),
                                ],
                              ),
                          ]);
                        },
                      ),
                    ]),
                  ],
                ),
              ]),
          ],
        ),
      ],
    );
  }
}
