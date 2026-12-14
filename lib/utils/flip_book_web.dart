import 'dart:html' as html;
import 'dart:js_util' as js_util;

dynamic _pageFlipInstance;

void initPageFlip(String containerId, int totalPages, Function(int) onFlip) {
  Future.delayed(const Duration(milliseconds: 600), () {
    try {
      final container = html.document.getElementById(containerId);
      if (container == null) return;

      final window = html.window;
      final screenWidth = window.innerWidth ?? 1024;
      final isMobile = screenWidth < 768;
      double bookWidth = isMobile ? screenWidth - 50 : (screenWidth - 130) / 2;
      if (bookWidth < 220) bookWidth = 220;
      double bookHeight = bookWidth / 0.805;

      if (js_util.hasProperty(window, 'St')) {
        final st = js_util.getProperty(window, 'St');
        final pageFlipClass = js_util.getProperty(st, 'PageFlip');

        _pageFlipInstance = js_util.callConstructor(pageFlipClass, [
          container,
          js_util.jsify({
            'width': bookWidth.toInt(),
            'height': bookHeight.toInt(),
            'size': 'fixed',
            'minWidth': 220,
            'maxWidth': 800,
            'minHeight': 300,
            'maxHeight': 850,
            'showCover': true,
            'usePortrait': isMobile,
            'startPage': 0,
            'drawShadow': true,
            'maxShadowOpacity': 0.42,
            'flippingTime': 650,
            'useMouseEvents': !isMobile,
            'swipeDistance': 25,
          }),
        ]);

        final pages = html.document.querySelectorAll('.flip-page');
        if (pages.isNotEmpty) {
          js_util.callMethod(_pageFlipInstance, 'loadFromHTML', [pages]);

          js_util.callMethod(_pageFlipInstance, 'on', [
            'flip',
            js_util.allowInterop((e) {
              final pageNo = js_util.getProperty(e, 'data');
              onFlip(pageNo);
            }),
          ]);
        }
      }
    } catch (e) {
      print("PageFlip Init Error: $e");
    }
  });
}

void turnToNextPage() {
  if (_pageFlipInstance != null) js_util.callMethod(_pageFlipInstance, 'flipNext', []);
}

void turnToPrevPage() {
  if (_pageFlipInstance != null) js_util.callMethod(_pageFlipInstance, 'flipPrev', []);
}

void turnToPage(int pageIndex) {
  if (_pageFlipInstance != null) js_util.callMethod(_pageFlipInstance, 'turnToPage', [pageIndex]);
}
