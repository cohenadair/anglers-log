import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:adair_flutter_lib/utils/log.dart';
import 'package:adair_flutter_lib/utils/page.dart';
import 'package:adair_flutter_lib/widgets/min_divider.dart';
import 'package:adair_flutter_lib/widgets/right_chevron_icon.dart';
import 'package:adair_flutter_lib/widgets/text_input.dart';
import 'package:collection/collection.dart' show IterableExtension;
import 'package:material_ui/material_ui.dart';
import 'package:mobile/fishing_spot_manager.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/model/gen/anglers_log.pb.dart';
import 'package:mobile/pages/bait_list_page.dart';
import 'package:mobile/pages/fishing_spot_list_page.dart';
import 'package:mobile/pages/manageable_list_page.dart';
import 'package:mobile/widgets/input_controller.dart';
import 'package:mobile/widgets/list_item.dart';
import 'package:protobuf/protobuf.dart';
import 'package:quiver/strings.dart';

import '../bait_manager.dart';
import '../entity_manager.dart';

/// A widget that allows users to pick items from a list and assign a quantity
/// value to each item.
class QuantityPickerInput<PickerType extends GeneratedMessage, InputType>
    extends StatefulWidget {
  final String title;

  final QuantityPickerInputDelegate<PickerType, InputType> delegate;

  const QuantityPickerInput({required this.title, required this.delegate});

  @override
  State<QuantityPickerInput<PickerType, InputType>> createState() =>
      _QuantityPickerInputState<PickerType, InputType>();
}

