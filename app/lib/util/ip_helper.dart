import 'package:collection/collection.dart';

extension StringIpExt on String {
  String get visualId => split('.').last;
}

class IpHelper {
  /// Sorts Ip addresses with first being the most likely primary local address
  /// Currently,
  /// - sorts ending with ".1" last
  /// - primary is always first
  static List<String> rankIpAddresses(List<String> addresses, String primary) {
    return addresses.sorted((a, b) {
      int scoreA = a == primary ? 10 : (a.endsWith('.1') ? 0 : 1);
      int scoreB = b == primary ? 10 : (b.endsWith('.1') ? 0 : 1);
      return scoreB.compareTo(scoreA);
    });
  }

  /// Picks the address that another phone can most likely reach, for the QR code.
  /// While this phone is a hotspot, its mobile data address is listed too and may come first,
  /// so on phones a typical Wi-Fi or hotspot address (192.168.x.x) is preferred.
  static String? pickShareAddress(List<String> ranked, {required bool isPhone}) {
    final local = isPhone ? ranked.firstWhereOrNull((ip) => ip.startsWith('192.168.')) : null;
    return local ?? ranked.firstOrNull;
  }
}
