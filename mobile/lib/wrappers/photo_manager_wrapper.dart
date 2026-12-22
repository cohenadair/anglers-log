import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';

class PhotoManagerWrapper {
  static var _instance = PhotoManagerWrapper._();

  static PhotoManagerWrapper get get => _instance;

  @visibleForTesting
  static void set(PhotoManagerWrapper wrapper) => _instance = wrapper;

  @visibleForTesting
  static void reset() => _instance = PhotoManagerWrapper._();

  PhotoManagerWrapper._();

  Future<AssetPathEntity?> getAllAssetPathEntity(RequestType type) async {
    var paths = await PhotoManager.getAssetPathList(
      type: type,
      onlyAll: true,
      filterOption: FilterOptionGroup()..addOrderOption(const OrderOption()),
    );
    return paths.isEmpty ? null : paths.first;
  }
}
