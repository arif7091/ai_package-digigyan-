import 'dart:html' as html;

void saveSessionData(String pdfKey, String bookId, String chapterId) {
  html.window.sessionStorage['pdfKey'] = pdfKey;
  html.window.sessionStorage['bookId'] = bookId;
  html.window.sessionStorage['chapterId'] = chapterId;
}

void showAlert(String message) {
  html.window.alert(message);
}

String getLocalStorage(String key) {
  return html.window.localStorage[key] ?? '';
}

void setLocalStorage(String key, String value) {
  html.window.localStorage[key] = value;
}