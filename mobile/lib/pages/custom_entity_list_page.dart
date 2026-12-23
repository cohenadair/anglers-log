import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/managers/subscription_manager.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/res/theme.dart';
import 'package:quiver/strings.dart';

import '../bait_manager.dart';
import '../catch_manager.dart';
import '../custom_entity_manager.dart';
import '../gear_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../pages/manageable_list_page.dart';
import '../pages/save_custom_entity_page.dart';
import '../trip_manager.dart';
import 'anglers_log_pro_page.dart';

class CustomEntityListPage extends StatelessWidget {
  const CustomEntityListPage();

  @override
  Widget build(BuildContext context) {
    var baitManager = BaitManager.get;
    var customEntityManager = CustomEntityManager.get;
    var gearManager = GearManager.get;
    var tripManager = TripManager.get;

    return ManageableListPage<CustomEntity>(
      titleBuilder: (entities) =>
          Text(L10n.get.app.customEntityListPageTitle(entities.length)),
      forceCenterTitle: true,
      itemBuilder: (context, entity) => ManageableListPageItemModel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(entity.name, style: context.stylePrimary),
            isEmpty(entity.description)
                ? const SizedBox()
                : Text(entity.description, style: context.styleSubtitle),
          ],
        ),
      ),
      searchDelegate: ManageableListPageSearchDelegate(
        hint: L10n.get.app.customEntityListPageSearchHint,
      ),
      itemManager: ManageableListPageItemManager<CustomEntity>(
        listenerManagers: [customEntityManager],
        loadItems: (query) =>
            customEntityManager.listSortedByDisplayName(context, filter: query),
        emptyItemsSettings: ManageableListPageEmptyListSettings(
          icon: Icons.build,
          title: L10n.get.app.customEntityListPageEmptyListTitle,
          description: L10n.get.app.customEntityListPageEmptyListDescription,
        ),
        deleteWidget: (context, entity) => Text(
          L10n.get.app.customEntityListPageDelete(
            entity.name,
            CatchManager.get.numberOfCustomEntityValues(entity.id),
            baitManager.numberOfCustomEntityValues(entity.id),
            tripManager.numberOfCustomEntityValues(entity.id),
            gearManager.numberOfCustomEntityValues(entity.id),
          ),
        ),
        deleteItem: (context, entity) async =>
            await customEntityManager.delete(entity.id),
        addPageBuilder: () => SubscriptionManager.get.isPro
            ? const SaveCustomEntityPage()
            : const AnglersLogProPage(),
        editPageBuilder: (entity) => SaveCustomEntityPage.edit(entity),
      ),
    );
  }
}
