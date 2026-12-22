import 'package:material_ui/material_ui.dart';
import 'package:mobile/named_entity_manager.dart';

import 'catch_manager.dart';
import 'model/gen/anglers_log.pb.dart';

class SpeciesManager extends NamedEntityManager<Species> {
  static var _instance = SpeciesManager._();

  static SpeciesManager get get => _instance;

  @visibleForTesting
  static void set(SpeciesManager manager) => _instance = manager;

  @visibleForTesting
  static void reset() => _instance = SpeciesManager._();

  SpeciesManager._();

  @override
  Species entityFromBytes(List<int> bytes) => Species.fromBuffer(bytes);

  @override
  Id id(Species entity) => entity.id;

  @override
  String name(Species entity) => entity.name;

  @override
  String get tableName => "species";

  @override
  Future<bool> delete(Id entityId, {bool notify = true}) async {
    // Species is a required field of Catch, so do not allow users to delete
    // species that are attached to any catches.
    if (CatchManager.get.existsWith(speciesId: entityId)) {
      return false;
    }
    return super.delete(entityId, notify: notify);
  }

  int numberOfCatches(Id? speciesId) => numberOf<Catch>(
    speciesId,
    CatchManager.get.list(),
    (cat) => cat.speciesIds.contains(speciesId),
  );
}
