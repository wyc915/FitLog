import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/storage.dart';
import 'workout_provider.dart' show dayKey;

enum BodyMetric { weight, bodyFat, waist }

extension BodyMetricX on BodyMetric {
  String get unit => switch (this) {
    BodyMetric.weight => 'kg',
    BodyMetric.bodyFat => '%',
    BodyMetric.waist => 'cm',
  };
  double? of(BodyRecord r) => switch (this) {
    BodyMetric.weight => r.weight,
    BodyMetric.bodyFat => r.bodyFat,
    BodyMetric.waist => r.waist,
  };
}

/// Body weight / body-fat / waist log for the signed-in user.
class BodyProvider extends ChangeNotifier {
  String? _uid;
  final Map<String, BodyRecord> _records = {};

  void bindUser(String? uid, {bool force = false}) {
    if (uid == _uid && !force) return;
    _uid = uid;
    _records.clear();
    if (uid != null) {
      final j = Storage.I.getJson('body.$uid');
      if (j is Map) {
        j.forEach(
          (k, v) => _records[k as String] = BodyRecord.fromJson(Map<String, dynamic>.from(v)),
        );
      }
    }
    notifyListeners();
  }

  void reload() => bindUser(_uid, force: true);

  Future<void> _save() async {
    if (_uid == null) return;
    await Storage.I.setJson('body.$_uid', _records.map((k, v) => MapEntry(k, v.toJson())));
  }

  /// Oldest first.
  List<BodyRecord> get records =>
      _records.values.toList()..sort((a, b) => a.date.compareTo(b.date));

  BodyRecord? recordFor(DateTime d) => _records[dayKey(d)];

  BodyRecord? latestWith(BodyMetric m) =>
      records.reversed.where((r) => m.of(r) != null).firstOrNull;

  void upsert(BodyRecord r) {
    if (r.isEmpty) {
      _records.remove(r.date);
    } else {
      _records[r.date] = r;
    }
    notifyListeners();
    _save();
  }

  void remove(String date) {
    _records.remove(date);
    notifyListeners();
    _save();
  }
}
