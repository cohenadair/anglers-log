import 'package:adair_flutter_lib/pages/feedback_page.dart' as lib;
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/pages/feedback_page.dart';
import 'package:mockito/mockito.dart';

import '../../../../adair-flutter-lib/test/test_utils/testable.dart';
import '../mocks/stubbed_managers.dart';

void main() {
  late StubbedManagers managers;

  setUp(() async {
    managers = await StubbedManagers.create();
    when(managers.lib.contactInfoManager.name).thenReturn(null);
    when(managers.lib.contactInfoManager.email).thenReturn(null);
    when(managers.localDatabaseManager.databasePath()).thenReturn("/test.db");
  });

  testWidgets("The database can be attached", (tester) async {
    await pumpContext(tester, (_) => const FeedbackPage());
    expect(
      tester
          .widget<lib.FeedbackPage>(find.byType(lib.FeedbackPage))
          .databasePath,
      "/test.db",
    );
  });

  testWidgets("Parameters are passed to the shared page", (tester) async {
    await pumpContext(
      tester,
      (_) => const FeedbackPage(
        title: "Title",
        error: "Error",
        warningMessage: "Warning",
        errorDetails: "Details",
      ),
    );
    var page = tester.widget<lib.FeedbackPage>(find.byType(lib.FeedbackPage));
    expect(page.title, "Title");
    expect(page.error, "Error");
    expect(page.warningMessage, "Warning");
    expect(page.errorDetails, "Details");
  });
}
