import 'dart:typed_data';

Map<String, Uint8List> _images = {};

Map<String, Uint8List> loadDisplayImages() => Map.of(_images);

void persistDisplayImages(Map<String, Uint8List> images) {
  _images = Map.of(images);
}