class _QuantityPickerInputState<PickerType extends GeneratedMessage, InputType>
    extends State<QuantityPickerInput<PickerType, InputType>> {
  static const _textInputWidth = 50.0;

  late final Log _log = Log(
    "QuantityPickerInput<${PickerType.runtimeType}, "
    "${InputType.runtimeType}>",
  );

  /// Number input controllers, keyed by [QuantityPickerInputDelegate]'s
  /// `inputTypeKey`, that are reused across rebuilds so a live edit isn't
  /// interrupted by an unrelated ancestor rebuild swapping the underlying
  /// [TextEditingController].
  final Map<Object, NumberInputController> _numberControllers = {};

  QuantityPickerInputDelegate<PickerType, InputType> get delegate =>
      widget.delegate;

  SetInputController<InputType> get _controller => delegate.controller;

  @override
  void dispose() {
    for (var controller in _numberControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: _controller,
      builder: (_, __, ___) {
        _pruneNumberControllers();

        Widget content = const SizedBox();
        if (_controller.value.isNotEmpty) {
          content = Padding(
            padding: const EdgeInsets.only(
              left: paddingDefault,
              right: paddingDefault,
              bottom: paddingDefault,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _controller.value
                  .map((e) => _buildInput(context, e))
                  .toList(),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _controller.value.isEmpty ? const SizedBox() : const MinDivider(),
            ListItem(
              title: Text(
                widget.title,
                style: _controller.value.isEmpty
                    ? null
                    : context.styleListHeading,
              ),
              onTap: () => push(context, _buildPickerPage(context)),
              trailing: RightChevronIcon(),
            ),
            content,
          ],
        );
      },
    );
  }

  /// Disposes and removes number input controllers for items that are no
  /// longer part of [_controller]'s value.
  void _pruneNumberControllers() {
    var currentKeys = _controller.value.map(delegate.inputTypeKey).toSet();
    var staleKeys = _numberControllers.keys
        .where((key) => !currentKeys.contains(key))
        .toList();

    for (var key in staleKeys) {
      _numberControllers.remove(key)?.dispose();
    }
  }

  Widget _buildInput(BuildContext context, InputType item) {
    var numberController = _numberControllers.putIfAbsent(
      delegate.inputTypeKey(item),
      () => NumberInputController(),
    );
    numberController.intValue = delegate.inputTypeHasValue(item)
        ? delegate.inputTypeValue(item)
        : null;

    var label = _buildInputLabel(context, item);
    if (isEmpty(label)) {
      _log.e("Input label cannot be empty. Item: $item");
      return const SizedBox();
    }

    return Row(
      children: [
        Expanded(child: Text(label!, style: context.stylePrimary)),
        Container(width: paddingDefault),
        SizedBox(
          width: _textInputWidth,
          child: TextInput.number(
            context,
            controller: numberController,
            hintText: "0",
            decimal: false,
            signed: false,
            showMaxLength: false,
            onChanged: (newValue) {
              var newInt = int.tryParse(newValue);
              if (newInt == null) {
                delegate.clearValue(item);
              } else {
                delegate.updateValue(item, newInt);
              }
            },
          ),
        ),
      ],
    );
  }

  String? _buildInputLabel(BuildContext context, InputType item) {
    if (!delegate.inputTypeEntityExists(item)) {
      return L10n.get.app.unknown;
    }
    return delegate.inputTypeEntityDisplayName(context, item);
  }

  Widget _buildPickerPage(BuildContext context) {
    return delegate.pickerPage(
      ManageableListPagePickerSettings<PickerType>(
        initialValues: delegate.pickerTypeInitialValues,
        onPicked: (context, entities) {
          var newValue = <InputType>{};

          for (var entity in entities) {
            var catches = delegate.newInputItem(entity);

            // Maintain last known value, if there was one.
            var existingCatches = delegate.existingInputItem(entity);
            if (existingCatches != null &&
                delegate.inputTypeHasValue(existingCatches)) {
              delegate.updateValue(
                catches,
                delegate.inputTypeValue(existingCatches)!,
              );
            }

            newValue.add(catches);
          }

          _controller.value = newValue;
          return true;
        },
      ),
    );
  }
}

@immutable
abstract class QuantityPickerInputDelegate<
  PickerType extends GeneratedMessage,
  InputType
> {
  SetInputController<InputType> get controller;

  Widget pickerPage(
    ManageableListPagePickerSettings<PickerType> pickerSettings,
  );

  Set<PickerType> get pickerTypeInitialValues;

  bool inputTypeEntityExists(InputType item);

  /// Returns a stable identity for [item] that does not change when
  /// [updateValue] or [clearValue] is called, suitable for use as a [Map]
  /// key.
  Object inputTypeKey(InputType item);

  bool inputTypeHasValue(InputType item);

  int? inputTypeValue(InputType item);

  String? inputTypeEntityDisplayName(BuildContext context, InputType item);

  InputType newInputItem(PickerType pickerItem);

  InputType? existingInputItem(PickerType pickerItem);

  void updateValue(InputType item, int value);

  void clearValue(InputType item);
}

@immutable
class EntityQuantityPickerInputDelegate<T extends GeneratedMessage>
    extends QuantityPickerInputDelegate<T, Trip_CatchesPerEntity> {
  final EntityManager<T> manager;
  final Widget Function(ManageableListPagePickerSettings<T>) listPageBuilder;
  final VoidCallback? didUpdateValue;

  final SetInputController<Trip_CatchesPerEntity> _controller;

  EntityQuantityPickerInputDelegate({
    required this.manager,
    required SetInputController<Trip_CatchesPerEntity> controller,
    required this.listPageBuilder,
    this.didUpdateValue,
  }) : _controller = controller;

  @override
  SetInputController<Trip_CatchesPerEntity> get controller => _controller;

  @override
  Trip_CatchesPerEntity newInputItem(T pickerItem) =>
      Trip_CatchesPerEntity(entityId: manager.id(pickerItem));

  @override
  Trip_CatchesPerEntity? existingInputItem(T pickerItem) => controller.value
      .firstWhereOrNull((e) => e.entityId == manager.id(pickerItem));

  @override
  String? inputTypeEntityDisplayName(
    BuildContext context,
    Trip_CatchesPerEntity item,
  ) => manager.displayName(context, manager.entity(item.entityId)!);

  @override
  bool inputTypeEntityExists(Trip_CatchesPerEntity item) =>
      manager.entityExists(item.entityId);

  @override
  Object inputTypeKey(Trip_CatchesPerEntity item) => item.entityId;

  @override
  bool inputTypeHasValue(Trip_CatchesPerEntity item) => item.hasValue();

  @override
  int inputTypeValue(Trip_CatchesPerEntity item) => item.value;

  @override
  Widget pickerPage(ManageableListPagePickerSettings<T> pickerSettings) =>
      listPageBuilder(pickerSettings);

  @override
  Set<T> get pickerTypeInitialValues => controller.value.isEmpty
      ? {}
      : manager.list(controller.value.map((e) => e.entityId)).toSet();

  @override
  void updateValue(Trip_CatchesPerEntity item, int value) {
    item.value = value;
    didUpdateValue?.call();
  }

  @override
  void clearValue(Trip_CatchesPerEntity item) => item.clearValue();
}

@immutable
class BaitQuantityPickerInputDelegate
    extends QuantityPickerInputDelegate<BaitAttachment, Trip_CatchesPerBait> {
  final BaitManager baitManager;
  final VoidCallback? didUpdateValue;

  final SetInputController<Trip_CatchesPerBait> _controller;

  BaitQuantityPickerInputDelegate({
    required this.baitManager,
    required SetInputController<Trip_CatchesPerBait> controller,
    this.didUpdateValue,
  }) : _controller = controller;

  @override
  SetInputController<Trip_CatchesPerBait> get controller => _controller;

  @override
  Trip_CatchesPerBait newInputItem(BaitAttachment pickerItem) =>
      Trip_CatchesPerBait(attachment: pickerItem);

  @override
  Trip_CatchesPerBait? existingInputItem(BaitAttachment pickerItem) =>
      controller.value.firstWhereOrNull((e) => e.attachment == pickerItem);

  @override
  String? inputTypeEntityDisplayName(
    BuildContext context,
    Trip_CatchesPerBait item,
  ) => baitManager.attachmentDisplayValue(context, item.attachment);

  @override
  bool inputTypeEntityExists(Trip_CatchesPerBait item) {
    if (item.attachment.hasVariantId()) {
      return baitManager.variantFromAttachment(item.attachment) != null;
    }
    return baitManager.entityExists(item.attachment.baitId);
  }

  @override
  Object inputTypeKey(Trip_CatchesPerBait item) => item.attachment;

  @override
  bool inputTypeHasValue(Trip_CatchesPerBait item) => item.hasValue();

  @override
  int inputTypeValue(Trip_CatchesPerBait item) => item.value;

  @override
  Widget pickerPage(
    ManageableListPagePickerSettings<BaitAttachment> pickerSettings,
  ) {
    return BaitListPage(
      pickerSettings: BaitListPagePickerSettings(
        initialValues: pickerSettings.initialValues,
        onPicked: pickerSettings.onPicked,
      ),
    );
  }

  @override
  Set<BaitAttachment> get pickerTypeInitialValues =>
      controller.value.map((e) => e.attachment).toSet();

  @override
  void updateValue(Trip_CatchesPerBait item, int value) {
    item.value = value;
    didUpdateValue?.call();
  }

  @override
  void clearValue(Trip_CatchesPerBait item) => item.clearValue();
}

class FishingSpotQuantityPickerInputDelegate
    extends EntityQuantityPickerInputDelegate<FishingSpot> {
  FishingSpotQuantityPickerInputDelegate({
    required FishingSpotManager manager,
    required super.controller,
    super.didUpdateValue,
  }) : super(
         manager: manager,
         listPageBuilder: (settings) => FishingSpotListPage(
           pickerSettings: FishingSpotListPagePickerSettings(
             initialValues: settings.initialValues,
             onPicked: settings.onPicked,
           ),
         ),
       );

  FishingSpotManager get _fishingSpotManager => manager as FishingSpotManager;

  @override
  String inputTypeEntityDisplayName(
    BuildContext context,
    Trip_CatchesPerEntity item,
  ) {
    return _fishingSpotManager.displayName(
      context,
      _fishingSpotManager.entity(item.entityId)!,
      includeBodyOfWater: true,
    );
  }
}
