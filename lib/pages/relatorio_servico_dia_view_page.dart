import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/relatorio_servico_dia.dart';
import '../ui/eva_widgets.dart';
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

  String _fmtHora(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final r = relatorio;
    final resumo = r.resumoAuto;
    final km = (r.kmInicial != null && r.kmFinal != null)
        ? ' (${r.kmFinal! - r.kmInicial!} km rodados)'
        : '';

    const corpo = TextStyle(fontSize: 14, height: 1.35, color: EvaColors.text);
    const vazio = TextStyle(fontSize: 13.5, color: EvaColors.textMuted);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Relatório de serviço'),
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => RelatorioServicoDiaFormPage(existing: r),
                ),
              );
            },
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Editar'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          // Cabeçalho
          Row(
            children: [
              const EvaIconSquare(
                icone: Icons.description_outlined,
                tamanho: 48,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.guarnicao,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontHeading,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: EvaColors.text,
                      ),
                    ),
                    Text(
                      '${_fmtEpoch(r.dataServico)} · CMT: ${r.comandanteGuarnicao}',
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: EvaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              EvaBadge(
                'Atualizado às ${_fmtHora(r.atualizadoEm)}',
                tom: EvaTom.sucesso,
                icone: Icons.check_circle_outline,
              ),
              if (r.resumoConfere == false)
                const EvaBadge(
                  'Resumo com divergência',
                  tom: EvaTom.alerta,
                  icone: Icons.error_outline,
                ),
            ],
          ),
          const SizedBox(height: 16),

          if (resumo != null) ...[
            Row(
              children: [
                Expanded(
                  child: _Numero(
                    valor: '${resumo.visitasTotal}',
                    rotulo: 'Visitas',
                    fundo: EvaColors.primarySoft,
                    cor: EvaColors.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Numero(
                    valor: '${resumo.descumprimentos}',
                    rotulo: 'Descumpr.',
                    fundo: resumo.descumprimentos > 0
                        ? EvaColors.dangerSoft
                        : EvaColors.neutralSoft,
                    cor: resumo.descumprimentos > 0
                        ? EvaColors.danger
                        : EvaColors.textMuted,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Numero(
                    valor:
                        '${resumo.agendaRealizada}/${resumo.agendaPlanejada}',
                    rotulo: 'Agenda',
                    fundo: EvaColors.successSoft,
                    cor: EvaColors.success,
                  ),
                ),
              ],
            ),
            if ((r.justificativaDivergencia ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Divergência: ${r.justificativaDivergencia}',
                style: const TextStyle(fontSize: 13, color: EvaColors.warning),
              ),
            ],
            const SizedBox(height: 12),
          ],

          EvaSectionCard(
            titulo: 'Serviço',
            icone: Icons.local_police_outlined,
            child: Column(
              children: [
                EvaInfoRow('Viatura', r.prefixoViatura),
                EvaInfoRow('Placa', r.placaViatura),
                EvaInfoRow(
                  'KM',
                  '${r.kmInicial ?? "—"} → ${r.kmFinal ?? "—"}$km',
                ),
                if ((r.efetivo ?? '').isNotEmpty)
                  EvaInfoRow('Efetivo', r.efetivo),
              ],
            ),
          ),
          const SizedBox(height: 12),

          EvaSectionCard(
            titulo: 'Ações e alterações',
            icone: Icons.checklist,
            child: r.acoes.isEmpty
                ? const Text('Nenhuma ação registrada.', style: vazio)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final a in r.acoes)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 2),
                                child: Icon(
                                  Icons.check_circle,
                                  size: 18,
                                  color: EvaColors.primary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      a.quantidade != null
                                          ? '${a.tipo} (${a.quantidade})'
                                          : a.tipo,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: EvaColors.text,
                                      ),
                                    ),
                                    if ((a.detalhe ?? '').isNotEmpty)
                                      Text(
                                        a.detalhe!,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          color: EvaColors.textMuted,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),

          EvaSectionCard(
            titulo: 'Eventos excepcionais',
            icone: Icons.report_outlined,
            child: r.eventos.isEmpty
                ? const Text('Nenhum evento registrado.', style: vazio)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final e in r.eventos)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              EvaBadge(
                                e.tipo,
                                tom: EvaTom.alerta,
                                icone: Icons.bolt,
                              ),
                              if (e.inicio != null || e.fim != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    '${e.inicio != null ? _fmtHora(e.inicio!) : "—"}'
                                    ' às ${e.fim != null ? _fmtHora(e.fim!) : "—"}',
                                    style: vazio,
                                  ),
                                ),
                              const SizedBox(height: 4),
                              Text(e.descricao, style: corpo),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),

          if ((r.observacoesGerais ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            EvaSectionCard(
              titulo: 'Observações',
              icone: Icons.notes,
              child: Text(r.observacoesGerais!, style: corpo),
            ),
          ],
          if ((r.pendenciasProximoServico ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            EvaSectionCard(
              titulo: 'Pendências para o próximo serviço',
              icone: Icons.pending_actions,
              child: Text(r.pendenciasProximoServico!, style: corpo),
            ),
          ],
          if ((r.problemasOperacionais ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            EvaSectionCard(
              titulo: 'Problemas operacionais',
              icone: Icons.build_outlined,
              child: Text(r.problemasOperacionais!, style: corpo),
            ),
          ],
        ],
      ),
    );
  }
}

class _Numero extends StatelessWidget {
  final String valor;
  final String rotulo;
  final Color fundo;
  final Color cor;

  const _Numero({
    required this.valor,
    required this.rotulo,
    required this.fundo,
    required this.cor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            valor,
            style: TextStyle(
              fontFamily: AppTheme.fontHeading,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: cor,
            ),
          ),
          Text(
            rotulo,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: cor,
            ),
          ),
        ],
      ),
    );
  }
}
