import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_router/jaspr_router.dart';
import 'package:jaspr_riverpod/jaspr_riverpod.dart';
import '../state/home_provider.dart';
import '../components/ai_chat_modal.dart';

@client
class HomePage extends StatefulComponent {
  final String? bookId;

  const HomePage({super.key, this.bookId});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _hasFetched = false;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      Future.microtask(() {
        if (!_hasFetched) {
          _hasFetched = true;
          context.read(homeProvider.notifier).loadData(component.bookId);
        }
      });
    }
  }

  @override
  Component build(BuildContext context) {
    final state = context.watch(homeProvider);
    final notifier = context.read(homeProvider.notifier);

    return main_(classes: 'page-wrap', [
      nav(classes: 'navbar', [
        div(classes: 'logocontainer', [
          img(src: '/assets/logo 3d.png', alt: 'DigiGyan Logo')
        ]),
        div(classes: 'contact-container', [
          a(
              href: 'tel:+919258112078',
              classes: 'contact-link bg-transparent border-none p-0 cursor-pointer',
              [
                span(classes: 'call-icon-circle', [img(src: '/assets/caller tune icon.png', alt: 'Call')]),
                span(classes: 'contact-text', [
                  span(classes: 'label', [text('Contact for support')]),
                  span(classes: 'number', [text('+91 92581 12078')])
                ])
              ]
          )
        ])
      ]),

      div(classes: 'backgrnd', [
        div(classes: 'desktop-content', [

          section(classes: 'book-section', [
            if (state.isLoading)
              div(classes: 'book-loading', [text('Loading...')]),

            if (!state.isLoading && state.error.isNotEmpty)
              div(classes: 'book-error', [text(state.error)]),

            if (!state.isLoading && state.error.isEmpty && state.bookConfig?.coverPage != null)
              img(
                  classes: 'main-image',
                  src: state.bookConfig!.coverPage!,
                  alt: state.bookConfig?.bookName ?? 'Book Cover'
              ),
          ]),

          section(classes: 'purple-section', [
            img(classes: 'purple-bg', src: '/assets/blue background (1).png', alt: ''),

            div(classes: 'purple-card-content bg-transparent shadow-none backdrop-blur-none', [

              div(classes: 'tools-wrapper ${state.isAiKey ? "has-ai" : "no-ai"}', [
                div(classes: 'learning-tools', [
                  _buildToolButton(context, component.bookId, '/flip-book', '/assets/row 1.png', 'Flip Book', state.isLoading),
                  _buildToolButton(context, component.bookId, '/video', '/assets/row 2.png', 'Watch Video', state.isLoading),
                  _buildToolButton(context, component.bookId, '/explore-activities', '/assets/row 3.png', 'Explore Activities', state.isLoading),
                  _buildToolButton(context, component.bookId, '/test-generator', '/assets/row 4 (2).png', 'Test Generator', state.isLoading),
                ]),

                if (state.isAiKey)
                  div(classes: 'tools-side-image', [
                    a(
                        href: component.bookId != null ? '/ai?bookid=${component.bookId}' : '#',
                        classes: 'ai-link bg-transparent border-none p-0 cursor-pointer shadow-none',
                        [
                          img(classes: 'ai-robot-img', src: '/assets/aiii.png', alt: 'AI Advisor')
                        ]
                    )
                  ])
              ]),

              div(classes: 'class-subject-pill-dynamic', [
                div(classes: 'csp-icon', [img(src: '/assets/classss.png', alt: 'Class')]),
                div(classes: 'csp-class', [
                  span(classes: 'label', [text('Class:')]),
                  span(classes: 'value', [text(state.isLoading ? "..." : state.bookConfig?.className ?? "--")])
                ]),

                div(classes: 'divider', []),

                div(classes: 'csp-icon', [img(src: '/assets/subjectss.png', alt: 'Subject')]),
                div(classes: 'csp-subject', [
                  span(classes: 'label', [text('Subject:')]),
                  span(classes: 'value', [text(state.isLoading ? "..." : state.bookConfig?.subject ?? "--")])
                ])
              ])

            ])
          ])

        ])
      ]),

      div(classes: 'bottom-grass', [
        img(src: '/assets/image 6 (3).png', alt: 'grass', classes: 'h-[200px]')
      ]),

      if (state.isChatOpen)
        AiChatModal(
          onClose: () => notifier.toggleChat(false),
        ),
    ]);
  }

  void _openBookPage(BuildContext context, String? bookId, String path) {
    if (bookId == null) return;
    Router.of(context).push('$path?bookid=$bookId');
  }

  Component _buildToolButton(
      BuildContext context,
      String? bookId,
      String path,
      String iconSrc,
      String altText,
      bool isLoading
      ) {

    final bool isDisabled = bookId == null || isLoading;

    return a(
        href: isDisabled ? '#' : '$path?bookid=$bookId',
        classes: 'tool-link bg-transparent border-none p-0 cursor-pointer shadow-none ${isDisabled ? "opacity-50 pointer-events-none" : ""}',
        [
          img(classes: 'tool-card', src: iconSrc, alt: altText)
        ]
    );
  }
}