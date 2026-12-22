import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/utils/validator.dart';
import 'package:adair_flutter_lib/widgets/route_autofocus.dart';
import 'package:adair_flutter_lib/widgets/text_input.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

import '../fishing_license_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../utils/protobuf_utils.dart';
import '../widgets/image_input.dart';
import '../widgets/input_controller.dart';
import 'form_page.dart';
import 'image_picker_page.dart';

/// A form for adding or editing a [FishingLicense], including up to two photos:
/// the front and back of the license.
class SaveFishingLicensePage extends StatefulWidget {
  final FishingLicense? oldLicense;

  const SaveFishingLicensePage() : oldLicense = null;

  const SaveFishingLicensePage.edit(this.oldLicense);

  @override
  State<SaveFishingLicensePage> createState() => _SaveFishingLicensePageState();
}

class _SaveFishingLicensePageState extends State<SaveFishingLicensePage> {
  late final TextInputController _nameController;
  final _frontController = InputController<PickedImage>();
  final _backController = InputController<PickedImage>();

  FishingLicenseManager get _manager => FishingLicenseManager.get;

  FishingLicense? get _oldLicense => widget.oldLicense;

  @override
  void initState() {
    super.initState();

    _nameController = TextInputController(
      validator: NameValidator(
        nameExists: _manager.nameExists,
        nameExistsMessage: (_) =>
            L10n.get.app.saveFishingLicensePageExistsMessage,
        oldName: _oldLicense?.name,
      ),
    );
    _nameController.value = _oldLicense?.name;
  }

  @override
  Widget build(BuildContext context) {
    return FormPage.immutable(
      title: Text(
        _oldLicense == null
            ? L10n.get.app.saveFishingLicensePageNewTitle
            : L10n.get.app.saveFishingLicensePageEditTitle,
      ),
      padding: insetsZero,
      onSave: _save,
      isInputValid: _nameController.isValid(context),
      fieldBuilder: (context) => [
        _buildName(),
        _buildImage(
          label: L10n.get.app.saveFishingLicensePageFrontPhoto,
          imageName: _oldLicense?.frontImageName,
          controller: _frontController,
        ),
        _buildImage(
          label: L10n.get.app.saveFishingLicensePageBackPhoto,
          imageName: _oldLicense?.backImageName,
          controller: _backController,
        ),
      ],
    );
  }

  Widget _buildName() {
    return Padding(
      padding: insetsHorizontalDefault,
      child: RouteAutofocus(
        child: TextInput.name(
          context,
          controller: _nameController,
          // Trigger "Save" button state refresh.
          onChanged: (_) => setState(() {}),
        ),
      ),
    );
  }

  Widget _buildImage({
    required String label,
    required String? imageName,
    required InputController<PickedImage> controller,
  }) {
    return SingleImageInput(
      label: label,
      initialImageName: imageName,
      controller: controller,
    );
  }

  Future<bool> _save() {
    return _manager.addOrUpdate(
      FishingLicense(
        id: _oldLicense?.id ?? randomId(),
        name: _nameController.value,
      ),
      frontImageFile: _frontController.value?.originalFile,
      backImageFile: _backController.value?.originalFile,
    );
  }
}
