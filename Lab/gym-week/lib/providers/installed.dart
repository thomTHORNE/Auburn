// Providers installed beside Auburn, found and read through the Android bridge (MainActivity.kt).
// Any app that declares the contract's provider is found; nothing here knows which.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'contract.dart';

const _channel = MethodChannel('auburn/providers');

Future<List<Provider>> discoverInstalled() async {
  if (!Platform.isAndroid) return [];
  final found = await _channel.invokeListMethod<Map>('discover') ?? [];
  return [
    for (final f in found)
      InstalledProvider(authority: '${f['authority']}', package: '${f['package']}', label: '${f['label']}', hasSync: f['hasSync'] == true),
  ];
}

class InstalledProvider implements Provider {
  InstalledProvider({required this.authority, required this.package, required this.label, required this.hasSync});
  final String authority;
  final String package;
  final String label;
  final bool hasSync;

  @override
  String get key => package;
  @override
  bool get builtIn => false;

  Future<Map<String, dynamic>> _call(String method, {String? arg, int? limit}) async {
    final raw = await _channel.invokeMethod<String>('call', {'authority': authority, 'method': method, 'arg': arg, 'limit': limit});
    if (raw == null) throw StateError('$label gave no answer to $method');
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  @override
  Future<ProviderDescriptor> describe() async => ProviderDescriptor.fromJson(await _call('describe'));

  @override
  Future<ChangePage> changes(String? cursor, {int limit = 200}) async => ChangePage.fromJson(await _call('changes', arg: cursor, limit: limit));

  @override
  Future<void> copyFile(ProviderRecord record, RecordFile file, File dest) async {
    final uri = 'content://$authority/file/${Uri.encodeComponent(record.id)}/${Uri.encodeComponent(file.name)}';
    await _channel.invokeMethod('copy', {'uri': uri, 'dest': dest.path});
  }

  @override
  Future<void> openSync() => _channel.invokeMethod('openSync', {'package': package});

  @override
  void configure(Map<String, String> settings) {}
}
