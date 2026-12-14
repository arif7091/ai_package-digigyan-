import 'package:dio/dio.dart';
import 'package:jaspr_riverpod/legacy.dart';

import '../constants/api_urls.dart';

class AiPageState {
  final bool isLoading;
  final bool loadingChat;
  final String error;
  final List<dynamic> chapterList;
  final int? expandedChapter;

  AiPageState({
    this.isLoading = false,
    this.loadingChat = false,
    this.error = '',
    this.chapterList = const [],
    this.expandedChapter,
  });

  AiPageState copyWith({
    bool? isLoading,
    bool? loadingChat,
    String? error,
    List<dynamic>? chapterList,
    int? expandedChapter,
    bool clearExpanded = false,
  }) {
    return AiPageState(
      isLoading: isLoading ?? this.isLoading,
      loadingChat: loadingChat ?? this.loadingChat,
      error: error ?? this.error,
      chapterList: chapterList ?? this.chapterList,
      expandedChapter: clearExpanded ? null : (expandedChapter ?? this.expandedChapter),
    );
  }
}

class AiPageNotifier extends StateNotifier<AiPageState> {
  AiPageNotifier() : super(AiPageState());

  Future<void> fetchChapters(String? bookId) async {
    if (bookId == null) return;
    state = state.copyWith(isLoading: true, error: '');
    try {
      final res = await Dio().post(
          ApiUrls.aiChapterList,
          data: {"PR_BOOK_ID": bookId}
      );
      state = state.copyWith(isLoading: false, chapterList: res.data['DATA'] ?? []);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Unable to load chapters. Please try again.');
    }
  }

  void toggleChapter(int index) {
    if (state.expandedChapter == index) {
      state = state.copyWith(clearExpanded: true);
    } else {
      state = state.copyWith(expandedChapter: index);
    }
  }
  Future<String?> handleAiTools(String bookId, dynamic chapter) async {
    try {
      final chapterId = chapter is Map ? chapter['PR_ID'] : chapter;

      final res = await Dio().post(
          ApiUrls.chapterPdfKey,
          data: {
              "PR_BOOK": bookId.toString(),
              "PR_CHAPTER_ID": chapterId.toString(),
          }
      );

      final responseData = res.data;
      if (responseData['STATUS'] == "SUCCESS") {
        final pdfKey = responseData['DATA']?['PR_PDF_KEY'];
        return pdfKey?.toString();
      }
    } catch (e) {
      print("API Error: $e");
    }
    return null;
  }

}

final aiPageProvider = StateNotifierProvider.autoDispose<AiPageNotifier, AiPageState>((ref) => AiPageNotifier());