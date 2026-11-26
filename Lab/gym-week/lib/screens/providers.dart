// Providers: every data provider found, installed beside Auburn or built in. Each stays off until it is turned
// on here; one that is on can be synced, where it says it can, and pulled. Names come from the providers.
import 'package:flutter/material.dart';

import '../providers/host.dart';
import '../ui.dart';

String kb(int bytes) => bytes >= 1024 * 1024 ? '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB' : '${(bytes / 1024).ceil()} KB';

class ProvidersScreen extends StatefulWidget {
  const ProvidersScreen({super.key});
  @override
  State<ProvidersScreen> createState() => _ProvidersState();
}

class _ProvidersState extends State<ProvidersScreen> {
  bool _looking = true;

  @override
  void initState() {
    super.initState();
    host.refresh().whenComplete(() {
      if (mounted) setState(() => _looking = false);
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: host,
        builder: (context, _) => Screen(
          title: 'Providers',
          status: _looking ? 'Looking for providers' : '${host.providers.length} found · ${host.states.values.where((s) => s.enabled).length} on',
          children: [
            if (host.problems['_discover'] != null) Para(host.problems['_discover']!, apart: true),
            for (final p in host.providers) _ProviderCard(p.key, builtIn: p.builtIn),
            const SizedBox(height: 8),
            Para('A provider installed later appears here the next time this screen opens.'),
          ],
        ),
      );
}

class _ProviderCard extends StatelessWidget {
  const _ProviderCard(this.keyName, {required this.builtIn});
  final String keyName;
  final bool builtIn;

  @override
  Widget build(BuildContext context) {
    final d = host.descriptors[keyName];
    final st = host.state(keyName);
    final problem = host.problems[keyName];
    final busy = host.pulling == keyName;
    final archived = host.archiveByKind(keyName);
    final total = archived.values.fold<(int, int)>((0, 0), (a, b) => (a.$1 + b.$1, a.$2 + b.$2));
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(border: Border.all(color: st.enabled ? lineSecondary : lineSupporting, width: 3)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text((d?.name ?? keyName).toUpperCase(), style: ts(15, spacing: 2)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          Tag(builtIn ? 'Built in' : 'Installed'),
          if (d?.version != null) Tag('v${d!.version}'),
          for (final k in d?.kinds ?? const <String>[]) Tag(k, kind: TagKind.value),
        ]),
        if (problem != null) Para(problem, apart: true),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: KeyButton(st.enabled ? 'On' : 'Off', on: st.enabled, onTap: d == null ? null : () => host.setEnabled(keyName, !st.enabled))),
          if (st.enabled && d?.canSync == true) ...[
            const SizedBox(width: 8),
            Expanded(child: KeyButton('Sync', onTap: busy ? null : () => host.openSync(keyName))),
          ],
          if (st.enabled) ...[
            const SizedBox(width: 8),
            Expanded(child: KeyButton(busy ? 'Pulling' : 'Pull', onTap: host.pulling != null ? null : () => host.pull(keyName))),
          ],
        ]),
        if (st.enabled)
          for (final s in d?.settings ?? const []) ...[
            Label(s.label),
            _SettingField(keyName, s.key, secret: s.secret),
          ],
        if (busy) Para(host.progress),
        if (!busy && st.lastResult != null) Para('${fmtWhen(st.lastPullAt)} · ${st.lastResult}'),
        if (total.$1 > 0) ...[
          Label('Archive · ${total.$1} records · ${kb(total.$2)}'),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final e in (archived.entries.toList()..sort((a, b) => b.value.$1.compareTo(a.value.$1))))
              Tag('${e.value.$1} ${e.key} · ${kb(e.value.$2)}'),
          ]),
        ],
      ]),
    );
  }
}

String fmtWhen(DateTime? d) => d == null ? '' : '${d.day}.${d.month}. ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

class _SettingField extends StatefulWidget {
  const _SettingField(this.provider, this.setting, {required this.secret});
  final String provider;
  final String setting;
  final bool secret;
  @override
  State<_SettingField> createState() => _SettingFieldState();
}

class _SettingFieldState extends State<_SettingField> {
  late final _c = TextEditingController(text: host.state(widget.provider).settings[widget.setting] ?? '');
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Field(
        controller: _c,
        hint: widget.secret ? 'Kept on this phone, never exported' : null,
        onChanged: (v) => host.setSetting(widget.provider, widget.setting, v),
      );
}
