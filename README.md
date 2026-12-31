# BeamDrop

Share files and messages with nearby devices over your local network, with no internet connection or account needed.
BeamDrop works with devices that run [LocalSend](https://github.com/localsend/localsend).

![Receive and send screens](docs/screens.png)

BeamDrop is a modified version of LocalSend by Tien Nam Do and its contributors.
It is not affiliated with or endorsed by the LocalSend project. See [NOTICE](NOTICE).

## Status

Early development. Only the Android app has been rebranded and built so far, and it is not on Google Play yet.
Files for the other platforms still carry LocalSend's name and identifiers.

## Build for Android

You need Flutter 3.41.9, the Android SDK and [Rust](https://rustup.rs). From the `app` directory:

```bash
flutter pub get
```

```bash
flutter build apk --debug
```

Release builds need your own signing key, configured in `app/android/key.properties`. Never commit that file or the key.

## Privacy

See [PRIVACY.md](PRIVACY.md).

## License

[Apache License 2.0](LICENSE)
