import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/media_post.dart';
import '../providers/providers.dart';
import '../theme.dart';

/// A thumbnail with its own download button.
class MediaTile extends StatelessWidget {
  const MediaTile({super.key, required this.item});

  final MediaItem item;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: Stack(
      fit: StackFit.expand,
      children: [
        LayoutBuilder(
          builder: (context, constraints) => Image.network(
            item.thumbnailUrl,
            fit: BoxFit.cover,
            // Decode at the size shown, not at full resolution.
            cacheWidth:
                (constraints.maxWidth * MediaQuery.devicePixelRatioOf(context))
                    .round(),
            errorBuilder: (_, _, _) => const ColoredBox(
              color: CupertinoColors.systemGrey,
              child: Icon(CupertinoIcons.photo, color: CupertinoColors.white),
            ),
          ),
        ),
        if (item.isVideo)
          const Positioned(
            top: 12,
            left: 12,
            child: Icon(
              CupertinoIcons.play_circle_fill,
              color: CupertinoColors.white,
              size: 28,
              semanticLabel: 'Video',
            ),
          ),
        Positioned(right: 10, bottom: 10, child: _DownloadButton(item)),
      ],
    ),
  );
}

class _DownloadButton extends ConsumerWidget {
  const _DownloadButton(this.item);

  final MediaItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:status, :progress) = ref.watch(downloadProvider(item));
    final (icon, label) = switch (status) {
      DownloadStatus.idle => (CupertinoIcons.arrow_down, 'Download'),
      DownloadStatus.downloading => (null, 'Downloading'),
      DownloadStatus.saved => (CupertinoIcons.checkmark_alt, 'Saved'),
      DownloadStatus.failed => (CupertinoIcons.arrow_clockwise, 'Retry'),
    };

    return Semantics(
      label: label,
      button: true,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size.square(44),
        borderRadius: BorderRadius.circular(22),
        color: switch (status) {
          DownloadStatus.saved => CupertinoColors.systemGreen,
          DownloadStatus.failed => CupertinoColors.systemRed,
          _ => AppColors.accent,
        },
        onPressed: ref.read(downloadProvider(item).notifier).start,
        child: icon == null
            ? Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(
                  color: CupertinoColors.white,
                  fontSize: 12,
                ),
              )
            : Icon(icon, color: CupertinoColors.white, size: 22),
      ),
    );
  }
}
