import 'package:flutter/material.dart';
import '../models/relatorio_servico_dia.dart';
import 'relatorio_servico_dia_form_page.dart';

class RelatorioServicoDiaViewPage extends StatelessWidget {
  final RelatorioServicoDia relatorio;

  const RelatorioServicoDiaViewPage({super.key, required this.relatorio});

  String _fmtEpoch(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yy = d.year.toString();
    return '$dd/$mm/$yy';
  }

  @override
  Widget build(BuildContext context) {
    final r = relatorio;

    // ===== Ajuste SOMENTE VISUAL: garante contraste com o tema global =====
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final bg = theme.scaffoldBackgroundColor;

    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: cs.outline.withValues(alpha: 0.45)),
    );

    final titleStyle = theme.textTheme.titleMedium?.copyWith(
          color: cs.onSurface,
          fontWeight: FontWeight.w800,
        ) ??
        TextStyle(color: cs.onSurface, fontWeight: FontWeight.w800);

    final sectionTitleStyle = theme.textTheme.titleSmall?.copyWith(
          color: cs.onSurface,
          fontWeight: FontWeight.w800,
        ) ??
        TextStyle(color: cs.onSurface, fontWeight: FontWeight.w800);

    final bodyStyle = theme.textTheme.bodyMedium?.copyWith(
          color: cs.onSurface.withValues(alpha: 0.86),
          height: 1.25,
        ) ??
        TextStyle(color: cs.onSurface.withValues(alpha: 0.86), height: 1.25);

    final mutedStyle = theme.textTheme.bodySmall?.copyWith(
          color: cs.onSurface.withValues(alpha: 0.78),
          height: 1.25,
        ) ??
        TextStyle(color: cs.onSurface.withValues(alpha: 0.78), height: 1.25);

    final chipLabelStyle = theme.textTheme.labelLarge?.copyWith(
          color: cs.onSurface,
          fontWeight: FontWeight.w700,
        ) ??
        TextStyle(color: cs.onSurface, fontWeight: FontWeight.w700);

    final tileTheme = ListTileThemeData(
      textColor: cs.onSurface,
      iconColor: cs.onSurface.withValues(alpha: 0.92),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalhe do relatório'),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: cs.primary,
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => RelatorioServicoDiaFormPage(existing: r),
                ),
              );
            },
            child: const Text('Editar'),
          ),
        ],
      ),
      body: Container(
        color: bg, // somente visual
        child: DefaultTextStyle.merge(
          style: TextStyle(color: cs.onSurface),
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Card(
                elevation: 0,
                color: cs.surface,
                shape: cardShape,
                child: ListTileTheme(
                  data: tileTheme,
                  child: ListTile(
                    title: Text(
                      '${r.guarnicao} • ${_fmtEpoch(r.dataServico)}',
                      style: titleStyle,
                    ),
                    subtitle: Text('CMT: ${r.comandanteGuarnicao}', style: mutedStyle),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              Card(
                elevation: 0,
                color: cs.surface,
                shape: cardShape,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Serviço', style: sectionTitleStyle),
                      const SizedBox(height: 8),
                      Text(
                        'Viatura: ${r.prefixoViatura} • Placa: ${r.placaViatura}',
                        style: bodyStyle,
                      ),
                      Text(
                        'KM: ${r.kmInicial ?? "—"} → ${r.kmFinal ?? "—"}',
                        style: bodyStyle,
                      ),
                      if ((r.efetivo ?? '').isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text('Efetivo:\n${r.efetivo}', style: bodyStyle),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              if (r.resumoAuto != null)
                Card(
                  elevation: 0,
                  color: cs.surface,
                  shape: cardShape,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Resumo automático', style: sectionTitleStyle),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Chip(
                              backgroundColor: cs.surface.withValues(alpha: 0.55),
                              side: BorderSide(color: cs.outline.withValues(alpha: 0.35)),
                              label: Text(
                                'Visitas: ${r.resumoAuto!.visitasTotal}',
                                style: chipLabelStyle,
                              ),
                            ),
                            Chip(
                              backgroundColor: cs.surface.withValues(alpha: 0.55),
                              side: BorderSide(color: cs.outline.withValues(alpha: 0.35)),
                              label: Text(
                                'Desc.: ${r.resumoAuto!.descumprimentos}',
                                style: chipLabelStyle,
                              ),
                            ),
                            Chip(
                              backgroundColor: cs.surface.withValues(alpha: 0.55),
                              side: BorderSide(color: cs.outline.withValues(alpha: 0.35)),
                              label: Text(
                                'Agenda: ${r.resumoAuto!.agendaRealizada}/${r.resumoAuto!.agendaPlanejada}',
                                style: chipLabelStyle,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 12),

              Card(
                elevation: 0,
                color: cs.surface,
                shape: cardShape,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Ações/alterações', style: sectionTitleStyle),
                      const SizedBox(height: 8),
                      if (r.acoes.isEmpty)
                        Text('Nenhuma ação registrada.', style: mutedStyle)
                      else
                        for (final a in r.acoes)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              '• ${a.tipo}'
                              '${a.quantidade != null ? " (Qtd: ${a.quantidade})" : ""}'
                              '${(a.detalhe ?? "").isNotEmpty ? "\n  - ${a.detalhe}" : ""}',
                              style: bodyStyle,
                            ),
                          ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              Card(
                elevation: 0,
                color: cs.surface,
                shape: cardShape,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Eventos excepcionais', style: sectionTitleStyle),
                      const SizedBox(height: 8),
                      if (r.eventos.isEmpty)
                        Text('Nenhum evento registrado.', style: mutedStyle)
                      else
                        for (final e in r.eventos)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              '• ${e.tipo}\n  - ${e.descricao}',
                              style: bodyStyle,
                            ),
                          ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              if ((r.observacoesGerais ?? '').isNotEmpty ||
                  (r.pendenciasProximoServico ?? '').isNotEmpty ||
                  (r.problemasOperacionais ?? '').isNotEmpty)
                Card(
                  elevation: 0,
                  color: cs.surface,
                  shape: cardShape,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if ((r.observacoesGerais ?? '').isNotEmpty) ...[
                          Text('Observações', style: sectionTitleStyle),
                          const SizedBox(height: 6),
                          Text(r.observacoesGerais!, style: bodyStyle),
                          const SizedBox(height: 12),
                        ],
                        if ((r.pendenciasProximoServico ?? '').isNotEmpty) ...[
                          Text('Pendências', style: sectionTitleStyle),
                          const SizedBox(height: 6),
                          Text(r.pendenciasProximoServico!, style: bodyStyle),
                          const SizedBox(height: 12),
                        ],
                        if ((r.problemasOperacionais ?? '').isNotEmpty) ...[
                          Text('Problemas operacionais', style: sectionTitleStyle),
                          const SizedBox(height: 6),
                          Text(r.problemasOperacionais!, style: bodyStyle),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
