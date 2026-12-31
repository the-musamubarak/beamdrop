import 'package:flutter/material.dart';
import 'package:localsend_app/config/brand.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/widget/responsive_list_view.dart';

/// Keep in sync with PRIVACY.md, which is the version to publish for the store listing.
const _sections = [
  (
    'Your files',
    '${Brand.appName} sends files and messages directly between devices on your local network. They are not uploaded to us, and '
        'we cannot see them.',
  ),
  (
    'Encryption',
    'Transfers between two devices with the app are encrypted, unless you turn encryption off in the settings. Transfers'
        ' with a web browser, through the QR code or link, are not encrypted by default, so only use them on a network you '
        'trust.',
  ),
  (
    'What nearby devices can see',
    'While the app is open, devices on the same network can see your device name, device model and type, network '
        'address, and an identifier used to recognise your device.',
  ),
  (
    'What we collect',
    'Nothing. We run no analytics, advertising or tracking in this app. Settings, favorites and transfer history are '
        'stored on your device only, and are left out of Android backups. To delete them, clear the data of the app or '
        'uninstall it.',
  ),
  (
    'Photos, files and installed apps',
    'The app reads photos, videos and files so that you can choose which ones to send. It reads the list of installed '
        'apps only to show it to you when you choose to send an app. This list never leaves your device.',
  ),
  (
    'Donations',
    'Donations are optional and are processed by the app store. We do not receive your payment details.',
  ),
  (
    'Children',
    'The app does not collect data from anyone, including children.',
  ),
  (
    'Changes and contact',
    'If this policy changes, the new version is published here. For questions, use the contact details on our website, '
        'or open an issue at https://github.com/the-musamubarak/beamdrop/issues.',
  ),
];

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(t.settingsTab.other.privacyPolicy)),
      body: ResponsiveListView(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
        children: [
          for (final (title, text) in _sections) ...[
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(text),
            const SizedBox(height: 20),
          ],
          const Text('${Brand.publisher}\n${Brand.homepage}'),
        ],
      ),
    );
  }
}
