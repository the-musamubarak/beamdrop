import 'package:localsend_app/util/ip_helper.dart';
import 'package:test/test.dart';

void main() {
  test('a hotspot address is preferred over mobile data on phones', () {
    expect(IpHelper.pickShareAddress(['10.120.4.7', '192.168.43.1'], isPhone: true), '192.168.43.1');
  });

  test('the ranking is kept otherwise', () {
    expect(IpHelper.pickShareAddress(['10.0.0.5'], isPhone: true), '10.0.0.5');
    expect(IpHelper.pickShareAddress(['10.0.0.5', '192.168.56.1'], isPhone: false), '10.0.0.5');
    expect(IpHelper.pickShareAddress([], isPhone: true), null);
  });
}
