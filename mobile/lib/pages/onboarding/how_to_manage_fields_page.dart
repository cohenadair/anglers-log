import 'dart:async';

import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:adair_flutter_lib/widgets/title_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/utils/widget_utils.dart';

import '../../utils/protobuf_utils.dart';
import '../save_catch_page.dart';
import 'embedded_page.dart';
import 'onboarding_page.dart';

class HowToManageFieldsPage extends StatefulWidget {
  final ContextCallback? onNext;

  const HowToManageFieldsPage({this.onNext});

  @override
  HowToManageFieldsPageState createState() => HowToManageFieldsPageState();
}

class HowToManageFieldsPageState extends State<HowToManageFieldsPage> {
  static const _menuTimerDuration = Duration(seconds: 2);

  // Allows showing/hiding popup menu programmatically.
  final _popupMenuKey = GlobalKey<PopupMenuButtonState>();

  late Timer _menuTimer;
  bool _isMenuShowing = false;

  @override
  void initState() {
    super.initState();
    _menuTimer = Timer.periodic(_menuTimerDuration, (_) {
      final context = _popupMenuKey.currentContext;
      if (context == null) {
        return;
      }

      if (_isMenuShowing) {
        var navigator = Navigator.of(context);
        if (navigator.canPop()) {
          navigator.pop();
        }
      } else {
        _popupMenuKey.currentState?.showButtonMenu();
      }
      _isMenuShowing = !_isMenuShowing;
    });
  }

  @override
  void dispose() {
    _menuTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingPage(
      onPressedNextButton: widget.onNext,
      children: <Widget>[
        Container(height: paddingDefault),
        TitleText.style1(
          L10n.get.app.onboardingJourneyManageFieldsTitle,
          overflow: TextOverflow.visible,
          align: TextAlign.center,
        ),
        Container(height: paddingXL),
        EmbeddedPage(
          childBuilder: (context) => SaveCatchPage(
            speciesIds: {randomId()},
            popupMenuKey: _popupMenuKey,
          ),
        ),
        Container(height: paddingXL),
        Padding(
          padding: insetsHorizontalDefault,
          child: Text(
            L10n.get.app.onboardingJourneyManageFieldsDescription,
            overflow: TextOverflow.visible,
            textAlign: TextAlign.center,
            style: context.stylePrimary,
          ),
        ),
        Container(height: paddingDefault),
      ],
    );
  }
}
