import 'package:adair_flutter_lib/managers/time_manager.dart';
import 'package:timezone/timezone.dart';

// Kept separate from test_utils.dart so test/mocks/mocks.dart can import it.
// test_utils.dart imports adair-flutter-lib test files by relative path,
// which mockito's builder can't resolve when generating mocks.

TZDateTime now() => TZDateTime.now(TimeManager.get.currentLocation.value);
