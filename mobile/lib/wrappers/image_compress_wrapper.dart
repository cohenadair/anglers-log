import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:material_ui/material_ui.dart';

class ImageCompressWrapper {
  static var _instance = ImageCompressWrapper._();

  static ImageCompressWrapper get get => _instance;

  @visibleForTesting
  static void set(ImageCompressWrapper wrapper) => _instance = wrapper;

  @visibleForTesting
  static void reset() => _instance = ImageCompressWrapper._();

  ImageCompressWrapper._();

  Future<Uint8List?> compress(String path, int quality, int? size) async {
    // TODO: Compression freezes UI until finished.
    // https://github.com/OpenFlutter/flutter_image_compress/issues/131
    if (size == null) {
      // Note that passing null minWidth/minHeight will not use the
      // default values in compressWithFile, so we have to explicitly
      // exclude minWidth/minHeight when we don't have a size.
      return await FlutterImageCompress.compressWithFile(
        path,
        quality: quality,
      );
    }

    return await FlutterImageCompress.compressWithFile(
      path,
      quality: quality,
      minWidth: size.round(),
      minHeight: size.round(),
    );
  }
}
