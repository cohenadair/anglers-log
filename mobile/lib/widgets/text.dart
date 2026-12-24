import 'package:adair_flutter_lib/res/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/res/theme.dart';
import 'package:quiver/strings.dart';

class SingleLineText extends StatelessWidget {
  final String? text;
  final TextStyle? style;

  const SingleLineText(this.text, {this.style});

  @override
  Widget build(BuildContext context) {
    if (isEmpty(text)) {
      return const SizedBox();
    }

    return Text(
      text!,
      style: style,
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
    );
  }
}

/// A text widget that inserts an [Widget] into a [String]. The given [String]
/// can only have a single "%s" substitution.
class IconLabel extends StatelessWidget {
  final String text;
  final TextStyle? textStyle;
  final TextAlign? align;
  final TextOverflow? overflow;
  final Widget textArg;

  IconLabel({
    required this.text,
    required this.textArg,
    this.align,
    this.overflow,
    this.textStyle,
  }) : assert(isNotEmpty(text)),
       assert(text.split("%s").length == 2);

  @override
  Widget build(BuildContext context) {
    var strings = text.split("%s");
    var style = textStyle ?? context.styleNote;

    return RichText(
      overflow: overflow ?? TextOverflow.clip,
      textAlign: align ?? TextAlign.start,
      text: TextSpan(
        children: [
          TextSpan(text: strings.first, style: style),
          WidgetSpan(child: textArg, alignment: PlaceholderAlignment.middle),
          TextSpan(text: strings.last, style: style),
        ],
      ),
    );
  }
}

class AlertTitleLabel extends StatelessWidget {
  final String text;
  final TextAlign? align;
  final TextOverflow? overflow;

  const AlertTitleLabel(this.text, {this.align, this.overflow});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: context.styleTitle2,
      textAlign: align,
      overflow: overflow,
    );
  }
}
