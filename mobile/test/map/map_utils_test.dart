import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/map/map_utils.dart';
import 'package:mockito/mockito.dart';

import '../../../../adair-flutter-lib/test/test_utils/testable.dart';
import '../mocks/mocks.mocks.dart';
import '../mocks/stubbed_managers.dart';

void main() {
  testWidgets(
    "updateMapAttributionMargin does nothing when controller is null",
    (tester) async {
      final context = await pumpContext(tester, (_) => const SizedBox());
      updateMapAttributionMargin(GlobalKey(), null, context);
    },
  );

  testWidgets(
    "updateMapAttributionMargin calls with 0 when key has no context",
    (tester) async {
      final managers = StubbedManagers.create();
      when(managers.lib.ioWrapper.isAndroid).thenReturn(false);

      final mockController = MockMapController();
      when(
        mockController.updateLogoAndAttributionMarginBottom(any),
      ).thenAnswer((_) async {});
      final context = await pumpContext(tester, (_) => const SizedBox());
      updateMapAttributionMargin(GlobalKey(), mockController, context);
      verify(mockController.updateLogoAndAttributionMarginBottom(0)).called(1);
    },
  );

  testWidgets(
    "updateMapAttributionMargin calls with 0 when rendered height is zero",
    (tester) async {
      final managers = StubbedManagers.create();
      when(managers.lib.ioWrapper.isAndroid).thenReturn(false);

      final mockController = MockMapController();
      when(
        mockController.updateLogoAndAttributionMarginBottom(any),
      ).thenAnswer((_) async {});

      final key = GlobalKey();
      final context = await pumpContext(
        tester,
        (_) => Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(key: key, height: 0, width: 100.0),
          ),
        ),
      );

      updateMapAttributionMargin(key, mockController, context);

      verify(mockController.updateLogoAndAttributionMarginBottom(0)).called(1);
    },
  );

  testWidgets(
    "updateMapAttributionMargin calls with height plus margin when rendered height is positive",
    (tester) async {
      final managers = StubbedManagers.create();
      when(managers.lib.ioWrapper.isAndroid).thenReturn(false);

      final mockController = MockMapController();
      when(
        mockController.updateLogoAndAttributionMarginBottom(any),
      ).thenAnswer((_) async {});

      final key = GlobalKey();
      final context = await pumpContext(
        tester,
        (_) => Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(key: key, height: 100.0, width: 100.0),
          ),
        ),
      );

      updateMapAttributionMargin(key, mockController, context);

      verify(
        mockController.updateLogoAndAttributionMarginBottom(
          100.0 + 2 * paddingDefault,
        ),
      ).called(1);
    },
  );

  testWidgets(
    "updateMapAttributionMargin adds Android bottom inset when rendered height is zero",
    (tester) async {
      final managers = StubbedManagers.create();
      when(managers.lib.ioWrapper.isAndroid).thenReturn(true);

      final mockController = MockMapController();
      when(
        mockController.updateLogoAndAttributionMarginBottom(any),
      ).thenAnswer((_) async {});

      const bottomInset = 34.0;
      final context = await pumpContext(
        tester,
        (_) => const SizedBox(),
        mediaQueryData: const MediaQueryData(
          viewPadding: EdgeInsets.only(bottom: bottomInset),
        ),
      );

      updateMapAttributionMargin(GlobalKey(), mockController, context);

      verify(
        mockController.updateLogoAndAttributionMarginBottom(bottomInset),
      ).called(1);
    },
  );

  testWidgets(
    "updateMapAttributionMargin adds Android bottom inset when rendered height is positive",
    (tester) async {
      final managers = StubbedManagers.create();
      when(managers.lib.ioWrapper.isAndroid).thenReturn(true);

      final mockController = MockMapController();
      when(
        mockController.updateLogoAndAttributionMarginBottom(any),
      ).thenAnswer((_) async {});

      final key = GlobalKey();
      const bottomInset = 34.0;
      final context = await pumpContext(
        tester,
        (_) => Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(key: key, height: 100.0, width: 100.0),
          ),
        ),
        mediaQueryData: const MediaQueryData(
          viewPadding: EdgeInsets.only(bottom: bottomInset),
        ),
      );

      updateMapAttributionMargin(key, mockController, context);

      verify(
        mockController.updateLogoAndAttributionMarginBottom(
          100.0 + 2 * paddingDefault + bottomInset,
        ),
      ).called(1);
    },
  );
}
