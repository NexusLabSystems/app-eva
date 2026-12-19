import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../models/visita.dart';
import '../models/assistida.dart';

import '../services/visita_service.dart';
import '../services/assistida_service.dart';

class AgendaGuarnicoesPage extends StatefulWidget {
  const AgendaGuarnicoesPage({super.key});

  @override
  State<AgendaGuarnicoesPage> createState() => _AgendaGuarnicoesPageState();
}

class _AgendaGuarnicoesPageState extends State<AgendaGuarnicoesPage> {
  final _visitaService = VisitaService();
  final _assistidaService = AssistidaService();

  // Streams criados uma única vez: criar o stream dentro do build() abre um
  // listener novo a cada redesenho e baixa a coleção inteira de novo.
  late final Stream<List<Assistida>> _assistidasStream =
      _assistidaService.listarAssistidas();

  // Visitas só do dia selecionado (antes baixava todas as visitas).
  DateTime? _diaDoStream;
  Stream<List<Visita>>? _visitasDoDiaStream;

  Stream<List<Visita>> _streamVisitasDoDia(DateTime data) {
    final dia = DateTime(data.year, data.month, data.day);
    if (_diaDoStream != dia || _visitasDoDiaStream == null) {
      _diaDoStream = dia;
      _visitasDoDiaStream = _visitaService.listarPorDia(dia);
    }
    return _visitasDoDiaStream!;
  }

  GoogleMapController? _mapController;

  // Data e guarnição selecionadas
  DateTime _dataSelecionada = DateTime.now();
  String _guarnicaoSelecionada = 'PMP Alfa';

  // Lista fixa de guarnições que fazem o patrulhamento
  static const List<String> _guarnicoes = [
    'PMP Alfa',
    'PMP Bravo',
    'PMP Charlie',
    'PMP Delta',
  ];

  // Posição inicial genérica (Arapiraca/AL – ajuste se quiser)
  static const LatLng _posicaoInicial = LatLng(-9.754, -36.661);

