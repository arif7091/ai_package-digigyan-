import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_riverpod/jaspr_riverpod.dart';
import '../utils/server_navigation.dart' if (dart.library.html) '../utils/web_navigation.dart';
import '../state/ai_provider.dart';
import '../utils/server_storage.dart' if (dart.library.html) '../utils/web_storage.dart';


@client
class AiPage extends StatefulComponent {
  final String? bookId;

  const AiPage({super.key, this.bookId});

  @override
  State<AiPage> createState() => _AiPageState();
}

class _AiPageState extends State<AiPage> {
  bool _hasFetched = false;

  final List<Map<String, String>> learningTools = [
    {'title': 'Chat with Book', 'subtitle': 'Ask AI anything', 'icon': '💬', 'color': 'bg-purple-100', 'tool': 'chat'},
    // {'title': 'Worksheet', 'subtitle': 'Auto-generated', 'icon': '📄', 'color': 'bg-emerald-100', 'tool': 'worksheet'},
    // {'title': 'Answer Key', 'subtitle': 'Full solutions', 'icon': '🔑', 'color': 'bg-orange-100', 'tool': 'answer-key'},
    // {'title': 'PPT Generate', 'subtitle': 'Ready slides', 'icon': '🖥️', 'color': 'bg-fuchsia-100', 'tool': 'ppt'},
    // {'title': 'Lesson Plan', 'subtitle': 'Teacher ready', 'icon': '📘', 'color': 'bg-blue-100', 'tool': 'lession-plan'},
  ];

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      Future.microtask(() {
        if (!_hasFetched) {
          _hasFetched = true;
          String? activeBookId = component.bookId;

          if (activeBookId != null && activeBookId.isNotEmpty) {
            context.read(aiPageProvider.notifier).fetchChapters(activeBookId);
          }
        }
      });
    }
  }

  @override
  Component build(BuildContext context) {
    final state = context.watch(aiPageProvider);
    final notifier = context.read(aiPageProvider.notifier);

    return div([
      nav(classes: 'navbar fixed top-0 left-0 right-0 z-50 bg-white shadow-[0_4px_6px_-5px_rgba(0,0,0,0.2)]', [
        div([
          img(src: '/assets/logo 3d.png', alt: 'DigiGyan Logo', classes: 'h-[60px] w-auto object-contain')
        ]),
        div(classes: 'contactcontainer flex justify-end bg-white px-4 py-3', [
          a(
              href: '/?bookid=${component.bookId ?? ""}',
              classes: 'inline-flex items-center justify-center gap-1 rounded-full cursor-pointer font-bold border border-lime-200 bg-lime-50 px-4 py-1.5 text-sm text-lime-700 transition-colors hover:bg-lime-200',
              [
                svg(classes: 'h-4 w-4', viewBox: '0 0 24 24', attributes: {'fill': 'none', 'stroke': 'currentColor', 'stroke-width': '2'}, [
                  path(attributes: {'d': 'm15 18-6-6 6-6'}, [])
                ]),
                span([text('Back')])
              ]
          )
        ])
      ]),

      div(classes: 'pt-[75px]', [
        if (state.isLoading || state.loadingChat)
          div(classes: 'fixed m-5 inset-0 z-50 flex flex-col items-center justify-center bg-white/90 backdrop-blur-sm', [
            div(classes: 'animate-spin rounded-full h-16 w-16 border-t-4 border-b-4 border-indigo-500', []),
            h2(classes: 'mt-6 text-xl font-bold text-gray-800', [text(state.loadingChat ? 'Opening AI Tool...' : 'Preparing Your Test')]),
            p(classes: 'mt-2 text-sm text-gray-500', [text('Please wait...')])
          ]),

        if (state.error.isNotEmpty)
          p(classes: 'p-4 text-center text-red-500', [text(state.error)]),

        if (!state.isLoading && state.error.isEmpty)
          div(classes: 'min-h-screen bg-[#f4f7f1] p-5 sm:p-8 lg:mx-5', [
            div(classes: 'mb-6', [
              p(classes: 'mb-1 text-[10px] font-bold uppercase tracking-widest text-[#65a30d]', [text('📖 Book')]),
              h1(classes: 'text-xl font-bold text-gray-900', [text('Chapters')]),
              p(classes: 'mt-1 text-xs text-gray-500', [text('${state.chapterList.length} chapters')])
            ]),

            div(classes: 'flex flex-col gap-3', [
              for (int index = 0; index < state.chapterList.length; index++)
                _buildChapterCard(context, index, state.chapterList[index], state, notifier)
            ]),

            if (state.chapterList.isEmpty && !_hasFetched)
              div(classes: 'rounded-2xl border border-dashed border-gray-300 bg-white p-10 text-center', [
                p(classes: 'text-gray-500', [text('No chapters available.')])
              ])
          ])
      ])
    ]);


  }

  Component _buildChapterCard(BuildContext context, int index, dynamic chapter, AiPageState state, AiPageNotifier notifier) {
    final isExpanded = state.expandedChapter == index;

    String dotColor = "bg-[#a78bfa]";
    if (index == 0) dotColor = "bg-[#84cc16]";
    else if (index % 3 == 1) dotColor = "bg-[#f59e0b]";
    else if (index % 3 == 2) dotColor = "bg-[#60a5fa]";

    return div(
        classes: 'overflow-hidden rounded-2xl border transition-colors duration-200 ${isExpanded ? "border-[#b8e986] bg-[#eaf7d9]" : "border-[#e0e9d8] bg-white"}',
        [
          div(
              classes: 'group flex min-h-[70px] cursor-pointer items-center gap-3 px-4 py-3 transition-all duration-200 hover:bg-[#f4faec] sm:gap-4 sm:px-5 border-l-[3px] border-l-transparent hover:border-l-lime-400 ${isExpanded ? "bg-[#eaf7d9]" : "bg-white"}',
              events: events(onClick: () => notifier.toggleChapter(index)),
              [
                div(
                    classes: 'flex h-8 w-8 shrink-0 items-center justify-center rounded-xl border text-sm font-bold transition-colors duration-200 ${isExpanded ? "border-lime-500 bg-lime-500 text-white" : "border-[#d9f2ae] bg-[#f1f9e5] text-[#65a30d]"}',
                    [text('${index + 1}')]
                ),
                span(classes: 'h-2 w-2 shrink-0 rounded-full $dotColor', []),
                div(classes: 'min-w-0 flex-1', [
                  p(classes: 'break-words text-sm font-semibold leading-6 text-[#202820]', [text(chapter['PR_TITLE'] ?? 'Unknown Chapter')])
                ]),
                div(
                    classes: 'flex h-7 w-7 shrink-0 items-center justify-center rounded-full text-[#65a30d] transition-all duration-300 ${isExpanded ? "rotate-180 bg-lime-100" : "bg-gray-100 group-hover:bg-[#eff8e4]"}',
                    [
                      svg(classes: 'h-4 w-4', viewBox: '0 0 24 24', attributes: {'fill': 'none', 'stroke': 'currentColor', 'stroke-width': '2', 'stroke-linecap': 'round', 'stroke-linejoin': 'round'}, [
                        path(attributes: {'d': 'm7 10 5 5 5-5'}, [])
                      ])
                    ]
                )
              ]
          ),

          div(
              classes: 'grid transition-[grid-template-rows,opacity] duration-300 ease-in-out ${isExpanded ? "grid-rows-[1fr] opacity-100" : "grid-rows-[0fr] opacity-0"}',
              [
                div(classes: 'min-h-0 overflow-hidden', [
                  div(classes: 'border-t border-[#dce8d4] bg-white px-2 pb-3 pt-3 sm:px-4 sm:pb-5 sm:pt-4', [

                    div(classes: 'mb-3 flex items-center gap-2 px-1', [
                      span(classes: 'text-[9px] font-bold uppercase tracking-[1.5px] text-gray-500 sm:text-[10px] sm:tracking-[2px]', [text('Learning Tools')]),
                      div(classes: 'h-px flex-1 bg-gray-200', [])
                    ]),

                    div(classes: 'grid grid-cols-5 gap-1 sm:gap-3', [
                      for (var tool in learningTools)
                        button(
                            type: ButtonType.button,
                            classes: 'group cursor-pointer relative flex min-w-0 flex-col items-center justify-center rounded-lg border border-gray-200 bg-gradient-to-b from-white to-gray-50 px-0.5 py-2 text-center shadow-sm transition-all duration-200 hover:-translate-y-0.5 hover:border-lime-400 hover:shadow-md sm:min-h-[125px] sm:rounded-2xl sm:px-2 sm:py-4',
                            events: events(
                                onClick: () async {
                                  final pdfKey = await notifier.handleAiTools(component.bookId ?? '', chapter);

                                  if (pdfKey != null && pdfKey.isNotEmpty) {
                                    if (kIsWeb) {
                                      saveSessionData(pdfKey, component.bookId ?? '', chapter['PR_ID'].toString());
                                    }

                                    String targetPath = '';
                                    final toolName = tool['tool'];
                                    switch (toolName) {
                                      case 'chat': targetPath = '/chat'; break;
                                      // case 'worksheet': targetPath = '/worksheet'; break;
                                      // case 'answer-key': targetPath = '/answer-key-generator'; break;
                                      // case 'ppt': targetPath = '/ppt-generator'; break;
                                      // case 'lession-plan': targetPath = '/lesson-plan'; break;
                                    }

                                    if (targetPath.isNotEmpty) {
                                      redirectTo('$targetPath?bookid=${component.bookId}&chapter=${chapter['PR_ID']}');
                                    }
                                  }
                                }
                            ),
                            [
                              span(classes: 'mb-1 flex h-7 w-7 shrink-0 items-center justify-center rounded-lg ${tool['color']} text-sm shadow-sm transition-transform duration-200 group-hover:scale-105 sm:mb-3 sm:h-12 sm:w-12 sm:rounded-xl sm:text-2xl', [text(tool['icon']!)]),
                              span(classes: 'w-full break-words text-[8px] font-bold leading-tight text-gray-800 min-[400px]:text-[9px] sm:text-sm', [text(tool['title']!)]),
                              span(classes: 'mt-1 hidden text-xs text-gray-500 sm:block', [text(tool['subtitle']!)]),
                              span(classes: 'absolute right-0.5 top-0.5 hidden rounded-full bg-lime-600 px-1 py-0.5 text-[8px] font-bold text-white min-[400px]:block sm:left-2 sm:right-auto sm:top-2 sm:px-2 sm:text-[9px]', [text('✦ AI')])
                            ]
                        )
                    ])
                  ])
                ])
              ]
          )
        ]
    );
  }
}