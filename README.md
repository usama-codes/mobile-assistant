# Mobile Assistant

A Flutter assistant for Android: chat, tasks, expenses, documents and memory, stored on your phone, with a model that can run on the device.

## What it does

- Chat by text or voice, with replies read aloud
- Creates tasks, calendar events, expenses and notes from what you say
- Reads text from photos (OCR) and from PDF files
- Encrypted vault and long-term memory
- Biometric app lock and encrypted backups
- English and Urdu

## Where your data goes

Your data is stored on the phone. How replies are generated depends on the mode you choose:

| Mode | What leaves the phone |
| --- | --- |
| On-device (Gemma, about 1.35 GB download) | Nothing |
| Cloud or hybrid (your own Gemini API key) | Messages, and the context sent with them, go to Google. That includes the text of a saved document when you ask about it. |

Google's free tier may use what you send to improve its products. Use on-device mode for anything sensitive.

## Cost

Free. The app has no server and no subscription. Cloud replies use a key you create for free in [Google AI Studio](https://aistudio.google.com/apikey), within Google's free limits.

## Build

Needs Flutter (stable) and JDK 17.

```sh
flutter pub get
flutter test
flutter build apk --release --target-platform android-arm64
```

To sign a release, create `android/key.properties` (never commit it):

```properties
storeFile=/absolute/path/to/release.jks
storePassword=...
keyAlias=...
keyPassword=...
```

Without it the build is signed with the debug key.
