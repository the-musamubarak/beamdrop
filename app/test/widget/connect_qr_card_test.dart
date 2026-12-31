import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/widget/connect_qr_card.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';

void main() {
  Future<void> pump(WidgetTester tester, {required String? address, String? pin, bool sendMode = false}) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ConnectQrCard(address: address, port: 53317, https: false, pin: pin, sendMode: sendMode),
          ),
        ),
      ),
    );
  }

  testWidgets('shows the code and the link', (tester) async {
    await pump(tester, address: '192.168.43.1');
    expect(find.byType(PrettyQrView), findsOneWidget);
    expect(find.text('http://192.168.43.1:53317'), findsOneWidget);
    expect(find.textContaining('Choose the files'), findsOneWidget);
  });

  testWidgets('shows the pin and the download step when sending', (tester) async {
    await pump(tester, address: '192.168.43.1', pin: '1234', sendMode: true);
    expect(find.textContaining('1234'), findsOneWidget);
    expect(find.textContaining('Accept the request here'), findsOneWidget);
  });

  testWidgets('explains what to do without a network', (tester) async {
    await pump(tester, address: null);
    expect(find.byType(PrettyQrView), findsNothing);
    expect(find.textContaining('turn on your hotspot'), findsOneWidget);
  });
}
