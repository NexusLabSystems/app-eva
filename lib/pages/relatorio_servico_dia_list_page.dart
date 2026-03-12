// lib/pages/relatorio_servico_dia_list_page.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/relatorio_servico_dia.dart';
import '../services/relatorio_servico_dia_service.dart';
import 'relatorio_servico_dia_form_page.dart';
import 'relatorio_servico_dia_view_page.dart';

class RelatorioServicoDiaListPage extends StatefulWidget {
  const RelatorioServicoDiaListPage({super.key});

  @override
  State<RelatorioServicoDiaListPage> createState() => _RelatorioServicoDiaListPageState();
}

class _RelatorioServicoDiaListPageState extends State<RelatorioServicoDiaListPage> {
  final _service = RelatorioServicoDiaService();
  DateTime _dia = DateTime.now();

  // Guarnições fixas (ordem padrão)
  static const List<String> guarnicoes = [
    'PMP Alfa',
    'PMP Bravo',
    'PMP Charlie',
    'PMP Delta',
  ];

  // Cache do Stream (para o botão "Gerar resumo do dia")
  List<RelatorioServicoDia> _cacheRelatorios = [];
  DateTime? _cacheDia;

  DateTime get _diaNorm => RelatorioServicoDia.normalizeDate(_dia);

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  String _fmtData(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yy = d.year.toString();
    return '$dd/$mm/$yy';
  }

  String _fmtHora(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    final hh = dt.hour.toString().padLeft(2, '0');
    final mi = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mi';
  }

  String _truncate(String s, int max) {
    final t = s.trim();
    if (t.length <= max) return t;
    return '${t.substring(0, max - 1)}…';
  }

  String _fmtAcao(AcaoServico a) {
    var s = a.tipo.trim();
    if (a.quantidade != null) s += ' (${a.quantidade})';
    if ((a.detalhe ?? '').trim().isNotEmpty) {
      s += ' - ${_truncate(a.detalhe!, 60)}';
    }
    return s;
  }

