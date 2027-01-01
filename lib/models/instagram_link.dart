import 'dart:convert';

/// The kinds of Instagram links the app understands.
sealed class InstagramLink {
  const InstagramLink();

  /// Finds the first supported link in [text], or returns null.
  static InstagramLink? parse(String text) {
    final match = RegExp(
      r'(?:https?://|(?<!\S))(?:www\.)?instagram\.com/\S+',
      caseSensitive: false,
    ).firstMatch(text);
    if (match == null) return null;

    final raw = match.group(0)!;
    final uri = Uri.tryParse(raw.startsWith('http') ? raw : 'https://$raw');
    if (uri == null) return null;
    final path = uri.pathSegments.where((part) => part.isNotEmpty).toList();

    // Highlights are shared as /s/<code>?story_media_id=<id>_<owner>
    final storyId = uri.queryParameters['story_media_id']?.split('_').first;
    if (storyId != null) {
      final highlightId = _decodeHighlightId(path.last);
      return highlightId == null
          ? _story(storyId)
          : HighlightLink(highlightId, firstId: storyId);
    }

    switch (path) {
      case ['share', _, ...]:
        return ShareLink(Uri.https('www.instagram.com', uri.path));
      case ['stories', 'highlights', final id, ...]:
        return _isNumber(id) ? HighlightLink(id) : null;
      case ['stories', final username, final id, ...]:
        return _story(id, username);
      case ['p' || 'reel' || 'reels' || 'tv', final code, ...]:
      case [_, 'p' || 'reel' || 'reels' || 'tv', final code, ...]:
        return _isShortcode(code) ? PostLink(code) : null;
      default:
        return null;
    }
  }

  static InstagramLink? _story(String id, [String? username]) =>
      _isNumber(id) ? StoryLink(id, username: username) : null;

  /// The code is the text `highlight:<id>` in base 64.
  static String? _decodeHighlightId(String code) {
    try {
      final text = utf8.decode(base64.decode(base64.normalize(code)));
      return RegExp(r'^highlight:(\d+)$').firstMatch(text)?.group(1);
    } on FormatException {
      return null;
    }
  }

  static bool _isNumber(String value) => RegExp(r'^\d+$').hasMatch(value);

  static bool _isShortcode(String value) =>
      RegExp(r'^[A-Za-z0-9_-]{5,}$').hasMatch(value);
}

/// A post, reel or IGTV video.
class PostLink extends InstagramLink {
  const PostLink(this.shortcode);

  final String shortcode;

  static const _alphabet =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';

  /// The shortcode is the numeric media id written in base 64.
  /// Private posts add 28 extra characters that are not part of the id.
  String get mediaId {
    final code = shortcode.length > 28
        ? shortcode.substring(0, shortcode.length - 28)
        : shortcode;
    return code
        .split('')
        .fold(
          BigInt.zero,
          (id, char) =>
              id * BigInt.from(64) + BigInt.from(_alphabet.indexOf(char)),
        )
        .toString();
  }
}

class StoryLink extends InstagramLink {
  const StoryLink(this.mediaId, {this.username});

  final String mediaId;

  /// Unknown when the story was shared from a highlight.
  final String? username;
}

class HighlightLink extends InstagramLink {
  const HighlightLink(this.highlightId, {this.firstId});

  final String highlightId;

  /// The story to show first, if the link points at one.
  final String? firstId;
}

/// A short link that redirects to one of the other kinds.
class ShareLink extends InstagramLink {
  const ShareLink(this.url);

  final Uri url;
}
