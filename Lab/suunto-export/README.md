# What Suunto's account export holds — probe

Throwaway code. The question, pass condition, and verdict live in [`Lab/Log.md`](../Log.md).

`summarise.py` reads an unzipped export from the Suunto app (Account → Settings → Account settings → Export data)
and prints counts and dates only: files by folder and format, the watch, every workout's sport and date range, and
daily activity's coverage. The export is personal data and is never committed.

```
pip install garmin-fit-sdk
python3 summarise.py <unzipped export>
```
