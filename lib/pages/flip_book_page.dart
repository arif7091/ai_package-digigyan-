import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_riverpod/jaspr_riverpod.dart';
import '../state/flip_book_provider.dart';
import '../utils/server_navigation.dart' if (dart.library.html) '../utils/web_navigation.dart';

@client
class FlipBookPage extends StatefulComponent {
  final String? bookId;

  const FlipBookPage({super.key, this.bookId});

  @override
  State<FlipBookPage> createState() => _FlipBookPageState();
}

class _FlipBookPageState extends State<FlipBookPage> {
  int currentPage = 0;
  int sliderPage = 0;
  bool showAllPages = false;
  bool showPageCount = false;
  bool showPageOptions = false;
  bool audioEnabled = true;
  bool _bookInitialized = false;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      Future.microtask(() {
        context.read(flipBookProvider.notifier).loadEbook(component.bookId);
      });
    }
  }

  void _initJsBookIfNeeded(Map<String, dynamic> config) {
    if (_bookInitialized || !kIsWeb) return;
    _bookInitialized = true;

    final totalPages = int.tryParse(config['totalPages']?.toString() ?? '0') ?? 0;
    final pageBaseUrl = (config['ebookPageName']?.toString() ?? '').replaceAll('\\', '/');
    final bookW = int.tryParse(config['bookWidth']?.toString() ?? '1905') ?? 1905;
    final bookH = int.tryParse(config['bookHeight']?.toString() ?? '2367') ?? 2367;

    Future.delayed(const Duration(milliseconds: 150), () {
      initFlipBookJs(pageBaseUrl, totalPages, bookW, bookH, (newPageIndex) {
        if (mounted) {
          setState(() {
            currentPage = newPageIndex;
            sliderPage = newPageIndex;
          });
        }
      });
    });
  }

  Component _svgIcon(List<Component> children, {int size = 22, String fill = 'none'}) {
    return svg(
      attributes: {
        'xmlns': 'http://www.w3.org/2000/svg',
        'width': '$size',
        'height': '$size',
        'viewBox': '0 0 24 24',
        'fill': fill,
        'stroke': 'currentColor',
        'stroke-width': '2.2',
        'stroke-linecap': 'round',
        'stroke-linejoin': 'round',
      },
      children,
    );
  }

  Component _svgPath(String d) => path(attributes: {'d': d}, []);
  Component _svgRect(String x, String y, String w, String h, {String rx = '1'}) =>
      rect(attributes: {'x': x, 'y': y, 'width': w, 'height': h, 'rx': rx}, []);
  Component _svgLine(String x1, String y1, String x2, String y2) =>
      line(attributes: {'x1': x1, 'y1': y1, 'x2': x2, 'y2': y2}, []);
  Component _svgPolygon(String points) =>
      polygon(attributes: {'points': points}, []);




  @override
  Component build(BuildContext context) {
    final state = context.watch(flipBookProvider);

    if (state.isLoading) {
      return main_(classes: 'flex min-h-screen items-center justify-center bg-transparent', [
        div(classes: 'text-center', [
          div(classes: 'mx-auto mb-4 h-12 w-12 animate-spin rounded-full border-4 border-[#8BCD36]/30 border-t-[#8BCD36]', []),
          p(classes: 'text-lg font-semibold text-[#333]', [text('Loading book...')]),
        ]),
      ]);
    }

    if (state.error.isNotEmpty) {
      return main_(classes: 'flex min-h-screen items-center justify-center bg-transparent px-5', [
        div(classes: 'text-center', [
          p(classes: 'mb-5 max-w-lg text-lg font-semibold text-red-500', [text(state.error)]),
          button(
            type: ButtonType.button,
            events: events(onClick: () => redirectTo('/?bookid=${component.bookId ?? ""}')),
            classes: 'rounded-xl bg-[#8BCD36] px-8 py-3 font-bold text-white shadow-lg cursor-pointer',
            [text('Back')],
          ),
        ]),
      ]);
    }

    final config = state.ebook?['config'] as Map<String, dynamic>?;
    final totalPages = int.tryParse(config?['totalPages']?.toString() ?? '0') ?? 0;
    final pageBaseUrl = (config?['ebookPageName']?.toString() ?? '').replaceAll('\\', '/');

    if (config == null || pageBaseUrl.isEmpty || totalPages <= 0) {
      return main_(classes: 'flex min-h-screen items-center justify-center bg-transparent', [
        div(classes: 'text-center', [
          p(classes: 'mb-5 text-lg font-semibold text-[#333]', [text('Flip book pages not found')]),
          button(
            type: ButtonType.button,
            events: events(onClick: () => redirectTo('/?bookid=${component.bookId ?? ""}')),
            classes: 'rounded-xl bg-[#8BCD36] px-8 py-3 font-bold text-white cursor-pointer',
            [text('Back')],
          ),
        ]),
      ]);
    }

    _initJsBookIfNeeded(config);

    final isMobile = isMobileViewportJs();
    String progressText;
    if (isMobile) {
      progressText = '${currentPage + 1}/$totalPages';
    } else if (currentPage == 0) {
      progressText = '1/$totalPages';
    } else if (currentPage >= totalPages - 1) {
      progressText = '$totalPages/$totalPages';
    } else {
      final left = currentPage + 1;
      final right = (currentPage + 2) > totalPages ? totalPages : (currentPage + 2);
      progressText = '$left-$right/$totalPages';
    }

    final bool isNextDisabled = isMobile
        ? currentPage >= totalPages - 1
        : currentPage + 2 >= totalPages;

    return main_(
      classes: 'relative h-screen w-full overflow-hidden bg-cover bg-center bg-no-repeat select-none',
      attributes: {'style': "background-image: url('/images/flipbook_background.png');"},
      [
        button(
          type: ButtonType.button,
          events: events(onClick: () => redirectTo('/?bookid=${component.bookId ?? ""}')),
          classes: 'absolute right-3 top-3 z-[200] cursor-pointer rounded-xl border-2 border-white bg-[#8BCD36] px-4 py-2 text-sm font-bold text-white shadow-lg transition hover:bg-[#74b52e] sm:right-5 sm:top-5 sm:px-8 sm:py-3 sm:text-base',
          [text('Back')],
        ),

        section(
          classes: 'absolute inset-0 z-20 flex items-center justify-center px-[42px] pb-[82px] pt-[55px] sm:px-[55px] sm:pb-[90px] sm:pt-[70px] md:px-[70px]',
          [
            button(
              type: ButtonType.button,
              disabled: currentPage <= 0,
              events: events(onClick: () => flipPrevJs()),
              classes: 'absolute left-0 top-1/2 z-[150] cursor-pointer flex h-[72px] w-[36px] -translate-y-1/2 items-center justify-center rounded-r-xl bg-[#8BCD36] text-white shadow-xl transition hover:bg-[#74b52e] disabled:cursor-not-allowed disabled:opacity-30 sm:h-[110px] sm:w-[42px]',
              [
                _svgIcon([_svgPath('m15 18-6-6 6-6')], size: 38),
              ],
            ),
            
            div(
              id: 'jaspr-flipbook-mount',
              classes: 'relative z-30 flex items-center justify-center touch-none',
              attributes: {'style': 'perspective: 2200px; touch-action: none;'},
              [],
            ),

            button(
              type: ButtonType.button,
              disabled: isNextDisabled,
              events: events(onClick: () => flipNextJs()),
              classes: 'absolute right-0 top-1/2 z-[150] cursor-pointer flex h-[72px] w-[36px] -translate-y-1/2 items-center justify-center rounded-l-xl bg-[#8BCD36] text-white shadow-xl transition hover:bg-[#74b52e] disabled:cursor-not-allowed disabled:opacity-30 sm:h-[110px] sm:w-[42px]',
              [
                _svgIcon([_svgPath('m9 18 6-6-6-6')], size: 38),
              ],
            ),

          ],
        ),

        if (showPageCount)
          div(
            classes: 'fixed top-1/2 -translate-y-1/2 right-0 h-[72%] w-[300px] bg-slate-950/95 backdrop-blur-xl z-[999] shadow-2xl rounded-l-3xl border-l border-y border-white/15 flex flex-col overflow-hidden',
            [
              div(classes: 'flex items-center justify-between px-5 py-4 text-white border-b border-white/15 bg-white/5', [
                div(classes: 'flex items-center gap-2.5', [
                  _svgIcon([
                    _svgLine('8', '6', '21', '6'),
                    _svgLine('8', '12', '21', '12'),
                    _svgLine('8', '18', '21', '18'),
                    _svgLine('3', '6', '3.01', '6'),
                    _svgLine('3', '12', '3.01', '12'),
                    _svgLine('3', '18', '3.01', '18'),
                  ], size: 20),
                  h2(classes: 'text-base font-extrabold tracking-wide', [text('Table Of Contents')]),
                ]),
                button(
                  type: ButtonType.button,
                  events: events(onClick: () => setState(() => showPageCount = false)),
                  classes: 'w-8 h-8 flex items-center justify-center rounded-full bg-white/10 hover:bg-red-500/80 text-white transition cursor-pointer',
                  [text('✕')],
                ),
              ]),
              div(classes: 'flex-1 overflow-y-auto p-3 space-y-1.5 text-white', [
                for (int i = 0; i < totalPages; i++)
                  div(
                    events: events(onClick: () {
                      turnToPageJs(i);
                      setState(() {
                        currentPage = i;
                        sliderPage = i;
                        showPageCount = false;
                      });
                    }),
                    classes: 'flex items-center justify-between px-3.5 py-2.5 rounded-xl cursor-pointer transition-all text-sm font-semibold ${currentPage == i ? "bg-[#8BCD36] text-white shadow-md" : "bg-white/5 text-gray-200 hover:bg-white/15"}',
                    [
                      span([text('Page ${i + 1}')]),
                      if (currentPage == i)
                        span(classes: 'text-[10px] bg-white/25 px-2 py-0.5 rounded-full font-bold', [text('Current')]),
                    ],
                  ),
              ]),
            ],
          ),
        if (showAllPages)
          div(
            classes: 'fixed bottom-[78px] sm:bottom-[84px] left-1/2 -translate-x-1/2 w-[94%] max-w-6xl z-[250] bg-slate-950/80 backdrop-blur-md border border-white/20 rounded-2xl shadow-2xl overflow-x-auto overflow-y-hidden',
            [
              div(classes: 'flex flex-nowrap gap-4 p-4 w-max', [
                for (int i = 0; i < totalPages; i++)
                  div(
                    classes: 'group flex-shrink-0 w-[115px] cursor-pointer text-white transition-transform hover:-translate-y-1',
                    events: events(onClick: () {
                      turnToPageJs(i);
                      setState(() {
                        currentPage = i;
                        sliderPage = i;
                        showAllPages = false;
                      });
                    }),
                    [
                      div(
                        classes: 'w-[115px] h-[152px] overflow-hidden bg-white rounded-xl transition-all ${currentPage == i ? "ring-4 ring-[#8BCD36] shadow-lg scale-[1.03]" : "opacity-90 group-hover:opacity-100 ring-1 ring-white/20"}',
                        [
                          img(src: '$pageBaseUrl${i + 1}.jpg', alt: 'Page ${i + 1}', classes: 'w-full h-full object-cover'),
                        ],
                      ),
                      p(
                        classes: 'text-center mt-2 text-xs font-bold py-0.5 rounded-full ${currentPage == i ? "bg-[#8BCD36] text-white" : "text-gray-200"}',
                        [text('Page ${i + 1}')],
                      ),
                    ],
                  ),
              ]),
            ],
          ),
        footer(
          classes: 'absolute bottom-0 left-0 z-[200] flex h-[68px] w-full items-center gap-2 bg-gradient-to-r from-[#7ec22b] via-[#8BCD36] to-[#7ec22b] border-t-2 border-white/35 px-3 text-white shadow-[0_-6px_25px_rgba(0,0,0,0.22)] sm:h-[72px] sm:gap-3.5 sm:px-6',
          [
            button(
              type: ButtonType.button,
              disabled: currentPage <= 0,
              attributes: {'title': 'First page'},
              events: events(onClick: () {
                turnToPageJs(0);
                setState(() {
                  currentPage = 0;
                  sliderPage = 0;
                });
              }),
              classes: 'block shrink-0 rounded-xl cursor-pointer p-2.5 text-white transition hover:bg-white/20 active:scale-95 disabled:opacity-40 disabled:cursor-not-allowed',
              [
                _svgIcon([
                  _svgPath('m11 17-5-5 5-5'),
                  _svgPath('m18 17-5-5 5-5'),
                ], size: 22),
              ],
            ),

            div(classes: 'relative md:hidden', [
              if (showPageOptions)
                div(
                  classes: 'absolute bottom-full left-0 mb-3 w-44 rounded-2xl bg-[#7bc02e] border-2 border-white/40 shadow-2xl overflow-hidden z-[300]',
                  [
                    button(
                      type: ButtonType.button,
                      events: events(onClick: () {
                        setState(() {
                          showAllPages = !showAllPages;
                          showPageCount = false;
                          showPageOptions = false;
                        });
                      }),
                      classes: 'flex w-full items-center gap-3 px-4 py-3 text-sm font-bold text-white hover:bg-white/15 cursor-pointer border-b border-white/15',
                      [
                        _svgIcon([
                          _svgRect('3', '3', '7', '7'),
                          _svgRect('14', '3', '7', '7'),
                          _svgRect('14', '14', '7', '7'),
                          _svgRect('3', '14', '7', '7'),
                        ], size: 18),
                        span([text('Thumbnails')]),
                      ],
                    ),
                    button(
                      type: ButtonType.button,
                      events: events(onClick: () {
                        setState(() {
                          showPageCount = true;
                          showAllPages = false;
                          showPageOptions = false;
                        });
                      }),
                      classes: 'flex w-full items-center gap-3 px-4 py-3 text-sm font-bold text-white hover:bg-white/15 cursor-pointer',
                      [
                        _svgIcon([
                          _svgLine('8', '6', '21', '6'),
                          _svgLine('8', '12', '21', '12'),
                          _svgLine('8', '18', '21', '18'),
                          _svgLine('3', '6', '3.01', '6'),
                          _svgLine('3', '12', '3.01', '12'),
                          _svgLine('3', '18', '3.01', '18'),
                        ], size: 18),
                        span([text('Contents')]),
                      ],
                    ),
                  ],
                ),
              button(
                type: ButtonType.button,
                events: events(onClick: () {
                  setState(() {
                    showPageOptions = !showPageOptions;
                    showAllPages = false;
                    showPageCount = false;
                  });
                }),
                classes: 'flex items-center justify-center p-2.5 text-white cursor-pointer rounded-xl hover:bg-white/20 transition ${showPageOptions ? "bg-white/25 ring-2 ring-white/50" : ""}',
                [
                  _svgIcon([
                    _svgLine('4', '12', '20', '12'),
                    _svgLine('4', '6', '20', '6'),
                    _svgLine('4', '18', '20', '18'),
                  ], size: 22),
                ],
              ),
            ]),

            button(
              type: ButtonType.button,
              attributes: {'title': 'Page Thumbnails'},
              events: events(onClick: () {
                setState(() {
                  showAllPages = !showAllPages;
                  showPageCount = false;
                });
              }),
              classes: 'hidden md:flex shrink-0 cursor-pointer p-2.5 rounded-xl transition hover:bg-white/20 active:scale-95 ${showAllPages ? "bg-white/25 ring-2 ring-white/60 shadow-inner" : ""}',
              [
                _svgIcon([
                  _svgRect('3', '3', '18', '18', rx: '2'),
                  _svgPath('M3 9h18'),
                  _svgPath('M3 15h18'),
                  _svgPath('M9 3v18'),
                  _svgPath('M15 3v18'),
                ], size: 22),
              ],
            ),

            div(
              classes: 'min-w-[72px] sm:min-w-[92px] shrink-0 text-center text-xs sm:text-sm font-extrabold bg-black/15 border border-white/30 px-3 py-1.5 rounded-full shadow-inner tracking-wide',
              [
                text(sliderPage != currentPage ? '${sliderPage + 1}/$totalPages' : progressText),
              ],
            ),
            div(classes: 'flex min-w-0 flex-1 items-center px-1 sm:px-2', [
              input(
                type: InputType.range,
                attributes: {
                  'min': '0',
                  'max': '${totalPages > 0 ? totalPages - 1 : 0}',
                  'value': '$sliderPage',
                },
                events: {
                  'input': (e) {
                    final target = e.target as dynamic;
                    final val = int.tryParse(target?.value?.toString() ?? '0') ?? 0;
                    setState(() => sliderPage = val);
                  },
                  'change': (e) {
                    final target = e.target as dynamic;
                    final val = int.tryParse(target?.value?.toString() ?? '0') ?? 0;
                    turnToPageJs(val);
                    setState(() {
                      currentPage = val;
                      sliderPage = val;
                    });
                  },
                },
                classes: 'h-2 w-full cursor-pointer accent-white bg-black/20 rounded-lg',
              ),
            ]),

            button(
              type: ButtonType.button,
              attributes: {'title': 'Table of Contents'},
              events: events(onClick: () {
                setState(() {
                  showPageCount = !showPageCount;
                  showAllPages = false;
                });
              }),
              classes: 'hidden md:flex shrink-0 cursor-pointer p-2.5 rounded-xl transition hover:bg-white/20 active:scale-95 ${showPageCount ? "bg-white/25 ring-2 ring-white/60 shadow-inner" : ""}',
              [
                _svgIcon([
                  _svgLine('8', '6', '21', '6'),
                  _svgLine('8', '12', '21', '12'),
                  _svgLine('8', '18', '21', '18'),
                  _svgLine('3', '6', '3.01', '6'),
                  _svgLine('3', '12', '3.01', '12'),
                  _svgLine('3', '18', '3.01', '18'),
                ], size: 22),
              ],
            ),

            button(
              type: ButtonType.button,
              attributes: {'title': 'Enable audio'},
              events: events(onClick: () => unlockFlipAudioJs()),
              classes: 'shrink-0 p-2.5 cursor-pointer rounded-xl transition hover:bg-white/20 active:scale-95',
              [
                _svgIcon([
                  _svgPolygon('6 3 20 12 6 21 6 3'),
                ], size: 22, fill: 'currentColor'),
              ],
            ),

            button(
              type: ButtonType.button,
              attributes: {
                'title': audioEnabled ? 'Mute page flip sound' : 'Enable page flip sound',
              },
              events: events(onClick: () {
                final nextState = !audioEnabled;
                setState(() => audioEnabled = nextState);
                setFlipAudioEnabledJs(nextState);
              }),
              classes: 'shrink-0 p-2.5 cursor-pointer rounded-xl transition hover:bg-white/20 active:scale-95 ${audioEnabled ? "opacity-100" : "opacity-45"}',
              [
                if (audioEnabled)
                  _svgIcon([
                    _svgPolygon('11 5 6 9 2 9 2 15 6 15 11 19 11 5'),
                    _svgPath('M15.54 8.46a5 5 0 0 1 0 7.07'),
                    _svgPath('M19.07 4.93a10 10 0 0 1 0 14.14'),
                  ], size: 22)
                else
                  _svgIcon([
                    _svgPolygon('11 5 6 9 2 9 2 15 6 15 11 19 11 5'),
                    _svgLine('22', '9', '16', '15'),
                    _svgLine('16', '9', '22', '15'),
                  ], size: 22),
              ],
            ),
            button(
              type: ButtonType.button,
              disabled: currentPage >= totalPages - 1,
              attributes: {'title': 'Last page'},
              events: events(onClick: () {
                final lastIdx = totalPages - 1;
                turnToPageJs(lastIdx);
                setState(() {
                  currentPage = lastIdx;
                  sliderPage = lastIdx;
                });
              }),
              classes: 'block shrink-0 rounded-xl cursor-pointer p-2.5 text-white transition hover:bg-white/20 active:scale-95 disabled:opacity-40 disabled:cursor-not-allowed',
              [
                _svgIcon([
                  _svgPath('m6 17 5-5-5-5'),
                  _svgPath('m13 17 5-5-5-5'),
                ], size: 22),
              ],
            ),
          ],
        ),
      ],
    );
  }



}