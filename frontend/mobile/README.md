# Mobile Platform Notes (Android & iOS)

## Calling Behavior
- Uses the native device dialer (`tel:<number>`) via `url_launcher`.
- Never initiates automatic or multi-contact calls. Each call requires an explicit user tap (and optional confirmation dialog).

## Native Runner Setup
Run from `frontend/`:
```bash
flutter create --platforms=android,ios .
```

### Android (`android/app/src/main/AndroidManifest.xml`)
Add `<queries>` inside `<manifest>` so Android 11+ allows launching the dialer:
```xml
<queries>
    <intent>
        <action android:name="android.intent.action.DIAL" />
        <data android:scheme="tel" />
    </intent>
</queries>
```

### iOS (`ios/Runner/Info.plist`)
Add `tel` and `sip` to `LSApplicationQueriesSchemes`:
```xml
<key>LSApplicationQueriesSchemes</key>
<array>
    <string>tel</string>
    <string>sip</string>
</array>
```

## Connecting to Backend
Use your computer's LAN IP address instead of `localhost`:
```bash
flutter run --dart-define=API_BASE_URL=http://192.168.x.x:8080/api/v1
```
