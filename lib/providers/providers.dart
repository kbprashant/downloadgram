import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:photo_manager/photo_manager.dart';

import '../models/instagram_link.dart';
import '../models/media_post.dart';
import '../services/gallery_store.dart';
import '../services/instagram_api.dart';
import '../services/media_saver.dart';
import '../services/session_store.dart';

// Services

final httpClientProvider = Provider((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});
final instagramApiProvider = Provider(
  (ref) => InstagramApi(ref.watch(httpClientProvider)),
);
final mediaSaverProvider = Provider(
  (ref) => MediaSaver(ref.watch(httpClientProvider)),
);
final sessionStoreProvider = Provider((ref) => SessionStore());
final galleryStoreProvider = Provider((ref) => GalleryStore());

// Login session: the cookies, or null when logged out

final sessionProvider = AsyncNotifierProvider<SessionNotifier, String?>(
  SessionNotifier.new,
);

class SessionNotifier extends AsyncNotifier<String?> {
  SessionStore get _store => ref.read(sessionStoreProvider);

  @override
  Future<String?> build() => _store.read();

  /// Returns true once the user has finished logging in.
  Future<bool> completeLogin() async {
    final cookies = await _store.saveFromWebView();
    if (cookies == null) return false;
    state = AsyncData(cookies);
    return true;
  }

  Future<void> logOut() async {
    await _store.clear();
    state = const AsyncData(null);
  }
}

// The post currently on screen

final postProvider = NotifierProvider<PostNotifier, AsyncValue<MediaPost?>>(
  PostNotifier.new,
);

class PostNotifier extends Notifier<AsyncValue<MediaPost?>> {
  @override
  AsyncValue<MediaPost?> build() => const AsyncData(null);

  /// Finds the media behind a link and shows it.
  Future<void> fetch(String text) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final link = InstagramLink.parse(text);
      if (link == null) {
        throw const InstagramException(
          'Paste a link to an Instagram reel, post or story.',
        );
      }
      final cookies = await ref.read(sessionProvider.future);
      return ref.read(instagramApiProvider).fetchPost(link, cookies: cookies);
    });
  }

  /// Saves one item at a time, to go easy on the network and on Instagram.
  Future<void> saveAll() async {
    for (final item in state.value?.items ?? const <MediaItem>[]) {
      await ref.read(downloadProvider(item).notifier).start();
    }
  }
}

// Saved media, read again each time the gallery is opened

final galleryProvider = FutureProvider.autoDispose<List<AssetEntity>>(
  (ref) => ref.watch(galleryStoreProvider).load(),
  retry: (_, _) => null,
);

/// Whether files from before a reinstall are visible too.
final galleryAccessProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(galleryStoreProvider).hasFullAccess(),
  retry: (_, _) => null,
);

// Download state, one per item so that only its own tile rebuilds

enum DownloadStatus { idle, downloading, saved, failed }

typedef DownloadState = ({DownloadStatus status, double progress});

final downloadProvider =
    NotifierProvider.family<DownloadNotifier, DownloadState, MediaItem>(
      DownloadNotifier.new,
    );

class DownloadNotifier extends Notifier<DownloadState> {
  DownloadNotifier(this.item);

  final MediaItem item;

  @override
  DownloadState build() => (status: DownloadStatus.idle, progress: 0);

  Future<void> start() async {
    if (state.status == DownloadStatus.downloading ||
        state.status == DownloadStatus.saved) {
      return;
    }
    state = (status: DownloadStatus.downloading, progress: 0);
    try {
      await ref.read(mediaSaverProvider).save(item, onProgress: _onProgress);
      state = (status: DownloadStatus.saved, progress: 1);
      ref.invalidate(galleryProvider);
    } on Exception {
      state = (status: DownloadStatus.failed, progress: 0);
    }
  }

  void _onProgress(double progress) {
    // Skip tiny steps: redrawing for every network chunk is wasted work.
    if (progress - state.progress < 0.02) return;
    state = (status: DownloadStatus.downloading, progress: progress);
  }
}
