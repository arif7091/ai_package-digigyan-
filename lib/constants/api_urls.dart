abstract class ApiUrls {
  // ── 1. Publication & Main API Base URL (Single-line Environment Switch) ──
  static String cbtBaseUrl(String endpoint) =>
      // "https://test-apis.workobservers.com/$endpoint";
      "https://apis.workobservers.com/$endpoint";
  // "https://staging-apis.workobservers.com/$endpoint";

  // ── 2. Content & AI API Base URL ──
  static String contentBaseUrl(String endpoint) =>
      // "https://test-apis.tlmate.com/$endpoint";
      // "https://test-apis.advisorconnect.in/$endpoint";
      "https://apis.advisorconnect.in/$endpoint";

  // "https://apis.tlmate.com/$endpoint";

  // ── 3. Publication Engine Base URL ──
  static String get publicationEngineBaseUrl =>
      "https://publication-engine.workobservers.com";

  static String engineUrl(String endpoint) =>
      "$publicationEngineBaseUrl/$endpoint";

  // ── Publication Endpoints ──
  static String get ebookJsonData =>
      cbtBaseUrl("publication-api/ebook-json-data");

  static String get animationJsonData =>
      cbtBaseUrl("publication-api/animation-json-data");

  static String get activityJsonData =>
      cbtBaseUrl("publication-api/activity-json-data");

  static String get testGeneratorJsonData =>
      cbtBaseUrl("publication-api/tg-json-data");

  // ── AI & Content Endpoints ──
  static String get aiKey =>
      contentBaseUrl("tlmate-api/open-ai-key");

  static String get aiChapterList =>
      contentBaseUrl("tlmate-api/ai-chapter-list-for-package");

  static String get chapterPdfKey =>
      contentBaseUrl("tlmate-api/chapter-pdf-key");

  static String get enginePdfKey =>
      engineUrl("apis/ai-chapter-pdf-key");

  static String get aiChatHistory =>
      contentBaseUrl("content-api/ai-chat-history");

  static String get aiChatHistoryList =>
      contentBaseUrl("content-api/ai-chat-history-list");

  // ── External AI Endpoint ──
  static String get openAiResponses =>
      "https://api.openai.com/v1/responses";
}

class AppInfo {
  static const String appName = "DigiGyan";
  static const String publication = "digigyan";
  static const String defaultToken = "5c066d8e-d083-4bad-827e-7f7e69fecebb";
}