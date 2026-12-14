import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_riverpod/jaspr_riverpod.dart';
import '../utils/html_stub.dart' if (dart.library.html) '../utils/html_web.dart' as html;
import '../state/video_provider.dart';
import '../utils/server_navigation.dart' if (dart.library.html) '../utils/web_navigation.dart';

@client
class VideoPage extends StatefulComponent {
  final String? bookId;

  const VideoPage({super.key, this.bookId});

  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (component.bookId != null && component.bookId!.isNotEmpty) {
        context.read(videoProvider.notifier).fetchChapterVideos(component.bookId!);
      }
    });
  }

  String _extractYoutubeId(String url) {
    final regex = RegExp(r'(?:youtu\.be\/|youtube\.com\/(?:.*v=|.*\/|embed\/|v\/))([^?&]+)');
    final match = regex.firstMatch(url);
    return match?.group(1) ?? '';
  }

  @override
  Component build(BuildContext context) {
    if (component.bookId == null || component.bookId!.isEmpty) {
      return main_(classes: 'flex h-screen flex-col items-center justify-center bg-[#F3F4FB]', [
        p(classes: 'mb-4 text-xl font-black text-red-500', [text('Book ID not found in URL')])
      ]);
    }

    final state = context.watch(videoProvider);

    if (state.isLoading) {
      return main_(classes: 'flex h-screen items-center justify-center bg-[#F3F4FB]', [
        div(classes: 'flex flex-col items-center', [
          div(classes: 'h-14 w-14 md:h-16 md:w-16 animate-spin rounded-full border-[5px] border-indigo-500 border-t-transparent', []),
          p(classes: 'mt-5 text-lg md:text-xl font-black tracking-wide text-indigo-700', [text('Loading Adventures...')])
        ])
      ]);
    }

    if (state.error.isNotEmpty) {
      return main_(classes: 'flex h-screen flex-col items-center justify-center bg-[#F3F4FB] p-4', [
        div(classes: 'rounded-3xl md:rounded-[2.5rem] bg-white p-8 md:p-12 shadow-[0_20px_50px_rgba(0,0,0,0.05)] text-center max-w-md w-full border border-slate-100', [
          div(classes: 'w-16 h-16 md:w-20 md:h-20 bg-red-50 rounded-full flex items-center justify-center mx-auto mb-5', [
            span(classes: 'text-3xl md:text-4xl', [text('⚠️')])
          ]),
          h2(classes: 'mb-3 text-xl md:text-2xl font-black text-slate-800', [text('Oops! Something went wrong')]),
          p(classes: 'mb-6 text-base md:text-lg font-bold text-red-500 leading-relaxed', [text(state.error)]),
          button(
            type: ButtonType.button,
            events: {'click': (e) => redirectTo('/?bookid=${component.bookId}')},
            classes: 'w-full rounded-2xl bg-indigo-600 px-8 py-3.5 font-black text-white shadow-lg shadow-indigo-200 transition-all hover:-translate-y-1 hover:bg-indigo-700 cursor-pointer',
            [text('Go Back')],
          )
        ])
      ]);
    }

    const bookSeriesName = "DIGIGYAN ANIMATIONS";

    return main_(classes: 'flex h-screen max-h-screen w-full flex-col overflow-hidden bg-slate-50 font-sans', [
      header(
        classes: 'shrink-0 flex w-full items-center bg-gradient-to-r from-indigo-700 via-indigo-600 to-indigo-800 px-3.5 py-2.5 md:px-8 md:py-3.5 shadow-md relative overflow-hidden z-20',
        [
          div(classes: 'absolute -right-10 -top-10 w-40 h-40 bg-white/10 rounded-full blur-2xl pointer-events-none', []),
          div(classes: 'absolute left-1/4 -bottom-10 w-32 h-32 bg-indigo-400/20 rounded-full blur-xl pointer-events-none', []),

          button(
            type: ButtonType.button,
            events: {'click': (e) => redirectTo('/?bookid=${component.bookId}')},
            classes: 'flex h-10 w-10 md:h-11 md:w-11 shrink-0 cursor-pointer items-center justify-center rounded-xl md:rounded-2xl bg-white/10 backdrop-blur-sm border border-white/20 shadow-sm transition-all hover:scale-105 active:scale-95 group relative z-10',
            [
              div(classes: 'flex h-7 w-7 md:h-8 md:w-8 items-center justify-center rounded-lg md:rounded-xl bg-amber-400 shadow-md group-hover:bg-amber-300 transition-colors', [
                span(classes: 'text-indigo-900 font-black text-base md:text-lg leading-none', [text('←')])
              ])
            ],
          ),

          div(classes: 'ml-3 md:ml-5 flex flex-col justify-center relative z-10 flex-1 min-w-0', [
            h1(classes: 'text-base sm:text-lg md:text-2xl font-black text-white tracking-tight truncate drop-shadow-md leading-tight', [
              text(state.bookName)
            ]),
            span(classes: 'text-[9px] sm:text-[10px] md:text-[11px] font-black tracking-[0.18em] text-amber-300 uppercase mt-0.5 opacity-95 truncate', [
              text(bookSeriesName)
            ])
          ])
        ],
      ),

      div(classes: 'flex-1 min-h-0 mx-auto flex w-full max-w-[1600px] flex-col md:flex-row gap-2.5 sm:gap-4 md:gap-6 p-2.5 sm:p-4 md:p-6 overflow-hidden', [
        div(classes: 'shrink-0 md:shrink md:flex-1 md:h-full flex flex-col gap-2.5 md:gap-4 w-full min-w-0 min-h-0', [
          div(classes: 'relative w-full md:flex-1 md:min-h-0 flex flex-col justify-center rounded-2xl md:rounded-[2.2rem] bg-white p-2 sm:p-3 md:p-4 shadow-[0_10px_30px_rgba(0,0,0,0.05)] border border-slate-100', [
            if (state.selectedChapter != null)
              div(classes: 'relative aspect-[16/9] max-h-[28vh] sm:max-h-[34vh] md:aspect-auto md:max-h-none md:h-full w-full overflow-hidden rounded-xl md:rounded-[1.6rem] bg-black shadow-inner ring-2 md:ring-4 ring-indigo-50 group', [
                if (state.selectedChapter!['PR_URL_TYPE'] == 'YOUTUBEURL')
                  iframe(
                    key: Key(state.selectedChapter!['videoLink']),
                    src: 'https://www.youtube.com/embed/${_extractYoutubeId(state.selectedChapter!['videoLink'])}?autoplay=1&rel=0&modestbranding=1',
                    classes: 'absolute inset-0 h-full w-full object-cover',
                    attributes: {
                      'allow': 'autoplay; encrypted-media; fullscreen; picture-in-picture',
                      'allowfullscreen': 'true'
                    },
                    [],
                  )
                else if (state.selectedChapter!['PR_URL_TYPE'] == 'BUCKETURL')
                  video(
                    key: Key(state.selectedChapter!['videoLink']),
                    classes: 'absolute inset-0 h-full w-full outline-none object-contain bg-black',
                    attributes: {
                      'controls': '',
                      'autoplay': '',
                      'playsinline': '',
                      'preload': 'metadata'
                    },
                    [
                      source(src: state.selectedChapter!['videoLink'], attributes: {'type': 'video/mp4'})
                    ],
                  )
                else
                  div(classes: 'flex h-full w-full flex-col items-center justify-center bg-slate-900', [
                    span(classes: 'text-3xl md:text-6xl mb-2', [text('😥')]),
                    p(classes: 'font-black text-slate-400 text-xs md:text-lg tracking-wider', [text('UNSUPPORTED FORMAT')])
                  ])
              ])
            else
              div(classes: 'flex aspect-[16/9] max-h-[28vh] md:aspect-auto md:max-h-none md:h-full w-full flex-col items-center justify-center rounded-xl md:rounded-[1.6rem] bg-slate-100 border-2 md:border-4 border-dashed border-slate-200', [
                span(classes: 'text-3xl md:text-6xl mb-2 opacity-50', [text('🍿')]),
                p(classes: 'font-black text-slate-400 text-sm md:text-xl tracking-wide', [text('Select a video to start')])
              ])
          ]),

          if (state.selectedChapter != null)
            div(
              classes: 'shrink-0 flex flex-col gap-2 sm:flex-row sm:items-center sm:gap-3 bg-white sm:bg-transparent px-3 py-2.5 sm:p-0 rounded-2xl sm:rounded-none border border-slate-100 sm:border-none shadow-sm sm:shadow-none',
              [
                div(
                  classes: 'order-1 sm:order-2 flex-1 sm:rounded-2xl sm:bg-white sm:border sm:border-slate-200 px-0.5 sm:px-5 py-0 sm:py-3 text-left sm:text-center w-full sm:shadow-sm min-w-0',
                  [
                    span(classes: 'text-sm sm:text-base md:text-lg font-black text-slate-800 truncate block w-full', [
                      text(state.selectedChapter!['chapterName'] ?? 'Unknown Chapter')
                    ])
                  ],
                ),

                div(classes: 'order-2 sm:order-1 flex items-center justify-between w-full sm:w-auto sm:contents gap-2 border-t border-slate-100 pt-2 sm:border-none sm:pt-0', [

                  div(classes: 'sm:order-1 flex shrink-0 items-center gap-2 rounded-xl sm:rounded-2xl bg-rose-50 border border-rose-100 px-3 py-1.5 sm:px-4 sm:py-3 shadow-sm', [
                    div(classes: 'relative flex h-2 w-2 items-center justify-center', [
                      span(classes: 'absolute inline-flex h-full w-full animate-ping rounded-full bg-rose-400 opacity-75', []),
                      span(classes: 'relative inline-flex h-2 w-2 rounded-full bg-rose-500', [])
                    ]),
                    span(classes: 'text-[10px] sm:text-xs font-black tracking-widest text-rose-600 uppercase', [text('NOW PLAYING')])
                  ]),

                ])
              ],
            )
        ]),

        div(classes: 'flex-1 min-h-0 w-full md:w-[350px] lg:w-[400px] md:h-full md:flex-none flex flex-col', [
          div(classes: 'flex-1 min-h-0 bg-white rounded-2xl md:rounded-[2.2rem] p-3.5 sm:p-5 md:p-6 shadow-[0_20px_50px_rgba(0,0,0,0.04)] border border-slate-100 flex flex-col overflow-hidden', [

            div(classes: 'shrink-0 mb-3 md:mb-4 flex items-center justify-between border-b-2 border-dashed border-slate-100 pb-2.5 md:pb-4', [
              div([
                h2(classes: 'text-base sm:text-lg md:text-2xl font-black text-slate-800 tracking-tight flex items-center gap-1.5', [text('Animations 🎬')]),
                p(classes: 'mt-0.5 text-[11px] md:text-xs font-bold text-slate-400', [text('Pick your next adventure!')])
              ]),
              div(classes: 'rounded-xl bg-indigo-50 border border-indigo-100 px-2.5 py-1 md:px-3 md:py-1.5 text-center shrink-0', [
                span(classes: 'block text-sm md:text-base font-black text-indigo-600 leading-none', [text('${state.chapters.length}')]),
                span(classes: 'block text-[8px] md:text-[9px] font-black uppercase tracking-wider text-indigo-400 mt-0.5', [text('PARTS')])
              ])
            ]),

            div(classes: 'flex-1 min-h-0 flex flex-col gap-2.5 md:gap-3 overflow-y-auto px-0.5 py-0.5 pr-1 custom-scrollbar', [
              if (state.chapters.isEmpty)
                div(classes: 'flex flex-col items-center justify-center h-full opacity-50', [
                  span(classes: 'text-4xl mb-2', [text('📭')]),
                  p(classes: 'font-bold text-slate-400 text-sm', [text('No animations found.')])
                ])
              else
                for (int index = 0; index < state.chapters.length; index++)
                  Builder(builder: (context) {
                    final chapter = state.chapters[index];
                    final isActive = state.selectedChapter != null &&
                        state.selectedChapter!['videoLink'] == chapter['videoLink'];
                    final isBucket = chapter['PR_URL_TYPE'] == 'BUCKETURL';
                    String thumbnailUrl = '';
                    if (chapter['PR_URL_TYPE'] == 'YOUTUBEURL') {
                      final ytId = _extractYoutubeId(chapter['videoLink']);
                      if (ytId.isNotEmpty) {
                        thumbnailUrl = 'https://img.youtube.com/vi/$ytId/mqdefault.jpg';
                      }
                    } else if (chapter['PR_ICON'] != null && chapter['PR_ICON'].toString().isNotEmpty) {
                      thumbnailUrl = chapter['PR_ICON'];
                    }

                    return button(
                      key: Key('${chapter['videoLink']}-$index'),
                      type: ButtonType.button,
                      events: {'click': (e) => context.read(videoProvider.notifier).selectChapter(chapter)},
                      classes: 'group relative shrink-0 flex w-full cursor-pointer items-center gap-3 rounded-xl md:rounded-2xl border-2 p-2 md:p-2.5 transition-all duration-200 ' +
                          (isActive
                              ? 'border-indigo-500 bg-indigo-50/60 shadow-sm'
                              : 'border-slate-100 bg-white hover:border-indigo-200 hover:bg-slate-50'),
                      [
                        div(
                          classes: 'relative flex h-12 w-20 sm:h-14 sm:w-24 md:h-16 md:w-24 shrink-0 items-center justify-center overflow-hidden rounded-lg md:rounded-xl shadow-inner ${thumbnailUrl.isEmpty ? "bg-gradient-to-br from-indigo-400 to-purple-500" : "bg-slate-200"}',
                          [
                            if (thumbnailUrl.isNotEmpty)
                              img(src: thumbnailUrl, classes: 'h-full w-full object-cover transition-transform duration-500 group-hover:scale-110')
                            else if (isBucket)
                              span(classes: 'text-xl md:text-2xl text-white opacity-80', [text('🎥')])
                            else
                              span(classes: 'text-lg md:text-xl', [text('🎬')]),

                            div(classes: 'absolute inset-0 flex items-center justify-center bg-black/10 transition-colors group-hover:bg-black/25', [
                              div(classes: 'flex h-6 w-6 md:h-7 md:w-7 items-center justify-center rounded-full bg-white/95 shadow-sm backdrop-blur-sm transition-transform group-hover:scale-110 ${isActive ? "ring-2 ring-indigo-500/30" : ""}', [
                                span(classes: 'ml-0.5 text-[10px] md:text-xs text-indigo-600', [text('▶')])
                              ])
                            ])
                          ],
                        ),

                        div(classes: 'flex flex-1 flex-col items-start overflow-hidden py-0.5 min-w-0', [
                          span(classes: 'line-clamp-2 text-left text-xs sm:text-[13px] md:text-sm font-black leading-snug transition-colors ${isActive ? "text-indigo-700" : "text-slate-700 group-hover:text-indigo-600"}', [
                            text(chapter['chapterName'] ?? 'Animation ${index + 1}')
                          ]),

                          if (isActive)
                            div(classes: 'mt-1 flex items-center gap-1.5 rounded-md bg-indigo-100 px-2 py-0.5', [
                              div(classes: 'relative flex h-1.5 w-1.5 items-center justify-center', [
                                span(classes: 'absolute inline-flex h-full w-full animate-ping rounded-full bg-indigo-400 opacity-75', []),
                                span(classes: 'relative inline-flex h-1.5 w-1.5 rounded-full bg-indigo-600', [])
                              ]),
                              span(classes: 'text-[8px] md:text-[9px] font-black uppercase tracking-wider text-indigo-700', [text('PLAYING')])
                            ])
                          else if (isBucket)
                            div(classes: 'mt-1 flex items-center', [
                              span(classes: 'text-[8px] md:text-[9px] font-bold text-slate-400 bg-slate-100 px-1.5 py-0.5 rounded-md', [text('MP4')])
                            ])
                        ])
                      ],
                    );
                  })
            ])
          ])
        ])
      ])
    ]);
  }
}