// Checks the provider host where a mistake would mislead: which sessions become activities, that one workout from
// two providers is one activity, that the FIT reader passes over what it does not know, and the two screens lay out.
import 'dart:typed_data';

import 'package:auburn_gym_week/model.dart';
import 'package:auburn_gym_week/providers/builtin/fit.dart';
import 'package:auburn_gym_week/providers/contract.dart';
import 'package:auburn_gym_week/providers/host.dart';
import 'package:auburn_gym_week/screens/cardio.dart';
import 'package:auburn_gym_week/screens/providers.dart';
import 'package:auburn_gym_week/screens/steps.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ProviderRecord session(String id, {String? device = 'suunto:2445C0000677', String start = '2026-11-20T05:00:00Z', int sport = 1, int sub = 0}) =>
    ProviderRecord({
      'id': id, 'revision': 'r1', 'kind': 'session', 'device': device, 'files': [],
      'summary': {'sport': sport, 'subSport': sub, 'startedAt': start, 'durationS': 1800.0, 'distanceM': 5012.4, 'hrAvgBpm': 150},
    });

/// A FIT file with a file id, an unknown message, and a session carrying an unknown field and a developer field.
Uint8List fitFile() {
  final body = BytesBuilder();
  void u8(int v) => body.addByte(v);
  void u16(int v) => body.add((ByteData(2)..setUint16(0, v, Endian.little)).buffer.asUint8List());
  void u32(int v) => body.add((ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List());
  const fitEpoch = 631065600; // 1989-12-31 in Unix seconds
  final start = DateTime.utc(2026, 11, 20, 5).millisecondsSinceEpoch ~/ 1000 - fitEpoch;
  // Definition, local 0: file_id — manufacturer, serial, time_created.
  u8(0x40); u8(0); u8(0); u16(0); u8(3);
  u8(1); u8(2); u8(0x84); u8(3); u8(4); u8(0x8C); u8(4); u8(4); u8(0x86);
  u8(0x00); u16(23); u32(123456789); u32(start);
  // Definition, local 1: a message no profile knows, then its data.
  u8(0x41); u8(0); u8(0); u16(999); u8(1); u8(1); u8(2); u8(0x84);
  u8(0x01); u16(7);
  // Definition, local 2, with developer data: session — start, sport, sub-sport, timer, distance, an unknown field, avg HR.
  u8(0x62); u8(0); u8(0); u16(18); u8(7);
  u8(2); u8(4); u8(0x86); u8(5); u8(1); u8(0x00); u8(6); u8(1); u8(0x00); u8(8); u8(4); u8(0x86); u8(9); u8(4); u8(0x86);
  u8(250); u8(3); u8(0x0D); u8(16); u8(1); u8(0x02);
  u8(1); u8(0); u8(2); u8(0); // one developer field, two bytes
  u8(0x02); u32(start); u8(64); u8(0); u32(1800000); u32(501240); u8(1); u8(2); u8(3); u8(150); u8(9); u8(9);
  final data = body.takeBytes();
  final header = ByteData(14)
    ..setUint8(0, 14)
    ..setUint8(1, 0x20)
    ..setUint16(2, 2100, Endian.little)
    ..setUint32(4, data.length, Endian.little);
  final out = BytesBuilder()
    ..add(header.buffer.asUint8List(0, 8))
    ..add('.FIT'.codeUnits)
    ..add([0, 0])
    ..add(data)
    ..add([0, 0]);
  return out.takeBytes();
}

void main() {
  test('runs, treadmill sessions and hikes become activities; other sports are archived only', () {
    expect(kindOf({'sport': 1, 'subSport': 0}), ActivityKind.run);
    expect(kindOf({'sport': 1, 'subSport': 1}), ActivityKind.treadmill);
    expect(kindOf({'sport': 17, 'subSport': 0}), ActivityKind.hike);
    expect(kindOf({'sport': 10, 'subSport': 20}), isNull);
    expect(kindOf({'sport': 0}), isNull);
  });

  test('one workout from two providers is one activity, named by both', () {
    final activities = <Activity>[];
    expect(takeSession(activities, 'app.watchsync', session('2445C0000677/logbook/1')), isTrue);
    expect(takeSession(activities, 'intervals.icu', session('activity/i1', start: '2026-11-20T05:00:01Z')), isFalse);
    expect(takeSession(activities, 'app.watchsync', session('2445C0000677/logbook/1')), isFalse);
    expect(activities.single.sources, ['app.watchsync|2445C0000677/logbook/1', 'intervals.icu|activity/i1']);
    expect(activities.single.distanceKm, closeTo(5.0124, 1e-9));

    expect(takeSession(activities, 'other', session('x', device: 'suunto:OTHER')), isTrue, reason: 'another device');
    expect(takeSession(activities, 'other', session('y', start: '2026-11-20T05:00:05Z')), isTrue, reason: 'five seconds apart');
    expect(takeSession(activities, 'other', session('z', sport: 10)), isFalse, reason: 'a gym session');
    expect(activities.length, 3);
  });

  test('forgetting a provider removes what only it gave and keeps what another also gave', () {
    final activities = <Activity>[];
    takeSession(activities, 'app.watchsync', session('2445C0000677/logbook/1'));
    takeSession(activities, 'intervals.icu', session('activity/i1'));
    takeSession(activities, 'app.auburn.providerdemo', session('demo/run-1', device: 'demo:0001', start: '2026-11-21T06:30:00Z'));
    expect(activities.length, 2);
    expect(forgetSource(activities, 'app.auburn.providerdemo'), 1);
    expect(forgetSource(activities, 'intervals.icu'), 0);
    expect(activities.single.sources, ['app.watchsync|2445C0000677/logbook/1']);
  });

  test('steps add up per day on the watch\'s own date, and a slot served twice counts once', () {
    Map<String, dynamic> page(String id, List<List<Object>> slots) => {
          'provider': 'app.watchsync', 'id': id, 'kind': 'daily', 'device': 'suunto:2445C0000677',
          'summary': {'slots': [for (final s in slots) {'at': s[0], 'localDate': s[1], 'steps': s[2]}]},
        };
    host.archive
      ..clear()
      ..['a'] = ArchivedRecord(page('p1', [['2026-11-20T21:50:00Z', '2026-11-20', 120], ['2026-11-20T22:00:00Z', '2026-11-21', 35]]))
      ..['b'] = ArchivedRecord(page('p2', [['2026-11-20T22:00:00Z', '2026-11-21', 35], ['2026-11-21T10:00:00Z', '2026-11-21', 900]]));
    expect(host.stepsByDay(), {'2026-11-20': 120, '2026-11-21': 935});
    host.archive.clear();
  });

  test('the FIT reader passes over messages and fields it does not know', () {
    final f = readFit(fitFile());
    expect(f.manufacturer, 23);
    expect(f.serial, 123456789);
    expect(f.startedAt, DateTime.utc(2026, 11, 20, 5));
    expect(f.sport, 64, reason: 'a sport newer than any profile is read as its number');
    expect(f.timerS, 1800);
    expect(f.distanceM, closeTo(5012.4, 1e-9));
    expect(f.hrAvg, 150);
  });

  testWidgets('the providers and cardio screens lay out', (tester) async {
    store.activities = [Activity(kind: ActivityKind.hike, startedAt: DateTime.utc(2026, 11, 20, 5), durationS: 9420, distanceKm: 12.3, averageHeartRate: 121, device: 'suunto:2445C0000677', sources: ['app.watchsync|a'])];
    await tester.binding.setSurfaceSize(const Size(360, 740));
    for (final s in const <Widget>[CardioScreen(), StepsScreen(), ProvidersScreen()]) {
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: s));
      await tester.pumpAndSettle();
      expect(tester.takeException(), null, reason: '${s.runtimeType}');
    }
    expect(find.text('INTERVALS.ICU'), findsOneWidget);
    // A provider no longer installed that left an activity behind is still listed, and can be forgotten.
    expect(find.text('NOT FOUND'), findsOneWidget);
    expect(find.text('FORGET'), findsOneWidget);
  });
}
