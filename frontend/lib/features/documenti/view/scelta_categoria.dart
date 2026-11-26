import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:cartellaviva/features/documenti/model/documento.dart';
import 'package:cartellaviva/features/documenti/model/icone_categoria.dart';
import 'package:cartellaviva/features/documenti/view/categoria_dialog.dart';
import 'package:cartellaviva/features/documenti/view/documenti_screen.dart' show hexColor;
import 'package:cartellaviva/helpers/services/session_service.dart';
import 'package:cartellaviva/layout/layout.dart';
import 'package:cartellaviva/widgets/foglio.dart';
import 'package:cartellaviva/widgets/testo.dart';

/// Il campo "Categoria" dei caricamenti: si presenta come un menu a tendina, ma
/// apre un elenco con la ricerca in cima e, per chi ha categoria:manage, la voce
/// "Crea nuova categoria" subito sotto (le categorie possono essere tante).
/// Sul telefono è un foglio dal basso, sul web una finestra.
///
/// [onScelta] riceve anche una categoria appena creata: chi usa il campo la
/// aggiunge al suo elenco.
class SceltaCategoria extends StatelessWidget {
  final List<Categoria> categorie;
  final String? valore;
  final String etichetta;
  final bool attiva;
  final bool compatta;
  final ValueChanged<Categoria> onScelta;

  /// Mostra "Crea nuova categoria"; di base: chi ha categoria:manage.
  final bool? puoCreare;

  /// Categoria facoltativa: nell'elenco c'è anche "Nessuna categoria", che chiama questo.
  final VoidCallback? onTogli;

  const SceltaCategoria({
    super.key,
    required this.categorie,
    required this.valore,
    required this.onScelta,
    this.etichetta = 'Categoria',
    this.attiva = true,
    this.compatta = false,
    this.puoCreare,
    this.onTogli,
  });

  @override
  Widget build(BuildContext context) {
    final scelta = categorie.where((c) => c.id == valore).firstOrNull;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: attiva
          ? () async {
              final c = await scegliCategoria(context, categorie: categorie, selezionata: valore, puoCreare: puoCreare, facoltativa: onTogli != null);
              if (c == null) return;
              identical(c, nessunaCategoria) ? onTogli?.call() : onScelta(c);
            }
          : null,
      child: InputDecorator(
        isEmpty: scelta == null,
        decoration: InputDecoration(labelText: etichetta, isDense: compatta, enabled: attiva, suffixIcon: const Icon(LucideIcons.chevron_down, size: 18)),
        child: scelta == null
            ? null
            : Row(children: [
                Icon(iconaCategoria(scelta.icona), size: 16, color: hexColor(scelta.colore)),
                const SizedBox(width: 8),
                Expanded(child: Text(scelta.nome, overflow: TextOverflow.ellipsis)),
                if (scelta.isSensibile) const Tooltip(message: 'Cifrata', child: Icon(LucideIcons.lock, size: 14)),
              ]),
      ),
    );
  }
}

/// Con [facoltativa], la scelta "Nessuna categoria" (da confrontare con identical).
final nessunaCategoria = Categoria(id: '', nome: 'Nessuna categoria');

/// L'elenco da cui scegliere: la categoria scelta, o null se chiuso senza scegliere.
Future<Categoria?> scegliCategoria(BuildContext context, {required List<Categoria> categorie, String? selezionata, bool? puoCreare, bool facoltativa = false}) {
  final crea = puoCreare ?? SessionService.to.can('categoria:manage');
  if (MediaQuery.sizeOf(context).width < larghezzaTelefono) {
    return apriFoglio<Categoria>(context, titolo: 'Categoria', contenuto: (ctx) => _ElencoCategorie(categorie: categorie, selezionata: selezionata, puoCreare: crea, facoltativa: facoltativa, inFoglio: true));
  }
  return showDialog<Categoria>(
    context: context,
    builder: (ctx) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 560),
        child: Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), child: _ElencoCategorie(categorie: categorie, selezionata: selezionata, puoCreare: crea, facoltativa: facoltativa, inFoglio: false)),
      ),
    ),
  );
}

