// The character's rule: it introduces itself once, the first time any page is
// opened, and after that it only speaks in questions and reactions. It must
// not keep popping up on error, empty and loading screens.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:noor_flutter/character.dart';

void main() {
  test('the character introduces itself once and then stays quiet', () async {
    SharedPreferences.setMockInitialValues({});
    final c = CharacterController.instance;
    c.rest();

    await c.showIntroOnce();
    expect(c.message, isNotNull, reason: 'the first page opened gets the introduction');
    expect(c.message, contains('رفيقك في نور'));

    c.rest();
    await c.showIntroOnce();
    expect(c.message, isNull, reason: 'the introduction must not come back a second time');
  });

  test('a second launch does not introduce the character again', () async {
    SharedPreferences.setMockInitialValues({'noor_mascot_intro_seen': true});
    final c = CharacterController.instance;
    c.rest();
    await c.showIntroOnce();
    expect(c.message, isNull);
  });

  test('no error, empty or loading screen calls the character', () {
    final hits = <String>[];
    for (final f in Directory('lib/pages').listSync().whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final src = f.readAsStringSync();
      for (final banned in ['netError', 'loadingSlow', 'emptyScreen', 'qiblaCalibrate', 'tasbihOpen']) {
        if (RegExp('show\\(\\s*CharacterState\\.$banned').hasMatch(src)) {
          hits.add('${f.path}: $banned');
        }
      }
    }
    expect(hits, isEmpty, reason: 'the character only speaks in questions and reactions: $hits');
  });
}
