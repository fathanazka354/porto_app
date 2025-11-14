# Android Signing Configuration

## Package Information
- **Package Name**: `com.portofolio.my`
- **App Label**: `Porto App`
- **Application ID**: `com.portofolio.my`

## Signing Configuration
- **Keystore**: `/Users/fathanazka/Projects/afresto-orangtua-app/cert/cert.jks`
- **Key Alias**: `Afresto`
- **Certificate CN**: `Afresto System Indonesia`
- **Signature Algorithm**: SHA256withRSA (2048-bit key)
- **Valid From**: June 25, 2022 6:28 PM
- **Valid Until**: June 19, 2047 6:28 PM

## Build Results
- ✅ **Debug APK**: `build/app/outputs/flutter-apk/app-debug.apk`
- ✅ **Release APK**: `build/app/outputs/flutter-apk/app-release.apk` (22.8MB)
- ✅ **App Bundle**: `build/app/outputs/bundle/release/app-release.aab` (42.3MB)

## Verification Status
- ✅ **APK Signature**: Valid and verified
- ⚠️ **Certificate Chain**: Self-signed certificate (normal untuk development)
- ⚠️ **Timestamp**: No timestamp (certificate valid until 2047)

## Build Commands
```bash
# Debug build
flutter build apk --debug

# Release build (signed)
flutter build apk --release

# App Bundle for Google Play Store
flutter build appbundle --release
```

## Notes
- Certificate is self-signed (normal untuk development/internal distribution)
- For Google Play Store upload, gunakan app bundle (.aab file)
- Certificate valid hingga 2047, plenty of time untuk development
