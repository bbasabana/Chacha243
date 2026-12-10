import 'package:chacha243/ui/about_screen.dart';
import 'package:chacha243/ui/share_card.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Le partage envoie vers le magasin du téléphone : Google Play sur Android, l'App Store sur iPhone.
void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('sur Android, le texte du partage donne le lien Google Play et le site', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final t = shareText(const ShareInfo.invite(), number: '482913');
    expect(t, contains(AboutScreen.playUrl));
    expect(t, contains('https://chacha243.app'));
    expect(AboutScreen.storeName, 'Google Play');
  });

  test('sur iPhone, jamais le lien Google Play : l\'App Store, ou le site en attendant son lien', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    for (final i in const [
      ShareInfo.invite(),
      ShareInfo.flight(win: true, year: 2027, score: 105930, seconds: 12600, medals: 41),
      ShareInfo.flight(win: false, year: 1987, score: 48210, seconds: 2460, medals: 17),
    ]) {
      final t = shareText(i);
      expect(t, isNot(contains('play.google.com')), reason: t);
      expect(t, contains('https://chacha243.app'), reason: t);
      if (AboutScreen.appStoreUrl.isNotEmpty) expect(t, contains(AboutScreen.appStoreUrl), reason: t);
    }
    expect(AboutScreen.storeName, 'App Store');
  });
}
