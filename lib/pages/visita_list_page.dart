import '../app_theme.dart';
import 'package:flutter/material.dart';

import '../models/visita.dart';
import '../ui/eva_widgets.dart';
import '../models/assistida.dart';
import '../services/visita_service.dart';
import '../services/assistida_service.dart';

import 'mapa_visitas_page.dart';
import 'periodo_visitas_filtro.dart';
import 'assistida_detail_page.dart';
import 'guarnicao_agenda_page.dart';
import 'guarnicao_planejada_page.dart';

class VisitaListPage extends StatefulWidget {
  const VisitaListPage({super.key});

  @override
  State<VisitaListPage> createState() => _VisitaListPageState();
}

class _VisitaListPageState extends State<VisitaListPage> {
  final _visitaService = VisitaService();
  final _assistidaService = AssistidaService();

  // Streams criados uma única vez: criar o stream dentro do build() abre um
  // listener novo a cada redesenho e baixa a coleção inteira de novo.
  late final Stream<List<Assistida>> _assistidasStream = _assistidaService
      .listarAssistidas();

  PeriodoVisitas _periodo = PeriodoVisitas.dias30;
  late Stream<List<Visita>> _visitasStream = _criarVisitasStream();

  Stream<List<Visita>> _criarVisitasStream() {
    final inicio = _periodo.inicio;
    return inicio == null
        ? _visitaService.listarVisitas()
        : _visitaService.listarVisitasPeriodo(inicio);
  }

  void _mudarPeriodo(PeriodoVisitas p) {
    setState(() {
      _periodo = p;
      _visitasStream = _criarVisitasStream();
    });
  }

  bool _soDescumprimentos = false;

  String _two(int x) => x.toString().padLeft(2, '0');

