import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/widgets/watermark_logo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/utils/widget_utils.dart';

import '../../model/gen/anglers_log.pb.dart';
import '../../res/gen/custom_icons.dart';
import '../../res/style.dart';
import '../../user_preference_manager.dart';
import '../../utils/catch_utils.dart';
import '../../widgets/list_item.dart';
import 'onboarding_page.dart';

class CatchFieldPickerPage extends StatefulWidget {
  final ContextCallback? onNext;

  const CatchFieldPickerPage({this.onNext});

  @override
  CatchFieldPickerPageState createState() => CatchFieldPickerPageState();
}

class CatchFieldPickerPageState extends State<CatchFieldPickerPage> {
  late List<Id> _selectedFields;

  @override
  void initState() {
    super.initState();

    _selectedFields = allCatchFields(context).map((field) => field.id).toList();
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingPage(
      padding: insetsZero,
      showBackButton: false,
      onPressedNextButton: widget.onNext == null ? null : _onPressedNext,
      children: <Widget>[
        const SafeArea(child: SizedBox()),
        const Padding(
          padding: insetsHorizontalDefault,
          child: WatermarkLogo(icon: CustomIcons.catches),
        ),
        Container(height: paddingDefault),
        Padding(
          padding: insetsHorizontalDefault,
          child: Text(
            L10n.get.app.onboardingJourneyCatchFieldDescription,
            overflow: TextOverflow.visible,
            textAlign: TextAlign.center,
            style: stylePrimary(context),
          ),
        ),
        Container(height: paddingDefault),
        ..._buildFieldOptions(),
      ],
    );
  }

  List<Widget> _buildFieldOptions() {
    return allCatchFieldsSorted(context).map((field) {
      var isEnabled = field.isRemovable;

      var subtitle = field.description?.call(context);
      if (subtitle == null && !isEnabled) {
        subtitle = L10n.get.lib.inputGenericRequired;
      }

      return PickerListItem(
        title: field.name!(context),
        subtitle: subtitle,
        isEnabled: isEnabled,
        isMulti: true,
        isSelected: _selectedFields.contains(field.id),
        onCheckboxChanged: (checked) {
          if (checked) {
            _selectedFields.add(field.id);
          } else {
            _selectedFields.remove(field.id);
          }
        },
      );
    }).toList();
  }

  void _onPressedNext(BuildContext context) {
    UserPreferenceManager.get.setCatchFieldIds(_selectedFields);
    widget.onNext?.call(context);
  }
}
