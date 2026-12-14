import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_riverpod/jaspr_riverpod.dart';
import '../state/ppt_provider.dart';
import '../utils/server_storage.dart' if (dart.library.html) '../utils/web_storage.dart';
import '../utils/server_navigation.dart' if (dart.library.html) '../utils/web_navigation.dart';

@client
class PptGeneratorPage extends StatefulComponent {
  final String? bookId;
  final String? chapterId;

  const PptGeneratorPage({super.key, this.bookId, this.chapterId});

  @override
  State<PptGeneratorPage> createState() => _PptGeneratorPageState();
}

class _PptGeneratorPageState extends State<PptGeneratorPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      context.read(pptProvider.notifier).generatePpt(component.bookId ?? '', component.chapterId ?? '');
    });
  }

  void _triggerDownload(Map<String, dynamic>? pptData) {
    if (pptData == null || !kIsWeb) return;

    final title = pptData['title']?.toString() ?? "AI Presentation";
    final filename = pptData['filename']?.toString() ?? "AI-Presentation.pptx";
    final content = pptData['content']?.toString() ?? "";
    generatePptFile(title, filename, content);
  }

  @override
  Component build(BuildContext context) {
    final state = context.watch(pptProvider);

    if (state.isLoading) {
      return div(classes: 'flex h-screen items-center justify-center bg-slate-50', [
        div(classes: 'flex flex-col items-center gap-6', [
          div(classes: 'relative flex h-20 w-20 items-center justify-center', [
            span(classes: 'absolute inline-flex h-full w-full animate-ping rounded-full bg-rose-400 opacity-20', []),
            div(classes: 'h-16 w-16 animate-spin rounded-full border-[6px] border-rose-500 border-t-transparent', [])
          ]),
          p(classes: 'text-xl font-black tracking-widest text-rose-700 uppercase', [text('Building Slides...')])
        ])
      ]);
    }

    if (state.error.isNotEmpty) {
      return div(classes: 'flex h-screen items-center justify-center bg-slate-50', [
        div(classes: 'text-center p-12 bg-white rounded-[2.5rem] shadow-xl max-w-md border border-slate-100 animate-fade-in-up', [
          div(classes: 'w-24 h-24 bg-red-50 rounded-full flex items-center justify-center mx-auto mb-6', [
            span(classes: 'text-5xl', [text('⚠️')])
          ]),
          h3(classes: 'text-3xl font-black text-slate-800 mb-3', [text('Generation Failed')]),
          p(classes: 'text-lg font-bold text-red-500 mb-8', [text(state.error)]),
          button(
              type: ButtonType.button,
              events: {'click': (e) => redirectTo('/ai?bookid=${component.bookId ?? ""}')},
              classes: 'w-full px-6 py-4 bg-slate-800 text-white rounded-2xl font-black transition-all hover:bg-slate-900 hover:-translate-y-1',
              [text('Go Back')]
          )
        ])
      ]);
    }

    final pptData = state.pptData;
    final totalSlides = pptData?["slides"] ?? 0;
    final theme = pptData?["theme"] ?? "Peach";

    return div(classes: 'min-h-screen bg-slate-50 font-sans', [
      div(classes: 'sticky top-0 z-50 mb-8 md:mb-12 shadow-[0_15px_30px_rgba(244,63,94,0.15)] rounded-b-[2.5rem] border-b-8 border-white bg-gradient-to-br from-rose-500 via-rose-600 to-red-800 transition-all duration-300', [
        div(classes: 'max-w-6xl mx-auto px-6 md:px-10 py-8 md:py-10 flex flex-col md:flex-row items-start md:items-center justify-between gap-6 relative z-20', [

          div(classes: 'flex items-center gap-5', [
            div(classes: 'w-16 h-16 bg-white/20 backdrop-blur-md rounded-2xl flex items-center justify-center border border-white/30 shadow-inner', [
              span(classes: 'text-3xl', [text('📊')])
            ]),
            div([
              h1(classes: 'text-2xl md:text-3xl font-black text-white tracking-tight drop-shadow-md', [text('PPT Generator')]),
              p(classes: 'text-rose-100 font-bold mt-1 tracking-wide', [text('AI Generated Presentation Deck')])
            ])
          ]),

          button(
              type: ButtonType.button,
              events: {'click': (e) => redirectTo('/ai?bookid=${component.bookId ?? ""}')},
              classes: 'w-full md:w-auto px-8 py-3.5 bg-white/10 hover:bg-white/20 border border-white/30 text-white rounded-2xl font-black transition-all backdrop-blur-sm',
              [text('← Back')]
          )
        ])
      ]),

      div(classes: 'max-w-6xl mx-auto px-4 md:px-8 pb-20 animate-fade-in-up', [
        div(classes: 'grid grid-cols-2 md:grid-cols-4 gap-4 md:gap-6 mb-8 md:mb-10', [

          div(classes: 'bg-white rounded-[2rem] p-6 md:p-8 border border-slate-100 shadow-[0_10px_30px_rgba(0,0,0,0.03)] flex flex-col items-center justify-center text-center transition-transform hover:-translate-y-1', [
            div(classes: 'w-12 h-12 bg-rose-50 rounded-full flex items-center justify-center text-rose-500 mb-3', [span(classes: 'text-xl font-black', [text('#')])]),
            div(classes: 'text-4xl md:text-5xl font-black text-slate-800 tracking-tighter mb-1', [text('$totalSlides')]),
            p(classes: 'text-slate-400 text-sm font-bold uppercase tracking-widest', [text('Total Slides')])
          ]),

          div(classes: 'bg-white rounded-[2rem] p-6 md:p-8 border border-slate-100 shadow-[0_10px_30px_rgba(0,0,0,0.03)] flex flex-col items-center justify-center text-center transition-transform hover:-translate-y-1', [
            div(classes: 'w-12 h-12 bg-indigo-50 rounded-full flex items-center justify-center text-indigo-500 mb-3', [span(classes: 'text-xl font-black', [text('📝')])]),
            div(classes: 'text-4xl md:text-5xl font-black text-slate-800 tracking-tighter mb-1', [text('${totalSlides > 1 ? totalSlides - 1 : 0}')]),
            p(classes: 'text-slate-400 text-sm font-bold uppercase tracking-widest', [text('Content Slides')])
          ]),

          div(classes: 'bg-white rounded-[2rem] p-6 md:p-8 border border-slate-100 shadow-[0_10px_30px_rgba(0,0,0,0.03)] flex flex-col items-center justify-center text-center transition-transform hover:-translate-y-1', [
            div(classes: 'w-12 h-12 bg-amber-50 rounded-full flex items-center justify-center text-amber-500 mb-3', [span(classes: 'text-xl font-black', [text('🎨')])]),
            div(classes: 'text-2xl md:text-3xl font-black text-slate-800 tracking-tight mb-1 truncate w-full', [text('$theme')]),
            p(classes: 'text-slate-400 text-sm font-bold uppercase tracking-widest', [text('Theme')])
          ]),

          div(classes: 'bg-white rounded-[2rem] p-6 md:p-8 border border-slate-100 shadow-[0_10px_30px_rgba(0,0,0,0.03)] flex flex-col items-center justify-center text-center transition-transform hover:-translate-y-1', [
            div(classes: 'w-12 h-12 bg-emerald-50 rounded-full flex items-center justify-center text-emerald-500 mb-3', [span(classes: 'text-xl font-black', [text('💾')])]),
            div(classes: 'text-2xl md:text-3xl font-black text-slate-800 tracking-tight mb-1', [text('PPTX')]),
            p(classes: 'text-slate-400 text-sm font-bold uppercase tracking-widest', [text('Format')])
          ]),

        ]),

        div(classes: 'bg-white rounded-[2.5rem] border border-slate-200 shadow-[0_20px_50px_rgba(0,0,0,0.06)] overflow-hidden mb-8 md:mb-10', [

          div(classes: 'px-8 py-6 border-b-2 border-dashed border-slate-100 bg-slate-50/50 flex items-center gap-3', [
            span(classes: 'text-2xl', [text('📋')]),
            h2(classes: 'text-2xl font-black text-slate-800 uppercase tracking-wide', [text('Presentation Details')])
          ]),

          div(classes: 'p-8 md:p-12 grid md:grid-cols-2 gap-10 md:gap-16', [

            div(classes: 'flex flex-col gap-8', [
              div([
                label(classes: 'text-rose-500 text-xs font-black uppercase tracking-widest block mb-2', [text('Title')]),
                h3(classes: 'text-3xl md:text-4xl font-black text-slate-800 leading-tight', [text('${pptData?["title"] ?? "Generated Presentation"}')]),
              ]),
              div(classes: 'p-6 bg-slate-50 rounded-2xl border border-slate-100', [
                label(classes: 'text-slate-400 text-xs font-black uppercase tracking-widest block mb-2', [text('Subtitle')]),
                p(classes: 'text-lg font-bold text-slate-700 leading-relaxed', [text('${pptData?["subtitle"] ?? "AI Generated PowerPoint Presentation"}')])
              ])
            ]),

            div(classes: 'flex flex-col gap-6', [
              div(classes: 'flex items-center justify-between p-5 bg-rose-50 rounded-2xl border border-rose-100', [
                label(classes: 'text-rose-900 font-bold', [text('Design Theme')]),
                span(classes: 'px-4 py-1.5 rounded-full bg-white text-rose-600 font-black shadow-sm', [
                  text('$theme')
                ])
              ]),
              div(classes: 'flex items-center justify-between p-5 bg-indigo-50 rounded-2xl border border-indigo-100', [
                label(classes: 'text-indigo-900 font-bold', [text('Slide Count')]),
                span(classes: 'text-2xl font-black text-indigo-700', [text('$totalSlides')])
              ]),
              div(classes: 'flex flex-col p-5 bg-slate-50 rounded-2xl border border-slate-100', [
                label(classes: 'text-slate-500 text-xs font-black uppercase tracking-widest mb-2', [text('Output Filename')]),
                p(classes: 'text-base font-bold text-slate-800 break-all', [text('${pptData?["filename"] ?? "presentation.pptx"}')])
              ])
            ])

          ])
        ]),

        div(classes: 'bg-gradient-to-r from-slate-800 to-slate-900 border border-slate-700 rounded-[2.5rem] p-8 md:p-12 flex flex-col md:flex-row justify-between items-center gap-8 shadow-2xl relative overflow-hidden', [
          div(classes: 'absolute -right-20 -top-20 w-64 h-64 bg-rose-500/20 rounded-full blur-3xl pointer-events-none', []),

          div(classes: 'relative z-10 text-center md:text-left', [
            h3(classes: 'text-3xl md:text-4xl font-black text-white tracking-tight mb-2', [text('Download Ready! 🎉')]),
            p(classes: 'text-slate-400 text-lg font-medium', [text('Your AI presentation is compiled and ready.')])
          ]),

          button(
              type: ButtonType.button,
              events: {'click': (e) => _triggerDownload(pptData)},
              classes: 'relative z-10 bg-amber-400 text-slate-900 px-10 py-5 rounded-2xl font-black text-xl shadow-[0_10px_25px_rgba(251,191,36,0.3)] hover:bg-amber-300 hover:shadow-[0_15px_35px_rgba(251,191,36,0.4)] hover:-translate-y-1 transition-all flex items-center justify-center gap-3 w-full md:w-auto cursor-pointer',
              [
                span(classes: 'text-2xl', [text('⬇️')]),
                text('Download PPT')
              ]
          )
        ])

      ])
    ]);
  }
}