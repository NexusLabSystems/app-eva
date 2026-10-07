import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../models/assistida.dart';
import '../services/assistida_service.dart';
import 'assistida_detail_page.dart';

class MapaAssistidasPage extends StatefulWidget {
  const MapaAssistidasPage({super.key});

  @override
  State<MapaAssistidasPage> createState() => _MapaAssistidasPageState();
}

class _MapaAssistidasPageState extends State<MapaAssistidasPage> {
  final _assistidaService = AssistidaService();
  late final Stream<List<Assistida>> _assistidas$ =
      _assistidaService.listarAssistidas();

  GoogleMapController? _mapController;
  String? _bairroSelecionado;
  String? _riscoSelecionado;

  // Posição inicial (Arapiraca/AL – ajuste se quiser)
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

  double _huePorRisco(String? risco) {
    if (risco == null) return BitmapDescriptor.hueAzure;
    final r = risco.toLowerCase();

    if (r.contains('baixo')) return BitmapDescriptor.hueGreen;
    if (r.contains('médio') || r.contains('medio')) {
      return BitmapDescriptor.hueYellow;
    }
    if (r.contains('alto')) return BitmapDescriptor.hueOrange;
    if (r.contains('muito alto') || r.contains('extremo')) {
      return BitmapDescriptor.hueRed;
    }
    return BitmapDescriptor.hueAzure;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mapa de Assistidas'),
      ),
      body: StreamBuilder<List<Assistida>>(
        stream: _assistidas$,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Erro ao carregar assistidas: ${snapshot.error}'),
            );
          }

          final lista = snapshot.data ?? [];

          // Apenas assistidas com coordenadas válidas
          final comLocal = lista.where((a) {
            return a.latitude != null && a.longitude != null;
          }).toList();

          if (comLocal.isEmpty) {
            return const Center(
              child: Text(
                'Nenhuma assistida com coordenadas cadastradas.\n'
                'Informe latitude/longitude para visualizar no mapa.',
                textAlign: TextAlign.center,
              ),
            );
          }

          // Bairros disponíveis
          final bairrosDisponiveis = <String>{
            for (final a in comLocal)
              if ((a.bairro ?? '').trim().isNotEmpty) a.bairro!.trim(),
          }.toList()
            ..sort();

          // Riscos disponíveis
          final riscosDisponiveis = <String>{
            for (final a in comLocal)
              if ((a.grauRisco ?? '').trim().isNotEmpty) a.grauRisco!.trim(),
          }.toList()
            ..sort();

          // Aplica filtros
          var filtradas = comLocal;

          if (_bairroSelecionado != null) {
            filtradas = filtradas
                .where((a) =>
                    (a.bairro ?? '').toLowerCase() ==
                    _bairroSelecionado!.toLowerCase())
                .toList();
          }

          if (_riscoSelecionado != null) {
            filtradas = filtradas
                .where((a) =>
                    (a.grauRisco ?? '').toLowerCase() ==
                    _riscoSelecionado!.toLowerCase())
                .toList();
          }

          final markers = filtradas.map((a) {
            final pos = LatLng(a.latitude!, a.longitude!);
            return Marker(
              markerId: MarkerId(a.id ?? a.nomeCompleto),
              position: pos,
              icon: BitmapDescriptor.defaultMarkerWithHue(
                _huePorRisco(a.grauRisco),
              ),
              infoWindow: InfoWindow(
                title: a.nomeCompleto,
                snippet: [
                  if ((a.bairro ?? '').isNotEmpty) 'Bairro: ${a.bairro}',
                  if ((a.grauRisco ?? '').isNotEmpty) 'Risco: ${a.grauRisco}',
                ].join(' • '),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AssistidaDetailPage(assistida: a),
                    ),
                  );
                },
              ),
            );
          }).toSet();

          return Column(
            children: [
              // Filtros
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  children: [
                    if (bairrosDisponiveis.isNotEmpty)
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _bairroSelecionado,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Filtrar por bairro',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              items: bairrosDisponiveis
                                  .map(
                                    (b) => DropdownMenuItem<String>(
                                      value: b,
                                      child: Text(b),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                setState(() {
                                  _bairroSelecionado = value;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'Limpar filtro de bairro',
                            onPressed: () {
                              setState(() {
                                _bairroSelecionado = null;
                              });
                            },
                            icon: const Icon(Icons.clear),
                          ),
                        ],
                      ),
                    const SizedBox(height: 8),
                    if (riscosDisponiveis.isNotEmpty)
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _riscoSelecionado,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Filtrar por grau de risco',
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              items: riscosDisponiveis
                                  .map(
                                    (r) => DropdownMenuItem<String>(
                                      value: r,
                                      child: Text(r),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                setState(() {
                                  _riscoSelecionado = value;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'Limpar filtro de risco',
                            onPressed: () {
                              setState(() {
                                _riscoSelecionado = null;
                              });
                            },
                            icon: const Icon(Icons.clear),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: GoogleMap(
                  initialCameraPosition: _cameraInicial,
                  markers: markers,
                  onMapCreated: (controller) {
                    _mapController = controller;
                    if (filtradas.isNotEmpty) {
                      final primeira = filtradas.first;
                      _mapController!.animateCamera(
                        CameraUpdate.newCameraPosition(
                          CameraPosition(
                            target: LatLng(
                              primeira.latitude!,
                              primeira.longitude!,
                            ),
                            zoom: 13,
                          ),
                        ),
                      );
                    }
                  },
                  myLocationEnabled: false,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: true,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
