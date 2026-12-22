import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/utils/page.dart';
import 'package:adair_flutter_lib/widgets/padded_checkbox.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/utils/collection_utils.dart';
import 'package:quiver/collection.dart';

import '../model/gen/anglers_log.pb.dart';
import '../pages/save_bait_variant_page.dart';
import '../utils/animated_list_model.dart';
import 'animated_list_transition.dart';
import 'bait_variant_list_item.dart';
import 'input_controller.dart';
import 'widget.dart';

class BaitVariantListInput extends StatefulWidget {
  final ListInputController<BaitVariant> controller;
  final EdgeInsets? padding;

  /// When true, items in the list include delete and edit buttons. If
  /// [showHeader] is true, an add button is rendered in the header.
  final bool isEditing;

  final bool isCondensed;

  /// True if the "Variants" header should show. Note that if this value is
  /// false and [isEditing] is true, the "Add" button will not be shown.
  final bool showHeader;

  /// When non-null, a [PaddingCheckbox] is rendered as the trialing widget
  /// of each item in the list.
  final void Function(BaitVariant, bool)? onCheckboxChanged;

  /// Used for a single item picker. When non-null:
  ///   - This function is invoked when an item in the list is tapped.
  ///   - A [PaddedCheckbox] is _not_ rendered as the trailing widget.
  ///   - A checkmark icon _is_ rendered as the trailing widget if the item
  ///     is present in [selectedItems].
  final void Function(BaitVariant)? onPicked;

  /// The items that are selected in the list. This field is ignored if
  /// [onCheckboxChanged] is null.
  final Set<BaitVariant> selectedItems;

  const BaitVariantListInput({
    required this.controller,
    this.onCheckboxChanged,
    this.onPicked,
    this.padding,
    this.isEditing = true,
    this.isCondensed = false,
    this.showHeader = true,
    this.selectedItems = const {},
  }) : assert(
         onCheckboxChanged == null || onPicked == null,
         "Can't have a single and multi picker simultaneously",
       );

  BaitVariantListInput.static(
    List<BaitVariant> items, {
    bool showHeader = true,
    bool isCondensed = false,
    EdgeInsets? padding,
    void Function(BaitVariant, bool)? onCheckboxChanged,
    void Function(BaitVariant)? onPicked,
    Set<BaitVariant> selectedItems = const {},
  }) : this(
         controller: ListInputController<BaitVariant>()..value = items,
         isEditing: false,
         isCondensed: isCondensed,
         showHeader: showHeader,
         padding: padding,
         onCheckboxChanged: onCheckboxChanged,
         onPicked: onPicked,
         selectedItems: selectedItems,
       );

  @override
  BaitVariantListInputState createState() => BaitVariantListInputState();
}

class BaitVariantListInputState extends State<BaitVariantListInput> {
  final _key = GlobalKey<AnimatedListState>();
  late AnimatedListModel<BaitVariant, AnimatedListState> _items;

  @override
  void initState() {
    super.initState();

    _items = AnimatedListModel<BaitVariant, AnimatedListState>(
      listKey: _key,
      controller: widget.controller,
      initialItems: widget.controller.value,
      removedItemBuilder: _buildItem,
    );
  }

  @override
  void didUpdateWidget(BaitVariantListInput oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!listsEqual(_items.items, widget.controller.value)) {
      _items.resetItems(widget.controller.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget header = const SizedBox();
    if (widget.showHeader) {
      var title = L10n.get.app.saveBaitPageVariants;
      var divider = HeadingDivider(title);

      if (widget.isEditing) {
        divider = HeadingDivider.withAddButton(
          title,
          onTap: () {
            present(context, SaveBaitVariantPage(onSave: _onAddOrUpdate));
          },
        );
      }

      header = Padding(padding: insetsBottomDefault, child: divider);
    }

    return Column(
      children: [
        header,
        AnimatedList(
          key: _key,
          padding: insetsZero,
          initialItemCount: _items.length,
          itemBuilder: (context, index, animation) =>
              _buildItem(context, _items[index], animation),
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
        ),
      ],
    );
  }

  Widget _buildItem(
    BuildContext context,
    BaitVariant variant,
    Animation<double> animation,
  ) {
    Widget? trailing;
    if (widget.onCheckboxChanged != null) {
      trailing = PaddedCheckbox(
        onChanged: (isChecked) => widget.onCheckboxChanged!(variant, isChecked),
        isChecked: widget.selectedItems.contains(variant),
      );
    } else if (widget.onPicked != null &&
        widget.selectedItems.contains(variant)) {
      trailing = const ItemSelectedIcon();
    }

    return AnimatedListTransition(
      animation: animation,
      child: BaitVariantListItem(
        variant,
        trailing: trailing,
        isEditing: widget.isEditing,
        isCondensed: widget.isCondensed,
        onPicked: widget.onPicked,
        onDelete: () => _items.remove(variant),
        onSave: _onAddOrUpdate,
      ),
    );
  }

  void _onAddOrUpdate(BaitVariant variant) {
    if (_items.items.containsWhere((e) => variant == e)) {
      return;
    }

    var index = _items.items.indexWhere((e) => e.id == variant.id);
    if (index >= 0) {
      _items.replace(index, variant);
    } else {
      _items.insert(0, variant);
    }
  }
}
