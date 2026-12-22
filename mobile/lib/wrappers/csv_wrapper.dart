import 'package:csv/csv.dart';
import 'package:material_ui/material_ui.dart';

class CsvWrapper {
  static var _instance = CsvWrapper._();

  static CsvWrapper get get => _instance;

  @visibleForTesting
  static void set(CsvWrapper wrapper) => _instance = wrapper;

  @visibleForTesting
  static void reset() => _instance = CsvWrapper._();

  CsvWrapper._();

  String convert(List<List?>? rows) => const ListToCsvConverter().convert(rows);
}
