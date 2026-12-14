import 'package:jaspr_riverpod/jaspr_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:jaspr_riverpod/legacy.dart';
import '../constants/api_urls.dart';
import '../utils/server_storage.dart' if (dart.library.html) '../utils/web_storage.dart';

class AnswerKeyState {
  final bool isLoading;
  final String answerContent;
  final String error;

  AnswerKeyState({
    this.isLoading = true,
    this.answerContent = '',
    this.error = '',
  });

  AnswerKeyState copyWith({bool? isLoading, String? answerContent, String? error}) {
    return AnswerKeyState(
      isLoading: isLoading ?? this.isLoading,
      answerContent: answerContent ?? this.answerContent,
      error: error ?? this.error,
    );
  }
}

class AnswerKeyNotifier extends StateNotifier<AnswerKeyState> {
  AnswerKeyNotifier() : super(AnswerKeyState());

  Future<void> generateAnswerKey(String bookId, String chapterId) async {
    state = state.copyWith(isLoading: true, error: '');

    final devId = getLocalStorage('chatpdf_device_id');
    final token = AppInfo.defaultToken;
    final dio = Dio();

    try {
      final aiKeyRes = await dio.post(ApiUrls.aiKey);
      String aiKey = '';
      if (aiKeyRes.data?['STATUS'] == 'SUCCESS') {
        aiKey = aiKeyRes.data['DATA']['PR_AI_KEY'][0] ?? '';
      }

      final pdfRes = await dio.post(ApiUrls.chapterPdfKey, data: {
        "CBT_REQUEST_DATA": {
          "PR_TOKEN": token,
          "PR_BOOK": int.tryParse(bookId) ?? bookId,
          "PR_CHAPTER": int.tryParse(chapterId) ?? chapterId,
          "PR_DEVICE_ID": devId
        }
      });

      String pdfKey = '';
      if (pdfRes.data?['STATUS'] == 'SUCCESS') {
        pdfKey = pdfRes.data['DATA']['PR_PDF_KEY'] ?? '';
      }

      if (aiKey.isEmpty || pdfKey.isEmpty) {
        state = state.copyWith(isLoading: false, error: 'Key not found. Please try again.');
        return;
      }

      final openAiUrl = ApiUrls.openAiResponses;


      final aiResponse = await dio.post(
        openAiUrl,
        options: Options(
          headers: {
            "Content-Type": "application/json",
            "Authorization": "Bearer $aiKey",
          },
          validateStatus: (status) => true,
        ),
        data: {
          "model": "gpt-4.1-mini",
          "input": [
            {
              "role": "user",
              "content": [
                {"type": "input_file", "file_id": pdfKey},
                {"type": "input_text", "text": "Generate complete answer key"}
              ]
            }
          ]
        },
      );

      String responseText = "";
      if (aiResponse.statusCode == 200) {
        final outputData = aiResponse.data['output'] as List?;
        if (outputData != null && outputData.isNotEmpty) {
          final contentList = outputData[0]['content'] as List?;
          if (contentList != null) {
            final textItem = contentList.firstWhere((item) => item['type'] == 'output_text', orElse: () => null);
            if (textItem != null) responseText = textItem['text'];
          }
        }
        if (responseText.isEmpty) responseText = "No response from AI.";
      } else if (aiResponse.statusCode == 401) {
        responseText = "Error 401: Unauthorized API Key.";
      } else {
        responseText = "API Error: ${aiResponse.statusCode}";
      }

      state = state.copyWith(isLoading: false, answerContent: responseText);

    } catch (e) {
      print("Answer Key Error: $e");
      state = state.copyWith(isLoading: false, error: 'Something went wrong.');
    }
  }
}

final answerKeyProvider = StateNotifierProvider.autoDispose<AnswerKeyNotifier, AnswerKeyState>((ref) => AnswerKeyNotifier());