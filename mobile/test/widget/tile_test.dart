import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:adair_flutter_lib/widgets/title_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/widgets/tile.dart';

import '../../../../adair-flutter-lib/test/test_utils/finder.dart';
import '../../../../adair-flutter-lib/test/test_utils/testable.dart';
import '../mocks/stubbed_managers.dart';
import '../test_utils.dart';

void main() {
  setUp(() {
    StubbedManagers.create();
  });

  testWidgets("Tile title is empty", (tester) async {
    await pumpContext(tester, (_) => Tile(TileItem(title: "")));
    expect(find.byType(TitleText), findsNothing);
  });

  testWidgets("Tile title is not empty", (tester) async {
    final context = await pumpContext(
      tester,
      (_) => Tile(TileItem(title: "Title")),
    );
    expect(find.textStyle("Title", context.styleTitle1), findsOneWidget);
  });

  testWidgets("Tile subtitle is empty", (tester) async {
    await pumpContext(tester, (_) => Tile(TileItem(subtitle: "")));
    expect(find.byType(TitleText), findsNothing);
  });

  testWidgets("Tile subtitle is not empty", (tester) async {
    var context = await pumpContext(
      tester,
      (_) => Tile(TileItem(subtitle: "Subtitle")),
    );
    expect(find.textStyle("Subtitle", context.styleTitle2), findsOneWidget);
  });

  testWidgets("Tile subtitle wraps up to 3 lines", (tester) async {
    await pumpContext(tester, (_) => Tile(TileItem(subtitle: "Subtitle")));
    expect(tester.widget<Text>(find.text("Subtitle")).maxLines, 3);
  });

  testWidgets("Tile subtitle2 is empty", (tester) async {
    await pumpContext(tester, (_) => Tile(TileItem(subtitle2: "")));
    expect(find.byType(Text), findsNothing);
  });

  testWidgets("Tile subtitle2 is not empty", (tester) async {
    var context = await pumpContext(
      tester,
      (_) => Tile(TileItem(subtitle2: "Subtitle2")),
    );
    expect(find.primaryText(context, text: "Subtitle2"), findsOneWidget);
  });

  testWidgets("TileRow single item", (tester) async {
    await pumpContext(
      tester,
      (_) => TileRow(items: [TileItem(subtitle2: "Subtitle2")]),
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is Container && w.constraints!.maxWidth == paddingDefault,
      ),
      findsNothing,
    );
    expect(find.text("Subtitle2"), findsOneWidget);
  });

  testWidgets("TileRow multiple items", (tester) async {
    await pumpContext(
      tester,
      (_) => TileRow(
        items: [
          TileItem(subtitle2: "Subtitle2 1"),
          TileItem(subtitle2: "Subtitle2 2"),
          TileItem(subtitle2: "Subtitle2 3"),
        ],
      ),
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is Container && w.constraints!.maxWidth == paddingDefault,
      ),
      findsNWidgets(2),
    );
    expect(find.text("Subtitle2 1"), findsOneWidget);
    expect(find.text("Subtitle2 2"), findsOneWidget);
    expect(find.text("Subtitle2 2"), findsOneWidget);
  });

  testWidgets("TileRow custom padding", (tester) async {
    await pumpContext(
      tester,
      (_) => TileRow(
        padding: insetsDefault,
        items: [TileItem(subtitle2: "Subtitle2")],
      ),
    );
    expect(findFirst<Container>(tester).padding, insetsDefault);
  });

  testWidgets("TileRow default padding", (tester) async {
    await pumpContext(
      tester,
      (_) => TileRow(items: [TileItem(subtitle2: "Subtitle2")]),
    );
    expect(findFirst<Container>(tester).padding, insetsZero);
  });

  testWidgets("TileItem ==", (tester) async {
    expect(TileItem(title: "1"), TileItem(title: "1"));
    expect(TileItem(subtitle: "1"), TileItem(subtitle: "1"));
    expect(TileItem(subtitle2: "1"), TileItem(subtitle2: "1"));
  });

  testWidgets("Tile color doesn't change when rebuilt", (tester) async {
    late StateSetter setState;
    await pumpContext(
      tester,
      (_) => StatefulBuilder(
        builder: (_, setter) {
          setState = setter;
          return Tile(TileItem(title: "Title"));
        },
      ),
    );

    Color? tileColor() =>
        (findFirst<Container>(tester).decoration as BoxDecoration).color;
    var color = tileColor();

    for (var i = 0; i < 20; i++) {
      setState(() {});
      await tester.pump();
      expect(tileColor(), color);
    }
  });
}
