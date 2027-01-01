import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Keeps the Instagram login session encrypted on this phone.
/// The password is never seen or stored by the app.
class SessionStore {
  static const _key = 'instagram_cookies';
  static const _channel = MethodChannel('app.downloadgram/cookies');

  final _storage = const FlutterSecureStorage();

  Future<String?> read() => _storage.read(key: _key);

  /// Call after a login page loads. Returns the session once the user is
  /// logged in, or null if they are not logged in yet.
  Future<String?> saveFromWebView() async {
    final cookies = await _channel.invokeMethod<String>(
      'getCookies',
      'https://www.instagram.com',
    );
    if (cookies == null || !RegExp(r'\bsessionid=[^;]').hasMatch(cookies)) {
      return null;
    }

    await _storage.write(key: _key, value: cookies);
    // Leave only the encrypted copy on the phone.
    await WebViewCookieManager().clearCookies();
    return cookies;
  }

  Future<void> clear() async {
    await _storage.delete(key: _key);
    await WebViewCookieManager().clearCookies();
  }
}
