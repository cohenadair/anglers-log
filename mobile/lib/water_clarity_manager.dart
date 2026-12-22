import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/named_entity_manager.dart';

import 'app_manager.dart';
import 'catch_manager.dart';
import 'model/gen/anglers_log.pb.dart';

class WaterClarityManager extends NamedEntityManager<WaterClarity> {
  static WaterClarityManager of(BuildContext context) =>
      AppManager.get.waterClarityManager;

  WaterClarityManager(super.app);

  @override
  WaterClarity entityFromBytes(List<int> bytes) =>
      WaterClarity.fromBuffer(bytes);

  @override
  Id id(WaterClarity entity) => entity.id;

  @override
  String name(WaterClarity entity) => entity.name;

  @override
  String get tableName => "water_clarity";

  int numberOfCatches(Id? clarityId) => numberOf<Catch>(
    clarityId,
    CatchManager.get.list(),
    (cat) => cat.waterClarityId == clarityId,
  );

  String deleteMessage(BuildContext context, WaterClarity clarity) {
    var numOfCatches = numberOfCatches(clarity.id);
    return numOfCatches == 1
        ? L10n.get.app.waterClarityListPageDeleteMessageSingular(clarity.name)
        : L10n.get.app.waterClarityListPageDeleteMessage(
            clarity.name,
            numOfCatches,
          );
  }
}
