"""Lab probe: what Suunto's account export holds. Throwaway code; the question and verdict are in Lab/Log.md.

Reads an unzipped export and prints what it holds: files by folder and format, the watch it names, every workout's
FIT session by sport with its date range and whether any file carries a serial, and daily activity's coverage.
Prints counts and dates only; the export itself is personal data and is never committed.

    pip install garmin-fit-sdk
    python3 summarise.py <unzipped export>
"""
import collections
import datetime
import json
import os
import sys

from garmin_fit_sdk import Decoder, Stream


def main(root):
    by_kind = collections.Counter()
    for folder, _, files in os.walk(root):
        for f in files:
            by_kind[(os.path.relpath(folder, root), os.path.splitext(f)[1] or '(none)')] += 1
    print('Files by folder and format')
    for (folder, ext), n in sorted(by_kind.items()):
        print(f'  {folder:20} {ext:8} {n}')

    gears = os.path.join(root, 'user', 'gears.json')
    if os.path.exists(gears):
        for g in json.load(open(gears)):
            print(f"Watch: {g.get('name')} · serial {'present' if g.get('serialNumber') else 'absent'} · "
                  f"first sync {g.get('firstSyncDate')} · last sync {g.get('lastSyncDate')}")

    workouts = os.path.join(root, 'workouts')
    sports, starts, serials, errors = collections.Counter(), [], 0, 0
    for name in sorted(os.listdir(workouts)):
        if not name.endswith('.fit'):
            continue
        msgs, errs = Decoder(Stream.from_file(os.path.join(workouts, name))).read(convert_datetimes_to_dates=True)
        errors += bool(errs)
        fid = (msgs.get('file_id_mesgs') or [{}])[0]
        devs = msgs.get('device_info_mesgs') or []
        serials += bool(fid.get('serial_number') or any(d.get('serial_number') for d in devs))
        s = (msgs.get('session_mesgs') or [{}])[0]
        sports[(str(s.get('sport')), str(s.get('sub_sport')))] += 1
        if s.get('start_time'):
            starts.append(s['start_time'])
    print(f'Workouts: {sum(sports.values())} FIT files · {errors} with errors · {serials} carrying a serial')
    for (sport, sub), n in sports.most_common():
        print(f'  {sport}/{sub}: {n}')
    if starts:
        print(f'  from {min(starts):%Y-%m-%d} to {max(starts):%Y-%m-%d}')

    for kind in ('activity', 'sleep', 'recovery'):
        folder = os.path.join(root, kind)
        if not os.path.isdir(folder):
            print(f'{kind}: none')
            continue
        days, keys, slots = set(), collections.Counter(), 0
        for f in os.listdir(folder):
            for line in open(os.path.join(folder, f)):
                e = json.loads(line)
                slots += 1
                days.add(e['timestamp'][:10])
                keys.update(e.get('entryData', {}).keys())
        d = sorted(datetime.date.fromisoformat(x) for x in days)
        gaps = [(a, b) for a, b in zip(d, d[1:]) if (b - a).days > 1]
        print(f'{kind}: {slots} entries over {len(d)} days, {d[0]} to {d[-1]} · fields {dict(keys)} · '
              f'{len(gaps)} gaps: {", ".join(f"{a}..{b}" for a, b in gaps)}')


if __name__ == '__main__':
    main(sys.argv[1])
