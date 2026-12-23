import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/widgets/our_bottom_sheet.dart';

import '../../../../adair-flutter-lib/test/test_utils/testable.dart';
import '../mocks/stubbed_managers.dart';
import '../test_utils.dart';

void main() {
  setUp(() {
    StubbedManagers.create();
  });

  testWidgets("Title is shown", (tester) async {
    final context = await pumpContext(
      tester,
      (_) => const OurBottomSheet(title: "Title"),
    );
    expect(find.headingSmallText(context, text: "Title"), findsOneWidget);
  });

  testWidgets("Title is hidden", (tester) async {
    await tester.pumpWidget(Testable((_) => const OurBottomSheet()));
    expect(find.byType(Text), findsNothing);
  });
}
