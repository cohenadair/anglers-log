import 'package:adair_flutter_lib/res/theme.dart';
import 'package:collection/collection.dart' show IterableExtension;
import 'package:material_ui/material_ui.dart';
import 'package:mobile/user_preference_manager.dart';

/// The map styles a user can pick from. Anything specific to the map provider,
/// such as style URLs, belongs in that provider's file (see mapbox_style.dart).
enum MapType {
  light("normal"),
  satellite("satellite"),
  dark("dark");

  /// The value saved in [UserPreferenceManager]. Must not change.
  final String id;

  const MapType(this.id);

  static MapType of(BuildContext context) =>
      MapType.fromId(UserPreferenceManager.get.mapType) ??
      (context.isDarkTheme ? MapType.dark : MapType.light);

  static MapType? fromId(String? id) =>
      values.firstWhereOrNull((e) => e.id == id);

  /// The color of icons shown on top of the map.
  Color get iconColor => this == light ? Colors.black : Colors.white;
}
