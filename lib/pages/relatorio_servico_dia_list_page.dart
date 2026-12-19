// lib/pages/relatorio_servico_dia_list_page.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_theme.dart';
import '../models/relatorio_servico_dia.dart';
import '../ui/eva_widgets.dart';
import '../services/relatorio_servico_dia_service.dart';
import 'relatorio_servico_dia_form_page.dart';
import 'relatorio_servico_dia_view_page.dart';

class RelatorioServicoDiaListPage extends StatefulWidget {
  const RelatorioServicoDiaListPage({super.key});

  @override
  State<RelatorioServicoDiaListPage> createState() =>
      _RelatorioServicoDiaListPageState();
}

class _RelatorioServicoDiaListPageState
    extends State<RelatorioServicoDiaListPage> {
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

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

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
    if (picked != null) _trocarDia(picked);
  }

  void _gerarResumoDoDia() {
    final diaNorm = _diaNorm;

    if (_cacheDia == null || !_sameDay(_cacheDia!, diaNorm)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aguarde o carregamento dos relatórios do dia.'),
        ),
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
        final tipos = rel.eventos.map((e) => e.tipo.trim()).toSet().toList()
          ..sort();
        sb.writeln('Eventos: ${tipos.join(', ')}');
      }

      if ((rel.pendenciasProximoServico ?? '').trim().isNotEmpty) {
        sb.writeln(
          'Pendências: ${_truncate(rel.pendenciasProximoServico!, 120)}',
        );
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
              style: TextStyle(
                color: cs.onSurface.withValues(alpha: 0.88),
                height: 1.25,
              ),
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
                const SnackBar(
                  content: Text('Resumo copiado para a área de transferência.'),
                ),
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

  // Consulta guardada: só é refeita quando o dia muda.
  late Stream<List<RelatorioServicoDia>> _stream = _service.listarPorDia(
    _diaNorm,
  );

  void _trocarDia(DateTime d) {
    setState(() {
      _dia = d;
      _stream = _service.listarPorDia(_diaNorm);
    });
  }

  String _tituloDia() {
    final hoje = RelatorioServicoDia.normalizeDate(DateTime.now());
    final dias = _diaNorm.difference(hoje).inDays;
    final base = _fmtData(_diaNorm);
    if (dias == 0) return 'Hoje, $base';
    if (dias == -1) return 'Ontem, $base';
    return base;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Relatórios do dia'),
        actions: [
          IconButton(
            onPressed: _pickDia,
            icon: const Icon(Icons.calendar_month_outlined),
            tooltip: 'Selecionar dia',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const RelatorioServicoDiaFormPage(),
          ),
        ),
        icon: const Icon(Icons.note_add_outlined),
        label: const Text('Novo relatório'),
      ),
      body: StreamBuilder<List<RelatorioServicoDia>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return EvaEmptyState(
              icone: Icons.error_outline,
              titulo: 'Erro ao carregar relatórios',
              texto: '${snap.error}',
            );
          }

          final loading =
              snap.connectionState == ConnectionState.waiting && !snap.hasData;
          final list = snap.data ?? const <RelatorioServicoDia>[];

          // atualiza cache para o botão "Gerar resumo do dia"
          if (!loading) {
            _cacheRelatorios = list;
            _cacheDia = _diaNorm;
          }

          final map = <String, RelatorioServicoDia>{};
          for (final r in list) {
            map[r.guarnicaoKey] = r;
          }
          final enviados = guarnicoes
              .where(
                (g) => map.containsKey(
                  RelatorioServicoDia.normalizeGuarnicaoKey(g),
                ),
              )
              .length;

          var visitas = 0;
          var desc = 0;
          for (final r in list) {
            visitas += r.resumoAuto?.visitasTotal ?? 0;
            desc += r.resumoAuto?.descumprimentos ?? 0;
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Dia anterior',
                    onPressed: () =>
                        _trocarDia(_dia.subtract(const Duration(days: 1))),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: _pickDia,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          _tituloDia(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontHeading,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: EvaColors.text,
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Próximo dia',
                    onPressed: () =>
                        _trocarDia(_dia.add(const Duration(days: 1))),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _Numero(
                      valor: '$enviados/${guarnicoes.length}',
                      rotulo: 'Enviados',
                      fundo: EvaColors.primarySoft,
                      cor: EvaColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Numero(
                      valor: '$visitas',
                      rotulo: 'Visitas',
                      fundo: EvaColors.successSoft,
                      cor: EvaColors.success,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Numero(
                      valor: '$desc',
                      rotulo: 'Descumpr.',
                      fundo: EvaColors.dangerSoft,
                      cor: EvaColors.danger,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(child: EvaSectionTitle('Guarnições')),
                  TextButton.icon(
                    onPressed: loading ? null : _gerarResumoDoDia,
                    icon: const Icon(Icons.summarize_outlined, size: 18),
                    label: const Text('Resumo do dia'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                for (final g in guarnicoes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildGuarnicaoCard(context, g, map),
                  ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGuarnicaoCard(
    BuildContext context,
    String guarnicaoLabel,
    Map<String, RelatorioServicoDia> map,
  ) {
    final key = RelatorioServicoDia.normalizeGuarnicaoKey(guarnicaoLabel);
    final rel = map[key];
    final enviado = rel != null;
    final resumo = rel?.resumoAuto;

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: EvaColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => enviado
                ? RelatorioServicoDiaViewPage(relatorio: rel)
                : const RelatorioServicoDiaFormPage(),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EvaIconSquare(
                icone: enviado
                    ? Icons.description_outlined
                    : Icons.shield_outlined,
                fundo: enviado ? EvaColors.primarySoft : EvaColors.neutralSoft,
                cor: enviado ? EvaColors.primary : EvaColors.textMuted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            enviado ? rel.guarnicao : guarnicaoLabel,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: EvaColors.text,
                            ),
                          ),
                        ),
                        enviado
                            ? EvaBadge(
                                'Enviado ${_fmtHora(rel.atualizadoEm)}',
                                tom: EvaTom.sucesso,
                                icone: Icons.check_circle_outline,
                              )
                            : const EvaBadge('Pendente', tom: EvaTom.alerta),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      enviado
                          ? 'CMT: ${rel.comandanteGuarnicao}'
                          : 'Sem relatório registrado. Toque para criar.',
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: EvaColors.textMuted,
                      ),
                    ),
                    if (enviado) ...[
                      const SizedBox(height: 10),
                      if (resumo != null)
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            EvaBadge(
                              '${resumo.visitasTotal} visitas',
                              tom: EvaTom.roxo,
                              icone: Icons.directions_walk,
                            ),
                            EvaBadge(
                              '${resumo.descumprimentos} descump.',
                              tom: resumo.descumprimentos > 0
                                  ? EvaTom.perigo
                                  : EvaTom.neutro,
                              icone: Icons.warning_amber_rounded,
                            ),
                            EvaBadge(
                              'Agenda ${resumo.agendaRealizada}/${resumo.agendaPlanejada}',
                              icone: Icons.event_available,
                            ),
                          ],
                        )
                      else
                        const EvaBadge(
                          'Sem resumo automático',
                          icone: Icons.info_outline,
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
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
