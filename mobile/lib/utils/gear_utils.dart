import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/gear_manager.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/pages/save_gear_page.dart';
import 'package:mobile/utils/catch_utils.dart';
import 'package:mobile/widgets/input_controller.dart';
import 'package:mobile/widgets/multi_measurement_input.dart';

import '../model/gen/anglers_log.pb.dart';
import '../pages/image_picker_page.dart';
import '../widgets/field.dart';

// Unique IDs for each gear field. These are stored in the database and
// should not be changed.
final gearFieldIdName = Id()..uuid = "cd151059-1d61-4784-90b0-d28706f8d3e0";
final gearFieldIdImage = Id()..uuid = "25b1957a-e355-49d6-812a-e2f717196d14";
final gearFieldIdRodMakeModel = Id()
  ..uuid = "a9f191e7-1757-43c6-9f7a-5ba4cf6e0a39";
final gearFieldIdRodSerialNumber = Id()
  ..uuid = "790e0b67-6a31-435f-b970-d87a95accfb5";
final gearFieldIdRodLength = Id()
  ..uuid = "1462fe28-3b24-42e6-a59c-115dc940485d";
final gearFieldIdRodAction = Id()
  ..uuid = "da9b42c7-9fc7-48e2-a0bf-3b848f462762";
final gearFieldIdRodPower = Id()..uuid = "7546c902-6e56-4d31-b3db-a5ebf202b5ac";
final gearFieldIdReelMakeModel = Id()
  ..uuid = "b56eba71-d3a7-4577-a5d3-cdbef0b547eb";
final gearFieldIdReelSerialNumber = Id()
  ..uuid = "de5fd2c9-9e15-4c9a-9297-aaf50e02da8a";
final gearFieldIdReelSize = Id()..uuid = "15bd2850-cdb9-433e-99e6-9d706445672c";
final gearFieldIdLineMakeModel = Id()
  ..uuid = "4a97081f-edab-4ee1-9bb1-de8eed5453b4";
final gearFieldIdLineRating = Id()
  ..uuid = "99b86202-2296-4bbc-a01c-d3d0bcdfdf46";
final gearFieldIdLineColor = Id()
  ..uuid = "be1eb7c8-fa6a-4288-bd13-3cd5f479da46";
final gearFieldIdLeaderLength = Id()
  ..uuid = "eb0cde8f-6c81-4b7b-a56e-7be765d3f350";
final gearFieldIdLeaderRating = Id()
  ..uuid = "747bdfa2-c3d7-4a5b-b627-c257cd03072f";
final gearFieldIdTippetLength = Id()
  ..uuid = "73377470-e307-450c-bff0-309ea79ebec7";
final gearFieldIdTippetRating = Id()
  ..uuid = "bda6e5d3-e94c-46e0-ba54-39880aefbd6e";
final gearFieldIdHookMakeModel = Id()
  ..uuid = "65040559-62b9-47d1-bb21-d716d38b17bf";
final gearFieldIdHookSize = Id()..uuid = "5bca8dbd-b4dd-430e-98d8-c69be28145c1";

/// Returns all gear fields, sorted by how they are rendered on a
/// [SaveGearPage].
List<Field> allGearFields(BuildContext context) {
  return [
    Field(
      id: gearFieldIdImage,
      name: (_) => L10n.get.app.gearFieldImage,
      controller: InputController<PickedImage>(),
    ),
    Field(
      id: gearFieldIdName,
      name: (_) => L10n.get.lib.inputNameLabel,
      controller: TextInputController.name(),
      isRemovable: false,
    ),
    Field(
      id: gearFieldIdRodMakeModel,
      name: (_) => L10n.get.app.gearFieldRodMakeModel,
      controller: TextInputController(),
    ),
    Field(
      id: gearFieldIdRodSerialNumber,
      name: (_) => L10n.get.app.gearFieldRodSerialNumber,
      controller: TextInputController(),
    ),
    Field(
      id: gearFieldIdRodLength,
      name: (_) => L10n.get.app.gearFieldRodLength,
      controller: MultiMeasurementInputSpec.rodLength(
        context,
      ).newInputController(),
    ),
    Field(
      id: gearFieldIdRodAction,
      name: (_) => L10n.get.app.gearFieldRodAction,
      controller: InputController<RodAction>(),
    ),
    Field(
      id: gearFieldIdRodPower,
      name: (_) => L10n.get.app.gearFieldRodPower,
      controller: InputController<RodPower>(),
    ),
    Field(
      id: gearFieldIdReelMakeModel,
      name: (_) => L10n.get.app.gearFieldReelMakeModel,
      controller: TextInputController(),
    ),
    Field(
      id: gearFieldIdReelSerialNumber,
      name: (_) => L10n.get.app.gearFieldReelSerialNumber,
      controller: TextInputController(),
    ),
    Field(
      id: gearFieldIdReelSize,
      name: (_) => L10n.get.app.gearFieldReelSize,
      controller: TextInputController(),
    ),
    Field(
      id: gearFieldIdLineMakeModel,
      name: (_) => L10n.get.app.gearFieldLineMakeModel,
      controller: TextInputController(),
    ),
    Field(
      id: gearFieldIdLineRating,
      name: (_) => L10n.get.app.gearFieldLineRating,
      controller: MultiMeasurementInputSpec.lineRating(
        context,
      ).newInputController(),
    ),
    Field(
      id: gearFieldIdLineColor,
      name: (_) => L10n.get.app.gearFieldLineColor,
      controller: TextInputController(),
    ),
    Field(
      id: gearFieldIdLeaderLength,
      name: (_) => L10n.get.app.gearFieldLeaderLength,
      controller: MultiMeasurementInputSpec.leaderLength(
        context,
      ).newInputController(),
    ),
    Field(
      id: gearFieldIdLeaderRating,
      name: (_) => L10n.get.app.gearFieldLeaderRating,
      controller: MultiMeasurementInputSpec.leaderRating(
        context,
      ).newInputController(),
    ),
    Field(
      id: gearFieldIdTippetLength,
      name: (_) => L10n.get.app.gearFieldTippetLength,
      controller: MultiMeasurementInputSpec.tippetLength(
        context,
      ).newInputController(),
    ),
    Field(
      id: gearFieldIdTippetRating,
      name: (_) => L10n.get.app.gearFieldTippetRating,
      controller: MultiMeasurementInputSpec.tippetRating(
        context,
      ).newInputController(),
    ),
    Field(
      id: gearFieldIdHookMakeModel,
      name: (_) => L10n.get.app.gearFieldHookMakeModel,
      controller: TextInputController(),
    ),
    Field(
      id: gearFieldIdHookSize,
      name: (_) => L10n.get.app.gearFieldHookSize,
      controller: MultiMeasurementInputSpec.hookSize(
        context,
      ).newInputController(),
    ),
  ];
}

class GearListItemModel {
  late final String title;
  late final String? subtitle;
  late final String? imageName;

  GearListItemModel(BuildContext context, Gear gear) {
    var gearManager = GearManager.of(context);
    title = gearManager.displayName(context, gear);
    subtitle = formatNumberOfCatches(
      context,
      gearManager.numberOfCatchQuantities(gear.id),
    );
    imageName = gear.imageName;
  }
}
