import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cartellaviva/features/documenti/model/documento.dart';
import 'package:cartellaviva/features/documenti/view/scelta_categoria.dart';

final categorie = [
  Categoria(id: 'b', nome: 'Bollette'),
  Categoria(id: 'd', nome: 'Documenti Identità', isSensibile: true),
  Categoria(id: 's', nome: 'Scuola'),
];

Widget pagina({required Size size, bool puoCreare = true, ValueChanged<Categoria>? onScelta}) => MediaQuery(
      data: MediaQueryData(size: size),
      child: MaterialApp(
        home: Scaffold(
          body: SceltaCategoria(categorie: categorie, valore: 'b', puoCreare: puoCreare, onScelta: onScelta ?? (_) {}),
        ),
      ),
    );

void main() {
  test('la ricerca ignora maiuscole e accenti', () {
    expect(normalizzaRicerca(' Identità '), 'identita');
    expect(normalizzaRicerca('PERCHÉ'), 'perche');
  });

  testWidgets('sul web: ricerca in cima, "Crea nuova categoria" sotto, elenco filtrato', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Categoria? scelta;
    await tester.pumpWidget(pagina(size: const Size(1200, 900), onScelta: (c) => scelta = c));
    expect(find.text('Bollette'), findsOneWidget, reason: 'il campo mostra la categoria scelta');

    await tester.tap(find.byType(SceltaCategoria));
    await tester.pumpAndSettle();
    expect(find.text('Cerca una categoria'), findsOneWidget);
    expect(find.text('Crea nuova categoria'), findsOneWidget);
    final ricerca = tester.getTopLeft(find.byType(TextField)).dy;
    expect(ricerca, lessThan(tester.getTopLeft(find.text('Crea nuova categoria')).dy));
    expect(tester.getTopLeft(find.text('Crea nuova categoria')).dy, lessThan(tester.getTopLeft(find.text('Scuola')).dy));

    await tester.enterText(find.byType(TextField), 'identita');
    await tester.pumpAndSettle();
    expect(find.text('Scuola'), findsNothing);
    expect(find.text('Crea "identita"'), findsOneWidget, reason: 'propone di creare quella cercata');
    await tester.tap(find.text('Documenti Identità'));
    await tester.pumpAndSettle();
    expect(scelta?.id, 'd');
  });

  testWidgets('sul telefono è un foglio dal basso; senza permesso niente "Crea"', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(pagina(size: const Size(390, 844), puoCreare: false));
    await tester.tap(find.byType(SceltaCategoria));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Cerca una categoria'), findsOneWidget);
    expect(find.textContaining('Crea'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Nessuna categoria con "zzz".'), findsOneWidget);
  });

  testWidgets('categoria facoltativa (scadenze): "Nessuna categoria" la toglie', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var tolta = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SceltaCategoria(categorie: categorie, valore: 'b', puoCreare: false, onScelta: (_) {}, onTogli: () => tolta = true)),
    ));
    await tester.tap(find.byType(SceltaCategoria));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nessuna categoria'));
    await tester.pumpAndSettle();
    expect(tolta, isTrue);
  });

  testWidgets('sul telefono, con la tastiera aperta, il foglio sale e la ricerca resta visibile', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: SceltaCategoria(categorie: categorie, valore: null, puoCreare: true, onScelta: (_) {}))));
    await tester.tap(find.byType(SceltaCategoria));
    await tester.pumpAndSettle();

    // La tastiera dell'iPhone (con i suggerimenti) è alta circa 380 punti.
    tester.view.viewInsets = const FakeViewPadding(bottom: 380);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget, reason: 'il foglio resta aperto');
    expect(tester.getBottomLeft(find.byType(TextField)).dy, lessThan(844 - 380), reason: 'la ricerca sopra la tastiera');

    await tester.enterText(find.byType(TextField), 'bol');
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(tester.getBottomLeft(find.text('Bollette')).dy, lessThan(844 - 380), reason: 'e anche il risultato');
  });
}
