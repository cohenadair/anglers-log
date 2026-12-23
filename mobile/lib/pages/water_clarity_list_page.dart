import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/widgets/widget.dart';

import '../model/gen/anglers_log.pb.dart';
import '../pages/manageable_list_page.dart';
import '../water_clarity_manager.dart';
import 'save_water_clarity_page.dart';

class WaterClarityListPage extends StatelessWidget {
  final ManageableListPagePickerSettings<WaterClarity>? pickerSettings;

  const WaterClarityListPage({this.pickerSettings});

  bool get _isPicking => pickerSettings != null;

  @override
  Widget build(BuildContext context) {
    var waterClarityManager = WaterClarityManager.get;

    return ManageableListPage<WaterClarity>(
      titleBuilder: (clarities) =>
          Text(L10n.get.app.waterClarityListPageTitle(clarities.length)),
      forceCenterTitle: !_isPicking,
      itemBuilder: (context, clarity) => ManageableListPageItemModel(
        child: Text(clarity.name, style: context.stylePrimary),
      ),
      searchDelegate: ManageableListPageSearchDelegate(
        hint: L10n.get.app.waterClarityListPageSearchHint,
      ),
      pickerSettings: pickerSettings?.copyWith(
        title: Text(L10n.get.app.pickerTitleWaterClarity),
        multiTitle: Text(L10n.get.app.pickerTitleWaterClarities),
      ),
      itemManager: ManageableListPageItemManager<WaterClarity>(
        listenerManagers: [waterClarityManager],
        loadItems: (query) =>
            waterClarityManager.listSortedByDisplayName(context, filter: query),
        emptyItemsSettings: ManageableListPageEmptyListSettings(
          icon: iconWaterClarity,
          title: L10n.get.app.waterClarityListPageEmptyListTitle,
          description: L10n.get.app.waterClarityListPageEmptyListDescription,
        ),
        deleteWidget: (context, clarity) =>
            Text(waterClarityManager.deleteMessage(context, clarity)),
        deleteItem: (context, clarity) =>
            waterClarityManager.delete(clarity.id),
        addPageBuilder: () => const SaveWaterClarityPage(),
        editPageBuilder: (clarity) => SaveWaterClarityPage.edit(clarity),
      ),
    );
  }
}
