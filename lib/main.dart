import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'screens/home_screen.dart';
import 'theme.dart';

void main() => runApp(const ProviderScope(child: DownloadgramApp()));

class DownloadgramApp extends StatelessWidget {
  const DownloadgramApp({super.key});

  @override
  Widget build(BuildContext context) => const CupertinoApp(
    title: 'Downloadgram',
    debugShowCheckedModeBanner: false,
    theme: CupertinoThemeData(primaryColor: AppColors.accent),
    home: HomeScreen(),
  );
}
