import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/model/gen/anglers_log.pb.dart';
import 'package:mobile/pages/fishing_license_list_page.dart';
import 'package:mobile/pages/save_fishing_license_page.dart';
import 'package:mobile/utils/protobuf_utils.dart';
import 'package:mobile/widgets/fishing_license_list_item.dart';
import 'package:mobile/widgets/button.dart';
import 'package:mockito/mockito.dart';

import '../../../../adair-flutter-lib/test/test_utils/testable.dart';
import '../../../../adair-flutter-lib/test/test_utils/widget.dart';
import '../mocks/stubbed_managers.dart';

void main() {
  late StubbedManagers managers;

  var licenses = [
    FishingLicense(id: randomId(), name: "Florida"),
    FishingLicense(id: randomId(), name: "Ontario"),
  ];

  setUp(() async {
    managers = await StubbedManagers.create();

    when(managers.lib.ioWrapper.isAndroid).thenReturn(false);
    when(
      managers.fishingLicenseManager.listSortedByDisplayName(any),
    ).thenReturn(licenses);
    when(managers.fishingLicenseManager.imageNames(any)).thenReturn([]);
    when(managers.fishingLicenseManager.nameExists(any)).thenReturn(false);
    when(
      managers.fishingLicenseManager.displayName(any, any),
    ).thenAnswer((i) => (i.positionalArguments[1] as FishingLicense).name);
    when(
      managers.fishingLicenseManager.deleteMessage(any, any),
    ).thenReturn("Delete Ontario?");
    when(
      managers.fishingLicenseManager.delete(any),
    ).thenAnswer((_) => Future.value(true));
  });

  testWidgets("Title includes number of licenses", (tester) async {
    await pumpContext(tester, (_) => const FishingLicenseListPage());
    expect(find.text("Licences (2)"), findsOneWidget);
  });

  testWidgets("An item is shown for each license", (tester) async {
    await pumpContext(tester, (_) => const FishingLicenseListPage());
    expect(find.byType(FishingLicenseListItem), findsNWidgets(2));
    expect(find.text("Florida"), findsOneWidget);
    expect(find.text("Ontario"), findsOneWidget);
  });

  testWidgets("Items have no menu or chevron", (tester) async {
    await pumpContext(tester, (_) => const FishingLicenseListPage());
    expect(find.byIcon(Icons.more_vert), findsNothing);
    expect(find.byIcon(Icons.chevron_right), findsNothing);
  });

  testWidgets("Tapping an item does nothing", (tester) async {
    await pumpContext(tester, (_) => const FishingLicenseListPage());
    await tapAndSettle(tester, find.text("Florida"));
    expect(find.byType(SaveFishingLicensePage), findsNothing);
  });

  testWidgets("No search bar is shown", (tester) async {
    await pumpContext(tester, (_) => const FishingLicenseListPage());
    expect(find.byIcon(Icons.search), findsNothing);
  });

  testWidgets("Empty list placeholder", (tester) async {
    when(
      managers.fishingLicenseManager.listSortedByDisplayName(any),
    ).thenReturn([]);

    await pumpContext(tester, (_) => const FishingLicenseListPage());

    expect(find.text("No Licences"), findsOneWidget);
    expect(find.byType(FishingLicenseListItem), findsNothing);
  });

  testWidgets("Add button opens the save page", (tester) async {
    await pumpContext(tester, (_) => const FishingLicenseListPage());
    await tapAndSettle(tester, find.byIcon(Icons.add));

    expect(find.byType(SaveFishingLicensePage), findsOneWidget);
  });

  testWidgets("Tapping an item while editing opens the edit page", (
    tester,
  ) async {
    await pumpContext(tester, (_) => const FishingLicenseListPage());
    await tapAndSettle(tester, find.widgetWithText(ActionButton, "EDIT"));
    await tapAndSettle(tester, find.text("Florida"));

    expect(find.byType(SaveFishingLicensePage), findsOneWidget);
  });

  testWidgets("Delete while editing deletes after confirming", (tester) async {
    await pumpContext(tester, (_) => const FishingLicenseListPage());
    await tapAndSettle(tester, find.widgetWithText(ActionButton, "EDIT"));
    await tapAndSettle(tester, find.byIcon(Icons.delete).first);

    expect(find.text("Delete Ontario?"), findsOneWidget);
    verifyNever(managers.fishingLicenseManager.delete(any));

    await tapAndSettle(tester, find.text("DELETE"));
    verify(managers.fishingLicenseManager.delete(licenses.first.id)).called(1);
  });
}
