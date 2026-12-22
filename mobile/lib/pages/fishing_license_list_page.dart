import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

import '../fishing_license_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../widgets/fishing_license_list_item.dart';
import 'manageable_list_page.dart';
import 'save_fishing_license_page.dart';

/// A page that shows each of the user's licenses, with a photo of the front and
/// back of each. Rows aren't tappable; the photos open a full screen viewer.
class FishingLicenseListPage extends StatelessWidget {
  const FishingLicenseListPage();

  @override
  Widget build(BuildContext context) {
    var manager = FishingLicenseManager.get;

    return ManageableListPage<FishingLicense>(
      titleBuilder: (licenses) =>
          Text(L10n.get.app.fishingLicenseListPageTitle(licenses.length)),
      forceCenterTitle: true,
      itemBuilder: (context, license) =>
          ManageableListPageItemModel(child: FishingLicenseListItem(license)),
      itemManager: ManageableListPageItemManager<FishingLicense>(
        listenerManagers: [manager],
        loadItems: (_) => manager.listSortedByDisplayName(context),
        emptyItemsSettings: ManageableListPageEmptyListSettings(
          icon: Icons.badge,
          title: L10n.get.app.fishingLicenseListPageEmptyListTitle,
          description: L10n.get.app.fishingLicenseListPageEmptyListDescription,
        ),
        deleteWidget: (context, license) =>
            Text(manager.deleteMessage(context, license)),
        deleteItem: (context, license) => manager.delete(license.id),
        addPageBuilder: () => const SaveFishingLicensePage(),
        editPageBuilder: (license) => SaveFishingLicensePage.edit(license),
      ),
    );
  }
}
