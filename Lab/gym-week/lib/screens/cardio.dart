// Cardio: the runs, treadmill sessions and hikes the providers gave, newest first, each with the providers that
// served it. A plain stand-in: the cardio screen is not specified.
import 'package:flutter/material.dart';

import '../logic.dart';
import '../model.dart';
import '../providers/host.dart';
import '../ui.dart';
import 'providers.dart';

const _kindLabels = {ActivityKind.run: 'Run', ActivityKind.treadmill: 'Treadmill', ActivityKind.hike: 'Hike'};

String fmtDuration(double s) {
  final t = s.round();
  final h = t ~/ 3600, m = (t % 3600) ~/ 60, sec = t % 60;
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}' : '$m:${sec.toString().padLeft(2, '0')}';
}

class CardioScreen extends StatelessWidget {
  const CardioScreen({super.key});

  @override
  Widget build(BuildContext context) => Live((context) {
        final list = [...store.activities]..sort((a, b) => b.startedAt.compareTo(a.startedAt));
        final names = {for (final e in host.descriptors.entries) e.key: e.value.name};
        final archived = host.archiveByKind();
        final unverified = host.archive.values.where((r) => !r.verified).length;
        return Screen(
          title: 'Cardio',
          status: '${list.length} activities · ${host.archive.length} records archived${unverified == 0 ? '' : ' · $unverified not matching'}',
          children: [
            Entry('Providers', sub: 'Where activities come from', onTap: () => push(context, const ProvidersScreen())),
            if (list.isEmpty) const Para('Nothing yet. Turn a provider on and pull from it.'),
            for (final a in list)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(border: Border(bottom: BorderSide(color: lineSupporting, width: 2))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${_kindLabels[a.kind]} · ${fmtDay(a.startedAt.toLocal())} ${fmtTime(a.startedAt.toLocal())}'.toUpperCase(), style: ts(14, spacing: 1.6)),
                  Text(
                    '${a.distanceKm.toStringAsFixed(2)} km · ${fmtDuration(a.durationS)}${a.averageHeartRate == null ? '' : ' · ${a.averageHeartRate} bpm avg'}'.toUpperCase(),
                    style: ts(11.5, color: secondaryC),
                  ),
                  const SizedBox(height: 4),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final s in a.sources) Tag(names[s.split('|').first] ?? s.split('|').first),
                    if (a.device != null) Tag(a.device!),
                    if (a.model != null) Tag(a.model!),
                  ]),
                ]),
              ),
            if (archived.isNotEmpty) ...[
              const Label('Archived, every kind'),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final e in (archived.entries.toList()..sort((a, b) => b.value.$1.compareTo(a.value.$1))))
                  Tag('${e.value.$1} ${e.key} · ${kb(e.value.$2)}'),
              ]),
            ],
          ],
        );
      });
}
