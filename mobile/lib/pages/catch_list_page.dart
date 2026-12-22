import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/utils/catch_utils.dart';

import '../bait_category_manager.dart';
import '../catch_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../pages/add_catch_journey.dart';
import '../pages/catch_page.dart';
import '../pages/manageable_list_page.dart';
import '../pages/save_catch_page.dart';
import '../res/gen/custom_icons.dart';
import '../user_preference_manager.dart';
import '../widgets/list_item.dart';

class CatchListPage extends StatelessWidget {
  /// If false, catches cannot be added. Defaults to true.
  final bool enableAdding;

  /// When not empty, only these [Catch] objects are shown in the list. If
  /// empty, all catches are shown.
  final List<Catch> catches;

  /// See [ManageableListPage.pickerSettings].
  final ManageableListPagePickerSettings<Catch>? pickerSettings;

  /// The catch field to show as each item's second subtitle. When null,
  /// the user's catch list subtitle preference is used.
  final Id? subtitleFieldId;

  const CatchListPage({
    this.enableAdding = true,
    this.catches = const [],
    this.pickerSettings,
    this.subtitleFieldId,
  });

  @override
  Widget build(BuildContext context) {
    return ManageableListPage<Catch>(
      titleBuilder: (catches) =>
          Text(L10n.get.app.catchListPageTitle(catches.length)),
      forceCenterTitle: pickerSettings == null,
      searchDelegate: ManageableListPageSearchDelegate(
        hint: L10n.get.app.catchListPageSearchHint,
      ),
      pickerSettings: pickerSettings?.copyWith(
        multiTitle: Text(L10n.get.app.pickerTitleCatches),
      ),
      itemBuilder: _buildListItem,
      itemsHaveThumbnail: true,
      itemManager: ManageableListPageItemManager<Catch>(
        listenerManagers: [
          ...CatchListItemModel.listenerManagers(context),
          BaitCategoryManager.of(context),
          CatchManager.get,
        ],
        // Rebuild items when preferences, such as the catch list subtitle
        // or measurement units, change.
        listenerStreams: [
          UserPreferenceManager.get.stream.where(
            UserPreferenceManager.catchListItemKeys.contains,
          ),
        ],
        loadItems: (query) => catches.isEmpty
            ? CatchManager.get.catches(context, filter: query)
            : catches,
        emptyItemsSettings: ManageableListPageEmptyListSettings(
          icon: CustomIcons.catches,
          title: L10n.get.app.catchListPageEmptyListTitle,
          description: L10n.get.app.catchListPageEmptyListDescription,
        ),
        deleteWidget: (context, cat) =>
            Text(CatchManager.get.deleteMessage(context, cat)),
        deleteItem: (context, cat) => CatchManager.get.delete(cat.id),
        onAddButtonPressed: enableAdding
            ? () => presentAddCatchJourney(context)
            : null,
        detailPageBuilder: (cat) => CatchPage(cat),
        editPageBuilder: (cat) => SaveCatchPage.edit(cat),
      ),
    );
  }

  ManageableListPageItemModel _buildListItem(BuildContext context, Catch cat) {
    var model = CatchListItemModel(
      context,
      cat,
      subtitleFieldId ?? UserPreferenceManager.get.catchListItemSubtitleFieldId,
    );
    return ManageableListPageItemModel(
      child: ManageableListImageItem(
        imageName: model.imageName,
        title: model.title,
        subtitle: model.subtitle,
        subtitle2: model.subtitle2,
        trailing: model.trailing,
      ),
    );
  }
}
