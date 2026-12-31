import 'dart:async';

import 'package:flutter/material.dart';
import 'package:localsend_app/config/theme.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/cross_file.dart';
import 'package:localsend_app/model/state/server/web_share_state.dart';
import 'package:localsend_app/provider/local_ip_provider.dart';
import 'package:localsend_app/provider/network/server/server_provider.dart';
import 'package:localsend_app/provider/selection/selected_sending_files_provider.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:localsend_app/util/ip_helper.dart';
import 'package:localsend_app/util/native/file_picker.dart';
import 'package:localsend_app/util/native/platform_check.dart';
import 'package:localsend_app/widget/connect_qr_card.dart';
import 'package:localsend_app/widget/custom_checkbox.dart';
import 'package:localsend_app/widget/dialogs/add_file_dialog.dart';
import 'package:localsend_app/widget/dialogs/pin_dialog.dart';
import 'package:localsend_app/widget/responsive_list_view.dart';
import 'package:localsend_isolates/util/sleep.dart';
import 'package:logging/logging.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:routerino/routerino.dart';

final _logger = Logger('WebSharePage');

enum _ServerState { initializing, running, error, stopping }

/// Shares a link with web browsers, in one of two modes:
/// - send: offers [WebSharePage.files] for download.
/// - receive: serves the upload page so browsers can upload files to this device.
///   Incoming requests are not listed here because they open the receive page
///   like any other incoming request.
class WebSharePage extends StatefulWidget {
  /// The files offered for download (share via link).
  /// `null` serves the upload page instead (receive via link).
  final List<CrossFile>? files;

  const WebSharePage({this.files});

  @override
  State<WebSharePage> createState() => _WebSharePageState();
}

class _WebSharePageState extends State<WebSharePage> with Refena {
  _ServerState _stateEnum = _ServerState.initializing;
  bool _encrypted = false;
  String? _initializedError;

  /// Starts as [WebSharePage.files], then follows the send / receive switch.
  late List<CrossFile>? _files = widget.files;

  /// The address the user picked for the QR code, or null to choose automatically.
  String? _selectedIp;

  Timer? _ipTimer;

