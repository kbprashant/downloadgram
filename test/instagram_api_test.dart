import 'dart:convert';

import 'package:downloadgram/models/instagram_link.dart';
import 'package:downloadgram/models/media_post.dart';
import 'package:downloadgram/services/instagram_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _media(String pk, {bool video = false}) => {
  'pk': pk,
  'user': {'username': 'alice'},
  'image_versions2': {
    'candidates': [
      {'url': 'https://cdn/$pk-small.jpg', 'width': 640},
      {'url': 'https://cdn/$pk-large.jpg', 'width': 1080},
    ],
  },
  if (video)
    'video_versions': [
      {'url': 'https://cdn/$pk.mp4', 'type': 101},
    ],
};

String _page(Object? media) =>
    '<html><script type="application/json" data-sjs>'
    '${jsonEncode({
      'require': [
        {'if_not_gated_logged_out': media},
      ],
    })}'
    '</script></html>';

const _post = PostLink('Chunk8-jurw');

Matcher _fails({required bool needsLogin}) => throwsA(
  isA<InstagramException>().having(
    (e) => e.needsLogin,
    'needsLogin',
    needsLogin,
  ),
);

void main() {
  test('public posts load without sending the login session', () async {
    final requests = <http.Request>[];
    final api = InstagramApi(
      MockClient((request) async {
        requests.add(request);
        return http.Response(_page(_media('1', video: true)), 200);
      }),
    );

    final post = await api.fetchPost(_post, cookies: 'sessionid=secret');

    expect(post.username, 'alice');
    expect(post.items.single.type, MediaType.video);
    expect(post.items.single.url, 'https://cdn/1.mp4');
    expect(post.items.single.fileName, 'alice_1.mp4');
    expect(requests.single.headers, isNot(contains('Cookie')));
  });

  test('carousels return every item at full size', () async {
    final carousel = {
      ..._media('0'),
      'carousel_media': [_media('1'), _media('2', video: true)],
    };
    final api = InstagramApi(
      MockClient((_) async => http.Response(_page(carousel), 200)),
    );

    final items = (await api.fetchPost(_post)).items;

    expect(items.map((i) => i.type), [MediaType.photo, MediaType.video]);
    expect(items.first.url, 'https://cdn/1-large.jpg');
    expect(items.first.thumbnailUrl, 'https://cdn/1-small.jpg');
  });

  test('private posts ask for login, then use the session', () async {
    final api = InstagramApi(
      MockClient((request) async {
        if (!request.url.path.startsWith('/api/')) {
          return http.Response(_page(null), 200);
        }
        expect(request.url.host, 'www.instagram.com');
        expect(request.headers['Cookie'], 'sessionid=secret');
        return http.Response(
          jsonEncode({
            'items': [_media('9')],
          }),
          200,
        );
      }),
    );

    await expectLater(api.fetchPost(_post), _fails(needsLogin: true));
    final post = await api.fetchPost(_post, cookies: 'sessionid=secret');
    expect(post.items.single.id, '9');
  });

  /// Instagram with a user 77 (bob) whose current stories are 1, 2 and 3.
  InstagramApi storyApi({required http.Response mediaInfo}) => InstagramApi(
    MockClient((request) async {
      if (request.url.path.endsWith('/info/')) return mediaInfo;
      if (request.url.path == '/stories/bob/') {
        return http.Response('"user":{"id":"77","username":"bob"}', 200);
      }
      expect(request.url.queryParameters['reel_ids'], '77');
      // Without this header Instagram answers with a web page.
      expect(request.headers['Sec-Fetch-Mode'], 'cors');
      return http.Response(
        jsonEncode({
          'reels': {
            '77': {
              'items': [_media('1'), _media('2', video: true), _media('3')],
            },
          },
        }),
        200,
      );
    }),
  );

  http.Response storyInfo(String id) => http.Response(
    jsonEncode({
      'items': [
        {
          ..._media(id),
          'user': {'pk': 77, 'username': 'bob'},
        },
      ],
    }),
    200,
  );

  Future<List<String>> storyIds(InstagramApi api, String id) async {
    final link = StoryLink(id, username: 'bob');
    final post = await api.fetchPost(link, cookies: 'c');
    return [for (final item in post.items) item.id];
  }

  test('a story link shows all stories, the linked one first', () async {
    expect(await storyIds(storyApi(mediaInfo: storyInfo('2')), '2'), [
      '2',
      '1',
      '3',
    ]);
  });

  test('stories load even if the linked one has no details', () async {
    final api = storyApi(mediaInfo: http.Response('{}', 404));
    expect(await storyIds(api, '3'), ['3', '1', '2']);
  });

  test('a story that is no longer current is shown alone', () async {
    expect(await storyIds(storyApi(mediaInfo: storyInfo('9')), '9'), ['9']);
  });

  test('highlights return photo and video stories', () async {
    final api = InstagramApi(
      MockClient(
        (_) async => http.Response(
          jsonEncode({
            'reels': {
              'highlight:5': {
                'user': {'username': 'bob'},
                'items': [_media('1'), _media('2', video: true)],
              },
            },
          }),
          200,
        ),
      ),
    );

    final post = await api.fetchPost(const HighlightLink('5'), cookies: 'c');
    expect(post.username, 'bob');
    expect(post.items, hasLength(2));
  });

  test('explains login, limit and missing media errors', () async {
    Future<void> check(int status, String body, {required bool needsLogin}) =>
        expectLater(
          InstagramApi(MockClient((_) async => http.Response(body, status)))
              .fetchPost(const StoryLink('1'), cookies: 'c'),
          _fails(needsLogin: needsLogin),
        );

    await check(403, '{"message":"login_required"}', needsLogin: true);
    await check(400, '{"message":"checkpoint_required"}', needsLogin: false);
    await check(
      401,
      '{"message":"Please wait a few minutes","require_login":true}',
      needsLogin: true,
    );
    await check(429, '', needsLogin: false);
    await check(404, '{}', needsLogin: false);
    await check(200, '{"items":[]}', needsLogin: false);
    await check(200, '<html>', needsLogin: false);
  });
}
