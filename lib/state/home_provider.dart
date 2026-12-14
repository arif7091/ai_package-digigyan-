import 'package:jaspr_riverpod/jaspr_riverpod.dart';
import '../models/ebook_model.dart';
import '../services/api_service.dart';

class HomeState {
  final bool isLoading;
  final String error;
  final EbookConfig? bookConfig;
  final bool isAiKey;
  final String aiKey;
  final String? bookId;
  final bool isChatOpen;

  const HomeState({
    this.isLoading = true,
    this.error = '',
    this.isChatOpen = false,
    this.bookConfig,
    this.isAiKey = false,
    this.aiKey = '',
    this.bookId,
  });

  HomeState copyWith({
    bool? isLoading,
    String? error,
    EbookConfig? bookConfig,
    bool? isAiKey,
    String? aiKey,
    String? bookId,
    bool? isChatOpen,
  }) {
    return HomeState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      bookConfig: bookConfig ?? this.bookConfig,
      isAiKey: isAiKey ?? this.isAiKey,
      aiKey: aiKey ?? this.aiKey,
      bookId: bookId ?? this.bookId,
      isChatOpen: isChatOpen ?? this.isChatOpen,
    );
  }
}

class HomeNotifier extends Notifier<HomeState> {
  final ApiService _apiService = ApiService();

  @override
  HomeState build() => const HomeState();

  Future<void> loadData(String? bookId) async {
    if (bookId == null || bookId.trim().isEmpty) {
      state = state.copyWith(isLoading: false, error: "Book ID not found in URL");
      return;
    }

    state = state.copyWith(isLoading: true, error: "", bookId: bookId);

    try {
      final results = await Future.wait([
        _apiService.getEbook(bookId),
        _apiService.getAiKey(bookId),
      ]);

      final ebookResponse = results[0] as EbookResponse?;
      final aiConfig = results[1] as AiKeyConfig;

      EbookConfig? config;
      if (ebookResponse?.ebookData != null && ebookResponse!.ebookData!.isNotEmpty) {
        config = ebookResponse.ebookData![0].config;
      }

      state = state.copyWith(
        isLoading: false,
        bookConfig: config,
        isAiKey: aiConfig.hasValidKey,
        aiKey: aiConfig.apiKey,
      );
    } catch (err) {
      state = state.copyWith(
        isLoading: false,
        error: "Unable to load book data: $err",
      );
    }
  }

  void toggleChat(bool isOpen) {
    state = state.copyWith(isChatOpen: isOpen);
  }
}

final homeProvider = NotifierProvider<HomeNotifier, HomeState>(
  HomeNotifier.new,
);