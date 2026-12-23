import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quiver/strings.dart';

/// A widget that displays a primary label with a secondary label value text.
/// By default, the label and value are displayed in a [Row]. If [value] is
/// too long, its [Widget] is rendered below [label] in a [Column].
class LabelValue extends StatelessWidget {
  /// The maximum length of a value's text before rendering as a title-subtitle
  /// [Column] instead of a [Row].
  static const _textWrapLength = 30;

  final String label;
  final String value;
  final TextStyle? labelStyle;
  final TextStyle? valueStyle;
  final EdgeInsets? padding;

  LabelValue({
    required this.label,
    required this.value,
    this.labelStyle,
    this.valueStyle,
    this.padding,
  }) : assert(isNotEmpty(label)),
       assert(isNotEmpty(value));

  @override
  Widget build(BuildContext context) {
    var title = Text(label, style: labelStyle ?? context.stylePrimary);

    var subtitle = Text(value, style: valueStyle ?? context.styleSecondary);

    Widget child;
    if (value.length > _textWrapLength) {
      child = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(padding: insetsBottomSmall, child: title),
          subtitle,
        ],
      );
    } else {
      child = Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: title),
          Container(width: paddingDefault),
          subtitle,
        ],
      );
    }

    return Padding(padding: padding ?? insetsDefault, child: child);
  }
}
