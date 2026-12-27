# Frontend Tests

Flutter unit and widget tests live in `frontend/test/`:
- `phone_validator_test.dart`: Validates phone format checks and `CallingService` URI builders (`tel:`, `sip:`).
- `app_smoke_test.dart`: Tests navigation across Dashboard, Contacts, Call History, Settings, adding a contact, verifying the Call button, and the optional passcode gate.

Run from `frontend/`:
```bash
flutter test
```
