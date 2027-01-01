import 'package:downloadgram/services/session_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setCookies(String? cookies) => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('app.downloadgram/cookies'),
        (_) async => cookies,
      );

  test('waits until Instagram sets a session', () async {
    for (final cookies in [null, 'csrftoken=a; mid=b', 'sessionid=; mid=b']) {
      setCookies(cookies);
      expect(await SessionStore().saveFromWebView(), isNull);
    }
  });
}
