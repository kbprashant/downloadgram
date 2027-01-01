import 'package:flutter/cupertino.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';
import 'package:video_player/video_player.dart';

import '../theme.dart';

/// Shows one saved photo or video on the whole screen.
class ViewerScreen extends StatelessWidget {
  const ViewerScreen({super.key, required this.asset});

  final AssetEntity asset;

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    backgroundColor: CupertinoColors.black,
    navigationBar: const CupertinoNavigationBar(
      backgroundColor: CupertinoColors.black,
      brightness: Brightness.dark,
      automaticBackgroundVisibility: false,
    ),
    child: SafeArea(
      child: asset.type == AssetType.video
          ? _VideoView(asset)
          : InteractiveViewer(
              maxScale: 4,
              child: SizedBox.expand(
                child: AssetEntityImage(
                  asset,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const _ViewerError(),
                ),
              ),
            ),
    ),
  );
}

class _VideoView extends StatefulWidget {
  const _VideoView(this.asset);

  final AssetEntity asset;

  @override
  State<_VideoView> createState() => _VideoViewState();
}

class _VideoViewState extends State<_VideoView> {
  VideoPlayerController? _controller;
  bool _hasFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final url = await widget.asset.getMediaUrl();
      if (!mounted) return;
      final controller = VideoPlayerController.contentUri(Uri.parse(url!));
      _controller = controller;
      await controller.initialize();
      await controller.setLooping(true);
      if (!mounted) return;
      await controller.play();
      setState(() {});
    } catch (_) {
      if (mounted) setState(() => _hasFailed = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasFailed) return const _ViewerError();
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const Center(
        child: CupertinoActivityIndicator(color: CupertinoColors.white),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () =>
          controller.value.isPlaying ? controller.pause() : controller.play(),
      child: Stack(
        alignment: Alignment.center,
        children: [
          AspectRatio(
            aspectRatio: controller.value.aspectRatio,
            child: VideoPlayer(controller),
          ),
          // Only this icon rebuilds while the video plays.
          ValueListenableBuilder(
            valueListenable: controller,
            builder: (_, video, _) => video.isPlaying
                ? const SizedBox.shrink()
                : const Icon(
                    CupertinoIcons.play_circle_fill,
                    color: CupertinoColors.white,
                    size: 72,
                  ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: VideoProgressIndicator(
              controller,
              allowScrubbing: true,
              colors: VideoProgressColors(
                playedColor: AppColors.accent.darkColor,
              ),
              padding: const EdgeInsets.symmetric(vertical: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewerError extends StatelessWidget {
  const _ViewerError();

  @override
  Widget build(BuildContext context) => const Center(
    child: Text(
      'This file could not be opened.',
      style: TextStyle(color: CupertinoColors.white),
    ),
  );
}
