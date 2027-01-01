enum MediaType { photo, video }

/// One downloadable photo or video.
class MediaItem {
  const MediaItem({
    required this.id,
    required this.type,
    required this.url,
    required this.thumbnailUrl,
    required this.fileName,
  });

  final String id;
  final MediaType type;
  final String url;
  final String thumbnailUrl;
  final String fileName;

  bool get isVideo => type == MediaType.video;
}

/// A reel, post, carousel, story or highlight: one or more [MediaItem]s.
class MediaPost {
  const MediaPost({required this.username, required this.items});

  final String username;
  final List<MediaItem> items;
}
