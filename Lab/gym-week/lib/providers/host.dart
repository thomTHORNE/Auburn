// The provider host: finds providers, keeps which are on, pulls what is new from each, archives every record
// byte for byte, and turns the sessions Auburn reads into activities. It names no provider.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import '../model.dart';
import 'builtin.dart';
import 'contract.dart';
import 'installed.dart';

/// What Auburn keeps for one provider. Kept in its own file, outside the export, since it holds secrets.
class ProviderState {
  String? name;
  int? summaryVersion;
  bool enabled = false;
  String? cursor;
  Map<String, String> settings = {};
  String? lastResult;
  DateTime? lastPullAt;

  Map<String, dynamic> toJson() => {
        'name': name, 'summaryVersion': summaryVersion, 'enabled': enabled, 'cursor': cursor, 'settings': settings,
        'lastResult': lastResult, 'lastPullAt': lastPullAt?.toIso8601String(),
      };
  static ProviderState fromJson(Map<String, dynamic> j) => ProviderState()
    ..name = j['name'] as String?
    ..summaryVersion = (j['summaryVersion'] as num?)?.toInt()
    ..enabled = j['enabled'] == true
    ..cursor = j['cursor'] as String?
    ..settings = Map<String, String>.from(j['settings'] as Map? ?? {})
    ..lastResult = j['lastResult'] as String?
    ..lastPullAt = DateTime.tryParse('${j['lastPullAt']}');
}

/// One archived record, as the archive's index holds it.
class ArchivedRecord {
  ArchivedRecord(this.json);
  final Map<String, dynamic> json;
  String get provider => '${json['provider']}';
  String get kind => '${json['kind']}';
  int get bytes => (json['bytes'] as num?)?.toInt() ?? 0;
  bool get verified => json['verified'] == true;
}

/// FIT sport and sub-sport to the activity kinds Auburn reads (FIT profile: sport 1 running, 17 hiking;
/// sub-sport 1 treadmill). Every other session is archived and not shown.
ActivityKind? kindOf(Map<String, dynamic> summary) {
  final sport = (summary['sport'] as num?)?.toInt();
  final sub = (summary['subSport'] as num?)?.toInt();
  if (sport == 1) return sub == 1 ? ActivityKind.treadmill : ActivityKind.run;
  if (sport == 17) return ActivityKind.hike;
  return null;
}

/// The same workout from two providers is one activity: the same kind, starting no more than this far apart, from
/// the same device. Where both name a serial, the serials decide; where either names none (a FIT file may carry
/// none), the device models must match.
const sameStart = Duration(seconds: 2);

/// `maker:Model X` and `maker:Maker Model X` are one model: lower case, the maker's name dropped from the front.
String? normModel(String? m) {
  if (m == null || !m.contains(':')) return null;
  final i = m.indexOf(':');
  final maker = m.substring(0, i).toLowerCase().trim();
  var name = m.substring(i + 1).toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
  if (name.startsWith('$maker ')) name = name.substring(maker.length + 1);
  return name.isEmpty ? null : '$maker:$name';
}

bool sameDevice(String? deviceA, String? modelA, String? deviceB, String? modelB) {
  if (deviceA != null && deviceB != null) return deviceA == deviceB;
  final a = normModel(modelA), b = normModel(modelB);
  return a != null && a == b;
}

/// Adds a session to [activities], or names the provider beside the activity it already is. Returns whether a
/// new activity was made.
bool takeSession(List<Activity> activities, String providerKey, ProviderRecord r) {
  final s = r.summary;
  if (s == null) return false;
  final kind = kindOf(s);
  final start = DateTime.tryParse('${s['startedAt'] ?? ''}');
  if (kind == null || start == null) return false;
  final source = '$providerKey|${r.id}';
  final device = r.device;
  final model = r.model;
  final same = activities.where((a) => a.sources.contains(source) ||
      (a.kind == kind && a.startedAt.difference(start).abs() <= sameStart && sameDevice(a.device, a.model, device, model))).firstOrNull;
  if (same != null) {
    if (!same.sources.contains(source)) same.sources.add(source);
    same.device ??= device;
    same.model ??= model;
    return false;
  }
  activities.add(Activity(
    kind: kind,
    startedAt: start.toUtc(),
    durationS: (s['durationS'] as num?)?.toDouble() ?? 0,
    distanceKm: ((s['distanceM'] as num?)?.toDouble() ?? 0) / 1000,
    averageHeartRate: (s['hrAvgBpm'] as num?)?.toInt(),
    device: device,
    model: model,
    sources: [source],
  ));
  return true;
}

/// Every activity, made again from the archived sessions, so a rule learned later (or a record that gained its
/// model) reaches what was pulled before.
List<Activity> rebuildActivities(Iterable<ArchivedRecord> archived) {
  final out = <Activity>[];
  for (final r in archived) {
    if (r.kind == 'session') takeSession(out, r.provider, ProviderRecord(r.json));
  }
  return out;
}