  bool get _sendMode => _files != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _init(encrypted: false);
    });

    // Turning on the hotspot does not trigger a connectivity event.
    _ipTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      ref.redux(localIpProvider).dispatchAsync(FetchLocalIpAction()); // ignore: discarded_futures
    });
  }

  @override
  void dispose() {
    _ipTimer?.cancel();
    super.dispose();
  }

  Future<void> _setSendMode(bool send, {bool pickFiles = false}) async {
    if (!send) {
      setState(() => _files = null);
      _init(encrypted: _encrypted);
      return;
    }

    if (pickFiles || ref.read(selectedSendingFilesProvider).isEmpty) {
      await AddFileDialog.open(context: context, options: FilePickerOption.getOptionsForPlatform());
    }
    final files = ref.read(selectedSendingFilesProvider);
    if (files.isEmpty || !mounted) {
      return;
    }
    setState(() => _files = files);
    _init(encrypted: _encrypted);
  }

  void _init({required bool encrypted}) async {
    final settings = ref.read(settingsProvider);
    setState(() {
      _stateEnum = _ServerState.initializing;
      _encrypted = encrypted;
      _initializedError = null;
    });
    await sleepAsync(500);
    if (!mounted) {
      // The page was closed, which has already restored the server.
      return;
    }
    try {
      final files = _files;

      // The pin of a previous web share session is kept;
      // receive mode initially uses the receive pin from settings.
      // After switching between sending and receiving, a pin that is set stays, but
      // a missing one must not remove the receive pin from settings.
      final previousWeb = ref.read(serverProvider)?.web;
      final sameMode = files == null ? previousWeb is WebShareUpload : previousWeb is WebShareDownload;
      final webPin = sameMode ? previousWeb?.pin : previousWeb?.pin ?? (files == null ? settings.receivePin : null);

      if (files != null) {
        // The auto accept setting of a previous web download state is kept.
        await ref
            .notifier(serverProvider)
            .restartServerWithWebDownload(
              alias: settings.alias,
              port: settings.port,
              https: _encrypted,
              files: files,
              pin: webPin,
            );
      } else {
        await ref
            .notifier(serverProvider)
            .restartServer(
              alias: settings.alias,
              port: settings.port,
              https: _encrypted,
              web: WebShareUpload(pin: webPin),
            );
      }
      if (!mounted) {
        await _revertServerState();
        return;
      }
      setState(() {
        _stateEnum = _ServerState.running;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _stateEnum = _ServerState.error;
          _initializedError = e.toString();
        });
      }
    }
  }

  /// Web share uses unencrypted http by default, so we need to revert to the previous state.
  Future<void> _revertServerState() async {
    await ref.notifier(serverProvider).restartServerFromSettings();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (_, _) async {
        if (_stateEnum == _ServerState.initializing || _stateEnum == _ServerState.stopping) {
          return;
        }

        setState(() {
          _stateEnum = _ServerState.stopping;
        });
        await sleepAsync(250);
        try {
          // Also needed in the error state: the failed restart already stopped the old server.
          await _revertServerState();
        } catch (e) {
          _logger.warning('Failed to restore the server', e);
        }
        await sleepAsync(250);

        if (context.mounted) {
          context.pop();
        }
      },
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(t.connectPage.title),
        ),
        body: Builder(
          builder: (context) {
            if (_stateEnum != _ServerState.running) {
              return Column(
                mainAxisSize: MainAxisSize.max,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (_stateEnum == _ServerState.initializing || _stateEnum == _ServerState.stopping) ...[
                    const CircularProgressIndicator(),
                    const SizedBox(height: 20),
                    Center(
                      child: Text(
                        _stateEnum == _ServerState.initializing ? t.webSharePage.loading : t.webSharePage.stopping,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ] else if (_initializedError != null) ...[
                    const Icon(Icons.error_outline, size: 48, color: Colors.red),
                    const SizedBox(height: 10),
                    Center(
                      child: Text(t.webSharePage.error, style: Theme.of(context).textTheme.titleLarge),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: SelectableText(_initializedError!, style: Theme.of(context).textTheme.bodyMedium),
                    ),
                  ],
                ],
              );
            }

            final serverState = context.watch(serverProvider);
            final webDownloadState = serverState?.webDownloadState;
            if (serverState == null || (_sendMode && webDownloadState == null)) {
              // the server is restarting (e.g. because the pin changed)
              return const Center(child: CircularProgressIndicator());
            }
            final networkState = context.watch(localIpProvider);
            final settings = context.watch(settingsProvider);
            final pin = serverState.web?.pin;
            final address = networkState.localIps.contains(_selectedIp)
                ? _selectedIp
                : IpHelper.pickShareAddress(networkState.localIps, isPhone: checkPlatform([TargetPlatform.android, TargetPlatform.iOS]));

            return ResponsiveListView(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
              children: [
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(value: false, icon: const Icon(Icons.download), label: Text(t.connectPage.receive)),
                    ButtonSegment(value: true, icon: const Icon(Icons.upload), label: Text(t.connectPage.send)),
                  ],
                  selected: {_sendMode},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) async => _setSendMode(selection.first),
                ),
                const SizedBox(height: 15),
                if (_files case final files?) ...[
                  Row(
                    children: [
                      Expanded(child: Text(t.sendTab.selection.files(files: files.length))),
                      TextButton(
                        onPressed: () async => _setSendMode(true, pickFiles: true),
                        child: Text(t.connectPage.addFiles),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                ],
                ConnectQrCard(
                  address: address,
                  port: serverState.port,
                  https: _encrypted,
                  pin: pin,
                  sendMode: _sendMode,
                ),
                if (address != null && networkState.localIps.length > 1) ...[
                  const SizedBox(height: 15),
                  Text(t.connectPage.otherAddresses),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final ip in networkState.localIps)
                        ChoiceChip(
                          label: Text(ip),
                          selected: ip == address,
                          onSelected: (_) => setState(() => _selectedIp = ip),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),
                if (webDownloadState != null) ...[
                  Text(t.webSharePage.requests, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  if (webDownloadState.sessions.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 30),
                      child: Text(t.webSharePage.noRequests),
                    ),
                  ...webDownloadState.sessions.entries.map((entry) {
                    final session = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      session.deviceInfo,
                                      style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                                        color: session.pending ? Theme.of(context).colorScheme.warning : null,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(session.ip, style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: Colors.grey)),
                                  ],
                                ),
                              ),
                              if (session.pending) ...[
                                TextButton(
                                  onPressed: () {
                                    ref.notifier(serverProvider).declineWebDownloadRequest(session.sessionId);
                                  },
                                  style: TextButton.styleFrom(
                                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                                    iconSize: 24,
                                  ),
                                  child: const Icon(Icons.close),
                                ),
                                TextButton(
                                  onPressed: () {
                                    ref.notifier(serverProvider).acceptWebDownloadRequest(session.sessionId);
                                  },
                                  style: TextButton.styleFrom(
                                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                                    iconSize: 24,
                                  ),
                                  child: const Icon(Icons.check_circle),
                                ),
                              ] else
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 20),
                                  child: Text(
                                    t.general.accepted,
                                    style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                                      color: Theme.of(context).colorScheme.onSecondaryContainer,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
                if (!_encrypted)
                  Text(
                    t.connectPage.unencryptedHint,
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ExpansionTile(
                  title: Text(t.connectPage.options),
                  shape: const Border(),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  childrenPadding: const EdgeInsets.symmetric(horizontal: 15),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(t.webSharePage.encryption, style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(width: 10),
                        CustomCheckbox(
                          value: _encrypted,
                          onChanged: (value) {
                            _init(encrypted: value == true);
                          },
                        ),
                      ],
                    ),
                    if (_encrypted)
                      Text(
                        t.webSharePage.encryptionHint,
                        style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: Theme.of(context).colorScheme.warning),
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(t.webSharePage.autoAccept, style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(width: 10),
                        CustomCheckbox(
                          value: webDownloadState != null ? webDownloadState.autoAccept : settings.receiveViaLinkAutoAccept,
                          onChanged: (value) async {
                            if (webDownloadState != null) {
                              ref.notifier(serverProvider).setWebDownloadAutoAccept(value == true);
                            } else {
                              await ref.notifier(settingsProvider).setReceiveViaLinkAutoAccept(value == true);
                            }
                          },
                        ),
                      ],
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(t.webSharePage.requirePin, style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(width: 10),
                        CustomCheckbox(
                          value: pin != null,
                          onChanged: (value) async {
                            if (pin != null) {
                              await ref.notifier(serverProvider).setWebPin(null);
                            } else {
                              final String? newPin = await showDialog<String>(
                                context: context,
                                builder: (_) => const PinDialog(
                                  obscureText: false,
                                  generateRandom: true,
                                ),
                              );

                              if (newPin != null && newPin.isNotEmpty) {
                                await ref.notifier(serverProvider).setWebPin(newPin);
                              }
                            }
                          },
                        ),
                      ],
                    ),
                    if (pin != null)
                      Text(
                        t.webSharePage.pinHint(pin: pin),
                        style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: Theme.of(context).colorScheme.warning),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
