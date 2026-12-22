import 'dart:io';

import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

import 'app_manager.dart';
import 'model/gen/anglers_log.pb.dart';
import 'named_entity_manager.dart';

class FishingLicenseManager extends NamedEntityManager<FishingLicense> {
  static var _instance = FishingLicenseManager._();

  static FishingLicenseManager get get => _instance;

  @visibleForTesting
  static void set(FishingLicenseManager manager) => _instance = manager;

  @visibleForTesting
  static void reset() => _instance = FishingLicenseManager._();

  FishingLicenseManager._() : super(AppManager.get);

  @override
  FishingLicense entityFromBytes(List<int> bytes) =>
      FishingLicense.fromBuffer(bytes);

  @override
  Id id(FishingLicense entity) => entity.id;

  @override
  String name(FishingLicense entity) => entity.name;

  @override
  String get tableName => "fishing_license";

  /// Saves [frontImageFile] and [backImageFile] to the app's image directory,
  /// and sets the corresponding image names on [entity]. A null file means
  /// the license has no photo for that side, so any existing image name is
  /// cleared.
  @override
  Future<bool> addOrUpdate(
    FishingLicense entity, {
    File? frontImageFile,
    File? backImageFile,
    bool compressImages = true,
    bool notify = true,
  }) async {
    entity.clearFrontImageName();
    entity.clearBackImageName();

    var frontName = await _saveImage(frontImageFile, compressImages);
    if (frontName != null) {
      entity.frontImageName = frontName;
    }

    var backName = await _saveImage(backImageFile, compressImages);
    if (backName != null) {
      entity.backImageName = backName;
    }

    return super.addOrUpdate(entity, notify: notify);
  }

  /// Saves [file] and returns its image name, or null if there is no file or it
  /// couldn't be saved.
  Future<String?> _saveImage(File? file, bool isCompressed) async {
    if (file == null) {
      return null;
    }

    var names = await appManager.imageManager.save([
      file,
    ], compress: isCompressed);
    if (names.isEmpty) {
      return null;
    }
    return names.first;
  }

  /// Returns the names of the images that exist for [license], front first.
  List<String> imageNames(FishingLicense license) => [
    if (license.hasFrontImageName()) license.frontImageName,
    if (license.hasBackImageName()) license.backImageName,
  ];

  String deleteMessage(BuildContext context, FishingLicense license) => L10n
      .get
      .app
      .fishingLicenseListPageDeleteMessage(displayName(context, license));
}
