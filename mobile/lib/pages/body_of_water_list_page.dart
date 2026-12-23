import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/widgets/widget.dart';

import '../body_of_water_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../pages/manageable_list_page.dart';
import 'save_body_of_water_page.dart';

class BodyOfWaterListPage extends StatelessWidget {
  final ManageableListPagePickerSettings<BodyOfWater>? pickerSettings;

  const BodyOfWaterListPage({this.pickerSettings});

  bool get _isPicking => pickerSettings != null;

  @override
  Widget build(BuildContext context) {
    var bodyOfWaterManager = BodyOfWaterManager.get;

    return ManageableListPage<BodyOfWater>(
      titleBuilder: (bodies) =>
          Text(L10n.get.app.bodyOfWaterListPageTitle(bodies.length)),
      forceCenterTitle: !_isPicking,
      itemBuilder: (context, body) => ManageableListPageItemModel(
        child: Text(body.name, style: context.stylePrimary),
      ),
      searchDelegate: ManageableListPageSearchDelegate(
        hint: L10n.get.app.bodyOfWaterListPageSearchHint,
      ),
      pickerSettings: pickerSettings?.copyWith(
        title: Text(L10n.get.app.pickerTitleBodyOfWater),
        multiTitle: Text(L10n.get.app.pickerTitleBodiesOfWater),
      ),
      itemManager: ManageableListPageItemManager<BodyOfWater>(
        listenerManagers: [bodyOfWaterManager],
        loadItems: (query) =>
            bodyOfWaterManager.listSortedByDisplayName(context, filter: query),
        emptyItemsSettings: ManageableListPageEmptyListSettings(
          icon: iconBodyOfWater,
          title: L10n.get.app.bodyOfWaterListPageEmptyListTitle,
          description: L10n.get.app.bodyOfWaterListPageEmptyListDescription,
        ),
        deleteWidget: (context, body) =>
            Text(bodyOfWaterManager.deleteMessage(context, body)),
        deleteItem: (context, body) => bodyOfWaterManager.delete(body.id),
        addPageBuilder: () => const SaveBodyOfWaterPage(),
        editPageBuilder: (body) => SaveBodyOfWaterPage.edit(body),
      ),
    );
  }
}
