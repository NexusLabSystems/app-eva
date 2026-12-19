import '../app_theme.dart';
import 'package:flutter/material.dart';

import '../models/visita.dart';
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

  String _formatarDataHora(DateTime dt) {
    String two(int x) => x.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year} '
        '${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Visitas'),
        actions: [
          IconButton(
            tooltip: 'Planejamento futuro',
            icon: const Icon(Icons.calendar_today),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const GuarnicaoPlanejadaPage(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Agenda das guarnições (realizadas)',
            icon: const Icon(Icons.route),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const GuarnicaoAgendaPage()),
              );
            },
          ),
          IconButton(
            tooltip: 'Mapa de visitas',
            icon: const Icon(Icons.map),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MapaVisitasPage()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          PeriodoVisitasFiltro(selecionado: _periodo, onChanged: _mudarPeriodo),
          const Divider(height: 1),
          Expanded(
            child: StreamBuilder<List<Visita>>(
              stream: _visitasStream,
              builder: (context, visitaSnapshot) {
                if (visitaSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (visitaSnapshot.hasError) {
                  return Center(
                    child: Text(
                      'Erro ao carregar visitas: ${visitaSnapshot.error}',
                    ),
                  );
                }

                var visitas = visitaSnapshot.data ?? [];

                if (visitas.isEmpty) {
                  return const Center(
                    child: Text('Nenhuma visita registrada neste período.'),
                  );
                }

                // ordena por data/hora (mais recente primeiro)
                visitas.sort((a, b) => b.dataHora.compareTo(a.dataHora));

                // Agora trazemos as assistidas para mostrar o nome delas
                return StreamBuilder<List<Assistida>>(
                  stream: _assistidasStream,
                  builder: (context, assistidaSnapshot) {
                    if (assistidaSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (assistidaSnapshot.hasError) {
                      return Center(
                        child: Text(
                          'Erro ao carregar assistidas: ${assistidaSnapshot.error}',
                        ),
                      );
                    }

                    final assistidas = assistidaSnapshot.data ?? [];
                    final mapaAssistidas = <String, Assistida>{};
                    for (final a in assistidas) {
                      if (a.id != null) {
                        mapaAssistidas[a.id!] = a;
                      }
                    }

                    return ListView.separated(
                      itemCount: visitas.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final v = visitas[index];
                        final assistida = mapaAssistidas[v.idAssistida];

                        final nomeAssistida =
                            assistida?.nomeCompleto ?? 'Assistida desconhecida';

                        final titulo = v.houveDescumprimento
                            ? 'DESCUMPRIMENTO - $nomeAssistida'
                            : nomeAssistida;

                        final linhas = <String>[];
                        linhas.add(_formatarDataHora(v.dataHora));
                        if ((v.guarnicao ?? '').isNotEmpty) {
                          linhas.add('Guarnição: ${v.guarnicao}');
                        }
                        if ((v.situacaoEncontrada ?? '').isNotEmpty) {
                          linhas.add(v.situacaoEncontrada!);
                        }
                        if (v.houveDescumprimento) {
                          linhas.add('Houve descumprimento da medida');
                        }

                        final subtitulo = linhas.join(' • ');

                        return ListTile(
                          leading: Icon(
                            v.houveDescumprimento
                                ? Icons.report_problem
                                : Icons.check_circle,
                            color: v.houveDescumprimento
                                ? EvaColors.danger
                                : EvaColors.success,
                          ),
                          title: Text(
                            titulo,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            subtitulo,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: assistida == null
                              ? null
                              : () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => AssistidaDetailPage(
                                        assistida: assistida,
                                      ),
                                    ),
                                  );
                                },
                        );
                      },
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
}
