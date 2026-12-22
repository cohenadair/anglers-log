import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

class ImagePickerWrapper {
  static var _instance = ImagePickerWrapper._();

  static ImagePickerWrapper get get => _instance;

  @visibleForTesting
  static void set(ImagePickerWrapper wrapper) => _instance = wrapper;

  @visibleForTesting
  static void reset() => _instance = ImagePickerWrapper._();

  ImagePickerWrapper._();

  Future<XFile?> pickImage(ImageSource source) =>
      ImagePicker().pickImage(source: source);

  Future<List<XFile>> pickMultiImage() => ImagePicker().pickMultiImage();
}
