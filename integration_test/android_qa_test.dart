// Android QA: version 1.0.3+26, without artificial YouTube views.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:predigtfinder/main.dart' as app;

Future<void> until(WidgetTester tester, bool Function() condition,
    String description, {Duration timeout = const Duration(minutes: 8)}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 250));
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
  fail('Timeout: $description');
}

int wordCount(String text, String word) => text.toLowerCase()
    .split(RegExp(r'[^\p{L}\p{M}\p{N}_]+', unicode: true))
    .where((token) => token == word).length;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Build 26: live startup, search, filters, sorting, contact, play controls',
      (tester) async {
    app.main();
    final page = find.byType(app.OneDriveTestPage);
    await until(tester, () => page.evaluate().isNotEmpty, 'App start');
    expect(find.text('PredigtFinder'), findsOneWidget);
    final dynamic state = tester.state(page);

    await until(tester, () => (state.predigtTexte as Map).isNotEmpty,
        'Bundled or cached sermons load');
    await until(tester,
        () => state.githubSyncGesamt > 0 && !state.automatischeSynchronisierungAktiv,
        'Live GitHub catalog sync completes');
    final texts = Map<String, String>.from(state.predigtTexte as Map);
    final initial = List<String>.from(state.predigtDateien as List);
    expect(initial, isNotEmpty);
    expect(initial.every(texts.containsKey), isTrue);
    final storedLabel = texts.length.toString() + ' Predigten gespeichert';
    expect(find.text(storedLabel), findsOneWidget);
    debugPrint('QA: ' + texts.length.toString() + ' loaded sermons');

    await tester.tap(find.text('A–Z'));
    await tester.pump();
    expect(state.sortierungNeuesteZuerst, isFalse);
    final alpha = [...initial]..sort((a,b) => a.toLowerCase().compareTo(b.toLowerCase()));
    expect(List<String>.from(state.sortiertePredigtDateien()), alpha);

    await tester.tap(find.text('Neueste'));
    await tester.pump();
    final dates = Map<String, DateTime>.from(state.predigtDatum as Map);
    final newest = [...initial]..sort((a,b) {
      final x = dates[a], y = dates[b];
      if (x != null && y == null) return -1;
      if (x == null && y != null) return 1;
      final order = x == null || y == null ? 0 : y.compareTo(x);
      return order != 0 ? order : a.toLowerCase().compareTo(b.toLowerCase());
    });
    expect(List<String>.from(state.sortiertePredigtDateien()), newest);

    Future<void> search(String first, {String second = '', bool and = false}) async {
      await tester.tap(find.text('Predigtsuche'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(3));
      await tester.enterText(fields.at(0), first);
      await tester.enterText(fields.at(1), second);
      await tester.enterText(fields.at(2), '');
      await tester.tap(find.text(and ? 'UND' : 'ODER').first);
      await tester.tap(find.text('Predigten suchen'));
      await tester.pumpAndSettle();
      expect(state.sucheAktiv, isTrue);
      final a = first.toLowerCase(), b = second.toLowerCase();
      final expected = texts.entries.where((e) {
        final x = wordCount(e.value, a) > 0;
        if (b.isEmpty) return x;
        final y = wordCount(e.value, b) > 0;
        return and ? x && y : x || y;
      }).map((e) => e.key).toSet();
      expect((state.suchErgebnisse as List).toSet(), expected);
      expect(find.text(expected.length.toString() + ' Treffer'), findsWidgets);
      expect(Map<String, int>.from(state.suchTrefferzahlen as Map),
          {for (final key in expected) key: wordCount(texts[key]!, a) +
            (b.isEmpty ? 0 : wordCount(texts[key]!, b))});

      await tester.tap(find.text('Treffer ↓'));
      await tester.pump();
      final ranked = List<String>.from(state.sortiertePredigtDateien());
      final counts = Map<String, int>.from(state.suchTrefferzahlen as Map);
      for (var i = 1; i < ranked.length; i++) {
        expect(counts[ranked[i-1]]!, greaterThanOrEqualTo(counts[ranked[i]]!));
      }
      await tester.tap(find.text('Predigtsuche'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alle Filter zurücksetzen'));
      await tester.pumpAndSettle();
      expect(state.sucheAktiv, isFalse);
      expect(find.text(storedLabel), findsOneWidget);
      if (find.byType(TextField).evaluate().isNotEmpty) {
        await tester.tap(find.text('Predigtsuche'));
        await tester.pumpAndSettle();
      }
    }

    expect(texts.values.any((t) => wordCount(t, 'gott') > 0), isTrue);
    await search('GOTT');
    await search('Gott', second: 'Jesus', and: true);
    await search('Gott', second: 'Jesus');
    await search('qaunauffindbarxzzq');

    final play = find.byWidgetPredicate((widget) =>
        widget is IconButton && widget.tooltip == 'Video auf YouTube ansehen');
    expect(play, findsWidgets);
    expect(tester.widget<IconButton>(play.first).onPressed, isNotNull);
    await tester.tap(find.byTooltip('Kontakt'));
    await tester.pumpAndSettle();
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('E-Mail'), findsOneWidget);
    await tester.tap(find.text('Schließen'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }, timeout: const Timeout(Duration(minutes: 12)));
}
