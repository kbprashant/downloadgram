import 'package:flutter/cupertino.dart';

import '../theme.dart';
import 'glass.dart';

/// A centred glass card for help, errors and empty screens.
class MessageCard extends StatelessWidget {
  const MessageCard({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.action,
  });

  final IconData icon;
  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.large,
        vertical: 120,
      ),
      child: Glass(
        padding: const EdgeInsets.all(AppSpacing.large),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.medium,
          children: [
            Icon(icon, size: 48, color: AppColors.accent.resolveFrom(context)),
            Text(
              title,
              textAlign: TextAlign.center,
              style: CupertinoTheme.of(context).textTheme.navTitleTextStyle,
            ),
            Text(text, textAlign: TextAlign.center),
            ?action,
          ],
        ),
      ),
    ),
  );
}
