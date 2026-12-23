import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/utils/page.dart';
import 'package:adair_flutter_lib/widgets/checkbox_input.dart';
import 'package:adair_flutter_lib/widgets/min_divider.dart';
import 'package:adair_flutter_lib/widgets/right_chevron_icon.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/map/map_type.dart';
import 'package:mobile/pages/import_page.dart';
import 'package:mobile/pages/migration_page.dart';
import 'package:mobile/res/theme.dart';
import 'package:mobile/widgets/input_controller.dart';
import 'package:mobile/widgets/multi_measurement_input.dart';

import '../entity_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../user_preference_manager.dart';
import '../utils/catch_utils.dart';
import '../widgets/list_item.dart';
import '../widgets/list_picker_input.dart';
import 'about_page.dart';
import 'anglers_log_pro_page.dart';
import 'picker_page.dart';
import 'units_page.dart';

class SettingsPage extends StatefulWidget {
  @override
  SettingsPageState createState() => SettingsPageState();
}

class SettingsPageState extends State<SettingsPage> {
  late final _catchListItemSubtitleFields = catchListItemSubtitleFields(
    context,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(L10n.get.app.settingsPageTitle)),
      body: ListView(
        children: <Widget>[
          _buildFetchAtmosphere(context),
          _buildFetchTide(context),
          _buildCopiesCatchAtCurrentDateTime(),
          _buildTheme(),
          _buildCatchListItemSubtitle(),
          _buildUnits(context),
          _buildFishingSpotDistance(context),
          _buildMinGpsTrailDistance(context),
          const MinDivider(),
          _buildLegacyImport(context),
          _buildLegacyMigration(context),
          const MinDivider(),
          _buildAbout(),
        ],
      ),
    );
  }

  Widget _buildFetchAtmosphere(BuildContext context) {
    return ProCheckboxInput(
      label: L10n.get.app.settingsPageFetchAtmosphereTitle,
      description: L10n.get.app.settingsPageFetchAtmosphereDescription,
      value: UserPreferenceManager.get.autoFetchAtmosphere,
      onProRequired: () => AnglersLogProPage.present(context),
      onSetValue: (checked) =>
          UserPreferenceManager.get.setAutoFetchAtmosphere(checked),
    );
  }

  Widget _buildFetchTide(BuildContext context) {
    return ProCheckboxInput(
      label: L10n.get.app.settingsPageFetchTideTitle,
      description: L10n.get.app.settingsPageFetchTideDescription,
      value: UserPreferenceManager.get.autoFetchTide,
      onProRequired: () => AnglersLogProPage.present(context),
      onSetValue: (checked) =>
          UserPreferenceManager.get.setAutoFetchTide(checked),
    );
  }

  Widget _buildCopiesCatchAtCurrentDateTime() {
    return ProCheckboxInput(
      label: L10n.get.app.settingsPageCopyCatchDateTimeTitle,
      description: L10n.get.app.settingsPageCopyCatchDateTimeDescription,
      value: UserPreferenceManager.get.copiesCatchAtCurrentDateTime,
      onProRequired: () => AnglersLogProPage.present(context),
      onSetValue: (checked) =>
          UserPreferenceManager.get.setCopiesCatchAtCurrentDateTime(checked),
    );
  }

  Widget _buildTheme() {
    var currentTheme = UserPreferenceManager.get.themeMode;
    String themeName;
    switch (currentTheme) {
      case ThemeMode.system:
        themeName = L10n.get.app.settingsPageThemeSystem;
        break;
      case ThemeMode.light:
        themeName = L10n.get.app.settingsPageThemeLight;
        break;
      case ThemeMode.dark:
        themeName = L10n.get.app.settingsPageThemeDark;
        break;
    }

    return ListPickerInput(
      title: L10n.get.app.settingsPageThemeTitle,
      value: themeName,
      onTap: () {
        push(
          context,
          PickerPage<ThemeMode>.single(
            title: Text(L10n.get.app.settingsPageThemeSelect),
            initialValue: currentTheme,
            itemBuilder: () => [
              PickerPageItem<ThemeMode>(
                title: L10n.get.app.settingsPageThemeSystem,
                value: ThemeMode.system,
              ),
              PickerPageItem<ThemeMode>(
                title: L10n.get.app.settingsPageThemeLight,
                value: ThemeMode.light,
              ),
              PickerPageItem<ThemeMode>(
                title: L10n.get.app.settingsPageThemeDark,
                value: ThemeMode.dark,
              ),
            ],
            onFinishedPicking: (context, pickedItem) {
              if (MapType.of(context) != MapType.satellite) {
                UserPreferenceManager.get.setMapType(
                  pickedItem == ThemeMode.light
                      ? MapType.light.id
                      : MapType.dark.id,
                );
              }

              UserPreferenceManager.get.setThemeMode(pickedItem);
              Navigator.of(context).pop();
            },
          ),
        );
      },
    );
  }

  Widget _buildCatchListItemSubtitle() {
    // Rebuild when the preference changes so the new pick is shown.
    return EntityListenerBuilder(
      managers: const [],
      streams: [UserPreferenceManager.get.stream],
      builder: (_) => _buildCatchListItemSubtitlePicker(),
    );
  }

  Widget _buildCatchListItemSubtitlePicker() {
    var currentId =
        UserPreferenceManager.get.catchListItemSubtitleFieldId ??
        catchFieldIdFishingSpot;

    return ListPickerInput(
      title: L10n.get.app.settingsPageCatchListSubtitleTitle,
      value: _catchListItemSubtitleFields
          .firstWhereOrNull((e) => e.id == currentId)
          ?.name!,
      onProRequired: () => AnglersLogProPage.present(context),
      onTap: () => push(
        context,
        PickerPage<Id>.single(
          title: Text(L10n.get.app.settingsPageCatchListSubtitleSelect),
          initialValue: currentId,
          itemBuilder: () => _catchListItemSubtitleFields
              .map(
                (field) =>
                    PickerPageItem<Id>(title: field.name!, value: field.id),
              )
              .toList(),
          onFinishedPicking: (context, pickedId) {
            UserPreferenceManager.get.setCatchListItemSubtitleFieldId(pickedId);
            Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  Widget _buildUnits(BuildContext context) {
    return ListItem(
      title: Text(L10n.get.app.unitsPageTitle),
      trailing: RightChevronIcon(),
      onTap: () => push(context, UnitsPage()),
    );
  }

  Widget _buildFishingSpotDistance(BuildContext context) {
    return _MultiMeasurementSetting(
      spec: MultiMeasurementInputSpec.fishingSpotDistance(context),
      description: L10n.get.app.settingsPageFishingSpotDistanceDescription,
      initialValue: UserPreferenceManager.get.fishingSpotDistance,
      onChanged: (value) =>
          UserPreferenceManager.get.setFishingSpotDistance(value),
    );
  }

  Widget _buildMinGpsTrailDistance(BuildContext context) {
    return _MultiMeasurementSetting(
      spec: MultiMeasurementInputSpec.minGpsTrailDistance(context),
      description: L10n.get.app.settingsPageMinGpsTrailDistanceDescription,
      initialValue: UserPreferenceManager.get.minGpsTrailDistance,
      onChanged: (value) =>
          UserPreferenceManager.get.setMinGpsTrailDistance(value),
    );
  }

  Widget _buildLegacyImport(BuildContext context) {
    return ListItem(
      title: Text(L10n.get.app.importPageMoreTitle),
      onTap: () => present(context, ImportPage()),
    );
  }

  Widget _buildLegacyMigration(BuildContext context) {
    return ListItem(
      title: Text(L10n.get.app.migrationPageMoreTitle),
      onTap: () => present(context, MigrationPage()),
    );
  }

  Widget _buildAbout() {
    return ListItem(
      title: Text(L10n.get.app.settingsPageAbout),
      trailing: RightChevronIcon(),
      onTap: () => push(context, const AboutPage()),
    );
  }
}

class _MultiMeasurementSetting extends StatefulWidget {
  final MultiMeasurementInputSpec spec;
  final String description;
  final MultiMeasurement initialValue;
  final void Function(MultiMeasurement) onChanged;

  const _MultiMeasurementSetting({
    required this.spec,
    required this.description,
    required this.initialValue,
    required this.onChanged,
  });

  @override
  State<_MultiMeasurementSetting> createState() =>
      _MultiMeasurementSettingState();
}

class _MultiMeasurementSettingState extends State<_MultiMeasurementSetting> {
  late final MultiMeasurementInputSpec _spec;
  late final MultiMeasurementInputController _controller;

  @override
  void initState() {
    super.initState();
    _spec = widget.spec;
    _controller = _spec.newInputController();
    _controller.value = widget.initialValue;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: insetsHorizontalDefaultBottomDefault,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MultiMeasurementInput(
            _controller,
            spec: _spec,
            onChanged: () => widget.onChanged(_controller.value),
          ),
          Container(height: paddingSmall),
          Text(
            widget.description,
            overflow: TextOverflow.visible,
            style: context.styleSubtitle,
          ),
        ],
      ),
    );
  }
}
