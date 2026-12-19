import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../models/visita.dart';
import '../models/assistida.dart';
import '../services/visita_service.dart';
import '../services/assistida_service.dart';
import 'periodo_visitas_filtro.dart';

class MapaVisitasPage extends StatefulWidget {
  const MapaVisitasPage({super.key});

  @override
  State<MapaVisitasPage> createState() => _MapaVisitasPageState();
}

class _MapaVisitasPageState extends State<MapaVisitasPage> {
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

  GoogleMapController? _mapController;

  bool _somenteDescumprimento = false;

  // Posição inicial (ajuste para sua área)
  static const LatLng _posicaoInicial = LatLng(-9.754, -36.661);

  CameraPosition get _cameraInicial =>
      const CameraPosition(target: _posicaoInicial, zoom: 12);

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  String _formatarDataHora(DateTime dt) {
    String two(int x) => x.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year} '
        '${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mapa de Visitas')),
      body: Column(
        children: [
          // Filtro somente descumprimentos
          SwitchListTile(
            title: const Text('Mostrar apenas visitas com descumprimento'),
            value: _somenteDescumprimento,
            onChanged: (value) {
              setState(() {
                _somenteDescumprimento = value;
              });
            },
          ),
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

                final todasVisitas = visitaSnapshot.data ?? [];

                // Só com coordenadas
                var visitasComLocal = todasVisitas.where((v) {
                  return v.latitude != null && v.longitude != null;
                }).toList();

                // Se marcado "somente descumprimento"
                if (_somenteDescumprimento) {
                  visitasComLocal = visitasComLocal
                      .where((v) => v.houveDescumprimento)
                      .toList();
                }

                if (visitasComLocal.isEmpty) {
                  return const Center(
                    child: Text(
                      'Nenhuma visita com localização neste período.\n'
                      'Registre visitas com GPS para visualizar aqui.',
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                // Carregar assistidas para mostrar nome no marcador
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

                    final markers = <Marker>{};

                    for (final v in visitasComLocal) {
                      final id =
                          v.id ??
                          '${v.idAssistida}_${v.dataHora.millisecondsSinceEpoch}';
                      final pos = LatLng(v.latitude!, v.longitude!);

                      final assistida = mapaAssistidas[v.idAssistida];
                      final nomeAssistida =
                          assistida?.nomeCompleto ?? 'Assistida desconhecida';

                      final titulo = v.houveDescumprimento
                          ? 'DESCUMPRIMENTO - $nomeAssistida'
                          : nomeAssistida;

                      final detalhes = <String>[];
                      detalhes.add(
                        'Data/hora: ${_formatarDataHora(v.dataHora)}',
                      );
                      if ((v.guarnicao ?? '').isNotEmpty) {
                        detalhes.add('Guarnição: ${v.guarnicao}');
                      }
                      if ((v.situacaoEncontrada ?? '').isNotEmpty) {
                        detalhes.add(v.situacaoEncontrada!);
                      }
                      if (v.houveDescumprimento) {
                        detalhes.add('Houve descumprimento da medida');
                      }

                      final snippet = detalhes.join(' • ');

                      final hue = v.houveDescumprimento
                          ? BitmapDescriptor.hueRed
                          : BitmapDescriptor.hueGreen;

                      markers.add(
                        Marker(
                          markerId: MarkerId('visita_$id'),
                          position: pos,
                          icon: BitmapDescriptor.defaultMarkerWithHue(hue),
                          infoWindow: InfoWindow(
                            title: titulo,
                            snippet: snippet,
                          ),
                        ),
                      );
                    }

                    return GoogleMap(
                      initialCameraPosition: _cameraInicial,
                      markers: markers,
                      onMapCreated: (controller) {
                        _mapController = controller;
                        if (visitasComLocal.isNotEmpty) {
                          final v = visitasComLocal.first;
                          _mapController!.animateCamera(
                            CameraUpdate.newCameraPosition(
                              CameraPosition(
                                target: LatLng(v.latitude!, v.longitude!),
                                zoom: 13,
                              ),
                            ),
                          );
                        }
                      },
                      myLocationEnabled: false,
                      myLocationButtonEnabled: false,
                      zoomControlsEnabled: true,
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
