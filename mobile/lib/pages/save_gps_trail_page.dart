import 'dart:async';

import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/gps_trail_manager.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/model/gen/anglers_log.pb.dart';

import '../body_of_water_manager.dart';
import '../widgets/entity_picker_input.dart';
import '../widgets/input_controller.dart';
import 'body_of_water_list_page.dart';
import 'form_page.dart';

class SaveGpsTrailPage extends StatefulWidget {
  final GpsTrail oldTrail;

  const SaveGpsTrailPage.edit(this.oldTrail);

  @override
  State<SaveGpsTrailPage> createState() => _SaveGpsTrailPageState();
}

class _SaveGpsTrailPageState extends State<SaveGpsTrailPage> {
  final _bodyOfWaterController = IdInputController();

  BodyOfWaterManager get _bodyOfWaterManager => BodyOfWaterManager.of(context);

  GpsTrailManager get _gpsTrailManager => GpsTrailManager.of(context);

  GpsTrail get _oldTrail => widget.oldTrail;

  @override
  void initState() {
    super.initState();
    _bodyOfWaterController.value = _oldTrail.hasBodyOfWaterId()
        ? _oldTrail.bodyOfWaterId
        : null;
  }

  @override
  Widget build(BuildContext context) {
    return FormPage.immutable(
      runSpacing: 0,
      title: Text(L10n.get.app.saveGpsTrailPageEditTitle),
      padding: insetsZero,
      onSave: _onSave,
      fieldBuilder: (context) => [_buildBodyOfWater()],
      isInputValid: true,
    );
  }

  Widget _buildBodyOfWater() {
    return EntityPickerInput<BodyOfWater>.single(
      manager: _bodyOfWaterManager,
      controller: _bodyOfWaterController,
      title: L10n.get.app.saveFishingSpotPageBodyOfWaterLabel,
      listPage: (settings) => BodyOfWaterListPage(pickerSettings: settings),
    );
  }

  FutureOr<bool> _onSave() {
    var newFishingSpot = _oldTrail.deepCopy();

    if (_bodyOfWaterController.hasValue) {
      newFishingSpot.bodyOfWaterId = _bodyOfWaterController.value!;
    }

    return _gpsTrailManager.addOrUpdate(newFishingSpot);
  }
}
