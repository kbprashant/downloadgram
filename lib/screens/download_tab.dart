import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/media_post.dart';
import '../providers/providers.dart';
import '../services/instagram_api.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/media_tile.dart';
import '../widgets/message_card.dart';

/// Everything above the link bar: help, loading, error or results.
class DownloadTab extends ConsumerWidget {
  const DownloadTab({super.key, required this.onLogIn});

  final VoidCallback onLogIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (ref.watch(
    postProvider,
  )) {
    AsyncLoading() => const Center(
      child: CupertinoActivityIndicator(radius: 16),
    ),
    AsyncError(:final error) => MessageCard(
      icon: CupertinoIcons.exclamationmark_circle,
      title: 'Could not get this media',
      text: error is InstagramException
          ? error.message
          : 'Something went wrong. Please try again.',
      action: error is InstagramException && error.needsLogin
          ? CupertinoButton.filled(
              onPressed: onLogIn,
              child: const Text('Log in to Instagram'),
            )
          : null,
    ),
    AsyncData(value: final post?) => _Results(post),
    _ => const MessageCard(
      icon: CupertinoIcons.arrow_down_circle,
      title: 'Save from Instagram',
      text:
          'Copy a link to a reel, post or story in Instagram, then open this '
          'app and choose what to save.',
    ),
  };
}

class _Results extends ConsumerWidget {
  const _Results(this.post);

  final MediaPost post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final safeArea = MediaQuery.paddingOf(context);
    final hasMany = post.items.length > 1;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.large,
            safeArea.top + AppLayout.topBar,
            AppSpacing.medium,
            AppSpacing.small,
          ),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '@${post.username}',
                    overflow: TextOverflow.ellipsis,
                    style: CupertinoTheme.of(context)
                        .textTheme
                        .navTitleTextStyle,
                  ),
                ),
                if (hasMany)
                  CupertinoButton(
                    onPressed: ref.read(postProvider.notifier).saveAll,
                    child: Text('Save all ${post.items.length}'),
                  ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.medium,
            0,
            AppSpacing.medium,
            safeArea.bottom + AppLayout.tabBar + AppLayout.linkBar,
          ),
          sliver: SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: hasMany ? 2 : 1,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 4 / 5,
            ),
            itemCount: post.items.length,
            itemBuilder: (_, index) => MediaTile(item: post.items[index]),
          ),
        ),
      ],
    );
  }
}

/// The floating bar where the user pastes a link.
class LinkBar extends ConsumerWidget {
  const LinkBar({
    super.key,
    required this.controller,
    required this.onPaste,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final VoidCallback onPaste;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = ref.watch(postProvider.select((post) => post.isLoading));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      child: Glass(
        blur: true,
        radius: 32,
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: const Size.square(44),
              onPressed: isLoading ? null : onPaste,
              child: const Icon(
                CupertinoIcons.doc_on_clipboard,
                semanticLabel: 'Paste link',
              ),
            ),
            Expanded(
              child: CupertinoTextField.borderless(
                controller: controller,
                placeholder: 'Paste Instagram link',
                placeholderStyle: const TextStyle(
                  color: CupertinoColors.secondaryLabel,
                ),
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.go,
                autocorrect: false,
                clearButtonMode: OverlayVisibilityMode.editing,
                onSubmitted: (_) => onSubmit(),
              ),
            ),
            CupertinoButton.filled(
              padding: EdgeInsets.zero,
              minimumSize: const Size.square(44),
              borderRadius: BorderRadius.circular(22),
              onPressed: isLoading ? null : onSubmit,
              child: const Icon(
                CupertinoIcons.arrow_right,
                semanticLabel: 'Find media',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
