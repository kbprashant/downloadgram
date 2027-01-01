import 'package:flutter/cupertino.dart';

/// Asks a yes or no question. Returns true only if the user taps [action].
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String text,
  required String action,
  bool isDestructive = false,
}) async {
  final accepted = await showCupertinoDialog<bool>(
    context: context,
    builder: (context) => CupertinoAlertDialog(
      title: Text(title),
      content: Text(text),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        CupertinoDialogAction(
          isDefaultAction: !isDestructive,
          isDestructiveAction: isDestructive,
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return accepted ?? false;
}
