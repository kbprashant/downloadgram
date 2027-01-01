import 'dart:io';

import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../models/media_post.dart';

/// Downloads a [MediaItem] to the phone's Download/Downloadgram folder.
class MediaSaver {
  MediaSaver(this._client);

  // See DownloadsFolder.kt.
  static const _downloads = MethodChannel('app.downloadgram/downloads');

  final http.Client _client;

  /// Reports progress from 0 to 1 when the file size is known.
  Future<void> save(
    MediaItem item, {
    required void Function(double progress) onProgress,
  }) async {
    // Only Android 9 and older ask; newer versions allow saving right away.
    if (!await Gal.hasPermission() && !await Gal.requestPermission()) {
      throw const FileSystemException('Storage permission denied');
    }

    final folder = await getTemporaryDirectory();
    final file = File('${folder.path}/${item.fileName}');
    try {
      await _download(item.url, file, onProgress);
      await _downloads.invokeMethod<void>('save', {
        'path': file.path,
        'mimeType': item.isVideo ? 'video/mp4' : 'image/jpeg',
      });
    } finally {
      if (await file.exists()) await file.delete();
    }
  }

  Future<void> _download(
    String url,
    File file,
    void Function(double progress) onProgress,
  ) async {
    final response = await _client.send(http.Request('GET', Uri.parse(url)));
    if (response.statusCode != 200) {
      throw HttpException('Download failed (${response.statusCode})');
    }

    final total = response.contentLength ?? 0;
    var received = 0;
    final chunks = response.stream.timeout(const Duration(seconds: 30)).map((
      chunk,
    ) {
      received += chunk.length;
      if (total > 0) onProgress(received / total);
      return chunk;
    });
    await chunks.pipe(file.openWrite());
  }
}
