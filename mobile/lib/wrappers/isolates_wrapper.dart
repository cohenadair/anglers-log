import 'package:flutter/foundation.dart';

class IsolatesWrapper {
  static var _instance = IsolatesWrapper._();

  static IsolatesWrapper get get => _instance;

  @visibleForTesting
  static void set(IsolatesWrapper wrapper) => _instance = wrapper;

  @visibleForTesting
  static void reset() => _instance = IsolatesWrapper._();

  IsolatesWrapper._();

  Future<List<int>> computeIntList(
    List<int> Function(List<int>) callback,
    List<int> arg,
  ) {
    return compute(callback, arg);
  }
}
