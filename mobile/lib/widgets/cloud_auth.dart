import 'dart:async';

import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/anim.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:adair_flutter_lib/utils/log.dart';
import 'package:adair_flutter_lib/widgets/button.dart';
import 'package:adair_flutter_lib/widgets/enabled_opacity.dart';
import 'package:adair_flutter_lib/widgets/loading.dart';
import 'package:flutter_svg/svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/res/style.dart';

import '../backup_restore_manager.dart';
import '../user_preference_manager.dart';

const _log = Log("CloudAuth");

/// A widget that allows users to authenticate via cloud solution such as
/// Google Drive.
class CloudAuth extends StatefulWidget {
  final EdgeInsets? padding;

  const CloudAuth({this.padding});

  @override
  State<CloudAuth> createState() => _CloudAuthState();
}

class _CloudAuthState extends State<CloudAuth> {
  late final StreamSubscription _authSubscription;

  BackupRestoreAuthState? _authState;
  var _isSigningIn = false;

  BackupRestoreManager get _backupRestoreManager => BackupRestoreManager.get;

  @override
  void initState() {
    super.initState();
    _authSubscription = _backupRestoreManager.authStream.listen(
      (authState) => setState(() => _authState = authState),
    );
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var child = _backupRestoreManager.isSignedIn
        ? _buildSignedInWidget(const ValueKey(1))
        : _buildSignInWidget(const ValueKey(2));

    return Padding(
      padding: widget.padding ?? insetsZero,
      child: AnimatedSwitcher(duration: animDurationDefault, child: child),
    );
  }

  Widget _buildSignInWidget(Key key) {
    return Column(
      key: key,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(L10n.get.app.cloudAuthDescription, style: context.stylePrimary),
        Container(height: paddingDefault),
        Center(child: _buildGoogleButton()),
        Center(child: _buildSignInStatus()),
      ],
    );
  }

  Widget _buildGoogleButton() {
    return EnabledOpacity(
      isEnabled: !_isSigningIn,
      child: _GoogleButton(_isSigningIn ? null : _signIn),
    );
  }

  Widget _buildSignInStatus() {
    if (_isSigningIn) {
      return const Padding(
        padding: insetsTopDefault,
        child: Loading.minimized(),
      );
    }

    if (_authState != BackupRestoreAuthState.error &&
        _authState != BackupRestoreAuthState.networkError) {
      return const SizedBox();
    }

    return Padding(
      padding: insetsTopDefault,
      child: Text(
        _authState == BackupRestoreAuthState.error
            ? L10n.get.app.cloudAuthError
            : L10n.get.app.cloudAuthNetworkError,
        style: context.styleError,
      ),
    );
  }

  Widget _buildSignedInWidget(Key key) {
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(L10n.get.app.cloudAuthSignedInAs, style: context.styleListHeading),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _backupRestoreManager.currentUser!.email,
              style: context.stylePrimary,
            ),
            Button(
              text: L10n.get.app.cloudAuthSignOut,
              onPressed: () =>
                  UserPreferenceManager.get.setDidSetupBackup(false),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _signIn() async {
    setState(() {
      _isSigningIn = true;
      _authState = null;
    });
    // Auth errors are handled by BackupRestoreManager, and reported via
    // authStream. This only catches unexpected errors, so the button is never
    // left disabled, which would look like a freeze.
    BackupRestoreAuthState? errorState;
    try {
      await _backupRestoreManager.signIn();
    } catch (e) {
      _log.e(e, reason: "Sign in failed");
      errorState = BackupRestoreAuthState.error;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _isSigningIn = false;
      _authState = errorState ?? _authState;
    });
  }
}

class _GoogleButton extends StatelessWidget {
  // Spec made to match Google's sign in brand guidelines as closely as
  // possible: https://developers.google.com/identity/branding-guidelines.
  static const _backgroundColor = 0xFF4285F4;
  static const _borderRadiusButton = 3.0;
  static const _borderRadiusLogo = 2.0;
  static const _height = 40.0;
  static const _iconSize = 18.0;
  static const _paddingLeft = 1.0;
  static const _paddingRight = 8.0;
  static const _paddingBetweenLogoAndText = 16.0;
  static const _paddingLogo = 10.0;

  final VoidCallback? onTap;

  const _GoogleButton(this.onTap);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(_backgroundColor),
        boxShadow: boxShadowDefault(context),
        borderRadius: const BorderRadius.all(
          Radius.circular(_borderRadiusButton),
        ),
      ),
      height: _height,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: _paddingLeft),
              Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.all(
                    Radius.circular(_borderRadiusLogo),
                  ),
                ),
                padding: const EdgeInsets.all(_paddingLogo),
                child: SvgPicture.asset(
                  "assets/google-logo.svg",
                  width: _iconSize,
                  height: _iconSize,
                ),
              ),
              Container(width: _paddingBetweenLogoAndText),
              Text(
                L10n.get.app.cloudAuthSignInWithGoogle,
                style: const TextStyle(
                  fontFamily: "RobotoMedium",
                  color: Colors.white,
                ),
              ),
              Container(width: _paddingRight),
            ],
          ),
        ),
      ),
    );
  }
}
