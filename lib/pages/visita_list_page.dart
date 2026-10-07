import 'package:flutter/material.dart';

import '../models/visita.dart';
import '../models/assistida.dart';
import '../services/visita_service.dart';
import '../services/assistida_service.dart';

import 'mapa_visitas_page.dart';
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

  // Streams criados uma vez só: criá-los dentro do build() recria o listener
  // do Firestore a cada rebuild.
  static const _tamanhoPagina = 100;
  int _limite = _tamanhoPagina;
  late Stream<List<Visita>> _visitas$ =
      _visitaService.listarVisitasRecentes(limite: _limite);
  late final Stream<List<Assistida>> _assistidas$ =
      _assistidaService.listarAssistidas();

  void _carregarMais() {
    setState(() {
      _limite += _tamanhoPagina;
      _visitas$ = _visitaService.listarVisitasRecentes(limite: _limite);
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
                MaterialPageRoute(
                  builder: (_) => const GuarnicaoAgendaPage(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Mapa de visitas',
            icon: const Icon(Icons.map),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const MapaVisitasPage(),
                ),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<List<Visita>>(
        stream: _visitas$,
        builder: (context, visitaSnapshot) {
          if (visitaSnapshot.connectionState == ConnectionState.waiting &&
              !visitaSnapshot.hasData) {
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
              child: Text(
                'Nenhuma visita registrada até o momento.',
              ),
            );
          }

          // ordena por data/hora (mais recente primeiro)
          visitas.sort((a, b) => b.dataHora.compareTo(a.dataHora));

          // Agora trazemos as assistidas para mostrar o nome delas
          return StreamBuilder<List<Assistida>>(
            stream: _assistidas$,
            builder: (context, assistidaSnapshot) {
              if (assistidaSnapshot.connectionState ==
                      ConnectionState.waiting &&
                  !assistidaSnapshot.hasData) {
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

              // Se veio a página cheia, pode haver visitas mais antigas.
              final temMais = visitas.length >= _limite;

              return ListView.separated(
                itemCount: visitas.length + (temMais ? 1 : 0),
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  if (index == visitas.length) {
                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: Center(
                        child: OutlinedButton.icon(
                          onPressed: _carregarMais,
                          icon: const Icon(Icons.expand_more),
                          label: const Text('Carregar visitas mais antigas'),
                        ),
                      ),
                    );
                  }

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
                          ? Colors.red
                          : Colors.green,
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
    );
  }
}
