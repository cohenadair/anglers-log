import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

class GoogleSignInWrapper {
  static var _instance = GoogleSignInWrapper._();

  static GoogleSignInWrapper get get => _instance;

  @visibleForTesting
  static void set(GoogleSignInWrapper wrapper) => _instance = wrapper;

  @visibleForTesting
  static void reset() => _instance = GoogleSignInWrapper._();

  GoogleSignInWrapper._();

  Future<void> initialize({String? serverClientId}) =>
      GoogleSignIn.instance.initialize(serverClientId: serverClientId);

  Future<GoogleSignInAccount?>? attemptLightweightAuthentication() =>
      GoogleSignIn.instance.attemptLightweightAuthentication();

  Future<GoogleSignInAccount> authenticate() =>
      GoogleSignIn.instance.authenticate();

  Future<void> signOut() => GoogleSignIn.instance.signOut();

  Future<void> disconnect() => GoogleSignIn.instance.disconnect();
}
