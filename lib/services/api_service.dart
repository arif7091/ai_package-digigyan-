import 'package:dio/dio.dart';
import '../constants/api_urls.dart';
import '../models/chapter_model.dart';
import '../models/ebook_model.dart';

class AiKeyConfig {
  final bool isActive;
  final String apiKey;

  const AiKeyConfig({
    required this.isActive,
    required this.apiKey,
  });

  bool get hasValidKey => isActive && apiKey.trim().isNotEmpty;
}

class ApiService {
  late final Dio _dio;

  ApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: ApiUrls.publicationEngineBaseUrl,
      headers: {
        "Content-Type": "application/json",
      },
    ));
  }

  Future<EbookResponse?> getEbook(String bookId) async {
    try {
      final response = await _dio.post(
        ApiUrls.ebookJsonData,
        data: {
          "PR_BOOK_ID": bookId,
        },
      );

      print("Ebook API Response: ${response.data}");
      return EbookResponse.fromJson(response.data);
    } catch (e) {
      print("Ebook API Error: $e");
      return null;
    }
  }

  Future getEbookRaw(String bookId) async {
    try {
      final response = await _dio.post(
        ApiUrls.ebookJsonData,
        data: {
          "PR_BOOK_ID": bookId,
        },
      );
      if (response.data != null) {
        return Map<String, dynamic>.from(response.data);
      }
      return null;
    } catch (e) {
      print("Ebook Raw API Error: $e");
      return null;
    }
  }

  Future<AiKeyConfig> getAiKey(dynamic bookId) async {
    try {
      final parsedBookId = int.tryParse(bookId.toString()) ?? bookId;
      final response = await _dio.post(
        ApiUrls.aiKey,
        data: {
          "PR_BOOK_ID": parsedBookId,
        },
        options: Options(
          headers: {"Accept": "application/json"},
        ),
      );

      final data = response.data;
      if (data is Map && data['STATUS'] == 'SUCCESS' && data['DATA'] is Map) {
        final aiData = data['DATA'] as Map;
        final isActive = aiData['PR_AI_IS_ACTIVE'] == true;
        final key = aiData['PR_AI_KEY']?.toString().trim() ?? '';
        return AiKeyConfig(
          isActive: isActive,
          apiKey: isActive ? key : '',
        );
      }
      return const AiKeyConfig(isActive: false, apiKey: '');
    } catch (e) {
      print("AI Key API Error: $e");
      return const AiKeyConfig(isActive: false, apiKey: '');
    }
  }

  Future<List<ChapterModel>> getChapters(String bookId) async {
    try {
      final response = await _dio.post(
        ApiUrls.aiChapterList,
        data: {
            "PR_BOOK": bookId,
        },
      );

      final data = response.data;
      if (data != null && data['DATA'] != null) {
        return (data['DATA'] as List)
            .map((v) => ChapterModel.fromJson(v))
            .toList();
      }
      return [];
    } catch (e) {
      print("Chapter List API Error: $e");
      return [];
    }
  }

  Future<String?> getPdfKey(dynamic chapterId) async {
    try {
      final parsedChapterId = int.tryParse(chapterId.toString()) ?? chapterId;
      final response = await _dio.post(
        ApiUrls.chapterPdfKey,
        data: {
          "PR_CHAPTER_ID": parsedChapterId,
        },
        options: Options(
          headers: {"Accept": "application/json"},
        ),
      );

      final data = response.data;
      if (data is Map && data['STATUS'] == 'SUCCESS' && data['DATA'] is Map) {
        final pdfKey = data['DATA']['PR_PDF_KEY']?.toString().trim();
        if (pdfKey != null && pdfKey.isNotEmpty) {
          return pdfKey;
        }
      }
      return null;
    } catch (e) {
      print("PDF Key API Error: $e");
      return null;
    }
  }

  Future getChapterVideo(String bookId) async {
    try {
      final response = await _dio.post(
        ApiUrls.animationJsonData,
        data: {
          "PR_BOOK_ID": bookId,
          "PR_PUBLICATION": AppInfo.publication,
        },
      );

      print("Video API Response: ${response.data}");
      return response.data as Map<String, dynamic>;
    } catch (e) {
      print("Video API Error: $e");
      throw Exception("Failed to load videos: $e");
    }
  }

  Future getActivities(String bookId) async {
    try {
      final response = await _dio.post(
        ApiUrls.activityJsonData,
        data: {
          "PR_BOOK_ID": bookId,
        },
      );

      print("Activities API Response: ${response.data}");
      return response.data as Map<String, dynamic>;
    } catch (e) {
      print("Activities API Error: $e");
      throw Exception("Failed to load activities: $e");
    }
  }
}