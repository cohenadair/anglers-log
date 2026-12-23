import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/managers/subscription_manager.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:adair_flutter_lib/utils/page.dart';
import 'package:adair_flutter_lib/widgets/min_divider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/utils/protobuf_utils.dart';
import 'package:mobile/utils/report_utils.dart';
import 'package:mobile/widgets/list_item.dart';
import 'package:mobile/widgets/pro_overlay.dart';

import '../model/gen/anglers_log.pb.dart';
import '../pages/manageable_list_page.dart';
import '../pages/save_report_page.dart';
import '../report_manager.dart';
import '../widgets/widget.dart';
import 'anglers_log_pro_page.dart';

class ReportListPage extends StatelessWidget {
  /// The generic type is dynamic here because different kinds of report
  /// objects are rendered in the list.
  final ManageableListPagePickerSettings<dynamic> pickerSettings;

  const ReportListPage({required this.pickerSettings});

  @override
  Widget build(BuildContext context) {
    var reportManager = ReportManager.get;

    return ManageableListPage<dynamic>(
      itemBuilder: _buildItem,
      itemManager: ManageableListPageItemManager<dynamic>(
        listenerManagers: [reportManager],
        loadItems: (_) => _loadItems(context),
        deleteWidget: (context, report) =>
            Text(L10n.get.app.reportListPageConfirmDelete(report.name)),
        deleteItem: (_, item) => reportManager.delete(item.id),
        onAddButtonPressed: () => _onAddPressed(context),
        editPageBuilder: (report) => SaveReportPage.edit(report),
      ),
      pickerSettings: pickerSettings.copyWith(
        isRequired: true,
        title: Text(L10n.get.app.pickerTitleReport),
      ),
    );
  }

  Future<void> _onAddPressed(BuildContext context) async {
    if (!SubscriptionManager.get.isPro) {
      present(context, const AnglersLogProPage());
      return;
    }

    Report? savedReport;
    await present(
      context,
      SaveReportPage(onSaved: (report) => savedReport = report),
    );

    var newReport = savedReport;
    if (newReport == null || !context.mounted) {
      return;
    }

    // Pick the new report so it's shown immediately.
    if (pickerSettings.onPicked(context, {newReport})) {
      Navigator.of(context).pop();
    }
  }

  ManageableListPageItemModel _buildItem(BuildContext context, dynamic item) {
    var reportManager = ReportManager.get;

    if (item is Report) {
      return ManageableListPageItemModel(
        child: Text(
          reportManager.displayName(context, item),
          style: context.stylePrimary,
        ),
        isEditable: item.isCustom,
      );
    } else if (item == _ItemType.headingNoteDivider) {
      return _buildImmutableItem(context, _buildCustomReportsHeader(context));
    } else if (item == _ItemType.divider) {
      return _buildImmutableItem(context, const MinDivider());
    } else if (item == _ItemType.blurredReports) {
      return _buildImmutableItem(context, _buildBlurredReports(context));
    } else {
      assert(false, "Unknown item type: $item");
      return _buildImmutableItem(context, const SizedBox());
    }
  }

  Widget _buildCustomReportsHeader(BuildContext context) {
    var reportManager = ReportManager.get;

    return HeadingNoteDivider(
      hideNote: reportManager.list().isNotEmpty,
      hideDivider: reportManager.defaultReports.isEmpty,
      title: L10n.get.app.reportListPageReportTitle,
      note: L10n.get.app.reportListPageReportAddNote,
      noteIcon: Icons.add,
      padding: insetsBottomSmall,
    );
  }

  Widget _buildBlurredReports(BuildContext context) {
    var reportManager = ReportManager.get;

    return Padding(
      padding: insetsBottomDefault,
      child: Column(
        children: [
          _buildCustomReportsHeader(context),
          ProOverlay(
            description: L10n.get.app.reportListPageReportsProDescription,
            proWidget: Column(
              children: reportManager
                  .listSortedByDisplayName(context)
                  .map(
                    (e) => ListItem(
                      title: Text(e.name),
                      onTap: () {
                        pickerSettings.onPicked(context, {e});
                        Navigator.of(context).pop();
                      },
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  ManageableListPageItemModel _buildImmutableItem(
    BuildContext context,
    Widget child,
  ) {
    return ManageableListPageItemModel(
      child: child,
      isEditable: false,
      isSelectable: false,
    );
  }

  List<dynamic> _loadItems(BuildContext context) {
    var reportManager = ReportManager.get;

    var section1 = [reportIdPersonalBests];
    var section2 = [
      reportIdCatchSummary,
      reportIdSpeciesSummary,
      reportIdTripSummary,
    ];

    var result = [];
    var defaultReports = reportManager.defaultReports;

    var section1Reports = defaultReports.where((e) => section1.contains(e.id));
    if (section1Reports.isNotEmpty) {
      result.addAll(section1Reports);
    }

    var section2Reports = defaultReports.where((e) => section2.contains(e.id));
    if (section2Reports.isNotEmpty) {
      if (section1Reports.isNotEmpty) {
        result.add(_ItemType.divider);
      }
      result.addAll(section2Reports);
    }

    var remainingReports = defaultReports.where(
      (e) => !section1.contains(e.id) && !section2.contains(e.id),
    );
    if (remainingReports.isNotEmpty) {
      if (section2Reports.isNotEmpty) {
        result.add(_ItemType.divider);
      }
      result.addAll(remainingReports);
    }

    if (SubscriptionManager.get.isFree && reportManager.entityCount > 0) {
      result.add(_ItemType.blurredReports);
    } else {
      result.add(_ItemType.headingNoteDivider);
      result.addAll(reportManager.listSortedByDisplayName(context));
    }

    return result;
  }
}

/// Helper for non-[Report] types to be shown in the list.
enum _ItemType { divider, headingNoteDivider, blurredReports }
