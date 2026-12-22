import 'map_type.dart';

/// Mapbox-specific properties of a [MapType].
extension MapboxStyle on MapType {
  static const _baseUrl = "mapbox://styles/cohenadair/";

  /// Mapbox ID for general map use.
  String get _mapboxId {
    switch (this) {
      case MapType.light:
        return "ckt1zqb8d1h1p17pglx4pmz4y";
      case MapType.satellite:
        return "ckt1m613b127t17qqf3mmw47h";
      case MapType.dark:
        return "clgo7x3ne008a01pa2pi4e0h2";
    }
  }

  /// Mapbox ID for static map use.
  String get mapboxStaticId {
    switch (this) {
      case MapType.light:
        return "ckz1rne34000o14p36fu4of1y";
      case MapType.satellite:
        return "ckz1rts30002y15pq6t19lygy";
      case MapType.dark:
        return "clgo8mr7o008k01nu7oj86r25";
    }
  }

  String get mapboxUrl => "$_baseUrl$_mapboxId";
}
