# Auburn's provider contract, version 1

Throwaway, for the spike "Providers, starting with the watch" in [`Lab/Log.md`](../Log.md). A provider is anything
that gives Auburn records: an app installed beside it, or code built into it. Auburn owns this contract; a provider
implements it. Auburn knows no provider by name except in its list of built-in providers (`lib/providers/builtin.dart`).

## Records

A provider serves records. Every record has the same envelope:

| Field | Meaning |
|---|---|
| `id` | Unique within the provider and stable: the same thing always has the same id. |
| `revision` | Changes whenever the record's content changes. A new revision replaces the old one. |
| `kind` | What it is. Auburn archives every kind, read or not. |
| `at` | When it happened, ISO 8601 in UTC, or null. |
| `device` | The recording device as `<maker>:<serial>`, or null. |
| `model` | The recording device's model as `<maker>:<model>`, or null. A maker's name at the front of the model is ignored, so `suunto:Race S` and `suunto:Suunto Race S` are one model. |
| `files` | The record's raw files, each `{name, type, size, sha256}`. They travel untouched. |
| `summary` | Typed fields, for the kinds Auburn reads. Null otherwise. |

Kinds named so far: `session`, `daily`, `sleep`, `recovery`, `device`, `settings`, `route`, `place`,
`watch-config`, `system-events`, `sync-report`, `other`. A kind Auburn does not know is archived all the same.

### A session's summary

| Field | Unit |
|---|---|
| `sport`, `subSport` | FIT profile numbers (sport 1 running, 17 hiking; sub-sport 1 treadmill) |
| `sourceSport` | The provider's own name for it, for reading only |
| `startedAt` | ISO 8601, UTC |
| `durationS`, `elapsedS`, `pausedS` | seconds; `durationS` is timer time |
| `distanceM`, `ascentM`, `descentM` | metres |
| `hrAvgBpm`, `hrMaxBpm` | beats per minute |
| `energyKcal` | kilocalories |
| `feeling` | 1–5 |

Every field but `sport` and `subSport` may be absent. Unknown fields are kept.

### A daily record's summary

`{"slots": [{at, localDate, steps}]}`: one slot per period the device recorded, `at` its UTC start, `localDate` the
day it fell on in the device's own time, `steps` the steps in it. Auburn adds steps up by `localDate`, and counts a
slot served twice, for the same device and `at`, once.

### Summaries learned later

A provider's descriptor carries `summaryVersion`, 1 if absent. When it rises, Auburn asks that provider for
everything again from no cursor. The provider serves again every record whose summary changed, with the same
revision when its files have not changed; Auburn takes the new summary and copies no file. This is how records
served before a kind was understood gain what is learned later.

## Asking for what is new

`changes(cursor)` returns `{records, cursor, more}`: the records changed since the cursor, oldest change first. The
cursor is the provider's own and opaque to Auburn; Auburn stores it per provider and starts with none. `more` says
another page is waiting. Nothing is ever withdrawn: a record no longer at the provider stays in Auburn's archive.

`describe()` returns `{contract, id, name, version, kinds, sync, summaryVersion}`. `sync` says the provider has a screen that fetches
new data.

## An installed provider (Android)

- Declares an exported `ContentProvider` with an intent filter for the action `app.auburn.provider.DATA`, guarded by
  `android:readPermission="app.auburn.permission.READ_PROVIDERS"`.
- Answers `call("describe")` and `call("changes", cursor, {limit})` with a Bundle whose `json` string is the answer.
  The framework does not check permissions on `call()`, so the provider checks the caller holds the permission.
- Serves each file at `content://<authority>/file/<record id>/<file name>`, both URL-encoded as single segments,
  through `openFile`. Pages carry no file contents, so they stay far under Android's transaction buffer.
- May declare an activity with an intent filter for `app.auburn.provider.SYNC`. Auburn opens it, and pulls when the
  user comes back.

The permission is defined by Auburn at signature level: only Auburn holds it, so no other app can read what a provider
serves, and Android asks nothing. Auburn's own consent is the Providers screen: every provider found starts off.

## A built-in provider

Implements `Provider` in `lib/providers/contract.dart`: the same `describe`, `changes` and files, as a Dart object.
It may name settings (`ProviderSetting`), which Auburn asks the user for and keeps out of exports when secret.

## What Auburn does with them

- **Archive.** Every record, every revision, every file, under `archive/` in the app's documents, each file checked
  against its `sha256` and `size`. `archive/index.json` lists them.
- **Activities.** A session whose FIT sport is a run, a treadmill session or a hike becomes an activity. A session of
  the same kind starting within two seconds of an existing activity, from the same device, is the same workout: the
  activity gains the provider as a source. Where both name a `device`, the devices decide; where either names none,
  the `model`s must match. Activities are made again from the archive after every pull and every forget, so a rule
  or a field learned later reaches everything pulled before.
