import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/widgets/widget.dart';

import '../bait_category_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../pages/manageable_list_page.dart';
import '../pages/save_bait_category_page.dart';

class BaitCategoryListPage extends StatelessWidget {
  final ManageableListPagePickerSettings<BaitCategory>? pickerSettings;

  const BaitCategoryListPage({this.pickerSettings});

  bool get _isPicking => pickerSettings != null;

  @override
  Widget build(BuildContext context) {
    var baitCategoryManager = BaitCategoryManager.get;

    return ManageableListPage<BaitCategory>(
      titleBuilder: (categories) =>
          Text(L10n.get.app.baitCategoryListPageTitle(categories.length)),
      forceCenterTitle: !_isPicking,
      itemBuilder: (context, category) => ManageableListPageItemModel(
        child: Text(category.name, style: context.stylePrimary),
      ),
      searchDelegate: ManageableListPageSearchDelegate(
        hint: L10n.get.app.baitCategoryListPageSearchHint,
      ),
      pickerSettings: pickerSettings?.copyWith(
        title: Text(L10n.get.app.pickerTitleBaitCategory),
      ),
      itemManager: ManageableListPageItemManager<BaitCategory>(
        listenerManagers: [baitCategoryManager],
        loadItems: (query) =>
            baitCategoryManager.listSortedByDisplayName(context, filter: query),
        emptyItemsSettings: ManageableListPageEmptyListSettings(
          icon: iconBaitCategories,
          title: L10n.get.app.baitCategoryListPageEmptyListTitle,
          description: L10n.get.app.baitCategoryListPageEmptyListDescription,
        ),
        deleteWidget: (context, category) =>
            Text(baitCategoryManager.deleteMessage(context, category)),
        deleteItem: (context, category) =>
            baitCategoryManager.delete(category.id),
        addPageBuilder: () => const SaveBaitCategoryPage(),
        editPageBuilder: (category) => SaveBaitCategoryPage.edit(category),
      ),
    );
  }
}
