import 'dart:async';

import 'package:adair_flutter_lib/utils/page.dart';
import 'package:adair_flutter_lib/widgets/min_divider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/model/gen/anglers_log.pb.dart';
import 'package:mobile/pages/anglers_log_pro_page.dart';
import 'package:mobile/pages/manageable_list_page.dart';
import 'package:mobile/pages/report_list_page.dart';
import 'package:mobile/pages/save_report_page.dart';
import 'package:mobile/utils/protobuf_utils.dart';
import 'package:mobile/utils/report_utils.dart';
import 'package:mobile/widgets/button.dart';
import 'package:mobile/widgets/list_item.dart';
import 'package:mobile/widgets/pro_overlay.dart';
import 'package:mobile/widgets/text.dart';
import 'package:mobile/widgets/widget.dart';
import 'package:mockito/mockito.dart';

import '../../../../adair-flutter-lib/test/test_utils/finder.dart';
import '../../../../adair-flutter-lib/test/test_utils/testable.dart';
import '../../../../adair-flutter-lib/test/test_utils/widget.dart';
import '../mocks/stubbed_managers.dart';

void main() {
  late StubbedManagers managers;

  var summaries = <Report>[
    Report()
      ..id = randomId()
      ..name = "Summary 1"
      ..type = Report_Type.summary,
    Report()
      ..id = randomId()
      ..name = "Summary 2"
      ..type = Report_Type.summary,
  ];

  var comparisons = <Report>[
    Report()
      ..id = randomId()
      ..name = "Comparison 1"
      ..type = Report_Type.comparison,
    Report()
      ..id = randomId()
      ..name = "Comparison 2"
      ..type = Report_Type.comparison,
  ];

  setUp(() {
    managers = StubbedManagers.create();

    when(
      managers.localDatabaseManager.insertOrReplace(any, any),
    ).thenAnswer((_) => Future.value(true));
    when(
      managers.localDatabaseManager.deleteEntity(any, any),
    ).thenAnswer((_) => Future.value(true));

    when(
      managers.lib.subscriptionManager.stream,
    ).thenAnswer((_) => const Stream.empty());
    when(managers.lib.subscriptionManager.isPro).thenReturn(true);
    when(managers.lib.subscriptionManager.isFree).thenReturn(false);

    when(managers.baitManager.list()).thenReturn([]);

    when(
      managers.reportManager.list(),
    ).thenReturn([...comparisons, ...summaries]);
    when(
      managers.reportManager.listSortedByDisplayName(any),
    ).thenReturn([...comparisons, ...summaries]);
    when(managers.reportManager.defaultReports).thenReturn([
      Report(id: reportIdPersonalBests),
      Report(id: reportIdCatchSummary),
      Report(id: reportIdTripSummary),
    ]);
    when(managers.reportManager.displayName(any, any)).thenAnswer((invocation) {
      var id = invocation.positionalArguments[1].id;
      if (id == reportIdPersonalBests) {
        return "Personal Bests";
      } else if (id == reportIdCatchSummary) {
        return "Catch Summary";
      } else if (id == reportIdTripSummary) {
        return "Trip Summary";
      }
      return invocation.positionalArguments[1].name;
    });

    when(
      managers.userPreferenceManager.waterDepthSystem,
    ).thenReturn(MeasurementSystem.metric);
    when(
      managers.userPreferenceManager.waterTemperatureSystem,
    ).thenReturn(MeasurementSystem.metric);
    when(
      managers.userPreferenceManager.catchLengthSystem,
    ).thenReturn(MeasurementSystem.metric);
    when(
      managers.userPreferenceManager.catchWeightSystem,
    ).thenReturn(MeasurementSystem.metric);
    when(
      managers.userPreferenceManager.catchWeightSystem,
    ).thenReturn(MeasurementSystem.metric);
    when(
      managers.userPreferenceManager.airTemperatureSystem,
    ).thenReturn(MeasurementSystem.metric);
    when(
      managers.userPreferenceManager.airVisibilitySystem,
    ).thenReturn(MeasurementSystem.metric);
    when(
      managers.userPreferenceManager.airPressureSystem,
    ).thenReturn(MeasurementSystem.metric);
    when(
      managers.userPreferenceManager.windSpeedSystem,
    ).thenReturn(MeasurementSystem.metric);
    when(managers.userPreferenceManager.catchFieldIds).thenReturn([]);
    when(managers.userPreferenceManager.atmosphereFieldIds).thenReturn([]);
  });

  testWidgets("Current item is selected", (tester) async {
    await tester.pumpWidget(
      Testable(
        (_) => ReportListPage(
          pickerSettings: ManageableListPagePickerSettings.single(
            onPicked: (_, __) => true,
            initialValue: comparisons.first,
          ),
        ),
      ),
    );

    expect(
      find.descendant(
        of: find.widgetWithText(ManageableListItem, "Comparison 1"),
        matching: find.byIcon(Icons.check),
      ),
      findsOneWidget,
    );
  });

  testWidgets("Callback is invoked", (tester) async {
    dynamic pickedReport;
    await tester.pumpWidget(
      Testable(
        (_) => ReportListPage(
          pickerSettings: ManageableListPagePickerSettings.single(
            onPicked: (_, report) {
              pickedReport = report;
              return true;
            },
            initialValue: comparisons.first,
          ),
        ),
      ),
    );

    await tapAndSettle(tester, find.text("Summary 1"));

    expect(pickedReport, isNotNull);
    expect(pickedReport.type, Report_Type.summary);
    expect(pickedReport.name, "Summary 1");
  });

  testWidgets("Different item types are displayed correctly", (tester) async {
    await tester.pumpWidget(
      Testable(
        (_) => ReportListPage(
          pickerSettings: ManageableListPagePickerSettings.single(
            onPicked: (_, __) => true,
          ),
        ),
      ),
    );

    expect(find.text("Catch Summary"), findsOneWidget);
    expect(find.text("Trip Summary"), findsOneWidget);
    expect(find.text("Personal Bests"), findsOneWidget);
    expect(find.text("Custom Reports"), findsOneWidget);
    expect(find.text("Comparison 1"), findsOneWidget);
    expect(find.text("Comparison 2"), findsOneWidget);
    expect(find.text("Summary 1"), findsOneWidget);
    expect(find.text("Summary 2"), findsOneWidget);
  });

  testWidgets("Delete reports", (tester) async {
    when(
      managers.reportManager.delete(any),
    ).thenAnswer((_) => Future.value(true));

    await tester.pumpWidget(
      Testable(
        (_) => ReportListPage(
          pickerSettings: ManageableListPagePickerSettings.single(
            onPicked: (_, __) => true,
          ),
        ),
      ),
    );

    await tapAndSettle(tester, find.widgetWithText(ActionButton, "EDIT"));
    await tapAndSettle(
      tester,
      find.descendant(
        of: find.widgetWithText(ManageableListItem, "Comparison 1"),
        matching: find.byIcon(Icons.delete),
      ),
    );
    await tapAndSettle(tester, find.text("DELETE"));

    verify(managers.reportManager.delete(comparisons.first.id)).called(1);
  });

  testWidgets("Default reports cannot be deleted", (tester) async {
    await tester.pumpWidget(
      Testable(
        (_) => ReportListPage(
          pickerSettings: ManageableListPagePickerSettings.single(
            onPicked: (_, __) => true,
          ),
        ),
      ),
    );

    await tapAndSettle(tester, find.widgetWithText(ActionButton, "EDIT"));

    var crossFade = tester.firstWidget<AnimatedCrossFade>(
      find.descendant(
        of: find.widgetWithText(ManageableListItem, "Catch Summary"),
        matching: find.byType(AnimatedCrossFade),
      ),
    );

    // The Empty widget is shown.
    expect(crossFade.crossFadeState, CrossFadeState.showSecond);
  });

  testWidgets("Note shown when custom reports is empty", (tester) async {
    when(managers.reportManager.list()).thenReturn([]);

    await tester.pumpWidget(
      Testable(
        (_) => ReportListPage(
          pickerSettings: ManageableListPagePickerSettings.single(
            onPicked: (_, __) => true,
          ),
        ),
      ),
    );

    expect(find.byType(IconLabel), findsOneWidget);
  });

  testWidgets("Custom reports are sorted alphabetically", (tester) async {
    await tester.pumpWidget(
      Testable(
        (_) => ReportListPage(
          pickerSettings: ManageableListPagePickerSettings.single(
            onPicked: (_, __) => true,
            isRequired: true,
          ),
        ),
      ),
    );

    var textWidgets = find.descendant(
      of: find.byType(ManageableListItem),
      matching: find.byType(Text),
    );
    expect(
      (textWidgets.at(0).evaluate().single.widget as Text).data,
      "Personal Bests",
    );
    expect(
      (textWidgets.at(2).evaluate().single.widget as Text).data,
      "Catch Summary",
    );
    expect(
      (textWidgets.at(4).evaluate().single.widget as Text).data,
      "Trip Summary",
    );
    expect(
      (textWidgets.at(6).evaluate().single.widget as Text).data,
      "Comparison 1",
    );
    expect(
      (textWidgets.at(8).evaluate().single.widget as Text).data,
      "Comparison 2",
    );
    expect(
      (textWidgets.at(10).evaluate().single.widget as Text).data,
      "Summary 1",
    );
    expect(
      (textWidgets.at(12).evaluate().single.widget as Text).data,
      "Summary 2",
    );
  });

  testWidgets("ProPage is shown when user is not pro", (tester) async {
    when(
      managers.baitManager.attachmentsDisplayValues(any, any),
    ).thenReturn([]);
    when(managers.fishingSpotManager.list(any)).thenReturn([]);

    when(managers.lib.subscriptionManager.isPro).thenReturn(false);
    when(
      managers.lib.subscriptionManager.subscriptions(),
    ).thenAnswer((_) => Future.value(null));

    await tester.pumpWidget(
      Testable(
        (_) => ReportListPage(
          pickerSettings: ManageableListPagePickerSettings.single(
            onPicked: (_, __) => true,
            isRequired: true,
          ),
        ),
      ),
    );

    await tapAndSettle(tester, find.byIcon(Icons.add));
    expect(find.byType(AnglersLogProPage), findsOneWidget);

    await tapAndSettle(tester, find.byType(CloseButton));

    when(managers.lib.subscriptionManager.isPro).thenReturn(true);
    await tapAndSettle(tester, find.byIcon(Icons.add));
    expect(find.byType(SaveReportPage), findsOneWidget);
  });

  testWidgets("New report is picked and picker is closed", (tester) async {
    when(
      managers.reportManager.addOrUpdate(any),
    ).thenAnswer((_) => Future.value(true));
    when(managers.reportManager.nameExists(any)).thenReturn(false);
    when(managers.fishingSpotManager.list(any)).thenReturn([]);
    when(
      managers.baitManager.attachmentsDisplayValues(any, any),
    ).thenReturn([]);

    dynamic pickedReport;
    await pumpContext(
      tester,
      (context) => Scaffold(
        body: TextButton(
          child: const Text("OPEN"),
          onPressed: () => present(
            context,
            ReportListPage(
              pickerSettings: ManageableListPagePickerSettings.single(
                onPicked: (_, report) {
                  pickedReport = report;
                  return true;
                },
                initialValue: comparisons.first,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text("OPEN"));
    expect(find.byType(ReportListPage), findsOneWidget);

    await tapAndSettle(tester, find.byIcon(Icons.add));
    await enterTextAndSettle(
      tester,
      find.widgetWithText(TextField, "Name"),
      "New Report",
    );
    await tapAndSettle(tester, find.text("SAVE"));

    expect(pickedReport.name, "New Report");
    expect(find.byType(SaveReportPage), findsNothing);
    expect(find.byType(ReportListPage), findsNothing);
  });

  testWidgets("Picker stays open when add is cancelled", (tester) async {
    when(managers.fishingSpotManager.list(any)).thenReturn([]);
    when(
      managers.baitManager.attachmentsDisplayValues(any, any),
    ).thenReturn([]);

    var isPicked = false;
    await pumpContext(
      tester,
      (_) => ReportListPage(
        pickerSettings: ManageableListPagePickerSettings.single(
          onPicked: (_, __) {
            isPicked = true;
            return true;
          },
          initialValue: comparisons.first,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tapAndSettle(tester, find.byIcon(Icons.add));
    expect(find.byType(SaveReportPage), findsOneWidget);
    await tapAndSettle(tester, find.byType(CloseButton));
    await tapAndSettle(tester, find.text("DISCARD"));

    expect(isPicked, isFalse);
    expect(find.byType(SaveReportPage), findsNothing);
    expect(find.byType(ReportListPage), findsOneWidget);
  });

  testWidgets("Dividers are rendered", (tester) async {
    await tester.pumpWidget(
      Testable(
        (_) => ReportListPage(
          pickerSettings: ManageableListPagePickerSettings.single(
            onPicked: (_, __) => true,
            isRequired: true,
          ),
        ),
      ),
    );

    expect(find.byType(MinDivider), findsNWidgets(2));
    expect(find.byType(HeadingNoteDivider), findsOneWidget);
  });

  testWidgets("All reports are rendered", (tester) async {
    when(managers.reportManager.defaultReports).thenReturn([
      Report(id: reportIdPersonalBests),
      Report(id: reportIdCatchSummary),
      Report(id: reportIdTripSummary),
      Report(id: reportIdFishingSpotSummary),
      Report(id: reportIdAnglerSummary),
    ]);

    await tester.pumpWidget(
      Testable(
        (_) => ReportListPage(
          pickerSettings: ManageableListPagePickerSettings.single(
            onPicked: (_, __) => true,
            isRequired: true,
          ),
        ),
      ),
    );

    var items = findFirst<ManageableListPage>(
      tester,
    ).itemManager.loadItems(null);
    expect(items.length, 12);

    expect(items[0].id, reportIdPersonalBests);
    // items[1] is a MinDivider verified below.
    expect(items[2].id, reportIdCatchSummary);
    expect(items[3].id, reportIdTripSummary);
    // items[4] is a MinDivider verified below.
    expect(items[5].id, reportIdFishingSpotSummary);
    expect(items[6].id, reportIdAnglerSummary);
    // items[7] is a HeadingNoteDivider verified below.
    expect(items[8].name, "Comparison 1");
    expect(items[9].name, "Comparison 2");
    expect(items[10].name, "Summary 1");
    expect(items[11].name, "Summary 2");

    expect(find.byType(MinDivider), findsNWidgets(3));
    expect(find.byType(HeadingNoteDivider), findsOneWidget);
  });

  testWidgets("Pro overlay on custom reports is shown", (tester) async {
    when(managers.lib.subscriptionManager.isFree).thenReturn(true);
    when(managers.reportManager.defaultReports).thenReturn([
      Report(id: reportIdPersonalBests),
      Report(id: reportIdCatchSummary),
    ]);
    when(managers.reportManager.entityCount).thenReturn(1);

    await tester.pumpWidget(
      Testable(
        (_) => ReportListPage(
          pickerSettings: ManageableListPagePickerSettings.single(
            onPicked: (_, __) => true,
            isRequired: true,
          ),
        ),
      ),
    );

    expect(find.byType(ProOverlay), findsOneWidget);
  });

  testWidgets("Pro overlay shows custom reports on upgrade", (tester) async {
    var subscriptionController = StreamController.broadcast(sync: true);
    when(
      managers.lib.subscriptionManager.stream,
    ).thenAnswer((_) => subscriptionController.stream);

    when(managers.reportManager.defaultReports).thenReturn([
      Report(id: reportIdPersonalBests),
      Report(id: reportIdCatchSummary),
    ]);
    when(managers.reportManager.entityCount).thenReturn(1);
    when(
      managers.reportManager.listSortedByDisplayName(any),
    ).thenReturn([Report(id: randomId(), name: "Test Custom Report")]);

    // Start as a free user.
    when(managers.lib.subscriptionManager.isFree).thenReturn(true);

    var invoked = false;
    await tester.pumpWidget(
      Testable(
        (_) => ReportListPage(
          pickerSettings: ManageableListPagePickerSettings.single(
            onPicked: (_, __) {
              invoked = true;
              return true;
            },
            isRequired: true,
          ),
        ),
      ),
    );
    expect(find.text("UPGRADE"), findsOneWidget);
    expect(find.text("Test Custom Report"), findsNothing);

    // Upgrade.
    subscriptionController.add(null);
    when(managers.lib.subscriptionManager.isFree).thenReturn(false);
    await tester.pumpAndSettle();

    expect(find.text("UPGRADE"), findsNothing);
    expect(find.text("Test Custom Report"), findsOneWidget);

    // Ensure custom report is selectable.
    await tapAndSettle(tester, find.text("Test Custom Report"));
    expect(find.byType(ReportListPage), findsNothing);
    expect(invoked, isTrue);
  });

  testWidgets("Pro overlay on custom reports is hidden", (tester) async {
    when(managers.lib.subscriptionManager.isFree).thenReturn(true);
    when(managers.reportManager.defaultReports).thenReturn([
      Report(id: reportIdPersonalBests),
      Report(id: reportIdCatchSummary),
    ]);
    when(managers.reportManager.entityCount).thenReturn(0);

    await tester.pumpWidget(
      Testable(
        (_) => ReportListPage(
          pickerSettings: ManageableListPagePickerSettings.single(
            onPicked: (_, __) => true,
            isRequired: true,
          ),
        ),
      ),
    );

    expect(find.byType(ProOverlay), findsNothing);
  });
}
