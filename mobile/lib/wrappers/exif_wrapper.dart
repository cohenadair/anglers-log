import 'package:material_ui/material_ui.dart';
import 'package:native_exif/native_exif.dart';

class ExifWrapper {
  static var _instance = ExifWrapper._();

  static ExifWrapper get get => _instance;

  @visibleForTesting
  static void set(ExifWrapper wrapper) => _instance = wrapper;

  @visibleForTesting
  static void reset() => _instance = ExifWrapper._();

  ExifWrapper._();

  Future<Exif> fromPath(String path) => Exif.fromPath(path);
}
