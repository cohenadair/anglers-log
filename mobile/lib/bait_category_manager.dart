import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/named_entity_manager.dart';

import 'bait_manager.dart';
import 'model/gen/anglers_log.pb.dart';

class BaitCategoryManager extends NamedEntityManager<BaitCategory> {
  static var _instance = BaitCategoryManager._();

  static BaitCategoryManager get get => _instance;

  @visibleForTesting
  static void set(BaitCategoryManager manager) => _instance = manager;

  @visibleForTesting
  static void reset() => _instance = BaitCategoryManager._();

  BaitCategoryManager._();

  BaitManager get _baitManager => BaitManager.get;

  @override
  BaitCategory entityFromBytes(List<int> bytes) =>
      BaitCategory.fromBuffer(bytes);

  @override
  Id id(BaitCategory entity) => entity.id;

  @override
  String name(BaitCategory entity) => entity.name;

  @override
  String get tableName => "bait_category";

  int numberOfBaits(Id? baitCategoryId) => numberOf<Bait>(
    baitCategoryId,
    _baitManager.list(),
    (bait) => bait.baitCategoryId == baitCategoryId,
  );

  String deleteMessage(BuildContext context, BaitCategory baitCategory) {
    var numOfBaits = numberOfBaits(baitCategory.id);
    return numOfBaits == 1
        ? L10n.get.app.baitCategoryListPageDeleteMessageSingular(
            baitCategory.name,
          )
        : L10n.get.app.baitCategoryListPageDeleteMessage(
            baitCategory.name,
            numOfBaits,
          );
  }
}
