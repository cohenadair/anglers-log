import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/map/map_type.dart';
import 'package:mobile/map/mapbox_style.dart';

void main() {
  test("fromId", () {
    expect(MapType.fromId("normal"), MapType.light);
    expect(MapType.fromId("satellite"), MapType.satellite);
    expect(MapType.fromId("dark"), MapType.dark);
    expect(MapType.fromId("unknown"), isNull);
    expect(MapType.fromId(null), isNull);
  });

  test("iconColor is white", () {
    expect(MapType.satellite.iconColor, Colors.white);
  });

  test("iconColor is black", () {
    expect(MapType.light.iconColor, Colors.black);
  });

  test("Each type has its own Mapbox style", () {
    expect(MapType.values.map((e) => e.mapboxUrl).toSet().length, 3);
    expect(MapType.values.map((e) => e.mapboxStaticId).toSet().length, 3);
  });
}
