// Auburn's provider contract, version 1: what any data provider gives Auburn, installed beside it or built in.
// Described in PROVIDERS.md. Nothing in this file knows any provider.
import 'dart:io';

const contractVersion = 1;

/// A value a built-in provider needs from the user, such as an account id. A secret is never exported.
class ProviderSetting {
  const ProviderSetting(this.key, this.label, {this.secret = false});
  final String key;
  final String label;
  final bool secret;
}

class ProviderDescriptor {
  ProviderDescriptor({required this.contract, required this.id, required this.name, this.version, this.kinds = const [], this.canSync = false, this.settings = const [], this.summaryVersion = 1});
  final int contract;
  final String id;
  final String name;
  final String? version;
  final List<String> kinds;
  final bool canSync;

  /// Rises whenever the provider learns to summarise more; Auburn then asks it for everything again.
  final int summaryVersion;
  final List<ProviderSetting> settings;

  static ProviderDescriptor fromJson(Map<String, dynamic> j) => ProviderDescriptor(
        contract: (j['contract'] as num?)?.toInt() ?? 0,
        id: '${j['id']}',
        name: '${j['name'] ?? j['id']}',
        version: j['version'] as String?,
        kinds: [...?(j['kinds'] as List?)?.map((k) => '$k')],
        canSync: j['sync'] == true,
        summaryVersion: (j['summaryVersion'] as num?)?.toInt() ?? 1,
      );
}

class RecordFile {
  RecordFile({required this.name, this.type, this.size, this.sha256});
  final String name;
  final String? type;
  final int? size;
  final String? sha256;

  static RecordFile fromJson(Map<String, dynamic> j) =>
      RecordFile(name: '${j['name']}', type: j['type'] as String?, size: (j['size'] as num?)?.toInt(), sha256: j['sha256'] as String?);
  Map<String, dynamic> toJson() => {'name': name, 'type': type, 'size': size, 'sha256': sha256};
}

/// One record a provider serves. Unknown fields are kept in [json], so nothing a newer provider sends is lost.
class ProviderRecord {
  ProviderRecord(this.json);
  final Map<String, dynamic> json;

  String get id => '${json['id']}';
  String get revision => '${json['revision'] ?? ''}';
  String get kind => '${json['kind'] ?? 'other'}';
  DateTime? get at => DateTime.tryParse('${json['at'] ?? ''}');
  String? get device => json['device'] as String?;
  String? get model => json['model'] as String?;
  List<RecordFile> get files => [for (final f in (json['files'] as List? ?? [])) RecordFile.fromJson(Map<String, dynamic>.from(f as Map))];
  Map<String, dynamic>? get summary => json['summary'] is Map ? Map<String, dynamic>.from(json['summary'] as Map) : null;
}

class ChangePage {
  ChangePage({required this.records, required this.cursor, required this.more});
  final List<ProviderRecord> records;
  final String cursor;
  final bool more;

  static ChangePage fromJson(Map<String, dynamic> j) => ChangePage(
        records: [for (final r in (j['records'] as List? ?? [])) ProviderRecord(Map<String, dynamic>.from(r as Map))],
        cursor: '${j['cursor'] ?? ''}',
        more: j['more'] == true,
      );
}

/// What Auburn asks of every provider. An installed provider answers through the Android bridge; a built-in one
/// is a Dart object. The host treats both alike.
abstract interface class Provider {
  /// Stable across launches: an installed provider's package, a built-in provider's own id.
  String get key;
  bool get builtIn;
  Future<ProviderDescriptor> describe();
  Future<ChangePage> changes(String? cursor, {int limit = 200});
  Future<void> copyFile(ProviderRecord record, RecordFile file, File dest);

  /// Opens the provider's own screen to fetch new data; only when its descriptor says it can.
  Future<void> openSync();

  /// The values of the descriptor's settings, as the user entered them.
  void configure(Map<String, String> settings);
}