class Host extends ChangeNotifier {
  List<Provider> providers = [];
  final descriptors = <String, ProviderDescriptor>{};
  final problems = <String, String>{};
  Map<String, ProviderState> states = {};
  final archive = <String, ArchivedRecord>{};
  String? pulling;
  String progress = '';
  String? _awaitingReturn;
  late Directory _dir;
  File? _stateFile;
  File? _indexFile;

  ProviderState state(String key) => states.putIfAbsent(key, ProviderState.new);

  Future<void> load() async {
    final docs = await getApplicationDocumentsDirectory();
    _dir = Directory('${docs.path}/archive');
    await _dir.create(recursive: true);
    _stateFile = File('${docs.path}/providers.json');
    _indexFile = File('${_dir.path}/index.json');
    final stateFile = _stateFile!, indexFile = _indexFile!;
    if (await stateFile.exists()) {
      final j = jsonDecode(await stateFile.readAsString()) as Map<String, dynamic>;
      states = {for (final e in j.entries) e.key: ProviderState.fromJson(Map<String, dynamic>.from(e.value as Map))};
    }
    if (await indexFile.exists()) {
      final j = jsonDecode(await indexFile.readAsString()) as Map<String, dynamic>;
      for (final e in j.entries) {
        archive[e.key] = ArchivedRecord(Map<String, dynamic>.from(e.value as Map));
      }
    }
  }

  void _saveStates() => _stateFile?.writeAsStringSync(jsonEncode(states), flush: true);
  void _saveIndex() => _indexFile?.writeAsStringSync(jsonEncode({for (final e in archive.entries) e.key: e.value.json}), flush: true);

  /// Finds every provider, installed or built in, and asks each to describe itself.
  Future<void> refresh() async {
    final found = <Provider>[...builtInProviders()];
    try {
      found.addAll(await discoverInstalled());
    } on Object catch (e) {
      problems['_discover'] = 'Could not look for installed providers: $e';
    }
    providers = found;
    for (final p in providers) {
      p.configure(state(p.key).settings);
      try {
        final d = await p.describe();
        if (d.contract != contractVersion) throw StateError('speaks contract ${d.contract}, Auburn speaks $contractVersion');
        descriptors[p.key] = d;
        problems.remove(p.key);
        final st = state(p.key)..name = d.name;
        // A provider that summarises more than when it was last pulled is asked for everything again, so what it
        // gave before gains the new summaries; files already archived are not copied again.
        if (d.summaryVersion > (st.summaryVersion ?? 1) && st.cursor != null) {
          st.cursor = null;
          st.lastResult = 'Summarises more now: the next pull asks for everything again';
        }
        st.summaryVersion = d.summaryVersion;
      } on Object catch (e) {
        problems[p.key] = '$e';
      }
    }
    _saveStates();
    notifyListeners();
  }

  /// Every provider Auburn knows of: those found now, then those that are gone but left records, activities or
  /// a cursor behind, so what they gave can still be forgotten.
  List<String> get knownKeys {
    final found = [for (final p in providers) p.key];
    final gone = <String>{
      ...states.entries.where((e) => e.value.cursor != null || e.value.lastResult != null).map((e) => e.key),
      ...archive.values.map((r) => r.provider),
      for (final a in store.activities) ...a.sources.map((s) => s.split('|').first),
    }..removeAll(found);
    return [...found, ...gone];
  }

  bool isFound(String key) => providers.any((p) => p.key == key);

  /// Removes everything a provider gave: its archived records and files, and its part in every activity. It is
  /// turned off and starts again from nothing; its settings are kept.
  Future<(int, int)> forget(String key) async {
    if (pulling != null) return (0, 0);
    final ids = [for (final e in archive.entries) if (e.value.provider == key) e.key];
    for (final id in ids) {
      archive.remove(id);
    }
    final dir = Directory('${_dir.path}/${_dirName(key)}');
    if (await dir.exists()) await dir.delete(recursive: true);
    final before = store.activities.length;
    store.activities = rebuildActivities(archive.values);
    final removed = before - store.activities.length;
    store.save();
    final st = state(key)
      ..enabled = false
      ..cursor = null
      ..lastResult = null
      ..lastPullAt = null;
    if (!isFound(key) && st.settings.isEmpty) states.remove(key);
    _saveIndex();
    _saveStates();
    notifyListeners();
    return (ids.length, removed);
  }

  void setEnabled(String key, bool on) {
    state(key).enabled = on;
    _saveStates();
    notifyListeners();
  }

  void setSetting(String key, String setting, String value) {
    state(key).settings[setting] = value;
    providers.where((p) => p.key == key).firstOrNull?.configure(state(key).settings);
    _saveStates();
    notifyListeners();
  }

  Future<void> openSync(String key) async {
    _awaitingReturn = key;
    await providers.firstWhere((p) => p.key == key).openSync();
  }

  /// Called when Auburn comes back to the front: a provider whose sync screen was opened is pulled.
  Future<void> resumed() async {
    final key = _awaitingReturn;
    _awaitingReturn = null;
    if (key != null) await pull(key);
  }

