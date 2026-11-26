// intervals.icu as a provider built into Auburn: every activity's original FIT file, with its session as the
// record's summary. It runs on Android and iOS alike. Endpoints as the Suunto via intervals.icu probe used them.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import '../contract.dart';
import 'fit.dart';

const _base = 'https://intervals.icu/api/v1';

/// FIT manufacturer 23 is Suunto. Its device id is named the way WatchSync names a watch, so one workout from
/// both providers is one session; whether the FIT serial matches the watch's own serial is checked in the spike.
String? _device(FitSummary f) {
  if (f.serial == null) return null;
  return f.manufacturer == 23 ? 'suunto:${f.serial}' : 'fit:${f.manufacturer ?? '?'}:${f.serial}';
}

class IntervalsIcuProvider implements Provider {
  String _athlete = '';
  String _key = '';
  final _cached = <String, File>{};
  List<Map<String, dynamic>>? _list;
  DateTime? _listAt;

  @override
  String get key => 'intervals.icu';
  @override
  bool get builtIn => true;

  @override
  void configure(Map<String, String> settings) {
    _athlete = settings['athlete']?.trim() ?? '';
    _key = settings['apiKey']?.trim() ?? '';
  }

  @override
  Future<ProviderDescriptor> describe() async => ProviderDescriptor(
        contract: contractVersion,
        id: key,
        name: 'intervals.icu',
        kinds: const ['session'],
        summaryVersion: 2, // 2: every session names its watch model
        settings: const [ProviderSetting('athlete', 'Athlete id'), ProviderSetting('apiKey', 'API key', secret: true)],
      );

  Future<Uint8List> _get(String path) async {
    if (_athlete.isEmpty || _key.isEmpty) throw StateError('Enter the athlete id and API key first');
    final client = HttpClient();
    try {
      final req = await client.getUrl(Uri.parse('$_base$path'));
      req.headers.set('Authorization', 'Basic ${base64Encode(utf8.encode('API_KEY:$_key'))}');
      final res = await req.close();
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in res) {
        bytes.add(chunk);
      }
      if (res.statusCode != 200) throw HttpException('intervals.icu answered ${res.statusCode} for $path');
      return bytes.takeBytes();
    } finally {
      client.close();
    }
  }

  /// The cursor is the start and id of the newest activity already served. Activities are served oldest first,
  /// a few to a page, since each page downloads their FIT files.
  @override
  Future<ChangePage> changes(String? cursor, {int limit = 200}) async {
    final parts = (cursor ?? '').split('|');
    final afterStart = parts.isNotEmpty && parts[0].isNotEmpty ? parts[0] : '';
    final afterId = parts.length > 1 ? parts[1] : '';
    final oldest = afterStart.isEmpty ? '2000-01-01' : afterStart.substring(0, 10);
    final now = DateTime.now().add(const Duration(days: 1));
    final newest = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    // The list is read once a pull, not once a page: a full history is thousands of activities.
    final fresh = _list != null && _listAt != null && DateTime.now().difference(_listAt!) < const Duration(minutes: 10);
    final list = fresh
        ? _list!
        : ((jsonDecode(utf8.decode(await _get('/athlete/$_athlete/activities?oldest=$oldest&newest=$newest'))) as List)
            .map((a) => Map<String, dynamic>.from(a as Map))
            .where((a) => a['start_date'] != null)
            .toList()
          ..sort((a, b) {
            final c = '${a['start_date']}'.compareTo('${b['start_date']}');
            return c != 0 ? c : '${a['id']}'.compareTo('${b['id']}');
          }));
    if (!fresh) {
      _list = list;
      _listAt = DateTime.now();
    }
    final pending = list.where((a) {
      final c = '${a['start_date']}'.compareTo(afterStart);
      return c > 0 || (c == 0 && '${a['id']}'.compareTo(afterId) > 0);
    }).toList();
    final pageSize = limit.clamp(1, 10);
    final page = pending.take(pageSize).toList();

    final dir = Directory('${(await getTemporaryDirectory()).path}/intervals-icu');
    await dir.create(recursive: true);
    final records = <ProviderRecord>[];
    for (final a in page) {
      final id = '${a['id']}';
      Uint8List? bytes;
      try {
        bytes = await _get('/activity/$id/file');
        if (bytes.length > 2 && bytes[0] == 0x1f && bytes[1] == 0x8b) bytes = Uint8List.fromList(gzip.decode(bytes));
      } on HttpException {
        bytes = null; // an activity with no original file, such as one entered by hand
      }
      final files = <Map<String, dynamic>>[];
      Map<String, dynamic>? summary;
      String? device;
      String? model;
      if (bytes != null) {
        final f = File('${dir.path}/$id.fit');
        await f.writeAsBytes(bytes, flush: true);
        _cached['activity/$id'] = f;
        files.add({'name': '$id.fit', 'type': 'application/vnd.ant.fit', 'size': bytes.length, 'sha256': sha256.convert(bytes).toString()});
        try {
          final fit = readFit(bytes);
          device = _device(fit);
          final name = fit.productName ?? (fit.product == null ? null : '${fit.product}');
          if (name != null) model = fit.manufacturer == 23 ? 'suunto:$name' : 'fit:${fit.manufacturer ?? '?'}:$name';
          summary = {
            'sport': fit.sport ?? 0,
            'subSport': fit.subSport ?? 0,
            'sourceSport': 'intervals.icu:${a['type'] ?? '?'}',
            if (fit.startedAt != null) 'startedAt': fit.startedAt!.toIso8601String(),
            if (fit.timerS != null) 'durationS': fit.timerS,
            if (fit.elapsedS != null) 'elapsedS': fit.elapsedS,
            if (fit.distanceM != null) 'distanceM': fit.distanceM,
            if (fit.hrAvg != null) 'hrAvgBpm': fit.hrAvg,
            if (fit.hrMax != null) 'hrMaxBpm': fit.hrMax,
            if (fit.kcal != null) 'energyKcal': fit.kcal,
            if (fit.ascentM != null) 'ascentM': fit.ascentM,
            if (fit.descentM != null) 'descentM': fit.descentM,
          };
        } on Object {
          summary = null; // archived all the same; its summary waits for a reader that understands it
        }
      }
      records.add(ProviderRecord({
        'id': 'activity/$id',
        'revision': files.isEmpty ? 'no-file' : files.first['sha256'],
        'kind': 'session',
        'at': summary?['startedAt'] ?? a['start_date'],
        'device': device,
        'model': model,
        'files': files,
        'summary': summary,
      }));
    }
    final last = page.isEmpty ? null : page.last;
    if (pending.length <= page.length) _list = null;
    return ChangePage(
      records: records,
      cursor: last == null ? (cursor ?? '') : '${last['start_date']}|${last['id']}',
      more: pending.length > page.length,
    );
  }

  @override
  Future<void> copyFile(ProviderRecord record, RecordFile file, File dest) async {
    final cached = _cached[record.id];
    if (cached == null || !await cached.exists()) throw StateError('${file.name} is no longer at hand');
    await dest.parent.create(recursive: true);
    await cached.copy(dest.path);
  }

  @override
  Future<void> openSync() async {}
}
