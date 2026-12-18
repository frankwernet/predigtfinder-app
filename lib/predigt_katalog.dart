class PredigtKatalog {
  const PredigtKatalog._(this.revision, this.videos);

  final int revision;
  final Map<String, String> videos;

  factory PredigtKatalog.fromJson(Object? daten) {
    if (daten is! Map || daten['predigten'] is! List) {
      throw const FormatException('Ungültiges Predigtverzeichnis');
    }
    final revision = daten['sync_revision'] ?? 0;
    if (revision is! int || revision < 0) {
      throw const FormatException('Ungültige Synchronisierungsrevision');
    }
    final videos = <String, String>{};
    for (final eintrag in daten['predigten'] as List) {
      if (eintrag is! Map ||
          !_dateiname(eintrag['datei'], '.txt') ||
          !_dateiname(eintrag['video'], '.mp4') ||
          videos.containsKey(eintrag['datei'])) {
        throw const FormatException('Ungültiger oder doppelter Predigteintrag');
      }
      videos[eintrag['datei'] as String] = eintrag['video'] as String;
    }
    if (videos.isEmpty) {
      throw const FormatException('Leeres Predigtverzeichnis');
    }
    return PredigtKatalog._(revision, Map.unmodifiable(videos));
  }

  static bool _dateiname(Object? name, String endung) =>
      name is String &&
      name.toLowerCase().endsWith(endung) &&
      !name.contains('/') &&
      !name.contains('\\');

  Future<Map<String, String>> ladeBestand({
    required int lokaleRevision,
    required Map<String, String> lokaleTexte,
    required Map<String, String> lokaleVideos,
    required Future<String> Function(String) herunterladen,
    void Function()? fortschritt,
  }) async {
    if (revision < lokaleRevision) {
      throw const FormatException('Veraltete Synchronisierungsrevision');
    }
    final neuLaden = revision > lokaleRevision;
    final bestand = <String, String>{};
    final fehlt = <MapEntry<String, String>>[];
    for (final eintrag in videos.entries) {
      final lokal = lokaleTexte[eintrag.key];
      if (!neuLaden &&
          lokal != null &&
          lokal.trim().isNotEmpty &&
          lokaleVideos[eintrag.key] == eintrag.value) {
        bestand[eintrag.key] = lokal;
        fortschritt?.call();
      } else {
        fehlt.add(eintrag);
      }
    }
    const parallel = 6;
    for (var start = 0; start < fehlt.length; start += parallel) {
      await Future.wait(
        fehlt.skip(start).take(parallel).map((eintrag) async {
          final inhalt = await herunterladen(eintrag.key);
          final kopf = inhalt
              .split(RegExp(r'\r?\n'))
              .first
              .replaceFirst('\uFEFF', '')
              .trim();
          if (kopf != eintrag.value || inhalt.trim() == kopf) {
            throw FormatException('Ungültiger Predigttext: ${eintrag.key}');
          }
          bestand[eintrag.key] = inhalt;
          fortschritt?.call();
        }),
      );
    }
    return bestand;
  }
}
