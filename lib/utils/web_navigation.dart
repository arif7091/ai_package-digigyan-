import 'dart:convert';
import 'dart:html' as html;
import 'dart:js_interop' as js;

void printPage() {
  html.window.print();
}

void downloadFile(String data, String filename) {
  if (data.isEmpty || data == "Presentation Content") {
    html.window.alert("PPT content not found!");
    return;
  }

  if (data.startsWith('http://') || data.startsWith('https://')) {
    html.AnchorElement(href: data)
      ..setAttribute("download", filename)
      ..target = '_blank'
      ..click();
    return;
  }

  try {
    String base64String = data;

    if (data.contains(',')) {
      base64String = data.split(',').last;
    }

    final bytes = base64Decode(base64String);

    final blob = html.Blob([bytes], 'application/vnd.openxmlformats-officedocument.presentationml.presentation');
    final url = html.Url.createObjectUrlFromBlob(blob);

    html.AnchorElement(href: url)
      ..setAttribute("download", filename)
      ..click();
    html.Url.revokeObjectUrl(url);
  } catch (e) {
    print("Download Error: $e");
    html.window.alert("Failed to download PPT file.");
  }
}

void redirectTo(String path) {
  html.window.location.href = path;
}

@js.JS('generatePPTX')
external void _generatePPTX(js.JSString title, js.JSString filename, js.JSString content);

void generatePptFile(String title, String filename, String content) {
  try {
    _generatePPTX(title.toJS, filename.toJS, content.toJS);
  } catch (e) {
    print("Error calling pptxgen JS interop: $e");
    html.window.alert("PPT generation library missing. Ensure pptxgen script is loaded in index.html.");
  }
}

@js.JS('initJasprFlipBook')
external void _initJasprFlipBook(js.JSString baseUrl, js.JSNumber totalPages, js.JSNumber bookW, js.JSNumber bookH);

@js.JS('flipNextBookPage')
external void _flipNextBookPage();

@js.JS('flipPrevBookPage')
external void _flipPrevBookPage();

@js.JS('turnToBookPage')
external void _turnToBookPage(js.JSNumber index);

@js.JS('unlockFlipAudio')
external void _unlockFlipAudio();

@js.JS('setFlipAudioEnabled')
external void _setFlipAudioEnabled(js.JSBoolean enabled);

void initFlipBookJs(String baseUrl, int totalPages, int bookW, int bookH, void Function(int) onPageChanged) {
  html.window.addEventListener('jasprFlipChange', (event) {
    if (event is html.CustomEvent) {
      final pageIdx = int.tryParse(event.detail.toString()) ?? 0;
      onPageChanged(pageIdx);
    }
  });
  _initJasprFlipBook(baseUrl.toJS, totalPages.toJS, bookW.toJS, bookH.toJS);
}

void flipNextJs() => _flipNextBookPage();

void flipPrevJs() => _flipPrevBookPage();

void turnToPageJs(int index) => _turnToBookPage(index.toJS);

void unlockFlipAudioJs() => _unlockFlipAudio();

void setFlipAudioEnabledJs(bool enabled) => _setFlipAudioEnabled(enabled.toJS);

bool isMobileViewportJs() => (html.window.innerWidth ?? 1024) < 768;
