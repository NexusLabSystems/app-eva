import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../app_theme.dart';
import '../ui/eva_widgets.dart';

import '../models/coordenada.dart';
import '../models/visita.dart';
import '../models/assistida.dart';
import '../services/visita_service.dart';
import '../services/assistida_service.dart';
import 'periodo_visitas_filtro.dart';

class MapaVisitasPage extends StatefulWidget {
  const MapaVisitasPage({super.key});

  /// Nos testes de tela não há mapa nativo.
  static bool semMapaNativo = false;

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

  static const _grupo = ClusterManagerId('visitas');

  Future<void> _enquadrar(List<Visita> visitas) async {
    final c = _mapController;
    if (c == null || visitas.isEmpty) return;
    if (visitas.length == 1) {
      final v = visitas.first;
      await c.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(v.latitude!, v.longitude!), 15),
      );
      return;
    }
    var s = visitas.first.latitude!, n = s;
    var w = visitas.first.longitude!, e = w;
    for (final v in visitas) {
      if (v.latitude! < s) s = v.latitude!;
      if (v.latitude! > n) n = v.latitude!;
      if (v.longitude! < w) w = v.longitude!;
      if (v.longitude! > e) e = v.longitude!;
    }
    await c.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(southwest: LatLng(s, w), northeast: LatLng(n, e)),
        48,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mapa de visitas')),
      body: StreamBuilder<List<Visita>>(
        stream: _visitasStream,
        builder: (context, visitaSnapshot) {
          final todasVisitas = visitaSnapshot.data ?? const <Visita>[];
          final comLocal = todasVisitas
              .where((v) => coordenadaValida(v.latitude, v.longitude))
              .toList();
          final totalDesc = comLocal.where((v) => v.houveDescumprimento).length;
          final visitasComLocal = _somenteDescumprimento
              ? comLocal.where((v) => v.houveDescumprimento).toList()
              : comLocal;

          final filtros = SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                FilterChip(
                  avatar: Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: _somenteDescumprimento
                        ? EvaColors.danger
                        : EvaColors.textMuted,
                  ),
                  label: Text(
                    visitaSnapshot.hasData
                        ? 'Descumprimentos ($totalDesc)'
                        : 'Descumprimentos',
                  ),
                  showCheckmark: false,
                  selected: _somenteDescumprimento,
                  selectedColor: EvaColors.dangerSoft,
                  onSelected: (v) => setState(() => _somenteDescumprimento = v),
                ),
                const SizedBox(width: 8),
                Container(width: 1, height: 24, color: EvaColors.border),
                const SizedBox(width: 8),
                for (final p in PeriodoVisitas.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(p.label),
                      showCheckmark: false,
                      selected: p == _periodo,
                      onSelected: (_) {
                        if (p != _periodo) _mudarPeriodo(p);
                      },
                    ),
                  ),
              ],
            ),
          );

          Widget corpo;
          if (visitaSnapshot.hasError) {
            corpo = EvaEmptyState(
              icone: Icons.error_outline,
              titulo: 'Erro ao carregar visitas',
              texto: '${visitaSnapshot.error}',
            );
          } else if (!visitaSnapshot.hasData) {
            corpo = const Center(child: CircularProgressIndicator());
          } else {
            corpo = StreamBuilder<List<Assistida>>(
              stream: _assistidasStream,
              builder: (context, assistidaSnapshot) {
                final mapaAssistidas = <String, Assistida>{
                  for (final a in assistidaSnapshot.data ?? const <Assistida>[])
                    if (a.id != null) a.id!: a,
                };

                final markers = <Marker>{};
                for (final v in visitasComLocal) {
                  final id =
                      v.id ??
                      '${v.idAssistida}_${v.dataHora.millisecondsSinceEpoch}';
                  final nome =
                      mapaAssistidas[v.idAssistida]?.nomeCompleto ??
                      'Assistida';
                  final detalhes = [
                    _formatarDataHora(v.dataHora),
                    if ((v.guarnicao ?? '').isNotEmpty) v.guarnicao!,
                    if ((v.situacaoEncontrada ?? '').isNotEmpty)
                      v.situacaoEncontrada!,
                  ].join(' · ');

                  markers.add(
                    Marker(
                      markerId: MarkerId('visita_$id'),
                      clusterManagerId: _grupo,
                      position: LatLng(v.latitude!, v.longitude!),
                      icon: BitmapDescriptor.defaultMarkerWithHue(
                        v.houveDescumprimento
                            ? BitmapDescriptor.hueRed
                            : BitmapDescriptor.hueGreen,
                      ),
                      infoWindow: InfoWindow(
                        title: v.houveDescumprimento
                            ? 'Descumprimento · $nome'
                            : nome,
                        snippet: detalhes,
                      ),
                    ),
                  );
                }

                final mapa = MapaVisitasPage.semMapaNativo
                    ? Container(
                        color: EvaColors.neutralSoft,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.map_outlined,
                          size: 64,
                          color: EvaColors.border,
                        ),
                      )
                    : GoogleMap(
                        initialCameraPosition: _cameraInicial,
                        markers: markers,
                        clusterManagers: {
                          ClusterManager(
                            clusterManagerId: _grupo,
                            onClusterTap: (c) => _mapController?.animateCamera(
                              CameraUpdate.newLatLngBounds(c.bounds, 64),
                            ),
                          ),
                        },
                        onMapCreated: (controller) {
                          _mapController = controller;
                          _enquadrar(visitasComLocal);
                        },
                        myLocationEnabled: false,
                        myLocationButtonEnabled: false,
                        zoomControlsEnabled: false,
                        mapToolbarEnabled: false,
                      );

                return Stack(
                  children: [
                    Positioned.fill(child: mapa),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x22000000),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          '${visitasComLocal.length} no mapa · '
                          '${todasVisitas.length - comLocal.length} sem GPS',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: EvaColors.text,
                          ),
                        ),
                      ),
                    ),
                    if (visitasComLocal.isEmpty)
                      const Center(
                        child: Card(
                          margin: EdgeInsets.all(24),
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Text(
                              'Nenhuma visita com localização neste período.\n'
                              'Registre visitas com GPS para ver aqui.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      )
                    else
                      Positioned(
                        right: 12,
                        bottom: 16,
                        child: FloatingActionButton.small(
                          heroTag: 'enquadrar_visitas',
                          tooltip: 'Ver todas no mapa',
                          onPressed: () => _enquadrar(visitasComLocal),
                          child: const Icon(Icons.fit_screen_outlined),
                        ),
                      ),
                  ],
                );
              },
            );
          }

          return Column(
            children: [
              filtros,
              Expanded(child: corpo),
            ],
          );
        },
      ),
    );
  }
}