  Future<void> _pickDia() async {
    final hoje = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dia,
      firstDate: DateTime(hoje.year - 2),
      lastDate: DateTime(hoje.year + 2),
      helpText: 'Selecione o dia',
    );
    if (picked != null) setState(() => _dia = picked);
  }

  void _gerarResumoDoDia() {
    final diaNorm = _diaNorm;

    if (_cacheDia == null || !_sameDay(_cacheDia!, diaNorm)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aguarde o carregamento dos relatórios do dia.')),
      );
      return;
    }

    final map = <String, RelatorioServicoDia>{};
    for (final r in _cacheRelatorios) {
      map[r.guarnicaoKey] = r;
    }

    final sb = StringBuffer();
    sb.writeln('RELATÓRIO DIÁRIO - PATRULHA MARIA DA PENHA');
    sb.writeln('Dia: ${_fmtData(diaNorm)}');
    sb.writeln('');

    for (final g in guarnicoes) {
      final key = RelatorioServicoDia.normalizeGuarnicaoKey(g);
      final rel = map[key];

      if (rel == null) {
        sb.writeln('$g: SEM RELATÓRIO REGISTRADO.');
        sb.writeln('');
        continue;
      }

      sb.writeln('${rel.guarnicao} — CMT: ${rel.comandanteGuarnicao}');

      if (rel.resumoAuto != null) {
        final r = rel.resumoAuto!;
        sb.writeln(
          'Visitas: ${r.visitasTotal} | Desc.: ${r.descumprimentos} | Agenda: ${r.agendaRealizada}/${r.agendaPlanejada}',
        );
      } else {
        sb.writeln('Resumo automático: —');
      }

      if (rel.acoes.isNotEmpty) {
        final acoesTxt = rel.acoes.map(_fmtAcao).join(', ');
        sb.writeln('Ações: $acoesTxt');
      } else {
        sb.writeln('Ações: —');
      }

      if (rel.eventos.isNotEmpty) {
        final tipos = rel.eventos.map((e) => e.tipo.trim()).toSet().toList()..sort();
        sb.writeln('Eventos: ${tipos.join(', ')}');
      }

      if ((rel.pendenciasProximoServico ?? '').trim().isNotEmpty) {
        sb.writeln('Pendências: ${_truncate(rel.pendenciasProximoServico!, 120)}');
      }

      if ((rel.problemasOperacionais ?? '').trim().isNotEmpty) {
        sb.writeln('Problemas: ${_truncate(rel.problemasOperacionais!, 120)}');
      }

      sb.writeln('');
    }

    final texto = sb.toString().trimRight();

    final cs = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          'Resumo do dia',
          style: TextStyle(color: cs.onSurface, fontWeight: FontWeight.w800),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              texto,
              style: TextStyle(color: cs.onSurface.withValues(alpha: 0.88), height: 1.25),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: texto));
              if (!mounted) return;
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Resumo copiado para a área de transferência.')),
              );
            },
            child: const Text('Copiar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final titleStyle = (theme.textTheme.titleLarge ?? const TextStyle()).copyWith(
      color: cs.onSurface,
      fontWeight: FontWeight.w900,
    );

    final subtitleStyle = (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
      color: cs.onSurface.withValues(alpha: 0.78),
      height: 1.25,
    );


    final headerPillText = (theme.textTheme.labelLarge ?? const TextStyle()).copyWith(
      color: cs.onSurface,
      fontWeight: FontWeight.w800,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Relatórios do dia'),
        actions: [
          IconButton(
            onPressed: _pickDia,
            icon: const Icon(Icons.calendar_month),
            tooltip: 'Selecionar dia',
          ),
          IconButton(
            onPressed: _gerarResumoDoDia,
            icon: const Icon(Icons.summarize_outlined),
            tooltip: 'Gerar resumo do dia',
          ),
        ],
      ),
      body: Container(
        color: theme.scaffoldBackgroundColor,
        child: StreamBuilder<List<RelatorioServicoDia>>(
          stream: _service.listarPorDia(_diaNorm),
          builder: (context, snap) {
            if (snap.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Erro ao carregar relatórios:\n${snap.error}',
                    style: subtitleStyle,
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            final loading = snap.connectionState == ConnectionState.waiting && !snap.hasData;
            final list = snap.data ?? const <RelatorioServicoDia>[];

            // atualiza cache para o botão "Gerar resumo do dia"
            _cacheRelatorios = list;
            _cacheDia = _diaNorm;

            final map = <String, RelatorioServicoDia>{};
            for (final r in list) {
              map[r.guarnicaoKey] = r;
            }

            return SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 18),
                children: [
                  // ===== Header =====
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cs.surface.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: cs.outline.withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Dia selecionado', style: subtitleStyle),
                              const SizedBox(height: 4),
                              Text(_fmtData(_diaNorm), style: titleStyle),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: cs.surface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: cs.outline.withValues(alpha: 0.45)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.list_alt, color: cs.onSurface.withValues(alpha: 0.92), size: 18),
                              const SizedBox(width: 8),
                              Text('${list.length}', style: headerPillText),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  if (loading)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      child: Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(cs.primary),
                        ),
                      ),
                    ),

                  // ===== Cards por guarnição =====
                  for (final g in guarnicoes) _buildGuarnicaoCard(context, g, map),

                  const SizedBox(height: 8),

                  // Dica visual (não muda lógica)
                  Text(
                    'Toque em uma guarnição para ver o relatório. Se não houver, use “Criar”.',
                    style: subtitleStyle,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildGuarnicaoCard(
    BuildContext context,
    String guarnicaoLabel,
    Map<String, RelatorioServicoDia> map,
  ) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: cs.outline.withValues(alpha: 0.45)),
    );

    final titleStyle = (theme.textTheme.titleMedium ?? const TextStyle()).copyWith(
      color: cs.onSurface,
      fontWeight: FontWeight.w800,
    );

    final subtitleStyle = (theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
      color: cs.onSurface.withValues(alpha: 0.78),
      height: 1.25,
    );

    final chipStyle = (theme.textTheme.labelLarge ?? const TextStyle()).copyWith(
      color: cs.onSurface,
      fontWeight: FontWeight.w700,
    );

    Chip _chip(String text, {IconData? icon}) {
      return Chip(
        backgroundColor: cs.surfaceVariant.withValues(alpha: 0.55),
        side: BorderSide(color: cs.outline.withValues(alpha: 0.35)),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: cs.onSurface.withValues(alpha: 0.90)),
              const SizedBox(width: 6),
            ],
            Text(text, style: chipStyle),
          ],
        ),
      );
    }

    final key = RelatorioServicoDia.normalizeGuarnicaoKey(guarnicaoLabel);
    final rel = map[key];

    if (rel == null) {
      return Card(
        elevation: 0,
        color: cs.surface,
        shape: cardShape,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: cs.surfaceVariant.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cs.outline.withValues(alpha: 0.35)),
                ),
                child: Icon(Icons.shield_outlined, color: cs.onSurface.withValues(alpha: 0.92)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(guarnicaoLabel, style: titleStyle),
                    const SizedBox(height: 4),
                    Text('Sem relatório registrado.', style: subtitleStyle),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.tonal(
                onPressed: () {
                  // OPÇÃO A: abre o formulário vazio, sem pré-selecionar guarnição/data
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RelatorioServicoDiaFormPage()),
                  );
                },
                child: const Text('Criar'),
              ),
            ],
          ),
        ),
      );
    }

    final resumo = rel.resumoAuto;

    return Card(
      elevation: 0,
      color: cs.surface,
      shape: cardShape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => RelatorioServicoDiaViewPage(relatorio: rel)),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cs.outline.withValues(alpha: 0.35)),
                ),
                child: Icon(Icons.description_outlined, color: cs.onSurface.withValues(alpha: 0.92)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(rel.guarnicao, style: titleStyle)),
                        const SizedBox(width: 10),
                        Text(
                          'Atual.: ${_fmtHora(rel.atualizadoEm)}',
                          style: (theme.textTheme.labelMedium ?? const TextStyle()).copyWith(
                            color: cs.onSurface.withValues(alpha: 0.70),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('CMT: ${rel.comandanteGuarnicao}', style: subtitleStyle),

                    if (resumo != null) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _chip('Visitas: ${resumo.visitasTotal}', icon: Icons.directions_walk),
                          _chip('Desc.: ${resumo.descumprimentos}', icon: Icons.warning_amber_rounded),
                          _chip(
                            'Agenda: ${resumo.agendaRealizada}/${resumo.agendaPlanejada}',
                            icon: Icons.event_available,
                          ),
                        ],
                      ),
                    ] else ...[
                      const SizedBox(height: 8),
                      _chip('Resumo automático: —', icon: Icons.info_outline),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: cs.onSurface.withValues(alpha: 0.92)),
            ],
          ),
        ),
      ),
    );
  }
}
