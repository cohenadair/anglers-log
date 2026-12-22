import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/gps_trail_manager.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/utils/gps_trail_utils.dart';
import 'package:mobile/widgets/list_item.dart';
import 'package:mobile/widgets/widget.dart';

import '../model/gen/anglers_log.pb.dart';
import '../pages/manageable_list_page.dart';
import 'gps_trail_page.dart';
import 'save_gps_trail_page.dart';

class GpsTrailListPage extends StatelessWidget {
  final ManageableListPagePickerSettings<GpsTrail>? pickerSettings;

  const GpsTrailListPage({this.pickerSettings});

  bool get _isPicking => pickerSettings != null;

  @override
  Widget build(BuildContext context) {
    var gpsTrailManager = GpsTrailManager.of(context);

    return ManageableListPage<GpsTrail>(
      titleBuilder: (trails) =>
          Text(L10n.get.app.gpsTrailListPageTitle(trails.length)),
      forceCenterTitle: !_isPicking,
      itemBuilder: (context, trail) =>
          ManageableListPageItemModel(child: _buildListItem(context, trail)),
      searchDelegate: ManageableListPageSearchDelegate(
        hint: L10n.get.app.gpsTrailListPageSearchHint,
      ),
      pickerSettings: pickerSettings?.copyWith(
        multiTitle: Text(L10n.get.app.pickerTitleGpsTrails),
      ),
      itemManager: ManageableListPageItemManager<GpsTrail>(
        listenerManagers: [gpsTrailManager],
        loadItems: (query) => gpsTrailManager.gpsTrails(context, filter: query),
        emptyItemsSettings: ManageableListPageEmptyListSettings(
          icon: iconGpsTrail,
          descriptionIcon: iconGpsTrail,
          title: L10n.get.app.gpsTrailListPageEmptyListTitle,
          description: L10n.get.app.gpsTrailListPageEmptyListDescription,
        ),
        deleteWidget: (context, trail) =>
            Text(gpsTrailManager.deleteMessage(context, trail)),
        deleteItem: (context, trail) => gpsTrailManager.delete(trail.id),
        editPageBuilder: (trail) => SaveGpsTrailPage.edit(trail),
        detailPageBuilder: (trail) => GpsTrailPage(trail),
      ),
    );
  }

  Widget _buildListItem(BuildContext context, GpsTrail trail) {
    var model = GpsTrailListItemModel(context, trail);
    return ManageableListImageItem(
      title: model.title,
      subtitle: model.subtitle,
      subtitleStyle: model.subtitleStyle,
      trailing: model.trailing,
      showPlaceholder: false,
    );
  }
}
