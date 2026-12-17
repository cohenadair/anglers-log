import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/fishing_license_manager.dart';
import 'package:mobile/model/gen/anglers_log.pb.dart';
import 'package:mobile/utils/protobuf_utils.dart';
import 'package:mockito/mockito.dart';

import '../../../adair-flutter-lib/test/test_utils/testable.dart';
import 'mocks/stubbed_managers.dart';

void main() {
  late StubbedManagers managers;
  late FishingLicenseManager fishingLicenseManager;

  setUp(() async {
    managers = await StubbedManagers.create();

    when(
      managers.localDatabaseManager.insertOrReplace(any, any),
    ).thenAnswer((_) => Future.value(true));

    when(
      managers.imageManager.save(any, compress: anyNamed("compress")),
    ).thenAnswer((invocation) {
      return Future.value(
        (invocation.positionalArguments.first as List<File>)
            .map((f) => f.path)
            .toList(),
      );
    });

    FishingLicenseManager.reset();
    fishingLicenseManager = FishingLicenseManager.get;
  });

  test("Table name", () {
    expect(fishingLicenseManager.tableName, "fishing_license");
  });

  test("Image names with front and back", () {
    var license = FishingLicense(
      frontImageName: "front",
      backImageName: "back",
    );
    expect(fishingLicenseManager.imageNames(license), ["front", "back"]);
  });

  test("Image names with front only", () {
    var license = FishingLicense(frontImageName: "front");
    expect(fishingLicenseManager.imageNames(license), ["front"]);
  });

  test("Image names with back only", () {
    var license = FishingLicense(backImageName: "back");
    expect(fishingLicenseManager.imageNames(license), ["back"]);
  });

  test("Image names with no images", () {
    expect(fishingLicenseManager.imageNames(FishingLicense()), isEmpty);
  });

  test("Add saves front and back images", () async {
    var id = randomId();
    await fishingLicenseManager.addOrUpdate(
      FishingLicense(id: id, name: "Ontario"),
      frontImageFile: File("front.jpg"),
      backImageFile: File("back.jpg"),
    );

    var license = fishingLicenseManager.entity(id)!;
    expect(license.frontImageName, "front.jpg");
    expect(license.backImageName, "back.jpg");
  });

  test("Add saves front image only", () async {
    var id = randomId();
    await fishingLicenseManager.addOrUpdate(
      FishingLicense(id: id, name: "Ontario"),
      frontImageFile: File("front.jpg"),
    );

    var license = fishingLicenseManager.entity(id)!;
    expect(license.frontImageName, "front.jpg");
    expect(license.hasBackImageName(), isFalse);
  });

  test("Add saves back image only", () async {
    var id = randomId();
    await fishingLicenseManager.addOrUpdate(
      FishingLicense(id: id, name: "Ontario"),
      backImageFile: File("back.jpg"),
    );

    var license = fishingLicenseManager.entity(id)!;
    expect(license.hasFrontImageName(), isFalse);
    expect(license.backImageName, "back.jpg");
  });

  test("Update without images clears existing image names", () async {
    var id = randomId();
    await fishingLicenseManager.addOrUpdate(
      FishingLicense(id: id, name: "Ontario"),
      frontImageFile: File("front.jpg"),
      backImageFile: File("back.jpg"),
    );

    await fishingLicenseManager.addOrUpdate(
      FishingLicense(
        id: id,
        name: "Ontario",
        frontImageName: "front.jpg",
        backImageName: "back.jpg",
      ),
    );

    var license = fishingLicenseManager.entity(id)!;
    expect(license.hasFrontImageName(), isFalse);
    expect(license.hasBackImageName(), isFalse);
  });

  test("Image that fails to save isn't attached", () async {
    when(
      managers.imageManager.save(any, compress: anyNamed("compress")),
    ).thenAnswer((_) => Future.value([]));

    var id = randomId();
    await fishingLicenseManager.addOrUpdate(
      FishingLicense(id: id, name: "Ontario"),
      frontImageFile: File("front.jpg"),
      backImageFile: File("back.jpg"),
    );

    var license = fishingLicenseManager.entity(id)!;
    expect(license.hasFrontImageName(), isFalse);
    expect(license.hasBackImageName(), isFalse);
  });

  testWidgets("Delete message includes name", (tester) async {
    expect(
      fishingLicenseManager.deleteMessage(
        await buildContext(tester),
        FishingLicense(name: "Ontario"),
      ),
      "Are you sure you want to delete Ontario? This cannot be undone.",
    );
  });
}
