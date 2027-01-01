import 'dart:convert';

import '../models/media_post.dart';

/// Reads a public post out of Instagram's web page.
/// Returns null when the page holds no media (private, deleted or blocked).
MediaPost? parsePostPage(String html) {
  const mediaKey = 'if_not_gated_logged_out';
  final scripts = RegExp(
    r'<script type="application/json"[^>]*>(.*?)</script>',
    dotAll: true,
  ).allMatches(html);

  for (final script in scripts) {
    final json = script.group(1)!;
    if (!json.contains(mediaKey)) continue;
    final media = _findKey(jsonDecode(json), mediaKey);
    if (media is Map<String, dynamic>) return parseMedia([media]);
  }
  return null;
}

/// Reads the numeric id of a story's owner out of their story page.
String? parseStoryOwnerId(String html) =>
    RegExp(r'"user":\{[^{}]*?"(?:pk|id)":"?(\d+)').firstMatch(html)?.group(1);

/// Converts Instagram media objects to a [MediaPost].
/// The web page and the logged-in API both use this format.
MediaPost? parseMedia(List<dynamic> mediaList, {String? owner}) {
  final posts = mediaList.cast<Map<String, dynamic>>();
  if (posts.isEmpty) return null;

  final username =
      owner ?? posts.first['user']?['username'] as String? ?? 'instagram';
  final items = [
    for (final post in posts)
      for (final media in post['carousel_media'] as List? ?? [post])
        ?_parseItem(media as Map<String, dynamic>, username),
  ];
  return items.isEmpty ? null : MediaPost(username: username, items: items);
}

MediaItem? _parseItem(Map<String, dynamic> media, String username) {
  final images = [
    ...?(media['image_versions2']?['candidates'] as List?)
        ?.cast<Map<String, dynamic>>(),
  ]..sort((a, b) => _width(b).compareTo(_width(a)));
  if (images.isEmpty) return null;

  // Instagram lists the best video version first.
  final videos = media['video_versions'] as List? ?? [];
  final isVideo = videos.isNotEmpty;
  final id = '${media['pk'] ?? media['id']}';

  return MediaItem(
    id: id,
    type: isVideo ? MediaType.video : MediaType.photo,
    url: (isVideo ? videos.first['url'] : images.first['url']) as String,
    thumbnailUrl:
        images.firstWhere(
              (image) => _width(image) <= 750,
              orElse: () => images.last,
            )['url']
            as String,
    fileName: '${username}_$id.${isVideo ? 'mp4' : 'jpg'}',
  );
}

int _width(Map<String, dynamic> image) => image['width'] as int? ?? 0;

/// Depth-first search for the first non-null value stored under [key].
dynamic _findKey(dynamic node, String key) {
  if (node is Map && node[key] != null) return node[key];
  final children = switch (node) {
    Map() => node.values,
    List() => node,
    _ => const [],
  };
  for (final child in children) {
    final found = _findKey(child, key);
    if (found != null) return found;
  }
  return null;
}
