import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:cartellaviva/features/documenti/api/documento_api.dart';
import 'package:cartellaviva/features/documenti/model/documento.dart';
import 'package:cartellaviva/features/documenti/model/icone_categoria.dart';
import 'package:cartellaviva/features/documenti/view/documenti_screen.dart' show hexColor;
import 'package:cartellaviva/helpers/services/api/api_exception.dart';
import 'package:cartellaviva/helpers/services/session_service.dart';
import 'package:cartellaviva/helpers/theme/colore_stato.dart';
import 'package:cartellaviva/widgets/lista_crud.dart';
import 'package:cartellaviva/widgets/testo.dart';

/// Nuova categoria o modifica: nome, icona, colore, sensibile. Si chiude con la
/// categoria salvata (null se annullato). Da Categorie e dalla scelta della
/// categoria nei caricamenti ([nomeIniziale]: quello cercato).
class CategoriaDialog extends StatefulWidget {
  final Categoria? categoria;
  final String nomeIniziale;

  static const colori = ['#275ac5', '#0f5c4c', '#16a34a', '#dc2626', '#d97706', '#7c3aed', '#0891b2', '#db2777', '#64748b'];

  const CategoriaDialog({super.key, this.categoria, this.nomeIniziale = ''});

  @override
  State<CategoriaDialog> createState() => _CategoriaDialogState();
}

class _CategoriaDialogState extends State<CategoriaDialog> {
  late final nome = TextEditingController(text: widget.categoria?.nome ?? widget.nomeIniziale);
  late String icona = widget.categoria?.icona ?? 'folder';
  late String colore = widget.categoria?.colore ?? CategoriaDialog.colori.first;
  late bool sensibile = widget.categoria?.isSensibile ?? false;
  bool busy = false;
  String? errore;

  @override
  void dispose() {
    nome.dispose();
    super.dispose();
  }

  Future<void> _salva() async {
    if (nome.text.trim().isEmpty) {
      setState(() => errore = 'Scrivi il nome della categoria.');
      return;
    }
    setState(() {
      busy = true;
      errore = null;
    });
    try {
      final salvata = await DocumentoApi.saveCategoria(SessionService.to.currentTenantId!, id: widget.categoria?.id, nome: nome.text, icona: icona, colore: colore, isSensibile: sensibile);
      if (mounted) Navigator.pop(context, salvata);
    } on ApiException catch (e) {
      setState(() => errore = e.message);
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.categoria;
    final tinta = hexColor(colore);
    final cambiaSensibile = c != null && c.isSensibile != sensibile && (c.documenti ?? 0) > 0;
    return AlertDialog(
      title: Text(c == null ? 'Nuova categoria' : 'Modifica categoria'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleAvatar(radius: 20, backgroundColor: tinta.withAlpha(36), child: Icon(iconaCategoria(icona), color: tinta)),
              SizedBox(width: 12),
              Expanded(child: TextField(controller: nome, maxLength: 80, autofocus: c == null && widget.nomeIniziale.isEmpty, decoration: listaDecorazione('Nome'))),
            ]),
            SizedBox(height: 8),
            Testo.labelMedium('Icona', fontWeight: FontWeight.w500),
            SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final nomeIcona in iconeProposte)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => setState(() => icona = nomeIcona),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: icona == nomeIcona ? tinta.withAlpha(36) : null,
                      border: Border.all(color: icona == nomeIcona ? tinta : Theme.of(context).dividerColor),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(iconaCategoria(nomeIcona), size: 18, color: icona == nomeIcona ? tinta : null),
                  ),
                ),
            ]),
            SizedBox(height: 16),
            Testo.labelMedium('Colore', fontWeight: FontWeight.w500),
            SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final hex in CategoriaDialog.colori)
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => setState(() => colore = hex),
                  child: CircleAvatar(radius: 14, backgroundColor: hexColor(hex), child: colore == hex ? const Icon(LucideIcons.check, size: 14, color: Colors.white) : null),
                ),
            ]),
            SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: sensibile,
              onChanged: (v) => setState(() => sensibile = v),
              title: const Text('Dati sensibili'),
              subtitle: const Text('I documenti caricati in questa categoria vengono cifrati sul server e ogni accesso è registrato.'),
            ),
            if (cambiaSensibile)
              Testo.bodySmall(sensibile
                    ? 'Vale per i nuovi caricamenti: i ${c.documenti} documenti già presenti restano come sono stati caricati.'
                    : 'I ${c.documenti} documenti già cifrati restano cifrati; i nuovi non lo saranno.', color: ColoreStato.avviso),
            if (errore != null) Padding(padding: EdgeInsets.only(top: 8), child: Testo.bodySmall(errore!, color: ColoreStato.errore)),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: busy ? null : () => Navigator.pop(context), child: const Text('Annulla')),
        FilledButton(onPressed: busy ? null : _salva, child: const Text('Salva')),
      ],
    );
  }
}
