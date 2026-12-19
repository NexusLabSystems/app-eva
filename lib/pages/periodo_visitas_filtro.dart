import 'package:flutter/material.dart';

/// Período usado nas telas que listam visitas (lista e mapa).
/// Carregar só um período evita baixar a coleção inteira de visitas,
/// que tem milhares de documentos e é cobrada por leitura.
enum PeriodoVisitas {
  dias30('30 dias', 30),
  dias90('90 dias', 90),
  ano('1 ano', 365),
  tudo('Tudo', null);

  final String label;
  final int? dias;
  const PeriodoVisitas(this.label, this.dias);

  /// Início do período, ou null para "Tudo".
  DateTime? get inicio {
    final d = dias;
    if (d == null) return null;
    final hoje = DateTime.now();
    return DateTime(
      hoje.year,
      hoje.month,
      hoje.day,
    ).subtract(Duration(days: d));
  }
}

/// Linha de chips para escolher o período das visitas.
class PeriodoVisitasFiltro extends StatelessWidget {
  final PeriodoVisitas selecionado;
  final ValueChanged<PeriodoVisitas> onChanged;

  const PeriodoVisitasFiltro({
    super.key,
    required this.selecionado,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          for (final p in PeriodoVisitas.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(p.label),
                showCheckmark: false,
                selected: p == selecionado,
                onSelected: (_) {
                  if (p != selecionado) onChanged(p);
                },
              ),
            ),
        ],
      ),
    );
  }
}
