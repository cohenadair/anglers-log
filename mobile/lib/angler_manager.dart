import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/named_entity_manager.dart';

import 'catch_manager.dart';
import 'model/gen/anglers_log.pb.dart';

class AnglerManager extends NamedEntityManager<Angler> {
  static var _instance = AnglerManager._();

  static AnglerManager get get => _instance;

  @visibleForTesting
  static void set(AnglerManager manager) => _instance = manager;

  @visibleForTesting
  static void reset() => _instance = AnglerManager._();

  AnglerManager._();

  @override
  Angler entityFromBytes(List<int> bytes) => Angler.fromBuffer(bytes);

  @override
  Id id(Angler entity) => entity.id;

  @override
  String name(Angler entity) => entity.name;

  @override
  String get tableName => "angler";

  int numberOfCatches(Id? anglerId) => numberOf<Catch>(
    anglerId,
    CatchManager.get.list(),
    (cat) => cat.anglerId == anglerId,
  );

  String deleteMessage(BuildContext context, Angler angler) {
    var numOfCatches = numberOfCatches(angler.id);
    return numOfCatches == 1
        ? L10n.get.app.anglerListPageDeleteMessageSingular(angler.name)
        : L10n.get.app.anglerListPageDeleteMessage(angler.name, numOfCatches);
  }
}
