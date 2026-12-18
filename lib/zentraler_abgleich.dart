import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'predigt_katalog.dart';

class ZentralerAbgleichFehler implements Exception {
  const ZentralerAbgleichFehler(this.meldung, {this.ausgangUnklar = false});
  final String meldung;
  final bool ausgangUnklar;
}

class ZentralerAbgleich {
  ZentralerAbgleich(this.client);

  final http.Client client;
  static final _datei = Uri.https(
    'api.github.com',
    '/repos/frankwernet/predigtfinder/contents/predigten.json',
  );
  static const _branch = 'main';

  Future<int> ausloesen(String token) async {
    final antwort = await _anfrage(
      'GET',
      _datei.replace(queryParameters: {'ref': _branch}),
      token,
    );
    if (antwort.statusCode != 200) _apiFehler(antwort.statusCode);

    final int revision;
    final String sha;
    final String inhalt;
    try {
      final datei = jsonDecode(utf8.decode(antwort.bodyBytes));
      if (datei is! Map ||
          datei['sha'] is! String ||
          (datei['sha'] as String).isEmpty ||
          datei['encoding'] != 'base64' ||
          datei['content'] is! String) {
        throw const FormatException('Ungültige GitHub-Dateiantwort');
      }
      sha = datei['sha'] as String;
      final bytes = base64Decode(
        (datei['content'] as String).replaceAll(RegExp(r'\s+'), ''),
      );
      final daten = jsonDecode(utf8.decode(bytes));
      revision = PredigtKatalog.fromJson(daten).revision + 1;
      (daten as Map)['sync_revision'] = revision;
      final json = const JsonEncoder.withIndent('  ').convert(daten);
      inhalt = base64Encode(utf8.encode('$json\n'));
    } on FormatException {
      throw const ZentralerAbgleichFehler(
        'Das zentrale Predigtverzeichnis konnte nicht gelesen werden.',
      );
    }

    final gespeichert = await _anfrage('PUT', _datei, token, {
      'message': 'Zentrale PredigtFinder-Neusynchronisierung ausloesen',
      'content': inhalt,
      'sha': sha,
      'branch': _branch,
    });
    if (gespeichert.statusCode >= 500) {
      throw const ZentralerAbgleichFehler(
        'GitHub hat die Änderung nicht bestätigt. Prüfe die Revision vor einem weiteren Versuch.',
        ausgangUnklar: true,
      );
    }
    if (gespeichert.statusCode != 200) _apiFehler(gespeichert.statusCode);
    return revision;
  }

  Future<http.Response> _anfrage(
    String methode,
    Uri adresse,
    String token, [
    Map<String, String>? daten,
  ]) async {
    final anfrage = http.Request(methode, adresse)
      ..followRedirects = false
      ..headers.addAll({
        'Accept': 'application/vnd.github+json',
        'Authorization': 'Bearer $token',
        'X-GitHub-Api-Version': '2022-11-28',
      });
    if (daten != null) {
      anfrage.headers['Content-Type'] = 'application/json';
      anfrage.body = jsonEncode(daten);
    }
    try {
      return await (() async => http.Response.fromStream(
        await client.send(anfrage),
      ))().timeout(const Duration(seconds: 20));
    } on Exception {
      throw ZentralerAbgleichFehler(
        methode == 'PUT'
            ? 'GitHub hat die Änderung nicht bestätigt. Prüfe die Revision vor einem weiteren Versuch.'
            : 'Das zentrale Predigtverzeichnis ist gerade nicht erreichbar.',
        ausgangUnklar: methode == 'PUT',
      );
    }
  }

  Never _apiFehler(int status) =>
      throw ZentralerAbgleichFehler(switch (status) {
        401 => 'GitHub hat den Token abgelehnt. Prüfe, ob er noch gültig ist.',
        403 || 404 => 'Prüfe, ob der Token Schreibrechte für das PredigtFinder-Datenrepository hat.',
        409 || 422 => 'GitHub hat die Änderung abgelehnt. Prüfe das Datenrepository vor einem weiteren Versuch.',
        _ => 'GitHub hat die Anfrage mit HTTP $status beantwortet.',
      });
}
