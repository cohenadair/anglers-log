import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:material_ui/material_ui.dart';

import '../res/dimen.dart';

class WarningContainer extends StatelessWidget {
  static final buttonColor = Colors.orange.shade600;

  final List<Widget> children;

  const WarningContainer({this.children = const []});

  @override
  Widget build(BuildContext context) {
    return DefaultTextStyle(
      style: context.stylePrimary.copyWith(color: Colors.black),
      child: Container(
        padding: insetsDefault,
        decoration: BoxDecoration(
          color: Colors.orange.shade300,
          borderRadius: defaultBorderRadius,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: paddingDefault,
          children: children,
        ),
      ),
    );
  }
}
