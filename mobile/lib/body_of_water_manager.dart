import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/named_entity_manager.dart';

import 'fishing_spot_manager.dart';
import 'model/gen/anglers_log.pb.dart';

class BodyOfWaterManager extends NamedEntityManager<BodyOfWater> {
  static var _instance = BodyOfWaterManager._();

  static BodyOfWaterManager get get => _instance;

  @visibleForTesting
  static void set(BodyOfWaterManager manager) => _instance = manager;

  @visibleForTesting
  static void reset() => _instance = BodyOfWaterManager._();

  BodyOfWaterManager._();

  FishingSpotManager get _fishingSpotManager => FishingSpotManager.get;

  @override
  BodyOfWater entityFromBytes(List<int> bytes) => BodyOfWater.fromBuffer(bytes);

  @override
  Id id(BodyOfWater entity) => entity.id;

  @override
  String name(BodyOfWater entity) => entity.name;

  @override
  String get tableName => "body_of_water";

  int numberOfFishingSpots(Id? bodyOfWaterId) => numberOf<FishingSpot>(
    bodyOfWaterId,
    _fishingSpotManager.list(),
    (spot) => spot.bodyOfWaterId == bodyOfWaterId,
  );

  String deleteMessage(BuildContext context, BodyOfWater bodyOfWater) {
    var numOfSpots = numberOfFishingSpots(bodyOfWater.id);
    return numOfSpots == 1
        ? L10n.get.app.bodyOfWaterListPageDeleteMessageSingular(
            bodyOfWater.name,
          )
        : L10n.get.app.bodyOfWaterListPageDeleteMessage(
            bodyOfWater.name,
            numOfSpots,
          );
  }
}
