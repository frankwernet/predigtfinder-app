import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'zentraler_abgleich.dart';

const _speicherschluessel = 'predigtfinder_github_abgleich_token';

Future<void> zeigeZentralenAbgleich(
  BuildContext context,
  FlutterSecureStorage speicher,
) async {
  String? token;
  try {
    token = await speicher.read(key: _speicherschluessel);
  } on Exception {
    // Bei nicht verfügbarem Gerätespeicher bleibt die einmalige Eingabe möglich.
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _AbgleichDialog(speicher: speicher, token: token),
  );
}

class _AbgleichDialog extends StatefulWidget {
  const _AbgleichDialog({required this.speicher, required this.token});

  final FlutterSecureStorage speicher;
  final String? token;

  @override
  State<_AbgleichDialog> createState() => _AbgleichDialogState();
}

class _AbgleichDialogState extends State<_AbgleichDialog> {
  late final _token = TextEditingController(text: widget.token);
  late bool _gespeichert = widget.token != null;
  late bool _merken = _gespeichert;
  bool _laeuft = false;
  bool _unklar = false;
  int? _revision;
  String? _meldung;

  @override
  void dispose() {
    _token.dispose();
    super.dispose();
  }

  Future<void> _ausloesen() async {
    final token = _token.text.trim();
    if (_laeuft || _unklar || _revision != null || token.isEmpty) return;
    setState(() {
      _laeuft = true;
      _meldung = null;
    });
    final client = http.Client();
    try {
      final revision = await ZentralerAbgleich(client).ausloesen(token);
      if (!mounted) return;
      setState(() => _revision = revision);
      try {
        if (_merken) {
          await widget.speicher.write(key: _speicherschluessel, value: token);
        } else if (_gespeichert) {
          await widget.speicher.delete(key: _speicherschluessel);
        }
      } on Exception {
        _meldung = 'Der gespeicherte Token konnte auf diesem Gerät nicht aktualisiert werden.';
      }
    } on ZentralerAbgleichFehler catch (fehler) {
      if (!mounted) return;
      _meldung = fehler.meldung;
      _unklar = fehler.ausgangUnklar;
    } finally {
      client.close();
      if (mounted) setState(() => _laeuft = false);
    }
  }

  Future<void> _tokenEntfernen() async {
    if (_laeuft || !_gespeichert) return;
    setState(() {
      _laeuft = true;
      _meldung = null;
    });
    try {
      await widget.speicher.delete(key: _speicherschluessel);
      if (!mounted) return;
      _token.clear();
      _merken = false;
      _gespeichert = false;
    } on Exception {
      _meldung = 'Der gespeicherte Token konnte nicht entfernt werden.';
    } finally {
      if (mounted) setState(() => _laeuft = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: !_laeuft,
    child: AlertDialog(
      scrollable: true,
      title: const Text('Zentrale Neusynchronisierung'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_revision case final revision?)
            Text(
              'GitHub hat Revision $revision gespeichert. Nach der Veröffentlichung '
              'laden die Geräte ihre Bibliothek beim nächsten Online-Abgleich neu.',
            )
          else ...[
            const Text(
              'Alle Geräte laden ihre Offline-Bibliothek beim nächsten Online-Abgleich neu. '
              'Dafür ist ein GitHub-Token mit Schreibrecht für das PredigtFinder-Datenrepository erforderlich.',
            ),
            TextField(
              controller: _token,
              enabled: !_laeuft,
              decoration: const InputDecoration(labelText: 'GitHub-Token'),
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              onChanged: (_) => setState(() {}),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Token auf diesem Gerät merken'),
              value: _merken,
              onChanged: _laeuft
                  ? null
                  : (wert) => setState(() => _merken = wert!),
            ),
            if (_gespeichert)
              TextButton(
                onPressed: _laeuft ? null : _tokenEntfernen,
                child: const Text('Gespeicherten Token entfernen'),
              ),
          ],
          if (_laeuft) const LinearProgressIndicator(),
          if (_meldung case final meldung?)
            Semantics(liveRegion: true, child: Text(meldung)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _laeuft ? null : () => Navigator.pop(context),
          child: Text(_revision == null ? 'Abbrechen' : 'Schließen'),
        ),
        if (_revision == null)
          FilledButton(
            onPressed: _laeuft || _unklar || _token.text.trim().isEmpty
                ? null
                : _ausloesen,
            child: const Text('Jetzt auslösen'),
          ),
      ],
    ),
  );
}
