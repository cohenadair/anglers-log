import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/utils/share_utils.dart';
import 'package:mockito/mockito.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../adair-flutter-lib/test/test_utils/testable.dart';
import '../mocks/stubbed_managers.dart';

void main() {
  late StubbedManagers managers;

  Future<BuildContext> context(WidgetTester tester) {
    return buildContext(tester);
  }

  setUp(() async {
    managers = await StubbedManagers.create();

    when(
      managers.lib.shareWrapper.share(any),
    ).thenAnswer((_) async => const ShareResult("", ShareResultStatus.success));

    when(managers.lib.ioWrapper.isAndroid).thenReturn(false);
  });

  testWidgets("Share icon is iOS", (tester) async {
    when(managers.lib.ioWrapper.isAndroid).thenReturn(false);
    expect(shareIconData(await context(tester)), Icons.ios_share);
  });

  testWidgets("Share icon is Android", (tester) async {
    when(managers.lib.ioWrapper.isAndroid).thenReturn(true);
    expect(shareIconData(await context(tester)), Icons.share);
  });

  testWidgets("Share text is iOS", (tester) async {
    when(managers.lib.ioWrapper.isAndroid).thenReturn(false);
    await share(await context(tester), [], null);

    var result = verify(managers.lib.shareWrapper.share(captureAny));
    result.called(1);

    expect(
      (result.captured.first as ShareParams).text,
      "Shared with #AnglersLogApp for iOS.",
    );
  });

  testWidgets("Share text is Android", (tester) async {
    when(managers.lib.ioWrapper.isAndroid).thenReturn(true);
    await share(await context(tester), [], null);

    var result = verify(managers.lib.shareWrapper.share(captureAny));
    result.called(1);

    expect(
      (result.captured.first as ShareParams).text,
      "Shared with #AnglersLogApp for Android.",
    );
  });

  testWidgets("Empty text doesn't add new lines", (tester) async {
    await share(await context(tester), [], null, text: null);
    var result = verify(managers.lib.shareWrapper.share(captureAny));
    result.called(1);

    expect(
      (result.captured.first as ShareParams).text,
      "Shared with #AnglersLogApp for iOS.",
    );
  });

  testWidgets("Text adds new lines", (tester) async {
    await share(await context(tester), [], null, text: "Test");
    var result = verify(managers.lib.shareWrapper.share(captureAny));
    result.called(1);

    expect(
      (result.captured.first as ShareParams).text,
      "Test\n\nShared with #AnglersLogApp for iOS.",
    );
  });

  testWidgets("With images", (tester) async {
    when(managers.imageManager.imageXFiles(any)).thenReturn([]);

    await share(await context(tester), ["test.png"], null);

    var result = verify(managers.lib.shareWrapper.share(captureAny));
    result.called(1);
    expect((result.captured.first as ShareParams).files, isNotNull);
  });

  testWidgets("Without images", (tester) async {
    when(managers.imageManager.imageXFiles(any)).thenReturn([]);
    await share(await context(tester), [], null);
    var result = verify(managers.lib.shareWrapper.share(captureAny));
    result.called(1);
    expect((result.captured.first as ShareParams).files, isNull);
  });
}
