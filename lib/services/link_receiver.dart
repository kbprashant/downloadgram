import 'package:flutter/services.dart';

import '../models/instagram_link.dart';

/// Receives links that were shared or copied in other apps.
/// See MainActivity.kt.
class LinkReceiver {
  static const _channel = MethodChannel('app.downloadgram/links');

  /// Calls [onText] for the link that opened the app and for later ones.
  Future<void> listen(void Function(String text) onText) async {
    _channel.setMethodCallHandler((call) async {
      final text = call.arguments as String;
      // The user did not send copied text to us, so stay quiet unless it is a
      // link we support.
      final isUseful =
          call.method == 'onSharedText' || InstagramLink.parse(text) != null;
      if (isUseful) onText(text);
    });
    final initialText = await _channel.invokeMethod<String>('getInitialText');
    if (initialText != null) onText(initialText);
  }

  void stop() => _channel.setMethodCallHandler(null);
}
