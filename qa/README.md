# Android QA – PredigtFinder 1.0.3 (Build 26)

Basis: f8c933be409c27d11cc3772cf2f1b8d285ddd27a (Release 1.0.3+26). Ausschließlich Test- und Dev-Dependency-Änderungen; keine Veröffentlichung, keine Änderungen an lib/, android/ oder ios/.

## Automatisierte Tests
- GitHub Actions: Android API 33 und 35, Debug-Build aus diesem Quellstand.
- Echter Start der Flutter-App auf dem Emulator; Laden der Daten und Abschluss des GitHub-Syncs; A–Z und Neueste; exakte Groß-/Kleinschreibung-unabhängige Suche, UND/ODER, Trefferzahl und Rangfolge, kein Treffer, Filter-Reset; Play-Schaltfläche und Kontaktdialog.
- Katalogaudit: tatsächlicher Download aller gelisteten TXT-Dateien, Zuordnung der ersten Zeile zum Video, doppelte Dateinamen und syntaktische YouTube-Link-Validierung.
- Export: Katalog JSON, Flutter-Version, Integrationstestprotokoll und Android-Logcat.

## Ausführen
GitHub Actions > PredigtFinder Android QA. Der Push auf qa/android-build-26 löst ihn aus, sofern GitHub Actions die Ausführung zulässt.
Auf einem Android-Emulator (Flutter stable mit Dart >= 3.13.7):
```
flutter pub get
flutter test integration_test/android_qa_test.dart -d emulator-5554
python3 qa/catalog_audit.py
```

Der alte test/widget_test.dart bezieht sich auf V0.1 und ist nicht Bestandteil des gezielten Build-26-Laufs. Er wird separat bei der nächsten Regressionstest-Erweiterung ersetzt. Der QA-Build ist nicht byteidentisch mit dem bereits im Store signierten AAB. Für das tatsächliche Store-Artefakt zusätzlich manuell auf Geräten testen bzw. Google Pre-Launch-Bericht nutzen. Das Audit überprüft keine tatsächliche Wiedergabe/Regionalsperren auf YouTube; die Kontaktaktion öffnet keine externen Dienste. Netzwerkausfall, Schriftgrößen/Insets, Tablets und echte YouTube-Wiedergabe sind noch manuell zu testen. Keine Dummy-Konten, keine automatisierten YouTube-Aufrufe und kein Ersatz für die geschlossene Testphase.

Google-Play-Testphase separat weiterführen und echte Nutzer-Rückmeldungen dokumentieren. Keine automatische Produktionsfreigabe.
