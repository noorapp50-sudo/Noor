import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_flutter/tasbih_types.dart';

/// The home-screen widget reads assets/data/tasbih_types.json; the app reads
/// kTasbihTypes. They must stay one list. Regenerate with
/// `python3 tool/gen_tasbih_types.py`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('tasbih_types.json matches kTasbihTypes', () async {
    final raw = await rootBundle.loadString('assets/data/tasbih_types.json');
    final json = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    expect(json.length, kTasbihTypes.length);
    for (var i = 0; i < kTasbihTypes.length; i++) {
      final t = kTasbihTypes[i];
      final j = json[i];
      expect(j['id'], t.id, reason: 'id at $i');
      expect(j['label'], t.label, reason: 'label at $i');
      expect(j['text'], t.text, reason: 'text at $i');
      expect(j['limit'], t.limit, reason: 'limit at $i');
    }
  });

  test('ids are unique and limits are positive', () {
    final ids = kTasbihTypes.map((t) => t.id).toSet();
    expect(ids.length, kTasbihTypes.length);
    for (final t in kTasbihTypes) {
      expect(t.limit, greaterThan(0));
    }
  });
}
