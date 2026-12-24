import 'package:material_ui/material_ui.dart';

import 'list_item.dart';
import 'our_bottom_sheet.dart';
import 'widget.dart';

class BottomSheetPicker<T> extends StatelessWidget {
  final void Function(T?)? onPicked;
  final T? currentValue;
  final Map<String, T> items;
  final String? title;

  const BottomSheetPicker({
    this.items = const {},
    this.onPicked,
    this.currentValue,
    this.title,
  });

  @override
  Widget build(BuildContext context) {
    return OurBottomSheet(
      title: title,
      children: items.keys
          .map((key) => _buildItem(context, key, items[key]))
          .toList(),
    );
  }

  Widget _buildItem(BuildContext context, String title, T? value) {
    return ListItem(
      title: Text(title),
      trailing: Visibility(
        visible: currentValue != null && currentValue == value,
        child: const ItemSelectedIcon(),
      ),
      onTap: () {
        Navigator.pop(context);
        onPicked?.call(value);
      },
    );
  }
}
