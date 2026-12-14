import 'package:jaspr_riverpod/legacy.dart';
import '../services/api_service.dart';

class FlipBookState {
  final bool isLoading;
  final String error;
  final Map<String, dynamic>? ebook;

  FlipBookState({
    this.isLoading = true,
    this.error = '',
    this.ebook,
  });

  FlipBookState copyWith({
    bool? isLoading,
    String? error,
    Map<String, dynamic>? ebook,
  }) {
    return FlipBookState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      ebook: ebook ?? this.ebook,
    );
  }
}

class FlipBookNotifier extends StateNotifier<FlipBookState> {
  FlipBookNotifier() : super(FlipBookState());
  final _api = ApiService();

  Future<void> loadEbook(String? bookId) async {
    if (bookId == null || bookId.isEmpty) {
      state = state.copyWith(isLoading: false, error: 'Book ID not found in URL');
      return;
    }
    try {
      state = state.copyWith(isLoading: true, error: '');
      final data = await _api.getEbookRaw(bookId);
      final list = data?['PR_EBOOK_DATA'] as List?;

      if (list == null || list.isEmpty) {
        state = state.copyWith(isLoading: false, error: 'Book data not found');
        return;
      }
      state = state.copyWith(
        isLoading: false,
        ebook: Map<String, dynamic>.from(list[0]),
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Unable to load flip book');
    }
  }
}

final flipBookProvider = StateNotifierProvider<FlipBookNotifier, FlipBookState>((ref) {
  return FlipBookNotifier();
});