# Desktop Platform Notes (Windows, macOS & Linux)

## Calling Behavior
Desktop platforms support three configurable calling methods in **Settings**:
1. **Telephone Link (`TEL_LINK`)** — hands `tel:<number>` off to the OS default calling app (e.g., Phone Link on Windows, FaceTime/iPhone Continuity on macOS).
2. **SIP/VoIP URI (`SIP_URI`)** — opens `<prefix><number>` (default `sip:`) in a registered SIP client such as Linphone, MicroSIP, or Zoiper.
3. **VoIP App / Manual Copy (`VOIP_APP` / `MANUAL_COPY`)** — attempts handoff or copies the validated number to the clipboard with clear feedback.

## Native Runner Setup
Run from `frontend/`:
```bash
flutter create --platforms=windows,macos,linux .
```
