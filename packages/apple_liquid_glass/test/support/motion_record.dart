// Motion sampled every frame and held to a recording: every twelfth frame is
// kept whole and holds to 1e-9 anywhere, to show where a run parts from it,
// and the hash of every frame's bits holds on the platform that wrote it,
// whose math library it depends on.
import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';
import 'dart:typed_data';

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// The time between two samples, in seconds.
const sampleFrame = 1 / 120;

const _spotEvery = 12;

final _host = Abi.current().toString();

/// Samples [read] every frame from the start to [to], running [events] (keyed
/// by their time) as the clock passes them.
List<List<double>> sampleMotion(
  Motion motion,
  List<double> Function() read, {
  required double to,
  Map<double, void Function(double t)> events = const {},
}) {
  final pending = events.keys.toList()..sort();
  final out = <List<double>>[];
  for (var i = 0; i * sampleFrame <= to + 1e-9; i++) {
    final t = i * sampleFrame;
    while (pending.isNotEmpty && pending.first <= t + 1e-9) {
      final at = pending.removeAt(0);
      events[at]!(at);
    }
    motion.advance(t);
    out.add(read());
  }
  return out;
}

/// The values of [r] as a sample lists them.
List<double> rectSample(Rect r) => [r.left, r.top, r.width, r.height];

/// Declares a test for each of [runs] that holds its frames to the recording
/// under its name in the file at [path]; with [update], one test that writes
/// the file again instead.
void holdToRecording(
  String path,
  Map<String, List<List<double>> Function()> runs, {
  required bool update,
}) {
  if (update) {
    test('writes $path', () {
      final out = {
        'host': _host,
        'laws': {
          for (final MapEntry(key: name, value: run) in runs.entries)
            name: _record(run()),
        },
      };
      File(path).writeAsStringSync('${jsonEncode(out)}\n');
    });
    return;
  }

  final fixture =
      jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
  final recorded = fixture['laws']! as Map<String, Object?>;
  final sameHost = fixture['host'] == _host;

  for (final MapEntry(key: name, value: run) in runs.entries) {
    test('$name draws as recorded', () {
      final expected = recorded[name] as Map<String, Object?>?;
      expect(expected, isNotNull, reason: 'no recording of $name');
      final actual = run();
      expect(actual.length, expected!['frames'], reason: name);
      final spots = expected['spots']! as List<Object?>;
      for (var k = 0; k < spots.length; k++) {
        expect(
          actual[k * _spotEvery],
          pairwiseCompare<num, double>(
            [for (final v in spots[k]! as List<Object?>) v! as num],
            (expected, actual) => (actual - expected).abs() <= 1e-9,
            'within 1e-9 of',
          ),
          reason: '$name, frame ${k * _spotEvery}',
        );
      }
      if (sameHost) {
        expect(_hash(actual), expected['hash'], reason: '$name, every frame');
      }
    });
  }
}

/// The FNV-1a hash of every value's bits, in order.
String _hash(List<List<double>> frames) {
  final bytes = ByteData(8);
  var h = 0xcbf29ce4 << 32 | 0x84222325;
  for (final row in frames) {
    h = (h ^ row.length) * 0x100000001b3;
    for (final v in row) {
      bytes.setFloat64(0, v);
      for (var i = 0; i < 8; i++) {
        h = (h ^ bytes.getUint8(i)) * 0x100000001b3;
      }
    }
  }
  return h.toUnsigned(64).toRadixString(16);
}

Map<String, Object> _record(List<List<double>> frames) => {
  'frames': frames.length,
  'hash': _hash(frames),
  'spots': [
    for (var i = 0; i < frames.length; i += _spotEvery) frames[i],
  ],
};