  String _dirName(String s) => sha256.convert(utf8.encode(s)).toString().substring(0, 20);

  /// Takes every page of what is new from one provider that is on.
  Future<void> pull(String key) async {
    if (pulling != null) return;
    final provider = providers.where((p) => p.key == key).firstOrNull;
    final st = state(key);
    if (provider == null || !st.enabled) return;
    pulling = key;
    progress = 'Asking for what is new';
    notifyListeners();
    var records = 0, newRecords = 0, updated = 0, files = 0, bytes = 0, mismatched = 0, activities = 0;
    final kinds = <String, int>{};
    final activitiesBefore = store.activities.length;
    try {
      while (true) {
        final page = await provider.changes(st.cursor);
        for (final r in page.records) {
          records++;
          kinds[r.kind] = (kinds[r.kind] ?? 0) + 1;
          final id = '$key|${r.id}';
          final known = archive[id];
          if (known == null || known.json['revision'] != r.revision) {
            final dest = Directory('${_dir.path}/${_dirName(key)}/${_dirName(r.id)}/${_dirName(r.revision)}');
            var recordBytes = 0;
            var verified = true;
            for (final f in r.files) {
              final out = File('${dest.path}/${f.name}');
              await provider.copyFile(r, f, out);
              final got = await sha256.bind(out.openRead()).first;
              final size = await out.length();
              if ((f.sha256 != null && got.toString() != f.sha256) || (f.size != null && size != f.size)) {
                verified = false;
                mismatched++;
              }
              recordBytes += size;
              files++;
              progress = '$records records · $files files · ${(bytes + recordBytes) ~/ 1024} KB';
              notifyListeners();
            }
            await File('${dest.path}/record.json').writeAsString(jsonEncode(r.json), flush: true);
            bytes += recordBytes;
            archive[id] = ArchivedRecord({
              ...r.json,
              'provider': key,
              'dir': dest.path.substring(_dir.path.length + 1),
              'bytes': recordBytes,
              'verified': verified,
              'archivedAt': DateTime.now().toIso8601String(),
            });
            newRecords++;
          } else if (['summary', 'model', 'device', 'at'].any((k) => jsonEncode(known.json[k]) != jsonEncode(r.json[k]))) {
            // The same files with a new summary or envelope: those are taken, the files stay as they are.
            for (final k in ['summary', 'model', 'device', 'at']) {
              known.json[k] = r.json[k];
            }
            await File('${_dir.path}/${known.json['dir']}/record.json').writeAsString(jsonEncode(r.json), flush: true);
            updated++;
          }
        }
        st.cursor = page.cursor;
        store.activities = rebuildActivities(archive.values);
        _saveIndex();
        _saveStates();
        store.save();
        progress = '$records records · $files files · ${bytes ~/ 1024} KB';
        notifyListeners();
        if (!page.more || page.records.isEmpty) break;
      }
      activities = store.activities.length - activitiesBefore;
      final kindList = (kinds.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).map((e) => '${e.value} ${e.key}').join(', ');
      st.lastResult = records == 0
          ? 'Nothing new'
          : '$records records ($kindList) · $newRecords archived, $files files, ${bytes ~/ 1024} KB'
              '${updated == 0 ? '' : ', $updated given new summaries'}'
              '${mismatched == 0 ? ', every file matched' : ', $mismatched FILES DID NOT MATCH'} · '
              '${activities > 0 ? '$activities new activities' : activities < 0 ? '${-activities} activities merged with another provider\'s' : 'no new activities'}';
    } on Object catch (e) {
      st.lastResult = 'Stopped after $records records: $e';
    } finally {
      st.lastPullAt = DateTime.now();
      pulling = null;
      progress = '';
      _saveIndex();
      _saveStates();
      notifyListeners();
    }
  }

  /// Steps per day, on the recording device's own date, from every daily record's slots. A slot served twice
  /// (by two pages or two providers, for the same device and start) counts once.
  Map<String, int> stepsByDay() {
    final seen = <String>{};
    final out = <String, int>{};
    for (final r in archive.values) {
      if (r.kind != 'daily') continue;
      final slots = (r.json['summary'] as Map?)?['slots'] as List?;
      for (final s in slots ?? const []) {
        final m = s as Map;
        if (!seen.add('${r.json['device']}|${m['at']}')) continue;
        final day = '${m['localDate']}';
        out[day] = (out[day] ?? 0) + ((m['steps'] as num?)?.toInt() ?? 0);
      }
    }
    return out;
  }

  /// The archive, kind by kind, for one provider or all.
  Map<String, (int, int)> archiveByKind([String? key]) {
    final out = <String, (int, int)>{};
    for (final r in archive.values) {
      if (key != null && r.provider != key) continue;
      final (n, b) = out[r.kind] ?? (0, 0);
      out[r.kind] = (n + 1, b + r.bytes);
    }
    return out;
  }
}

final host = Host();
