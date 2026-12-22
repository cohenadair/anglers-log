import 'dart:async';

import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/utils/validator.dart';
import 'package:adair_flutter_lib/widgets/route_autofocus.dart';
import 'package:adair_flutter_lib/widgets/text_input.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:quiver/strings.dart';

import '../custom_entity_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../utils/protobuf_utils.dart';
import '../widgets/input_controller.dart';
import '../widgets/input_type.dart';
import '../widgets/radio_input.dart';
import 'form_page.dart';

/// A input page for users to create custom fields to be used elsewhere in the
/// app. This form is immutable.
class SaveCustomEntityPage extends StatefulWidget {
  final CustomEntity? oldEntity;
  final void Function(CustomEntity)? onSave;

  const SaveCustomEntityPage({this.onSave}) : oldEntity = null;

  const SaveCustomEntityPage.edit(CustomEntity this.oldEntity, {this.onSave});

  @override
  SaveCustomEntityPageState createState() => SaveCustomEntityPageState();
}

class SaveCustomEntityPageState extends State<SaveCustomEntityPage> {
  late final TextInputController _nameController;
  final _descriptionController = TextInputController();
  final _dataTypeController = InputController<CustomEntity_Type>();

  CustomEntityManager get _customEntityManager =>
      CustomEntityManager.of(context);

  CustomEntity? get _oldEntity => widget.oldEntity;

  bool get _editing => _oldEntity != null;

  @override
  void initState() {
    super.initState();

    _nameController = TextInputController(
      validator: NameValidator(
        nameExistsMessage: (_) => L10n.get.app.saveCustomEntityPageNameExists,
        nameExists: _customEntityManager.nameExists,
        oldName: _oldEntity?.name,
      ),
    );

    if (_editing) {
      _nameController.value = _oldEntity!.name;
      _descriptionController.value = _oldEntity!.description;
      _dataTypeController.value = _oldEntity!.type;
    } else {
      _dataTypeController.value = CustomEntity_Type.number;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormPage.immutable(
      title: _editing
          ? Text(L10n.get.app.saveCustomEntityPageEditTitle)
          : Text(L10n.get.app.saveCustomEntityPageNewTitle),
      padding: insetsZero,
      fieldBuilder: (context) => [
        Padding(
          padding: insetsHorizontalDefault,
          child: RouteAutofocus(
            child: TextInput.name(
              context,
              controller: _nameController,
              textInputAction: TextInputAction.next,
              // Trigger "Save" button state refresh.
              onChanged: (_) => setState(() {}),
            ),
          ),
        ),
        Padding(
          padding: insetsHorizontalDefault,
          child: TextInput.description(
            context,
            controller: _descriptionController,
          ),
        ),
        RadioInput(
          padding: insetsHorizontalDefault,
          initialSelectedIndex: CustomEntity_Type.values.indexOf(
            _dataTypeController.value!,
          ),
          optionCount: CustomEntity_Type.values.length,
          optionBuilder: (context, i) =>
              inputTypeLocalizedString(context, CustomEntity_Type.values[i]),
          onSelect: (i) => setState(() {
            _dataTypeController.value = CustomEntity_Type.values[i];
          }),
        ),
      ],
      onSave: _save,
      isInputValid: _nameController.isValid(context),
    );
  }

  FutureOr<bool> _save() {
    var customEntity = CustomEntity()
      ..id = _oldEntity?.id ?? randomId()
      ..name = _nameController.value!
      ..type = _dataTypeController.value!;

    if (isNotEmpty(_descriptionController.value)) {
      customEntity.description = _descriptionController.value!;
    }

    _customEntityManager.addOrUpdate(customEntity);
    widget.onSave?.call(customEntity);
    return true;
  }
}
