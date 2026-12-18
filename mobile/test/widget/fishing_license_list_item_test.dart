import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/model/gen/anglers_log.pb.dart';
import 'package:mobile/pages/photo_gallery_page.dart';
import 'package:mobile/widgets/fishing_license_list_item.dart';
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
    when(
      managers.fishingLicenseManager.displayName(any, any),
    ).thenAnswer((i) => (i.positionalArguments[1] as FishingLicense).name);
  });

  testWidgets("Name is shown", (tester) async {
    await pumpContext(
      tester,
      (_) => FishingLicenseListItem(FishingLicense(name: "Ontario")),
    );
    expect(find.text("Ontario"), findsOneWidget);
  });

  testWidgets("Missing photos show placeholders", (tester) async {
    await pumpContext(
      tester,
      (_) => FishingLicenseListItem(FishingLicense(name: "Ontario")),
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
      (_) => FishingLicenseListItem(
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
      (_) => FishingLicenseListItem(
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
      (_) => FishingLicenseListItem(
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
}
