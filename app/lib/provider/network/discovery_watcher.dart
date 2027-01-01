import 'dart:async';

import 'package:collection/collection.dart';
import 'package:localsend_app/provider/local_ip_provider.dart';
import 'package:localsend_app/provider/network/nearby_devices_provider.dart';
import 'package:localsend_app/provider/network/scan_facade.dart';
import 'package:localsend_app/provider/network/server/server_provider.dart';
import 'package:localsend_isolates/isolate.dart';
import 'package:logging/logging.dart';
import 'package:refena_flutter/refena_flutter.dart';

final _logger = Logger('DiscoveryWatcher');

final discoveryWatcherProvider = Provider((ref) {
  return DiscoveryWatcher(
    fetchIps: () async {
      await ref.redux(localIpProvider).dispatchAsync(FetchLocalIpAction());
      return ref.read(localIpProvider).localIps.toSet();
    },
    shouldScan: () {
      final server = ref.read(serverProvider);
      // A scan would only slow down a running transfer.
      return server != null && server.session == null && server.web == null && ref.read(nearbyDevicesProvider).allDevices.isEmpty;
    },
    onNetworkLeft: () => ref.redux(nearbyDevicesProvider).dispatch(ClearFoundDevicesAction()),
    restartDiscovery: () => ref.redux(parentIsolateProvider).dispatch(IsolateDiscoveryRestartAction()),
    scan: () => ref.global.dispatchAsync(StartSmartScan()),
  );
});

/// Keeps the discovery working while the app is open:
/// - The sockets are bound to the networks that exist when the discovery starts.
///   Turning on the hotspot or joining another Wi-Fi needs a restart,
///   and the system does not tell the phone that runs the hotspot about it.
/// - The search is repeated until a device is found.
class DiscoveryWatcher {
  static const checkInterval = Duration(seconds: 3);

  /// Searches often in the beginning and rarely later to save the battery.
  static const _fastScans = 10;
  static const fastScanInterval = Duration(seconds: 5);
  static const slowScanInterval = Duration(seconds: 20);

  final Future<Set<String>> Function() fetchIps;
  final bool Function() shouldScan;
  final void Function() onNetworkLeft;
  final void Function() restartDiscovery;
  final Future<void> Function() scan;
  final DateTime Function() now;

  Timer? _timer;
  bool _checking = false;
  Set<String>? _ips;
  int _scans = 0;
  DateTime? _nextScan;

  DiscoveryWatcher({
    required this.fetchIps,
    required this.shouldScan,
    required this.onNetworkLeft,
    required this.restartDiscovery,
    required this.scan,
    this.now = DateTime.now,
  });

  void start() {
    if (_timer != null) {
      return;
    }
    _scans = 0;
    _nextScan = null;
    _timer = Timer.periodic(checkInterval, (_) => check());
    unawaited(check());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> check() async {
    if (_checking) {
      return;
    }
    _checking = true;
    try {
      final ips = await fetchIps();
      final previous = _ips;
      _ips = ips;

      if (previous != null && !const SetEquality<String>().equals(previous, ips)) {
        _logger.info('Network changed, restarting discovery');
        if (previous.difference(ips).isNotEmpty) {
          onNetworkLeft();
        }
        // This also announces this device on the new network.
        restartDiscovery();
        _scans = 0;
        _nextScan = null;
        // The next check scans, when the discovery is running again.
        return;
      }

      final nextScan = _nextScan;
      if (ips.isEmpty || !shouldScan() || (nextScan != null && now().isBefore(nextScan))) {
        return;
      }

      _scans++;
      await scan();
      _nextScan = now().add(_scans < _fastScans ? fastScanInterval : slowScanInterval);
    } catch (e) {
      _logger.warning('Could not check the network', e);
    } finally {
      _checking = false;
    }
  }
}
