class ChapterModel {
  final String? prId;
  final String? prTitle;

  ChapterModel({this.prId, this.prTitle});

  factory ChapterModel.fromJson(Map<String, dynamic> json) {
    return ChapterModel(
      prId: json['PR_ID']?.toString(),
      prTitle: json['PR_TITLE']?.toString(),
    );
  }
}