  CameraPosition get _cameraInicial => const CameraPosition(
        target: _posicaoInicial,
        zoom: 12,
      );

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  String _formatarData(DateTime d) {
    String two(int x) => x.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}';
  }

  String _formatarHora(DateTime d) {
    String two(int x) => x.toString().padLeft(2, '0');
    return '${two(d.hour)}:${two(d.minute)}';
  }

  bool _mesmoDia(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Future<void> _selecionarData() async {
    final dataInicial = DateTime(_dataSelecionada.year, _dataSelecionada.month,
        _dataSelecionada.day);

    final dataEscolhida = await showDatePicker(
      context: context,
      initialDate: dataInicial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Selecione o dia para ver a agenda',
    );

    if (dataEscolhida != null) {
      setState(() {
        _dataSelecionada = dataEscolhida;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Agenda das Guarnições'),
      ),
      body: StreamBuilder<List<Visita>>(
        stream: _streamVisitasDoDia(_dataSelecionada),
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

          final todasVisitas = visitaSnapshot.data ?? [];

          // Filtra por guarnição e data selecionadas
          final visitasDoDia = todasVisitas.where((v) {
            final g = (v.guarnicao ?? '').trim().toUpperCase();
            final sel = _guarnicaoSelecionada.trim().toUpperCase();
            final mesmaGuarnicao = g == sel;
            final mesmoDia = _mesmoDia(v.dataHora, _dataSelecionada);
            return mesmaGuarnicao && mesmoDia;
          }).toList()
            ..sort((a, b) => a.dataHora.compareTo(b.dataHora));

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

              // Monta lista de pontos (rota) para o mapa
              final pontosRota = <LatLng>[];
              for (final v in visitasDoDia) {
                final a = mapaAssistidas[v.idAssistida];
                if (a != null && a.latitude != null && a.longitude != null) {
                  pontosRota.add(LatLng(a.latitude!, a.longitude!));
                }
              }

              final temRota = pontosRota.length >= 2;

              // Construir marcadores
              final markers = <Marker>{};
              for (var i = 0; i < pontosRota.length; i++) {
                final v = visitasDoDia[i];
                final a = mapaAssistidas[v.idAssistida];

                final ordem = i + 1;
                final titulo = a?.nomeCompleto ?? 'Assistida';
                final snippet = 'Ordem: $ordem • Horário: ${_formatarHora(v.dataHora)}';

                markers.add(
                  Marker(
                    markerId: MarkerId('ponto_$i'),
                    position: pontosRota[i],
                    infoWindow: InfoWindow(
                      title: titulo,
                      snippet: snippet,
                    ),
                  ),
                );
              }

              final polylines = <Polyline>{
                if (temRota)
                  Polyline(
                    polylineId: const PolylineId('rota_dia'),
                    points: pontosRota,
                    width: 4,
                  ),
              };

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Filtro de data e guarnição
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _selecionarData,
                            icon: const Icon(Icons.calendar_today),
                            label: Text(_formatarData(_dataSelecionada)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _guarnicaoSelecionada,
                            decoration: const InputDecoration(
                              labelText: 'Guarnição',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            items: _guarnicoes
                                .map(
                                  (g) => DropdownMenuItem<String>(
                                    value: g,
                                    child: Text(g),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() {
                                _guarnicaoSelecionada = value;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Resumo do dia
                    Card(
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withOpacity(0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.directions_walk,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Resumo do dia',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Guarnição: $_guarnicaoSelecionada',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  Text(
                                    'Visitas: ${visitasDoDia.length}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  Text(
                                    'Descumprimentos: ${visitasDoDia.where((v) => v.houveDescumprimento).length}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Mapa da rota (se houver coordenadas)
                    if (pontosRota.isNotEmpty) ...[
                      SizedBox(
                        height: 260,
                        child: GoogleMap(
                          initialCameraPosition: pontosRota.isNotEmpty
                              ? CameraPosition(
                                  target: pontosRota.first,
                                  zoom: 13,
                                )
                              : _cameraInicial,
                          markers: markers,
                          polylines: polylines,
                          onMapCreated: (controller) {
                            _mapController = controller;
                          },
                          myLocationEnabled: false,
                          myLocationButtonEnabled: false,
                          zoomControlsEnabled: true,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ] else ...[
                      const Text(
                        'Nenhuma assistida com coordenadas cadastradas '
                        'para esta guarnição e data.',
                        style: TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Lista detalhada das visitas no dia
                    if (visitasDoDia.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.only(top: 24),
                          child: Text(
                            'Nenhuma visita registrada para esta guarnição '
                            'neste dia.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    else ...[
                      Text(
                        'Visitas no dia',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: visitasDoDia.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final v = visitasDoDia[index];
                          final a = mapaAssistidas[v.idAssistida];
                          final nomeAssistida =
                              a?.nomeCompleto ?? 'Assistida desconhecida';

                          final linhas = <String>[];
                          linhas.add('Horário: ${_formatarHora(v.dataHora)}');
                          if ((v.situacaoEncontrada ?? '').isNotEmpty) {
                            linhas.add(v.situacaoEncontrada!);
                          }
                          if (v.houveDescumprimento) {
                            linhas.add('Houve descumprimento da medida');
                          }
                          if ((a?.bairro ?? '').isNotEmpty ||
                              (a?.cidade ?? '').isNotEmpty) {
                            linhas.add([
                              if ((a?.bairro ?? '').isNotEmpty)
                                'Bairro: ${a!.bairro}',
                              if ((a?.cidade ?? '').isNotEmpty)
                                'Cidade: ${a!.cidade}',
                            ].join(' • '));
                          }

                          final subtitulo = linhas.join(' • ');

                          return ListTile(
                            leading: CircleAvatar(
                              child: Text('${index + 1}'),
                            ),
                            title: Text(
                              nomeAssistida,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              subtitulo,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
