// Steps: each day's steps, as the providers' daily records give them, newest first. A plain stand-in: steps are
// not specified.
import 'package:flutter/material.dart';

import '../providers/host.dart';
import '../ui.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String fmtDate(String iso) {
  final d = DateTime.tryParse(iso);
  return d == null ? iso : '${d.day} ${_months[d.month - 1]} ${d.year}';
}

String fmtSteps(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

/// The latest day's steps, for home.
String? lastSteps() {
  final days = host.stepsByDay();
  if (days.isEmpty) return null;
  final last = (days.keys.toList()..sort()).last;
  return fmtSteps(days[last]!);
}

class StepsScreen extends StatelessWidget {
  const StepsScreen({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: host,
        builder: (context, _) {
          final days = host.stepsByDay();
          final keys = days.keys.toList()..sort((a, b) => b.compareTo(a));
          return Screen(
            title: 'Steps',
            status: keys.isEmpty ? 'None yet' : '${keys.length} days · ${fmtDate(keys.last)} to ${fmtDate(keys.first)}',
            children: [
              const Para('The watch keeps about a week of steps. A day not synced within that week is not here.'),
              for (final d in keys) Entry(fmtDate(d), trailing: '${fmtSteps(days[d]!)} steps', glyph: ''),
            ],
          );
        },
      );
}
