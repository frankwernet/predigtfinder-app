# predigtfinder

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
## Zentrale Neusynchronisierung

Im Datenrepository `frankwernet/predigtfinder` die Datei `predigten.json`
bearbeiten. Für einen vollständigen Neuabgleich den Wert `sync_revision` auf
oberster Ebene ergänzen oder erhöhen. Beim ersten Anstoß ist der Wert `1`.
Bei späteren Anstößen die zuletzt veröffentlichte Zahl um eins erhöhen.
Textdateien und Verzeichnis zusammen veröffentlichen.

Die App prüft beim Start, bei Rückkehr in den Vordergrund und alle 30 Minuten
bei laufender App. Während eine Predigt angezeigt wird, wartet der Abgleich
bis zum nächsten Prüftermin. Geräte ohne Internetverbindung holen die Änderung
bei einer späteren erfolgreichen Prüfung nach.

Nach einem erfolgreichen Abgleich entfernt die App Predigten, die im zentralen
Verzeichnis fehlen, auch aus der Offline-Bibliothek. Eine höhere Revision lädt
außerdem vorhandene Texte erneut. Bei einem Fehler bleibt der gespeicherte
Bestand verfügbar und der Neuabgleich wird erneut versucht.
