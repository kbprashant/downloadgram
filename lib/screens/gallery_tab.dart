import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

import '../providers/providers.dart';
import '../theme.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/message_card.dart';
import 'viewer_screen.dart';

/// A grid of everything the app has saved.
class GalleryTab extends ConsumerWidget {
  const GalleryTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gallery = ref.watch(galleryProvider);
    final media = gallery.value;
    if (media == null && gallery.isLoading) {
      return const Center(child: CupertinoActivityIndicator(radius: 16));
    }
    final earlierButton = ref.watch(galleryAccessProvider).value == false
        ? const _EarlierDownloadsButton()
        : null;
    if (media == null || media.isEmpty) {
      return MessageCard(
        icon: CupertinoIcons.photo_on_rectangle,
        title: 'Nothing saved yet',
        text: 'Photos and videos you download will appear here.',
        action: earlierButton,
      );
    }

    final safeArea = MediaQuery.paddingOf(context);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.medium,
            safeArea.top + AppLayout.topBar,
            AppSpacing.medium,
            AppSpacing.small,
          ),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: AppSpacing.small,
              crossAxisSpacing: AppSpacing.small,
            ),
            itemCount: media.length,
            itemBuilder: (_, index) => _GalleryTile(media[index]),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.only(bottom: safeArea.bottom + AppLayout.tabBar),
          sliver: SliverToBoxAdapter(child: earlierButton),
        ),
      ],
    );
  }
}

/// Asks for access to files that were saved before the app was reinstalled.
class _EarlierDownloadsButton extends ConsumerWidget {
  const _EarlierDownloadsButton();

  Future<void> _showEarlier(BuildContext context, WidgetRef ref) async {
    final accepted = await confirm(
      context,
      title: 'Show earlier downloads',
      text:
          'If you reinstalled the app, Android needs your permission to show '
          'files you saved before. Choose "Allow all" on the next screen.\n\n'
          'The app only shows the Download/Downloadgram folder.',
      action: 'Continue',
    );
    if (!accepted) return;

    final store = ref.read(galleryStoreProvider);
    final isGranted = await store.requestAccess();
    if (!context.mounted) return;
    ref
      ..invalidate(galleryAccessProvider)
      ..invalidate(galleryProvider);
    if (isGranted) return;

    // Android stops showing its question after it has been refused twice.
    final wantsSettings = await confirm(
      context,
      title: 'Access not allowed',
      text:
          'To show earlier downloads, open Settings and allow access to all '
          'photos and videos.',
      action: 'Open Settings',
    );
    if (wantsSettings) await store.openSettings();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => CupertinoButton(
    onPressed: () => _showEarlier(context, ref),
    child: const Text('Show earlier downloads'),
  );
}

class _GalleryTile extends StatelessWidget {
  const _GalleryTile(this.asset);

  final AssetEntity asset;

  @override
  Widget build(BuildContext context) {
    final isVideo = asset.type == AssetType.video;
    return Semantics(
      label: isVideo ? 'Saved video' : 'Saved photo',
      button: true,
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          CupertinoPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => ViewerScreen(asset: asset),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Visible until the thumbnail has loaded.
              ColoredBox(color: AppColors.glassFill.resolveFrom(context)),
              AssetEntityImage(
                asset,
                isOriginal: false,
                thumbnailSize: const ThumbnailSize.square(300),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const ColoredBox(color: CupertinoColors.systemGrey),
              ),
              if (isVideo)
                const Center(
                  child: Icon(
                    CupertinoIcons.play_circle_fill,
                    color: CupertinoColors.white,
                    size: 32,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
