import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../providers/providers.dart';
import '../services/instagram_api.dart';

/// Shows Instagram's own login page. Closes with `true` after a login.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  /// Explains the risks first, then opens the login page.
  static Future<bool> open(BuildContext context) async {
    final accepted = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Log in to Instagram'),
        content: const Text(
          'You log in on Instagram\'s own page. This app never sees your '
          'password, and your session stays encrypted on this phone.\n\n'
          'Instagram does not allow automated downloads and may restrict '
          'accounts that use them. Only save media you have permission to keep.',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (accepted != true || !context.mounted) return false;

    return await Navigator.push<bool>(
          context,
          CupertinoPageRoute(
            fullscreenDialog: true,
            builder: (_) => const LoginScreen(),
          ),
        ) ??
        false;
  }

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  late final WebViewController _controller;
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(InstagramApi.userAgent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) => _closeIfLoggedIn(),
          onUrlChange: (_) => _closeIfLoggedIn(),
        ),
      )
      ..loadRequest(Uri.https('www.instagram.com', '/accounts/login/'));
  }

  Future<void> _closeIfLoggedIn() async {
    if (_isChecking) return;
    _isChecking = true;
    final isLoggedIn = await ref.read(sessionProvider.notifier).completeLogin();
    if (isLoggedIn && mounted) return Navigator.pop(context, true);
    _isChecking = false;
  }

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    navigationBar: const CupertinoNavigationBar(middle: Text('instagram.com')),
    child: SafeArea(child: WebViewWidget(controller: _controller)),
  );
}
