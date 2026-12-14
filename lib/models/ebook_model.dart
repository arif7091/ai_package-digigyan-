
class EbookResponse {
  final List<EbookData>? ebookData;

  EbookResponse({this.ebookData});

  factory EbookResponse.fromJson(Map<String, dynamic> json) {
    return EbookResponse(
      ebookData: json['PR_EBOOK_DATA'] != null
          ? (json['PR_EBOOK_DATA'] as List).map((v) => EbookData.fromJson(v)).toList()
          : null,
    );
  }
}

class EbookData {
  final EbookConfig? config;

  EbookData({this.config});

  factory EbookData.fromJson(Map<String, dynamic> json) {
    return EbookData(
      config: json['config'] != null ? EbookConfig.fromJson(json['config']) : null,
    );
  }
}

class EbookConfig {
  final String? subject;
  final String? className;
  final String? bookName;
  final String? coverPage;

  EbookConfig({this.subject, this.className, this.bookName, this.coverPage});

  factory EbookConfig.fromJson(Map<String, dynamic> json) {
    return EbookConfig(
      subject: json['subject']?.toString(),
      className: json['class']?.toString(),
      bookName: json['book-name']?.toString(),
      coverPage: json['cover-page']?.toString(),
    );
  }
}