import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:predigtfinder/zentraler_abgleich.dart';

void main() {
  const predigten = [
    {'datei': 'Predigt.txt', 'video': 'Predigt.mp4'},
  ];
  http.Response datei({Map<String, Object>? daten}) => http.Response(
    jsonEncode({
      'sha': 'original-dateistand',
      'encoding': 'base64',
      'content': base64Encode(
        utf8.encode(
          jsonEncode(
            daten ??
                {
                  'sync_revision': 1,
                  'predigten': predigten,
                  'andere_einstellung': true,
                },
          ),
        ),
      ),
    }),
    200,
  );

  test(
    'erhöht nur die Revision und schützt den aktuellen Dateistand',
    () async {
      final methoden = <String>[];
      final client = MockClient((anfrage) async {
        methoden.add(anfrage.method);
        expect(anfrage.url.host, 'api.github.com');
        expect(
          anfrage.url.path,
          '/repos/frankwernet/predigtfinder/contents/predigten.json',
        );
        expect(anfrage.headers['authorization'], 'Bearer test-token');
        expect(anfrage.followRedirects, isFalse);
        if (anfrage.method == 'GET') {
          expect(anfrage.url.queryParameters['ref'], 'main');
          return datei();
        }
        final daten = jsonDecode(anfrage.body) as Map;
        expect(daten['sha'], 'original-dateistand');
        expect(daten['branch'], 'main');
        expect(
          jsonDecode(utf8.decode(base64Decode(daten['content'] as String))),
          {
            'sync_revision': 2,
            'predigten': predigten,
            'andere_einstellung': true,
          },
        );
        return http.Response('{}', 200);
      });
      expect(await ZentralerAbgleich(client).ausloesen('test-token'), 2);
      expect(methoden, ['GET', 'PUT']);
    },
  );

  test(
    'schreibt bei fehlenden Rechten oder ungültigem Verzeichnis nichts',
    () async {
      for (final antwort in [
        http.Response('{}', 403),
        datei(daten: {'predigten': []}),
      ]) {
        final client = MockClient((anfrage) async {
          expect(anfrage.method, 'GET');
          return antwort;
        });
        await expectLater(
          ZentralerAbgleich(client).ausloesen('test-token'),
          throwsA(isA<ZentralerAbgleichFehler>()),
        );
      }
    },
  );

  test('wiederholt einen konfliktbehafteten oder unbestätigten Schreibversuch nicht', () async {
    for (final verbindungUnterbrochen in [false, true]) {
      var schreibversuche = 0;
      final client = MockClient((anfrage) async {
        if (anfrage.method == 'GET') return datei();
        schreibversuche++;
        if (verbindungUnterbrochen) {
          throw http.ClientException('Verbindung abgebrochen');
        }
        return http.Response('{}', 409);
      });
      await expectLater(
        ZentralerAbgleich(client).ausloesen('test-token'),
        throwsA(
          isA<ZentralerAbgleichFehler>().having(
            (fehler) => fehler.ausgangUnklar,
            'Ausgang unklar',
            verbindungUnterbrochen,
          ),
        ),
      );
      expect(schreibversuche, 1);
    }
  });
}
