import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/widgets/widget.dart';

import '../angler_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../pages/manageable_list_page.dart';
import 'save_angler_page.dart';

class AnglerListPage extends StatelessWidget {
  final ManageableListPagePickerSettings<Angler>? pickerSettings;

  const AnglerListPage({this.pickerSettings});

  bool get _isPicking => pickerSettings != null;

  @override
  Widget build(BuildContext context) {
    var anglerManager = AnglerManager.get;

    return ManageableListPage<Angler>(
      titleBuilder: (anglers) =>
          Text(L10n.get.app.anglerListPageTitle(anglers.length)),
      forceCenterTitle: !_isPicking,
      itemBuilder: (context, angler) => ManageableListPageItemModel(
        child: Text(angler.name, style: context.stylePrimary),
      ),
      searchDelegate: ManageableListPageSearchDelegate(
        hint: L10n.get.app.anglerListPageSearchHint,
      ),
      pickerSettings: pickerSettings?.copyWith(
        title: Text(L10n.get.app.pickerTitleAngler),
        multiTitle: Text(L10n.get.app.pickerTitleAnglers),
      ),
      itemManager: ManageableListPageItemManager<Angler>(
        listenerManagers: [anglerManager],
        loadItems: (query) =>
            anglerManager.listSortedByDisplayName(context, filter: query),
        emptyItemsSettings: ManageableListPageEmptyListSettings(
          icon: iconAngler,
          title: L10n.get.app.anglerListPageEmptyListTitle,
          description: L10n.get.app.anglerListPageEmptyListDescription,
        ),
        deleteWidget: (context, angler) =>
            Text(anglerManager.deleteMessage(context, angler)),
        deleteItem: (context, angler) => anglerManager.delete(angler.id),
        addPageBuilder: () => const SaveAnglerPage(),
        editPageBuilder: (angler) => SaveAnglerPage.edit(angler),
      ),
    );
  }
}
