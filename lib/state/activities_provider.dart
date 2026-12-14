import 'package:jaspr_riverpod/jaspr_riverpod.dart';
import '../services/api_service.dart';

class ActivitiesState {
  final bool isLoading;
  final String error;
  final Map<String, dynamic>? bookData;
  final List<dynamic> chapters;
  final int selectedChapterIndex;
  final int selectedActivityIndex;

  const ActivitiesState({
    this.isLoading = true,
    this.error = '',
    this.bookData,
    this.chapters = const [],
    this.selectedChapterIndex = 0,
    this.selectedActivityIndex = 0,
  });

  ActivitiesState copyWith({
    bool? isLoading,
    String? error,
    Map<String, dynamic>? bookData,
    List<dynamic>? chapters,
    int? selectedChapterIndex,
    int? selectedActivityIndex,
  }) {
    return ActivitiesState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      bookData: bookData ?? this.bookData,
      chapters: chapters ?? this.chapters,
      selectedChapterIndex: selectedChapterIndex ?? this.selectedChapterIndex,
      selectedActivityIndex: selectedActivityIndex ?? this.selectedActivityIndex,
    );
  }
}

class ActivitiesNotifier extends Notifier<ActivitiesState> {
  final ApiService _apiService = ApiService();

  @override
  ActivitiesState build() => const ActivitiesState();

  Future<void> fetchActivities(String bookId) async {
    try {
      state = state.copyWith(isLoading: true, error: '');
      final response = await _apiService.getActivities(bookId);

      final activityDataList = response['PR_ACTIVITY_DATA'] as List?;
      if (activityDataList == null || activityDataList.isEmpty) {
        state = state.copyWith(isLoading: false, error: 'No activity data found');
        return;
      }

      final bookData = Map<String, dynamic>.from(activityDataList[0]);
      final chapters = bookData['chapters'] as List? ?? [];

      state = state.copyWith(
        isLoading: false,
        bookData: bookData,
        chapters: chapters,
        selectedChapterIndex: 0,
        selectedActivityIndex: 0,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Failed to load activities: $e');
    }
  }

  void selectChapter(int chapterIndex) {
    state = state.copyWith(selectedChapterIndex: chapterIndex, selectedActivityIndex: 0);
  }

  void selectActivity(int chapterIndex, int activityIndex) {
    state = state.copyWith(selectedChapterIndex: chapterIndex, selectedActivityIndex: activityIndex);
  }
}

final activitiesProvider = NotifierProvider<ActivitiesNotifier, ActivitiesState>(
  ActivitiesNotifier.new,
);