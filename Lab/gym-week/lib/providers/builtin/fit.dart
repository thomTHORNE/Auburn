// A small FIT reader for the intervals.icu provider: the file id and the first session, nothing else.
// Every message and field it does not know is skipped by its declared size, so a sport newer than any profile
// cannot stop it (fit_tool 1.0.5 threw on one; Lab: Suunto via intervals.icu).
import 'dart:typed_data';

class FitSummary {
  int? manufacturer;
  int? product;
  String? productName;
  int? serial;
  DateTime? created;
  int? sport;
  int? subSport;
  DateTime? startedAt;
  double? elapsedS;
  double? timerS;
  double? distanceM;
  int? hrAvg;
  int? hrMax;
  int? kcal;
  int? ascentM;
  int? descentM;
}

final _fitEpoch = DateTime.utc(1989, 12, 31);

class _Def {
  _Def(this.global, this.bigEndian, this.fields, this.devBytes);
  final int global;
  final bool bigEndian;
  final List<(int, int, int)> fields; // number, size, base type
  final int devBytes;
}

FitSummary readFit(Uint8List b) {
  final out = FitSummary();
  if (b.length < 12) throw const FormatException('Too short for a FIT file');
  final headerSize = b[0];
  final data = ByteData.sublistView(b);
  final dataSize = data.getUint32(4, Endian.little);
  if (String.fromCharCodes(b.sublist(8, 12)) != '.FIT') throw const FormatException('Not a FIT file');
  var p = headerSize;
  final end = (headerSize + dataSize).clamp(0, b.length);
  final defs = <int, _Def>{};
  var sessionSeen = false;

  int? uint(int at, int size, bool big) {
    final e = big ? Endian.big : Endian.little;
    switch (size) {
      case 1:
        return data.getUint8(at);
      case 2:
        return data.getUint16(at, e);
      case 4:
        return data.getUint32(at, e);
    }
    return null;
  }

  while (p < end) {
    final h = b[p++];
    if (h & 0x80 != 0) {
      // Compressed timestamp header: a data message of local type in bits 5–6.
      final def = defs[(h >> 5) & 0x3];
      if (def == null) throw const FormatException('Data before its definition');
      p += def.fields.fold<int>(0, (s, f) => s + f.$2) + def.devBytes;
      continue;
    }
    final local = h & 0x0F;
    if (h & 0x40 != 0) {
      final dev = h & 0x20 != 0;
      final big = b[p + 1] == 1;
      final global = uint(p + 2, 2, big)!;
      final n = b[p + 4];
      p += 5;
      final fields = <(int, int, int)>[];
      for (var i = 0; i < n; i++) {
        fields.add((b[p], b[p + 1], b[p + 2]));
        p += 3;
      }
      var devBytes = 0;
      if (dev) {
        final m = b[p++];
        for (var i = 0; i < m; i++) {
          devBytes += b[p + 1];
          p += 3;
        }
      }
      defs[local] = _Def(global, big, fields, devBytes);
      continue;
    }
    final def = defs[local];
    if (def == null) throw const FormatException('Data before its definition');
    final read = def.global == 0 || (def.global == 18 && !sessionSeen);
    for (final (num, size, _) in def.fields) {
      if (read && def.global == 0 && num == 8) {
        // product_name, a string: up to its first NUL.
        final bytes = b.sublist(p, p + size);
        final n = bytes.indexOf(0);
        out.productName = String.fromCharCodes(n < 0 ? bytes : bytes.sublist(0, n)).trim();
      } else if (read) {
        final v = uint(p, size, def.bigEndian);
        if (def.global == 0) _fileId(out, num, v, size);
        if (def.global == 18) _session(out, num, v, size);
      }
      p += size;
    }
    if (def.global == 18) sessionSeen = true;
    p += def.devBytes;
  }
  return out;
}

bool _valid(int? v, int size) => v != null && v != (size == 1 ? 0xFF : size == 2 ? 0xFFFF : 0xFFFFFFFF);

void _fileId(FitSummary o, int num, int? v, int size) {
  switch (num) {
    case 1:
      if (_valid(v, size)) o.manufacturer = v;
    case 2:
      if (_valid(v, size)) o.product = v;
    case 3:
      if (v != null && v != 0) o.serial = v; // uint32z: zero is invalid
    case 4:
      if (_valid(v, size)) o.created = _fitEpoch.add(Duration(seconds: v!));
  }
}

void _session(FitSummary o, int num, int? v, int size) {
  if (!_valid(v, size)) return;
  final x = v!;
  switch (num) {
    case 2:
      o.startedAt = _fitEpoch.add(Duration(seconds: x));
    case 5:
      o.sport = x;
    case 6:
      o.subSport = x;
    case 7:
      o.elapsedS = x / 1000;
    case 8:
      o.timerS = x / 1000;
    case 9:
      o.distanceM = x / 100;
    case 11:
      o.kcal = x;
    case 16:
      o.hrAvg = x;
    case 17:
      o.hrMax = x;
    case 22:
      o.ascentM = x;
    case 23:
      o.descentM = x;
  }
}
