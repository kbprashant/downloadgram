import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

import '../providers/providers.dart';
import '../theme.dart';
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
    if (media == null || media.isEmpty) {
      return const MessageCard(
        icon: CupertinoIcons.photo_on_rectangle,
        title: 'Nothing saved yet',
        text: 'Photos and videos you download will appear here.',
      );
    }

    final safeArea = MediaQuery.paddingOf(context);
    return GridView.builder(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.medium,
        safeArea.top + AppLayout.topBar,
        AppSpacing.medium,
        safeArea.bottom + AppLayout.tabBar,
      ),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: AppSpacing.small,
        crossAxisSpacing: AppSpacing.small,
      ),
      itemCount: media.length,
      itemBuilder: (_, index) => _GalleryTile(media[index]),
    );
  }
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
