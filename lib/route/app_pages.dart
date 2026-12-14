import 'package:ai_package/pages/flip_book_page.dart';
import 'package:jaspr_router/jaspr_router.dart';
import '../pages/ai_page.dart';
import '../pages/answer_key_page.dart';
import '../pages/chat_page.dart';
import '../pages/explore_activities_page.dart';
import '../pages/home_page.dart';
import '../pages/lesson_plan_page.dart';
import '../pages/ppt_generator_page.dart';
import '../pages/test_generator_page.dart';
import '../pages/video_page.dart';
import '../pages/worksheet_page.dart';
import 'app_routes.dart';

class AppPages {
  static final routes = [
    Route(
      path: Routes.HOME,
      title: 'DigiGyan',
      builder: (context, state) {
        final String? bookId = state.queryParams['bookid'];
        return HomePage(bookId: bookId);
      },
    ),
    Route(
      path: Routes.FLIPBOOK,
      title: 'Flip Book - DigiGyan',
      builder: (context, state) {
        final String? bookId = state.queryParams['bookid'];
        return FlipBookPage(bookId: bookId);
      },
    ),

    Route(
      path: Routes.EXPLORE_ACTIVITIES,
      title: 'Explore Activities - DigiGyan',
      builder: (context, state) {
        final String? bookId = state.queryParams['bookid'];
        return ExploreActivitiesPage(bookId: bookId);
      },
    ),
    Route(
      path: Routes.AI_ADVISOR,
      title: 'AI Advisor - DigiGyan',
      builder: (context, state) {
        final String? bookId = state.queryParams['bookid'];
        return AiPage(bookId: bookId);
      },
    ),
    Route(
      path: Routes.AI_CHAT,
      title: 'PDF AI Assistant',
      builder: (context, state) {
        final String? bookId = state.queryParams['bookid'];
        final String? chapterId = state.queryParams['chapter'];
        return ChatPage(bookId: bookId, chapterId: chapterId);
      },
    ),
    Route(
      path:Routes.WORKSHEET,
      title: 'Worksheet - AI Generator',
      builder: (context, state) {
        final String? bookId = state.queryParams['bookid'];
        final String? chapterId = state.queryParams['chapter'];
        return WorksheetPage(bookId: bookId, chapterId: chapterId);
      },
    ),
    Route(
      path:Routes.ANSWERKEYGENERATOR,
      title: 'Answer Key Generator',
      builder: (context, state) {
        final String? bookId = state.queryParams['bookid'];
        final String? chapterId = state.queryParams['chapter'];
        return AnswerKeyPage(bookId: bookId, chapterId: chapterId);
      },
    ),
    Route(
      path:Routes.PPTGENERATOR,
      title: 'PPT Generator',
      builder: (context, state) {
        final String? bookId = state.queryParams['bookid'];
        final String? chapterId = state.queryParams['chapter'];
        return PptGeneratorPage(bookId: bookId, chapterId: chapterId);
      },
    ),
    Route(
      path: Routes.LESSONPLAN,
      title: 'Lesson Plan',
      builder: (context, state) {
        final String? bookId = state.queryParams['bookid'];
        final String? chapterId = state.queryParams['chapter'];
        return LessonPlanPage(bookId: bookId, chapterId: chapterId);
      },
    ),
    Route(
      path: Routes.VIDEO,
      title: 'Watch Video - DigiGyan',
      builder: (context, state) {
        final String? bookId = state.queryParams['bookid'];
        return VideoPage(bookId: bookId);
      },
    ),
    Route(
      path: Routes.TEST_GENERATOR,
      title: 'Test Generator - DigiGyan',
      builder: (context, state) {
        final String? bookId = state.queryParams['bookid'];
        return TestGeneratorPage(bookId: bookId);
      },
    ),
  ];
}