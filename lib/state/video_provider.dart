import 'package:jaspr_riverpod/legacy.dart';

import '../services/api_service.dart';

class VideoState {
  final bool isLoading;
  final String error;
  final String bookName;
  final List<dynamic> chapters;
  final Map<String, dynamic>? selectedChapter;

  VideoState({
    this.isLoading = true,
    this.error = '',
    this.bookName = '',
    this.chapters = const [],
    this.selectedChapter,
  });

  VideoState copyWith({
    bool? isLoading,
    String? error,
    String? bookName,
    List<dynamic>? chapters,
    Map<String, dynamic>? selectedChapter,
  }) {
    return VideoState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      bookName: bookName ?? this.bookName,
      chapters: chapters ?? this.chapters,
      selectedChapter: selectedChapter ?? this.selectedChapter,
    );
  }
}

class VideoNotifier extends StateNotifier<VideoState> {
  VideoNotifier() : super(VideoState());

  final apiService = ApiService();

  Future<void> fetchChapterVideos(String bookId) async {
    try {
      state = state.copyWith(isLoading: true, error: '');
      final data = await apiService.getChapterVideo(bookId);

      final animationDataList = data['PR_ANIMATION_DATA'] as List?;
      if (animationDataList == null || animationDataList.isEmpty) {
        state = state.copyWith(isLoading: false, error: 'No animation data found');
        return;
      }

      final animationData = animationDataList[0];
      final bookName = animationData['bookName']?.toString() ?? '';
      final chapterList = animationData['chapters'] as List? ?? [];

      state = state.copyWith(
        isLoading: false,
        bookName: bookName,
        chapters: chapterList,
        selectedChapter: chapterList.isNotEmpty ? chapterList[0] : null,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Failed to load videos: $e');
    }
  }

  void selectChapter(Map<String, dynamic> chapter) {
    state = state.copyWith(selectedChapter: chapter);
  }
}

final videoProvider = StateNotifierProvider<VideoNotifier, VideoState>((ref) {
  return VideoNotifier();
});