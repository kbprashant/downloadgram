import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';
import '../services/link_receiver.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/glass_tab_bar.dart';
import 'download_tab.dart';
import 'gallery_tab.dart';
import 'login_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _linkController = TextEditingController();
  final _linkReceiver = LinkReceiver();
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _linkReceiver.listen(_openLink);
  }

  @override
  void dispose() {
    _linkReceiver.stop();
    _linkController.dispose();
    super.dispose();
  }

  /// Handles links shared to the app, or copied before opening it.
  void _openLink(String text) {
    if (!mounted) return;
    setState(() => _tab = 0);
    _linkController.text = text;
    _fetch();
  }

  void _fetch() {
    FocusManager.instance.primaryFocus?.unfocus();
    ref.read(postProvider.notifier).fetch(_linkController.text);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted || data?.text == null) return;
    _linkController.text = data!.text!.trim();
    _fetch();
  }

  Future<void> _logInAndRetry() async {
    if (await LoginScreen.open(context) && mounted) _fetch();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final isTyping = MediaQuery.viewInsetsOf(context).bottom > 0;
    final isDownloadTab = _tab == 0;
    return AnnotatedRegion(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: CupertinoPageScaffold(
        child: BackdropGroup(
          child: Stack(
            children: [
              const Positioned.fill(child: _Background()),
              Positioned.fill(
                child: isDownloadTab
                    ? DownloadTab(onLogIn: _logInAndRetry)
                    : const GalleryTab(),
              ),
              const Align(alignment: Alignment.topCenter, child: _TopBar()),
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  top: false,
                  minimum: const EdgeInsets.only(bottom: AppSpacing.small),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.small,
                    children: [
                      if (isDownloadTab)
                        LinkBar(
                          controller: _linkController,
                          onPaste: _paste,
                          onSubmit: _fetch,
                        ),
                      if (!isTyping)
                        GlassTabBar(
                          selected: _tab,
                          onSelect: (tab) => setState(() => _tab = tab),
                          tabs: const [
                            (CupertinoIcons.arrow_down_circle, 'Download'),
                            (CupertinoIcons.photo_on_rectangle, 'Gallery'),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Background extends StatelessWidget {
  const _Background();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppColors.backgroundTop.resolveFrom(context),
          AppColors.backgroundBottom.resolveFrom(context),
        ],
      ),
    ),
  );
}

class _TopBar extends ConsumerWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoggedIn = ref.watch(sessionProvider).value != null;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Glass(
          blur: true,
          padding: const EdgeInsets.only(left: 20, right: 6),
          child: SizedBox(
            height: 56,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Downloadgram',
                    style: CupertinoTheme.of(context)
                        .textTheme
                        .navTitleTextStyle
                        .copyWith(fontSize: 20),
                  ),
                ),
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.medium,
                  ),
                  onPressed: () => isLoggedIn
                      ? _confirmLogOut(context, ref)
                      : LoginScreen.open(context),
                  child: Text(isLoggedIn ? 'Log out' : 'Log in'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmLogOut(BuildContext context, WidgetRef ref) {
    showCupertinoDialog<void>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Log out?'),
        content: const Text('This removes your Instagram session from here.'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              ref.read(sessionProvider.notifier).logOut();
              Navigator.pop(context);
            },
            child: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}
