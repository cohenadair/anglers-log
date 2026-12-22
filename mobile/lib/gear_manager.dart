import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/utils/string.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/utils/protobuf_utils.dart';

import 'catch_manager.dart';
import 'image_entity_manager.dart';
import 'model/gen/anglers_log.pb.dart';

class GearManager extends ImageEntityManager<Gear> {
  static var _instance = GearManager._();

  static GearManager get get => _instance;

  @visibleForTesting
  static void set(GearManager manager) => _instance = manager;

  @visibleForTesting
  static void reset() => _instance = GearManager._();

  GearManager._();

  @override
  Gear entityFromBytes(List<int> bytes) => Gear.fromBuffer(bytes);

  @override
  Id id(Gear entity) => entity.id;

  @override
  String name(Gear entity) => entity.name;

  @override
  String get tableName => "gear";

  @override
  void clearImageName(Gear entity) => entity.clearImageName();

  @override
  bool matchesFilter(Id id, BuildContext context, String? filter) {
    var gear = entity(id);
    if (gear == null) {
      return false;
    }

    return super.matchesFilter(gear.id, context, filter) ||
        containsTrimmedLowerCase(gear.rodMakeModel, filter!) ||
        containsTrimmedLowerCase(gear.rodSerialNumber, filter) ||
        containsTrimmedLowerCase(gear.reelMakeModel, filter) ||
        containsTrimmedLowerCase(gear.reelSerialNumber, filter) ||
        containsTrimmedLowerCase(gear.reelSize.toString(), filter) ||
        containsTrimmedLowerCase(gear.lineMakeModel, filter) ||
        containsTrimmedLowerCase(gear.lineColor, filter) ||
        containsTrimmedLowerCase(gear.hookMakeModel, filter) ||
        containsTrimmedLowerCase(
          gear.rodLength.displayValue(context),
          filter,
        ) ||
        containsTrimmedLowerCase(gear.rodAction.displayName(context), filter) ||
        containsTrimmedLowerCase(gear.rodPower.displayName(context), filter) ||
        containsTrimmedLowerCase(
          gear.lineRating.displayValue(context),
          filter,
        ) ||
        containsTrimmedLowerCase(
          gear.leaderLength.displayValue(context),
          filter,
        ) ||
        containsTrimmedLowerCase(
          gear.leaderRating.displayValue(context),
          filter,
        ) ||
        containsTrimmedLowerCase(
          gear.tippetLength.displayValue(context),
          filter,
        ) ||
        containsTrimmedLowerCase(
          gear.tippetRating.displayValue(context),
          filter,
        ) ||
        containsTrimmedLowerCase(gear.hookSize.displayValue(context), filter);
  }

  @override
  void setImageName(Gear entity, String imageName) =>
      entity.imageName = imageName;

  int numberOfCatches(Id? gearId) {
    return numberOf<Catch>(
      gearId,
      CatchManager.get.list(),
      (cat) => cat.gearIds.where((id) => id == gearId).isNotEmpty,
    );
  }

  /// Returns the number of catches made with the given [Gear] ID. This is
  /// different from [numberOfCatches] in that [Catch.quantity] is used, instead
  /// of 1.
  int numberOfCatchQuantities(Id? gearId) {
    return numberOf<Catch>(
      gearId,
      CatchManager.get.list(),
      (cat) => cat.gearIds.where((id) => id == gearId).isNotEmpty,
      (cat) => cat.hasQuantity() ? cat.quantity : 1,
    );
  }

  /// Returns the total number of [CustomEntityValue] objects associated with
  /// [Gear] objects and [customEntityId].
  int numberOfCustomEntityValues(Id customEntityId) {
    return entityValuesCount<Gear>(
      list(),
      customEntityId,
      (gear) => gear.customEntityValues,
    );
  }

  String deleteMessage(BuildContext context, Gear gear) {
    var numOfCatches = numberOfCatches(gear.id);
    return numOfCatches == 1
        ? L10n.get.app.gearListPageDeleteMessageSingular(
            displayName(context, gear),
          )
        : L10n.get.app.gearListPageDeleteMessage(
            displayName(context, gear),
            numOfCatches,
          );
  }
}
