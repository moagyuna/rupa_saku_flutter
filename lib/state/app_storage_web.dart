import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

String? readAppStorage(String key) => web.window.localStorage.getItem(key);

void writeAppStorage(String key, String value) =>
    web.window.localStorage.setItem(key, value);

void removeAppStorage(String key) => web.window.localStorage.removeItem(key);

bool downloadAppFile(String filename, String contents) {
  final bytes = Uint8List.fromList(utf8.encode(contents)).toJS;
  final blob = web.Blob(
    [bytes].toJS,
    web.BlobPropertyBag(type: 'text/csv;charset=utf-8'),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = filename;
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
  return true;
}
