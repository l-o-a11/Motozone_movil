import 'package:flutter/services.dart';

class TimeRanking {
  static const _channel = MethodChannel('motozone/time_ranking');

  Future<List<int>> load() async =>
      await _channel.invokeListMethod<int>('load') ?? const [];

  Future<List<int>> record(int milliseconds) async =>
      await _channel.invokeListMethod<int>('record', milliseconds) ?? const [];
}
