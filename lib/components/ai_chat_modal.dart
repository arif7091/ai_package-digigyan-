import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_riverpod/jaspr_riverpod.dart';
import '../constants/api_urls.dart';
import '../state/chat_provider.dart';

class AiChatModal extends StatefulComponent {
  final VoidCallback onClose;

  const AiChatModal({super.key, required this.onClose});

  @override
  State<AiChatModal> createState() => _AiChatModalState();
}

class _AiChatModalState extends State<AiChatModal> {
  String _inputText = '';

  void _handleSend(ChatNotifier notifier, bool isLoading) {
    final trimmed = _inputText.trim();
    if (trimmed.isEmpty || isLoading) return;
    notifier.sendMessage(trimmed);
    setState(() => _inputText = '');
  }

  @override
  Component build(BuildContext context) {
    final chatState = context.watch(chatProvider);
    final notifier = context.read(chatProvider.notifier);

    return div(
      classes: 'fixed inset-0 z-50 flex items-end sm:items-center justify-center bg-slate-900/50 backdrop-blur-xs p-0 sm:p-4',
      [
        div(
          classes: 'w-full sm:max-w-md h-[85vh] sm:h-[560px] bg-white rounded-t-3xl sm:rounded-3xl shadow-2xl border border-slate-200 flex flex-col overflow-hidden',
          [
            // Header
            div(
              classes: 'bg-slate-900 px-5 py-4 flex items-center justify-between border-b border-slate-800 shrink-0',
              [
                div(classes: 'flex items-center gap-3', [
                  div(
                    classes: 'w-8 h-8 rounded-lg bg-gradient-to-br from-indigo-500 to-purple-600 flex items-center justify-center text-white text-sm font-black shadow-md',
                    [text('✨')],
                  ),
                  div([
                    h3(classes: 'text-sm font-black text-white tracking-wide', [text('${AppInfo.appName} AI')]),
                    p(classes: 'text-[10px] font-bold text-slate-400 uppercase tracking-widest', [text('Learning Assistant')]),
                  ]),
                ]),
                button(
                  type: ButtonType.button,
                  onClick: component.onClose,
                  classes: 'w-8 h-8 rounded-xl bg-white/10 hover:bg-white/20 text-white flex items-center justify-center text-sm font-bold transition-colors cursor-pointer',
                  [text('✕')],
                ),
              ],
            ),

            // Messages Area
            div(classes: 'flex-1 overflow-y-auto p-4 space-y-3 bg-slate-50 custom-scrollbar', [
              if (chatState.messages.isEmpty)
                div(
                  classes: 'p-4 rounded-2xl bg-indigo-50 border border-indigo-100 text-sm font-semibold text-slate-700 leading-relaxed',
                  [text('Hi there! 👋 I am your ${AppInfo.appName} AI Assistant. How can I help you today?')],
                ),

              for (var msg in chatState.messages)
                div(
                  classes: msg.isUser
                      ? 'ml-auto max-w-[82%] px-4 py-2.5 rounded-2xl rounded-br-xs bg-indigo-600 text-white text-sm font-medium leading-relaxed shadow-xs break-words whitespace-pre-wrap'
                      : 'mr-auto max-w-[82%] px-4 py-2.5 rounded-2xl rounded-bl-xs bg-white border border-slate-200 text-slate-800 text-sm font-medium leading-relaxed shadow-xs break-words whitespace-pre-wrap',
                  [text(msg.text)],
                ),

              if (chatState.isLoading)
                div(
                  classes: 'mr-auto px-4 py-2.5 rounded-2xl rounded-bl-xs bg-white border border-slate-200 text-slate-500 text-xs font-bold flex items-center gap-2 shadow-xs w-fit',
                  [
                    span(classes: 'w-2 h-2 rounded-full bg-indigo-500 animate-bounce', []),
                    text('Thinking...'),
                  ],
                ),
            ]),

            // Input Area
            div(classes: 'p-3 bg-white border-t border-slate-200 flex items-center gap-2 shrink-0', [
              input(
                type: InputType.text,
                value: _inputText,
                classes: 'flex-1 px-4 py-2.5 text-sm font-semibold text-slate-800 bg-slate-50 border border-slate-200 rounded-xl outline-none focus:border-indigo-500 focus:bg-white transition-all',
                attributes: {'placeholder': 'Type your question...'},
                onInput: (val) => setState(() => _inputText = val?.toString() ?? ''),
                events: {
                  'keydown': (e) {
                    dynamic ev = e;
                    if (ev.key == 'Enter') {
                      ev.preventDefault();
                      _handleSend(notifier, chatState.isLoading);
                    }
                  },
                },
              ),
              button(
                type: ButtonType.button,
                disabled: chatState.isLoading || _inputText.trim().isEmpty,
                onClick: () => _handleSend(notifier, chatState.isLoading),
                classes: 'px-4 py-2.5 rounded-xl bg-indigo-600 hover:bg-indigo-700 disabled:opacity-50 disabled:cursor-not-allowed text-white text-sm font-black shadow-sm transition-all cursor-pointer shrink-0',
                [text('Send')],
              ),
            ]),
          ],
        ),
      ],
    );
  }
}