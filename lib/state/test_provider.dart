import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:jaspr_riverpod/legacy.dart';

class TestState {
  final bool isLoading;
  final String error;
  final Map<String, dynamic>? tgData;
  final String appScreen;
  final String appMode;
  final List<String> activeChapters;
  final List<String> activeFilters;
  final List<dynamic> selectedQuestions;
  final Map<String, dynamic> typeMarks;

  TestState({
    this.isLoading = true,
    this.error = '',
    this.tgData,
    this.appScreen = 'CHAPTER_SELECTION',
    this.appMode = 'manual',
    this.activeChapters = const [],
    this.activeFilters = const [],
    this.selectedQuestions = const [],
    this.typeMarks = const {},
  });

  TestState copyWith({
    bool? isLoading,
    String? error,
    Map<String, dynamic>? tgData,
    String? appScreen,
    String? appMode,
    List<String>? activeChapters,
    List<String>? activeFilters,
    List<dynamic>? selectedQuestions,
    Map<String, dynamic>? typeMarks,
  }) {
    return TestState(
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      tgData: tgData ?? this.tgData,
      appScreen: appScreen ?? this.appScreen,
      appMode: appMode ?? this.appMode,
      activeChapters: activeChapters ?? this.activeChapters,
      activeFilters: activeFilters ?? this.activeFilters,
      selectedQuestions: selectedQuestions ?? this.selectedQuestions,
      typeMarks: typeMarks ?? this.typeMarks,
    );
  }
}

class TestNotifier extends StateNotifier<TestState> {
  TestNotifier() : super(TestState());

  Future<void> fetchTestData(String? bookId) async {
    if (bookId == null || bookId.isEmpty) {
      state = state.copyWith(error: "Book ID not found in URL", isLoading: false);
      return;
    }

    try {
      state = state.copyWith(isLoading: true, error: '');
      final response = await http.get(Uri.parse('/datas/$bookId.json'));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        state = state.copyWith(tgData: data, isLoading: false);
      } else {
        throw Exception("JSON file not found: $bookId.json");
      }
    } catch (e) {
      state = state.copyWith(error: "Test data not found for Book ID: $bookId", isLoading: false);
    }
  }

  void setScreen(String screen) {
    state = state.copyWith(appScreen: screen);
  }

  void setMode(String mode) {
    state = state.copyWith(appMode: mode, selectedQuestions: []);
  }

  void toggleChapter(String chapter) {
    final list = List<String>.from(state.activeChapters);
    if (list.contains(chapter)) {
      list.remove(chapter);
    } else {
      list.add(chapter);
    }
    state = state.copyWith(activeChapters: list);
  }

  void toggleFilter(String filter) {
    final list = List<String>.from(state.activeFilters);
    if (list.contains(filter)) {
      list.remove(filter);
    } else {
      list.add(filter);
    }
    state = state.copyWith(activeFilters: list);
  }

  void toggleQuestion(dynamic question, String chapterName, String questionType) {
    final list = List<dynamic>.from(state.selectedQuestions);
    final index = list.indexWhere((item) => item['question'] == question);

    if (index >= 0) {
      list.removeAt(index);
    } else {
      list.add({
        'question': question,
        'chapterName': chapterName,
        'questionType': questionType,
      });
    }
    state = state.copyWith(selectedQuestions: list);
  }

  void clearQuestions() {
    state = state.copyWith(selectedQuestions: []);
  }

  void updateTypeMark(String type, dynamic mark) {
    final marks = Map<String, dynamic>.from(state.typeMarks);
    marks[type] = mark;
    state = state.copyWith(typeMarks: marks);
  }
}

final testProvider = StateNotifierProvider<TestNotifier, TestState>((ref) {
  return TestNotifier();
});