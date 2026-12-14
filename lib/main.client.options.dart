// dart format off
// ignore_for_file: type=lint

// GENERATED FILE, DO NOT MODIFY
// Generated with jaspr_builder

import 'package:jaspr/client.dart';

import 'package:ai_package/pages/ai_page.dart' deferred as _ai_page;
import 'package:ai_package/pages/answer_key_page.dart'
    deferred as _answer_key_page;
import 'package:ai_package/pages/chat_page.dart' deferred as _chat_page;
import 'package:ai_package/pages/explore_activities_page.dart'
    deferred as _explore_activities_page;
import 'package:ai_package/pages/flip_book_page.dart'
    deferred as _flip_book_page;
import 'package:ai_package/pages/home_page.dart' deferred as _home_page;
import 'package:ai_package/pages/lesson_plan_page.dart'
    deferred as _lesson_plan_page;
import 'package:ai_package/pages/ppt_generator_page.dart'
    deferred as _ppt_generator_page;
import 'package:ai_package/pages/test_generator_page.dart'
    deferred as _test_generator_page;
import 'package:ai_package/pages/video_page.dart' deferred as _video_page;
import 'package:ai_package/pages/worksheet_page.dart'
    deferred as _worksheet_page;

/// Default [ClientOptions] for use with your Jaspr project.
///
/// Use this to initialize Jaspr **before** calling [runApp].
///
/// Example:
/// ```dart
/// import 'main.client.options.dart';
///
/// void main() {
///   Jaspr.initializeApp(
///     options: defaultClientOptions,
///   );
///
///   runApp(...);
/// }
/// ```
ClientOptions get defaultClientOptions => ClientOptions(
  clients: {
    'ai_page': ClientLoader(
      (p) => _ai_page.AiPage(bookId: p['bookId'] as String?),
      loader: _ai_page.loadLibrary,
    ),
    'answer_key_page': ClientLoader(
      (p) => _answer_key_page.AnswerKeyPage(
        bookId: p['bookId'] as String?,
        chapterId: p['chapterId'] as String?,
      ),
      loader: _answer_key_page.loadLibrary,
    ),
    'chat_page': ClientLoader(
      (p) => _chat_page.ChatPage(
        bookId: p['bookId'] as String?,
        chapterId: p['chapterId'] as String?,
      ),
      loader: _chat_page.loadLibrary,
    ),
    'explore_activities_page': ClientLoader(
      (p) => _explore_activities_page.ExploreActivitiesPage(
        bookId: p['bookId'] as String?,
      ),
      loader: _explore_activities_page.loadLibrary,
    ),
    'flip_book_page': ClientLoader(
      (p) => _flip_book_page.FlipBookPage(bookId: p['bookId'] as String?),
      loader: _flip_book_page.loadLibrary,
    ),
    'home_page': ClientLoader(
      (p) => _home_page.HomePage(bookId: p['bookId'] as String?),
      loader: _home_page.loadLibrary,
    ),
    'lesson_plan_page': ClientLoader(
      (p) => _lesson_plan_page.LessonPlanPage(
        bookId: p['bookId'] as String?,
        chapterId: p['chapterId'] as String?,
      ),
      loader: _lesson_plan_page.loadLibrary,
    ),
    'ppt_generator_page': ClientLoader(
      (p) => _ppt_generator_page.PptGeneratorPage(
        bookId: p['bookId'] as String?,
        chapterId: p['chapterId'] as String?,
      ),
      loader: _ppt_generator_page.loadLibrary,
    ),
    'test_generator_page': ClientLoader(
      (p) => _test_generator_page.TestGeneratorPage(
        bookId: p['bookId'] as String?,
      ),
      loader: _test_generator_page.loadLibrary,
    ),
    'video_page': ClientLoader(
      (p) => _video_page.VideoPage(bookId: p['bookId'] as String?),
      loader: _video_page.loadLibrary,
    ),
    'worksheet_page': ClientLoader(
      (p) => _worksheet_page.WorksheetPage(
        bookId: p['bookId'] as String?,
        chapterId: p['chapterId'] as String?,
      ),
      loader: _worksheet_page.loadLibrary,
    ),
  },
);
