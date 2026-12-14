library;

import 'dart:io';
import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';
import 'package:jaspr_riverpod/jaspr_riverpod.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_static/shelf_static.dart';
import 'app.dart';
import 'main.server.options.dart';

void main() async {
  Jaspr.initializeApp(
    options: defaultServerOptions,
  );

  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8082;
  final exeDir = File(Platform.resolvedExecutable).parent.path;
  final prodWebDir = Directory('$exeDir${Platform.pathSeparator}web');
  final webPath = prodWebDir.existsSync() ? prodWebDir.path : 'web';

  final staticHandler = createStaticHandler(webPath);

  final appHandler = serveApp((request, render) {
    return render(
      ProviderScope(
        child: Document(
          title: 'DigiGyan Dashboard',
          head: [
            script(src: 'https://cdn.tailwindcss.com'),
            link(href: '/styles.css', rel: 'stylesheet'),
            script(src: '/ppt_helper.js'),
            script(src: '/flipbook_helper.js'),
          ],
          body: const App(),
        ),
      ),
    );
  });

  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addHandler(
    Cascade().add(staticHandler).add(appHandler).handler,
  );

  final server = await shelf_io.serve(handler, InternetAddress.anyIPv4, port);
  print('Server running on http://${server.address.host}:${server.port}');
}