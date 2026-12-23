import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/widgets/widget.dart';

import '../method_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../pages/manageable_list_page.dart';
import 'save_method_page.dart';

class MethodListPage extends StatelessWidget {
  final ManageableListPagePickerSettings<Method>? pickerSettings;

  const MethodListPage({this.pickerSettings});

  bool get _isPicking => pickerSettings != null;

  @override
  Widget build(BuildContext context) {
    var methodManager = MethodManager.get;

    return ManageableListPage<Method>(
      titleBuilder: (methods) =>
          Text(L10n.get.app.methodListPageTitle(methods.length)),
      forceCenterTitle: !_isPicking,
      itemBuilder: (context, method) => ManageableListPageItemModel(
        child: Text(method.name, style: context.stylePrimary),
      ),
      searchDelegate: ManageableListPageSearchDelegate(
        hint: L10n.get.app.methodListPageSearchHint,
      ),
      pickerSettings: pickerSettings?.copyWith(
        multiTitle: Text(L10n.get.app.pickerTitleFishingMethods),
      ),
      itemManager: ManageableListPageItemManager<Method>(
        listenerManagers: [methodManager],
        loadItems: (query) =>
            methodManager.listSortedByDisplayName(context, filter: query),
        emptyItemsSettings: ManageableListPageEmptyListSettings(
          icon: iconMethod,
          title: L10n.get.app.methodListPageEmptyListTitle,
          description: L10n.get.app.methodListPageEmptyListDescription,
        ),
        deleteWidget: (context, method) =>
            Text(methodManager.deleteMessage(context, method)),
        deleteItem: (context, method) => methodManager.delete(method.id),
        addPageBuilder: () => const SaveMethodPage(),
        editPageBuilder: (method) => SaveMethodPage.edit(method),
      ),
    );
  }
}
