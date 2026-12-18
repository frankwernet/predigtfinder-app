import 'package:flutter_test/flutter_test.dart';
import 'package:predigtfinder/predigt_katalog.dart';

void main() {
  const texte = {
    'alt.txt': 'alt.mp4\nAlte Predigt',
    'aktuell.txt': 'aktuell.mp4\nCache',
  };
  const videos = {'alt.txt': 'alt.mp4', 'aktuell.txt': 'aktuell.mp4'};
  PredigtKatalog katalog(int? revision) => PredigtKatalog.fromJson({
    'sync_revision': ?revision,
    'predigten': [
      {'datei': 'aktuell.txt', 'video': 'aktuell.mp4'},
    ],
  });

  test(
    'übernimmt einen alten Katalog und entfernt fehlende lokale Texte',
    () async {
      final bestand = await katalog(null).ladeBestand(
        lokaleRevision: 0,
        lokaleTexte: texte,
        lokaleVideos: videos,
        herunterladen: (_) async => throw StateError('Cache muss genügen'),
      );
      expect(bestand, {'aktuell.txt': texte['aktuell.txt']});
      expect(texte, contains('alt.txt'));
    },
  );

  test('lädt vorhandene Texte bei höherer Revision einmal neu', () async {
    final aktuell = katalog(2);
    final neu = await aktuell.ladeBestand(
      lokaleRevision: 1,
      lokaleTexte: texte,
      lokaleVideos: videos,
      herunterladen: (name) async {
        expect(name, 'aktuell.txt');
        return 'aktuell.mp4\nAktualisiert';
      },
    );
    expect(neu, {'aktuell.txt': 'aktuell.mp4\nAktualisiert'});
    expect(
      await aktuell.ladeBestand(
        lokaleRevision: 2,
        lokaleTexte: neu,
        lokaleVideos: aktuell.videos,
        herunterladen: (_) async =>
            throw StateError('Revision ist schon übernommen'),
      ),
      neu,
    );
  });

  test('verwirft fehlerhafte Downloads und ältere Kataloge', () async {
    for (final (remote, lokal) in [(2, 1), (1, 2)]) {
      await expectLater(
        katalog(remote).ladeBestand(
          lokaleRevision: lokal,
          lokaleTexte: texte,
          lokaleVideos: videos,
          herunterladen: (_) async => 'falsch.mp4\nFalscher Text',
        ),
        throwsFormatException,
      );
      expect(texte, contains('alt.txt'));
    }
  });

  test('verwirft leere Kataloge und doppelte Dateinamen', () {
    expect(
      () => PredigtKatalog.fromJson({'predigten': []}),
      throwsFormatException,
    );
    expect(
      () => PredigtKatalog.fromJson({
        'predigten': List.filled(2, {'datei': 'a.txt', 'video': 'a.mp4'}),
      }),
      throwsFormatException,
    );
  });
}
