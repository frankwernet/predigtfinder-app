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

Im Admin-Menü **Zentrale Neusynchronisierung auslösen** wählen und den
Vorgang bestätigen. Dafür einen GitHub Fine-grained Personal Access Token
für das Datenrepository `frankwernet/predigtfinder` mit der
Repository-Berechtigung **Contents: Read and write** verwenden.
Die App kann den Token auf Wunsch im geschützten Gerätespeicher ablegen.

Die App erhöht `sync_revision` in `predigten.json` auf dem Branch `main`.
Sobald GitHub Pages die neue Revision ausliefert, können die Geräte sie
abrufen.

Die App prüft beim Start, bei Rückkehr in den Vordergrund und alle 30 Minuten
bei laufender App. Während eine Predigt angezeigt wird, wartet der Abgleich
bis zum nächsten Prüftermin. Geräte ohne Internetverbindung holen die Änderung
bei einer späteren erfolgreichen Prüfung nach.

Nach einem erfolgreichen Abgleich entfernt die App Predigten, die im zentralen
Verzeichnis fehlen, auch aus der Offline-Bibliothek. Eine höhere Revision lädt
außerdem vorhandene Texte erneut. Bei einem Fehler bleibt der gespeicherte
Bestand verfügbar und der Neuabgleich wird erneut versucht.
