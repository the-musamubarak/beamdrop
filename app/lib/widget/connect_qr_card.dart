import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/util/native/platform_check.dart';
import 'package:localsend_app/util/ui/snackbar.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';

/// Shows how to open this device's web page on another phone: a QR code, the link and the steps.
class ConnectQrCard extends StatelessWidget {
  /// The address of this device, or null if it is not connected to a network.
  final String? address;
  final int port;
  final bool https;
  final String? pin;

  /// Whether the other phone downloads files (true) or uploads them (false).
  final bool sendMode;

  const ConnectQrCard({
    required this.address,
    required this.port,
    required this.https,
    required this.pin,
    required this.sendMode,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final address = this.address;
    if (address == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Column(
            children: [
              const Icon(Icons.wifi_off, size: 48),
              const SizedBox(height: 15),
              Text(t.connectPage.noNetwork, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }

    final url = '${https ? 'https' : 'http'}://$address:$port';
    final pin = this.pin;
    final steps = [
      t.connectPage.stepNetwork,
      t.connectPage.stepScan,
      sendMode ? t.connectPage.stepSend : t.connectPage.stepReceive,
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Always dark on white, some cameras do not read inverted codes.
            Container(
              width: 240,
              height: 240,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: PrettyQrView.data(
                errorCorrectLevel: QrErrorCorrectLevel.M,
                data: pin == null ? url : '$url/?pin=${Uri.encodeQueryComponent(pin)}',
                decoration: const PrettyQrDecoration(shape: PrettyQrSmoothSymbol(roundFactor: 0, color: Colors.black)),
              ),
            ),
            const SizedBox(height: 5),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: url));
                if (context.mounted && checkPlatformIsDesktop()) {
                  context.showSnackBar(t.general.copiedToClipboard);
                }
              },
              icon: const Icon(Icons.content_copy, size: 16),
              label: Text(url),
            ),
            if (pin != null) Text(t.webSharePage.pinHint(pin: pin)),
            const SizedBox(height: 10),
            for (final (index, step) in steps.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${index + 1}.',
                      style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(step)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
