import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/map/map_type.dart';
import 'package:mobile/model/gen/anglers_log.pb.dart';
import 'package:mobile/widgets/static_fishing_spot_map.dart';
import 'package:mockito/mockito.dart';

import '../../../../adair-flutter-lib/test/test_utils/testable.dart';
import '../mocks/mocks.mocks.dart';
import '../mocks/stubbed_managers.dart';

void main() {
  late StubbedManagers managers;

  setUp(() {
    managers = StubbedManagers.create();

    when(
      managers.imageManager.image(fileName: anyNamed("fileName")),
    ).thenAnswer((_) => Future.value(null));

    when(managers.propertiesManager.mapboxApiKey).thenReturn("key");

    when(managers.userPreferenceManager.mapType).thenReturn(MapType.light.id);

    var response = MockResponse();
    when(response.statusCode).thenReturn(HttpStatus.ok);
    when(
      managers.lib.httpWrapper.httpGet(any),
    ).thenAnswer((_) => Future.value(response));
  });

  testWidgets("Failed request shows container", (tester) async {
    when(
      managers.imageManager.image(fileName: anyNamed("fileName")),
    ).thenAnswer((_) => Future.value(null));

    var response = MockResponse();
    when(response.statusCode).thenReturn(HttpStatus.badGateway);
    when(response.body).thenReturn("Body");
    when(
      managers.lib.httpWrapper.httpGet(any),
    ).thenAnswer((_) => Future.value(response));

    await pumpContext(
      tester,
      (_) => StaticFishingSpotMap(FishingSpot(lat: 1.2345, lng: 6.7891)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsNothing);
    verify(managers.lib.httpWrapper.httpGet(captureAny)).called(1);
    verifyNever(managers.imageManager.saveImageBytes(any, any));
  });

  testWidgets("Image is fetched from catch", (tester) async {
    Uint8List? image;
    // runAsync is required here because readAsBytes does real async
    // work and can't be used with pump().
    await tester.runAsync(() async {
      image = await File("test/resources/android_logo.png").readAsBytes();
    });

    when(
      managers.imageManager.image(fileName: anyNamed("fileName")),
    ).thenAnswer((_) => Future.value(image));

    await pumpContext(
      tester,
      (_) => StaticFishingSpotMap(FishingSpot(lat: 1.2345, lng: 6.7891)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);
    verifyNever(managers.lib.httpWrapper.httpGet(any));
  });

  testWidgets("Required image > max && < max * 2", (tester) async {
    await pumpContext(
      tester,
      (_) => StaticFishingSpotMap(FishingSpot(lat: 1.2345, lng: 6.7891)),
      mediaQueryData: const MediaQueryData(
        size: Size(1500, 800),
        devicePixelRatio: 1.0,
      ),
    );
    await tester.pumpAndSettle();

    var result = verify(managers.lib.httpWrapper.httpGet(captureAny));
    result.called(1);

    var url = (result.captured.first as Uri).path;
    expect(url.contains("750x100@2x"), isTrue);
  });

  testWidgets("Required image > max * 2", (tester) async {
    await pumpContext(
      tester,
      (_) => StaticFishingSpotMap(FishingSpot(lat: 1.2345, lng: 6.7891)),
      mediaQueryData: const MediaQueryData(
        size: Size(5000, 800),
        devicePixelRatio: 1.0,
      ),
    );
    await tester.pumpAndSettle();

    var result = verify(managers.lib.httpWrapper.httpGet(captureAny));
    result.called(1);

    var url = (result.captured.first as Uri).path;
    expect(url.contains("1280x100@2x"), isTrue);
  });

  testWidgets("Image fetch is successful", (tester) async {
    Uint8List? image;
    // runAsync is required here because readAsBytes does real async
    // work and can't be used with pump().
    await tester.runAsync(() async {
      image = await File("test/resources/android_logo.png").readAsBytes();
    });

    var response = MockResponse();
    when(response.statusCode).thenReturn(HttpStatus.ok);
    when(response.bodyBytes).thenReturn(image!);
    when(
      managers.lib.httpWrapper.httpGet(any),
    ).thenAnswer((_) => Future.value(response));

    when(
      managers.imageManager.saveImageBytes(any, any),
    ).thenAnswer((_) => Future.value(true));

    await pumpContext(
      tester,
      (_) => StaticFishingSpotMap(FishingSpot(lat: 1.2345, lng: 6.7891)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);
    verify(managers.lib.httpWrapper.httpGet(captureAny)).called(1);
    verify(managers.imageManager.saveImageBytes(any, any)).called(1);
  });

  testWidgets("Pin is centered on the map", (tester) async {
    await pumpContext(
      tester,
      (_) => StaticFishingSpotMap(FishingSpot(lat: 1.2345, lng: 6.7891)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SvgPicture), findsOneWidget);
    expect(
      tester.getCenter(find.byType(SvgPicture)),
      tester.getCenter(find.byType(ClipRRect).first),
    );
  });
}
