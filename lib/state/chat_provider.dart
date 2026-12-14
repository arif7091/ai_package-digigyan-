import 'package:dio/dio.dart';
import 'package:jaspr_riverpod/jaspr_riverpod.dart';
import '../constants/api_urls.dart';
import '../models/chat_model.dart';
import '../services/api_service.dart';
import 'home_provider.dart';

class ChatState {
  final List<ChatMessage> messages;
  final bool isLoading;

  const ChatState({this.messages = const [], this.isLoading = false});

  ChatState copyWith({List<ChatMessage>? messages, bool? isLoading}) {
    return ChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class ChatNotifier extends Notifier<ChatState> {
  final ApiService _apiService = ApiService();

  @override
  ChatState build() => const ChatState();

  Future<void> sendMessage(String userPrompt, {String? bookId}) async {
    if (userPrompt.trim().isEmpty || state.isLoading) return;

    final userMsg = ChatMessage(text: userPrompt, isUser: true);
    state = state.copyWith(messages: [...state.messages, userMsg], isLoading: true);

    try {
      final homeState = ref.read(homeProvider);
      String aiKey = homeState.aiKey;

      if (aiKey.isEmpty) {
        final resolvedBookId = bookId ?? homeState.bookId;
        if (resolvedBookId == null || resolvedBookId.isEmpty) {
          throw Exception("Book ID missing for AI key lookup");
        }
        final aiConfig = await _apiService.getAiKey(resolvedBookId);
        if (!aiConfig.hasValidKey) {
          throw Exception("AI is not active for this book");
        }
        aiKey = aiConfig.apiKey;
      }

      final dio = Dio();
      final response = await dio.post(
        ApiUrls.openAiResponses,
        options: Options(
          headers: {
            "Content-Type": "application/json",
            "Authorization": "Bearer $aiKey",
          },
        ),
        data: {
          "model": "gpt-4.1-mini",
          "input": state.messages
              .map((m) => {"role": m.isUser ? "user" : "assistant", "content": m.text})
              .toList(),
        },
      );

      String replyText = "Hello! How can I help you learn today?";
      final outputData = response.data['output'] as List?;
      if (outputData != null && outputData.isNotEmpty) {
        final contentList = outputData[0]['content'] as List?;
        if (contentList != null) {
          final textItem = contentList.firstWhere(
                (item) => item['type'] == 'output_text',
            orElse: () => null,
          );
          if (textItem != null && textItem['text'] != null) {
            replyText = textItem['text'].toString();
          }
        }
      }

      final aiMsg = ChatMessage(text: replyText, isUser: false);
      state = state.copyWith(messages: [...state.messages, aiMsg], isLoading: false);
    } catch (e) {
      final errorMsg = ChatMessage(
        text: "Sorry, AI assistant is currently unavailable for this book.",
        isUser: false,
      );
      state = state.copyWith(messages: [...state.messages, errorMsg], isLoading: false);
    }
  }
}

final chatProvider = NotifierProvider<ChatNotifier, ChatState>(
  ChatNotifier.new,
);