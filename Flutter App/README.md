# CrickSense mobile app (Flutter)

```bash
flutter create --project-name cricksense --org com.cricksense --platforms android .
# copy the two files from android_config/ into android/ (see the main README, section 8)
flutter pub get
flutter analyze && flutter test
flutter run                                                  # emulator -> http://10.0.2.2:8000
flutter run --dart-define=API_BASE_URL=http://<pc-ip>:8000   # real phone
```

The backend must be running first. See the main [README](../README.md) for details.

**Status:** this code has not yet been compiled. Run `flutter analyze` and `flutter test` first, and report any errors so they can be fixed.
