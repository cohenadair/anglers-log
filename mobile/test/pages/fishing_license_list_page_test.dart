import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/model/gen/anglers_log.pb.dart';
import 'package:mobile/pages/fishing_license_list_page.dart';
import 'package:mobile/pages/save_fishing_license_page.dart';
import 'package:mobile/utils/protobuf_utils.dart';
import 'package:mobile/widgets/fishing_license_card.dart';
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

    when(
      managers.fishingLicenseManager.listSortedByDisplayName(any),
    ).thenReturn(licenses);
    when(managers.fishingLicenseManager.imageNames(any)).thenReturn([]);
    when(
      managers.fishingLicenseManager.displayName(any, any),
    ).thenAnswer((i) => (i.positionalArguments[1] as FishingLicense).name);
  });

  testWidgets("Title includes number of licenses", (tester) async {
    await pumpContext(tester, (_) => const FishingLicenseListPage());
    expect(find.text("Fishing Licenses (2)"), findsOneWidget);
  });

  testWidgets("A card is shown for each license", (tester) async {
    await pumpContext(tester, (_) => const FishingLicenseListPage());
    expect(find.byType(FishingLicenseCard), findsNWidgets(2));
    expect(find.text("Florida"), findsOneWidget);
    expect(find.text("Ontario"), findsOneWidget);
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

    expect(find.text("No Fishing Licenses"), findsOneWidget);
    expect(find.byType(FishingLicenseCard), findsNothing);
  });

  testWidgets("Add button opens the save page", (tester) async {
    when(managers.fishingLicenseManager.nameExists(any)).thenReturn(false);

    await pumpContext(tester, (_) => const FishingLicenseListPage());
    await tapAndSettle(tester, find.byIcon(Icons.add));

    expect(find.byType(SaveFishingLicensePage), findsOneWidget);
  });
}
