import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_riverpod/jaspr_riverpod.dart';
import '../state/lesson_plan_provider.dart';
import '../utils/server_storage.dart' if (dart.library.html) '../utils/web_storage.dart';
import '../utils/server_navigation.dart' if (dart.library.html) '../utils/web_navigation.dart';

@client
class LessonPlanPage extends StatefulComponent {
  final String? bookId;
  final String? chapterId;

  const LessonPlanPage({super.key, this.bookId, this.chapterId});

  @override
  State<LessonPlanPage> createState() => _LessonPlanPageState();
}

class _LessonPlanPageState extends State<LessonPlanPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      context.read(lessonPlanProvider.notifier).generateLessonPlan(component.bookId ?? '', component.chapterId ?? '');
    });
  }

  Map<String, String> parseLessonPlan(String text) {
    RegExp titleReg = RegExp(r'\*\*Title:\*\*\s*([^\n\r]+)', caseSensitive: false);
    String? title = titleReg.firstMatch(text)?.group(1)?.trim();

    if (title == null || title.isEmpty) {
      RegExp altTitleReg = RegExp(r'###\s*Lesson\s*Plan:\s*([^\n\r]+)', caseSensitive: false);
      title = altTitleReg.firstMatch(text)?.group(1)?.trim() ?? "-";
    }

    RegExp gradeReg = RegExp(r'\*\*Grade:\*\*\s*([^\n\r]+)', caseSensitive: false);
    String grade = gradeReg.firstMatch(text)?.group(1)?.trim() ?? "-";

    RegExp subjectReg = RegExp(r'\*\*Subject:\*\*\s*([^\n\r]+)', caseSensitive: false);
    String subject = subjectReg.firstMatch(text)?.group(1)?.trim() ?? "-";

    RegExp topicReg = RegExp(r'\*\*Topic:\*\*\s*([^\n\r]+)', caseSensitive: false);
    String topic = topicReg.firstMatch(text)?.group(1)?.trim() ?? title;

    RegExp durationReg = RegExp(r'\*\*Duration:\*\*\s*([^\n\r]+)', caseSensitive: false);
    String duration = durationReg.firstMatch(text)?.group(1)?.trim() ?? "-";

    return {
      "grade": grade,
      "subject": subject,
      "topic": topic,
      "title": title,
      "duration": duration,
    };
  }

  List<Component> _parseInlineBold(String line) {
    final List<Component> spans = [];
    final RegExp boldExp = RegExp(r'\*\*([^*]+)\*\*');
    int lastEnd = 0;

    for (final match in boldExp.allMatches(line)) {
      if (match.start > lastEnd) {
        spans.add(text(line.substring(lastEnd, match.start)));
      }
      spans.add(
        strong(classes: 'font-extrabold text-slate-900', [
          text(match.group(1) ?? ''),
        ]),
      );
      lastEnd = match.end;
    }

    if (lastEnd < line.length) {
      spans.add(text(line.substring(lastEnd)));
    }

    return spans.isEmpty ? [text(line)] : spans;
  }

  List<Component> buildContentList(String contentText) {
    List<Component> elements = [];
    final lines = contentText.split('\n');

    for (var i = 0; i < lines.length; i++) {
      final t = lines[i].trim();

      if (t == '---' || t == '***') {
        elements.add(hr(classes: 'my-4 md:my-6 border-t-2 border-dashed border-slate-200'));
        continue;
      }

      if (t.startsWith("####")) {
        final cleanText = t.replaceFirst(RegExp(r'^####\s*'), '').replaceAll('**', '');
        elements.add(
          h4(
            classes:
                'text-[15px] md:text-lg font-extrabold text-indigo-600 mt-5 md:mt-6 mb-2 flex items-start md:items-center gap-2',
            [
              span(classes: 'w-2 h-2 rounded-full bg-indigo-500 inline-block mt-2 md:mt-0 shrink-0', []),
              span(classes: 'flex-1 leading-snug', [text(cleanText)]),
            ],
          ),
        );
      } else if (t.startsWith("###")) {
        final cleanText = t.replaceFirst(RegExp(r'^###\s*'), '').replaceAll('**', '');
        elements.add(
          div(
            classes:
                'mt-6 md:mt-8 mb-3 md:mb-4 border-l-4 border-blue-600 bg-blue-50/70 px-3.5 py-2 md:px-4 md:py-2.5 rounded-r-xl md:rounded-r-2xl',
            [
              h3(classes: 'text-base md:text-xl font-black text-slate-800 tracking-tight leading-snug', [
                text(cleanText),
              ]),
            ],
          ),
        );
      } else if (t.startsWith("##")) {
        final cleanText = t.replaceFirst(RegExp(r'^##\s*'), '').replaceAll('**', '');
        elements.add(
          h2(
            classes:
                'text-lg md:text-2xl font-black text-slate-900 mt-6 md:mt-8 mb-2.5 md:mb-3 pb-2 border-b-2 border-slate-100 leading-snug',
            [
              text(cleanText),
            ],
          ),
        );
      } else if (t.isEmpty) {
        elements.add(div(classes: 'h-1.5 md:h-2', []));
      } else if (t.startsWith("-") || t.startsWith("* ")) {
        final bulletContent = t.replaceFirst(RegExp(r'^[-*]\s*'), '').trim();
        elements.add(
          div(
            classes:
                'flex items-start gap-2.5 md:gap-3 pl-1 md:pl-2 py-1 text-sm md:text-base font-medium text-slate-700 leading-relaxed',
            [
              span(classes: 'text-blue-600 font-black mt-0.5 select-none', [text('•')]),
              div(classes: 'flex-1 break-words', _parseInlineBold(bulletContent)),
            ],
          ),
        );
      } else if (RegExp(r'^\d+\.\s').hasMatch(t)) {
        final match = RegExp(r'^(\d+\.)\s*(.*)').firstMatch(t);
        final numStr = match?.group(1) ?? '1.';
        final restStr = match?.group(2) ?? t;
        elements.add(
          div(
            classes:
                'flex items-start gap-2.5 md:gap-3 pl-1 md:pl-2 py-1.5 text-sm md:text-base font-medium text-slate-700 leading-relaxed',
            [
              span(classes: 'px-2 py-0.5 bg-indigo-50 text-indigo-700 rounded-md text-xs font-black mt-0.5 shrink-0', [
                text(numStr),
              ]),
              div(classes: 'flex-1 break-words', _parseInlineBold(restStr)),
            ],
          ),
        );
      } else {
        elements.add(
          p(
            classes: 'text-sm md:text-base font-medium text-slate-700 leading-relaxed py-0.5 break-words',
            _parseInlineBold(t),
          ),
        );
      }
    }
    return elements;
  }

  @override
  Component build(BuildContext context) {
    final state = context.watch(lessonPlanProvider);

    if (state.isLoading) {
      return div(classes: 'flex h-screen items-center justify-center bg-slate-50 px-4', [
        div(classes: 'flex flex-col items-center gap-5 md:gap-6 text-center', [
          div(classes: 'relative flex h-16 w-16 md:h-20 md:w-20 items-center justify-center', [
            span(classes: 'absolute inline-flex h-full w-full animate-ping rounded-full bg-blue-400 opacity-20', []),
            div(
              classes:
                  'h-12 w-12 md:h-16 md:w-16 animate-spin rounded-full border-[5px] md:border-[6px] border-blue-600 border-t-transparent',
              [],
            ),
          ]),
          p(classes: 'text-base md:text-xl font-black tracking-widest text-blue-700 uppercase', [
            text('Crafting Lesson Plan...'),
          ]),
        ]),
      ]);
    }

    final lessonData = state.lessonContent.isNotEmpty ? parseLessonPlan(state.lessonContent) : null;

    return div(classes: 'min-h-screen bg-slate-50 font-sans print:bg-white', [
      div(
        classes:
            'no-print print:hidden sticky top-0 z-50 mb-5 md:mb-10 shadow-[0_10px_25px_rgba(37,99,235,0.16)] md:shadow-[0_15px_30px_rgba(37,99,235,0.18)] rounded-b-[1.75rem] md:rounded-b-[2.5rem] border-b-4 md:border-b-8 border-white bg-gradient-to-br from-blue-600 via-indigo-600 to-indigo-900 transition-all duration-300',
        [
          div(
            classes:
                'max-w-6xl mx-auto px-4 md:px-10 py-4 md:py-9 flex flex-col md:flex-row items-stretch md:items-center justify-between gap-3.5 md:gap-6',
            [
              div(classes: 'flex items-center gap-3.5 md:gap-5', [
                div(
                  classes:
                      'w-12 h-12 md:w-16 md:h-16 shrink-0 bg-white/20 backdrop-blur-md rounded-xl md:rounded-2xl flex items-center justify-center border border-white/30 shadow-inner',
                  [
                    img(
                      src: '/images/DigiGyan.png',
                      alt: 'Logo',
                      classes: 'w-10 h-10 sm:w-12 sm:h-12 md:w-16 md:h-16 object-contain bg-white rounded-xl md:rounded-2xl p-1.5 shadow-md shrink-0',
                    ),
                  ],
                ),
                div(classes: 'min-w-0 flex-1', [
                  h1(classes: 'text-xl md:text-3xl font-black text-white tracking-tight drop-shadow-md truncate', [
                    text('Lesson Plan'),
                  ]),
                  p(
                    classes:
                        'text-blue-100 font-bold mt-0.5 md:mt-1 tracking-wide text-xs md:text-base line-clamp-1 md:line-clamp-none',
                    [
                      text('AI Generated Structured Teaching Guide'),
                    ],
                  ),
                ]),
              ]),

              div(classes: 'flex items-center gap-2.5 md:gap-3 w-full md:w-auto', [
                button(
                  type: ButtonType.button,
                  events: events(onClick: () => printPage()),
                  classes:
                      'flex-1 md:flex-none px-4 py-2.5 md:px-6 md:py-3.5 bg-amber-400 hover:bg-amber-300 active:scale-95 text-slate-900 rounded-xl md:rounded-2xl text-sm md:text-base font-black shadow-md md:shadow-lg transition-all md:hover:-translate-y-0.5 cursor-pointer flex items-center justify-center gap-1.5 md:gap-2 whitespace-nowrap',
                  [
                    span([text('🖨️')]),
                    text('Print Plan'),
                  ],
                ),
                button(
                  type: ButtonType.button,
                  events: events(onClick: () => redirectTo('/ai?bookid=${component.bookId ?? ""}')),
                  classes:
                      'flex-1 md:flex-none px-4 py-2.5 md:px-6 md:py-3.5 bg-white/15 hover:bg-white/25 active:scale-95 border border-white/30 text-white rounded-xl md:rounded-2xl text-sm md:text-base font-black transition-all backdrop-blur-sm cursor-pointer text-center whitespace-nowrap',
                  [text('← Back')],
                ),
              ]),
            ],
          ),
        ],
      ),

      div(classes: 'max-w-6xl mx-auto px-3.5 sm:px-6 md:px-8 pb-12 md:pb-20 print:p-0 print:max-w-none', [
        if (state.lessonContent.isNotEmpty) ...[
          div(
            classes:
                'grid grid-cols-2 lg:grid-cols-4 gap-3 md:gap-6 mb-5 md:mb-8 print:grid-cols-4 print:gap-2 print:mb-6',
            [
              div(
                classes:
                    'bg-white rounded-2xl md:rounded-[2rem] p-3.5 md:p-6 border border-slate-100 shadow-[0_8px_20px_rgba(0,0,0,0.03)] md:shadow-[0_10px_30px_rgba(0,0,0,0.03)] flex items-center gap-2.5 md:gap-4 transition-transform md:hover:-translate-y-1 print:border-slate-300 print:shadow-none print:rounded-xl print:p-3',
                [
                  div(
                    classes:
                        'w-10 h-10 md:w-12 md:h-12 bg-blue-50 text-blue-600 rounded-xl md:rounded-2xl flex items-center justify-center text-lg md:text-2xl shrink-0 no-print',
                    [
                      text('🎓'),
                    ],
                  ),
                  div(classes: 'min-w-0 flex-1', [
                    p(
                      classes:
                          'text-slate-400 text-[10px] md:text-xs font-black uppercase tracking-wider md:tracking-widest mb-0.5',
                      [text('Grade')],
                    ),
                    p(classes: 'text-sm md:text-lg font-black text-slate-800 truncate', [
                      text(lessonData?['grade'] ?? '-'),
                    ]),
                  ]),
                ],
              ),

              div(
                classes:
                    'bg-white rounded-2xl md:rounded-[2rem] p-3.5 md:p-6 border border-slate-100 shadow-[0_8px_20px_rgba(0,0,0,0.03)] md:shadow-[0_10px_30px_rgba(0,0,0,0.03)] flex items-center gap-2.5 md:gap-4 transition-transform md:hover:-translate-y-1 print:border-slate-300 print:shadow-none print:rounded-xl print:p-3',
                [
                  div(
                    classes:
                        'w-10 h-10 md:w-12 md:h-12 bg-indigo-50 text-indigo-600 rounded-xl md:rounded-2xl flex items-center justify-center text-lg md:text-2xl shrink-0 no-print',
                    [
                      text('📚'),
                    ],
                  ),
                  div(classes: 'min-w-0 flex-1', [
                    p(
                      classes:
                          'text-slate-400 text-[10px] md:text-xs font-black uppercase tracking-wider md:tracking-widest mb-0.5',
                      [text('Subject')],
                    ),
                    p(classes: 'text-sm md:text-lg font-black text-slate-800 truncate', [
                      text(lessonData?['subject'] ?? '-'),
                    ]),
                  ]),
                ],
              ),

              div(
                classes:
                    'bg-white rounded-2xl md:rounded-[2rem] p-3.5 md:p-6 border border-slate-100 shadow-[0_8px_20px_rgba(0,0,0,0.03)] md:shadow-[0_10px_30px_rgba(0,0,0,0.03)] flex items-center gap-2.5 md:gap-4 transition-transform md:hover:-translate-y-1 print:border-slate-300 print:shadow-none print:rounded-xl print:p-3',
                [
                  div(
                    classes:
                        'w-10 h-10 md:w-12 md:h-12 bg-emerald-50 text-emerald-600 rounded-xl md:rounded-2xl flex items-center justify-center text-lg md:text-2xl shrink-0 no-print',
                    [
                      text('🎯'),
                    ],
                  ),
                  div(classes: 'min-w-0 flex-1', [
                    p(
                      classes:
                          'text-slate-400 text-[10px] md:text-xs font-black uppercase tracking-wider md:tracking-widest mb-0.5',
                      [text('Topic')],
                    ),
                    p(classes: 'text-sm md:text-lg font-black text-slate-800 truncate', [
                      text(lessonData?['topic'] ?? '-'),
                    ]),
                  ]),
                ],
              ),

              div(
                classes:
                    'bg-white rounded-2xl md:rounded-[2rem] p-3.5 md:p-6 border border-slate-100 shadow-[0_8px_20px_rgba(0,0,0,0.03)] md:shadow-[0_10px_30px_rgba(0,0,0,0.03)] flex items-center gap-2.5 md:gap-4 transition-transform md:hover:-translate-y-1 print:border-slate-300 print:shadow-none print:rounded-xl print:p-3',
                [
                  div(
                    classes:
                        'w-10 h-10 md:w-12 md:h-12 bg-amber-50 text-amber-600 rounded-xl md:rounded-2xl flex items-center justify-center text-lg md:text-2xl shrink-0 no-print',
                    [
                      text('⏱️'),
                    ],
                  ),
                  div(classes: 'min-w-0 flex-1', [
                    p(
                      classes:
                          'text-slate-400 text-[10px] md:text-xs font-black uppercase tracking-wider md:tracking-widest mb-0.5',
                      [text('Duration')],
                    ),
                    p(classes: 'text-sm md:text-lg font-black text-slate-800 truncate', [
                      text(lessonData?['duration'] ?? '-'),
                    ]),
                  ]),
                ],
              ),
            ],
          ),

          div(
            classes:
                'bg-white rounded-3xl md:rounded-[2.5rem] border border-slate-200 shadow-[0_15px_35px_rgba(0,0,0,0.04)] md:shadow-[0_20px_50px_rgba(0,0,0,0.05)] overflow-hidden print:border-none print:shadow-none print:rounded-none',
            [
              div(
                classes:
                    'px-4 py-4 sm:px-6 md:px-8 md:py-6 border-b-2 border-dashed border-slate-100 bg-slate-50/60 flex flex-col sm:flex-row items-start sm:items-center justify-between gap-2.5 no-print',
                [
                  div(classes: 'flex items-center gap-2.5 md:gap-3 min-w-0', [
                    span(classes: 'text-xl md:text-2xl shrink-0', [text('📋')]),
                    h2(
                      classes:
                          'text-base sm:text-lg md:text-2xl font-black text-slate-800 tracking-wide leading-snug break-words',
                      [
                        text(lessonData?['title'] != '-' ? lessonData!['title']! : 'Generated Lesson Plan'),
                      ],
                    ),
                  ]),
                  span(
                    classes:
                        'px-3 py-1 md:px-4 md:py-1.5 rounded-full bg-blue-50 text-blue-700 text-[10px] md:text-xs font-black uppercase tracking-wider border border-blue-100 shrink-0 self-start sm:self-auto',
                    [
                      text('Ready to Teach'),
                    ],
                  ),
                ],
              ),

              div(
                classes: 'p-4 sm:p-6 md:p-12 space-y-1.5 md:space-y-2 print:p-2',
                buildContentList(state.lessonContent),
              ),
            ],
          ),
        ] else
          div(
            classes:
                'bg-white rounded-3xl md:rounded-[2.5rem] border border-slate-200 shadow-xl p-6 sm:p-10 md:p-16 text-center max-w-lg mx-auto mt-4 md:mt-12',
            [
              div(
                classes:
                    'w-20 h-20 md:w-24 md:h-24 bg-blue-50 rounded-full flex items-center justify-center mx-auto mb-5 md:mb-6 text-4xl md:text-5xl',
                [
                  text('📘'),
                ],
              ),
              h3(classes: 'text-xl md:text-2xl font-black text-slate-800 mb-2', [text('No Lesson Plan Found')]),
              p(classes: 'text-sm md:text-base text-slate-500 font-medium mb-6 md:mb-8 leading-relaxed px-2', [
                text('We couldn\'t find a generated lesson plan for this chapter.'),
              ]),
              button(
                type: ButtonType.button,
                events: events(onClick: () => redirectTo('/ai?bookid=${component.bookId ?? ""}')),
                classes:
                    'w-full sm:w-auto px-6 py-3.5 md:px-8 md:py-4 bg-blue-600 hover:bg-blue-700 active:scale-95 text-white rounded-xl md:rounded-2xl text-sm md:text-base font-black shadow-lg shadow-blue-600/20 transition-all cursor-pointer whitespace-nowrap',
                [text('← Go Back & Generate')],
              ),
            ],
          ),
      ]),
    ]);
  }
}
