import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_riverpod/jaspr_riverpod.dart';
import '../utils/html_stub.dart' if (dart.library.html) '../utils/html_web.dart' as html;
import '../state/answer_key_provider.dart';
import '../utils/server_storage.dart' if (dart.library.html) '../utils/web_storage.dart';
import '../utils/server_navigation.dart' if (dart.library.html) '../utils/web_navigation.dart';

@client
class AnswerKeyPage extends StatefulComponent {
  final String? bookId;
  final String? chapterId;

  const AnswerKeyPage({super.key, this.bookId, this.chapterId});

  @override
  State<AnswerKeyPage> createState() => _AnswerKeyPageState();
}

class _AnswerKeyPageState extends State<AnswerKeyPage> {
  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      Future.microtask(() {
        context.read(answerKeyProvider.notifier).generateAnswerKey(component.bookId ?? '', component.chapterId ?? '');
      });
    }
  }

  void _printAnswerKey() {
    if (kIsWeb) {
      html.window.print();
    }
  }

  List<Component> parseMarkdown(String rawText) {
    List<Component> elements = [];
    final lines = rawText.split('\n');

    for (var line in lines) {
      final t = line.trim();
      if (t.isEmpty || t == "---") continue;

      if (t.startsWith("**") && t.endsWith("**")) {
        elements.add(
          div(classes: 'mt-6 md:mt-10 mb-3.5 md:mb-6 flex items-center gap-2.5 md:gap-4 break-inside-avoid print:mt-6', [
            div(classes: 'h-6 md:h-8 w-1.5 md:w-2 bg-emerald-500 rounded-full shrink-0 print:bg-black', []),
            h3(
              classes:
              'text-base sm:text-lg md:text-2xl font-black text-slate-800 tracking-tight uppercase print:text-[16px]',
              [
                text(t.replaceAll('**', '')),
              ],
            ),
          ]),
        );
      } else if (t.contains("✓") || t.contains("✔")) {
        elements.add(
          div(
            classes:
            'w-full mb-2.5 md:mb-3 flex items-start gap-2.5 md:gap-3 bg-emerald-50 border-2 border-emerald-100 rounded-xl md:rounded-2xl px-3.5 py-3 md:px-5 md:py-4 break-inside-avoid print:border-black print:bg-transparent print:rounded-none print:px-0 print:py-1 print:border-0',
            [
              span(
                classes:
                'flex items-center justify-center w-5 h-5 md:w-6 md:h-6 rounded-full bg-emerald-500 text-white font-black text-[10px] md:text-xs shrink-0 mt-0.5 md:mt-0 print:hidden',
                [text('✓')],
              ),
              span(classes: 'hidden print:inline font-bold text-black', [text('[✓]')]),
              p(
                classes:
                'text-xs sm:text-sm md:text-[15px] font-bold text-emerald-800 pt-0.5 break-words flex-1 min-w-0 print:text-black',
                [
                  text(t.replaceAll('✓', '').replaceAll('✔', '').trim()),
                ],
              ),
            ],
          ),
        );
      } else if (t.contains("✗") || t.contains("✘")) {
        elements.add(
          div(
            classes:
            'w-full mb-2.5 md:mb-3 flex items-start gap-2.5 md:gap-3 bg-rose-50 border-2 border-rose-100 rounded-xl md:rounded-2xl px-3.5 py-3 md:px-5 md:py-4 break-inside-avoid print:border-black print:bg-transparent print:rounded-none print:px-0 print:py-1 print:border-0',
            [
              span(
                classes:
                'flex items-center justify-center w-5 h-5 md:w-6 md:h-6 rounded-full bg-rose-500 text-white font-black text-[10px] md:text-xs shrink-0 mt-0.5 md:mt-0 print:hidden',
                [text('✗')],
              ),
              span(classes: 'hidden print:inline font-bold text-black', [text('[✗]')]),
              p(
                classes:
                'text-xs sm:text-sm md:text-[15px] font-bold text-rose-800 pt-0.5 break-words flex-1 min-w-0 print:text-black',
                [
                  text(t.replaceAll('✗', '').replaceAll('✘', '').trim()),
                ],
              ),
            ],
          ),
        );
      } else if (RegExp(r'^\d+\.').hasMatch(t)) {
        final match = RegExp(r'^(\d+)\.\s*(.*)').firstMatch(t);
        final num = match?.group(1) ?? '';
        final content = match?.group(2) ?? t;

        elements.add(
          div(
            classes:
            'flex items-start gap-3 md:gap-4 mb-2.5 md:mb-3 p-3.5 sm:p-4 md:p-5 bg-white border-2 border-slate-100 rounded-2xl md:rounded-[1.5rem] shadow-xs transition-all hover:border-emerald-200 break-inside-avoid print:border-b print:border-t-0 print:border-l-0 print:border-r-0 print:rounded-none print:shadow-none print:px-0 print:py-2 print:mb-2',
            [
              span(
                classes:
                'flex-shrink-0 flex items-center justify-center w-6 h-6 md:w-8 md:h-8 rounded-full bg-slate-100 text-slate-700 font-black text-xs md:text-sm print:bg-transparent print:text-black print:justify-start print:w-6',
                [text(num)],
              ),
              p(
                classes:
                'text-xs sm:text-sm md:text-[15px] font-bold text-slate-700 leading-relaxed pt-0.5 md:pt-1 break-words flex-1 min-w-0 print:text-black print:font-normal print:pt-0',
                [text(content.replaceAll('**', ''))],
              ),
            ],
          ),
        );
      } else if (t.toLowerCase().contains("sample answer")) {
        elements.add(
          div(
            classes:
            'my-3 md:my-4 flex gap-3 md:gap-4 p-3.5 sm:p-4 md:p-5 bg-indigo-50 border-2 border-dashed border-indigo-200 rounded-2xl md:rounded-[1.5rem] break-inside-avoid print:border-black print:bg-transparent print:rounded-none print:p-2 print:border-solid',
            [
              span(classes: 'text-lg md:text-2xl shrink-0 print:hidden', [text('💡')]),
              div(classes: 'min-w-0 flex-1', [
                h4(
                  classes:
                  'text-[10px] md:text-xs font-black uppercase tracking-widest text-indigo-500 mb-1 print:text-black',
                  [
                    text('Sample Answer'),
                  ],
                ),
                p(
                  classes:
                  'text-xs sm:text-sm md:text-[14px] font-bold text-indigo-900 leading-relaxed break-words print:text-black print:font-normal',
                  [
                    text(t.replaceAll('*', '').replaceAll(RegExp(r'(?i)sample answer:?\s*'), '')),
                  ],
                ),
              ]),
            ],
          ),
        );
      } else if (t.toLowerCase().contains("no answers needed") || t.toLowerCase().contains("no fixed answers")) {
        elements.add(
          div(
            classes:
            'my-3 md:my-4 flex gap-3 md:gap-4 p-3.5 sm:p-4 md:p-5 bg-amber-50 border-2 border-dashed border-amber-300 rounded-2xl md:rounded-[1.5rem] break-inside-avoid print:border-black print:bg-transparent print:rounded-none print:p-2 print:border-solid',
            [
              span(classes: 'text-lg md:text-2xl shrink-0 print:hidden', [text('⚠️')]),
              div(classes: 'min-w-0 flex-1', [
                h4(
                  classes:
                  'text-[10px] md:text-xs font-black uppercase tracking-widest text-amber-600 mb-1 print:text-black',
                  [
                    text('Note'),
                  ],
                ),
                p(
                  classes:
                  'text-xs sm:text-sm md:text-[14px] font-bold text-amber-900 leading-relaxed break-words print:text-black print:font-normal',
                  [
                    text(t.replaceAll('*', '')),
                  ],
                ),
              ]),
            ],
          ),
        );
      } else {
        elements.add(
          p(
            classes:
            'text-xs sm:text-sm md:text-[15px] font-medium text-slate-600 leading-relaxed mb-3 md:mb-4 pl-1.5 md:pl-2 break-words print:text-black print:font-normal',
            [text(t.replaceAll('**', ''))],
          ),
        );
      }
    }
    return elements;
  }

  @override
  Component build(BuildContext context) {
    final state = context.watch(answerKeyProvider);

    if (state.isLoading) {
      return div(classes: 'flex h-screen items-center justify-center bg-slate-50 px-4', [
        div(classes: 'flex flex-col items-center gap-4 md:gap-6', [
          div(classes: 'relative flex h-16 w-16 md:h-20 md:w-20 items-center justify-center', [
            span(classes: 'absolute inline-flex h-full w-full animate-ping rounded-full bg-emerald-400 opacity-20', []),
            div(
              classes:
              'h-12 w-12 md:h-16 md:w-16 animate-spin rounded-full border-[5px] md:border-[6px] border-emerald-500 border-t-transparent',
              [],
            ),
          ]),
          p(classes: 'text-base md:text-xl font-black tracking-widest text-emerald-700 uppercase text-center', [
            text('Solving Paper...'),
          ]),
        ]),
      ]);
    }
    return div(
      classes:
      'h-screen max-h-screen overflow-hidden flex flex-col bg-slate-50 font-sans print:block print:h-auto print:max-h-none print:overflow-visible print:bg-white',
      [
        div(
          classes:
          'print:hidden shrink-0 z-50 shadow-[0_10px_25px_rgba(16,185,129,0.15)] rounded-b-3xl md:rounded-b-[2.5rem] border-b-4 md:border-b-8 border-white bg-gradient-to-br from-emerald-500 via-emerald-600 to-teal-800 transition-all duration-300',
          [
            div(
              classes:
              'max-w-5xl mx-auto px-4 sm:px-6 md:px-10 py-3.5 sm:py-5 md:py-9 flex flex-col md:flex-row items-start md:items-center justify-between gap-3.5 md:gap-6 relative z-20',
              [
                div(classes: 'flex items-center gap-3.5 md:gap-5 min-w-0', [
                  div(
                    classes:
                    'w-11 h-11 sm:w-12 sm:h-12 md:w-16 md:h-16 bg-white/20 backdrop-blur-md rounded-xl md:rounded-2xl flex items-center justify-center border border-white/30 shadow-inner shrink-0',
                    [
                      img(
                        src: '/images/DigiGyan.png',
                        alt: 'Logo',
                        classes: 'w-10 h-10 sm:w-12 sm:h-12 md:w-16 md:h-16 object-contain bg-white rounded-xl md:rounded-2xl p-1.5 shadow-md shrink-0',
                      ),
                    ],
                  ),
                  div(classes: 'min-w-0', [
                    h1(
                      classes:
                      'text-lg sm:text-xl md:text-3xl font-black text-white tracking-tight drop-shadow-md truncate',
                      [
                        text('AI Answer Key'),
                      ],
                    ),
                    p(
                      classes:
                      'text-emerald-100 font-bold text-xs sm:text-sm md:text-base mt-0.5 md:mt-1 tracking-wide truncate',
                      [
                        text('Verified Solutions & Explanations.'),
                      ],
                    ),
                  ]),
                ]),

                div(classes: 'flex items-center gap-2.5 md:gap-3 w-full md:w-auto', [
                  button(
                    type: ButtonType.button,
                    events: {'click': (e) => redirectTo('/ai?bookid=${component.bookId ?? ""}')},
                    classes:
                    'flex-1 md:flex-none px-4 py-2.5 md:px-6 md:py-3 text-xs sm:text-sm md:text-base bg-white/10 hover:bg-white/20 border border-white/30 text-white rounded-xl font-black transition-all backdrop-blur-sm cursor-pointer',
                    [text('← Back')],
                  ),
                  button(
                    type: ButtonType.button,
                    events: {'click': (e) => _printAnswerKey()},
                    classes:
                    'flex-1 md:flex-none px-5 py-2.5 md:px-8 md:py-3 text-xs sm:text-sm md:text-base bg-amber-400 text-teal-900 rounded-xl font-black shadow-lg hover:bg-amber-300 md:hover:-translate-y-1 transition-all flex items-center justify-center gap-1.5 md:gap-2 cursor-pointer',
                    [
                      span(classes: 'text-sm md:text-lg', [text('🖨️')]),
                      text('Print Key'),
                    ],
                  ),
                ]),
              ],
            ),
          ],
        ),

        div(
          classes:
          'flex-1 overflow-y-auto w-full max-w-5xl mx-auto px-3 sm:px-4 md:px-8 pt-4 sm:pt-6 md:pt-10 pb-16 md:pb-20 print:p-0 print:max-w-none print:overflow-visible',
          [
            div(
              classes:
              'bg-white rounded-2xl md:rounded-[2.5rem] shadow-[0_12px_35px_rgba(0,0,0,0.06)] border border-slate-200 overflow-hidden print:shadow-none print:border-none print:rounded-none',
              [
                div(
                  classes:
                  'bg-emerald-50/50 border-b-2 border-dashed border-emerald-100 px-4 py-3.5 sm:px-6 sm:py-5 md:px-8 md:py-6 flex items-center gap-3 md:gap-4 print:bg-transparent print:border-b-2 print:border-black print:border-solid print:px-0',
                  [
                    div(
                      classes:
                      'w-10 h-10 sm:w-12 sm:h-12 md:w-14 md:h-14 rounded-xl md:rounded-2xl bg-emerald-100 flex items-center justify-center text-lg sm:text-xl md:text-2xl shrink-0 print:hidden',
                      [text('🔑')],
                    ),
                    div(classes: 'flex-1 min-w-0', [
                      h2(
                        classes:
                        'text-base sm:text-lg md:text-2xl font-black text-slate-800 tracking-tight truncate print:text-black print:text-[20px] uppercase',
                        [
                          text('Teacher\'s Solution Key'),
                        ],
                      ),
                      div(classes: 'flex justify-between items-center mt-0.5 md:mt-1', [
                        p(classes: 'text-xs sm:text-sm font-bold text-slate-500 print:text-black', [
                          text('Powered by DigiGyan AI'),
                        ]),
                        p(classes: 'hidden print:block text-[14px] font-bold text-slate-500', [
                          text('For Teacher Reference Only'),
                        ]),
                      ]),
                    ]),
                  ],
                ),

                div(classes: 'p-4 sm:p-6 md:p-12 print:p-0 print:pt-6', [
                  if (state.error.isNotEmpty)
                    div(classes: 'text-center py-10 sm:py-14 md:py-20 px-2 animate-fade-in-up print:hidden', [
                      div(
                        classes:
                        'w-16 h-16 md:w-24 md:h-24 bg-red-50 rounded-full flex items-center justify-center mx-auto mb-4 md:mb-6',
                        [
                          span(classes: 'text-3xl md:text-5xl', [text('⚠️')]),
                        ],
                      ),
                      h3(classes: 'text-xl sm:text-2xl md:text-3xl font-black text-slate-800 mb-2 md:mb-3', [
                        text('Oops! Error occurred'),
                      ]),
                      p(classes: 'text-sm sm:text-base md:text-lg font-bold text-red-500 max-w-md mx-auto', [
                        text(state.error),
                      ]),
                    ])
                  else if (state.answerContent.isNotEmpty)
                    div(classes: 'space-y-1.5 md:space-y-2 animate-fade-in-up', parseMarkdown(state.answerContent))
                  else
                    div(classes: 'text-center py-10 sm:py-14 md:py-20 px-2 print:hidden', [
                      div(
                        classes:
                        'w-16 h-16 md:w-24 md:h-24 bg-slate-100 rounded-full flex items-center justify-center mx-auto mb-4 md:mb-6',
                        [
                          span(classes: 'text-3xl md:text-5xl opacity-50', [text('✅')]),
                        ],
                      ),
                      h3(classes: 'text-xl sm:text-2xl md:text-3xl font-black text-slate-800 mb-2 md:mb-3', [
                        text('No Answer Key Found'),
                      ]),
                      p(classes: 'text-sm sm:text-base md:text-lg font-bold text-slate-500', [
                        text('We could not generate the solutions. Please try again.'),
                      ]),
                    ]),
                ]),
              ],
            ),

            div(classes: 'mt-6 md:mt-10 text-center print:hidden', [
              p(classes: 'text-slate-400 font-bold text-xs md:text-sm tracking-wide', [
                text('© DigiGyan AI Teacher Assistant'),
              ]),
            ]),
          ],
        ),
      ],
    );
  }
}