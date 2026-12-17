import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/model/gen/anglers_log.pb.dart';
import 'package:mobile/pages/save_fishing_license_page.dart';
import 'package:mobile/utils/protobuf_utils.dart';
import 'package:mockito/mockito.dart';

import '../../../../adair-flutter-lib/test/test_utils/testable.dart';
import '../../../../adair-flutter-lib/test/test_utils/widget.dart';
import '../mocks/stubbed_managers.dart';
import '../test_utils.dart';

void main() {
  late StubbedManagers managers;

  setUp(() async {
    managers = await StubbedManagers.create();

    when(
      managers.fishingLicenseManager.addOrUpdate(
        any,
        frontImageFile: anyNamed("frontImageFile"),
        backImageFile: anyNamed("backImageFile"),
      ),
    ).thenAnswer((_) => Future.value(true));
    when(managers.fishingLicenseManager.nameExists(any)).thenReturn(false);
  });

  testWidgets("New title", (tester) async {
    await pumpContext(tester, (_) => const SaveFishingLicensePage());
    expect(find.text("New Fishing License"), findsOneWidget);
  });

  testWidgets("Edit title", (tester) async {
    await pumpContext(
      tester,
      (_) => SaveFishingLicensePage.edit(FishingLicense(name: "Ontario")),
    );
    expect(find.text("Edit Fishing License"), findsOneWidget);
  });

  testWidgets("Front and back photo inputs are labelled", (tester) async {
    await pumpContext(tester, (_) => const SaveFishingLicensePage());
    await tester.pumpAndSettle();
    expect(find.text("Front Photo"), findsOneWidget);
    expect(find.text("Back Photo"), findsOneWidget);
  });

  testWidgets("Save is disabled without a name", (tester) async {
    await pumpContext(tester, (_) => const SaveFishingLicensePage());
    await tester.pumpAndSettle();

    await tapAndSettle(tester, find.text("SAVE"));

    verifyNever(
      managers.fishingLicenseManager.addOrUpdate(
        any,
        frontImageFile: anyNamed("frontImageFile"),
        backImageFile: anyNamed("backImageFile"),
      ),
    );
  });

  testWidgets("Save new without photos", (tester) async {
    await pumpContext(tester, (_) => const SaveFishingLicensePage());
    await tester.pumpAndSettle();

    await enterTextAndSettle(tester, find.byType(TextField), "Ontario");
    await tapAndSettle(tester, find.text("SAVE"));

    var result = verify(
      managers.fishingLicenseManager.addOrUpdate(
        captureAny,
        frontImageFile: captureAnyNamed("frontImageFile"),
        backImageFile: captureAnyNamed("backImageFile"),
      ),
    );
    result.called(1);

    expect((result.captured[0] as FishingLicense).name, "Ontario");
    expect(result.captured[1], isNull);
    expect(result.captured[2], isNull);
  });

  testWidgets("Editing keeps ID and updates name", (tester) async {
    var license = FishingLicense(id: randomId(), name: "Ontario");
    await pumpContext(tester, (_) => SaveFishingLicensePage.edit(license));
    await tester.pumpAndSettle();

    expect(find.text("Ontario"), findsOneWidget);

    await enterTextAndSettle(tester, find.byType(TextField), "Florida");
    await tapAndSettle(tester, find.text("SAVE"));

    var result = verify(
      managers.fishingLicenseManager.addOrUpdate(
        captureAny,
        frontImageFile: anyNamed("frontImageFile"),
        backImageFile: anyNamed("backImageFile"),
      ),
    );
    result.called(1);

    var saved = result.captured.first as FishingLicense;
    expect(saved.id, license.id);
    expect(saved.name, "Florida");
  });

  testWidgets("Editing passes existing photos to the manager", (tester) async {
    await stubImage(managers, tester, "flutter_logo.png", anyName: true);

    var license = FishingLicense(
      id: randomId(),
      name: "Ontario",
      frontImageName: "flutter_logo.png",
      backImageName: "flutter_logo.png",
    );
    await pumpContext(tester, (_) => SaveFishingLicensePage.edit(license));
    await tester.pumpAndSettle();

    await tapAndSettle(tester, find.text("SAVE"));

    var result = verify(
      managers.fishingLicenseManager.addOrUpdate(
        any,
        frontImageFile: captureAnyNamed("frontImageFile"),
        backImageFile: captureAnyNamed("backImageFile"),
      ),
    );
    result.called(1);
    expect(result.captured[0], isNotNull);
    expect(result.captured[1], isNotNull);
  });

  testWidgets("Duplicate name shows error", (tester) async {
    when(managers.fishingLicenseManager.nameExists("Ontario")).thenReturn(true);

    await pumpContext(tester, (_) => const SaveFishingLicensePage());
    await tester.pumpAndSettle();

    await enterTextAndSettle(tester, find.byType(TextField), "Ontario");
    expect(find.text("Fishing license already exists"), findsOneWidget);
  });
}
