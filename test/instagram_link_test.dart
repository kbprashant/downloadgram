import 'package:downloadgram/models/instagram_link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads posts and reels in every link style', () {
    for (final text in [
      'https://www.instagram.com/p/Chunk8-jurw/',
      'https://www.instagram.com/reel/Chunk8-jurw/?igsh=abc',
      'instagram.com/reels/Chunk8-jurw',
      'https://instagram.com/some.user/reel/Chunk8-jurw/',
      'Look at this https://www.instagram.com/tv/Chunk8-jurw/ wow',
    ]) {
      final link = InstagramLink.parse(text);
      expect(link, isA<PostLink>(), reason: text);
      expect((link! as PostLink).shortcode, 'Chunk8-jurw', reason: text);
    }
  });

  test('converts shortcodes to media ids', () {
    expect(const PostLink('aye83DjauH').mediaId, '482584233761418119');
    expect(PostLink('aye83DjauH${'x' * 28}').mediaId, '482584233761418119');
  });

  test('reads stories, highlights and share links', () {
    final story = InstagramLink.parse(
      'https://www.instagram.com/stories/user/3570766765028588805/?utm=1',
    );
    expect((story! as StoryLink).mediaId, '3570766765028588805');

    final shared = InstagramLink.parse(
      'https://www.instagram.com/s/aGln?story_media_id=123_456&igsh=x',
    );
    expect((shared! as StoryLink).mediaId, '123');

    // "aGlnaGxpZ2h0OjE4MDkwOTQ2MDQ4MTIzOTc4" is "highlight:18090946048123978".
    final fromHighlight = InstagramLink.parse(
      'https://www.instagram.com/s/aGlnaGxpZ2h0OjE4MDkwOTQ2MDQ4MTIzOTc4'
      '?story_media_id=2203434081361796546_460563723',
    );
    expect((fromHighlight! as HighlightLink).highlightId, '18090946048123978');
    expect((fromHighlight as HighlightLink).firstId, '2203434081361796546');

    final highlight = InstagramLink.parse(
      'https://www.instagram.com/stories/highlights/18090946048123978/',
    );
    expect((highlight! as HighlightLink).highlightId, '18090946048123978');

    expect(
      InstagramLink.parse('https://www.instagram.com/share/reel/BAabc/'),
      isA<ShareLink>(),
    );
  });

  test('rejects everything else', () {
    for (final text in [
      '',
      'hello',
      'https://www.instagram.com/someuser/',
      'https://www.instagram.com/stories/someuser/',
      'https://example.com/p/Chunk8-jurw/',
      'https://notinstagram.com/p/Chunk8-jurw/',
      'https://evil.com/?u=instagram.com/p/Chunk8-jurw/',
    ]) {
      expect(InstagramLink.parse(text), isNull, reason: text);
    }
  });
}
