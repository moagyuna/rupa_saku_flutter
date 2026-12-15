import 'dart:convert';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

const _storageKey = 'rupa_saku_display_images';

Map<String, Uint8List> loadDisplayImages() {
  final stored = web.window.localStorage.getItem(_storageKey);
  if (stored == null || stored.isEmpty) return {};

  final decoded = jsonDecode(stored);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Stored display images must be a JSON object.');
  }

  return {
    for (final entry in decoded.entries)
      entry.key: Uint8List.fromList(base64Decode(entry.value as String)),
  };
}

void persistDisplayImages(Map<String, Uint8List> images) {
  web.window.localStorage.setItem(
      _storageKey,
      jsonEncode({
        for (final entry in images.entries)
          entry.key: base64Encode(entry.value),
      }));
}
