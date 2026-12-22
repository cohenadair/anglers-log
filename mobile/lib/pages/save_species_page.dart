import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/utils/validator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

import '../model/gen/anglers_log.pb.dart';
import '../pages/save_name_page.dart';
import '../species_manager.dart';
import '../utils/protobuf_utils.dart';

class SaveSpeciesPage extends StatelessWidget {
  final Species? oldSpecies;

  const SaveSpeciesPage() : oldSpecies = null;

  const SaveSpeciesPage.edit(Species this.oldSpecies);

  @override
  Widget build(BuildContext context) {
    var speciesManager = SpeciesManager.of(context);

    return SaveNamePage(
      title: oldSpecies == null
          ? Text(L10n.get.app.saveSpeciesPageNewTitle)
          : Text(L10n.get.app.saveSpeciesPageEditTitle),
      oldName: oldSpecies?.name,
      onSave: (newName) {
        var newSpecies = Species()
          ..id = oldSpecies?.id ?? randomId()
          ..name = newName!;

        speciesManager.addOrUpdate(newSpecies);
        return true;
      },
      validator: NameValidator(
        nameExistsMessage: (_) => L10n.get.app.saveSpeciesPageExistsError,
        nameExists: (name) => speciesManager.nameExists(name),
      ),
    );
  }
}
