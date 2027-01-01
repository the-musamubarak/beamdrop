import 'package:localsend_app/provider/network/discovery_watcher.dart';
import 'package:test/test.dart';

void main() {
  late Set<String> ips;
  late bool shouldScan;
  late DateTime now;
  late List<String> calls;
  late DiscoveryWatcher watcher;

  setUp(() {
    ips = {'192.168.1.2'};
    shouldScan = true;
    now = DateTime(2027);
    calls = [];
    watcher = DiscoveryWatcher(
      fetchIps: () async => ips,
      shouldScan: () => shouldScan,
      onNetworkLeft: () => calls.add('clear'),
      restartDiscovery: () => calls.add('restart'),
      scan: () async => calls.add('scan'),
      now: () => now,
    );
  });

  test('Should repeat the scan until a device is found', () async {
    await watcher.check();
    await watcher.check();
    expect(calls, ['scan']);

    now = now.add(DiscoveryWatcher.fastScanInterval);
    await watcher.check();
    expect(calls, ['scan', 'scan']);

    shouldScan = false;
    now = now.add(DiscoveryWatcher.slowScanInterval);
    await watcher.check();
    expect(calls, ['scan', 'scan']);
  });

  test('Should scan less often after a while', () async {
    for (int i = 0; i < 10; i++) {
      await watcher.check();
      now = now.add(DiscoveryWatcher.fastScanInterval);
    }
    expect(calls.length, 10);

    await watcher.check();
    expect(calls.length, 10);

    now = now.add(DiscoveryWatcher.slowScanInterval);
    await watcher.check();
    expect(calls.length, 11);
  });

  test('Should restart and keep the devices when the hotspot is turned on', () async {
    await watcher.check();
    calls.clear();

    ips = {'192.168.1.2', '192.168.43.1'};
    await watcher.check();
    expect(calls, ['restart']);

    await watcher.check();
    expect(calls, ['restart', 'scan']);
  });

  test('Should forget the devices of a network that was left', () async {
    await watcher.check();
    calls.clear();

    ips = {'192.168.43.7'};
    await watcher.check();
    expect(calls, ['clear', 'restart']);
  });

  test('Should not scan without a network', () async {
    ips = {};
    await watcher.check();
    expect(calls, isEmpty);
  });

  test('Should continue after an error', () async {
    var fail = true;
    watcher = DiscoveryWatcher(
      fetchIps: () async => fail ? throw Exception() : ips,
      shouldScan: () => true,
      onNetworkLeft: () {},
      restartDiscovery: () {},
      scan: () async => calls.add('scan'),
    );
    await watcher.check();
    fail = false;
    await watcher.check();
    expect(calls, ['scan']);
  });
}
