import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/model/gen/anglers_log.pb.dart';
import 'package:mobile/pages/photo_gallery_page.dart';
import 'package:mobile/pages/save_fishing_license_page.dart';
import 'package:mobile/utils/protobuf_utils.dart';
import 'package:mobile/widgets/fishing_license_card.dart';
import 'package:mobile/widgets/photo.dart';
import 'package:mockito/mockito.dart';

import '../../../../adair-flutter-lib/test/test_utils/testable.dart';
import '../../../../adair-flutter-lib/test/test_utils/widget.dart';
import '../mocks/stubbed_managers.dart';
import '../test_utils.dart';

void main() {
  late StubbedManagers managers;

  setUp(() async {
    managers = await StubbedManagers.create();

    when(managers.lib.ioWrapper.isAndroid).thenReturn(false);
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

  testWidgets("Name is shown", (tester) async {
    await pumpContext(
      tester,
      (_) => FishingLicenseCard(FishingLicense(name: "Ontario")),
    );
    expect(find.text("Ontario"), findsOneWidget);
  });

  testWidgets("Missing photos show placeholders", (tester) async {
    await pumpContext(
      tester,
      (_) => FishingLicenseCard(FishingLicense(name: "Ontario")),
    );
    expect(find.text("No photo"), findsNWidgets(2));
    expect(find.byType(Photo), findsNothing);
  });

  testWidgets("Front and back photos are shown", (tester) async {
    await stubImage(managers, tester, "flutter_logo.png", anyName: true);
    when(
      managers.fishingLicenseManager.imageNames(any),
    ).thenReturn(["flutter_logo.png", "flutter_logo.png"]);

    await pumpContext(
      tester,
      (_) => FishingLicenseCard(
        FishingLicense(
          name: "Ontario",
          frontImageName: "flutter_logo.png",
          backImageName: "flutter_logo.png",
        ),
      ),
    );

    expect(find.byType(Photo), findsNWidgets(2));
    expect(find.text("No photo"), findsNothing);
    expect(find.text("Front"), findsOneWidget);
    expect(find.text("Back"), findsOneWidget);
  });

  testWidgets("Only front photo shows a back placeholder", (tester) async {
    await stubImage(managers, tester, "flutter_logo.png", anyName: true);
    when(
      managers.fishingLicenseManager.imageNames(any),
    ).thenReturn(["flutter_logo.png"]);

    await pumpContext(
      tester,
      (_) => FishingLicenseCard(
        FishingLicense(name: "Ontario", frontImageName: "flutter_logo.png"),
      ),
    );

    expect(find.byType(Photo), findsOneWidget);
    expect(find.text("No photo"), findsOneWidget);
  });

  testWidgets("Tapping a photo opens the full screen viewer", (tester) async {
    await stubImage(managers, tester, "flutter_logo.png", anyName: true);
    when(
      managers.fishingLicenseManager.imageNames(any),
    ).thenReturn(["flutter_logo.png", "flutter_logo.png"]);

    await pumpContext(
      tester,
      (_) => FishingLicenseCard(
        FishingLicense(
          name: "Ontario",
          frontImageName: "flutter_logo.png",
          backImageName: "flutter_logo.png",
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tapAndSettle(tester, find.byType(Photo).first);
    expect(find.byType(PhotoGalleryPage), findsOneWidget);
  });

  testWidgets("Edit menu item opens the edit page", (tester) async {
    await pumpContext(
      tester,
      (_) =>
          FishingLicenseCard(FishingLicense(id: randomId(), name: "Ontario")),
    );

    await tapAndSettle(tester, find.byIcon(Icons.more_vert));
    await tapAndSettle(tester, find.text("Edit"));

    expect(find.byType(SaveFishingLicensePage), findsOneWidget);
    expect(find.text("Edit Fishing License"), findsOneWidget);
  });

  testWidgets("Delete menu item deletes after confirming", (tester) async {
    var license = FishingLicense(id: randomId(), name: "Ontario");
    await pumpContext(tester, (_) => FishingLicenseCard(license));

    await tapAndSettle(tester, find.byIcon(Icons.more_vert));
    await tapAndSettle(tester, find.text("Delete"));
    expect(find.text("Delete Ontario?"), findsOneWidget);
    verifyNever(managers.fishingLicenseManager.delete(any));

    await tapAndSettle(tester, find.text("DELETE"));
    verify(managers.fishingLicenseManager.delete(license.id)).called(1);
  });

  testWidgets("Delete is cancelled", (tester) async {
    await pumpContext(
      tester,
      (_) =>
          FishingLicenseCard(FishingLicense(id: randomId(), name: "Ontario")),
    );

    await tapAndSettle(tester, find.byIcon(Icons.more_vert));
    await tapAndSettle(tester, find.text("Delete"));
    await tapAndSettle(tester, find.text("CANCEL"));

    verifyNever(managers.fishingLicenseManager.delete(any));
  });
}
