# Provider demo

Throwaway code for the spike "Providers, starting with the watch" in [`Lab/Log.md`](../Log.md).

A provider installed beside Auburn that Auburn was never built with: it serves one run and one note file through
Auburn's provider contract ([`Lab/gym-week/PROVIDERS.md`](../gym-week/PROVIDERS.md)). Installed after gym-week, it
should appear on gym-week's Providers screen, off, and deliver the run once turned on and pulled.

```
./gradlew :app:assembleDebug
```

The APK is `app/build/outputs/apk/debug/app-debug.apk`. It needs an Android SDK (`local.properties` with `sdk.dir`).
