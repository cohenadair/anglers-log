import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/catch_manager.dart';
import 'package:mobile/gear_manager.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/widgets/widget.dart';

import '../model/gen/anglers_log.pb.dart';
import '../utils/gear_utils.dart';
import '../widgets/list_item.dart';
import 'gear_page.dart';
import 'manageable_list_page.dart';
import 'save_gear_page.dart';

class GearListPage extends StatelessWidget {
  final ManageableListPagePickerSettings<Gear>? pickerSettings;

  const GearListPage({this.pickerSettings});

  bool get _isPicking => pickerSettings != null;

  @override
  Widget build(BuildContext context) {
    var gearManager = GearManager.of(context);

    return ManageableListPage<Gear>(
      titleBuilder: (gear) => Text(L10n.get.app.gearListPageTitle(gear.length)),
      forceCenterTitle: !_isPicking,
      itemBuilder: (context, gear) =>
          ManageableListPageItemModel(child: _buildListItem(context, gear)),
      searchDelegate: ManageableListPageSearchDelegate(
        hint: L10n.get.app.gearListPageSearchHint,
      ),
      pickerSettings: pickerSettings?.copyWith(
        title: Text(L10n.get.app.pickerTitleGear),
        multiTitle: Text(L10n.get.app.pickerTitleGear),
      ),
      itemManager: ManageableListPageItemManager<Gear>(
        listenerManagers: [CatchManager.get, gearManager],
        loadItems: (query) =>
            gearManager.listSortedByDisplayName(context, filter: query),
        emptyItemsSettings: ManageableListPageEmptyListSettings(
          icon: iconGear,
          title: L10n.get.app.gearListPageEmptyListTitle,
          description: L10n.get.app.gearListPageEmptyListDescription,
        ),
        deleteWidget: (context, gear) =>
            Text(gearManager.deleteMessage(context, gear)),
        deleteItem: (context, gear) => gearManager.delete(gear.id),
        addPageBuilder: () => const SaveGearPage(),
        detailPageBuilder: (gear) => GearPage(gear),
        editPageBuilder: (gear) => SaveGearPage.edit(gear),
      ),
    );
  }

  Widget _buildListItem(BuildContext context, Gear gear) {
    var model = GearListItemModel(context, gear);
    return ManageableListImageItem(
      imageName: model.imageName,
      title: model.title,
      subtitle: model.subtitle,
    );
  }
}