  String _tituloDia(DateTime d) {
    final hoje = DateTime.now();
    final dia = DateTime(d.year, d.month, d.day);
    final diff = DateTime(hoje.year, hoje.month, hoje.day).difference(dia);
    if (diff.inDays == 0) return 'Hoje';
    if (diff.inDays == 1) return 'Ontem';
    const semana = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];
    return '${semana[d.weekday - 1]}, ${_two(d.day)}/${_two(d.month)}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Visitas'),
        actions: [
          IconButton(
            tooltip: 'Mapa de visitas',
            icon: const Icon(Icons.map_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MapaVisitasPage()),
              );
            },
          ),
          PopupMenuButton<String>(
            tooltip: 'Mais',
            onSelected: (v) {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => v == 'planejar'
                      ? const GuarnicaoPlanejadaPage()
                      : const GuarnicaoAgendaPage(),
                ),
              );
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'planejar',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.edit_calendar_outlined),
                  title: Text('Planejar escala'),
                ),
              ),
              PopupMenuItem(
                value: 'agenda',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.route_outlined),
                  title: Text('Agenda das guarnições'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          PeriodoVisitasFiltro(selecionado: _periodo, onChanged: _mudarPeriodo),
          Expanded(
            child: StreamBuilder<List<Visita>>(
              stream: _visitasStream,
              builder: (context, visitaSnapshot) {
                if (visitaSnapshot.hasError) {
                  return EvaEmptyState(
                    icone: Icons.error_outline,
                    titulo: 'Erro ao carregar visitas',
                    texto: '${visitaSnapshot.error}',
                  );
                }
                if (!visitaSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final todas = [...visitaSnapshot.data!]
                  ..sort((a, b) => b.dataHora.compareTo(a.dataHora));
                final totalDesc = todas
                    .where((v) => v.houveDescumprimento)
                    .length;
                final visitas = _soDescumprimentos
                    ? todas.where((v) => v.houveDescumprimento).toList()
                    : todas;

                return StreamBuilder<List<Assistida>>(
                  stream: _assistidasStream,
                  builder: (context, assistidaSnapshot) {
                    if (assistidaSnapshot.hasError) {
                      return EvaEmptyState(
                        icone: Icons.error_outline,
                        titulo: 'Erro ao carregar assistidas',
                        texto: '${assistidaSnapshot.error}',
                      );
                    }
                    if (!assistidaSnapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final mapaAssistidas = <String, Assistida>{
                      for (final a in assistidaSnapshot.data!)
                        if (a.id != null) a.id!: a,
                    };

                    // Monta a lista com um título por dia.
                    final itens = <Object>[];
                    String? diaAtual;
                    for (final v in visitas) {
                      final d = _tituloDia(v.dataHora);
                      if (d != diaAtual) {
                        itens.add(d);
                        diaAtual = d;
                      }
                      itens.add(v);
                    }

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _Contador(
                                valor: todas.length,
                                rotulo: 'Visitas no período',
                                fundo: EvaColors.primarySoft,
                                cor: EvaColors.primary,
                                selecionado: !_soDescumprimentos,
                                onTap: () =>
                                    setState(() => _soDescumprimentos = false),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _Contador(
                                valor: totalDesc,
                                rotulo: 'Descumprimentos',
                                fundo: EvaColors.dangerSoft,
                                cor: EvaColors.danger,
                                selecionado: _soDescumprimentos,
                                onTap: () =>
                                    setState(() => _soDescumprimentos = true),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (visitas.isEmpty)
                          const EvaEmptyState(
                            icone: Icons.event_busy_outlined,
                            titulo: 'Nenhuma visita neste período',
                          ),
                        for (final item in itens)
                          if (item is String)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
                              child: Text(
                                item,
                                style: const TextStyle(
                                  fontFamily: AppTheme.fontHeading,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: EvaColors.textMuted,
                                ),
                              ),
                            )
                          else if (item is Visita)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _cartao(
                                item,
                                mapaAssistidas[item.idAssistida],
                              ),
                            ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _cartao(Visita v, Assistida? assistida) {
    final desc = v.houveDescumprimento;
    final hora = '${_two(v.dataHora.hour)}:${_two(v.dataHora.minute)}';
    final linha2 = [
      hora,
      if ((v.guarnicao ?? '').isNotEmpty) v.guarnicao!,
      if ((assistida?.bairro ?? '').isNotEmpty) assistida!.bairro!,
    ].join(' · ');

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: desc ? EvaColors.danger : EvaColors.border,
          width: desc ? 1.4 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: assistida == null
            ? null
            : () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AssistidaDetailPage(assistida: assistida),
                ),
              ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EvaIconSquare(
                icone: desc ? Icons.report_problem_outlined : Icons.task_alt,
                fundo: desc ? EvaColors.dangerSoft : EvaColors.successSoft,
                cor: desc ? EvaColors.danger : EvaColors.success,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      assistida?.nomeCompleto ?? 'Assistida desconhecida',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: EvaColors.text,
                      ),
                    ),
                    Text(
                      linha2,
                      style: const TextStyle(
                        fontSize: 13,
                        color: EvaColors.textMuted,
                      ),
                    ),
                    if ((v.situacaoEncontrada ?? '').isNotEmpty || desc) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (desc)
                            const EvaBadge(
                              'Descumprimento',
                              tom: EvaTom.perigo,
                              icone: Icons.warning_amber_rounded,
                            ),
                          if ((v.situacaoEncontrada ?? '').isNotEmpty &&
                              !(desc &&
                                  v.situacaoEncontrada!.toLowerCase().contains(
                                    'descumpr',
                                  )))
                            EvaBadge(v.situacaoEncontrada!),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (assistida != null)
                const Icon(Icons.chevron_right, color: EvaColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _Contador extends StatelessWidget {
  final int valor;
  final String rotulo;
  final Color fundo;
  final Color cor;
  final bool selecionado;
  final VoidCallback onTap;

  const _Contador({
    required this.valor,
    required this.rotulo,
    required this.fundo,
    required this.cor,
    required this.selecionado,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: fundo,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selecionado ? cor : Colors.transparent,
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$valor',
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
        ),
      ),
    );
  }
}
