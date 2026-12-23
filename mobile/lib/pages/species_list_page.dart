import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:adair_flutter_lib/utils/dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/widgets/widget.dart';

import '../model/gen/anglers_log.pb.dart';
import '../pages/manageable_list_page.dart';
import '../pages/save_species_page.dart';
import '../species_manager.dart';

class SpeciesListPage extends StatelessWidget {
  final ManageableListPagePickerSettings<Species>? pickerSettings;

  /// See [ManageableListPage.appBarLeading].
  final Widget? appBarLeading;

  const SpeciesListPage({this.pickerSettings, this.appBarLeading});

  @override
  Widget build(BuildContext context) {
    var speciesManager = SpeciesManager.get;

    return ManageableListPage<Species>(
      titleBuilder: (species) =>
          Text(L10n.get.app.speciesListPageTitle(speciesManager.entityCount)),
      appBarLeading: appBarLeading,
      forceCenterTitle: pickerSettings == null,
      itemBuilder: (context, species) => ManageableListPageItemModel(
        child: Text(species.name, style: context.stylePrimary),
      ),
      searchDelegate: ManageableListPageSearchDelegate(
        hint: L10n.get.app.speciesListPageSearchHint,
      ),
      pickerSettings: pickerSettings?.copyWith(
        title: Text(L10n.get.app.pickerTitleSpecies),
        multiTitle: Text(L10n.get.app.pickerTitleSpecies),
      ),
      itemManager: ManageableListPageItemManager<Species>(
        listenerManagers: [speciesManager],
        loadItems: (query) =>
            speciesManager.listSortedByDisplayName(context, filter: query),
        emptyItemsSettings: ManageableListPageEmptyListSettings(
          icon: iconSpecies,
          title: L10n.get.app.speciesListPageEmptyListTitle,
          description: L10n.get.app.speciesListPageEmptyListDescription,
        ),
        deleteWidget: (context, species) =>
            Text(L10n.get.app.speciesListPageConfirmDelete(species.name)),
        deleteItem: (context, species) => speciesManager.delete(species.id),
        onTapDeleteButton: (species) {
          var numOfCatches = speciesManager.numberOfCatches(species.id);
          if (numOfCatches <= 0) {
            return false;
          }

          String message;
          if (numOfCatches == 1) {
            message = L10n.get.app.speciesListPageCatchDeleteErrorSingular(
              species.name,
            );
          } else {
            message = L10n.get.app.speciesListPageCatchDeleteErrorPlural(
              species.name,
              numOfCatches,
            );
          }

          showErrorDialog(context: context, description: Text(message));

          return true;
        },
        addPageBuilder: () => const SaveSpeciesPage(),
        editPageBuilder: (species) => SaveSpeciesPage.edit(species),
      ),
    );
  }
}
