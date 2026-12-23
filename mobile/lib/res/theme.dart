import 'package:adair_flutter_lib/adair_flutter_lib_app_config.dart';
import 'package:adair_flutter_lib/res/style.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:material_ui/material_ui.dart';

const maxTextScale = 1.28;
const minTextScale = 1.0;

/// Equivalent to `Colors.grey[700]`, which can't be used in a const context.
const colorFloatingContainerBackgroundDark = Color(0xFF616161);

ThemeData themeLight() {
  return AdairFlutterLibTheme.light().copyWith(
    iconTheme: IconThemeData(color: AdairFlutterLibAppConfig.get.colorAppTheme),
    extensions: _themeExtensions(),
  );
}

ThemeData themeDark() {
  return AdairFlutterLibTheme.dark().copyWith(
    inputDecorationTheme: _inputTheme(),
    textSelectionTheme: _textSelectionTheme(),
    textButtonTheme: _textButtonTheme(),
    tooltipTheme: _tooltipThemeDark(),
    extensions: _themeExtensions(),
  );
}

InputDecorationTheme _inputTheme() {
  return InputDecorationTheme(
    floatingLabelStyle: WidgetStateTextStyle.resolveWith((states) {
      return TextStyle(
        color:
            (states.contains(WidgetState.focused) &&
                !states.contains(WidgetState.error))
            ? AdairFlutterLibAppConfig.get.colorAppTheme
            : null,
      );
    }),
    focusedBorder: UnderlineInputBorder(
      borderSide: BorderSide(
        color: AdairFlutterLibAppConfig.get.colorAppTheme,
        width: 2.0,
      ),
    ),
  );
}

TextSelectionThemeData _textSelectionTheme() {
  return TextSelectionThemeData(
    cursorColor: AdairFlutterLibAppConfig.get.colorAppTheme,
  );
}

TextButtonThemeData _textButtonTheme() {
  return TextButtonThemeData(
    style: ButtonStyle(
      foregroundColor: WidgetStateColor.resolveWith(
        (_) => AdairFlutterLibAppConfig.get.colorAppTheme,
      ),
    ),
  );
}

/// Colors are hardcoded to their dark values, rather than derived from a
/// [BuildContext], because this theme is only ever used in dark mode. Reading
/// them from the context above [MaterialApp] would make the entire app
/// rebuild on every [MediaQuery] change (such as keyboard animations).
TooltipThemeData _tooltipThemeDark() {
  return const TooltipThemeData(
    decoration: BoxDecoration(
      color: colorFloatingContainerBackgroundDark,
      borderRadius: BorderRadius.all(Radius.circular(4.0)),
    ),
    textStyle: TextStyle(color: Colors.white),
  );
}

List<ThemeExtension> _themeExtensions() => [
  AdairFlutterLibThemeExtension(
    app: AdairFlutterLibAppConfig.get.colorAppTheme,
    onApp: Colors.black,
    onAppSecondary: Colors.black45,
  ),
];

extension BuildContexts on BuildContext {
  /// Rebuilds all children of this [BuildContext], including const widgets.
  ///
  /// This method should _only_ be used in special circumstances, where a complete
  /// rebuild (including const widgets) is necessary, such as when the app's
  /// theme has changed.
  ///
  /// For more details, see https://stackoverflow.com/a/58513635/3304388.
  void rebuildAllChildren() {
    void rebuild(Element el) {
      el.markNeedsBuild();
      el.visitChildren(rebuild);
    }

    if (this is Element) {
      (this as Element).visitChildren(rebuild);
    }
  }

  TextStyle get styleHeadingSmall => Theme.of(this).textTheme.titleSmall!
      .copyWith(color: stylePrimary.color, fontWeight: fontWeightBold);

  TextStyle get styleNote => stylePrimary.copyWith(fontStyle: FontStyle.italic);

  TextStyle get styleSubtitle => Theme.of(this).textTheme.titleSmall!.copyWith(
    color: Colors.grey,
    fontWeight: FontWeight.normal,
  );

  TextStyle get styleSubtitleDisabled =>
      styleSubtitle.copyWith(color: Theme.of(this).disabledColor);

  @Deprecated("Use AdairFlutterLibAppConfig.colorAppBarContent instead")
  Color get colorAppBarContent =>
      AdairFlutterLibAppConfig.get.colorAppBarContent(isDarkTheme);

  Color get colorIconFloatingButton =>
      isDarkTheme ? Colors.white : Colors.black;

  Color get colorGreyMedium => isDarkTheme ? Colors.white12 : Colors.black12;

  Color get colorFloatingContainerBackground =>
      isDarkTheme ? colorFloatingContainerBackgroundDark : Colors.white;
}
