import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/res/theme.dart';
import 'package:mobile/utils/catch_utils.dart';
import 'package:quiver/strings.dart';

import '../model/gen/anglers_log.pb.dart';
import '../pages/manageable_list_page.dart';
import '../trip_manager.dart';
import '../utils/protobuf_utils.dart';
import '../widgets/list_item.dart';
import 'save_trip_page.dart';
import 'trip_page.dart';

class TripListPage extends StatelessWidget {
  final Iterable<Id> ids;

  /// See [ManageableListPage.pickerSettings].
  final ManageableListPagePickerSettings<Trip>? pickerSettings;

  const TripListPage({this.ids = const [], this.pickerSettings});

  @override
  Widget build(BuildContext context) {
    var tripManager = TripManager.get;

    return ManageableListPage<Trip>(
      titleBuilder: (trips) =>
          Text(L10n.get.app.tripListPageTitle(trips.length)),
      forceCenterTitle: pickerSettings == null,
      searchDelegate: ManageableListPageSearchDelegate(
        hint: L10n.get.app.tripListPageSearchHint,
      ),
      pickerSettings: pickerSettings?.copyWith(
        title: Text(L10n.get.app.pickerTitleTrip),
      ),
      itemBuilder: (context, trip) =>
          _buildListItem(context, tripManager, trip),
      itemsHaveThumbnail: true,
      itemManager: ManageableListPageItemManager<Trip>(
        listenerManagers: [tripManager],
        loadItems: (query) => tripManager.trips(
          context,
          filter: query,
          opt: TripFilterOptions(tripIds: ids),
        ),
        emptyItemsSettings: ManageableListPageEmptyListSettings(
          icon: Icons.public,
          title: L10n.get.app.tripListPageEmptyListTitle,
          description: L10n.get.app.tripListPageEmptyListDescription,
        ),
        deleteWidget: (context, trip) =>
            Text(tripManager.deleteMessage(context, trip)),
        deleteItem: (context, cat) => tripManager.delete(cat.id),
        addPageBuilder: () => const SaveTripPage(),
        detailPageBuilder: (trip) => TripPage(trip),
        editPageBuilder: (trip) => SaveTripPage.edit(trip),
      ),
    );
  }

  ManageableListPageItemModel _buildListItem(
    BuildContext context,
    TripManager tripManager,
    Trip trip,
  ) {
    var date = trip.elapsedDisplayValue(context);

    String? title;
    String? subtitle;
    if (isNotEmpty(trip.name)) {
      title = trip.name;
      subtitle = date;
    } else {
      title = date;
    }

    var numberOfCatches = tripManager.numberOfCatches(trip);
    var subtitle2 = formatNumberOfCatches(context, numberOfCatches);
    var subtitle2Style = context.styleSuccess;
    if (numberOfCatches <= 0) {
      subtitle2 = L10n.get.app.tripSkunked;
      subtitle2Style = context.styleError;
    }

    return ManageableListPageItemModel(
      child: ManageableListImageItem(
        imageName: trip.imageNames.firstOrNull,
        title: title,
        subtitle: subtitle,
        subtitle2: subtitle2,
        subtitle2Style: subtitle2Style.copyWith(
          fontSize: context.styleSubtitle.fontSize,
        ),
      ),
    );
  }
}
