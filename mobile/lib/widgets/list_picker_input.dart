import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/managers/subscription_manager.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:adair_flutter_lib/utils/page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:quiver/strings.dart';

import '../pages/manageable_list_page.dart';
import '../pages/picker_page.dart';
import '../widgets/radio_input.dart';
import 'detail_input.dart';
import 'input_controller.dart';

/// A generic picker widget for selecting items from a list. This should be used
/// in place of a [RadioInput] when there are a lot of options. If multiple,
/// items can be picked, use [MultiListPickerInput].
///
/// If [title] is not provided, [value] is rendered at the beginning of the
/// row, otherwise [title] is rendered at the beginning and [value] is rendered
/// in a different text style at the end of the row.
///
/// A [ListPickerInput] is commonly used with [PickerPage] or
/// [ManageableListPage].
class ListPickerInput extends StatelessWidget {
  /// A convenience method for using [ListPickerInput] with a [PickerPage] that
  /// shows a list of enum values of type [T].
  static ListPickerInput withSinglePickerPage<T>({
    required BuildContext context,
    required InputController<T> controller,
    required String title,
    required String pickerTitle,
    required String? valueDisplayName,
    required T noneItem,
    required List<PickerPageItem<T>> Function(BuildContext) itemBuilder,
    required void Function(T?) onPicked,
  }) {
    return ListPickerInput(
      title: title,
      value: valueDisplayName,
      onTap: () {
        push(
          context,
          PickerPage<T>.single(
            title: Text(pickerTitle),
            initialValue: controller.value ?? noneItem,
            itemBuilder: () => itemBuilder(context),
            allItem: PickerPageItem<T>(
              title: L10n.get.app.none,
              value: noneItem,
              onTap: () {
                onPicked(null);
                Navigator.of(context).pop();
              },
            ),
            onFinishedPicking: (context, pickedItem) {
              onPicked(pickedItem);
              Navigator.of(context).pop();
            },
          ),
        );
      },
    );
  }

  final String? title;
  final String? value;

  /// The text shown on the right side of the input view. If null, defaults to
  /// [L10n.get.app.inputNotSelected].
  final String? placeholderText;

  final VoidCallback? onTap;

  /// If non-null, the input is a Pro feature, and this is invoked instead of
  /// [onTap] when a free user taps the input.
  final VoidCallback? onProRequired;

  final bool isEnabled;

  ListPickerInput({
    this.title,
    this.value,
    this.placeholderText,
    this.onTap,
    this.onProRequired,
    this.isEnabled = true,
  }) : assert(isNotEmpty(title) || isNotEmpty(value));

  @override
  Widget build(BuildContext context) {
    String titleText;
    String valueText;
    if (isEmpty(title)) {
      titleText = value!;
      valueText = "";
    } else {
      titleText = title!;
      valueText = isEmpty(value)
          ? (placeholderText ?? L10n.get.app.inputNotSelected)
          : value!;
    }

    Widget titleWidget = Text(titleText, style: context.stylePrimary);
    Widget valueWidget = Text(
      valueText,
      textAlign: TextAlign.right,
      style: context.styleSecondary,
    );
    if (isEmpty(title)) {
      titleWidget = Expanded(child: titleWidget);
      valueWidget = const SizedBox();
    } else {
      valueWidget = Expanded(
        child: Padding(padding: insetsLeftDefault, child: valueWidget),
      );
    }

    return DetailInput(
      isEnabled: isEnabled,
      onTap: _onTap,
      children: [titleWidget, valueWidget],
    );
  }

  VoidCallback? get _onTap {
    if (onProRequired == null || SubscriptionManager.get.isPro) {
      return onTap;
    }
    return onProRequired;
  }
}
