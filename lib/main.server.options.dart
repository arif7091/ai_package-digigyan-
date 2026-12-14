// dart format off
// ignore_for_file: type=lint

// GENERATED FILE, DO NOT MODIFY
// Generated with jaspr_builder

import 'package:jaspr/server.dart';
import 'package:ai_package/constants/theme.dart' as _theme;
import 'package:ai_package/pages/ai_page.dart' as _ai_page;
import 'package:ai_package/pages/answer_key_page.dart' as _answer_key_page;
import 'package:ai_package/pages/chat_page.dart' as _chat_page;
import 'package:ai_package/pages/explore_activities_page.dart'
    as _explore_activities_page;
import 'package:ai_package/pages/flip_book_page.dart' as _flip_book_page;
import 'package:ai_package/pages/home_page.dart' as _home_page;
import 'package:ai_package/pages/lesson_plan_page.dart' as _lesson_plan_page;
import 'package:ai_package/pages/ppt_generator_page.dart'
    as _ppt_generator_page;
import 'package:ai_package/pages/test_generator_page.dart'
    as _test_generator_page;
import 'package:ai_package/pages/video_page.dart' as _video_page;
import 'package:ai_package/pages/worksheet_page.dart' as _worksheet_page;

/// Default [ServerOptions] for use with your Jaspr project.
///
/// Use this to initialize Jaspr **before** calling [runApp].
///
/// Example:
/// ```dart
/// import 'main.server.options.dart';
///
/// void main() {
///   Jaspr.initializeApp(
///     options: defaultServerOptions,
///   );
///
///   runApp(...);
/// }
/// ```
ServerOptions get defaultServerOptions => ServerOptions(
  clientId: 'main.client.dart.js',
  clients: {
    _ai_page.AiPage: ClientTarget<_ai_page.AiPage>(
      'ai_page',
      params: __ai_pageAiPage,
    ),
    _answer_key_page.AnswerKeyPage:
        ClientTarget<_answer_key_page.AnswerKeyPage>(
          'answer_key_page',
          params: __answer_key_pageAnswerKeyPage,
        ),
    _chat_page.ChatPage: ClientTarget<_chat_page.ChatPage>(
      'chat_page',
      params: __chat_pageChatPage,
    ),
    _explore_activities_page.ExploreActivitiesPage:
        ClientTarget<_explore_activities_page.ExploreActivitiesPage>(
          'explore_activities_page',
          params: __explore_activities_pageExploreActivitiesPage,
        ),
    _flip_book_page.FlipBookPage: ClientTarget<_flip_book_page.FlipBookPage>(
      'flip_book_page',
      params: __flip_book_pageFlipBookPage,
    ),
    _home_page.HomePage: ClientTarget<_home_page.HomePage>(
      'home_page',
      params: __home_pageHomePage,
    ),
    _lesson_plan_page.LessonPlanPage:
        ClientTarget<_lesson_plan_page.LessonPlanPage>(
          'lesson_plan_page',
          params: __lesson_plan_pageLessonPlanPage,
        ),
    _ppt_generator_page.PptGeneratorPage:
        ClientTarget<_ppt_generator_page.PptGeneratorPage>(
          'ppt_generator_page',
          params: __ppt_generator_pagePptGeneratorPage,
        ),
    _test_generator_page.TestGeneratorPage:
        ClientTarget<_test_generator_page.TestGeneratorPage>(
          'test_generator_page',
          params: __test_generator_pageTestGeneratorPage,
        ),
    _video_page.VideoPage: ClientTarget<_video_page.VideoPage>(
      'video_page',
      params: __video_pageVideoPage,
    ),
    _worksheet_page.WorksheetPage: ClientTarget<_worksheet_page.WorksheetPage>(
      'worksheet_page',
      params: __worksheet_pageWorksheetPage,
    ),
  },
  styles: () => [..._theme.styles],
);

Map<String, Object?> __ai_pageAiPage(_ai_page.AiPage c) => {'bookId': c.bookId};
Map<String, Object?> __answer_key_pageAnswerKeyPage(
  _answer_key_page.AnswerKeyPage c,
) => {'bookId': c.bookId, 'chapterId': c.chapterId};
Map<String, Object?> __chat_pageChatPage(_chat_page.ChatPage c) => {
  'bookId': c.bookId,
  'chapterId': c.chapterId,
};
Map<String, Object?> __explore_activities_pageExploreActivitiesPage(
  _explore_activities_page.ExploreActivitiesPage c,
) => {'bookId': c.bookId};
Map<String, Object?> __flip_book_pageFlipBookPage(
  _flip_book_page.FlipBookPage c,
) => {'bookId': c.bookId};
Map<String, Object?> __home_pageHomePage(_home_page.HomePage c) => {
  'bookId': c.bookId,
};
Map<String, Object?> __lesson_plan_pageLessonPlanPage(
  _lesson_plan_page.LessonPlanPage c,
) => {'bookId': c.bookId, 'chapterId': c.chapterId};
Map<String, Object?> __ppt_generator_pagePptGeneratorPage(
  _ppt_generator_page.PptGeneratorPage c,
) => {'bookId': c.bookId, 'chapterId': c.chapterId};
Map<String, Object?> __test_generator_pageTestGeneratorPage(
  _test_generator_page.TestGeneratorPage c,
) => {'bookId': c.bookId};
Map<String, Object?> __video_pageVideoPage(_video_page.VideoPage c) => {
  'bookId': c.bookId,
};
Map<String, Object?> __worksheet_pageWorksheetPage(
  _worksheet_page.WorksheetPage c,
) => {'bookId': c.bookId, 'chapterId': c.chapterId};
