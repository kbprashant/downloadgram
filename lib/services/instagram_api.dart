import 'dart:convert';
import 'dart:isolate';

import 'package:collection/collection.dart';
import 'package:http/http.dart' as http;

import '../models/instagram_link.dart';
import '../models/media_post.dart';
import 'instagram_parser.dart';

/// An error with a message that can be shown to the user as it is.
class InstagramException implements Exception {
  const InstagramException(this.message, {this.needsLogin = false});

  final String message;
  final bool needsLogin;

  @override
  String toString() => message;
}

/// The media is gone, or this account is not allowed to see it.
class MediaUnavailableException extends InstagramException {
  const MediaUnavailableException(super.message);
}

/// Finds the photos and videos behind an Instagram link.
class InstagramApi {
  InstagramApi(this._client);

  final http.Client _client;

  /// Instagram leaves reel videos out of its mobile page, so we ask for the
  /// desktop one. The login page uses the same value to keep sessions stable.
  static const userAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36';

  static const _host = 'www.instagram.com';

  // Instagram uses the Sec-Fetch headers to decide what to send back. With the
  // wrong ones, its API returns a web page instead of data.
  static const _pageHeaders = {
    'Accept': 'text/html',
    'Sec-Fetch-Dest': 'document',
    'Sec-Fetch-Mode': 'navigate',
    'Sec-Fetch-Site': 'none',
  };
  static const _apiHeaders = {
    'Accept': '*/*',
    'Sec-Fetch-Dest': 'empty',
    'Sec-Fetch-Mode': 'cors',
    'Sec-Fetch-Site': 'same-origin',
    // The same values Instagram's own website sends.
    'X-IG-App-ID': '936619743392459',
    'X-ASBD-ID': '359341',
    'X-IG-WWW-Claim': '0',
    'Origin': 'https://$_host',
    'Referer': 'https://$_host/',
  };

  /// [cookies] is the login session. It is only used when the link
  /// cannot be opened publicly.
  Future<MediaPost> fetchPost(InstagramLink link, {String? cookies}) async {
    switch (link) {
      case ShareLink(:final url):
        final target = InstagramLink.parse('${await _resolveRedirect(url)}');
        if (target == null || target is ShareLink) throw _unavailable;
        return fetchPost(target, cookies: cookies);

      case PostLink(:final shortcode, :final mediaId):
        return await _fetchPublicPost(shortcode) ??
            parseMedia([await _fetchMediaInfo(mediaId, cookies)]) ??
            (throw _unavailable);

      case StoryLink():
        return _fetchStory(link, cookies);

      case HighlightLink(:final highlightId, :final firstId):
        return _fetchReel('highlight:$highlightId', cookies, firstId: firstId);
    }
  }

  /// Returns all current stories of the person, the linked one first.
  Future<MediaPost> _fetchStory(StoryLink link, String? cookies) async {
    Map<String, dynamic>? story;
    try {
      story = await _fetchMediaInfo(link.mediaId, cookies);
    } on MediaUnavailableException {
      if (link.username == null) rethrow;
    }
    final ownerId =
        story?['user']?['pk'] ??
        await _fetchStoryOwnerId(link.username, cookies);

    try {
      final reel = await _fetchReel('$ownerId', cookies, firstId: link.mediaId);
      if (reel.items.first.id == link.mediaId) return reel;
    } on MediaUnavailableException {
      // Fall back to the linked story below.
    }
    return parseMedia([?story]) ?? (throw _unavailable);
  }

  /// [reelId] is a user id for current stories, or `highlight:<id>`.
  Future<MediaPost> _fetchReel(
    String reelId,
    String? cookies, {
    String? firstId,
  }) async {
    final json = await _getJson('/api/v1/feed/reels_media/', cookies, {
      'reel_ids': reelId,
    });
    final reel = json['reels']?[reelId];
    final stories = reel?['items'] as List? ?? [];
    bool isFirst(dynamic story) => '${story['pk']}' == firstId;

    return parseMedia([
          ...stories.where(isFirst),
          ...stories.whereNot(isFirst),
        ], owner: reel?['user']?['username'] as String?) ??
        (throw _unavailable);
  }

