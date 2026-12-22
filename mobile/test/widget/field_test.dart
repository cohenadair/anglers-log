import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/utils/protobuf_utils.dart';
import 'package:mobile/widgets/field.dart';
import 'package:mobile/widgets/input_controller.dart';

import '../../../../adair-flutter-lib/test/test_utils/testable.dart';
import '../mocks/stubbed_managers.dart';

void main() {
  setUp(() async {
    await StubbedManagers.create();
  });

  testWidgets("Required field without description", (tester) async {
    await buildContext(tester);
    var field = Field(
      id: randomId(),
      controller: InputController(),
      isRemovable: false,
    );
    expect(field.description, isNotNull);
    expect(field.description, "Required");
  });

  testWidgets("Required field with description", (tester) async {
    await buildContext(tester);
    var field = Field(
      id: randomId(),
      controller: InputController(),
      description: "Test",
      isRemovable: false,
    );
    expect(field.description, isNotNull);
    expect(field.description, "Test");
  });
}
