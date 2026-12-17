import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/utils/page.dart';
import 'package:material_ui/material_ui.dart';

import '../entity_manager.dart';
import '../fishing_license_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../utils/string_utils.dart';
import '../widgets/empty_list_placeholder.dart';
import '../widgets/fishing_license_card.dart';
import 'save_fishing_license_page.dart';

/// A page that shows each of the user's fishing licenses as a card.
///
/// [ManageableListPage] isn't used because a license has no details to show in
/// a list item and there are too few of them to need searching; a card with
/// both photos is more useful.
class FishingLicenseListPage extends StatelessWidget {
  const FishingLicenseListPage();

  @override
  Widget build(BuildContext context) {
    var manager = FishingLicenseManager.get;

    return EntityListenerBuilder(
      managers: [manager],
      builder: (context) {
        var licenses = manager.listSortedByDisplayName(context);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              Strings.of(context).fishingLicenseListPageTitle(licenses.length),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: () =>
                    present(context, const SaveFishingLicensePage()),
              ),
            ],
          ),
          body: _buildBody(context, licenses),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, List<FishingLicense> licenses) {
    if (licenses.isEmpty) {
      return EmptyListPlaceholder(
        icon: Icons.badge,
        title: Strings.of(context).fishingLicenseListPageEmptyListTitle,
        description: Strings.of(
          context,
        ).fishingLicenseListPageEmptyListDescription,
        descriptionIcon: Icons.add,
      );
    }

    return ListView.separated(
      padding: insetsDefault,
      itemCount: licenses.length,
      itemBuilder: (context, i) => FishingLicenseCard(licenses[i]),
      separatorBuilder: (context, i) => const SizedBox(height: paddingDefault),
    );
  }
}
