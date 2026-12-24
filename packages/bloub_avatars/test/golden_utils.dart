import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic>? _cache;

Map<String, dynamic> goldens() =>
    _cache ??= jsonDecode(File('test/fixtures/goldens.json').readAsStringSync())
        as Map<String, dynamic>;

final _token = RegExp(r'[A-Za-z]|-?\d*\.?\d+(?:e-?\d+)?');

/// Compare two SVG path strings: commands must match, numbers within [tol].
void expectPath(String actual, String expected, String reason,
    {double tol = 0.0101}) {
  final a = _token.allMatches(actual).map((m) => m.group(0)!).toList();
  final e = _token.allMatches(expected).map((m) => m.group(0)!).toList();
  expect(a.length, e.length, reason: '$reason: token count\n$actual\n$expected');
  for (var i = 0; i < a.length; i++) {
    final x = double.tryParse(a[i]);
    final y = double.tryParse(e[i]);
    if (x == null || y == null) {
      expect(a[i], e[i], reason: '$reason: token $i');
    } else {
      expect((x - y).abs() <= tol, isTrue,
          reason: '$reason: token $i ${a[i]} vs ${e[i]}');
    }
  }
}

void expectNum(num? actual, num? expected, String reason, {double tol = 1e-6}) {
  if (expected == null) {
    expect(actual, isNull, reason: reason);
    return;
  }
  expect(actual, isNotNull, reason: reason);
  final scale = expected.abs() > 1 ? expected.abs() : 1;
  expect((actual! - expected).abs() <= tol * scale, isTrue,
      reason: '$reason: $actual vs $expected');
}

void expectNums(List<num> actual, List<dynamic> expected, String reason,
    {double tol = 1e-6}) {
  expect(actual.length, expected.length, reason: '$reason: length');
  for (var i = 0; i < actual.length; i++) {
    expectNum(actual[i], expected[i] as num, '$reason[$i]', tol: tol);
  }
}
