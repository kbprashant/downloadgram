import 'package:downloadgram/main.dart';
import 'package:downloadgram/models/instagram_link.dart';
import 'package:downloadgram/models/media_post.dart';
import 'package:downloadgram/providers/providers.dart';
import 'package:downloadgram/services/gallery_store.dart';
import 'package:downloadgram/services/instagram_api.dart';
import 'package:downloadgram/services/media_saver.dart';
import 'package:downloadgram/services/session_store.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_manager/photo_manager.dart';

class _FakeApi implements InstagramApi {
  @override
  Future<MediaPost> fetchPost(InstagramLink link, {String? cookies}) async {
    if (link is StoryLink) {
      throw const InstagramException('Private', needsLogin: true);
    }
    return MediaPost(
      username: 'alice',
      items: [
        for (var id = 1; id <= 2; id++)
          MediaItem(
            id: '$id',
            type: MediaType.photo,
            url: '',
            thumbnailUrl: 'https://cdn/$id.jpg',
            fileName: '$id.jpg',
          ),
      ],
    );
  }
}

class _FakeSaver implements MediaSaver {
  final saved = <String>[];

  @override
  Future<void> save(
    MediaItem item, {
    required void Function(double progress) onProgress,
  }) async {
    onProgress(0.5);
    saved.add(item.id);
  }
}

class _LoggedOutStore implements SessionStore {
  @override
  Future<String?> read() async => null;

  @override
  Future<String?> saveFromWebView() async => null;

  @override
  Future<void> clear() async {}
}

class _FakeGallery implements GalleryStore {
  var media = <AssetEntity>[];
  var earlierMedia = <AssetEntity>[];
  var hasAccess = true;

  @override
  Future<List<AssetEntity>> load() async => [
    ...media,
    if (hasAccess) ...earlierMedia,
  ];

  @override
  Future<bool> hasFullAccess() async => hasAccess;

  @override
  Future<bool> requestAccess() async => hasAccess = true;

  @override
  Future<void> openSettings() async {}
}

void main() {
  final saver = _FakeSaver();
  var gallery = _FakeGallery();

  /// Stands in for MainActivity.kt.
  String? sharedText;
  setUp(() {
    sharedText = null;
    saver.saved.clear();
    gallery = _FakeGallery();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('app.downloadgram/links'),
          (_) async => sharedText,
        );
  });

  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          instagramApiProvider.overrideWithValue(_FakeApi()),
          mediaSaverProvider.overrideWithValue(saver),
          sessionStoreProvider.overrideWithValue(_LoggedOutStore()),
          galleryStoreProvider.overrideWithValue(gallery),
        ],
        child: const DownloadgramApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openLink(WidgetTester tester, String link) async {
    await openApp(tester);
    await tester.enterText(find.byType(CupertinoTextField), link);
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pumpAndSettle();
  }

  /// What MainActivity.kt does when the app opens with a new copied text.
  Future<void> copy(WidgetTester tester, String text) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'app.downloadgram/links',
      const StandardMethodCodec().encodeMethodCall(
        MethodCall('onCopiedText', text),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows a copied link, then saves only what is chosen', (
    tester,
  ) async {
    await openApp(tester);
    await copy(tester, 'https://www.instagram.com/p/Chunk8-jurw/');
    expect(find.text('@alice'), findsOneWidget);
    expect(saver.saved, isEmpty);

    await tester.tap(find.byIcon(CupertinoIcons.arrow_down).first);
    await tester.pumpAndSettle();
    expect(saver.saved, ['1']);
  });

  testWidgets('ignores copied text it cannot use', (tester) async {
    await openApp(tester);
    await copy(tester, 'https://www.instagram.com/someuser/');
    expect(find.text('Save from Instagram'), findsOneWidget);
    expect(saver.saved, isEmpty);
  });

  testWidgets('saves everything with "Save all"', (tester) async {
    await openLink(tester, 'https://www.instagram.com/p/Chunk8-jurw/');
    await tester.tap(find.text('Save all 2'));
    await tester.pumpAndSettle();
    expect(saver.saved, ['1', '2']);
    expect(find.bySemanticsLabel('Saved'), findsNWidgets(2));
  });

  testWidgets('opens a link shared from Instagram', (tester) async {
    sharedText = 'https://www.instagram.com/reel/Chunk8-jurw/';
    await openApp(tester);
    expect(find.text('@alice'), findsOneWidget);
  });

  testWidgets('offers login with a warning for private media', (tester) async {
    await openLink(tester, 'https://www.instagram.com/stories/bob/123/');
    await tester.tap(find.text('Log in to Instagram'));
    await tester.pumpAndSettle();
    expect(find.textContaining('may restrict'), findsOneWidget);
  });

  testWidgets('explains unsupported links', (tester) async {
    await openLink(tester, 'https://example.com');
    expect(find.textContaining('Paste a link to'), findsOneWidget);
    expect(find.text('Log in to Instagram'), findsNothing);
  });

  testWidgets('gallery tab shows saved media', (tester) async {
    await openApp(tester);
    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing saved yet'), findsOneWidget);
    expect(find.byType(CupertinoTextField), findsNothing);

    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();
    gallery.media = [
      AssetEntity(id: '1', typeInt: 1, width: 10, height: 10),
      AssetEntity(id: '2', typeInt: 2, width: 10, height: 10),
    ];
    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Saved photo'), findsOneWidget);
    expect(find.bySemanticsLabel('Saved video'), findsOneWidget);
  });

  testWidgets('shows downloads from before a reinstall', (tester) async {
    gallery
      ..hasAccess = false
      ..earlierMedia = [
        AssetEntity(id: '1', typeInt: 1, width: 10, height: 10),
      ];
    await openApp(tester);
    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing saved yet'), findsOneWidget);

    await tester.tap(find.text('Show earlier downloads'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Saved photo'), findsOneWidget);
    expect(find.text('Show earlier downloads'), findsNothing);
  });
}