/// Minuscole e senza accenti: "identita" trova "Documenti Identità".
String normalizzaRicerca(String s) {
  const accenti = {'à': 'a', 'á': 'a', 'è': 'e', 'é': 'e', 'ì': 'i', 'í': 'i', 'ò': 'o', 'ó': 'o', 'ù': 'u', 'ú': 'u'};
  return s.toLowerCase().split('').map((c) => accenti[c] ?? c).join().trim();
}

class _ElencoCategorie extends StatefulWidget {
  final List<Categoria> categorie;
  final String? selezionata;
  final bool puoCreare;
  final bool facoltativa;

  /// Nel foglio del telefono lo scorrimento lo fa il foglio; nella finestra l'elenco.
  final bool inFoglio;

  const _ElencoCategorie({required this.categorie, required this.selezionata, required this.puoCreare, required this.facoltativa, required this.inFoglio});

  @override
  State<_ElencoCategorie> createState() => _ElencoCategorieState();
}

class _ElencoCategorieState extends State<_ElencoCategorie> {
  final cerca = TextEditingController();
  String filtro = '';

  @override
  void dispose() {
    cerca.dispose();
    super.dispose();
  }

  Future<void> _crea() async {
    final nuova = await showDialog<Categoria>(context: context, builder: (_) => CategoriaDialog(nomeIniziale: cerca.text.trim()));
    if (nuova != null && mounted) Navigator.of(context).pop(nuova);
  }

  @override
  Widget build(BuildContext context) {
    final trovate = widget.categorie.where((c) => filtro.isEmpty || normalizzaRicerca(c.nome).contains(filtro)).toList();
    final voci = <Widget>[
      if (widget.facoltativa && filtro.isEmpty)
        ListTile(
          dense: true,
          selected: widget.selezionata == null,
          leading: const Icon(LucideIcons.circle_slash, size: 18),
          title: const Text('Nessuna categoria'),
          onTap: () => Navigator.of(context).pop(nessunaCategoria),
        ),
      for (final c in trovate)
        ListTile(
          dense: true,
          selected: c.id == widget.selezionata,
          leading: Icon(iconaCategoria(c.icona), size: 18, color: hexColor(c.colore)),
          title: Text(c.nome, overflow: TextOverflow.ellipsis),
          trailing: c.isSensibile ? const Tooltip(message: 'Cifrata: i documenti vengono cifrati sul server', child: Icon(LucideIcons.lock, size: 14)) : null,
          onTap: () => Navigator.of(context).pop(c),
        ),
      if (trovate.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Testo.bodySmall('Nessuna categoria con "${cerca.text.trim()}".', tenue: true)),
    ];
    final testa = <Widget>[
      TextField(
        controller: cerca,
        autofocus: !widget.inFoglio, // sul telefono la tastiera coprirebbe l'elenco
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          isDense: true,
          prefixIcon: const Icon(LucideIcons.search, size: 18),
          hintText: 'Cerca una categoria',
          suffixIcon: filtro.isEmpty
              ? null
              : IconButton(tooltip: 'Cancella', icon: const Icon(LucideIcons.x, size: 16), onPressed: () => setState(() {
                    cerca.clear();
                    filtro = '';
                  })),
        ),
        onChanged: (v) => setState(() => filtro = normalizzaRicerca(v)),
        // Invio con un solo risultato: lo sceglie.
        onSubmitted: (_) {
          if (trovate.length == 1) Navigator.of(context).pop(trovate.first);
        },
      ),
      if (widget.puoCreare)
        ListTile(
          dense: true,
          leading: Icon(LucideIcons.plus, size: 18, color: Theme.of(context).colorScheme.primary),
          title: Text(cerca.text.trim().isEmpty ? 'Crea nuova categoria' : 'Crea "${cerca.text.trim()}"', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600)),
          onTap: _crea,
        ),
      const Divider(height: 1),
    ];
    if (widget.inFoglio) {
      return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [...testa, ...voci]);
    }
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ...testa,
      Flexible(child: ListView(shrinkWrap: true, children: voci)),
      Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Annulla'))),
    ]);
  }
}