  Future<String> _fetchStoryOwnerId(String? username, String? cookies) async {
    final response = await _get(Uri.https(_host, '/stories/$username/'), {
      ..._pageHeaders,
      'Cookie': ?cookies,
    }, followRedirects: false);
    return parseStoryOwnerId(response.body) ?? (throw _unavailable);
  }

  Future<MediaPost?> _fetchPublicPost(String shortcode) async {
    final response = await _get(
      Uri.https(_host, '/p/$shortcode/'),
      _pageHeaders,
    );
    if (response.statusCode != 200) return null;

    // The page is close to 1 MB, so parse it off the UI thread.
    final html = utf8.decode(response.bodyBytes, allowMalformed: true);
    return Isolate.run(() => parsePostPage(html));
  }

  Future<Map<String, dynamic>> _fetchMediaInfo(
    String mediaId,
    String? cookies,
  ) async {
    final json = await _getJson('/api/v1/media/$mediaId/info/', cookies);
    final items = json['items'] as List? ?? [];
    return items.isEmpty ? throw _unavailable : items.first;
  }

  /// Calls Instagram's web API as the logged-in user.
  Future<Map<String, dynamic>> _getJson(
    String path,
    String? cookies, [
    Map<String, String>? query,
  ]) async {
    if (cookies == null) {
      throw const InstagramException(
        'This may be private, removed or temporarily limited by Instagram. '
        'Log in to try with your account.',
        needsLogin: true,
      );
    }

    final response = await _get(Uri.https(_host, path, query), {
      ..._apiHeaders,
      'Cookie': cookies,
    }, followRedirects: false);

    if (response.statusCode != 200) throw _explainFailure(response);
    try {
      // Highlights can be several MB, so decode off the UI thread.
      final body = response.body;
      return await Isolate.run(() => jsonDecode(body) as Map<String, dynamic>);
    } on FormatException {
      throw const InstagramException(
        'Instagram sent a web page instead of the media. Please try again.',
      );
    }
  }

  InstagramException _explainFailure(http.Response response) {
    final body = response.body;
    final redirect = response.headers['location'] ?? '';

    if (body.contains('checkpoint_required') ||
        body.contains('challenge_required') ||
        redirect.contains('/challenge')) {
      return const InstagramException(
        'Instagram wants to verify your account. Open the Instagram app, '
        'finish the check, then try again.',
      );
    }
    // Instagram also answers "require_login" when it ignores a session.
    if (response.isRedirect ||
        response.statusCode == 401 ||
        body.contains('login_required') ||
        body.contains('require_login')) {
      return InstagramException(
        'Instagram did not accept your login. Log in again. If this keeps '
        'happening, wait a while first. ${_reason(response)}',
        needsLogin: true,
      );
    }
    if (response.statusCode == 429) {
      return const InstagramException(
        'Instagram is limiting requests. Please wait a while and try again.',
      );
    }
    return MediaUnavailableException(
      '${_unavailable.message} ${_reason(response)}',
    );
  }

  /// Instagram's own explanation, so that problems can be diagnosed.
  String _reason(http.Response response) {
    final message = RegExp(r'"message"\s*:\s*"([^"]*)"')
        .firstMatch(response.body)
        ?.group(1);
    return '(Instagram: ${message ?? 'no reason given'}, '
        'code ${response.statusCode})';
  }

  Future<Uri> _resolveRedirect(Uri url) async {
    final response = await _get(url, const {});
    return response is http.BaseResponseWithUrl
        ? (response as http.BaseResponseWithUrl).url
        : url;
  }

  Future<http.Response> _get(
    Uri url,
    Map<String, String> headers, {
    bool followRedirects = true,
  }) async {
    final request = http.Request('GET', url)
      ..followRedirects = followRedirects
      ..headers.addAll({
        'User-Agent': userAgent,
        'Accept-Language': 'en-US,en;q=0.9',
        ...headers,
      });
    try {
      return await _send(request).timeout(const Duration(seconds: 30));
    } on Exception {
      throw const InstagramException(
        'Could not reach Instagram. Check your connection and try again.',
      );
    }
  }

  Future<http.Response> _send(http.Request request) async =>
      http.Response.fromStream(await _client.send(request));

  static const _unavailable = MediaUnavailableException(
    'This media is unavailable. It may have been removed or expired, '
    'or your account may not be allowed to see it.',
  );
}
